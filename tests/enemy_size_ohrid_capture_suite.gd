extends "res://tests/nm_readability_suite.gd"
func run() -> void:
	output = "res://build/enemy-size-qa"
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
	surface.add_child(presentation)
	var factor := 0.5625
	presentation.position = (Vector2(1280,720)-Vector2(960,1280)*factor)/2
	presentation.size = Vector2(960,1280)*factor
	var g = traced(1)
	launch_default(g,56)
	g.apply_debug_weapon(4)
	g.reparent(playfield)
	for frame in range(391):
		g.invulnerable = 1000
		g.step(1.0/60)
		await get_tree().process_frame
	await capture_size_pair(g,"level56-wave2-1280x720")
	g.free()
	get_tree().quit()
