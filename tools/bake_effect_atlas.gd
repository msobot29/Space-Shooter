extends SceneTree
class Drawer extends "res://main.gd":
	func _ready() -> void: set_process(false)
	func _draw() -> void:
		CACHED_COMBAT_ART.prepare_geometry()
		draw_mesh(CACHED_COMBAT_ART.disc,null,Transform2D(0,Vector2.ONE*64,0,Vector2(80,80)))
		draw_rect(Rect2(160+16,78,128,4),Color.WHITE)
		draw_mesh(CACHED_COMBAT_ART.shard,null,Transform2D(0,Vector2(16,28),0,Vector2(400,80)))
		draw_line(Vector2(560,80)+Vector2(-16,-28),Vector2(560,80)+Vector2(16,-16.8),Color.WHITE,6,true)
		for i in range(65):
			var tile := i+4
			var p := Vector2((tile%8)*160+80,floorf(tile/8.0)*160+80)
			draw_mesh(CACHED_COMBAT_ART.rims[i],null,Transform2D(0,p))
		var tile := 69
		for size in [.75,.82,1.0]:
			for variant in range(6):
				var p := Vector2((tile%8)*160+80,floorf(tile/8.0)*160+80)
				draw_mesh(CACHED_COMBAT_ART.plate_mesh(size,variant),null,Transform2D(0,Vector2.ONE*4,0,p))
				tile += 1
		var pickup_at := Vector2((87%8)*160+80,floorf(87/8.0)*160+80)
		draw_set_transform(pickup_at,0,Vector2.ONE*3)
		draw_circle(Vector2.ZERO,21,Color(.75,.32,.97))
		draw_arc(Vector2.ZERO,20,0,TAU,28,Color(1,.84,.3),3)
		draw_set_transform(Vector2.ZERO)
func _initialize() -> void: bake.call_deferred()
func bake() -> void:
	var vp := SubViewport.new()
	vp.size = Vector2i(1280,1760)
	vp.transparent_bg = true
	vp.render_target_update_mode = SubViewport.UPDATE_ONCE
	root.add_child(vp)
	vp.add_child(Drawer.new())
	await process_frame
	await RenderingServer.frame_post_draw
	var err := ResourceSaver.save(ImageTexture.create_from_image(vp.get_texture().get_image()),"res://combat_effect_atlas.res",ResourceSaver.FLAG_COMPRESS)
	print("COMBAT EFFECT ATLAS: ",err)
	quit(0 if err == OK else 1)
