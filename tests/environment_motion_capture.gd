extends SceneTree
class Shot extends "res://main.gd":
	func _ready() -> void: set_process(false)
	func _process(_delta: float) -> void: pass
	func _notification(_what: int) -> void: pass
	func save_campaign_checkpoint(_checkpoint: String = "playing") -> void: pass
	func save_high_scores() -> void: pass
	func save_video_settings() -> void: pass
const CASES := {"zadar":3,"split":13,"osijek":18,"mostar":28,"banja_luka":38,"podgorica":51,"ohrid":53,"skopje":68,"nis":74,"kragujevac":88}
const OUT := "res://build/environment-motion-qa/"
func _initialize() -> void: run.call_deferred()
func run() -> void:
	var tag := "before" if "--before" in OS.get_cmdline_user_args() else "after"
	var only := ""
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--only="): only = arg.trim_prefix("--only=")
	var vp := SubViewport.new()
	vp.size = Vector2i(768,1024)
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(vp)
	print("DEVICE ",RenderingServer.get_video_adapter_name())
	for subject in CASES:
		if not only.is_empty() and subject not in only.split(","): continue
		var g := Shot.new()
		g.font = ThemeDB.fallback_font
		g.reset_bindings()
		g.scale = Vector2.ONE*g.DESIGN_TO_GAME_SCALE
		g.level = CASES[subject]
		g.state = "playing"
		g.city_route.assign([0,1,2,3,4,5,6,8,9,7])
		g.nm_route.assign([0,1,2,3])
		g.sr_route.assign([0,1,2,3])
		g.player_x = 360
		g.scenery_time = 6
		g.level_time = 10
		g.spawn_wave()
		for e in g.enemies:
			e.pos = e.target
			e.age = 4.0
		g.enemy_bullets.assign([Vector2(180,650),Vector2(370,550),Vector2(530,710)])
		g.fire_weapon()
		vp.add_child(g)
		var samples: Array[float] = []
		for frame in range(100):
			var start := Time.get_ticks_usec()
			g.update_scenery(1.0/60)
			g.queue_redraw()
			await process_frame
			await RenderingServer.frame_post_draw
			if frame >= 20: samples.append((Time.get_ticks_usec()-start)/1000.0)
			if frame in [20,60,99]:
				vp.get_texture().get_image().save_png(OUT+"%s-%s-%03d.png"%[tag,subject,frame])
		samples.sort()
		print("PROFILE ",tag," ",subject," level=",g.level," median_ms=",samples[40]," p95_ms=",samples[76]," fps=",Engine.get_frames_per_second())
		g.free()
	print("ENVIRONMENT MOTION CAPTURE COMPLETE ",tag)
	quit()
