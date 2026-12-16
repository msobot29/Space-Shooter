extends SceneTree
## Offline periodic terrain, water matte and mipmaps. No runtime image generation.
const OUT := "res://assets/podgorica/"
func _initialize() -> void:
	var img:=Image.load_from_file(OUT+"podgorica-source.png")
	assert(img!=null)
	img.convert(Image.FORMAT_RGBA8)
	img.resize(1024,1536,Image.INTERPOLATE_LANCZOS)
	# Only a narrow tile-edge apron is corrected; the bridge stays untouched.
	for x in range(1024):
		var delta:=img.get_pixel(x,1535)-img.get_pixel(x,0)
		for y in range(72):
			var weight:=.5*(1-smoothstep(0,71,y))
			img.set_pixel(x,y,(img.get_pixel(x,y)+delta*weight).clamp())
			img.set_pixel(x,1535-y,(img.get_pixel(x,1535-y)-delta*weight).clamp())
	img.save_png(OUT+"podgorica.png")
	var mask:=Image.create(128,192,false,Image.FORMAT_RGBA8)
	for y in range(192):
		for x in range(128):
			var color:=img.get_pixel(x*8,y*8)
			var wet:=x>=32 and x<=88 and color.g>color.r*1.12 and color.b>color.r*1.22 and color.r<.43
			mask.set_pixel(x,y,Color(1,1,1,1 if wet else 0))
	mask.save_png(OUT+"river-mask.png")
	for pair in [[img,"podgorica.res"],[mask,"river-mask.res"]]:
		var image: Image=pair[0]
		image.generate_mipmaps()
		assert(ResourceSaver.save(ImageTexture.create_from_image(image),OUT+pair[1],ResourceSaver.FLAG_COMPRESS)==OK)
	print("PODGORICA FINAL TERRAIN 1024x1536 / periodic + masked water")
	quit()
