extends SceneTree
class Board extends Node2D:
	var scenes: Array
	var textures: Array[Texture2D] = []
	func _draw() -> void:
		var font := ThemeDB.fallback_font
		draw_rect(Rect2(0,0,1080,1460),Color(.015,.025,.035))
		draw_string(font,Vector2(28,38),"ADRIATIC UPRISING / ORIGINAL INTRO STORYBOARD",HORIZONTAL_ALIGNMENT_LEFT,-1,26,Color(.85,.92,.94))
		for i in range(scenes.size()):
			var p := Vector2(28+(i%2)*528,70+int(i/2)*338)
			draw_texture_rect(textures[i],Rect2(p,Vector2(496,279)),false)
			draw_string(font,p+Vector2(0,305),"%02d  %s" % [i+1,scenes[i].title],HORIZONTAL_ALIGNMENT_LEFT,-1,18,Color(.78,.85,.87))
			draw_string(font,p+Vector2(0,327),"%d seconds / original painting + animated presentation" % int(scenes[i].duration),HORIZONTAL_ALIGNMENT_LEFT,-1,14,Color(.48,.63,.69))
func _initialize() -> void:
	call_deferred("run")
func run() -> void:
	var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://assets/cinematic_intro/timeline.en.json"))
	var view := SubViewport.new()
	view.size = Vector2i(1080,1460)
	view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(view)
	var board := Board.new()
	board.scenes = data.scenes
	for scene in data.scenes: board.textures.append(load(scene.art))
	view.add_child(board)
	await process_frame
	await RenderingServer.frame_post_draw
	view.get_texture().get_image().save_png("res://build/cinematic-intro-qa/storyboard.png")
	quit()
