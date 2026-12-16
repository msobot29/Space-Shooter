extends RefCounted
## Presentation only. No actors, gameplay state, RNG, timers or postprocessing.
const INK := Color(.018,.035,.075)
const ICE := Color(.72,.96,1)
const ADRIATIC = preload("res://adriatic_surface.res")
static var water_meshes: Dictionary = {}
static var shots: Dictionary = {}
static var fire_frames: Array[ArrayMesh] = []
static var blast_frames: Array[ArrayMesh] = []

static func prepare() -> void:
	for kind in range(5): shot_mesh(kind)
	prepare_fire()

class Ink extends RefCounted:
	var vertices := PackedVector3Array()
	var colors := PackedColorArray()
	func polygon(points: PackedVector2Array, color: Color) -> void:
		for index in Geometry2D.triangulate_polygon(points):
			vertices.append(Vector3(points[index].x,points[index].y,0))
			colors.append(color)
	func line(a: Vector2, b: Vector2, width: float, color: Color) -> void:
		var n := (b-a).orthogonal().normalized()*width*.5
		polygon(PackedVector2Array([a+n,b+n,b-n,a-n]),color)
	func disc(p: Vector2, radius: float, color: Color, sides: int = 12) -> void:
		var points := PackedVector2Array()
		for n in range(sides): points.append(p+Vector2.from_angle(n*TAU/sides)*radius)
		polygon(points,color)
	func mesh() -> ArrayMesh:
		var arrays := []
		arrays.resize(Mesh.ARRAY_MAX)
		arrays[Mesh.ARRAY_VERTEX] = vertices
		arrays[Mesh.ARRAY_COLOR] = colors
		var result := ArrayMesh.new()
		result.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
		return result

static func hull_mesh(b) -> ArrayMesh:
	# Baked keyline and directional material shading, one surface/draw call.
	var art := Ink.new()
	for i in range(b.vertices.size()):
		var v: Vector3 = b.vertices[i]
		art.vertices.append(Vector3(v.x*1.025,v.y*1.025+.7,0))
		art.colors.append(Color(INK,float(b.colors[i].a)))
	for i in range(b.vertices.size()):
		var v: Vector3 = b.vertices[i]
		var color: Color = b.colors[i]
		var light := clampf((-v.x-v.y)*.0015,-.055,.09)
		art.vertices.append(v)
		art.colors.append(Color(clampf(color.r+light,0,1),clampf(color.g+light+.012,0,1),clampf(color.b+light+.018,0,1),color.a))
	return art.mesh()

static func water(c, area: Rect2, elapsed: float, region: int = 0, opacity: float = 1.0) -> void:
	if area.size.x <= 0 or area.size.y <= 0: return
	region = clampi(region,0,4)
	if not water_meshes.has(region):
		var b := Ink.new()
		var top: Color = [Color(.025,.12,.23),Color(.035,.14,.21),Color(.045,.13,.21),Color(.045,.12,.24),Color(.03,.115,.20)][region]
		var bottom: Color = [Color(.035,.22,.29),Color(.035,.22,.25),Color(.045,.205,.25),Color(.065,.20,.29),Color(.035,.19,.245)][region]
		for row in range(16):
			var a := row/16.0
			var z := (row+1)/16.0
			var first := b.vertices.size()
			b.polygon(PackedVector2Array([Vector2(0,a),Vector2(1,a),Vector2(1,z),Vector2(0,z)]),Color.WHITE)
			for index in range(first,b.vertices.size()): b.colors[index] = top.lerp(bottom,b.vertices[index].y)
		water_meshes[region] = b.mesh()
	var transform := Transform2D(0,area.position)
	transform.x *= area.size.x
	transform.y *= area.size.y
	c.draw_mesh(water_meshes[region],null,transform,Color(1,1,1,opacity))
	if region == 0:
		# Explicitly clipped periodic tiles; no canvas repeat/global state changes.
		var drift := Vector2(fposmod(elapsed*2.7,512),fposmod(elapsed*11,512))
		for row in range(-1,ceili(area.size.y/512)+1):
			for column in range(-1,ceili(area.size.x/512)+1):
				var tile := Rect2(area.position+Vector2(column,row)*512+drift,Vector2.ONE*512)
				var visible := tile.intersection(area)
				if visible.has_area(): c.draw_texture_rect_region(ADRIATIC,visible,Rect2(visible.position-tile.position,visible.size),Color(1,1,1,.78*opacity))
	# Sparse, bounded horizontal currents; no opaque bands or particle nodes.
	for n in range(14):
		var fraction := fposmod(n*.0714286+elapsed*.009,1.0)
		var x := area.position.x+area.size.x*(.08+fposmod(n*.381966,.72))
		var y := area.position.y+area.size.y*fraction
		var length := minf(area.size.x*.17,22+float(n%4)*17)
		var edge_fade := minf(1,minf(fraction,1-fraction)*18)
		var color := Color(.22,.62,.68,(.075+.012*(n%3))*edge_fade*opacity)
		c.draw_line(Vector2(x,y),Vector2(minf(area.end.x-2,x+length),y+sin(elapsed*.5+n)*1.5),color,1.2)
		if n%4 == 0: c.draw_line(Vector2(x+5,y+4),Vector2(x+length*.45,y+4),Color(.32,.72,.76,.045*edge_fade*opacity),1)

