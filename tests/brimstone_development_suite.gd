extends Node
## CLI and MCP share the same integration tests. Never use player profiles.
class Fixture extends "res://main.gd":
	var profile := ""
	func _ready() -> void: pass
	func _process(_delta: float) -> void: pass
	func step(delta: float) -> void: super._process(delta)
	func key_down(_action: int) -> bool: return false
	func campaign_save_path() -> String: return profile.path_join("campaign_save.cfg")
	func controls_save_path() -> String: return profile.path_join("controls.cfg")
	func save_high_scores() -> void: pass

var checks := 0
var failures := 0
var visual := false
var output := "res://build/brimstone-development-qa"
var g
var ui

func expect(ok: bool, label: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		print("FAIL: ",label)

func press(key: Key, echo: bool = false) -> void:
	var event := InputEventKey.new()
	event.pressed = true
	event.echo = echo
	event.keycode = key
	event.physical_keycode = key
	g._unhandled_key_input(event)

func screenshot(name: String) -> void:
	if not visual: return
	g.queue_redraw()
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(output.path_join(name+".png"))

func _ready() -> void:
	visual = DisplayServer.get_name() != "headless"
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(output))
	call_deferred("run")

func launch_fresh_debug51() -> void:
	ui.restore() # Explicit test boundary, not an in-story mission restart.
	ui.open()
	ui.select(51)
	ui.god.button_pressed = true
	ui.launch()

