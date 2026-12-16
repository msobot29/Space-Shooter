extends RefCounted
const FINAL_LOOK = preload("res://final_visuals.gd")
## Original mythological silhouettes, cached geometry; no external sprite assets.
const GEO = preload("res://macedonia_scenery.gd")
const BLUE := Color(.075,.23,.32)
const BRONZE := Color(.56,.36,.19)
const GOLD := Color(.86,.67,.30)
const CYAN := Color(.27,.94,.94)
static var meshes: Dictionary = {}
static var rings: Array[ArrayMesh] = []

static func ring_mesh(radius: float, index: int) -> ArrayMesh:
	var b := GEO.Geometry.new()
	for n in range(32):
		var a := n*TAU/32
		var z := (n+1)*TAU/32
		b.line(Vector2(cos(a),sin(a)*.72)*radius,Vector2(cos(z),sin(z)*.72)*radius,3.0,BRONZE if n%4 == 0 else GOLD)
	for n in range(6):
		var p := Vector2(cos(n*TAU/6),sin(n*TAU/6)*.72)*radius
		b.line(p*.87,p*1.03,1.5,CYAN if index == 1 else Color(.95,.85,.52))
	return b.mesh()

static func mesh(kind: int, shell: int = 6) -> ArrayMesh:
	var key := kind*10+shell
	if meshes.has(key): return meshes[key]
	var b := GEO.Geometry.new()
	match kind:
		10: # Downward-pointing trident: three separate blades around a keel.
			b.polygon(PackedVector2Array([Vector2(0,-30),Vector2(11,-12),Vector2(9,8),Vector2(0,30),Vector2(-9,8),Vector2(-11,-12)]),BLUE)
			b.polygon(PackedVector2Array([Vector2(-11,-17),Vector2(-27,-8),Vector2(-24,25),Vector2(-15,12),Vector2(-16,-2),Vector2(-5,-4)]),Color(.10,.25,.34))
			b.polygon(PackedVector2Array([Vector2(11,-17),Vector2(27,-8),Vector2(24,25),Vector2(15,12),Vector2(16,-2),Vector2(5,-4)]),Color(.15,.30,.36))
			for side in [-1,1]:
				b.line(Vector2(side*23,-3),Vector2(side*23,17),2,GOLD)
				b.line(Vector2(side*6,-11),Vector2(side*5,6),1.5,GOLD)
			b.polygon(PackedVector2Array([Vector2(0,-15),Vector2(6,-1),Vector2(0,13),Vector2(-6,-1)]),CYAN)
			b.line(Vector2(0,16),Vector2(0,27),2,Color(.95,.86,.52))
		11: # Broad tower shield and six removable original orichalc plates.
			b.polygon(PackedVector2Array([Vector2(-24,-34),Vector2(24,-34),Vector2(37,-17),Vector2(34,23),Vector2(18,34),Vector2(-18,34),Vector2(-34,23),Vector2(-37,-17)]),BLUE)
			for side in [-1,1]:
				b.rect(side*31-4,-16,8,40,BRONZE)
				b.line(Vector2(side*32,-12),Vector2(side*30,17),2,GOLD)
				b.rect(side*20-3,19,6,15,Color(.08,.32,.38))
			b.disc(Vector2.ZERO,19,Color(.08,.35,.40),12)
			b.disc(Vector2.ZERO,12,CYAN,12)
			b.disc(Vector2(-3,-4),5,Color(.84,1,1),12)
			# These centers/order exactly match existing sentinel fragment origins.
			for i in range(shell):
				var p := Vector2.from_angle(-PI/2+(float([2,5,0,3,1,4][i])+.5)*TAU/6)*26
				b.polygon(PackedVector2Array([p+Vector2(-9,-7),p+Vector2(6,-9),p+Vector2(10,2),p+Vector2(4,8),p+Vector2(-9,6)]),BRONZE)
				b.line(p+Vector2(-6,-5),p+Vector2(5,-6),3,GOLD)
				b.line(p+Vector2(-3,-1),p+Vector2(3,3),1.5,CYAN)
		12: # Sea-spirit mantle; armor never resembles a conventional ship hull.
			b.polygon(PackedVector2Array([Vector2(0,-31),Vector2(11,-20),Vector2(12,-3),Vector2(27,13),Vector2(15,31),Vector2(9,16),Vector2(0,24),Vector2(-9,16),Vector2(-15,31),Vector2(-27,13),Vector2(-12,-3),Vector2(-11,-20)]),Color(.16,.78,.79,.60))
			b.polygon(PackedVector2Array([Vector2(0,-27),Vector2(9,-15),Vector2(6,0),Vector2(0,12),Vector2(-6,0),Vector2(-9,-15)]),Color(.38,.96,.92,.76))
			for side in [-1,1]:
				b.polygon(PackedVector2Array([Vector2(side*10,-13),Vector2(side*21,-3),Vector2(side*17,9),Vector2(side*9,2)]),BLUE)
				b.line(Vector2(side*14,-5),Vector2(side*17,2),2,GOLD)
				b.line(Vector2(side*8,12),Vector2(side*14,26),2,Color(.47,1,.94,.6))
			b.line(Vector2(-4,-14),Vector2(4,-14),2,Color(.89,1,1))
		13:
			b.disc(Vector2.ZERO,13,BLUE,12)
			b.disc(Vector2.ZERO,8,CYAN,16)
			b.disc(Vector2(-2,-3),3,Color(.91,1,1),12)
			for side in [-1,1]: b.rect(side*12-2,-4,4,8,BRONZE)
	b.line(Vector2(-3,9),Vector2(0,13),1.4,GOLD)
	b.line(Vector2(0,13),Vector2(3,9),1.4,GOLD)
	meshes[key] = FINAL_LOOK.hull_mesh(b)
	return meshes[key]

