extends SceneTree
## Offline only: alpha-safe sprite atlases, segmented armor states and periodic terrain.
const ROOT := "res://assets/north_macedonia/"
const ENEMIES := ["ray","sentinel","nautilus","worm"]
const BOSSES := ["warden","oracle","devourer","sovereign"]
func smooth(a: float,b: float,x: float) -> float:
	var t := clampf((x-a)/(b-a),0,1)
	return t*t*(3-2*t)
func bilinear(img: Image,x: float,y: float) -> Color:
	if x < 0 or y < 0 or x > img.get_width()-1 or y > img.get_height()-1: return Color(0,0,0,0)
	var ix := int(x)
	var iy := int(y)
	return img.get_pixel(ix,iy).lerp(img.get_pixel(mini(ix+1,img.get_width()-1),iy),x-ix).lerp(img.get_pixel(ix,mini(iy+1,img.get_height()-1)).lerp(img.get_pixel(mini(ix+1,img.get_width()-1),mini(iy+1,img.get_height()-1)),x-ix),y-iy)
func texture_save(img: Image,path: String) -> void:
	img.generate_mipmaps()
	var tex := ImageTexture.create_from_image(img)
	assert(ResourceSaver.save(tex,path,ResourceSaver.FLAG_COMPRESS)==OK)
func sprite_source(id: String, tile: int) -> Image:
	var img := Image.load_from_file(ROOT+"source/"+id+".png")
	img.convert(Image.FORMAT_RGBA8)
	print("SOURCE ALPHA ",id," corner=",img.get_pixel(0,0)," middle=",img.get_pixel(img.get_width()/2,img.get_height()/2)," alpha_mode=",img.detect_alpha())
	for y in range(img.get_height()):
		for x in range(img.get_width()):
			var c := img.get_pixel(x,y)
			c.a *= smooth(.25,.90,c.a)
			img.set_pixel(x,y,c)
	# Alpha bounds exclude isolated near-transparent generation noise.
	var left := img.get_width()
	var right := 0
	var top := img.get_height()
	var bottom := 0
	for y in range(img.get_height()):
		for x in range(img.get_width()):
			if img.get_pixel(x,y).a > .12:
				left = mini(left,x)
				right = maxi(right,x)
				top = mini(top,y)
				bottom = maxi(bottom,y)
	assert(right>left and bottom>top)
	img = img.get_region(Rect2i(left,top,right-left+1,bottom-top+1))
	# Premultiplied resizing prevents white RGB in translucent pixels leaking out.
	for y in range(img.get_height()):
		for x in range(img.get_width()):
			var c := img.get_pixel(x,y)
			img.set_pixel(x,y,Color(c.r*c.a,c.g*c.a,c.b*c.a,c.a))
	img.resize(tile-16,tile-16,Image.INTERPOLATE_LANCZOS)
	for y in range(img.get_height()):
		for x in range(img.get_width()):
			var c := img.get_pixel(x,y)
			if c.a > .025: c = Color(c.r/c.a,c.g/c.a,c.b/c.a,c.a)
			else: c = Color(0,0,0,0)
			img.set_pixel(x,y,c)
	var padded := Image.create(tile,tile,false,Image.FORMAT_RGBA8)
	padded.fill(Color(0,0,0,0))
	padded.blit_rect(img,Rect2i(0,0,img.get_width(),img.get_height()),Vector2i(8,8))
	return padded
