extends SceneTree
## All disk writes use fresh build/brimstone-qa test profiles, never player saves.

const GAME = preload("res://main.gd")
const ROUTE := [0,1,2,3,4,5,6,8,9,7]
var checks := 0
var failures := 0
var directory := ""
var profile_number := 0
var probe_profile := ""

class Fixture:
	extends "res://main.gd"
	var profile := ""
	var unlock_writes := 0
	var completion_writes := 0
	func _ready() -> void:
		pass
	func campaign_save_path() -> String:
		return profile.path_join("campaign_save.cfg")
	func persist_brimstone_unlock() -> void:
		unlock_writes += 1
		super.persist_brimstone_unlock()
	func save_campaign_checkpoint(checkpoint_state: String) -> void:
		if checkpoint_state == "brimstone_complete":
			completion_writes += 1
		super.save_campaign_checkpoint(checkpoint_state)

func finish_trial(instance) -> void:
	finish_cinematic(instance)
	expect(instance.brimstone_trial_stage == 1 and not instance.brimstone_unlocked,"600 seconds begins temporary trial, not permanent unlock")
	press(instance,KEY_T)
	for burst in range(10): instance.update_survival_director(.2)
	for index in range(instance.enemies.size()-1,-1,-1): instance.apply_direct_weapon_damage(index,100,3,"normal",true)
	instance._process(0)

func finish_cinematic(g) -> void:
	for frame in range(1500):
		if g.brimstone_trial_stage == 1: return
		g._process(1.0/60.0)

