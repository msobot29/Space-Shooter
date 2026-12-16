extends SceneTree
class Sheet extends Node2D:
	var textures: Array[Texture2D]=[]
	const IDS := ["zadar","rijeka","split","osijek","mostar","neum","banja_luka","tuzla"]
	func _draw() -> void:
		var font:=ThemeDB.fallback_font
		draw_rect(Rect2(0,0,1600,920),Color(.025,.045,.065))
		draw_string(font,Vector2(25,35),"MINIBOSS PREPARATION / NO DECORATIVE RINGS / SHIELD OFF",HORIZONTAL_ALIGNMENT_LEFT,-1,25)
		for i in range(8):
			var x:=float(i%4)*400
			var y:=70.0+floorf(i/4.0)*420
			draw_string(font,Vector2(x+30,y),IDS[i].to_upper().replace("_"," "),HORIZONTAL_ALIGNMENT_LEFT,-1,21)
			draw_texture_rect_region(textures[i],Rect2(x+40,y+15,320,360),Rect2(320,205,320,360))
func _initialize() -> void: run.call_deferred()
func run() -> void:
	var vp:=SubViewport.new()
	vp.size=Vector2i(1600,920)
	vp.render_target_update_mode=SubViewport.UPDATE_ALWAYS
	root.add_child(vp)
	var sheet:=Sheet.new()
	for id in Sheet.IDS:
		sheet.textures.append(ImageTexture.create_from_image(Image.load_from_file("res://build/miniboss-effect-removal-qa/"+id+"-warning-no-shield.png")))
	vp.add_child(sheet)
	await process_frame
	await RenderingServer.frame_post_draw
	vp.get_texture().get_image().save_png("res://build/miniboss-effect-removal-qa/all-minibosses-no-decoration.png")
	quit()