static func ensure_rings() -> void:
	if not rings.is_empty(): return
	for i in range(3): rings.append(ring_mesh(26-i*6,i))

static func draw_body(g, kind: int, shell: int, pos: Vector2, age: float, alpha: float = 1) -> void:
	var tint := Color(1,1,1,alpha)
	g.draw_mesh(mesh(kind,shell),null,Transform2D(sin(age*1.7)*.025,pos),tint)
	if kind == 13:
		ensure_rings()
		for i in range(3): g.draw_mesh(rings[i],null,Transform2D(age*(.38+i*.15)*(-1 if i == 1 else 1)+i*.6,pos),tint)

static func echoes(enemy: Dictionary) -> bool:
	return enemy.kind == 12 and float(enemy.age) >= 2.8 and fposmod(float(enemy.age)-2.8,7.0) >= 3.0 and fposmod(float(enemy.age)-2.8,7.0) < 5.2

static func draw(g, enemy: Dictionary) -> void:
	var kind: int = enemy.kind
	var shell: int = g.SR_ART.plates(float(enemy.hp),float(enemy.visual_armor_max_hp)) if kind == 11 else 6
	var pos: Vector2 = g.coral_colossus_draw_position(enemy) if kind == 11 else enemy.pos
	var age: float = enemy.age
	if echoes(enemy):
		for side in [-1,1]: draw_body(g,12,6,pos+Vector2(side*(28+sin(age*2)*5),-7),age,.18)
	draw_body(g,kind,shell,pos,age)
	if kind == 11 and shell <= 2: g.draw_circle(pos,11+sin(g.level_time*7)*2,Color(.3,.9,1,.25))
	var warning: float = float(enemy.get("sr_warning",0))
	if warning > 0:
		var pulse := .45+.25*sin(age*22)
		g.draw_circle(pos,12+sin(age*14)*2,Color(.5,1,1,pulse))
		if kind == 11:
			for side in [-1,1]: g.draw_line(pos+Vector2(side*20,29),pos+Vector2(side*20,54),Color(1,.74,.32,.65),3,true)
		else: g.draw_arc(pos,31,0,TAU,28,Color(.9,.76,.4,.5),2,true)

static func destruction(g, effect: Dictionary) -> void:
	var age: float = float(effect.duration)-float(effect.time)
	var fade := clampf(float(effect.time)/float(effect.duration),0,1)
	var pos: Vector2 = effect.pos
	var kind: int = effect.sr_kind
	if kind == 13:
		ensure_rings()
		for i in range(3):
			var offset := Vector2.from_angle(i*TAU/3)*age*65+Vector2(0,age*age*55)
			g.draw_mesh(rings[i],null,Transform2D(age*(3+i),pos+offset),Color(1,1,1,fade))
		g.CACHED_COMBAT_ART.circle(g,pos,18*fade,Color(.75,1,1,fade*.7))
	elif kind == 10:
		for i in range(3):
			var p := pos+Vector2((i-1)*(13+age*58),age*age*90-age*45)
			var axis := Vector2.from_angle(age*(i-1)*7)*6
			var tip := axis.orthogonal()*15
			g.draw_colored_polygon(PackedVector2Array([p-axis-tip,p+axis-tip,p+tip]),Color(.2,.38,.45,fade))
			g.draw_line(p-axis-tip,p+tip,Color(.85,.73,.4,fade),2,true)
			var spark := pos+Vector2.from_angle(i*TAU/3)*(12+age*70)
			g.draw_polyline(PackedVector2Array([spark,spark+Vector2(4,-6),spark+Vector2(-2,-10),spark+Vector2(4,-15)]),Color(.4,1,1,fade*fade),1.5,true)
	else:
		for i in range(12):
			var axis := Vector2.from_angle(i*TAU/12)
			g.CACHED_COMBAT_ART.circle(g,pos+axis*(8+age*(35+i%3*12)),(2+i%3)*fade,Color(.4,1,.91,fade*.75))
		for side in [-1,1]:
			var p := pos+Vector2(side*(12+age*40),age*age*130)
			g.draw_line(p,p+Vector2(side*9,12).rotated(age*side*6),Color(.24,.39,.49,fade),6,true)
	g.draw_destruction_burst(pos,fade,.40,CYAN,Color(.8,1,.9))
