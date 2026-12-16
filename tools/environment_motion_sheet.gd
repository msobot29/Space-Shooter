extends SceneTree
class Sheet extends Node2D:
	var textures: Array[Texture2D] = []
	const LABELS := ["CROATIA / ZADAR","BOSNIA / MOSTAR","PODGORICA","MACEDONIA / OHRID","SERBIA / KRAGUJEVAC"]
	func _draw() -> void:
		draw_rect(Rect2(0,0,1600,950),Color(.025,.035,.05))
		for row in range(2):
			draw_string(ThemeDB.fallback_font,Vector2(12,row*475+22),"BEFORE" if row==0 else "AFTER / subtle background motion",HORIZONTAL_ALIGNMENT_LEFT,-1,18,Color.WHITE)
			for col in range(5):
				draw_string(ThemeDB.fallback_font,Vector2(col*320+10,row*475+45),LABELS[col],HORIZONTAL_ALIGNMENT_LEFT,-1,14,Color.WHITE)
				draw_texture_rect(textures[row*5+col],Rect2(col*320+8,row*475+55,304,405),false)
func _initialize() -> void: run.call_deferred()
func run() -> void:
	var vp := SubViewport.new()
	vp.size = Vector2i(1600,950)
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(vp)
	var sheet := Sheet.new()
	for tag in ["before","after"]:
		for city in ["zadar","mostar","podgorica","ohrid","kragujevac"]:
			sheet.textures.append(ImageTexture.create_from_image(Image.load_from_file("res://build/environment-motion-qa/%s-%s-060.png"%[tag,city])))
	vp.add_child(sheet)
	await process_frame
	await RenderingServer.frame_post_draw
	vp.get_texture().get_image().save_png("res://build/environment-motion-qa/regional-preview.png")
	quit()
