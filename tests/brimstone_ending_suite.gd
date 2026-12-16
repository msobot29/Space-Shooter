extends Node
## Shared deterministic and rendered QA. All persistence stays under build/.
class Fixture extends "res://main.gd":
	var profile := ""
	var unlock_writes := 0
	var completion_writes := 0
	func _ready() -> void: pass
	func _process(_delta: float) -> void: pass
	func step(delta: float) -> void: super._process(delta)
	func campaign_save_path() -> String: return profile.path_join("campaign_save.cfg")
	func persist_brimstone_unlock() -> void:
		unlock_writes += 1
		super.persist_brimstone_unlock()
	func save_campaign_checkpoint(checkpoint: String) -> void:
		if checkpoint == "brimstone_complete": completion_writes += 1
		super.save_campaign_checkpoint(checkpoint)
	func key_down(_action: int) -> bool: return false

var checks := 0
var failures := 0
var output := "res://build/brimstone-crescent-qa"
var visual := false
var timings: Array = []

func expect(ok: bool, message: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		print("FAIL: ",message)

func _ready() -> void:
	visual = DisplayServer.get_name() != "headless"
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(output))
	call_deferred("run")

func make_game() -> Fixture:
	var g := Fixture.new()
	g.profile = ProjectSettings.globalize_path(output.path_join("profile-%d" % Time.get_ticks_usec()))
	DirAccess.make_dir_recursive_absolute(g.profile)
	g.font = ThemeDB.fallback_font
	g.reset_bindings()
	g.score_name_field = LineEdit.new()
	g.score_name_field.hide()
	g.add_child(g.score_name_field)
	g.city_route.assign([0,1,2,3,4,5,6,8,9,7])
	g.level = 51
	g.state = "playing"
	add_child(g)
	return g

func capture(g, name: String) -> void:
	if not visual: return
	g.queue_redraw()
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(output.path_join(name+".png"))

func press(g, key: Key) -> void:
	var event := InputEventKey.new()
	event.pressed = true
	event.keycode = key
	g._unhandled_key_input(event)

