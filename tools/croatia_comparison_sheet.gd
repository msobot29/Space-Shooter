extends SceneTree
const OUT := "res://build/croatia-final-qa/"
class Board extends Node2D:
	var labels: Array[String] = []
	var paths: Array[String] = []
	var textures: Array[Texture2D] = []
	var title := ""
	func _draw() -> void:
		draw_rect(Rect2(0,0,330*labels.size(),520),Color(.025,.035,.055))
		draw_string(ThemeDB.fallback_font,Vector2(16,28),title,HORIZONTAL_ALIGNMENT_LEFT,-1,20,Color.WHITE)
		for i in range(labels.size()):
			draw_string(ThemeDB.fallback_font,Vector2(i*330+12,58),labels[i],HORIZONTAL_ALIGNMENT_LEFT,-1,18,Color.WHITE)
			draw_texture_rect(textures[i],Rect2(i*330+12,72,306,408),false)
func _initialize() -> void: run.call_deferred()
func run() -> void:
	var reference_vp := SubViewport.new()
	reference_vp.size = Vector2i(768,1024)
	reference_vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(reference_vp)
	var g = preload("res://tests/croatia_art_capture.gd").Shot.new()
	g.font = ThemeDB.fallback_font
	g.scale = Vector2.ONE*g.DESIGN_TO_GAME_SCALE
	g.reset_bindings()
	g.state = "playing"
	g.level = 28
	g.scenery_time = 4
	g.level_time = 20
	g.player_x = 360
	g.city_route.assign([0,1,2,3,4,5,6,8,9,7])
	g.spawn_wave()
	for e in g.enemies:
		e.pos = e.target
		e.age = 4.0
	reference_vp.add_child(g)
	g.queue_redraw()
	await process_frame
	await RenderingServer.frame_post_draw
	reference_vp.get_texture().get_image().save_png(OUT+"reference-mostar.png")
	reference_vp.free()
	for city in ["zadar","rijeka","split","osijek","zagreb"]:
		var before := Image.load_from_file(OUT+"before-"+city+".png")
		var after := Image.load_from_file(OUT+"after-"+city+".png")
		var pair := Image.create(1536,1024,false,Image.FORMAT_RGBA8)
		pair.blit_rect(before,Rect2i(0,0,768,1024),Vector2i.ZERO)
		pair.blit_rect(after,Rect2i(0,0,768,1024),Vector2i(768,0))
		pair.save_png(OUT+"comparison-"+city+".png")
	for reference in [false,true]:
		var vp := SubViewport.new()
		var b := Board.new()
		b.labels.assign(["ZADAR","RIJEKA","SPLIT","OSIJEK","ZAGREB"])
		b.paths.assign(["after-zadar","after-rijeka","after-split","after-osijek","after-zagreb"])
		if reference:
			b.labels.push_front("MOSTAR / approved reference")
			b.paths.push_front("reference-mostar")
		b.title = "ADRIATIC UPRISING / Croatia final environments" + (" / Mostar comparison" if reference else "")
		for path in b.paths: b.textures.append(ImageTexture.create_from_image(Image.load_from_file(OUT+path+".png")))
		vp.size = Vector2i(b.labels.size()*330,520)
		vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
		root.add_child(vp)
		vp.add_child(b)
		await process_frame
		await RenderingServer.frame_post_draw
		vp.get_texture().get_image().save_png(OUT+("mostar-croatia-comparison.png" if reference else "five-city-comparison.png"))
		vp.free()
	print("CROATIA COMPARISON SHEETS COMPLETE; before left / after right")
	quit()
