extends SceneTree
## Normal and F2 story runs use isolated disk profiles, never user://.
class Fixture extends "res://main.gd":
	var profile := ""
	var starts := 0
	var completions := 0
	var unlocks := 0
	func _ready() -> void: pass
	func _process(_delta: float) -> void: pass
	func step(delta: float) -> void: super._process(delta)
	func key_down(_action: int) -> bool: return false
	func campaign_save_path() -> String: return profile.path_join("campaign_save.cfg")
	func controls_save_path() -> String: return profile.path_join("controls.cfg")
	func save_high_scores() -> void: pass
	func start_level(a: bool = false,b: bool = false,c: bool = false) -> void:
		starts += 1
		super.start_level(a,b,c)
	func save_campaign_checkpoint(checkpoint: String) -> void:
		if checkpoint == "brimstone_complete": completions += 1
		super.save_campaign_checkpoint(checkpoint)
	func persist_brimstone_unlock() -> void:
		unlocks += 1
		super.persist_brimstone_unlock()

var checks := 0
var failures := 0
var serial := 0
var output := "res://build/brimstone-transition-qa"
func expect(ok: bool, label: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		print("FAIL: ",label)
func press(g, key: Key) -> void:
	var event := InputEventKey.new()
	event.pressed = true
	event.keycode = key
	g._unhandled_key_input(event)
func game() -> Fixture:
	serial += 1
	var g := Fixture.new()
	g.profile = ProjectSettings.globalize_path(output.path_join("profile-%d-%d" % [Time.get_ticks_usec(),serial]))
	DirAccess.make_dir_recursive_absolute(g.profile)
	g.font = ThemeDB.fallback_font
	g.reset_bindings()
	g.city_route.assign([0,1,2,3,4,5,6,8,9,7])
	g.score_name_field = LineEdit.new()
	g.add_child(g.score_name_field)
	g.score_name_field.hide()
	root.add_child(g)
	return g
func finish_dialogue(g) -> void:
	for frame in range(240):
		if g.brimstone_trial_stage == 4: break
		g.step(1.0/60)
	expect(g.enemies.is_empty() and g.brimstone_trial_stage == 4,"Crescent ends once on clean screen")
	for line in range(3):
		expect(g.brimstone_trial_stage == line+4 and g.COMBAT_PROGRESS.COMPLETION_LINES[line] == ["The weapon is ready!","We're coming to pick it up!","Time to mop up the rest of them!"][line],"Exact ordered bubble %d" % line)
		press(g,KEY_T)
		expect(g.enemies.is_empty() and not g.brimstone_active,"No activation before all dialogue")
		g.step(g.FINAL_DIALOGUE_LINE_SECONDS)
	expect(g.brimstone_trial_stage == 1 and g.enemies.is_empty(),"Tooltip only after third bubble")
func run_story(debug: bool, continuation: int) -> void:
	var g := game()
	var original := PackedByteArray()
	var unlock_file := PackedByteArray()
	if debug:
		# Reproduce a debug launch from an advanced city with stale NM flags.
		g.level = 52
		g.state = "playing"
		g.level_time = 41.5
		g.nm_story_done = true
		g.nm_weapons_unlocked = true
		g.nm_route.assign([1])
		g.brimstone_unlocked = true
		g.brimstone_level = 3
		g.persist_brimstone_unlock()
		g.save_campaign_checkpoint("playing")
		g.save_bindings()
		original = FileAccess.get_file_as_bytes(g.campaign_save_path())
		unlock_file = FileAccess.get_file_as_bytes(g.brimstone_unlock_path())
		var ui = g.get_debug_selector()
		ui.open()
		ui.select(51)
		ui.god.button_pressed = true
		ui.launch()
		expect(g.nm_route.is_empty() and not g.nm_story_done and not g.nm_weapons_unlocked,"F2 Level 51 has its own pre-HQ timeline")
		press(g,KEY_F6)
		expect(g.level_time == 60,"Debug +10 percent")
		if continuation == 1:
			press(g,KEY_F7)
			g.step(5.75)
			g.step(.25)
		else: press(g,KEY_F8)
	else:
		g.start_podgorica()
		g.god_mode = true
		g.level_time = 599.75
		g.step(.25)
	var starts: int = g.starts
	expect(g.brimstone_trial_stage == 3 and g.level_time == 600,"Authoritative normal completion path")
	press(g,KEY_F2)
	expect(not g.debug_level_menu,"F2 cannot interrupt ending")
	g.get_debug_selector().launch()
	g.retry_podgorica()
	expect(g.starts == starts and g.brimstone_trial_stage == 3,"Direct stale debug launch cannot restart cinematic")
	finish_dialogue(g)
	g.step(20)
	expect(g.enemies.is_empty(),"Waiting for T spawns nothing")
	press(g,KEY_T)
	expect(g.enemies.size() == 20 and g.enemies.all(func(e): return e["pos"].y < 0 and e["age"] == 0 and e["delay"] == 0),"Twenty simultaneous above-screen births")
	var birth: Array = g.enemies.duplicate(true)
	g.game_paused = true
	g.step(10)
	expect(g.enemies == birth,"Pause freezes coordinated entrance")
	g.game_paused = false
	g.step(.9)
	expect(g.enemies.size() == 20 and g.enemies.any(func(e): return e["pos"].y > 0) and g.enemies.any(func(e): return e["pos"].y < 0),"One wave visibly flies down from above")
	g.step(.9)
	expect(g.enemies.size() == 20 and g.enemies.all(func(e): return Vector2(e["pos"]).is_equal_approx(e["target"])),"Entire wave reaches safe formation")
	g.update_brimstone_skill(999)
	expect(g.brimstone_active,"Trial never expires")
	for e in g.enemies: e["hp"] = 1.0
	var dead: Dictionary = g.enemies[0]
	g.enemies[1]["pos"] = dead["pos"]+Vector2(20,0)
	g.enemies[2]["pos"] = dead["pos"]+Vector2(40,0)
	g.queue_brimstone_blast(dead["pos"],1000)
	g.process_brimstone_blasts()
	g.COMBAT_PROGRESS.credit(g,dead)
	expect(g.brimstone_trial_remaining == 17 and g.kills == 3,"Three splash deaths count once including repeated credit")
	for i in range(g.enemies.size()-1,0,-1): g.apply_direct_weapon_damage(i,100,3,"normal",true)
	g.step(0)
	expect(g.brimstone_trial_remaining == 1 and g.state == "playing" and g.brimstone_active,"Nineteen kills cannot complete")
	g.enemy_bullets.append(Vector2(g.player_x,g.PLAYER_Y))
	g.apply_direct_weapon_damage(0,100,3,"normal",true)
	g.step(0)
	expect(g.state == "brimstone_complete" and g.completions == 1 and g.kills == 20 and g.starts == starts,"Exactly one mission completion with no restart")
	expect(not g.brimstone_active and g.brimstone_charge == 0 and g.enemies.is_empty() and g.enemy_bullets.is_empty(),"Combat stopped and ordinary charge restored")
	if not debug:
		var restored := game()
		restored.profile = g.profile
		var bytes := FileAccess.get_file_as_bytes(g.campaign_save_path())
		restored.continue_campaign()
		expect(restored.state == "brimstone_complete" and restored.starts == 0 and bytes == FileAccess.get_file_as_bytes(g.campaign_save_path()),"Completion Continue never restarts or rewrites")
		restored.step(3)
		expect(restored.state == "nm_return" and restored.starts == 0,"Loaded completion automatically returns")
		restored.free()
	press(g,KEY_F2)
	press(g,KEY_F8)
	g.retry_podgorica()
	g.get_debug_selector().launch()
	g.complete_survival()
	expect(g.state == "brimstone_complete" and g.completions == 1 and g.starts == starts,"Repeated debug/complete/retry commands cannot restart success")
	if continuation == 0:
		g.step(2.99)
		expect(g.state == "brimstone_complete","Completion message stays visible")
		g.step(.02)
	else: press(g,KEY_ENTER if continuation == 1 else KEY_N)
	expect(g.state == "nm_return" and g.level == 51 and g.starts == starts,"Auto/Enter/N continue to Podgorica-Velebit flight")
	g.step(.4)
	for key in [KEY_ENTER,KEY_N,KEY_R,KEY_F2,KEY_F6,KEY_F7,KEY_F8]: press(g,key)
	g.MAC_FLOW.begin_return(g)
	expect(g.state == "nm_return" and g.nm_elapsed == .4 and g.starts == starts,"Return is idempotent and shortcuts cannot reset it")
	g.step(6)
	expect(g.state == "nm_hq" and g.level == 51 and g.hq_dialogue_index == 0,"Arrival enters HQ before Level 52")
	g.MAC_FLOW.begin_return(g)
	expect(g.hq_dialogue_index == 0 and g.state == "nm_hq","No duplicate return or HQ initialization")
	for line in range(6):
		expect(g.hq_dialogue_index == line and not g.nm_weapons_unlocked,"HQ ordered line %d without premature unlock" % line)
		press(g,KEY_ENTER)
	expect(g.state == "nm_map" and g.level == 52 and g.nm_weapons_unlocked,"North Macedonia selection after both story unlocks")
	press(g,KEY_R)
	g.retry_podgorica()
	expect(g.state == "nm_map" and g.starts == starts,"Successful continuation never routes back to Level 51")
	if debug:
		expect(FileAccess.get_file_as_bytes(g.campaign_save_path()) == original and FileAccess.get_file_as_bytes(g.brimstone_unlock_path()) == unlock_file,"Debug story cannot overwrite original campaign/unlock")
		g.get_debug_selector().restore()
		expect(g.level == 52 and g.level_time == 41.5 and g.nm_route == [1] and g.brimstone_level == 3,"Sandbox exit restores original advanced city exactly")
	g.free()

func test_retry(legacy: bool) -> void:
	var g := game()
	g.start_podgorica()
	g.COMBAT_PROGRESS.begin_trial(g)
	press(g,KEY_T)
	g.lives = 1
	g.invulnerable = 0
	g.take_damage()
	g.step(0)
	expect(g.state == "gameover" and not g.brimstone_unlocked,"Trial life loss preserves Game Over")
	var cfg := ConfigFile.new()
	cfg.load(g.campaign_save_path())
	expect(cfg.get_value("campaign","checkpoint") == "survival_retry_shop","Failed trial saves normal survival retry")
	if legacy:
		cfg.set_value("campaign","checkpoint","brimstone_trial")
		cfg.set_value("campaign","brimstone_trial_shop",true)
		cfg.set_value("campaign","brimstone_charge",50)
		cfg.save(g.campaign_save_path())
	var restored := game()
	restored.profile = g.profile
	restored.continue_campaign()
	expect(restored.state == "shop" and restored.level_time == 0 and not restored.brimstone_trial_pending and restored.brimstone_charge == 0,"New and legacy failed trial Continue open zero-progress Shop without prototype charge")
	var starts: int = restored.starts
	var scrap: int = restored.scrap
	restored.open_survival_retry_shop()
	restored.retry_podgorica()
	expect(restored.state == "shop" and restored.starts == starts and restored.scrap == scrap,"Duplicate retry callbacks neither skip Shop nor grant rewards")
	press(restored,KEY_ENTER)
	expect(restored.state == "playing" and restored.level_time == 0 and restored.brimstone_development_progress() == 0 and restored.brimstone_trial_stage == 0,"Leaving Shop starts Level 51 from zero development")
	restored.free()
	press(g,KEY_R)
	expect(g.is_survival_retry_shop() and g.level_time == 0,"Original Game Over R opens existing retry Shop")
	press(g,KEY_ENTER)
	expect(g.state == "playing" and g.level_time == 0 and g.brimstone_trial_stage == 0,"Direct Game Over-Shop retry restarts survival at zero")
	g.free()
func _initialize() -> void: call_deferred("run")
func run() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(output))
	run_story(false,0)
	run_story(true,0)
	run_story(true,1)
	run_story(true,2)
	test_retry(false)
	test_retry(true)
	print("BRIMSTONE TRANSITION QA: %d checks, %d failures" % [checks,failures])
	quit(1 if failures else 0)
