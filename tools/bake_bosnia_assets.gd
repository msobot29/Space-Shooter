extends SceneTree
## Offline original raster asset compiler. No runtime image processing.
const OUT := "res://assets/bosnia/"
func save_texture(img: Image, name: String) -> void:
	img.generate_mipmaps()
	assert(ResourceSaver.save(ImageTexture.create_from_image(img),OUT+name+".res",ResourceSaver.FLAG_COMPRESS)==OK)
	img.save_png(OUT+name+".png")
func sprite(source: Image, cell: Rect2i, extent: Vector2i, canvas: int = 128) -> Image:
	var img := source.get_region(cell)
	# Discard near-transparent generation residue before finding the silhouette.
	for y in range(img.get_height()):
		for x in range(img.get_width()):
			var c := img.get_pixel(x,y)
			if c.a < .20: img.set_pixel(x,y,Color.TRANSPARENT)
	var rect := img.get_used_rect()
	img = img.get_region(rect)
	var factor := minf(float(extent.x)/img.get_width(),float(extent.y)/img.get_height())
	img.resize(maxi(1,roundi(img.get_width()*factor)),maxi(1,roundi(img.get_height()*factor)),Image.INTERPOLATE_LANCZOS)
	img.fix_alpha_edges()
	# Pixel-scale art direction: broad light planes and a one-pixel neutral rim.
	var lit := img.duplicate()
	for y in range(img.get_height()):
		for x in range(img.get_width()):
			var c := img.get_pixel(x,y)
			if c.a < .2: continue
			var edge := x == 0 or y == 0 or img.get_pixel(maxi(0,x-1),maxi(0,y-1)).a < .2
			var color := c.lightened(.24 if edge else .10)
			color.a = c.a
			lit.set_pixel(x,y,color)
	img = lit
	var result := Image.create(canvas,canvas,false,Image.FORMAT_RGBA8)
	var origin := (Vector2i(canvas,canvas)-img.get_size())/2
	# One neutral ink pixel gives small anatomy separation over pale masonry.
	for y in range(img.get_height()):
		for x in range(img.get_width()):
			if img.get_pixel(x,y).a < .45: continue
			for offset in [Vector2i.LEFT,Vector2i.RIGHT,Vector2i.UP,Vector2i.DOWN]:
				var q: Vector2i = origin+Vector2i(x,y)+offset
				if q.x >= 0 and q.y >= 0 and q.x < canvas and q.y < canvas: result.set_pixelv(q,Color(.025,.035,.055,.85))
	result.blend_rect(img,Rect2i(Vector2i.ZERO,img.get_size()),origin)
	return result
func _initialize() -> void:
	var source := Image.load_from_file(OUT+"roster-source.png")
	var atlas := Image.create(512,384,false,Image.FORMAT_RGBA8)
	var cell := source.get_size()/3
	for row in range(3):
		for col in range(3):
			var extent: Vector2i = [Vector2i(45,78),Vector2i(58,70),Vector2i(75,72)][row]
			var img := sprite(source,Rect2i(Vector2i(col,row)*cell,cell),extent)
			atlas.blit_rect(img,Rect2i(0,0,128,128),Vector2i(col*128,row*128))
	# Fourth tank state: retain the left plate from two-plate pose over open chassis.
	var one := atlas.get_region(Rect2i(256,256,128,128))
	var full := atlas.get_region(Rect2i(0,256,128,128))
	for y in range(48,89):
		for x in range(44,57):
			var c := full.get_pixel(x,y)
			if c.a > .2: one.set_pixel(x,y,c)
	atlas.blit_rect(one,Rect2i(0,0,128,128),Vector2i(384,256))
	var plate := atlas.get_region(Rect2i(55,309,12,28))
	plate.resize(128,128,Image.INTERPOLATE_LANCZOS)
	atlas.blit_rect(plate,Rect2i(0,0,128,128),Vector2i(384,0))
	save_texture(atlas,"enemy-atlas")
	if FileAccess.file_exists(OUT+"boss-source.png"):
		var bosses := Image.load_from_file(OUT+"boss-source.png")
		var boss_atlas := Image.create(1024,512,false,Image.FORMAT_RGBA8)
		for n in range(2):
			var region := bosses.get_region(Rect2i(n*bosses.get_width()/2,0,bosses.get_width()/2,bosses.get_height()))
			# Hand-authored silhouette matte: the generated boss illustration has
			# an opaque studio backdrop. Keep no rectangular backdrop at runtime.
			var outline := PackedVector2Array([Vector2(.50,.14),Vector2(.54,.20),Vector2(.60,.18),Vector2(.62,.25),Vector2(.68,.27),Vector2(.74,.23),Vector2(.80,.30),Vector2(.88,.39),Vector2(.87,.47),Vector2(.79,.56),Vector2(.72,.60),Vector2(.69,.69),Vector2(.62,.77),Vector2(.57,.85),Vector2(.50,.90),Vector2(.43,.85),Vector2(.38,.77),Vector2(.31,.69),Vector2(.28,.60),Vector2(.21,.56),Vector2(.13,.47),Vector2(.12,.39),Vector2(.20,.30),Vector2(.26,.23),Vector2(.32,.27),Vector2(.38,.25),Vector2(.40,.18),Vector2(.46,.20)])
			if n == 1:
				outline[0] = Vector2(.50,.004)
				outline[1] = Vector2(.55,.16)
				outline[2] = Vector2(.60,.07)
				outline[26] = Vector2(.40,.07)
				outline[27] = Vector2(.45,.16)
				for i in range(8,22): outline[i].y = minf(.98,outline[i].y*1.09)
			for y in range(region.get_height()):
				for x in range(region.get_width()):
					if not Geometry2D.is_point_in_polygon(Vector2(x,y)/Vector2(region.get_size()),outline): region.set_pixel(x,y,Color.TRANSPARENT)
			var img := sprite(region,Rect2i(Vector2i.ZERO,region.get_size()),Vector2i(480,496),512)
			# Match the approved wide guardian envelope, not the source portrait ratio.
			var body := img.get_region(img.get_used_rect())
			body.resize(480,496,Image.INTERPOLATE_LANCZOS)
			img.fill(Color.TRANSPARENT)
			img.blit_rect(body,Rect2i(Vector2i.ZERO,body.get_size()),Vector2i(16,8))
			boss_atlas.blit_rect(img,Rect2i(0,0,512,512),Vector2i(n*512,0))
		save_texture(boss_atlas,"boss-atlas")
	for city in ["mostar","neum","banja_luka","tuzla","sarajevo"]:
		if not FileAccess.file_exists(OUT+city+"-source.png"): continue
		var img := Image.load_from_file(OUT+city+"-source.png")
		img.resize(768,1152,Image.INTERPOLATE_LANCZOS)
		# Periodic overlap crossfade, baked once: first/last scanlines match exactly.
		var period := 1024
		var tile := img.get_region(Rect2i(0,0,768,period))
		for y in range(128):
			var mix := float(y)/127.0
			for x in range(768):
				tile.set_pixel(x,y,img.get_pixel(x,period+y).lerp(img.get_pixel(x,y),mix))
		for x in range(768): tile.set_pixel(x,period-1,tile.get_pixel(x,0))
		save_texture(tile,city)
	print("BOSNIA ASSET BAKE complete")
	quit()
