extends SceneTree
## Offline only: tight alpha fitting, mipmaps, layered sprite and debris extraction.
const IDS := ["zadar","rijeka","split","osijek","mostar","neum","banja_luka","tuzla"]
func _initialize() -> void:
	for id in IDS:
		var path: String = "res://assets/minibosses/"+id
		var source := Image.load_from_file(path+"-source.png")
		assert(source != null,"Missing original "+id)
		source.convert(Image.FORMAT_RGBA8)
		var bounds := source.get_used_rect()
		var art := source.get_region(bounds)
		# Resample associated color, then restore straight alpha for Godot. Hidden
		# studio RGB must never bleed into translucent pixels during Lanczos resize.
		art.premultiply_alpha()
		art.resize(512,512,Image.INTERPOLATE_LANCZOS)
		for y in range(512):
			for x in range(512):
				var c := art.get_pixel(x,y)
				art.set_pixel(x,y,Color(clampf(c.r/maxf(c.a,.02),0,1),clampf(c.g/maxf(c.a,.02),0,1),clampf(c.b/maxf(c.a,.02),0,1),c.a) if c.a>=.02 else Color.TRANSPARENT)
		art.fix_alpha_edges()
		# Keep the artist's full design inside the existing authored envelope.
		var body := art.duplicate() as Image
		var fins := art.duplicate() as Image
		for y in range(512):
			for x in range(512):
				var c := art.get_pixel(x,y)
				var outside := absf(x-255.5)>185.0
				body.set_pixel(x,y,Color(c,0.0 if outside else c.a))
				fins.set_pixel(x,y,Color(c,c.a if outside else 0.0))
		for entry in [[art,"sprite"],[body,"body"],[fins,"fins"]]:
			var image: Image = entry[0]
			image.save_png(path+"-"+entry[1]+".png")
			image.generate_mipmaps()
			assert(ResourceSaver.save(ImageTexture.create_from_image(image),path+"-"+entry[1]+".res",ResourceSaver.FLAG_COMPRESS)==OK)
		var shard := art.get_region(Rect2i(180,120,70,90))
		shard.resize(32,40,Image.INTERPOLATE_LANCZOS)
		var outline := PackedVector2Array([Vector2(4,4),Vector2(24,0),Vector2(31,15),Vector2(23,36),Vector2(8,39),Vector2(0,22)])
		for y in range(40):
			for x in range(32):
				if not Geometry2D.is_point_in_polygon(Vector2(x,y),outline): shard.set_pixel(x,y,Color.TRANSPARENT)
		shard.generate_mipmaps()
		ResourceSaver.save(ImageTexture.create_from_image(shard),path+"-shard.res",ResourceSaver.FLAG_COMPRESS)
		print("MINIBOSS BAKE ",id," alpha bounds=",bounds)
	var pilot := Image.load_from_file("res://assets/minibosses/pilot-source.png")
	pilot.convert(Image.FORMAT_RGBA8)
	pilot=pilot.get_region(pilot.get_used_rect())
	pilot.resize(256,320,Image.INTERPOLATE_LANCZOS)
	pilot.fix_alpha_edges()
	pilot.save_png("res://assets/minibosses/pilot.png")
	pilot.generate_mipmaps()
	ResourceSaver.save(ImageTexture.create_from_image(pilot),"res://assets/minibosses/pilot.res",ResourceSaver.FLAG_COMPRESS)
	quit()