func expect(ok: bool, label: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		print("FAIL: ", label)

func game(profile: String = ""):
	var instance := Fixture.new()
	if profile.is_empty():
		profile_number += 1
		profile = directory.path_join(str(profile_number))
	DirAccess.make_dir_recursive_absolute(profile)
	instance.profile = profile
	instance.reset_bindings()
	instance.score_name_field = LineEdit.new()
	root.add_child(instance.score_name_field)
	instance.score_name_field.hide()
	instance.city_route.assign(ROUTE)
	return instance

func dispose(instance) -> void:
	instance.score_name_field.free()
	instance.free()

func press(instance, code: int) -> void:
	var event := InputEventKey.new()
	event.keycode = code
	event.physical_keycode = code
	event.pressed = true
	instance._unhandled_key_input(event)

func test_sequence() -> void:
	var instance = game()
	instance.level = 50
	instance.state = "playing"
	instance.launch_boss()
	instance.god_mode = true
	instance.fire_weapon()
	instance.player_bullets[0]["pos"] = Vector2(360,300)
	instance.player_bullets[0]["velocity"] = Vector2(0,-1000)
	instance.update_bullets(0.2)
	expect(instance.boss.is_empty() and instance.drops.size() == 7 and instance.score == 2500, "Drowned King gives six Scrap tokens, white orb and original score")
	instance._process(0.0)
	expect(instance.state == "boss_rewards", "Original reward collection starts immediately")
	for drop in instance.drops:
		drop["pos"] = Vector2(instance.player_x,instance.PLAYER_Y)
	instance.update_pickups(0.0)
	expect(instance.scrap == 300 and instance.bosnia_white_orb_secured and instance.final_dialogue_stage == 1, "Second white orb and original crew dialogue preserved")
	for tick in range(300):
		if instance.state != "boss_rewards":
			break
		instance._process(0.1)
	expect(instance.state == "shop_arrival" and instance.departure_destination == "hq", "Rewards/dialogue finish before return to HQ")
	instance._process(instance.hq_flight_seconds())
	expect(instance.state == "hq_dialogue" and instance.level == 50, "HQ flight enters Bosnia debriefing")
	for line in range(7):
		expect(instance.hq_dialogue_index == line and instance.current_hq_lines()[line] == instance.BRIMSTONE.LINES[line], "Sequential BRIMSTONE debriefing line %d" % line)
		press(instance, KEY_ENTER)
	expect(instance.state == "montenegro_travel" and not instance.brimstone_unlocked, "Seven lines lead to Montenegro travel, still locked")
	var config := ConfigFile.new()
	config.load(instance.campaign_save_path())
	expect(config.get_value("campaign","checkpoint") == "montenegro_travel", "Travel boundary is resumable without HQ replay")
	instance._process(instance.BRIMSTONE.TRAVEL_SECONDS)
	expect(instance.level == 51 and instance.state == "podgorica_intro" and instance.level_time == 0.0 and instance.enemies.is_empty(), "Travel enters Level 51 opening without enemies or active mission time")
	for opening_stage in range(7):
		instance._process(instance.podgorica_intro_time)
	expect(instance.state == "playing" and instance.level_time == 0.0 and instance.enemies.size() == 6,"Mission starts only after title, five bubbles and objective")
	instance.complete_survival()
	instance.complete_level()
	expect(not instance.brimstone_unlocked and instance.level == 51, "Completion helpers cannot unlock early or advance to Level 52")
	var route: Array = instance.city_route.duplicate()
	instance.game_paused = true
	instance._process(120.0)
	expect(instance.level_time == 0.0, "Pause freezes survival clock")
	instance.game_paused = false
	press(instance, KEY_TAB)
	instance._process(0.1)
	expect(instance.level_time > 0.0, "Status display does not pause survival clock")
	var peak := 0
	var waves: Array[int] = []
	var start := Time.get_ticks_usec()
	for tick in range(6001):
		if instance.state != "playing":
			break
		instance._process(0.1)
		peak = maxi(peak, instance.enemies.size())
		if tick % 1200 == 0:
			waves.append(instance.waves_spawned)
	expect(instance.brimstone_trial_stage == 3 and instance.level_time == 600.0, "Simulated 600-second survival reaches the first final trial")
	finish_trial(instance)
	expect(peak <= 65 and waves.size() >= 5 and waves[4] > waves[3] and waves[3] > waves[2] and waves[2] > waves[1], "Waves continue through all phases with bounded enemy count")
	print("BRIMSTONE SIMULATION: 600 seconds, peak enemies=",peak," elapsed CPU seconds=",float(Time.get_ticks_usec()-start)/1000000.0)
	expect(instance.brimstone_unlocked and instance.brimstone_level == 1 and not instance.brimstone_active and FileAccess.file_exists(instance.brimstone_unlock_path()), "Successful survival persists BRIMSTONE skill level 1 without equipping it")
	var saved := FileAccess.get_file_as_bytes(instance.campaign_save_path())
	var reward_score: int = instance.score
	var reward_scrap: int = instance.scrap
	instance.complete_survival()
	instance.complete_level()
	instance.invulnerable = 0.0
	instance.god_mode = false
	instance.take_damage()
	expect(instance.lives == 3 and instance.score == reward_score and instance.scrap == reward_scrap and saved == FileAccess.get_file_as_bytes(instance.campaign_save_path()), "No damage or duplicate unlock rewards/checkpoint writes after success")
	var resumed = game(instance.profile)
	resumed.continue_campaign()
	expect(resumed.state == "brimstone_complete" and not resumed.brimstone_active and resumed.brimstone_unlocked and resumed.bosnia_white_orb_secured and resumed.city_route == route, "Continue restores unlock, second orb and all ten liberated cities")
	expect(saved == FileAccess.get_file_as_bytes(resumed.campaign_save_path()), "Continue never rewrites completed save")
	press(resumed, KEY_ENTER)
	expect(resumed.level_time == 600.0 and resumed.state == "nm_return" and resumed.level == 51 and not resumed.brimstone_active, "Enter continues to HQ instead of replaying Level 51")
	resumed.state = "playing"
	resumed.survival_complete = false
	resumed.start_podgorica() # Separate new-attempt fixture for failure checks.
	resumed.lives = 0
	resumed.finish_run(false)
	expect(resumed.state == "gameover" and FileAccess.file_exists(resumed.campaign_save_path()), "Game Over retains the Level 51 retry checkpoint")
	resumed.awaiting_score_name = false
	press(resumed, KEY_R)
	expect(resumed.lives == 3 and resumed.state == "shop" and resumed.level_time == 0.0, "Game Over retry opens preparation shop")
	press(resumed, KEY_ENTER)
	expect(resumed.state == "playing" and resumed.level_time == 0.0, "Leaving retry shop restarts full survival")
	resumed.start_new_campaign()
	expect(resumed.level == 1 and resumed.brimstone_unlocked and not resumed.brimstone_active, "Permanent unlock survives explicit New Game without equipping early")
	var probe := FileAccess.open("res://build/brimstone-qa/profile-for-probe.txt",FileAccess.WRITE)
	probe.store_string(resumed.profile)
	probe.close()
	dispose(resumed)
	dispose(instance)

func test_phases_and_weapon() -> void:
	var instance = game()
	instance.debug_run = true
	instance.level = 51
	instance.state = "playing"
	for phase in range(1,6):
		instance.level_time = (phase-1)*120.0
		expect(instance.survival_phase() == phase and instance.enemies_per_wave() == [12,18,25,30,40][phase-1], "Five two-minute escalation phases use constrained director group sizes")
	instance.apply_debug_weapon(5)
	expect(not instance.brimstone_active, "F4 cannot equip locked BRIMSTONE")
	instance.brimstone_unlocked = true
	instance.brimstone_level = 1
	instance.brimstone_charge = 50
	press(instance, KEY_T)
	expect(instance.brimstone_active and instance.brimstone_time == 4.0, "T activates unlocked skill")
	instance.fire_weapon()
	expect(instance.player_bullets.size() == 1 and instance.player_bullets[0].get("brimstone", false), "Skill enhances original Single projectile")
	dispose(instance)
	instance = game()
	instance.debug_selected_level = 51
	instance.jump_to_debug_level()
	expect(instance.level == 51 and instance.enemies.size() == 6 and not instance.brimstone_unlocked,"F2 reaches Level 51 without granting the weapon")
	instance.god_mode = false
	instance.level_time = 599.9
	instance.lives = 0
	instance._process(0.2)
	expect(instance.state == "gameover" and not instance.brimstone_unlocked,"Already-dead player cannot win on the 600-second boundary")
	dispose(instance)

func test_legacy_saves() -> void:
	var instance = game()
	for checkpoint in ["shop","hq_flight","hq_dialogue"]:
		var config := ConfigFile.new()
		for field in {"version":1,"level":50,"lives":2,"checkpoint":checkpoint,"city_route":ROUTE,"score":12345,"scrap":678}:
			var fields := {"version":1,"level":50,"lives":2,"checkpoint":checkpoint,"city_route":ROUTE,"score":12345,"scrap":678}
			config.set_value("campaign",field,fields[field])
		var data: Dictionary = instance.decode_campaign_save(config)
		expect(not data.is_empty() and data["level"] == 50 and data["score"] == 12345 and data["scrap"] == 678 and data["bosnia_white_orb_secured"], "Older completed Level 50 save migrates in memory without losing progress")
		config.save(instance.campaign_save_path())
		var before := FileAccess.get_file_as_bytes(instance.campaign_save_path())
		instance.continue_campaign()
		expect(FileAccess.get_file_as_bytes(instance.campaign_save_path()) == before, "Legacy Continue never rewrites save")
	var actual_copy := ConfigFile.new()
	if actual_copy.load("res://build/brimstone-qa/developer-save-copy.cfg") == OK:
		var data: Dictionary = instance.decode_campaign_save(actual_copy)
		expect(not data.is_empty(), "Developer's copied actual save remains compatible")
		print("DEVELOPER SAVE COPY: level=",data.get("level")," checkpoint=",data.get("checkpoint"))
	dispose(instance)

func _initialize() -> void:
	directory = ProjectSettings.globalize_path("res://build/brimstone-qa/run-%d" % Time.get_ticks_usec())
	for argument in OS.get_cmdline_user_args():
		if argument.begins_with("--probe-profile="):
			probe_profile = argument.trim_prefix("--probe-profile=")
	call_deferred("run_tests" if probe_profile.is_empty() else "probe_restart")

func probe_restart() -> void:
	if not probe_profile.begins_with(ProjectSettings.globalize_path("res://build/brimstone-qa/")):
		quit(2)
		return
	var instance = game(probe_profile)
	instance.load_brimstone_unlock()
	expect(instance.brimstone_unlocked,"New OS process reads permanent unlock")
	var before := FileAccess.get_file_as_bytes(instance.campaign_save_path())
	instance.continue_campaign()
	expect(instance.save_available and instance.brimstone_unlocked,"New process Continue retains permanent unlock")
	expect(before == FileAccess.get_file_as_bytes(instance.campaign_save_path()),"Process restart does not rewrite checkpoint")
	dispose(instance)
	print("BRIMSTONE RESTART QA: ",checks," checks, ",failures," failures")
	quit(1 if failures else 0)

func test_development_hud() -> void:
	var instance = game()
	instance.start_podgorica()
	for sample in [[0.0,0],[120.0,20],[300.0,50],[480.0,80],[600.0,100]]:
		instance.level_time = sample[0]
		expect(is_equal_approx(instance.brimstone_development_progress(),sample[0]/600.0) and int(instance.brimstone_development_progress()*100.0) == sample[1],"Authoritative mission progress at %ss is %s%%" % sample)
	instance.level_time = -1.0
	expect(instance.brimstone_development_progress() == 0.0,"Development is clamped below zero")
	instance.level_time = 601.0
	expect(instance.brimstone_development_progress() == 1.0,"Development is clamped above completion")
	instance.level_time = 300.5
	expect(instance.brimstone_development_progress() > 0.5 and instance.brimstone_development_progress() < 0.51,"Bar uses fractional elapsed time instead of whole-number percentage steps")
	var frozen: float = instance.brimstone_development_progress()
	press(instance,KEY_P)
	instance._process(17.0)
	expect(instance.game_paused and instance.brimstone_development_progress() == frozen,"P pause freezes authoritative timer and displayed progress")
	press(instance,KEY_ESCAPE)
	instance._process(0.25)
	expect(not instance.game_paused and is_equal_approx(instance.brimstone_development_progress(),300.75/600.0),"ESC resume continues progress from the same active time")
	press(instance,KEY_ESCAPE)
	instance._process(19.0)
	expect(instance.game_paused and is_equal_approx(instance.level_time,300.75),"ESC pause also freezes mission progress")
	press(instance,KEY_ESCAPE)
	instance.save_campaign_checkpoint("playing")
	var saved := FileAccess.get_file_as_bytes(instance.campaign_save_path())
	var resumed = game(instance.profile)
	resumed.continue_campaign()
	expect(resumed.state == "playing" and resumed.level == 51 and resumed.brimstone_development_progress() == 0.0,"Continue retains existing restart-at-mission-start checkpoint semantics, displaying zero")
	expect(saved == FileAccess.get_file_as_bytes(resumed.campaign_save_path()),"Progress display never rewrites loaded checkpoint")
	instance.level_time = 599.75
	instance._process(0.125)
	expect(instance.state == "playing" and instance.brimstone_development_progress() < 1.0 and instance.unlock_writes == 0,"Mission remains active before 600 active seconds")
	instance._process(0.125)
	expect(instance.brimstone_trial_stage == 3 and instance.brimstone_development_progress() == 1.0 and instance.unlock_writes == 0 and instance.completion_writes == 0,"Exactly 600 seconds displays 100 percent without premature permanent unlock")
	finish_trial(instance)
	expect(instance.state == "brimstone_complete" and instance.unlock_writes == 1 and instance.completion_writes == 1,"Trial success unlocks exactly once")
	var final_save := FileAccess.get_file_as_bytes(instance.campaign_save_path())
	var final_waves: int = instance.waves_spawned
	for repeat in range(3):
		instance._process(1.0)
		instance.complete_survival()
		instance.spawn_survival_wave()
	expect(instance.unlock_writes == 1 and instance.completion_writes == 1 and instance.waves_spawned == final_waves and instance.enemies.is_empty() and instance.state == "nm_return", "Completion stops waves and automatically starts HQ return once")
	instance.retry_podgorica()
	expect(instance.state == "nm_return" and instance.brimstone_development_progress() == 1.0,"Retry helper cannot restart successful mission")
	dispose(resumed)
	dispose(instance)

func run_tests() -> void:
	test_sequence()
	test_phases_and_weapon()
	test_legacy_saves()
	test_development_hud()
	print("BRIMSTONE QA: ",checks," checks, ",failures," failures")
	quit(1 if failures else 0)
