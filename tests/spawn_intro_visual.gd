extends "res://tests/spawn_intro_suite.gd"
@export var mcp_preview := false
func shot(g, name_text: String) -> void:
	g.invulnerable = 0
	g.queue_redraw()
	for frame in range(3):
		await get_tree().process_frame
		await RenderingServer.frame_post_draw
	surface.get_texture().get_image().save_png(output.path_join(name_text+".png"))

func run() -> void:
	output = "res://build/spawn-intro-qa"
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
	for size in ([Vector2i(1280,720)] if mcp_preview else [Vector2i(1280,720),Vector2i(1920,1080),Vector2i(720,960)]):
		surface.size = size
		var factor := minf(float(size.x)/960,float(size.y)/1280)
		presentation.size = Vector2(960,1280)*factor
		presentation.position = (Vector2(size)-presentation.size)*.5
		for lv in [12,14,79,86,51]:
			var g = serbia_game(lv) if lv >= 72 else traced(lv)
			g.reparent(playfield)
			g.W = 900
			g.H = 1200
			g.PLAYER_Y = 960
			g.scale = Vector2.ONE*g.DESIGN_TO_GAME_SCALE
			g.city_route.assign([1,2,0,3,4,5,6,8,9,7])
			g.enter_level()
			g.level_transition_time = .9
			if lv == 51:
				g.state = "podgorica_intro"
				g.podgorica_intro_stage = -1
				g.podgorica_intro_time = 1.75
			await shot(g,"intro-level-%d-%dx%d" % [lv,size.x,size.y])
			expect(g.level_intro_view.visible,"Shared intro visible for actual city / operation")
			expect(g.level_intro_view.panel.size.x <= g.W-60,"Panel stays inside world padding")
			if lv == 12:
				for mode in [Window.MODE_WINDOWED,Window.MODE_FULLSCREEN,Window.MODE_EXCLUSIVE_FULLSCREEN]:
					get_window().mode = mode
					if mode == Window.MODE_WINDOWED: get_window().size = size
					await get_tree().process_frame
					expect(g.W == 900 and g.H == 1200 and not get_window().unresizable,"Display changes preserve gameplay geometry and resizable window")
			g.free()
		get_window().mode = Window.MODE_WINDOWED
	var report := FileAccess.open(output.path_join("mcp-ui-report.json" if mcp_preview else "ui-render-report.json"),FileAccess.WRITE)
	report.store_string(JSON.stringify({"checks":checks,"failures":failures},"\t"))
	print("INTRO VISUAL QA: %d checks, %d failures" % [checks,failures])
	if mcp_preview:
		var preview := TextureRect.new()
		preview.texture = surface.get_texture()
		preview.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		preview.size = Vector2(960,540)
		add_child(preview)
		return
	get_tree().quit(1 if failures else 0)
