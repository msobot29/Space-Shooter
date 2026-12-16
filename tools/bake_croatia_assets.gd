extends SceneTree
## Bosnia's offline terrain compiler, scoped exclusively to Croatia.
const OUT := "res://assets/croatia/"
func _initialize() -> void:
	for city in ["zadar","rijeka","split","osijek","zagreb"]:
		var img := Image.load_from_file(OUT+city+"-source.png")
		assert(img != null,"Missing source: "+city)
		img.resize(768,1152,Image.INTERPOLATE_LANCZOS)
		var tile := img.get_region(Rect2i(0,0,768,1024))
		# Same periodic overlap as Bosnia; all work happens offline.
		for y in range(128):
			var weight := smoothstep(0.0,1.0,float(y)/127.0)
			for x in range(768):
				tile.set_pixel(x,y,img.get_pixel(x,1024+y).lerp(img.get_pixel(x,y),weight))
		for x in range(768): tile.set_pixel(x,1023,tile.get_pixel(x,0))
		assert(tile.save_png(OUT+city+".png")==OK)
		tile.generate_mipmaps()
		assert(ResourceSaver.save(ImageTexture.create_from_image(tile),OUT+city+".res",ResourceSaver.FLAG_COMPRESS)==OK)
		print("CROATIA BAKE ",city," 768x1024 with mipmaps")
	quit()
