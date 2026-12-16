extends RefCounted
## Original marine anatomy, baked into the existing animation atlases. No RNG,
## movement, size configuration, actor state or collision data lives here.
const ART = preload("res://final_visuals.gd")
static var cache: Dictionary = {}

static func prepare() -> void:
	for pose in range(9): crab_mesh(-3+pose*.75,-1,0)

static func triangle(b, a: Vector2, z: Vector2, q: Vector2, ca: Color, cz: Color, cq: Color) -> void:
	for item in [[a,ca],[z,cz],[q,cq]]:
		b.vertices.append(Vector3(item[0].x,item[0].y,0))
		b.colors.append(item[1])

static func skin(base: Color, x: float, y: float, translucent: bool) -> Color:
	var depth := sqrt(maxf(0,1-x*x-y*y))
	var light := clampf(.25-x*.32-y*.42+depth*.52,0,1)
	var color := base.darkened(.48).lerp(base.lightened(.30),light)
	color.a = base.a*(.82+depth*.16) if translucent else base.a
	return color

static func ellipsoid(b, p: Vector2, radii: Vector2, color: Color, translucent: bool = false) -> void:
	# Vertex-shaded curved surfaces rather than stacked flat circles.
	for ring in range(7):
		var a := ring/7.0
		var z := (ring+1)/7.0
		for n in range(32):
			var u := Vector2.from_angle(n*TAU/32)
			var v := Vector2.from_angle((n+1)*TAU/32)
			var aa := u*a
			var az := u*z
			var zz := v*z
			var za := v*a
			triangle(b,p+aa*radii,p+az*radii,p+zz*radii,skin(color,aa.x,aa.y,translucent),skin(color,az.x,az.y,translucent),skin(color,zz.x,zz.y,translucent))
			if ring > 0: triangle(b,p+aa*radii,p+zz*radii,p+za*radii,skin(color,aa.x,aa.y,translucent),skin(color,zz.x,zz.y,translucent),skin(color,za.x,za.y,translucent))

static func curve(b, points: PackedVector2Array, width: float, color: Color, taper: bool = false) -> void:
	for i in range(1,points.size()):
		b.line(points[i-1],points[i],width*(1-float(i)/points.size()*.78 if taper else 1.0),color)

