extends SceneTree
const DIR := "res://build/podgorica-final-art-qa/"
class Board extends Node2D:
	var textures: Array[ImageTexture] = []
	var labels: Array = []
	func _draw() -> void:
		draw_rect(Rect2(0,0,1920,740),Color("141b25"))
		for i in range(textures.size()):
			draw_string(ThemeDB.fallback_font,Vector2(i*480+12,32),labels[i],HORIZONTAL_ALIGNMENT_LEFT,460,22,Color.WHITE)
			draw_texture_rect(textures[i],Rect2(i*480+6,50,468,624),false)
func _initialize() -> void:
	call_deferred("run")
func sheet(name: String,files: Array,labels: Array) -> void:
	var viewport:=SubViewport.new()
	viewport.size=Vector2i(1920,740)
	viewport.render_target_update_mode=SubViewport.UPDATE_ALWAYS
	root.add_child(viewport)
	var board:=Board.new()
	board.labels=labels
	for file in files:
		board.textures.append(ImageTexture.create_from_image(Image.load_from_file(DIR+file+".png")))
	viewport.add_child(board)
	await process_frame
	await RenderingServer.frame_post_draw
	viewport.get_texture().get_image().save_png(DIR+name+".png")
	viewport.queue_free()
	await process_frame
func run() -> void:
	await sheet("comparison",["before-normal-10-percent","after-normal-10-percent","after-debug-10-percent","after-density-720x960"],["BEFORE / campaign","FINAL / campaign","FINAL / F2 debug","FINAL / 65 enemies"])
	await sheet("siege-progression",["after-siege-000","after-siege-025","after-siege-050","after-siege-095"],["RESEARCH 0%","RESEARCH 25%","RESEARCH 50%","RESEARCH 95%"])
	quit()
