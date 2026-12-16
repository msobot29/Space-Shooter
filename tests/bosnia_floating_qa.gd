extends SceneTree
## Actual game renderer, accelerated full scroll cycles, no player profile writes.
const CAPTURE = preload("res://tests/bosnia_art_capture.gd")
const NAMES := ["mostar","neum","banja_luka","tuzla","sarajevo"]
const PERIODS := [1260.0,1560.0,1920.0,1800.0,1680.0]
func _initialize() -> void: run.call_deferred()
func run() -> void:
	var before := "--before" in OS.get_cmdline_user_args()
	var label := "before" if before else "after"
	var vp := SubViewport.new()
	vp.size = Vector2i(768,1024)
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(vp)
	var checks := 0
	for city in range(5):
		var g = CAPTURE.Shot.new()
		g.mode = "gameplay"
		g.font = ThemeDB.fallback_font
		g.scale = Vector2.ONE*g.DESIGN_TO_GAME_SCALE
		g.reset_bindings()
		g.state = "playing"
		g.level = [28,33,38,43,48][city]
		g.city_route.assign([0,1,2,3,4,5,6,8,9,7])
		g.player_x = 360
		g.level_time = 20
		g.waves_spawned = 1
		g.spawn_wave()
		for e in g.enemies:
			e.pos = e.target
			e.age = 4.0
		vp.add_child(g)
		var duration: float = PERIODS[city]/(48.0 if city==1 else 22.0)
		var frames := ceili(duration/.1)+1 if not before else 1
		var milestones: Array = []
		for n in range(9): milestones.append(roundi(float(n)*(frames-1)/8))
		for frame in range(frames):
			if not before:
				# One complete ORIGINAL clock wrap, not merely the smaller texture tile.
				var scroll: float = [g.bg_scroll_far,g.neum_coast_scroll,g.banja_fort_scroll,g.tuzla_industry_scroll,g.sarajevo_roof_scroll][city]
				var period: float = PERIODS[city]/maxi(1,roundi(PERIODS[city]/960))
				var anchors: Array = g.BOSNIA_ART.FIRE_ANCHORS[NAMES[city]]
				for tile_index in range(-1,3):
					var origin := Vector2(0,tile_index*period+fposmod(scroll,period))
					for anchor in anchors:
						var actual: Vector2 = g.BOSNIA_ART.fire_position(origin,Vector2(g.W,period),anchor)
						var local := (actual-origin)/Vector2(g.W,period)
						assert(local.is_equal_approx(anchor))
						checks += 1
			g.queue_redraw()
			await process_frame
			await RenderingServer.frame_post_draw
			if frame in milestones:
				var step := milestones.find(frame)
				vp.get_texture().get_image().save_png("res://build/bosnia-floating-qa/%s-%s-phase-%02d.png"%[label,NAMES[city],step])
			g.update_scenery(.1)
		print("FLOATING QA ",label," city=",NAMES[city]," level=",g.level," wave=",g.waves_spawned," simulated_seconds=",frames*.1," original_cycle_seconds=",duration," rendered_frames=",frames)
		g.free()
	print("FLOATING QA COMPLETE anchors_checked=",checks)
	quit()
