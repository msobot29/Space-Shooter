extends "res://tests/bosnia_flow_suite.gd"
@export var mcp_preview := false
func shot(g, name_text: String) -> void:
	g.invulnerable = 0
	g.queue_redraw()
	for frame in range(3):
		await get_tree().process_frame
		await RenderingServer.frame_post_draw
	surface.get_texture().get_image().save_png(output.path_join(name_text+".png"))

func run() -> void:
	output = "res://build/bosnia-flow-qa"
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(output))
	surface = SubViewport.new()
	surface.size = Vector2i(1280,720)
	surface.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(surface)
	playfield = SubViewport.new()
	playfield.size = Vector2i(960,1280)
	playfield.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(playfield)
	presentation = TextureRect.new()
	presentation.texture = playfield.get_texture()
	presentation.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	presentation.size = Vector2(540,720)
	presentation.position = Vector2(370,0)
	surface.add_child(presentation)
	var g = bosnia_entry()
	g.reparent(playfield)
	g.W = 900
	g.H = 1200
	g.PLAYER_Y = 960
	g.scale = Vector2.ONE*g.DESIGN_TO_GAME_SCALE
	await shot(g,"bosnia-map-four-available-sarajevo-locked")
	choose(g,5)
	g.invulnerable = 1000
	g.step(2)
	await shot(g,"mostar-level26-wave1")
	expect(g.state == "playing" and g.level == 26 and g.waves_spawned == 1 and g.city_blocks_completed == 5,"Rendered Level26 has actual combat, no premature Shop")
	expect(drive_block(g,30,5),"Rendered normal Mostar block completes")
	press(g,KEY_ENTER)
	await shot(g,"bosnia-map-mostar-liberated")
	for id in [6,8,9]:
		choose(g,id)
		expect(drive_block(g,g.level+4,id),"Rendered next city block completes")
		press(g,KEY_ENTER)
	await shot(g,"bosnia-map-sarajevo-unlocked")
	expect(g.state == "city_select" and g.city_selectable(7) and g.city_blocks_completed == 9,"Rendered Sarajevo unlock follows four real victories")
	var report := FileAccess.open(output.path_join("mcp-report.json" if mcp_preview else "render-report.json"),FileAccess.WRITE)
	report.store_string(JSON.stringify({"checks":checks,"failures":failures},"\t"))
	print("BOSNIA VISUAL QA: %d checks, %d failures" % [checks,failures])
	if mcp_preview:
		var preview := TextureRect.new()
		preview.texture = surface.get_texture()
		preview.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		preview.size = Vector2(960,540)
		add_child(preview)
		g.set_process(false)
		return
	g.free()
	get_tree().quit(1 if failures else 0)
