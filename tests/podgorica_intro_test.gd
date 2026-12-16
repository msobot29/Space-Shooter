extends SceneTree
const CONTENT = preload("res://brimstone.gd")
const EXPECTED_SPEAKERS := ["CAPTAIN","RESISTANCE SCIENTIST","CAPTAIN","RESISTANCE SCIENTIST","CAPTAIN"]
const EXPECTED_LINES := [
	"We received your distress call. We're here to help.",
	"That's great! We're so glad you made it!",
	"What do you need us to do?",
	"Buy us as much time as you can to finish the weapon!",
	"We'll do everything we can!"
]
class Fixture extends "res://main.gd":
	var profile := ""
	func _ready() -> void: pass
	func campaign_save_path() -> String: return profile.path_join("campaign_save.cfg")
var checks := 0
var failures := 0
var directory := ""
var number := 0
func finish_cinematic(g) -> void:
	for frame in range(1500):
		if g.brimstone_trial_stage == 1: return
		g._process(1.0/60.0)

func expect(ok: bool, label: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		print("FAIL: ",label)
func game(profile: String = ""):
	number += 1
	var instance := Fixture.new()
	instance.profile = profile if not profile.is_empty() else directory.path_join(str(number))
	DirAccess.make_dir_recursive_absolute(instance.profile)
	instance.reset_bindings()
	instance.score_name_field = LineEdit.new()
	root.add_child(instance.score_name_field)
	instance.score_name_field.hide()
	instance.level = 50
	instance.state = "hq_dialogue"
	instance.hq_dialogue_index = 6
	instance.city_route.assign([0,1,2,3,4,5,6,8,9,7])
	instance.lives = 2
	instance.score = 12345
	instance.scrap = 678
	instance.speed_level = 3
	instance.rate_level = 4
	instance.extra_bullet_level = 7
	instance.damage_level = 6
	instance.bosnia_white_orb_secured = true
	return instance
func dispose(instance) -> void:
	instance.score_name_field.free()
	instance.free()
func press(instance, code: Key) -> void:
	var event := InputEventKey.new()
	event.keycode = code
	event.physical_keycode = code
	event.pressed = true
	instance._unhandled_key_input(event)
func assert_frozen(instance) -> void:
	expect(instance.level_time == 0.0 and instance.brimstone_development_progress() == 0.0 and instance.enemies.is_empty() and instance.enemy_bullets.is_empty() and instance.waves_spawned == 0,"Opening never advances mission time, progress or enemies")
func finish_opening(instance) -> void:
	for phase in range(7):
		if instance.state == "podgorica_intro": instance._process(instance.podgorica_intro_time)
func test_sequence() -> void:
	var instance = game()
	instance.advance_hq_dialogue()
	instance._process(12.0)
	expect(instance.state == "podgorica_intro" and instance.podgorica_intro_stage == -1 and instance.podgorica_intro_time == 3.5,"Full HQ travel ends in the existing 3.5-second mission-title presentation")
	assert_frozen(instance)
	var saved := FileAccess.get_file_as_bytes(instance.campaign_save_path())
	instance._process(1.0)
	instance.begin_podgorica_intro()
	instance.finish_montenegro_travel()
	expect(instance.podgorica_intro_time == 2.5 and saved == FileAccess.get_file_as_bytes(instance.campaign_save_path()),"Duplicate entry points cannot restart opening or rewrite checkpoint")
	instance._process(2.5)
	for line in range(5):
		expect(instance.podgorica_intro_stage == line and instance.podgorica_intro_time == instance.FINAL_DIALOGUE_LINE_SECONDS and CONTENT.OPENING_SPEAKERS[line] == EXPECTED_SPEAKERS[line] and CONTENT.OPENING_LINES[line] == EXPECTED_LINES[line],"Exact speaker/text and existing orb-dialogue duration for bubble %d" % line)
		expect(" ".join(CONTENT.OPENING_BUBBLE_LINES[line]) == EXPECTED_LINES[line],"Display line wrapping preserves exact requested words and punctuation")
		var before_lives: int = instance.lives
		instance.invulnerable = 0.0
		instance.take_damage()
		instance.spawn_wave()
		instance.spawn_survival_wave()
		expect(instance.lives == before_lives and not instance.fire_weapon() and instance.player_bullets.is_empty(),"No incoming damage or player fire during bubble")
		for key in [KEY_SPACE,KEY_ENTER,KEY_R,KEY_TAB,KEY_F2,KEY_F4,KEY_O,KEY_6,KEY_M]: press(instance,key)
		expect(not instance.god_mode and not instance.debug_level_menu and not instance.debug_weapon_menu and not instance.ship_status_open and instance.podgorica_intro_stage == line,"Combat/debug/skip keys never skip or restart a bubble")
		instance._process(4.499)
		expect(instance.podgorica_intro_stage == line,"Each bubble remains for its full 4.5 seconds")
		assert_frozen(instance)
		instance._process(0.00101)
	expect(instance.podgorica_intro_stage == 5 and instance.podgorica_intro_time == 3.5 and CONTENT.OPENING_OBJECTIVE == "DEFEND PODGORICA — PROTECT PROJECT BRIMSTONE","Exact defense objective follows final bubble")
	assert_frozen(instance)
	instance._process(3.49)
	assert_frozen(instance)
	instance._process(0.02)
	expect(instance.state == "playing" and instance.level_time == 0.0 and instance.enemies.size() == 6 and instance.waves_spawned == 1,"Only completed objective starts first wave with zero active time; overshoot is discarded")
	expect(instance.lives == 2 and instance.score == 12345 and instance.scrap == 678 and instance.speed_level == 3 and instance.rate_level == 4 and instance.extra_bullet_level == 7,"Opening preserves campaign inventory")
	var started := FileAccess.get_file_as_bytes(instance.campaign_save_path())
	instance.update_podgorica_intro(1000)
	instance.begin_podgorica_intro()
	expect(instance.state == "playing" and instance.waves_spawned == 1 and started == FileAccess.get_file_as_bytes(instance.campaign_save_path()),"An active mission cannot be accidentally restarted by opening helpers")
	instance._process(0.25)
	expect(instance.level_time == 0.25,"Only active gameplay contributes to mission clock")
	instance.level_time = 599.75
	instance._process(0.125)
	expect(instance.state == "playing" and not instance.brimstone_unlocked,"Intro duration does not shorten 600-second survival")
	instance._process(0.125)
	finish_cinematic(instance)
	expect(instance.brimstone_trial_stage == 1 and instance.level_time == 600 and not instance.brimstone_unlocked,"First trial requires exactly 600 active seconds before temporary activation")
	press(instance,KEY_T)
	for burst in range(10): instance.update_survival_director(.2)
	for index in range(instance.enemies.size()-1,-1,-1): instance.apply_direct_weapon_damage(index,100,3,"normal",true)
	instance._process(0)
	var completed = game(instance.profile)
	completed.continue_campaign()
	expect(completed.state == "brimstone_complete" and completed.brimstone_development_progress() == 1.0,"Completed Continue retains unlock and 100 percent without opening replay")
	dispose(completed)
	dispose(instance)
func test_pause_and_continue() -> void:
	var instance = game()
	instance.advance_hq_dialogue()
	instance._process(12.0)
	instance._process(3.5)
	instance._process(1.0)
	var remaining: float = instance.podgorica_intro_time
	press(instance,KEY_P)
	instance._process(1000)
	expect(instance.game_paused and instance.podgorica_intro_time == remaining,"P pause freezes dialogue countdown")
	press(instance,KEY_ESCAPE)
	instance._process(0.5)
	expect(not instance.game_paused and instance.podgorica_intro_time == remaining-0.5,"ESC resumes from the same bubble position")
	press(instance,KEY_ESCAPE)
	instance._process(1000)
	expect(instance.game_paused and instance.podgorica_intro_time == remaining-0.5,"ESC pause also freezes opening")
	press(instance,KEY_ESCAPE)
	var saved := FileAccess.get_file_as_bytes(instance.campaign_save_path())
	press(instance,KEY_ESCAPE)
	press(instance,KEY_DOWN)
	press(instance,KEY_DOWN)
	press(instance,KEY_ENTER)
	expect(instance.pause_screen == "confirm" and not instance.pause_confirm_yes,"Intro uses the existing safe pause-menu exit confirmation")
	press(instance,KEY_ENTER)
	expect(instance.state == "podgorica_intro" and instance.pause_screen == "menu","Default No returns to paused opening")
	press(instance,KEY_ENTER)
	press(instance,KEY_LEFT)
	press(instance,KEY_ENTER)
	expect(instance.state == "main_menu" and not instance.game_paused and saved == FileAccess.get_file_as_bytes(instance.campaign_save_path()),"Confirmed pause exit preserves opening checkpoint")
	var resumed = game(instance.profile)
	resumed.state = "main_menu"
	resumed.continue_campaign()
	expect(resumed.state == "podgorica_intro" and resumed.podgorica_intro_stage == -1 and resumed.level == 51,"Continue in opening restarts only its title/dialogue, never HQ or travel")
	expect(saved == FileAccess.get_file_as_bytes(resumed.campaign_save_path()),"Continue never rewrites opening save")
	assert_frozen(resumed)
	finish_opening(resumed)
	var mission = game(instance.profile)
	mission.continue_campaign()
	expect(mission.state == "playing" and mission.level_time == 0 and mission.waves_spawned == 1,"Continue from active mission skips completed opening under existing checkpoint rules")
	mission.lives = 0
	mission.retry_podgorica()
	expect(mission.state == "gameover" and mission.survival_retry_grant_used,"Zero-life retry records failure and preserves outstanding score entry")
	mission.awaiting_score_name = false # Score submission is covered by retry-shop QA.
	press(mission,KEY_R)
	expect(mission.is_survival_retry_shop() and mission.survival_retry_grant_used,"Zero-life retry opens preparation before restarting")
	press(mission,KEY_ENTER)
	expect(mission.state == "playing" and mission.lives == 3 and mission.podgorica_intro_time == 0.0,"Retry skips opening and preserves existing life reset")
	var invalid := ConfigFile.new()
	invalid.parse(saved.get_string_from_utf8())
	invalid.set_value("campaign","level",50)
	expect(mission.decode_campaign_save(invalid).is_empty(),"Opening checkpoint is valid only for Level 51")
	dispose(mission)
	dispose(resumed)
	dispose(instance)
func _initialize() -> void:
	directory = ProjectSettings.globalize_path("res://build/podgorica-intro-qa/profile-%d" % Time.get_ticks_usec())
	call_deferred("run_tests")
func run_tests() -> void:
	test_sequence()
	test_pause_and_continue()
	print("PODGORICA INTRO QA: ",checks," checks, ",failures," failures")
	quit(1 if failures else 0)
