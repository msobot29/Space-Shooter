extends SceneTree
## Reuse approved high-resolution Croatian creature paintings, never the old flat atlas.
const OUT:="res://assets/podgorica/"
const HORDE=preload("res://horde_enemy_atlas.res")
const TANK=preload("res://regular_tank_atlas.res")
const SOURCES:={"jelly":preload("res://assets/minibosses/rijeka-sprite.res"),"crab":preload("res://assets/minibosses/split-sprite.res"),"eel":preload("res://assets/minibosses/osijek-sprite.res")}
func bounds_of(atlas: Image,indices: Array) -> Rect2:
	var all:=Rect2()
	var first:=true
	for index in indices:
		var rect:=Rect2()
		var left:=128
		var right:=-1
		var top:=128
		var bottom:=-1
		var origin:=Vector2i((int(index)%16)*128,int(float(index)/16)*128)
		if origin.x+128>atlas.get_width() or origin.y+128>atlas.get_height(): continue
		for y in range(128):
			for x in range(128):
				if atlas.get_pixelv(origin+Vector2i(x,y)).a>.1:
					left=mini(left,x)
					right=maxi(right,x)
					top=mini(top,y)
					bottom=maxi(bottom,y)
		if right>=left:
			rect=Rect2(left-64,top-64,right-left+1,bottom-top+1)
			all=rect if first else all.merge(rect)
			first=false
	return all
func sample(img: Image,x: float,y: float) -> Color:
	if x<0 or y<0 or x>127 or y>127: return Color(0,0,0,0)
	var ix:=int(x)
	var iy:=int(y)
	return img.get_pixel(ix,iy).lerp(img.get_pixel(mini(127,ix+1),iy),x-ix).lerp(img.get_pixel(ix,mini(127,iy+1)).lerp(img.get_pixel(mini(127,ix+1),mini(127,iy+1)),x-ix),y-iy)
func bake(id: String) -> void:
	var source: Image=SOURCES[id].get_image()
	if source.has_mipmaps(): source.clear_mipmaps()
	source.convert(Image.FORMAT_RGBA8)
	source=source.get_region(source.get_used_rect())
	source.premultiply_alpha()
	source.resize(112,112,Image.INTERPOLATE_LANCZOS)
	for y in range(112):
		for x in range(112):
			var c:=source.get_pixel(x,y)
			source.set_pixel(x,y,Color(c.r/c.a,c.g/c.a,c.b/c.a,c.a) if c.a>.03 else Color(0,0,0,0))
	var base:=Image.create(128,128,false,Image.FORMAT_RGBA8)
	base.fill(Color(0,0,0,0))
	base.blit_rect(source,Rect2i(0,0,112,112),Vector2i(8,8))
	var states:=9 if id=="crab" else 1
	var sheet:=Image.create(1024,256*states,false,Image.FORMAT_RGBA8)
	sheet.fill(Color(0,0,0,0))
	for state in range(states):
		for frame in range(16):
			var phase:=frame*TAU/16.0
			for y in range(8,120):
				for x in range(8,120):
					var uv:=(Vector2(x,y)-Vector2.ONE*8)/112.0
					var fin:=smoothstep(.15,.45,absf(uv.x-.5))
					var shift:=Vector2(sin(phase+uv.y*6)*.012*smoothstep(.4,.9,uv.y),sin(phase)*.014*fin)
					if id=="crab": shift=Vector2(sin(phase)*.015*fin,sin(phase+.8)*.009*fin)
					var c:=sample(base,x+shift.x*112,y+shift.y*112)
					if id=="crab" and state>0:
						var q:=(uv-Vector2(.5,.43))*Vector2(1,1.1)
						var sector:=posmod(int(floor((q.angle()+PI*.5)/(TAU/9))),9)
						if sector>=9-state and q.length()>.14 and q.length()<.44:
							var tissue:=Color(c.r*.32,c.g*.36+.015,c.b*.42+.02,c.a)
							c=c.lerp(tissue,smoothstep(.14,.21,q.length()))
					if c.a<.025: c=Color(0,0,0,0)
					sheet.set_pixel((frame%8)*128+x,(state*2+int(float(frame)/8))*128+y,c)
	sheet.save_png(OUT+id+"-atlas.png")
	sheet.generate_mipmaps()
	assert(ResourceSaver.save(ImageTexture.create_from_image(sheet),OUT+id+"-atlas.res",ResourceSaver.FLAG_COMPRESS)==OK)
	print("PODGORICA CREATURE ",id," states=",states," / approved source ",SOURCES[id].resource_path)
func _initialize() -> void:
	var light:=HORDE.get_image()
	var heavy:=TANK.get_image()
	var indices: Array=[]
	for i in range(297): indices.append(i)
	var bounds:={"jelly":bounds_of(light,range(100,253)),"eel":bounds_of(light,range(34,100)),"crab":bounds_of(heavy,indices)}
	var code:="extends RefCounted\n# Generated measured approved legacy bounds; no gameplay dimensions changed.\nconst BOUNDS := {\n"
	for id in ["jelly","crab","eel"]:
		var rect: Rect2=bounds[id]
		code+='"%s":Rect2(%s,%s,%s,%s),\n' % [id,rect.position.x,rect.position.y,rect.size.x,rect.size.y]
		bake(id)
	code+="}\n"
	FileAccess.open(OUT+"creature_layouts.gd",FileAccess.WRITE).store_string(code)
	quit()
