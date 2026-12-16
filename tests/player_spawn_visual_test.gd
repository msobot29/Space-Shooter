extends SceneTree

const MAIN := preload("res://main.tscn")
var checks := 0
var failures := 0
var surface: SubViewport
var playfield: SubViewport
var presentation: TextureRect

func expect(ok: bool, label: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		push_error("PLAYER SPAWN QA: " + label)

func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	var output := "res://build/player-spawn-qa"
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(output))
	surface = SubViewport.new()
	surface.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(surface)
	playfield = SubViewport.new()
	playfield.size = Vector2i(960,1280)
	playfield.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(playfield)
	presentation = TextureRect.new()
	presentation.texture = playfield.get_texture()
	presentation.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	surface.add_child(presentation)
	for display_size in [Vector2i(720,960),Vector2i(960,1280),Vector2i(1080,1920)]:
		surface.size = display_size
		var fit := minf(float(display_size.x)/960.0,float(display_size.y)/1280.0)
		presentation.position = (Vector2(display_size)-Vector2(960,1280)*fit)*0.5
		presentation.size = Vector2(960,1280)*fit
		for fixture in [{"name":"rijeka-level6","level":6,"city":1},{"name":"ohrid-level56","level":56,"city":0}]:
			var g = MAIN.instantiate()
			playfield.add_child(g)
			await process_frame
			g.debug_run = true # Isolated fixture: never writes campaign progress.
			g.level = int(fixture["level"])
			g.city_route.assign([0,1,2,3,4,5,6,8,9,7])
			if g.level >= 52:
				g.nm_route.assign([0,1,2,3])
				g.nm_completed = int((g.level-52)/5)
				g.nm_story_done = true
				g.nm_weapons_unlocked = true
			g.start_level()
			g.invulnerable = 1000.0
			for frame in range(120):
				await process_frame
			expect(is_equal_approx(g.player_x,g.W*0.5),"%s start is horizontally centered at %s" % [fixture.name,display_size])
			expect(is_equal_approx(g.PLAYER_Y,g.H*0.8),"%s start uses 80%% of world height at %s" % [fixture.name,display_size])
			g.invulnerable = 0.0
			g.queue_redraw()
			for frame in range(3): await RenderingServer.frame_post_draw
			var filename := "%s-%dx%d.png" % [fixture.name,display_size.x,display_size.y]
			surface.get_texture().get_image().save_png(output.path_join(filename))
			g.free()
	print("PLAYER SPAWN QA: %d checks, %d failures" % [checks,failures])
	quit(1 if failures else 0)