func test_crescent_population(resolution: Vector2i, population: int, player_x: float) -> void:
	var g := make_game()
	g.start_podgorica()
	g.enemies.clear()
	g.player_x = player_x
	for i in range(population):
		var pos := Vector2(20+(i%5)*170,170+float(i%7)*75)
		if i == 0: pos = Vector2(-64,610)
		if i == population-1: pos = Vector2(784,155)
		g.enemies.append({"kind":i%6,"hp":24.0,"pos":pos,"prev_pos":pos,
			"start":pos,"target":pos,"age":0.0,"delay":0.0,"path":0,"side":1.0,
			"armor_left":3,"visual_armor_max_hp":24.0})
	g.enemy_bullets.assign([Vector2(0,180),Vector2(720,600),Vector2(player_x,840)])
	g.radial_bullets.append({"pos":Vector2(360,450),"velocity":Vector2(0,400)})
	g.brimstone_charge = 23
	g.level_time = 599.875
	g.step(.125)
	var origin: Vector2 = g.brimstone_wave_origin
	expect(origin == Vector2(player_x,g.PLAYER_Y+66),"Origin anchored behind actual ship")
	var pose: Vector3 = g.COMBAT_PROGRESS.wave_pose(g)
	expect(pose.x > g.PLAYER_Y and pose.y < 50,"Narrow initial crescent behind ship")
	g.complete_survival()
	expect(g.brimstone_wave_origin == origin and g.brimstone_sequence_time == 0,"No duplicate wave initialization")
	var serial_before: int = g.survival_spawn_serial
	var lives_before: int = g.lives
	var max_ms := 0.0
	var times: Array[float] = []
	var previous := Time.get_ticks_usec()
	var suffix := "%d-%dx%d" % [population,resolution.x,resolution.y]
	await capture(g,"crescent-origin-"+suffix)
	previous = Time.get_ticks_usec()
	for frame in range(240):
		var before: Array = g.enemies.duplicate()
		var bullets_before: Array = g.enemy_bullets.duplicate()
		var cpu := Time.get_ticks_usec()
		g.step(1.0/60)
		max_ms = maxf(max_ms,float(Time.get_ticks_usec()-cpu)/1000)
		pose = g.COMBAT_PROGRESS.wave_pose(g)
		expect(before.size()-g.enemies.size() <= 6,"At most six existing death effects per frame")
		if g.brimstone_trial_stage == 3:
			for enemy in before:
				if not g.enemies.has(enemy):
					expect(g.COMBAT_PROGRESS.wave_reached(g,enemy["pos"],pose),"No death ahead of curved front")
			for bullet in bullets_before:
				if not g.enemy_bullets.has(bullet):
					expect(g.COMBAT_PROGRESS.wave_reached(g,bullet,pose),"No projectile cleared ahead of front")
			if frame == 4: expect(g.enemies.size() == population,"No instant enemy clear at launch")
			if frame == 26:
				expect(origin.x-pose.y <= 0 and origin.x+pose.y >= g.W,"Full width before entering formation")
				await capture(g,"crescent-expanded-"+suffix)
			if frame == 70:
				expect(g.enemies.size() > 0 and g.enemies.size() < population,"Deaths follow upward sweep through formation")
				await capture(g,"crescent-mid-"+suffix)
			g.update_survival_director(.2)
			g.emit_survival_burst()
			g.take_damage()
			if frame == 149:
				expect(g.enemies.is_empty() and g.enemy_bullets.is_empty() and g.radial_bullets.is_empty(),"Every edge/offscreen target and projectile gone by 2.5 seconds")
		if visual:
			await get_tree().process_frame
			var now := Time.get_ticks_usec()
			# Exclude PNG readback/encoding intervals, retain normal update + render.
			if frame not in [26,70]: times.append(float(now-previous)/1000)
			previous = now
		if g.brimstone_trial_stage == 4: break
	expect(g.enemies.is_empty() and g.enemy_bullets.is_empty() and g.radial_bullets.is_empty(),"No survivors or projectiles after sweep")
	expect(g.score == 0 and g.scrap == 0 and g.kills == 0 and g.total_kills == 0 and g.brimstone_charge == 23,"No cinematic score/Scrap/kills/charge")
	expect(g.lives == lives_before and g.survival_spawn_serial == serial_before and g.survival_spawn_queue.is_empty(),"No damage or enemies entering behind wave")
	times.sort()
	var telemetry := {"population":population,"player_x":player_x,"resolution":"%dx%d" % [resolution.x,resolution.y],"rendered":visual,
		"cleanup_peak_cpu_ms":max_ms,"wave_fps":0.0,
		"frame_p95_ms":times[int(times.size()*.95)] if visual else 0}
	# Frame intervals include test instrumentation, but exclude screenshot frames.
	if visual:
		var total_ms := 0.0
		for ms in times: total_ms += ms
		telemetry["wave_fps"] = float(times.size())*1000/total_ms
	timings.append(telemetry)
	print("CRESCENT PERFORMANCE: ",JSON.stringify(telemetry))
	g.free()

