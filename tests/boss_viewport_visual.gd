extends "res://tests/boss_viewport_suite.gd"

func snap(g, label_text: String) -> void:
	g.queue_redraw()
	# The presentation viewport consumes the playfield texture one frame later.
	for frame in range(2):
		await get_tree().process_frame
		await RenderingServer.frame_post_draw
	surface.get_texture().get_image().save_png(output.path_join(label_text+".png"))

func run() -> void:
	output = "res://build/boss-viewport-qa"
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(output))
	var g = encounter(71)
	g.scale = Vector2.ONE*g.DESIGN_TO_GAME_SCALE
	var window := get_window()
	window.unresizable = false
	for mode in [Window.MODE_WINDOWED,Window.MODE_FULLSCREEN,Window.MODE_EXCLUSIVE_FULLSCREEN,Window.MODE_WINDOWED]:
		window.mode = mode
		await get_tree().process_frame
		await get_tree().process_frame
		g.sync_playfield_width()
		expect(is_equal_approx(g.W,900) and is_equal_approx(g.H,1200),"Actual window mode preserves combat world %d (%s,%s)" % [mode,g.W,g.H])
		expect(is_equal_approx(g.PLAYER_Y,960),"Approved ship height in display mode %d" % mode)
	for size in [Vector2i(1280,720),Vector2i(1920,1080),Vector2i(720,960),Vector2i(640,800)]:
		window.size = size
		await get_tree().process_frame
		await get_tree().process_frame
		g.sync_playfield_width()
		expect(is_equal_approx(g.W,900) and is_equal_approx(g.H,1200),"Window resize preserves world %s" % size)
		expect(not window.unresizable,"Mouse resizing remains enabled")
	g.free()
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
	for size in [Vector2i(1280,720),Vector2i(1920,1080),Vector2i(720,960)]:
		surface.size = size
		var factor := minf(float(size.x)/960,float(size.y)/1280)
		presentation.size = Vector2(960,1280)*factor
		presentation.position = (Vector2(size)-presentation.size)*.5
		for number in [25,50,56,61,66,71]:
			g = encounter(number)
			g.reparent(playfield)
			g.scale = Vector2.ONE*g.DESIGN_TO_GAME_SCALE
			g.sync_playfield_width()
			g.player_x = g.W*.5
			g.invulnerable = 0
			var phases := [1,2,3] if number == 71 else ([1,2] if number >= 52 else [1])
			for phase in phases:
				g.boss_phase = phase
				g.boss.hp = g.boss.max_hp*([1.0,.45,.25][phase-1])
				g.radial_bullets.clear()
				g.enemy_bullets.clear()
				g.boss_warning_x = g.player_x
				if number == 25: g.begin_adriatic_storm()
				elif number == 50: g.drowned_wave_warning = g.DROWNED_WAVE_WARNING
				else:
					g.boss_warning_time = 1
					g.boss["salvo"] = COMBAT.pattern(g,g.MACEDONIA.city(number,g.nm_route))
				var label_text := "level%d-phase%d-%dx%d" % [number,phase,size.x,size.y]
				await snap(g,label_text+"-warning")
				if number == 25:
					g.storm_warning_time = 0
					g.fire_adriatic_storm_pulse()
				elif number == 50:
					g.fire_drowned_horizontal_wave()
					g.drowned_wave_warning = 0
				else:
					g.boss_warning_time = .001
					g.update_boss(.001)
				for frame in range(90): g.update_bullets(1.0/120)
				g.invulnerable = 0
				await snap(g,label_text+"-attack")
			if number in [25,50,71] and not "--capture-only" in OS.get_cmdline_user_args():
				# Stress keeps three full curtains in flight; it deliberately does
				# not claim to be a natural human-played encounter.
				if number in [25,50]:
					for wave in range(3):
						if number == 25: g.fire_adriatic_storm_pulse()
						else: g.fire_drowned_horizontal_wave()
				g.brimstone_active = true
				g.brimstone_time = 10
				g.nm_weapon = 1 if number == 71 else 0
				g.plasma_cannon_active = number != 71
				var times: Array[float] = []
				for frame in range(180):
					var begin := Time.get_ticks_usec()
					g.invulnerable = 1000
					g.player_x = g.boss.pos.x
					if frame%24 == 0: g.fire_weapon()
					g.update_boss(1.0/60)
					g.update_bullets(1.0/60)
					g.update_effects(1.0/60)
					g.update_scenery(1.0/60)
					g.queue_redraw()
					await get_tree().process_frame
					times.append(float(Time.get_ticks_usec()-begin)/1000.0)
				var sum := 0.0
				for elapsed in times: sum += elapsed
				times.sort()
				var result := {"level":number,"resolution":str(size),"fps":180000.0/sum,"p95_ms":times[171],"max_ms":times.back(),"renderer":RenderingServer.get_video_adapter_name()}
				performance.append(result)
				print("BOSS RENDER PERFORMANCE ",JSON.stringify(result))
			g.free()
	var report_name := "capture-report.json" if "--capture-only" in OS.get_cmdline_user_args() else "render-report.json"
	var report := FileAccess.open(output.path_join(report_name),FileAccess.WRITE)
	report.store_string(JSON.stringify({"checks":checks,"failures":failures,"performance":performance},"\t"))
	print("BOSS DISPLAY QA: %d checks, %d failures" % [checks,failures])
	get_tree().quit(1 if failures else 0)
