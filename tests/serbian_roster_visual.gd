extends "res://tests/serbian_roster_suite.gd"
@export var mcp_preview := false

class Specimens extends Node2D:
	const SR_ART = preload("res://serbia_art.gd")
	const ROSTER_ART = preload("res://serbian_enemy_art.gd")
	var level_time := 6.0
	var font := ThemeDB.fallback_font
	var damage_stages := false
	var focus_kind := -1
	func coral_colossus_draw_position(e: Dictionary) -> Vector2: return e.pos
	func label_at(value: String, p: Vector2, size: int = 19) -> void:
		draw_string(font,p,value,HORIZONTAL_ALIGNMENT_LEFT,-1,size,Color(.84,.93,.94))
	func _draw() -> void:
		draw_rect(Rect2(0,0,960,1280),Color(.018,.055,.095))
		label_at("SERBIAN ATLANTEAN ROSTER",Vector2(56,64),30)
		label_at("Original geometry / enlarged inspection views",Vector2(56,98),18)
		if focus_kind >= 0:
			var data = preload("res://serbia.gd")
			label_at(data.STATS[focus_kind].name,Vector2(230,230),29)
			draw_set_transform(Vector2(480,570),0,Vector2.ONE*4.5)
			ROSTER_ART.draw(self,{"kind":focus_kind,"hp":44.0,"visual_armor_max_hp":44.0,"age":6.2,"pos":Vector2.ZERO,"sr_warning":0.0})
			draw_set_transform(Vector2.ZERO)
			label_at("Enlarged 4.5x above / native size below",Vector2(230,830),22)
			ROSTER_ART.draw(self,{"kind":focus_kind,"hp":44.0,"visual_armor_max_hp":44.0,"age":6.2,"pos":Vector2(480,920),"sr_warning":0.0})
			label_at("Authored %d x %d world units" % [data.VISUAL_SIZES[focus_kind].x,data.VISUAL_SIZES[focus_kind].y],Vector2(270,1050),22)
			return
		if damage_stages:
			label_at("ORICHALC BASTION - EXISTING SIX-PLATE FRAMEWORK",Vector2(56,155),21)
			for stage in range(7):
				var p := Vector2(250+(stage%2)*460,270+floorf(stage/2.0)*265)
				var hp := 44.0 if stage == 0 else (6-stage)*44.0/6
				draw_set_transform(p,0,Vector2.ONE*2.5)
				ROSTER_ART.draw_body(self,11,6-stage,Vector2.ZERO,6.2)
				draw_set_transform(Vector2.ZERO)
				label_at("%d plates / %.2f HP" % [6-stage,hp],p+Vector2(-120,115),20)
		else:
			for kind in range(10,14):
				var p := Vector2(245+((kind-10)%2)*470,350+floorf((kind-10)/2.0)*520)
				draw_set_transform(p,0,Vector2.ONE*3.4)
				ROSTER_ART.draw(self,{"kind":kind,"hp":44.0,"visual_armor_max_hp":44.0,"age":6.2,"pos":Vector2.ZERO,"sr_warning":0.0})
				draw_set_transform(Vector2.ZERO)
				label_at(preload("res://serbia.gd").STATS[kind].name,p+Vector2(-155,160),23)
				label_at("ID %d / native width %d" % [kind,preload("res://serbia.gd").VISUAL_SIZES[kind].x],p+Vector2(-120,193),18)

func roster_capture(filename: String) -> void:
	for frame in range(2):
		await get_tree().process_frame
		await RenderingServer.frame_post_draw
	surface.get_texture().get_image().save_png(output.path_join(filename+".png"))