static func ribbon(b: Ink, tail: float, head: float, width: float, color: Color) -> void:
	# Soft transverse falloff baked into vertex colors, no bloom pass.
	for band in range(6):
		var x := (-1+band/3.0)*width
		var y := (-1+(band+1)/3.0)*width
		var first := b.vertices.size()
		b.polygon(PackedVector2Array([Vector2(x,tail),Vector2(x,head),Vector2(y,head),Vector2(y,tail)]),color)
		for i in range(first,b.vertices.size()):
			var v: Vector3 = b.vertices[i]
			var opacity := (1-absf(v.x)/width)*(.10+.90*(tail-v.y)/(tail-head))
			b.colors[i] = Color(color,color.a*maxf(0,opacity))

static func shot_mesh(kind: int) -> ArrayMesh:
	if shots.has(kind): return shots[kind]
	var b := Ink.new()
	var tint: Color = [Color(.22,.77,1),Color(.30,.82,1),Color(.56,.67,1),Color(.20,1,.69),Color(.62,.28,1)][kind]
	if kind == 4:
		# A refractive violet/gold beam with staggered crystal facets.
		ribbon(b,53,-13,7,Color(.55,.20,1,.45))
		b.line(Vector2(0,43),Vector2(0,-15),1.9,Color(.98,.78,.30,.85))
		for side in [-1,1]:
			b.line(Vector2(side*4,30),Vector2(side*1,-10),1,Color(.67,.46,1,.65))
		b.polygon(PackedVector2Array([Vector2(0,-17),Vector2(6,-3),Vector2(2,7),Vector2(-6,0)]),Color(.42,.22,.77))
		b.polygon(PackedVector2Array([Vector2(0,-17),Vector2(6,-3),Vector2(0,1)]),Color(.83,.65,1))
		b.polygon(PackedVector2Array([Vector2(0,-17),Vector2(0,1),Vector2(-6,0)]),Color(.27,.66,.95))
		b.line(Vector2(0,-14),Vector2(2,4),1.2,Color(1,.88,.50))
	elif kind == 3:
		ribbon(b,53,-10,12,Color(.08,.96,.57,.34))
		ribbon(b,39,-14,6,Color(.25,1,.71,.7))
		b.polygon(PackedVector2Array([Vector2(0,-18),Vector2(8,-3),Vector2(5,9),Vector2(0,14),Vector2(-5,9),Vector2(-8,-3)]),Color(.06,.46,.40))
		b.polygon(PackedVector2Array([Vector2(0,-17),Vector2(5,-2),Vector2(0,10),Vector2(-5,-2)]),Color(.35,1,.74))
		b.polygon(PackedVector2Array([Vector2(0,-15),Vector2(2,-2),Vector2(0,8),Vector2(-2,-2)]),Color(.91,1,.86))
		b.line(Vector2(-5,5),Vector2(-3,-6),1,Color(.79,1,.91))
	else:
		var length := 13.0+kind*2
		ribbon(b,28+kind*3,-length,5+kind*.6,Color(tint,.42))
		b.polygon(PackedVector2Array([Vector2(0,-length-2),Vector2(2.6,-4),Vector2(1.5,9),Vector2(0,15),Vector2(-1.5,9),Vector2(-2.6,-4)]),tint)
		b.line(Vector2(0,8),Vector2(0,-length),1.25,Color(.85,.98,1))
		if kind>0:
			for side in [-1,1]: b.line(Vector2(side*3,9),Vector2(side*2,-4),.8,Color(.62,.87,1,.85))
	shots[kind] = b.mesh()
	return shots[kind]

