extends RefCounted
const FINAL_LOOK = preload("res://final_visuals.gd")
const ART = preload("res://macedonia_scenery.gd")
const ROSTER = preload("res://serbian_enemy_art.gd")
static var bosses: Dictionary = {}

static func plates(hp: float, maximum: float) -> int:
	return clampi(ceili(hp/maxf(1,maximum)*6),0,6)

static func enemy_mesh(kind: int, shell: int = 6) -> ArrayMesh:
	return ROSTER.mesh(kind,shell)

static func draw_enemy(g, enemy: Dictionary) -> void:
	ROSTER.draw(g,enemy)

static func boss_mesh(id: int, shell: int = 6) -> ArrayMesh:
	var key := id*10+shell
	if bosses.has(key): return bosses[key]
	var b := ART.Geometry.new()
	match id:
		0:
			b.polygon(PackedVector2Array([Vector2(-67,-68),Vector2(67,-68),Vector2(83,58),Vector2(0,88),Vector2(-83,58)]),Color(.27,.31,.28))
			for side in [-1,1]:
				b.rect(side*86-14,-50,28,114,Color(.40,.43,.35))
				for n in range(4): b.rect(side*86-10,-45+n*27,20,13,Color(.66,.58,.37))
				b.rect(side*57-10,45,20,33,Color(.16,.25,.29))
			b.rect(-59,-88,118,27,Color(.62,.57,.37))
			for n in range(5): b.rect(-59+n*25,-88,13,13,Color(.85,.74,.43))
			b.polygon(PackedVector2Array([Vector2(-40,-24),Vector2(40,-24),Vector2(35,36),Vector2(0,60),Vector2(-35,36)]),Color(.52,.45,.28))
		1:
			b.polygon(PackedVector2Array([Vector2(0,-70),Vector2(67,-34),Vector2(120,35),Vector2(86,58),Vector2(0,69),Vector2(-86,58),Vector2(-120,35),Vector2(-67,-34)]),Color(.13,.31,.42))
			b.polygon(PackedVector2Array([Vector2(0,-55),Vector2(51,-21),Vector2(81,42),Vector2(0,53),Vector2(-81,42),Vector2(-51,-21)]),Color(.29,.53,.57))
			for side in [-1,1]:
				b.rect(side*88-12,-8,24,54,Color(.17,.28,.38))
				b.line(Vector2(side*92,11),Vector2(side*107,37),5,Color(.39,.86,1))
				b.disc(Vector2(side*60,38),14,Color(.14,.70,.88))
			b.rect(-22,-22,44,48,Color(.10,.23,.34))
		2:
			b.polygon(PackedVector2Array([Vector2(-52,-75),Vector2(52,-75),Vector2(68,57),Vector2(0,104),Vector2(-68,57)]),Color(.22,.25,.28))
			for side in [-1,1]:
				b.rect(side*78-22,-46,44,103,Color(.27,.31,.34))
				b.rect(side*62-7,-104,14,39,Color(.58,.38,.24))
				b.rect(side*68-9,47,18,42,Color(.82,.39,.20))
			b.disc(Vector2.ZERO,42,Color(.70,.30,.16),24)
			b.disc(Vector2.ZERO,29,Color(.14,.24,.29),24)
			for n in range(shell):
				var p := Vector2.from_angle(-PI/2+(float([2,5,0,3,1,4][n])+.5)*TAU/6)*55
				b.disc(p,20,Color(.55,.53,.40),6)
				b.disc(p-Vector2(4,6),8,Color(.81,.66,.35),6)
	b.disc(Vector2.ZERO,18,Color(.10,.26,.32),20)
	b.disc(Vector2.ZERO,11,Color(.39,.85,.89),20)
	bosses[key] = FINAL_LOOK.hull_mesh(b)
	return bosses[key]

static func draw_boss(g) -> void:
	var id: int = g.SERBIA.city(g.level,g.sr_route)
	var shell := plates(g.boss.hp,g.boss.max_hp) if id == 2 else 6
	g.draw_mesh(boss_mesh(id,shell),null)
	if id == 0 and g.boss_warning_time > 0:
		# Brief siege posture: the existing side armor shutters close over the core.
		for side in [-1,1]:
			g.draw_line(Vector2(side*62,7),Vector2(side*24,38),Color(.74,.65,.41),15,true)
			g.draw_line(Vector2(side*60,3),Vector2(side*22,34),Color(.91,.77,.45),3,true)
	if id == 2:
		var turn: float = float(g.boss.get("turret_angle",0))
		g.draw_line(Vector2.ZERO,Vector2.DOWN.rotated(turn)*64,Color(.74,.50,.29),14,true)
		g.draw_circle(Vector2.ZERO,12,Color(1,.47,.20))
	if g.boss_warning_time > 0:
		var color := Color(.3,.8,1) if id == 1 else Color(1,.57,.24)
		g.draw_circle(Vector2(0,-23),24,Color(color,.25+.15*sin(g.level_time*20)))
		g.draw_circle(Vector2(0,-23),10,color)
