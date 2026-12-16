extends SceneTree
const ART = preload("res://nm_final_art.gd")
class Roster extends Node2D:
	var boss := {"hp":100.0}
	var boss_warning_time := .5
	func coral_colossus_draw_position(e: Dictionary) -> Vector2: return e.pos
	func _draw() -> void:
		var face := ThemeDB.fallback_font
		draw_rect(Rect2(0,0,1920,1800),Color(.025,.04,.05))
		draw_string(face,Vector2(35,50),"ADRIATIC UPRISING / NORTH MACEDONIA / FINAL ART",HORIZONTAL_ALIGNMENT_LEFT,-1,32,Color(.81,.90,.92))
		for id in range(4):
			var x := 25+id*475
			draw_texture_rect(ART.BACKGROUNDS[id],Rect2(x,85,445,600),false)
			draw_string(face,Vector2(x,718),["OHRID","BITOLA","PRILEP","SKOPJE"][id],HORIZONTAL_ALIGNMENT_LEFT,-1,25,Color(.8,.72,.52))
			draw_set_transform(Vector2(x+220,865),0,Vector2.ONE*3.3)
			ART.enemy(self,{"kind":id+6,"pos":Vector2.ZERO,"hp":32,"visual_armor_max_hp":32,"nm_fire_warning":.5},2)
			draw_set_transform(Vector2.ZERO)
			draw_string(face,Vector2(x,1035),["ABYSSAL RAY","ORICHALC SENTINEL","SPIRAL NAUTILUS","RIFT SERPENT / LEVIATHAN"][id],HORIZONTAL_ALIGNMENT_LEFT,-1,19,Color(.70,.83,.87))
			draw_string(face,Vector2(x,1070),"Native gameplay size:",HORIZONTAL_ALIGNMENT_LEFT,-1,16,Color(.5,.63,.67))
			ART.enemy(self,{"kind":id+6,"pos":Vector2(x+310,1083),"hp":32,"visual_armor_max_hp":32},2)
			draw_set_transform(Vector2(x+220,1410),0,Vector2.ONE*(1.2 if id==3 else 1.75))
			ART.boss(self,Vector2.ZERO,id,1.2,1)
			draw_set_transform(Vector2.ZERO)
			draw_string(face,Vector2(x,1695),["THE BRONZE WARDEN","THE SPIRAL ORACLE","THE RIFT DEVOURER","THE ORICHALC SOVEREIGN"][id],HORIZONTAL_ALIGNMENT_LEFT,-1,21,Color(.83,.68,.43))
		draw_string(face,Vector2(35,1770),"Original alpha sprites / cached animation atlases / unchanged gameplay envelopes and mechanics",HORIZONTAL_ALIGNMENT_LEFT,-1,23,Color(.60,.75,.80))
class Comparison extends Node2D:
	var boss_sheet := false
	var pictures: Array[Texture2D] = []
	func _ready() -> void:
		for i in range(4):
			var number: int = ([56,61,66,71] if boss_sheet else [52,57,62,67])[i]
			for row in range(2):
				var tag := "before" if row==0 else "after"
				pictures.append(ImageTexture.create_from_image(Image.load_from_file("res://build/nm-final-art-qa/%s-level%d.png" % [tag,number])))
	func _draw() -> void:
		var face := ThemeDB.fallback_font
		draw_rect(Rect2(0,0,1920,1480),Color(.02,.035,.045))
		for i in range(4):
			var number: int = ([56,61,66,71] if boss_sheet else [52,57,62,67])[i]
			for row in range(2):
				var tag := "before" if row==0 else "after"
				var texture: Texture2D = pictures[i*2+row]
				var p := Vector2(i*480,40+row*740)
				draw_string(face,p+Vector2(15,0),"%s / LEVEL %d" % [tag.to_upper(),number],HORIZONTAL_ALIGNMENT_LEFT,-1,22,Color(.76,.85,.87))
				draw_texture_rect(texture,Rect2(p+Vector2(5,15),Vector2(470,626.67)),false)
func _initialize() -> void: call_deferred("run")
func save_board(board: Node2D,size: Vector2i,stem: String) -> void:
	var view := SubViewport.new()
	view.size = size
	view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(view)
	view.add_child(board)
	await process_frame
	await RenderingServer.frame_post_draw
	view.get_texture().get_image().save_png("res://build/nm-final-art-qa/"+stem+".png")
	view.free()
func run() -> void:
	await save_board(Roster.new(),Vector2i(1920,1800),"final-roster")
	await save_board(Comparison.new(),Vector2i(1920,1480),"environment-comparison")
	var bosses := Comparison.new()
	bosses.boss_sheet = true
	await save_board(bosses,Vector2i(1920,1480),"boss-comparison")
	quit()
