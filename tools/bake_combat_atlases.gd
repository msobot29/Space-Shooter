extends SceneTree
## Bake the game's actual tank drawing at subpixel claw steps, keeping live cores.
class Drawer extends "res://main.gd":
	func _ready() -> void: set_process(false)
	func _draw() -> void:
		var tile := 0
		for maximum in [3,6,7,8,9]:
			for remaining in range(1,maximum+1):
				for step in range(9):
					var pos := Vector2((tile%16)*128+64,floorf(tile/16.0)*128+64)
					draw_crab_25d(pos,remaining,maximum,1.0,-3+step*.75,true)
					tile += 1
func _initialize() -> void: bake.call_deferred()
func bake() -> void:
	DirAccess.make_dir_recursive_absolute("res://build/marine-art-bake")
	var vp := SubViewport.new()
	vp.size = Vector2i(4096,4864)
	vp.transparent_bg = true
	vp.render_target_update_mode = SubViewport.UPDATE_ONCE
	root.add_child(vp)
	var d := Drawer.new()
	vp.add_child(d)
	d.scale = Vector2.ONE*2
	await process_frame
	await RenderingServer.frame_post_draw
	var image := vp.get_texture().get_image()
	image.resize(2048,2432,Image.INTERPOLATE_LANCZOS)
	image.save_png("res://build/marine-art-bake/tank-atlas.png")
	var texture := ImageTexture.create_from_image(image)
	var err := ResourceSaver.save(texture,"res://regular_tank_atlas.res",ResourceSaver.FLAG_COMPRESS)
	print("TANK ATLAS 297 authored poses, save=",err)
	quit(0 if err == OK else 1)
