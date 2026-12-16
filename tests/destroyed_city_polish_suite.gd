extends "res://tests/debug_campaign_parity_suite.gd"
const DAMAGE = preload("res://destroyed_city.gd")
var records: Array = []
var cold_builds: Array = []

func snapshot(g, name: String) -> void:
	var combat := [g.W,g.H,g.lives,g.score,g.kills,g.level_time,g.enemies.duplicate(true),g.radial_bullets.duplicate(true),g.player_bullets.duplicate(true)]
	g.queue_redraw()
	for frame in range(2):
		await get_tree().process_frame
		await RenderingServer.frame_post_draw
	expect(combat == [g.W,g.H,g.lives,g.score,g.kills,g.level_time,g.enemies,g.radial_bullets,g.player_bullets],"Drawing preserves arena and combat state "+name)
	var image := surface.get_texture().get_image()
	expect(not image.is_empty(),"Rendered "+name)
	image.save_png(output.path_join(name+".png"))

func measure(g, animated: bool, live: bool = false) -> Dictionary:
	DAMAGE.animated_effects_enabled = animated
	var times: Array[float] = []
	for frame in range(100):
		var begin := Time.get_ticks_usec()
		if live:
			g.god_mode = true
			g.step(1.0/60)
			if frame%20 == 0: g.fire_weapon()
		else: g.update_scenery(1.0/60)
		g.queue_redraw()
		await get_tree().process_frame
		await RenderingServer.frame_post_draw
		if frame >= 10: times.append((Time.get_ticks_usec()-begin)/1000.0)
	times.sort()
	var total := 0.0
	for value in times: total += value
	return {"animated":animated,"live_simulation":live,"mean_ms":total/times.size(),"p95_ms":times[int(times.size()*.95)],"fps":1000.0/(total/times.size())}

func run() -> void:
	output = "res://build/destroyed-city-polish-qa/"+("before" if "--before" in OS.get_cmdline_user_args() else "after")
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(output))
	# Visual code must not consume the shared combat RNG.
	seed(88712)
	var expected_random := randi()
	seed(88712)
	for city in DAMAGE.PROFILES:
		var begin := Time.get_ticks_usec()
		var data := DAMAGE.build(city)
		cold_builds.append({"city":city,"cpu_ms":(Time.get_ticks_usec()-begin)/1000.0})
		expect(data.sources.size() <= 10,"Bounded fire sources "+city)
		for layer in [data.ground,data.ruins]:
			expect(layer.get_surface_count() == 1,"One cached surface per layer "+city)
		expect(data.ground.get_aabb().end.x <= 720,"Rubble inside authored width "+city)
	expect(randi() == expected_random,"Scenery never changes gameplay RNG")
	surface = SubViewport.new()
	surface.size = Vector2i(960,1280)
	surface.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(surface)
	var cases: Array = []
	for id in range(10):
		for stage in [1,4]: cases.append([id*5+stage,id,stage])
	for stage in [1,4]: cases.append([51,10,stage])
	for id in range(4):
		for stage in [1,4]: cases.append([52+id*5+stage-1,11+id,stage])
	for id in range(4):
		for stage in [1,6]: cases.append([93+stage-1 if id == 3 else 72+stage-1,15+id,stage])
	cases.append([100,18,7])
	var names := DAMAGE.PROFILES.keys()
	var benchmark := "--benchmark" in OS.get_cmdline_user_args()
	for entry in cases:
		var number: int = entry[0]
		var city_id: int = entry[1]
		var stage: int = entry[2]
		var g := traced(mini(number,71))
		g.reparent(surface)
		g.level = number
		if city_id < 10:
			var slot := int((number-1)/5.0)
			g.city_route[slot] = city_id
		elif city_id >= 15:
			g.sr_completed = 3 if city_id == 18 else 0
			g.sr_route.assign([0,1,2,3] if city_id == 18 else [city_id-15])
		g.W = 900
		g.H = 1200
		g.PLAYER_Y = 960
		g.scale = Vector2.ONE*g.DESIGN_TO_GAME_SCALE
		g.reset_player_spawn_position()
		g.debug_run = true
		g.start_level()
		if g.state == "shop": press(g,KEY_ENTER)
		g.state = "playing"
		g.level_time = 8
		g.invulnerable = 0
		g.update_scenery(23.0)
		g.update_enemies(2.8)
		g.fire_weapon()
		g.update_bullets(.12)
		g.launch_enemy_shot(Vector2(380,460),Vector2(0,180),Color(1,.25,.2))
		g.drops.append({"pos":Vector2(490,700),"type":0,"age":0.0})
		var label_text := "%s-stage%d" % [String(names[city_id]).to_lower().replace(" ","-"),stage]
		expect(g.city_name() == names[city_id],"Correct city "+label_text)
		await snapshot(g,label_text)
		if stage == 1 and city_id in [0,5,10,11,18]:
			g.state = "intermission"
			g.level_transition_time = .9
			await snapshot(g,label_text+"-intro")
			g.state = "playing"
			if benchmark:
				var off := await measure(g,false)
				var on := await measure(g,true)
				var live := await measure(g,true,true)
				records.append({"city":names[city_id],"static":off,"smoke_fire":on,"live_combat":live,"gpu":RenderingServer.get_video_adapter_name()})
				print("DESTRUCTION PERFORMANCE ",JSON.stringify(records.back()))
				DAMAGE.animated_effects_enabled = true
		if stage == 1 and city_id in [0,5,10,11,18]:
			# Exercise native canvas sizes as well as the standard 960x1280 arena.
			for size in [Vector2i(720,960),Vector2i(1280,960)]:
				surface.size = size
				g.sync_playfield_width()
				g.reset_player_spawn_position()
				await snapshot(g,label_text+"-%dx%d"%[size.x,size.y])
			surface.size = Vector2i(960,1280)
		g.free()
	# Actual boss/miniboss presentations on occupied scenery, using normal intro.
	for number in [5,30,56,78]:
		var g := traced(mini(number,71))
		g.reparent(surface)
		g.level = number
		g.city_route.assign([0,1,2,3,4,5,6,8,9,7])
		if number == 78:
			g.sr_completed = 0
			g.sr_route.assign([0])
		g.W = 900
		g.H = 1200
		g.PLAYER_Y = 960
		g.scale = Vector2.ONE*g.DESIGN_TO_GAME_SCALE
		g.reset_player_spawn_position()
		g.debug_run = true
		g.start_level(true)
		if g.state == "shop": press(g,KEY_ENTER)
		g.enemies.clear()
		g.begin_boss_intro()
		g.step(g.BOSS_INTRO_SECONDS+.01)
		g.scenery_time = 23
		expect(not g.boss.is_empty(),"Real boss initialized %d"%number)
		if not g.boss.is_empty():
			g.boss.pos = Vector2(g.W*.5,320)
			g.boss.prev_pos = g.boss.pos
		g.invulnerable = 0
		await snapshot(g,"boss-level%d"%number)
		g.free()
	FileAccess.open(output.path_join("results.json"),FileAccess.WRITE).store_string(JSON.stringify({"checks":checks,"failures":failures,"performance":records,"cold_builds":cold_builds},"\t"))
	print("DESTROYED CITY POLISH QA: %d checks, %d failures" % [checks,failures])
	get_tree().quit(1 if failures else 0)
