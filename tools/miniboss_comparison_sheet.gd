extends SceneTree
class Board extends Node2D:
	var ids: Array = []
	var title := ""
	var cache: Dictionary = {}
	func tex(path: String) -> Texture2D:
		if not cache.has(path): cache[path]=ImageTexture.create_from_image(Image.load_from_file(path))
		return cache[path]
	func _draw() -> void:
		var font := ThemeDB.fallback_font
		draw_rect(Rect2(0,0,1600,1480),Color(.025,.045,.065))
		draw_string(font,Vector2(35,45),title,HORIZONTAL_ALIGNMENT_LEFT,-1,30,Color(.9,.95,1))
		for column in [[50,"CITY / LEVEL"],[280,"BEFORE"],[600,"AFTER"],[940,"SPRITE"],[1270,"GAMEPLAY"]]:
			draw_string(font,Vector2(column[0],83),column[1],HORIZONTAL_ALIGNMENT_LEFT,-1,20,Color(.48,.8,.84))
		for row in range(ids.size()):
			var id: String = ids[row]
			var top := 105+row*340
			draw_rect(Rect2(20,top,1560,326),Color(.06,.085,.11))
			draw_string(font,Vector2(40,top+60),id.to_upper().replace("_"," "),HORIZONTAL_ALIGNMENT_LEFT,-1,22)
			for pair in [["before",270],["after",590]]:
				var texture := tex("res://build/miniboss-final-qa/%s-%s-gameplay.png"%[pair[0],id])
				draw_texture_rect_region(texture,Rect2(pair[1],top+15,290,290),Rect2(335,220,290,290))
			var sprite := tex("res://assets/minibosses/"+id+"-sprite.png")
			var index: int = ["zadar","rijeka","split","osijek","mostar","neum","banja_luka","tuzla"].find(id)
			var heights := [166,148,154,140,140,140,140,140]
			var width := 166 if index<4 else 120
			var size := Vector2(width,heights[index])*1.35
			draw_texture_rect(sprite,Rect2(Vector2(1060,top+160)-size*.5,size),false)
			draw_texture_rect(tex("res://build/miniboss-final-qa/after-"+id+"-gameplay.png"),Rect2(1260,top+10,230,307),false)

func _initialize() -> void: run.call_deferred()
func run() -> void:
	for region in ["croatia","bosnia"]:
		var vp := SubViewport.new()
		vp.size=Vector2i(1600,1480)
		vp.render_target_update_mode=SubViewport.UPDATE_ALWAYS
		root.add_child(vp)
		var board := Board.new()
		board.ids=["zadar","rijeka","split","osijek"] if region=="croatia" else ["mostar","neum","banja_luka","tuzla"]
		board.title="ADRIATIC UPRISING / "+region.to_upper()+" / MINIBOSS ROSTER"
		vp.add_child(board)
		await process_frame
		await RenderingServer.frame_post_draw
		vp.get_texture().get_image().save_png("res://build/miniboss-final-qa/"+region+"-comparison.png")
		vp.free()
	quit()
