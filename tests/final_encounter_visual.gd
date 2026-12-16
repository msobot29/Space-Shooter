extends "res://tests/final_encounter_suite.gd"
@export var mcp_preview := false

func shot(g, filename: String) -> void:
	g.invulnerable = 0
	g.queue_redraw()
	for frame in range(2):
		await get_tree().process_frame
		await RenderingServer.frame_post_draw
	surface.get_texture().get_image().save_png(output.path_join(filename+".png"))

func render_sample(g, label_text: String, size: Vector2i) -> void:
	var times: Array[float] = []
	for frame in range(180):
		var begin := Time.get_ticks_usec()
		g.invulnerable = 2000
		g.step(1.0/60)
		await get_tree().process_frame
		times.append(float(Time.get_ticks_usec()-begin)/1000.0)
	var total := 0.0
	for elapsed in times: total += elapsed
	times.sort()
	var data := {"phase":label_text,"size":str(size),"fps":180000/total,"p95_ms":times[171],"max_ms":times.back(),"gpu":RenderingServer.get_video_adapter_name()}
	performance.append(data)
	print("FINALE RENDER ",JSON.stringify(data))

func run() -> void:
	output = "res://build/finale-qa"
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(output))
	surface = SubViewport.new()
	surface.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(surface)
	playfield = SubViewport.new()
	playfield.size = Vector2i(960,1280)
	playfield.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(playfield)
	presentation = TextureRect.new()
	presentation.texture = playfield.get_texture()
	presentation.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	surface.add_child(presentation)
	var capture_only := "--capture-only" in OS.get_cmdline_user_args() or mcp_preview
	for size in ([Vector2i(1280,720)] if mcp_preview else [Vector2i(1280,720),Vector2i(1920,1080),Vector2i(720,960)]):
		surface.size = size
		var factor := minf(float(size.x)/960,float(size.y)/1280)
		presentation.size = Vector2(960,1280)*factor
		presentation.position = (Vector2(size)-presentation.size)*.5
		var g = final_game()
		g.reparent(playfield)
		for frame in range(205):
			g.invulnerable = 2000
			g.step(1.0/60)
		await shot(g,"tentacle-siege-%dx%d" % [size.x,size.y])
		if not capture_only: await render_sample(g,"tentacle-siege",size)
		g.finale.siege_seconds = 599.99
		g.step(.01)
		await shot(g,"hq-three-orbs-radio-%dx%d" % [size.x,size.y])
		g.FINALE.transition(g,"reveal")
		g.finale.elapsed = 2.8
		await shot(g,"giant-head-reveal-%dx%d" % [size.x,size.y])
		g.FINALE.transition(g,"head")
		g.invulnerable = 2000
		for frame in range(210): g.step(1.0/60)
		await shot(g,"giant-head-survival-%dx%d" % [size.x,size.y])
		if not capture_only: await render_sample(g,"head-survival",size)
		g.FINALE.transition(g,"delivery")
		await shot(g,"weapon-delivery-radio-%dx%d" % [size.x,size.y])
		g.FINALE.transition(g,"battle")
		g.PLAYER_Y = g.finale.ship_y
		g.player_x = g.FINALE.core(g).x
		g.fire_weapon()
		g.invulnerable = 2000
		g.step(.1)
		await shot(g,"three-orb-beam-shield-health-%dx%d" % [size.x,size.y])
		if not capture_only: await render_sample(g,"shield-health-beam",size)
		g.finale.shield = 0
		g.finale.health = 0
		g.FINALE.transition(g,"charge")
		g.finale.elapsed = 3
		await shot(g,"sacrifice-captain-%dx%d" % [size.x,size.y])
		g.finale.line = 1
		await shot(g,"sacrifice-crew-%dx%d" % [size.x,size.y])
		g.FINALE.transition(g,"ram")
		g.step(1.3)
		await shot(g,"sacrifice-ram-%dx%d" % [size.x,size.y])
		g.FINALE.transition(g,"impact")
		g.finale.elapsed = .5
		await shot(g,"leviathan-impact-%dx%d" % [size.x,size.y])
		if not capture_only: await render_sample(g,"impact",size)
		g.debug_run = true # The rendered ending preview never writes victory.
		g.FINALE.transition(g,"ending")
		g.finale.elapsed = 4
		await shot(g,"epilogue-%dx%d" % [size.x,size.y])
		g.finale.elapsed = 13
		await shot(g,"the-end-%dx%d" % [size.x,size.y])
		g.reparent(self)
		for mode in [Window.MODE_WINDOWED,Window.MODE_FULLSCREEN,Window.MODE_EXCLUSIVE_FULLSCREEN,Window.MODE_WINDOWED]:
			get_window().mode = mode
			await get_tree().process_frame
			await get_tree().process_frame
			g.sync_playfield_width()
			expect(is_equal_approx(g.W,900) and is_equal_approx(g.H,1200) and not get_window().unresizable,"Finale window mode keeps fixed world and resizable support")
		g.free()
	var g = final_game()
	g.reparent(playfield)
	press(g,KEY_F2)
	g.get_debug_selector().select(100)
	await shot(g,"f2-final-phase-shortcuts")
	g.get_debug_selector().close()
	g.free()
	var orb_game := traced(71)
	orb_game.reparent(playfield)
	orb_game.nm_completed = 3
	orb_game.nm_route.assign([0,1,2,3])
	orb_game.start_level(true)
	orb_game.step(orb_game.BOSS_INTRO_SECONDS+.01)
	orb_game.boss_shield_hp = 0
	orb_game.boss_shields = 0
	orb_game.boss.hp = 1
	orb_game.apply_boss_weapon_damage({"boss_damage":10.0})
	orb_game.step(.01)
	orb_game.step(1.0)
	await shot(orb_game,"level71-third-white-orb")
	orb_game.ORB_PROGRESS.begin_delivery(orb_game)
	orb_game.step(9)
	await shot(orb_game,"third-orb-return-to-velebit")
	orb_game.free()
	var report := FileAccess.open(output.path_join("capture-report.json" if capture_only else "render-report.json"),FileAccess.WRITE)
	report.store_string(JSON.stringify({"checks":checks,"failures":failures,"performance":performance},"\t"))
	print("FINAL VISUAL QA: %d checks, %d failures" % [checks,failures])
	if mcp_preview:
		var view := TextureRect.new()
		view.texture = surface.get_texture()
		view.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		view.size = Vector2(960,540)
		add_child(view)
		return # Remains available for MCP output inspection; no user profile.
	get_tree().quit(1 if failures else 0)