static func jelly_mesh(sway: float, pulse: float) -> ArrayMesh:
	var key := Vector3i(0,roundi((sway+1)*8),roundi((pulse+1)*4))
	if cache.has(key): return cache[key]
	var b := ART.Ink.new()
	# Nine independent sinusoidal filaments, tapered toward their trailing tips.
	for n in range(9):
		var filament := PackedVector2Array()
		var x := (n-4)*4.2
		for step in range(19):
			var t := step/18.0
			filament.append(Vector2(x+sin(t*7+n*.72+sway*1.8)*t*4.8+sway*t*3,4+t*(28+float(n%3)*2)+pulse*t*1.5))
		curve(b,filament,1.8,Color(.25,.43,.68,.85),true)
		curve(b,filament,0.65,Color(.70,.86,1,.88),true)
		for dot in [5,11,16]: b.disc(filament[dot],.7,Color(.56,.95,1,.78),6)
	for n in range(4):
		var oral := PackedVector2Array()
		for step in range(15):
			var t := step/14.0
			oral.append(Vector2((n-1.5)*5+sin(t*8+n+sway)*3.6,5+t*22))
		curve(b,oral,3.0,Color(.28,.67,.87,.25),true)
	var crown := Vector2(0,-7+pulse*1.5)
	ellipsoid(b,crown,Vector2(23,22),Color(.40,.54,.83,.98),true)
	# Gonad rosettes, radial canals and bell striations remain visible through skin.
	for n in range(12):
		var a := n*TAU/12
		var channel := PackedVector2Array()
		for step in range(9):
			var t := step/8.0
			channel.append(crown+Vector2(cos(a)*t*20,sin(a)*t*17))
		curve(b,channel,.65,Color(.43,.88,1,.23))
	for n in range(4):
		var p := crown+Vector2.from_angle(n*TAU/4+.7)*7
		ellipsoid(b,p,Vector2(3.6,4.5),Color(.69,.48,.76,.58),true)
	var rim := PackedVector2Array()
	for n in range(33):
		var a := n*TAU/32
		rim.append(crown+Vector2(cos(a)*22,sin(a)*21))
	curve(b,rim,4.2,Color(.43,.66,.90,.07))
	curve(b,rim,2.6,Color(.57,.78,.98,.15))
	curve(b,rim,1.15,Color(.78,.91,1,.94))
	# Ventral bell fold gives the dome a clear lower edge above trailing arms.
	var fold := PackedVector2Array()
	for n in range(21):
		var x := -20+n*2.0
		fold.append(crown+Vector2(x,8+7*sqrt(maxf(0,1-x*x/400))))
	curve(b,fold,2.8,Color(.17,.23,.43,.48))
	curve(b,fold,.85,Color(.78,.83,1,.72))
	for n in range(13):
		var a := PI+n*PI/12
		b.disc(crown+Vector2(cos(a)*20,sin(a)*19),.75,Color(.65,.98,1,.8),6)
	var shine := PackedVector2Array()
	for n in range(13):
		var a := PI*1.12+n*.065
		shine.append(crown+Vector2(-2,0)+Vector2(cos(a)*15,sin(a)*16))
	curve(b,shine,1.4,Color(.78,.96,1,.48),true)
	cache[key] = b.mesh()
	return cache[key]

static func eel_mesh(wiggle: float, spark: float) -> ArrayMesh:
	var key := Vector3i(2,roundi((wiggle+6)*32/12),1 if spark>.55 else 0)
	if cache.has(key): return cache[key]
	var b := ART.Ink.new()
	var centers := PackedVector2Array()
	var widths := PackedFloat32Array()
	for n in range(37):
		var t := n/36.0
		var p := Vector2(-23+36*t,23-40*t)
		p += Vector2(sin(t*4.8+wiggle*.16)*7.5,sin(t*6.4+wiggle*.15)*wiggle*.6)*(1-t)
		centers.append(p)
		widths.append(1.4+sin(t*PI*.68)*8.3)
	# A continuous shaded ribbon with overlapping myomere/gill detail.
	for n in range(1,centers.size()):
		var normal := (centers[n]-centers[n-1]).orthogonal().normalized()
		for strip in range(8):
			var u := -1+strip*.25
			var v := u+.25
			var ca := skin(Color(.43,.59,.25),u,0,false)
			var cz := skin(Color(.43,.59,.25),v,0,false)
			triangle(b,centers[n-1]+normal*widths[n-1]*u,centers[n]+normal*widths[n]*u,centers[n]+normal*widths[n]*v,ca,ca,cz)
			triangle(b,centers[n-1]+normal*widths[n-1]*u,centers[n]+normal*widths[n]*v,centers[n-1]+normal*widths[n-1]*v,ca,cz,cz)
		if n%3 == 0:
			b.line(centers[n]-normal*widths[n]*.68,centers[n]+normal*widths[n]*.65,.65,Color(.09,.25,.12,.52))
		if n%2 == 0:
			b.disc(centers[n]+normal*widths[n]*.35,.6,Color(.60,.67,.30,.7),5)
	var head := Vector2(13,-17)
	ellipsoid(b,head,Vector2(10.5,12),Color(.49,.64,.29))
	b.polygon(PackedVector2Array([head+Vector2(-7,-4),head+Vector2(-5,-12),head+Vector2(2,-14),head+Vector2(8,-6),head+Vector2(5,-1)]),Color(.34,.46,.20))
	ellipsoid(b,head+Vector2(-4,-6),Vector2(2.3,1.8),Color(.83,.73,.35))
	ellipsoid(b,head+Vector2(5,-4),Vector2(2.3,1.8),Color(.83,.73,.35))
	for eye in [head+Vector2(-4,-6),head+Vector2(5,-4)]:
		b.disc(eye,1.1,Color(.025,.055,.035),9)
		b.disc(eye+Vector2(-.5,-.5),.4,Color(.81,.94,.73),6)
	for n in range(3): b.line(head+Vector2(-7+n*2,3),head+Vector2(-5+n*2,6),.7,Color(.12,.26,.11))
	b.line(head+Vector2(-2,-10),head+Vector2(4,-7),.8,Color(.10,.20,.09))
	var fin := PackedVector2Array()
	for n in range(0,30,2): fin.append(centers[n]+Vector2(-7,0)*sin(n*PI/36))
	curve(b,fin,1.5,Color(.77,.83,.46,.85))
	if spark>.55:
		curve(b,PackedVector2Array([Vector2(-9,0),Vector2(-6,-5),Vector2(-2,-1),Vector2(1,-6)]),.8,Color(.66,.94,.58,.65))
	cache[key] = b.mesh()
	return cache[key]