func benchmark(g, size: Vector2i) -> void:
	var times: Array[float] = []
	var peak_shots := 0
	var peak_effects := 0
	for frame in range(240):
		var tick := Time.get_ticks_usec()
		# Synthetic saturation probe uses real salvo caps and the real effect pool.
		if frame%60 == 0:
			for enemy in g.enemies:
				if not enemy.nm_waiting: g.SR_COMBAT.fire(g,enemy.pos,enemy.kind)
		if frame%30 == 0:
			for kind in [10,12,13]: g.spawn_enemy_destruction({"kind":kind,"pos":Vector2(180+(kind-10)*130,450)})
			g.spawn_armor_fragments(Vector2(450,700),6,3,"plasma",true,true,6,true,1.0)
		peak_shots = maxi(peak_shots,g.radial_bullets.size())
		peak_effects = maxi(peak_effects,g.destruction_effects.size()+g.armor_fragments.size())
		g.invulnerable = 1000
		g.step(1.0/60)
		await get_tree().process_frame
		times.append((Time.get_ticks_usec()-tick)/1000.0)
	var total := 0.0
	for value in times: total += value
	times.sort()
	var result := {"size":str(size),"fps":240000.0/total,"p95_ms":times[228],"max_ms":times.back(),"actors":g.enemies.filter(func(e):return not e.nm_waiting).size(),"peak_projectiles":peak_shots,"peak_effects":peak_effects,"gpu":RenderingServer.get_video_adapter_name()}
	performance.append(result)
	print("ROSTER PERFORMANCE ",JSON.stringify(result))

func run() -> void:
	output = "res://build/serbian-roster-qa"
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
	var sizes := [Vector2i(1280,720)] if mcp_preview else [Vector2i(1280,720),Vector2i(1920,1080),Vector2i(720,960)]
	for size in sizes:
		surface.size = size
		var factor := minf(float(size.x)/960,float(size.y)/1280)
		presentation.size = Vector2(960,1280)*factor
		presentation.position = (Vector2(size)-presentation.size)*.5
		for city_id in range(4):
			var g = serbia_game([75,79,86,96][city_id])
			g.reparent(playfield)
			g.start_level()
			for frame in range(240):
				g.invulnerable = 1000
				g.step(1.0/60)
			g.invulnerable = 0
			g.queue_redraw()
			await roster_capture("city-%d-%dx%d" % [city_id,size.x,size.y])
			if city_id == 3 and not mcp_preview and not "--capture-only" in OS.get_cmdline_user_args():
				g.level_time = 6
				if g.waves_spawned == 1: g.spawn_wave()
				await benchmark(g,size)
			for mode in [Window.MODE_WINDOWED,Window.MODE_FULLSCREEN]:
				get_window().mode = mode
				if mode == Window.MODE_WINDOWED: get_window().size = size
				await get_tree().process_frame
				expect(g.W == 900 and g.H == 1200 and not get_window().unresizable,"Window/display mode retains arena and resize support")
			g.free()
		get_window().mode = Window.MODE_WINDOWED
	# Dedicated enlarged sheets document silhouettes, echoes, rotating rings and plates.
	surface.size = Vector2i(960,1280)
	presentation.size = Vector2(960,1280)
	presentation.position = Vector2.ZERO
	var sheet := Specimens.new()
	playfield.add_child(sheet)
	await roster_capture("four-enemy-inspection-sheet")
	for kind in range(10,14):
		sheet.focus_kind = kind
		sheet.queue_redraw()
		await roster_capture(["trident-lancer","orichalc-bastion","nereid-phantom-echoes","atlas-ringcaster"][kind-10])
	sheet.focus_kind = -1
	sheet.damage_stages = true
	sheet.queue_redraw()
	await roster_capture("bastion-seven-armor-stages")
	sheet.free()
	# Actual gameplay damage debris, not only an illustration of the plate states.
	var damaged = serbia_game(96)
	damaged.reparent(playfield)
	damaged.start_level()
	damaged.enemies.assign([actor(damaged,11,12),actor(damaged,12,9),actor(damaged,13,10),actor(damaged,10,8)])
	damaged.apply_enemy_weapon_damage(0,23,1)
	damaged.update_effects(.12)
	damaged.invulnerable = 0
	damaged.queue_redraw()
	await roster_capture("bastion-breaking-plates-gameplay")
	damaged.free()
	var report := FileAccess.open(output.path_join("mcp-report.json" if mcp_preview else ("capture-report.json" if "--capture-only" in OS.get_cmdline_user_args() else "render-report.json")),FileAccess.WRITE)
	report.store_string(JSON.stringify({"checks":checks,"failures":failures,"performance":performance},"\t"))
	print("ROSTER VISUAL QA: %d checks, %d failures" % [checks,failures])
	if mcp_preview:
		var preview := TextureRect.new()
		preview.texture = surface.get_texture()
		preview.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		preview.size = Vector2(540,720)
		add_child(preview)
		return
	get_tree().quit(1 if failures else 0)
