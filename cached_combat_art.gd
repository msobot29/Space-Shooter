extends RefCounted
## Shared immutable geometry. No pooled gameplay actors, clocks, rewards or RNG.
const GEO = preload("res://macedonia_scenery.gd")
const TANK_ATLAS = preload("res://regular_tank_atlas.res")
const EFFECT_ATLAS = preload("res://combat_effect_atlas.res")
const PLATE_SCALES := [.75,.82,1.0]
static var disc: ArrayMesh
static var shard: ArrayMesh
static var rims: Array[ArrayMesh] = []
static var plates: Dictionary = {}

static func prepare() -> void:
	pass # Both immutable atlases are preloaded before the menu, never at a kill.

static func prepare_geometry() -> void:
	if disc != null: return
	var b := GEO.Geometry.new()
	b.disc(Vector2.ZERO,1,Color.WHITE,48)
	disc = b.mesh()
	b = GEO.Geometry.new()
	b.polygon(PackedVector2Array([Vector2(-1,-1),Vector2(1,-.6),Vector2(.5,1),Vector2(-1,.4)]),Color.WHITE)
	shard = b.mesh()
	for frame in range(65):
		var fade := frame/64.0
		var radius := 18+(1-fade)*52
		var width := 4*fade+1
		var vertices := PackedVector3Array()
		var colors := PackedColorArray()
		var radii := [radius-width*.5-.65,radius-width*.5,radius+width*.5,radius+width*.5+.65]
		var alphas := [0.0,1.0,1.0,0.0]
		for sector in range(40):
			var a := Vector2.from_angle(sector*TAU/40)
			var z := Vector2.from_angle((sector+1)*TAU/40)
			for band in range(3):
				for item in [[a,band],[z,band],[z,band+1],[a,band],[z,band+1],[a,band+1]]:
					var p: Vector2 = item[0]*radii[item[1]]
					vertices.append(Vector3(p.x,p.y,0))
					colors.append(Color(1,1,1,alphas[item[1]]))
		var arrays := []
		arrays.resize(Mesh.ARRAY_MAX)
		arrays[Mesh.ARRAY_VERTEX] = vertices
		arrays[Mesh.ARRAY_COLOR] = colors
		var mesh := ArrayMesh.new()
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
		rims.append(mesh)
	for size in PLATE_SCALES:
		for variant in range(6): plate_mesh(size,variant)

static func plate_mesh(size: float, variant: int) -> ArrayMesh:
	var key := "%s:%s" % [size,variant]
	if plates.has(key): return plates[key]
	var croatian := variant >= 2
	var enhanced := variant%2 == 1
	var sentinel := variant >= 4
	var stretch := Vector2(.72,.60)*size if croatian else Vector2.ONE*size
	var points := PackedVector2Array([Vector2(-7,-12),Vector2(7,-9),Vector2(3,0),Vector2(7,6),Vector2(-7,12)]) if enhanced else PackedVector2Array([Vector2(-7,-12),Vector2(7,-12),Vector2(7,12),Vector2(-7,12)])
	for i in range(points.size()): points[i] *= stretch
	var b := GEO.Geometry.new()
	b.polygon(points,Color(.68,.43,.19) if sentinel else (Color(.57,.39,.21) if croatian else Color(.92,.40,.23)))
	if enhanced:
		for i in range(points.size()-1): b.line(points[i],points[i+1],1.5,Color(.95,.76,.38) if sentinel else (Color(.91,.73,.43) if croatian else Color(1,.76,.48)))
	plates[key] = b.mesh()
	return plates[key]

static func armor(g, fragment: Dictionary) -> void:
	var size: float = fragment.get("size_scale",1.0)
	if g.level >= 26 and g.level <= 51 and not fragment.get("croatian_shell",false) and not fragment.get("sentinel_shell",false):
		var plate_fade := clampf(float(fragment.time)/.20,0,1)
		g.draw_set_transform(fragment.pos,float(fragment.rotation),Vector2.ONE*size)
		g.draw_texture_rect_region(g.BOSNIA_ART.ENEMIES,Rect2(-7,-12,14,24),Rect2(384,0,128,128),Color(1,1,1,plate_fade))
		g.draw_set_transform(Vector2.ZERO)
		return
	var variant := (4 if fragment.get("sentinel_shell",false) else (2 if fragment.get("croatian_shell",false) else 0))+(1 if fragment.get("enhanced",false) else 0)
	var fade := clampf(float(fragment.time)/.20,0,1)
	var size_index: int = PLATE_SCALES.find(size)
	var tile := 69+maxi(0,size_index)*6+variant
	g.draw_set_transform(fragment.pos,float(fragment.rotation))
	g.draw_texture_rect_region(EFFECT_ATLAS,Rect2(-20,-20,40,40),tile_rect(tile),Color(1,1,1,fade))
	g.draw_set_transform(Vector2.ZERO)
	var fx: String = fragment.fx
	var color := Color(.42,.86,1,fade) if fx == "arc" else (Color(.39,1,.55,fade) if fx == "plasma" else Color(1,.74,.40,fade))
	line(g,fragment.pos,Vector2(fragment.pos)-Vector2(fragment.velocity).normalized()*10*size,2.5*size,color)