static func crab_mesh(claw: float, remaining: int, maximum: int) -> ArrayMesh:
	var key := Vector3i(1,roundi((claw+3)/.75),remaining+maximum*16)
	if cache.has(key): return cache[key]
	var b := ART.Ink.new()
	var armored := maximum>0
	# Four pairs of segmented walking legs with pointed distal joints.
	for side in [-1,1]:
		for n in range(4):
			var root := Vector2(side*15,-8+n*8)
			var knee := Vector2(side*(27+n%2*2),-12+n*10)
			var tip := Vector2(side*(34-n*.8),-5+n*10)
			b.polygon(PackedVector2Array([root+Vector2(0,-2),knee+Vector2(side*2,-2),tip,tip+Vector2(-side*2,1),knee+Vector2(-side*1,2),root+Vector2(0,3)]),Color(.35,.065,.085))
			b.line(root,knee,2.2,Color(.84,.23,.22))
			b.line(knee,tip,1.1,Color(.98,.54,.38))
			b.disc(knee,2,Color(.33,.14,.10),10)
		var wrist := Vector2(side*27,-5+claw*side)
		b.line(Vector2(side*16,0),wrist,7,Color(.38,.075,.095))
		b.line(Vector2(side*16,-1),wrist-Vector2(0,2),3.4,Color(.90,.26,.22))
		ellipsoid(b,wrist,Vector2(8,10),Color(.88,.18,.19))
		# Two opposed, hooked fingers with a visible gap and serrated interior.
		b.polygon(PackedVector2Array([wrist+Vector2(-side*6,-2),wrist+Vector2(-side*6,-10),wrist+Vector2(-side*1,-17),wrist+Vector2(side*2,-11),wrist+Vector2(-side*1,-6),wrist+Vector2(side*1,-1)]),Color(.94,.30,.26))
		b.polygon(PackedVector2Array([wrist+Vector2(side*4,1),wrist+Vector2(side*8,-7),wrist+Vector2(side*6,-14),wrist+Vector2(side*3,-10),wrist+Vector2(side*3,-4),wrist+Vector2(-side*1,-2)]),Color(.63,.12,.16))
		b.line(wrist+Vector2(-side*4,-5),wrist+Vector2(-side*1,-14),1.1,Color(.94,.63,.36))
	ellipsoid(b,Vector2(0,1),Vector2(23,23),Color(.64,.10,.16))
	ellipsoid(b,Vector2(-1,-3),Vector2(20,18),Color(.88,.22,.23))
	# Broad light planes remain readable after downsampling to gameplay size.
	var lip := PackedVector2Array()
	for n in range(25):
		var a := n*PI/24
		lip.append(Vector2(cos(a)*22,1+sin(a)*22))
	curve(b,lip,1.1,Color(.98,.49,.39,.82))
	curve(b,PackedVector2Array([Vector2(-15,-10),Vector2(-9,-16),Vector2(0,-18),Vector2(9,-14)]),1.7,Color(1,.65,.49,.78))
	# Carapace grooves, lateral teeth and deterministic mottled shell texture.
	for side in [-1,1]:
		for n in range(4):
			var p := Vector2(side*(19-n*.5),-11+n*7)
			b.polygon(PackedVector2Array([p+Vector2(0,-2),p+Vector2(side*5,0),p+Vector2(0,3)]),Color(.80,.20,.21))
		curve(b,PackedVector2Array([Vector2(side*6,-11),Vector2(side*12,-5),Vector2(side*13,5),Vector2(side*7,12)]),1.0,Color(.29,.09,.065,.8))
	for n in range(44):
		var a := n*2.39996
		var r := sqrt(float(n)/44)*17
		var p := Vector2(cos(a)*r,sin(a)*r*.82)-Vector2(1,3)
		b.disc(p,.45+float(n%3)*.17,Color(.98,.60,.43,.38),6)
	for side in [-1,1]:
		b.line(Vector2(side*6,-14),Vector2(side*8,-20),2.2,Color(.32,.12,.08))
		ellipsoid(b,Vector2(side*8,-20),Vector2(2.3,2.0),Color(.045,.075,.07))
		b.disc(Vector2(side*8-.6,-20.5),.7,Color(.75,.91,.80),8)
	if armored:
		var bronze := maximum>3
		if bronze: ellipsoid(b,Vector2(-2,3),Vector2(18,18),Color(.075,.18,.20))
		for plate in range(maximum):
			var points := PackedVector2Array()
			var angle := -PI*.5+plate*TAU/maximum
			for step in range(7): points.append(Vector2.from_angle(angle+(step/6.0)*TAU/maximum)*20)
			for step in range(6,-1,-1): points.append(Vector2.from_angle(angle+(step/6.0)*TAU/maximum)*8)
			if plate>=maxi(0,remaining):
				b.polygon(points,Color(.055,.14,.16,.95))
				continue
			b.polygon(points,(Color(.47,.31,.16) if plate%2==0 else Color(.57,.40,.22)) if bronze else Color(.65,.22,.105,.32))
			for n in range(6): b.line(points[n],points[n+1],1.0,Color(.82,.66,.36) if bronze else Color(.83,.40,.20,.65))
			var mid := Vector2.from_angle(angle+PI/maximum)
			b.line(mid*10,mid*17,1.0,Color(.23,.25,.21) if bronze else Color(.30,.095,.06,.6))
			if bronze: b.disc(mid*16,1.1,Color(.83,.72,.43),9)
		if bronze or remaining<maximum: ellipsoid(b,Vector2(-5,6),Vector2(5,6),Color(.11,.47,.51,.8),true)
	cache[key] = b.mesh()
	return cache[key]

static func draw_jelly(c, pos: Vector2, sway: float, pulse: float, scale: float) -> void:
	c.draw_mesh(jelly_mesh(sway,pulse),null,Transform2D(0,Vector2.ONE*scale,0,pos))

static func draw_eel(c, pos: Vector2, wiggle: float, spark: float, scale: float) -> void:
	c.draw_mesh(eel_mesh(wiggle,spark),null,Transform2D(0,Vector2.ONE*scale,0,pos))

static func draw_crab(c, pos: Vector2, claw: float, remaining: int, maximum: int, scale: float) -> void:
	# Quantize only the cached artwork phase, matching the existing tank atlas.
	var pose := clampi(roundi((claw+3)/.75),0,8)
	c.draw_mesh(crab_mesh(-3+pose*.75,remaining,maximum),null,Transform2D(0,Vector2.ONE*scale,0,pos))
