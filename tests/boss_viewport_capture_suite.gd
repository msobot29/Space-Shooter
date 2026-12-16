extends "res://tests/boss_viewport_suite.gd"

func run() -> void:
	output = "res://build/boss-viewport-qa"
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(output))
	var tag := "before" if "--before" in OS.get_cmdline_user_args() else "after"
	playfield = SubViewport.new()
	playfield.size = Vector2i(960,1280)
	playfield.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(playfield)
	for number in [5,10,15,20,25,30,35,40,45,50,56,61,66,71]:
		var g := traced(1)
		debug_start(g,number)
		g.reparent(playfield)
		g.scale = Vector2.ONE*g.DESIGN_TO_GAME_SCALE
		g.video_geometry_dirty = 0.0
		g.video_last_observed_size = get_window().size
		g.video_last_observed_position = get_window().position
		g.video_last_observed_screen = get_window().current_screen
		g.video_last_observed_mode = get_window().mode
		g.sync_playfield_width()
		g.reset_player_spawn_position()
		g.enemies.clear()
		g.begin_boss_intro()
		g.step(g.BOSS_INTRO_SECONDS+.01)
		g.boss.pos = Vector2(g.W*.5,maxf(330 if number == 71 else 290,175+g.boss_shield_axes().y))
		g.boss.prev_pos = g.boss.pos
		g.boss_phase = 3 if number == 71 else 1
		g.invulnerable = 0.0
		g.queue_redraw()
		await get_tree().process_frame
		await RenderingServer.frame_post_draw
		playfield.get_texture().get_image().save_png(output.path_join("%s-level%d.png" % [tag,number]))
		if number >= 52:
			var key := 33 if number == 71 else int((number-52)/5)
			print("BOSS MESH level=",number," bounds=",g.MACEDONIA.boss_meshes[key].get_aabb())
		g.free()
	print("BOSS CAPTURES ",tag)
	get_tree().quit()
