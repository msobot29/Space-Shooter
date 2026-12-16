extends SceneTree
## Offline alpha-safe texture preparation. Runtime never decodes source PNGs.
func lod(source: Image, size: Vector2i) -> Image:
	var result:=source.duplicate() as Image
	result.premultiply_alpha()
	result.resize(size.x,size.y,Image.INTERPOLATE_LANCZOS)
	for y in range(size.y):
		for x in range(size.x):
			var c:=result.get_pixel(x,y)
			result.set_pixel(x,y,Color(clampf(c.r/maxf(c.a,.02),0,1),clampf(c.g/maxf(c.a,.02),0,1),clampf(c.b/maxf(c.a,.02),0,1),c.a) if c.a>=.02 else Color.TRANSPARENT)
	result.fix_alpha_edges()
	result.generate_mipmaps()
	return result
func _initialize() -> void:
	var source:=Image.load_from_file("res://assets/player_ship/command-source.png")
	assert(source!=null)
	source.convert(Image.FORMAT_RGBA8)
	var image:=source.get_region(source.get_used_rect())
	image.premultiply_alpha()
	image.resize(768,640,Image.INTERPOLATE_LANCZOS)
	var red:=Image.create(768,640,false,Image.FORMAT_RGBA8)
	var bridge:=Image.create(768,640,false,Image.FORMAT_RGBA8)
	for y in range(640):
		for x in range(768):
			var c:=image.get_pixel(x,y)
			c=Color(clampf(c.r/maxf(c.a,.02),0,1),clampf(c.g/maxf(c.a,.02),0,1),clampf(c.b/maxf(c.a,.02),0,1),c.a) if c.a>=.02 else Color.TRANSPARENT
			image.set_pixel(x,y,c)
			if c.r>c.g*1.35 and c.r>c.b*1.25: red.set_pixel(x,y,c)
			var uv:=Vector2((x+.5)/768.0,(y+.5)/640.0)
			if uv.x>.29 and uv.x<.71 and uv.y>.255 and uv.y<.405:
				bridge.set_pixel(x,y,Color(.14,.45,.50,c.a*.13))
	for item in [[image,"command"],[red,"red-panels"],[bridge,"bridge-light"]]:
		var art: Image=item[0]
		art.fix_alpha_edges()
		art.save_png("res://assets/player_ship/"+item[1]+".png")
		art.generate_mipmaps()
		assert(ResourceSaver.save(ImageTexture.create_from_image(art),"res://assets/player_ship/"+item[1]+".res",ResourceSaver.FLAG_COMPRESS)==OK)
		var gameplay:=lod(art,Vector2i(144,118))
		assert(ResourceSaver.save(ImageTexture.create_from_image(gameplay),"res://assets/player_ship/"+item[1]+"-game.res",ResourceSaver.FLAG_COMPRESS)==OK)
	var icon:=lod(image,Vector2i(48,40))
	ResourceSaver.save(ImageTexture.create_from_image(icon),"res://assets/player_ship/icon.res",ResourceSaver.FLAG_COMPRESS)
	print("PLAYER COMMAND SHIP BAKE 768x640 / hull, red panels, bridge light")
	quit()
