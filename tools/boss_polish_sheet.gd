extends SceneTree
class Sheet extends Node2D:
	var ids: Array=[]
	var region := ""
	var textures := {}
	func tex(path: String) -> Texture2D:
		if not textures.has(path): textures[path]=ImageTexture.create_from_image(Image.load_from_file(path))
		return textures[path]
	func _draw() -> void:
		var font:=ThemeDB.fallback_font
		draw_rect(Rect2(0,0,1600,1480),Color(.025,.045,.06))
		draw_string(font,Vector2(25,45),"ADRIATIC UPRISING / "+region+" / ORGANIC BOSS POLISH",HORIZONTAL_ALIGNMENT_LEFT,-1,28)
		for item in [[245,"BEFORE"],[585,"AFTER / IDLE A"],[925,"AFTER / IDLE B"],[1300,"PILOT DETAIL"]]:
			draw_string(font,Vector2(item[0],85),item[1],HORIZONTAL_ALIGNMENT_LEFT,-1,21,Color(.5,.8,.85))
		for row in range(4):
			var id: String=ids[row]
			var y:=110+row*340
			draw_rect(Rect2(15,y,1570,325),Color(.06,.08,.10))
			draw_string(font,Vector2(30,y+50),id.to_upper().replace("_"," "),HORIZONTAL_ALIGNMENT_LEFT,-1,21)
			for item in [["before",0,230],["after",0,570],["after",2,910]]:
				var path: String="res://build/boss-polish-qa/%s-%s-idle%d.png"%[item[0],id,item[1]]
				draw_texture_rect_region(tex(path),Rect2(item[2],y+12,300,300),Rect2(330,215,300,300))
			draw_texture_rect(tex("res://assets/minibosses/pilot.png"),Rect2(1300,y+35,170,220),false)
func _initialize() -> void: run.call_deferred()
func run() -> void:
	for region in ["croatia","bosnia"]:
		var vp:=SubViewport.new()
		vp.size=Vector2i(1600,1480)
		vp.render_target_update_mode=SubViewport.UPDATE_ALWAYS
		root.add_child(vp)
		var sheet:=Sheet.new()
		sheet.region=region.to_upper()
		sheet.ids=["zadar","rijeka","split","osijek"] if region=="croatia" else ["mostar","neum","banja_luka","tuzla"]
		vp.add_child(sheet)
		await process_frame
		await RenderingServer.frame_post_draw
		vp.get_texture().get_image().save_png("res://build/boss-polish-qa/"+region+"-polish.png")
		vp.free()
	quit()
