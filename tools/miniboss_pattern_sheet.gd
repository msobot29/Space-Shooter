extends SceneTree
class Sheet extends Node2D:
	var ids: Array=[]
	var region := ""
	var cache: Dictionary={}
	func tex(path: String) -> Texture2D:
		if not cache.has(path): cache[path]=ImageTexture.create_from_image(Image.load_from_file(path))
		return cache[path]
	func _draw() -> void:
		var font:=ThemeDB.fallback_font
		draw_rect(Rect2(0,0,1600,1760),Color(.025,.045,.065))
		draw_string(font,Vector2(25,42),"ADRIATIC UPRISING / "+region+" / UNIQUE MINIBOSS PATTERNS",HORIZONTAL_ALIGNMENT_LEFT,-1,27)
		for item in [[220,"DANGER / GATE TELL"],[610,"PATTERN / EARLY"],[1110,"PATTERN / APPROACH"]]:
			draw_string(font,Vector2(item[0],85),item[1],HORIZONTAL_ALIGNMENT_LEFT,-1,21,Color(.48,.82,.76))
		for row in range(4):
			var id: String=ids[row]
			var y:=110+row*410
			draw_rect(Rect2(15,y,1570,398),Color(.06,.08,.10))
			draw_string(font,Vector2(30,y+50),id.to_upper().replace("_"," "),HORIZONTAL_ALIGNMENT_LEFT,-1,20)
			var prefix: String="res://build/miniboss-pattern-qa/"+id
			draw_texture_rect_region(tex(prefix+"-danger.png"),Rect2(220,y+10,300,375),Rect2(300,180,360,450))
			draw_texture_rect_region(tex(prefix+"-pattern.png"),Rect2(600,y+10,440,366.67),Rect2(0,250,960,800))
			draw_texture_rect_region(tex(prefix+"-approach.png"),Rect2(1100,y+10,440,366.67),Rect2(0,470,960,800))
func _initialize() -> void: run.call_deferred()
func run() -> void:
	for region in ["croatia","bosnia"]:
		var vp:=SubViewport.new()
		vp.size=Vector2i(1600,1760)
		vp.render_target_update_mode=SubViewport.UPDATE_ALWAYS
		root.add_child(vp)
		var sheet:=Sheet.new()
		sheet.region=region.to_upper()
		sheet.ids=["zadar","rijeka","split","osijek"] if region=="croatia" else ["mostar","neum","banja_luka","tuzla"]
		vp.add_child(sheet)
		await process_frame
		await RenderingServer.frame_post_draw
		vp.get_texture().get_image().save_png("res://build/miniboss-pattern-qa/"+region+"-patterns.png")
		vp.free()
	quit()
