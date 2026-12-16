extends SceneTree
## Reproducible presentation-only contact sheets; never starts a campaign/save.
class Sheet extends "res://main.gd":
	var city := 0
	func _ready() -> void:
		W = 960.0
		set_process(false)
	func _draw() -> void:
		match city:
			0: draw_zadar_background()
			1: draw_rijeka_background()
			2: draw_split_background()
			3: draw_osijek_background()
			4: draw_zagreb_background()
		# Same grading used before gameplay is drawn in the live scene.
		if has_method("draw_croatian_atmosphere"): call("draw_croatian_atmosphere")
		for row in range(3):
			for col in range(5):
				var p := Vector2(140+col*170,250+row*225)
				match col:
					0: draw_jellyfish_25d(p,.25,-.25,.78)
					1: draw_crab_25d(p,-1,0,.62,0)
					2: draw_eel_25d(p,2,1,.75)
					3: draw_crab_25d(p,3,3,.82,0)
					4: draw_crab_25d(p,6,6,.82,0)
			FINAL_LOOK.projectile(self,{"pos":Vector2(390,350+row*225),"velocity":Vector2(0,-600),"weapon":0})
			var shot := Vector2(570,350+row*225)
			draw_circle(shot,8,Color(.04,.045,.09))
			draw_circle(shot,6.5,Color(1,.30,.16))
			draw_circle(shot-Vector2.ONE,2.6,Color(1,.92,.60))
		draw_player_ship_25d(Vector2(480,1100))
		draw_weapon_pickup_ship(Vector2(240,1000),2,Color(.4,1,.6))
func _initialize() -> void: run.call_deferred()
func run() -> void:
	var tag := "after"
	if "--before" in OS.get_cmdline_user_args(): tag = "before"
	var vp := SubViewport.new()
	vp.size = Vector2i(960,1280)
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(vp)
	var sheet := Sheet.new()
	vp.add_child(sheet)
	for city in range(5):
		sheet.city = city
		sheet.queue_redraw()
		await process_frame
		await RenderingServer.frame_post_draw
		var img := vp.get_texture().get_image()
		img.save_png("res://build/art-director-pass/%s-%s.png"%[tag,["zadar","rijeka","split","osijek","zagreb"][city]])
		if "--profile" in OS.get_cmdline_user_args():
			var samples: Array[float] = []
			for frame in range(70):
				var start := Time.get_ticks_usec()
				sheet.queue_redraw()
				await process_frame
				await RenderingServer.frame_post_draw
				if frame >= 10: samples.append((Time.get_ticks_usec()-start)/1000.0)
			samples.sort()
			print("FRAME PACING ",tag," city=",city," median_ms=",samples[30]," p95_ms=",samples[57])
	print("ART CAPTURE ",tag," complete: five Croatian environments")
	quit()
