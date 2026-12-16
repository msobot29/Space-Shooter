extends "res://tests/screen_wipe_suite.gd"
@export var mcp_preview := false
var display_records: Array = []

func shot(name_text: String) -> void:
	for frame in range(3):
		await get_tree().process_frame
		await RenderingServer.frame_post_draw
	surface.get_texture().get_image().save_png(output.path_join(name_text+".png"))

func run() -> void:
	output = "res://build/screen-wipe-qa"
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
	for size in [Vector2i(1280,720),Vector2i(1920,1080),Vector2i(720,960)]:
		surface.size = size
		get_tree().root.size = size
		var fit := minf(size.x/960.0,size.y/1280.0)
		presentation.size = Vector2(960,1280)*fit
		presentation.position = (Vector2(size)-presentation.size)*.5
		var g = serbia_game(96)
		g.reparent(playfield)
		g.start_level()
		g.step(3)
		arm(g)
		await shot("dense-%dx%d" % [size.x,size.y])
		press(g,KEY_G)
		var cpu: Array = []
		var frames: Array = []
		var last := Time.get_ticks_usec()
		for frame in range(90):
			var tick := Time.get_ticks_usec()
			g.step(1.0/60)
			cpu.append((Time.get_ticks_usec()-tick)/1000.0)
			await get_tree().process_frame
			await RenderingServer.frame_post_draw
			var now := Time.get_ticks_usec()
			frames.append((now-last)/1000.0)
			last = now
			if frame == 10:
				surface.get_texture().get_image().save_png(output.path_join("wave-%dx%d.png" % [size.x,size.y]))
				last = Time.get_ticks_usec() # Exclude PNG encoding from gameplay timings.
		cpu.sort()
		frames.sort()
		var average := 0.0
		for ms in frames: average += float(ms)/frames.size()
		display_records.append({"size":str(size),"gpu":RenderingServer.get_video_adapter_name(),"samples":90,"average_fps":1000/average,"minimum_observed_fps":1000/float(frames.back()),"frame_p95_ms":frames[85],"max_frame_ms":frames.back(),"cpu_step_max_ms":cpu.back(),"cpu_step_p95_ms":cpu[85],"max_kills_per_frame":g.debug_wipe.max_kills_in_frame,"nodes":Performance.get_monitor(Performance.OBJECT_NODE_COUNT)})
		expect(g.debug_wipe.max_kills_in_frame <= 3,"Rendered destruction remains bounded")
		g.free()
	var report := FileAccess.open(output.path_join("mcp-render-report.json" if mcp_preview else "render-report.json"),FileAccess.WRITE)
	report.store_string(JSON.stringify({"checks":checks,"failures":failures,"displays":display_records},"\t"))
	print("SCREEN WIPE RENDER: ",JSON.stringify(display_records))
	if mcp_preview:
		var preview := TextureRect.new()
		preview.texture = surface.get_texture()
		preview.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		preview.size = Vector2(540,720)
		add_child(preview)
		return
	get_tree().quit(1 if failures else 0)
