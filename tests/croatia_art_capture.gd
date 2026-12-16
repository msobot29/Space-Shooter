extends SceneTree
## Isolated actual main renderer; never enters startup or player save paths.
class Shot extends "res://main.gd":
	func _ready() -> void: set_process(false)
	func _process(_delta: float) -> void: pass
	func _notification(_what: int) -> void: pass
	func save_campaign_checkpoint(_checkpoint: String = "playing") -> void: pass
	func save_high_scores() -> void: pass

const OUT := "res://build/croatia-final-qa/"
const NAMES := ["zadar","rijeka","split","osijek","zagreb"]
const LEVELS := [3,8,13,18,25]
const PERIODS := [1200.0,1620.0,1740.0,1920.0,1800.0]
const SPEEDS := [22.0,46.0,44.0,43.0,43.0]
func _initialize() -> void: run.call_deferred()
func capture(vp: SubViewport, name: String) -> void:
	await process_frame
	await RenderingServer.frame_post_draw
	assert(vp.get_texture().get_image().save_png(OUT+name+".png")==OK)
func run() -> void:
	var args := OS.get_cmdline_user_args()
	var before := "--before" in args
	var tag := "before" if before else "after"
	var vp := SubViewport.new()
	vp.size = Vector2i(768,1024)
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(vp)
	var display := TextureRect.new()
	display.texture = vp.get_texture()
	display.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	display.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	root.add_child(display)
	display.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	print("DEVICE ",RenderingServer.get_video_adapter_name()," renderer=",RenderingServer.get_current_rendering_method())
	for city in range(5):
		var g := Shot.new()
		g.font = ThemeDB.fallback_font
		g.scale = Vector2.ONE*g.DESIGN_TO_GAME_SCALE
		g.reset_bindings()
		g.state = "playing"
		g.city_route.assign([0,1,2,3,4])
		g.level = LEVELS[city]
		g.player_x = 360
		g.level_time = 20
		g.scenery_time = 4
		g.waves_spawned = 1
		g.spawn_wave()
		for e in g.enemies:
			e.pos = e.target
			e.age = 4.0
		g.enemy_bullets.assign([Vector2(160,650),Vector2(360,600),Vector2(530,690)])
		g.fire_weapon()
		if city == 4:
			g.launch_boss()
			g.boss.pos = Vector2(360,290)
			g.state = "playing"
		vp.add_child(g)
		g.queue_redraw()
		await capture(vp,"%s-%s"%[tag,NAMES[city]])
		var samples: Array[float] = []
		for frame in range(140):
			var start := Time.get_ticks_usec()
			g.update_scenery(1.0/60)
			g.queue_redraw()
			await process_frame
			await RenderingServer.frame_post_draw
			if frame >= 20: samples.append((Time.get_ticks_usec()-start)/1000.0)
		samples.sort()
		print("PROFILE ",tag," ",NAMES[city]," median_ms=",samples[60]," p95_ms=",samples[114]," fps=",Engine.get_frames_per_second())
		if not before:
			var frames := ceili(PERIODS[city]/SPEEDS[city]/.1)+1
			var milestones: Array[int] = []
			for n in range(9): milestones.append(roundi(float(n)*(frames-1)/8))
			for frame in range(frames):
				g.update_scenery(.1)
				g.queue_redraw()
				await process_frame
				await RenderingServer.frame_post_draw
				if frame in milestones:
					await capture(vp,"after-%s-cycle-%02d"%[NAMES[city],milestones.find(frame)])
			print("CYCLE ",NAMES[city]," frames=",frames," simulated_seconds=",frames*.1)
			var old_mode := DisplayServer.window_get_mode()
			for fullscreen in [false,true]:
				DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN if fullscreen else DisplayServer.WINDOW_MODE_WINDOWED)
				if not fullscreen: DisplayServer.window_set_size(Vector2i(720,960))
				await process_frame
				display.size = Vector2(root.size)
				g.queue_redraw()
				await capture(vp,"after-%s-%s"%[NAMES[city],"fullscreen" if fullscreen else "windowed"])
				await RenderingServer.frame_post_draw
				root.get_texture().get_image().save_png(OUT+"display-%s-%s.png"%[NAMES[city],"fullscreen" if fullscreen else "windowed"])
				print("DISPLAY ",NAMES[city]," requested=",fullscreen," actual_mode=",DisplayServer.window_get_mode()," window=",DisplayServer.window_get_size())
			DisplayServer.window_set_mode(old_mode)
		g.free()
	print("CROATIA CAPTURE COMPLETE ",tag)
	quit()