static func prepare_fire() -> void:
	if not fire_frames.is_empty(): return
	for frame in range(8):
		var b := Ink.new()
		for n in range(5):
			var x := (n-2)*2.3
			var length := 16+float((n*7+frame*5)%15)
			b.polygon(PackedVector2Array([Vector2(x-3,-3),Vector2(x+3,-3),Vector2(x+sin(frame+n)*3,length)]),Color(1,.13,.015,.30))
			b.polygon(PackedVector2Array([Vector2(x-1.4,-3),Vector2(x+1.4,-3),Vector2(x+sin(frame+n)*1.5,length*.7)]),Color(1,.56,.06,.8))
		b.disc(Vector2(0,-2),3,Color(1,.92,.54,.9))
		fire_frames.append(b.mesh())
	for frame in range(16):
		var b := Ink.new()
		var fade := frame/15.0
		var edge := PackedVector2Array()
		for n in range(41):
			var angle := n*TAU/40
			edge.append(Vector2.from_angle(angle)*(1+sin(n*2.3+frame*.5)*.045))
		for n in range(1,edge.size()):
			b.line(edge[n-1],edge[n],.045,Color(1,.46,.045,fade*.8))
		for n in range(12):
			var d := Vector2.from_angle(n*TAU/12+.15)
			b.polygon(PackedVector2Array([d*.6+d.orthogonal()*.07,d*.6-d.orthogonal()*.07,d*(.83+.09*sin(frame+n))]),Color(1,.22,.02,fade*.5))
		b.disc(Vector2.ZERO,.32*fade,Color(1,.80,.23,fade*.65),24)
		b.disc(Vector2.ZERO,.14*fade,Color(1,.98,.73,fade*.9),16)
		blast_frames.append(b.mesh())

static func fire_coating(c, bullet: Dictionary, elapsed: float) -> void:
	prepare_fire()
	var axis := Vector2(bullet.velocity).normalized()
	c.draw_mesh(fire_frames[posmod(int(elapsed*18+Vector2(bullet.pos).x),8)],null,Transform2D(axis.angle()+PI*.5,Vector2(bullet.pos)))

static func brimstone_blast(c, pos: Vector2, remaining: float) -> void:
	prepare_fire()
	var fade := clampf(remaining/.30,0,1)
	var radius := 18+(1-fade)*55
	c.draw_mesh(blast_frames[clampi(roundi(fade*15),0,15)],null,Transform2D(0,Vector2.ONE*radius,0,pos))

static func projectile(c, bullet: Dictionary) -> void:
	var p: Vector2 = bullet.pos
	var axis := Vector2(bullet.velocity).normalized()
	if bullet.get("tesla",false):
		var radius := minf(90,14+float(bullet.get("age",0))*110)
		var angle := float(bullet.get("age",0))*5
		c.draw_arc(p,radius,0,TAU,32,Color(.24,.88,1,.58),2,true)
		c.draw_arc(p,radius*.65,0,TAU,24,Color(.54,.70,1,.40),1.5,true)
		for n in range(4):
			var a := angle+n*PI*.5
			c.draw_arc(p,radius,a,a+.22,4,Color(.78,.97,1,.95),2.6,true)
		c.draw_arc(p,7,angle,angle+PI*1.7,16,Color(.98,.78,.36,.85),1.3,true)
		c.draw_circle(p,2.3,Color(.85,.98,1))
		return
	var kind := 4 if bullet.get("prism",false) else (3 if bullet.get("plasma",false) else clampi(int(bullet.get("armor_damage",1))-1,0,2))
	c.draw_mesh(shot_mesh(kind),null,Transform2D(axis.angle()+PI*.5,p))

static func boss_inlay(c, time: float) -> void:
	# Small face engravings stay inside all existing boss hulls and shields.
	for side in [-1,1]:
		c.draw_line(Vector2(side*23,-13),Vector2(side*27,0),Color(.05,.13,.20),3,true)
		c.draw_line(Vector2(side*23,-14),Vector2(side*27,-2),Color(.55,.86,.87,.8),1.3,true)
		c.draw_circle(Vector2(side*18,18),1.6,Color(.9,.73,.4,.75+.15*sin(time*3)))
