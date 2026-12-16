extends "res://tests/serbia_suite.gd"

func shot(g, filename: String) -> void:
	g.invulnerable = 0
	g.queue_redraw()
	for frame in range(2):
		await get_tree().process_frame
		await RenderingServer.frame_post_draw
	surface.get_texture().get_image().save_png(output.path_join(filename+".png"))

func boss_performance(g, id: int, size: Vector2i) -> void:
	g.radial_bullets.clear()
	for turn in range(3):
		g.boss_attack_index = turn
		for bullet in g.SR_COMBAT.pattern(g): g.launch_enemy_shot(bullet.origin,bullet.velocity,bullet.color)
	g.brimstone_active = true
	g.brimstone_time = 10
	g.apply_debug_weapon(6)
	var times: Array[float] = []
	for frame in range(180):
		var begin := Time.get_ticks_usec()
		g.invulnerable = 1000
		g.player_x = g.boss.pos.x
		if frame%20 == 0: g.fire_weapon()
		g.update_boss(1.0/60)
		g.update_bullets(1.0/60)
		g.update_effects(1.0/60)
		g.update_scenery(1.0/60)
		g.queue_redraw()
		await get_tree().process_frame
		times.append(float(Time.get_ticks_usec()-begin)/1000.0)
	var total := 0.0
	for elapsed in times: total += elapsed
	times.sort()
	var result := {"boss":SR.BOSSES[id],"resolution":str(size),"fps":180000.0/total,"p95_ms":times[171],"max_ms":times.back(),"gpu":RenderingServer.get_video_adapter_name()}
	performance.append(result)
	print("SERBIA BOSS PERFORMANCE ",JSON.stringify(result))

func run() -> void:
	output = "res://build/serbia-qa"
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
	var city_filter := -1
	var boss_stress := "--boss-stress" in OS.get_cmdline_user_args()
	var capture_only := "--capture-only" in OS.get_cmdline_user_args()
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--city="): city_filter = int(arg.trim_prefix("--city="))
	for size in [Vector2i(1280,720),Vector2i(1920,1080),Vector2i(720,960)]:
		surface.size = size
		var factor := minf(float(size.x)/960,float(size.y)/1280)
		presentation.size = Vector2(960,1280)*factor
		presentation.position = (Vector2(size)-presentation.size)*.5
		for id in range(4):
			if boss_stress and id == 3: continue
			if city_filter >= 0 and city_filter != id: continue
			for stage in range(1,8):
				if boss_stress and stage != 7: continue
				if size != Vector2i(1280,720) and stage not in [1,7]: continue
				var number := 93+stage-1 if id == 3 else 72+stage-1
				var g = serbia_game(number,[0,1,2,3] if id == 3 else [id])
				g.reparent(playfield)
				g.start_level()
				g.scenery_time = 23
				g.level_time = 5.2
				g.update_enemies(2.8)
				g.spawn_wave()
				g.update_enemies(.2)
				formation_check(g)
				var label_text := "%s-stage%d-%dx%d" % [SR.CITIES[id].to_lower().replace(" ","-"),stage,size.x,size.y]
				await shot(g,label_text)
				if id == 3 and stage == 1 and size == Vector2i(1280,720):
					for index in range(g.enemies.size()):
						if g.enemies[index].kind == 11 and not g.enemies[index].nm_waiting:
							g.apply_enemy_weapon_damage(index,32,1,"plasma")
							g.update_effects(.08)
							await shot(g,"phalanx-armor-break-1280x720")
							break
				if id < 3 and stage == 7:
					g.start_level(true)
					g.step(g.BOSS_INTRO_SECONDS+.01)
					await shot(g,label_text+"-miniboss")
					for turn in range(3):
						g.radial_bullets.clear()
						g.boss_attack_index = turn
						g.boss_warning_x = g.player_x
						g.boss["salvo"] = g.SR_COMBAT.pattern(g)
						g.boss_warning_time = 1
						await shot(g,label_text+"-attack%d-warning" % turn)
						g.update_boss(1)
						for frame in range(90): g.update_bullets(1.0/120)
						await shot(g,label_text+"-attack%d" % turn)
					if id == 2:
						g.boss_shield_hp = 0
						g.boss_shields = 0
						g.apply_boss_weapon_damage({"boss_damage":600.0})
						g.update_effects(.08)
						await shot(g,label_text+"-armor-break")
					if boss_stress: await boss_performance(g,id,size)
				if stage == 1 and city_filter < 0 and not boss_stress and not capture_only:
					var times: Array[float] = []
					g.brimstone_active = true
					g.brimstone_time = 10
					g.apply_debug_weapon(5)
					for frame in range(180):
						var begin := Time.get_ticks_usec()
						g.invulnerable = 1000
						g.update_enemies(1.0/60)
						if frame%20 == 0: g.fire_weapon()
						g.update_bullets(1.0/60)
						g.update_effects(1.0/60)
						g.update_scenery(1.0/60)
						g.queue_redraw()
						await get_tree().process_frame
						times.append(float(Time.get_ticks_usec()-begin)/1000.0)
					var total := 0.0
					for elapsed in times: total += elapsed
					times.sort()
					var result := {"city":SR.CITIES[id],"resolution":str(size),"fps":180000.0/total,"p95_ms":times[171],"max_ms":times.back(),"gpu":RenderingServer.get_video_adapter_name()}
					performance.append(result)
					print("SERBIA PERFORMANCE ",JSON.stringify(result))
				g.free()
	var g = serbia_game(72)
	g.reparent(playfield)
	g.sr_route.clear()
	g.sr_completed = 0
	g.SR_FLOW.show_map(g)
	await shot(g,"serbia-map-belgrade-locked")
	g.sr_route.assign([0,1,2])
	g.sr_completed = 3
	g.SR_FLOW.show_map(g)
	await shot(g,"serbia-map-belgrade-unlocked")
	g.sr_route.append(3)
	g.SR_FLOW.reserve(g)
	await shot(g,"level100-reserved")
	press(g,KEY_F2)
	g.get_debug_selector().select(100)
	await shot(g,"f2-serbia-reserved")
	g.get_debug_selector().close()
	g.reparent(self)
	var window := get_window()
	for mode in [Window.MODE_WINDOWED,Window.MODE_FULLSCREEN,Window.MODE_EXCLUSIVE_FULLSCREEN,Window.MODE_WINDOWED]:
		window.mode = mode
		await get_tree().process_frame
		await get_tree().process_frame
		g.sync_playfield_width()
		expect(is_equal_approx(g.W,900) and is_equal_approx(g.H,1200) and is_equal_approx(g.PLAYER_Y,960),"Display mode keeps approved combat dimensions")
	for size in [Vector2i(1280,720),Vector2i(1920,1080),Vector2i(720,960)]:
		window.size = size
		await get_tree().process_frame
		await get_tree().process_frame
		g.sync_playfield_width()
		expect(is_equal_approx(g.W,900) and not window.unresizable,"Resizable window remains stable")
	g.free()
	var filename := "capture-report.json" if capture_only else ("boss-performance.json" if boss_stress else ("city%d-visual.json" % city_filter if city_filter >= 0 else "visual-report.json"))
	var file := FileAccess.open(output.path_join(filename),FileAccess.WRITE)
	file.store_string(JSON.stringify({"checks":checks,"failures":failures,"performance":performance},"\t"))
	print("SERBIA VISUAL QA: %d checks, %d failures" % [checks,failures])
	get_tree().quit(1 if failures else 0)