func run() -> void:
	for resolution in [Vector2i(1280,720),Vector2i(1920,1080),Vector2i(720,1280)]:
		if visual:
			get_window().size = resolution
			await get_tree().process_frame
		var suffix := "%dx%d" % [resolution.x,resolution.y]
		await test_crescent_population(resolution,10,28)
		await test_crescent_population(resolution,40,692)
		await test_crescent_population(resolution,65,360)
		var g := make_game()
		g.start_podgorica()
		g.survival_spawn_queue.clear()
		g.enemies.clear()
		# Maximum population, including tanks, offscreen entrances and one dense column.
		for i in range(65):
			var pos := Vector2(-64 if i == 0 else (784 if i == 64 else 110+(i%9)*63),180+int(i/9)*65)
			g.enemies.append({"kind":i%6,"hp":24.0,"pos":pos,"prev_pos":pos,
				"start":pos,"target":pos,"age":0.0,"delay":0.0,"path":0,"side":1.0,
				"armor_left":3,"visual_armor_max_hp":24.0})
		g.enemy_bullets.append(Vector2(g.player_x,g.PLAYER_Y))
		g.brimstone_charge = 23
		g.level_time = 599.875
		g.game_paused = true
		g.step(9)
		expect(g.level_time == 599.875,"Pause freezes development")
		g.game_paused = false
		g.step(.125)
		expect(g.level_time == 600 and g.brimstone_development_progress() == 1 and g.brimstone_trial_stage == 3,"Exact active boundary starts one wave at 100 percent")
		expect(g.enemies.size() == 65 and g.enemy_bullets.size() == 1,"Enemies and hostile shots wait for moving front")
		var score_before: int = g.score
		var scrap_before: int = g.scrap
		var kills_before: int = g.kills
		var lives_before: int = g.lives
		var serial_before: int = g.survival_spawn_serial
		var max_ms := 0.0
		var start := Time.get_ticks_usec()
		var frame_times: Array[float] = []
		var previous := Time.get_ticks_usec()
		for frame in range(300):
			var count: int = g.enemies.size()
			var cpu := Time.get_ticks_usec()
			g.step(1.0/60.0)
			max_ms = maxf(max_ms,float(Time.get_ticks_usec()-cpu)/1000)
			expect(count-g.enemies.size() <= 6,"Bounded cleanup per frame")
			g.complete_survival()
			g.take_damage()
			expect(not g.activate_brimstone(),"T blocked during wave and bubbles")
			if frame == 70:
				expect(g.enemies.size() > 0 and g.enemies.size() < 65,"Front progressively removes targets")
				await capture(g,"wave-"+suffix)
			if visual:
				await get_tree().process_frame
				var now := Time.get_ticks_usec()
				frame_times.append(float(now-previous)/1000)
				previous = now
			if g.brimstone_trial_stage == 4: break
		expect(g.enemies.is_empty() and g.brimstone_trial_stage == 4,"All survival targets destroyed before scientist bubble")
		expect(g.score == score_before and g.scrap == scrap_before and g.kills == kills_before and g.total_kills == kills_before and g.brimstone_charge == 23,"Cleanup gives no rewards or charge")
		expect(g.lives == lives_before and g.survival_spawn_serial == serial_before,"Cinematic protects ship and stops spawning")
		await capture(g,"scientist-"+suffix)
		g.step(g.FINAL_DIALOGUE_LINE_SECONDS-.01)
		expect(g.brimstone_trial_stage == 4,"Full scientist timing")
		g.step(.02)
		expect(g.brimstone_trial_stage == 5,"Captain follows scientist")
		await capture(g,"captain-"+suffix)
		g.step(g.FINAL_DIALOGUE_LINE_SECONDS)
		expect(g.brimstone_trial_stage == 6,"Third Captain bubble precedes tooltip")
		await capture(g,"mop-up-"+suffix)
		g.step(g.FINAL_DIALOGUE_LINE_SECONDS)
		expect(g.brimstone_trial_stage == 1 and not g.brimstone_unlocked and not g.brimstone_active,"Tooltip waits for explicit T without permanent unlock")
		g.step(999)
		expect(g.enemies.is_empty(),"No trial targets before T")
		await capture(g,"ready-"+suffix)
		g.brimstone_charge = 0 # Scripted permission must not depend on real charge.
		press(g,KEY_T)
		expect(g.enemies.size() == 20 and g.survival_spawn_queue.is_empty() and g.brimstone_trial_stage == 2,"Exactly twenty simultaneous targets on T")
		var occupied := {}
		for enemy in g.enemies:
			occupied[enemy["pos"]] = true
			expect(Vector2(enemy["pos"]).y < 600 and Vector2(enemy["pos"]).distance_to(Vector2(g.player_x,g.PLAYER_Y)) > 180,"Upper safe formation")
		expect(occupied.size() == 20,"Unique formation positions")
		g.update_brimstone_skill(999)
		expect(g.brimstone_active,"Infinite trial duration")
		g.update_survival_director(999)
		g.emit_survival_burst()
		expect(g.enemies.size() == 20,"No extra trial spawns")
		expect(g.enemies.all(func(enemy): return Vector2(enemy["pos"]).y < 0),"One complete wave starts above screen")
		for enemy in g.enemies: g.move_enemy(enemy,.9)
		await capture(g,"trial-entry-"+suffix)
		for enemy in g.enemies: g.move_enemy(enemy,.9)
		expect(g.enemies.all(func(enemy): return Vector2(enemy["pos"]).is_equal_approx(enemy["target"])),"Coordinated entrance reaches spaced formation in 1.8 seconds")
		await capture(g,"trial-"+suffix)
		# Splash and repeated callback credit against the same dictionary count once.
		var original: Dictionary = g.enemies[0]
		for enemy in g.enemies: enemy["hp"] = 1.0
		g.enemies[1]["pos"] = Vector2(original["pos"])+Vector2(20,0)
		g.enemies[2]["pos"] = Vector2(original["pos"])+Vector2(40,0)
		g.queue_brimstone_blast(Vector2(g.enemies[0]["pos"]),1000)
		g.process_brimstone_blasts()
		g.COMBAT_PROGRESS.credit(g,original)
		expect(g.brimstone_trial_remaining == 17,"Three simultaneous splash deaths credited exactly once")
		for i in range(g.enemies.size()-1,0,-1): g.apply_direct_weapon_damage(i,100,3,"normal",true)
		g.step(0)
		expect(g.brimstone_trial_remaining == 1 and not g.brimstone_unlocked and g.brimstone_active,"Nineteen kills cannot complete trial")
		g.enemy_bullets.append(Vector2(g.player_x,g.PLAYER_Y))
		g.apply_direct_weapon_damage(0,100,3,"normal",true)
		g.step(0)
		expect(g.state == "brimstone_complete" and g.brimstone_unlocked and not g.brimstone_active and g.brimstone_charge == 0,"Twentieth kill stops combat and restores standard charge")
		expect(g.lives == lives_before and g.enemies.is_empty() and g.enemy_bullets.is_empty() and g.radial_bullets.is_empty(),"Last kill wins over remaining hostile projectiles")
		g.complete_survival()
		expect(g.unlock_writes == 1 and g.completion_writes == 1,"Unlock and completion written once")
		await capture(g,"complete-"+suffix)
		press(g,KEY_N)
		expect(g.state == "nm_return" and g.level == 51,"Existing return precedes Level 52")
		var pose: Dictionary = g.MAC_FLOW.return_pose(0)
		expect(Vector2(pose["route_position"]).is_equal_approx(g.GEOGRAPHY.PODGORICA),"Return starts at geographic Podgorica")
		g.step(3)
		await capture(g,"return-"+suffix)
		g.step(3)
		pose = g.MAC_FLOW.return_pose(6)
		expect(Vector2(pose["route_position"]).is_equal_approx(g.campaign_hq_position()) and g.state == "nm_hq" and g.level == 51,"Velebit arrival enters existing HQ debrief")
		await capture(g,"hq-"+suffix)
		for line in range(6):
			expect(g.hq_dialogue_index == line and not g.nm_weapons_unlocked,"Sequential HQ lines before once-only weapon unlock")
			press(g,KEY_ENTER)
		expect(g.state == "nm_map" and g.nm_weapons_unlocked and g.nm_story_done,"Existing North Macedonia selection and experimental weapons")
		await capture(g,"map-"+suffix)
		g.state = "playing"
		for charge in [0,25,49,50]:
			g.brimstone_charge = charge
			var label: String = g.COMBAT_PROGRESS.hud_label(g)
			expect(label == ("T — BRIMSTONE READY" if charge == 50 else "BRIMSTONE %d%%" % (charge*2)),"Charge HUD contains only percentage or READY")
			await capture(g,"charge-%d-" % charge+suffix)
		for lv in [1,2,3]:
			g.reset_brimstone_skill()
			g.brimstone_level = lv
			g.brimstone_charge = 50
			expect(g.activate_brimstone() and g.brimstone_time == lv*4,"Standard 4/8/12 durations preserved")
			g.update_brimstone_skill(lv*4)
			expect(not g.brimstone_active and not g.activate_brimstone(),"Expiry restores kill charge without cooldown or passive refill")
		frame_times.sort()
		var telemetry := {"resolution":suffix,"cleanup_peak_cpu_ms":max_ms,"rendered":visual,
			"wave_fps":float(frame_times.size())/maxf(float(previous-start)/1000000,.001) if visual else 0,
			"frame_p95_ms":frame_times[int(frame_times.size()*.95)] if visual else 0}
		timings.append(telemetry)
		print("ENDING PERFORMANCE: ",JSON.stringify(telemetry))
		g.free()
	var report := FileAccess.open(output.path_join("visual-report.json" if visual else "headless-report.json"),FileAccess.WRITE)
	report.store_string(JSON.stringify({"checks":checks,"failures":failures,"timings":timings},"\t"))
	print("BRIMSTONE ENDING QA: ",checks," checks, ",failures," failures")
	get_tree().quit(1 if failures else 0)