func atlas(id: String,tile: int,tank: bool = false) -> void:
	var src := sprite_source(id,tile)
	var states := 3 if tank else 1
	var sheet := Image.create(tile*8,tile*4*states,false,Image.FORMAT_RGBA8)
	sheet.fill(Color(0,0,0,0))
	var rim := Image.create(tile*8,tile*4*states,false,Image.FORMAT_RGBA8)
	rim.fill(Color(0,0,0,0))
	for state in range(states):
		for frame in range(32):
			var phase := frame*TAU/32.0
			for y in range(8,tile-8):
				for x in range(8,tile-8):
					var uv := Vector2(float(x-8)/(tile-17),float(y-8)/(tile-17))
					var shift := Vector2.ZERO
					var wing := smooth(.16,.46,absf(uv.x-.5))
					if id in ["ray","warden","sovereign"]:
						shift.y += sin(phase+(0 if uv.x < .5 else .7))*wing*.016
					elif id in ["worm","devourer"]:
						shift.x += sin(phase-uv.y*8)*.016*smooth(.08,.25,absf(uv.y-.62))
					else:
						shift.x += sin(phase+uv.y*7)*.012*smooth(.4,.9,uv.y)
					shift.y += sin(phase)*.009*smooth(.62,.95,uv.y)*(1-wing)
					var sx := float(x)+shift.x*(tile-16)
					var sy := float(y)+shift.y*(tile-16)
					var c := bilinear(src,sx,sy)
					if tank and state>0:
						var q := (uv-Vector2(.5,.45))*Vector2(1,1.08)
						var sector := posmod(int(floor((q.angle()+PI*.5+PI/6)/(TAU/6))),6)
						var absent := sector in ([1,4] if state==1 else [0,1,3,4])
						if absent and q.length()>.20:
							# Exposed dark organic substrate, not holes through a living tank.
							var amount := smooth(.20,.27,q.length())
							var tissue := Color(c.r*.25,c.g*.34+.025,c.b*.42+.035,c.a)
							if sin(uv.x*190+sin(uv.y*50)*2)>.94: tissue = tissue.lerp(Color(.18,.40,.42,c.a),.35)
							c = c.lerp(tissue,amount)
					if c.a < .025: c = Color(0,0,0,0)
					sheet.set_pixel((frame%8)*tile+x,(state*4+int(frame/8))*tile+y,c)
					if c.a > .1:
						var neighbor := 1.0
						for step in [Vector2(-2,0),Vector2(2,0),Vector2(0,-2),Vector2(0,2)]: neighbor = minf(neighbor,bilinear(src,sx+step.x,sy+step.y).a)
						rim.set_pixel((frame%8)*tile+x,(state*4+int(frame/8))*tile+y,Color(1,1,1,c.a*(1-neighbor)))
	# Maintain editable flat PNG and mipmapped runtime resource.
	var folder := "enemies/" if tile==128 else "bosses/"
	sheet.save_png(ROOT+folder+id+"-atlas.png")
	texture_save(sheet,ROOT+folder+id+"-atlas.res")
	rim.save_png(ROOT+folder+id+"-rim.png")
	texture_save(rim,ROOT+folder+id+"-rim.res")
	print("BAKED NM SPRITE ",id)
func terrain(id: String) -> void:
	var img := Image.load_from_file(ROOT+"source/"+id+".png")
	img.convert(Image.FORMAT_RGBA8)
	img.resize(900,1440,Image.INTERPOLATE_LANCZOS)
	# C0 periodic boundary correction is limited to a narrow edge apron.
	for x in range(900):
		var first := img.get_pixel(x,0)
		var last := img.get_pixel(x,1439)
		var delta := last-first
		for y in range(72):
			var weight := .5*(1-smooth(0,71,y))
			img.set_pixel(x,y,(img.get_pixel(x,y)+delta*weight).clamp())
			img.set_pixel(x,1439-y,(img.get_pixel(x,1439-y)-delta*weight).clamp())
	img.save_png(ROOT+"backgrounds/"+id+".png")
	texture_save(img,ROOT+"backgrounds/"+id+".res")
	print("BAKED NM TERRAIN ",id)
func _initialize() -> void:
	if "--compress-only" in OS.get_cmdline_user_args():
		for id in ["ohrid","bitola","prilep","skopje"]:
			var path: String = ROOT+"backgrounds/"+id+".res"
			assert(ResourceSaver.save(load(path),path,ResourceSaver.FLAG_COMPRESS)==OK)
		for id in ENEMIES+BOSSES:
			for suffix in ["-atlas.res","-rim.res"]:
				var path: String = ROOT+("enemies/" if id in ENEMIES else "bosses/")+id+suffix
				assert(ResourceSaver.save(load(path),path,ResourceSaver.FLAG_COMPRESS)==OK)
		quit()
		return
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--id="):
			var id := arg.trim_prefix("--id=")
			if id in ["ohrid","bitola","prilep","skopje"]: terrain(id)
			else: atlas(id,128 if id in ENEMIES else (512 if id=="sovereign" else 256),id=="sentinel")
			quit()
			return
	for id in ["ohrid","bitola","prilep","skopje"]: terrain(id)
	for id in ENEMIES: atlas(id,128,id=="sentinel")
	for id in BOSSES: atlas(id,512 if id=="sovereign" else 256)
	quit()