static func tile_rect(tile: int) -> Rect2:
	return Rect2((tile%8)*160,floorf(tile/8.0)*160,160,160)

static func line(g, a: Vector2, b: Vector2, width: float, tint: Color) -> void:
	var axis := b-a
	if axis.length_squared() < .000001: return
	g.draw_set_transform(a,axis.angle())
	g.draw_texture_rect_region(EFFECT_ATLAS,Rect2(0,-width*.5,axis.length(),width),Rect2(176,78,128,4),tint)
	g.draw_set_transform(Vector2.ZERO)

static func circle(g, pos: Vector2, radius: float, tint: Color) -> void:
	if radius <= 0: return
	g.draw_texture_rect_region(EFFECT_ATLAS,Rect2(pos-Vector2.ONE*radius,Vector2.ONE*radius*2),Rect2(16,16,128,128),tint)

static func burst(g, pos: Vector2, fade: float, size: float, glow: Color, rim: Color) -> void:
	var radius := (18+(1-fade)*52)*size
	circle(g,pos,radius*.7,Color(glow.r,glow.g,glow.b,fade*fade*.35))
	g.draw_texture_rect_region(EFFECT_ATLAS,Rect2(pos-Vector2.ONE*80*size,Vector2.ONE*160*size),tile_rect(4+clampi(roundi(fade*64),0,64)),Color(rim.r,rim.g,rim.b,fade))
	circle(g,pos,24*fade*size,Color(.75,.97,1,fade*fade*.8))

static func death(g, effect: Dictionary) -> void:
	var pos: Vector2 = effect.pos
	var age := float(effect.duration)-float(effect.time)
	var fade := clampf(float(effect.time)/float(effect.duration),0,1)
	var size: float = effect.scale
	var tint: Color = effect.color
	burst(g,pos,fade,size,tint,tint.lightened(.35))
	var count: int = effect.pieces
	for piece in range(count):
		var angle := piece*TAU/count+float(effect.seed)
		var direction: Vector2 = effect.directions[piece]
		var velocity := direction*(75+float(piece%3)*28)*size
		var p := pos+direction*12*size+velocity*age+Vector2(0,130*age*age)
		var spin := angle+age*(-7 if piece%2 == 0 else 7)
		g.draw_set_transform(p,spin,Vector2.ONE*size)
		g.draw_texture_rect_region(EFFECT_ATLAS,Rect2(-20,-20,40,40),tile_rect(2),Color(tint.r,tint.g,tint.b,minf(1,fade*2)))
		g.draw_texture_rect_region(EFFECT_ATLAS,Rect2(-20,-20,40,40),tile_rect(3),Color(1,.9,.68,fade))
		g.draw_set_transform(Vector2.ZERO)
		var spark := pos+velocity*age*1.6
		line(g,spark,spark-direction*9*size,2,Color(1,.86,.5,fade*fade))

static func tank(g, enemy: Dictionary, size: float) -> bool:
	var maximum := ceili(float(enemy.get("visual_armor_max_hp",enemy.hp)))
	if maximum not in [3,6,7,8,9]: return false
	var remaining := clampi(ceili(float(enemy.hp)),1,maximum)
	var offset := 0
	for value in [3,6,7,8,9]:
		if value == maximum: break
		offset += value*9
	var pos: Vector2 = g.coral_colossus_draw_position(enemy)
	var pose := clampi(roundi((sin(g.level_time*4.8+pos.x*.015)+1)*4),0,8)
	var tile := offset+(remaining-1)*9+pose
	g.draw_texture_rect_region(TANK_ATLAS,Rect2(pos-Vector2.ONE*64*size,Vector2.ONE*128*size),Rect2((tile%16)*128,floorf(tile/16.0)*128,128,128))
	if remaining < maximum and remaining <= maxi(1,int(maximum/3.0)):
		g.draw_reactive_armor_core(pos,Vector2(-5,6),size)
		for side in [-1,1]: g.draw_circle(pos+Vector2(side*7,-4)*size,2.2*size,Color(.23,.07,.12))
	return true