func run() -> void:
	g = Fixture.new()
	g.profile = ProjectSettings.globalize_path(output.path_join("profile-%d" % Time.get_ticks_usec()))
	DirAccess.make_dir_recursive_absolute(g.profile)
	g.font = ThemeDB.fallback_font
	g.reset_bindings()
	g.score_name_field = LineEdit.new()
	g.add_child(g.score_name_field)
	g.score_name_field.hide()
	add_child(g)
	g.level = 13
	g.state = "playing"
	g.level_time = 19
	g.score = 123
	g.scrap = 877
	g.city_route.assign([0,1,2,3,4,5,6,8,9,7])
	g.save_campaign_checkpoint("playing")
	g.save_bindings()
	var campaign := FileAccess.get_file_as_bytes(g.campaign_save_path())
	var controls := FileAccess.get_file_as_bytes(g.controls_save_path())
	ui = g.get_debug_selector()
	expect(ui.development_keys() == [KEY_F6,KEY_F7,KEY_F8],"F6/F7/F8 unassigned by original controls")
	g.level = 51
	g.debug_run = true # This flag alone must never authorize skips.
	for key in [KEY_F6,KEY_F7,KEY_F8]: press(key)
	expect(g.level_time == 19 and g.brimstone_trial_stage == 0,"Editor/old debug flag alone cannot alter normal mission")
	g.debug_run = false
	g.level = 13
	ui.open()
	ui.select(51)
	for action in range(3):
		var b = ui.rows.find_child("BrimstoneDevelopment%d" % action,true,false)
		expect(b != null and b.disabled,"Three F2 buttons disabled before sandbox launch")
		b.pressed.emit()
	expect(g.level == 13 and g.level_time == 19,"Disabled UI cannot fake a normal campaign")
	ui.god.button_pressed = true
	ui.launch()
	expect(g.debug_session_active() and g.level == 51 and g.level_time == 0,"Existing F2 launch authorizes isolated survival")
	var performance: bool = g.show_performance_stats
	press(KEY_F3)
	expect(g.show_performance_stats != performance,"F3 performance display preserved")
	press(KEY_F3)
	press(KEY_F4)
	expect(g.debug_weapon_menu,"F4 still opens weapon menu")
	press(KEY_F4)
	expect(not g.debug_weapon_menu,"F4 still closes weapon menu")
	press(KEY_F6)
	expect(g.level_time == 60 and g.brimstone_development_progress() == .1,"F6 equals 60 seconds and ten percent")
	press(KEY_F6,true)
	expect(g.level_time == 60,"Key auto-repeat ignored")
	var before: Array = g.enemies.duplicate(true)
	var wave_count: int = g.waves_spawned
	var serial: int = g.survival_spawn_serial
	press(KEY_F6)
	expect(g.level_time == 120 and g.survival_phase() == 2,"F6 synchronizes phase on authoritative clock")
	expect(g.enemies == before and g.waves_spawned == wave_count and g.survival_spawn_serial == serial,"No missed waves spawned by skip")
	expect(g.survival_spawn_queue.is_empty() and g.survival_pending_spec.is_empty(),"Stale phase tickets discarded")
	g.game_paused = true
	for key in [KEY_F6,KEY_F7,KEY_F8]: press(key)
	g.step(100)
	expect(g.level_time == 120,"Pause blocks shortcuts and mission time")
	ui.open()
	expect(not ui.set_development(2,true),"Paused menu cannot skip")
	ui.close()
	g.game_paused = false
	g.debug_weapon_menu = true
	for key in [KEY_F6,KEY_F7,KEY_F8]: press(key)
	expect(g.level_time == 120,"F4 menu blocks skips")
	g.debug_weapon_menu = false
	for lv in [1,25,50,52,71]:
		g.level = lv
		for key in [KEY_F6,KEY_F7,KEY_F8]: press(key)
		expect(g.level_time == 120,"No effect outside Level 51: %d" % lv)
	g.level = 51
	for state in ["montenegro_travel","podgorica_intro","hq_dialogue","nm_travel","nm_return","nm_hq","shop","gameover","brimstone_complete"]:
		g.state = state
		for key in [KEY_F6,KEY_F7,KEY_F8]: press(key)
		expect(g.level_time == 120,"No effect during "+state)
	g.state = "playing"
	for stage in [1,2,3,4,5,6]:
		g.brimstone_trial_stage = stage
		for key in [KEY_F6,KEY_F7,KEY_F8]: press(key)
		expect(g.level_time == 120 and g.brimstone_trial_stage == stage,"No effect in trial/cinematic stage %d" % stage)
	g.brimstone_trial_stage = 0
	g.lives = 0
	expect(not ui.set_development(2),"Already dead cannot skip to victory")
	g.lives = 3
	var bindings: Array = g.bindings.duplicate()
	g.bindings[0] = KEY_F6
	expect(ui.development_keys()[0] == KEY_F9,"Custom F6 binding uses free F9 fallback")
	press(KEY_F6)
	expect(g.level_time == 120,"Custom control not stolen")
	press(KEY_F9)
	expect(g.level_time == 180,"Fallback activates same skip")
	g.bindings.assign([KEY_F6,KEY_F7,KEY_F8,KEY_F9,KEY_F10,KEY_F11])
	var remapped: Array = ui.development_keys()
	expect(remapped.size() == 3 and not g.bindings.has(remapped[0]) and not g.bindings.has(remapped[1]) and not g.bindings.has(remapped[2]) and remapped[0] != remapped[1] and remapped[1] != remapped[2],"Even six custom function bindings get distinct free keys")
	g.bindings.assign(bindings)
	press(KEY_F7)
	expect(g.level_time == 594 and g.brimstone_development_progress() == .99 and g.survival_phase() == 5,"F7 equals 594 seconds and 99 percent")
	var births: int = g.survival_spawn_serial
	for i in range(30):
		var prior: int = g.survival_spawn_serial
		g.step(.1)
		expect(g.survival_spawn_serial-prior <= 6,"Director admits normal bounded burst after skip")
	expect(g.survival_spawn_serial-births <= 65,"No hundreds of catch-up enemies")
	press(KEY_F7)
	g.step(5.75)
	expect(g.level_time == 599.75 and g.brimstone_trial_stage == 0,"99 percent still survival after 5.75 active seconds")
	g.game_paused = true
	g.step(100)
	expect(g.level_time == 599.75,"Pause during six-second window freezes time")
	g.game_paused = false
	g.step(.25)
	expect(g.level_time == 600 and g.brimstone_trial_stage == 3,"Exactly six active seconds from 99 percent triggers normal crescent")
	launch_fresh_debug51()
	g.level_time = 570
	press(KEY_F6)
	expect(g.level_time == 600 and g.brimstone_trial_stage == 3,"F6 clamps at 600 and uses same completion logic")
	# Test the F2 buttons and F8, then execute the entire normal final story.
	launch_fresh_debug51()
	ui.open()
	ui.select(51)
	var add = ui.rows.find_child("BrimstoneDevelopment0",true,false)
	add.pressed.emit()
	expect(g.level_time == 60 and not g.debug_level_menu,"F2 +10 percent button uses shared action and closes overlay")
	ui.open()
	ui.select(51)
	ui.rows.find_child("BrimstoneDevelopment1",true,false).pressed.emit()
	expect(g.level_time == 594 and not g.debug_level_menu,"F2 99 percent button")
	ui.open()
	ui.select(51)
	g.step(999)
	expect(g.level_time == 594,"F2 overlay retains normal clock freeze")
	ui.rows.find_child("BrimstoneDevelopment2",true,false).pressed.emit()
	expect(g.level_time == 600 and g.brimstone_trial_stage == 3 and not g.debug_level_menu,"F2 100 percent starts real sequence")
	# All three display sizes, using an active sandbox and real F8 dispatch.
	for size in [Vector2i(1280,720),Vector2i(1920,1080),Vector2i(720,1280)]:
		if visual:
			get_window().size = size
			await get_tree().process_frame
		var suffix := "%dx%d" % [size.x,size.y]
		launch_fresh_debug51()
		ui.open()
		ui.select(51)
		await screenshot("menu-"+suffix)
		ui.close()
		press(KEY_F7)
		await screenshot("development99-"+suffix)
		press(KEY_F8)
		expect(g.level_time == 600 and g.brimstone_trial_stage == 3 and not g.brimstone_unlocked,"F8 starts normal 100 percent cinematic without unlock")
		expect(g.brimstone_wave_origin == Vector2(g.player_x,g.PLAYER_Y+66),"Real crescent starts behind ship")
		g.step(.2)
		var origin: Vector2 = g.brimstone_wave_origin
		press(KEY_F8)
		press(KEY_F6)
		expect(g.brimstone_sequence_time == .2 and g.brimstone_wave_origin == origin,"Repeated shortcut cannot restart cinematic")
		g.step(1)
		await screenshot("crescent-"+suffix)
		for frame in range(180):
			if g.brimstone_trial_stage == 4: break
			g.step(1.0/60)
		expect(g.brimstone_trial_stage == 4 and g.enemies.is_empty(),"Real wave cleans survival and enters scientist dialogue")
		await screenshot("scientist-"+suffix)
		g.step(g.FINAL_DIALOGUE_LINE_SECONDS)
		expect(g.brimstone_trial_stage == 5,"Captain follows scientist")
		await screenshot("captain-"+suffix)
		g.step(g.FINAL_DIALOGUE_LINE_SECONDS)
		expect(g.brimstone_trial_stage == 6,"Third Captain bubble precedes tooltip")
		await screenshot("mop-up-"+suffix)
		g.step(g.FINAL_DIALOGUE_LINE_SECONDS)
		expect(g.brimstone_trial_stage == 1 and not g.brimstone_active and g.enemies.is_empty(),"Tooltip waits without auto-activation")
		await screenshot("tooltip-"+suffix)
		press(KEY_T)
		expect(g.brimstone_trial_stage == 2 and g.enemies.size() == 20,"T spawns exactly twenty together")
		g.update_brimstone_skill(999)
		expect(g.brimstone_active,"Infinite trial maintained")
		expect(g.enemies.all(func(enemy): return Vector2(enemy["pos"]).y < 0),"All twenty start above arena")
		for enemy in g.enemies: g.move_enemy(enemy,.9)
		await screenshot("trial-entry-"+suffix)
		for enemy in g.enemies: g.move_enemy(enemy,.9)
		await screenshot("trial-"+suffix)
		for i in range(g.enemies.size()-1,-1,-1): g.apply_direct_weapon_damage(i,100,3,"normal",true)
		g.step(0)
		expect(g.state == "brimstone_complete" and g.brimstone_unlocked and not g.brimstone_active,"Twenty kills complete trial in sandbox")
		await screenshot("complete-"+suffix)
		if size.x == 1280: g.step(3) # Automatic continuation, no button required.
		else: press(KEY_ENTER if size.x == 1920 else KEY_N)
		expect(g.state == "nm_return" and g.level == 51,"Existing geographic HQ return")
		g.step(3)
		await screenshot("return-"+suffix)
		g.step(3)
		expect(g.state == "nm_hq","Existing HQ debrief")
		await screenshot("hq-"+suffix)
		for line in range(6): press(KEY_ENTER)
		expect(g.state == "nm_map" and g.nm_weapons_unlocked,"Existing North Macedonia progression")
		await screenshot("map-"+suffix)
		g.debug_run = false
		g.persist_brimstone_unlock()
		g.persist_brimstone_charge()
		g.save_campaign_checkpoint("nm_map")
		g.erase_campaign_save()
		expect(not g.save_bindings(),"Session alone blocks settings writes")
		expect(FileAccess.get_file_as_bytes(g.campaign_save_path()) == campaign and FileAccess.get_file_as_bytes(g.controls_save_path()) == controls and not FileAccess.file_exists(g.brimstone_unlock_path()),"Whole story leaves campaign/settings bytes unchanged and no unlock file")
	ui.restore()
	expect(g.level == 13 and g.level_time == 19 and g.score == 123 and g.scrap == 877 and not g.brimstone_unlocked,"Exit restores original campaign progression exactly")
	expect(not g.debug_run and not g.debug_session_active() and g.bindings == bindings,"Exit restores original control/session state")
	g.free()
	var report := FileAccess.open(output.path_join("visual-report.json" if visual else "headless-report.json"),FileAccess.WRITE)
	report.store_string(JSON.stringify({"checks":checks,"failures":failures,"visual":visual},"\t"))
	print("BRIMSTONE DEVELOPMENT QA: %d checks, %d failures" % [checks,failures])
	get_tree().quit(1 if failures else 0)
