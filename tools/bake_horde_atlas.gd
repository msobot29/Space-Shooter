extends SceneTree
## Bake original game artwork; no external art or renderer duplication.
const GAME = preload("res://main.gd")
class Drawer extends "res://main.gd":
	func _ready() -> void: set_process(false)
	func _draw() -> void:
		for tile in range(253):
			var pos := Vector2(float(tile%16)*128+64,floorf(float(tile)/16)*128+64)
			if tile == 0:
				draw_atlantean_lancer(pos)
			elif tile < 34:
				draw_abyssal_siren(pos,-7.0+float(tile-1)*14.0/32.0)
			elif tile < 100:
				var index := tile-34
				draw_eel_25d(pos,-6.0+float(index%33)*12.0/32.0,-1.0 if index<33 else 1.0)
			else:
				var index := tile-100
				draw_jellyfish_25d(pos,-1.0+float(index%17)*2.0/16.0,-1.0+floorf(float(index)/17)*2.0/8.0)
func _initialize() -> void: call_deferred("bake")
func bake() -> void:
	DirAccess.make_dir_recursive_absolute("res://build/marine-art-bake")
	if DisplayServer.get_name() == "headless":
		push_error("Atlas baking requires a graphical rendering backend")
		quit(1)
		return
	var viewport := SubViewport.new()
	viewport.size = Vector2i(4096,4096)
	viewport.transparent_bg = true
	viewport.render_target_update_mode = SubViewport.UPDATE_ONCE
	root.add_child(viewport)
	var drawer := Drawer.new()
	viewport.add_child(drawer)
	drawer.scale = Vector2.ONE*2
	drawer.set_process(false)
	await process_frame
	await RenderingServer.frame_post_draw
	var image := viewport.get_texture().get_image()
	image.resize(2048,2048,Image.INTERPOLATE_LANCZOS)
	var texture := ImageTexture.create_from_image(image)
	var result := ResourceSaver.save(texture,"res://horde_enemy_atlas.res",ResourceSaver.FLAG_COMPRESS)
	image.save_png("res://build/marine-art-bake/horde-atlas.png")
	print("HORDE ATLAS: 253 tiles, 2048x2048, save=",result)
	quit(0 if result == OK else 1)
