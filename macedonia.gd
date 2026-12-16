extends RefCounted
const FINAL_LOOK = preload("res://final_visuals.gd")
## Original North Macedonia campaign content and procedural art.
const SCENERY = preload("res://macedonia_scenery.gd")
const GEO = preload("res://campaign_geography.gd")
const MAP = preload("res://macedonia_map_data.gd")
const ENEMY_VISUALS = preload("res://enemy_visual_config.gd")
const FINAL_ART = preload("res://nm_final_art.gd")
const FIRST := 52
const LAST := 71
const CITIES := ["OHRID","BITOLA","PRILEP","SKOPJE"]
const LON_LAT := [Vector2(20.8018,41.1170),Vector2(21.3355,41.0323),Vector2(21.5537,41.3456),Vector2(21.4314,41.9965)]
const BOSSES := ["THE BRONZE WARDEN","THE SPIRAL ORACLE","THE RIFT DEVOURER","THE ORICHALC SOVEREIGN"]
const SPEAKERS := ["HQ SCIENTIST","CAPTAIN","HQ SCIENTIST","CAPTAIN","HQ OFFICER","CAPTAIN"]
const LINES := [
	"Captain, we've made a breakthrough. The two white orbs contain an energy source unlike anything we've ever seen.",
	"Can we use it?",
	"Better than that. We've developed two experimental weapons: the Tesla Resonator and the Abyssal Prism.",
	"Then let's put them to work.",
	"Captain, we've received reports of a major enemy offensive in North Macedonia. Ohrid, Bitola and Prilep are requesting immediate assistance.",
	"Prepare the ship. We're heading to North Macedonia."
]
const ENEMY_STATS := {
	6:{"name":"ABYSSAL RAY","hp":14,"score":220,"scrap":14},
	7:{"name":"ORICHALC SENTINEL","hp":32,"score":420,"scrap":28},
	8:{"name":"SPIRAL NAUTILUS","hp":22,"score":300,"scrap":20},
	9:{"name":"RIFT SERPENT","hp":18,"score":260,"scrap":17}
}
const HIT_RADII := {6:32.0,7:36.0,8:31.0,9:29.0} # Solid cores; decorative fins/tentacles stay outside.
static var meshes: Array = []

static func city(level: int, route: Array) -> int:
	var slot := int(float(level-FIRST)/5)
	return int(route[slot]) if slot >= 0 and slot < route.size() else -1
static func mission(level: int) -> int: return (level-FIRST)%5+1
static func selectable(id: int, route: Array, completed: int) -> bool:
	return id >= 0 and id < 4 and route.size() == completed and not route.has(id) and (id < 3 if completed < 3 else (id == 3 and completed == 3))
static func validate(level: int, checkpoint: String, route: Variant, completed: int, story: bool, unlocked: bool) -> bool:
	if not route is Array or completed < 0 or completed > 4 or route.size() > 4: return false
	var seen := []
	for index in range(route.size()):
		var id: Variant = route[index]
		if not id is int or id < 0 or id > 3 or seen.has(id) or (id == 3 and index != 3): return false
		seen.append(id)
	if checkpoint in ["nm_return","nm_hq"]:
		return level == 51 and route.is_empty() and completed == 0 and not story and not unlocked
	if not story or not unlocked: return false
	if checkpoint == "nm_orb_return": return level == LAST and route.size() == 4 and completed == 4
	if checkpoint == "nm_city_shop":
		return completed >= 1 and completed <= 3 and route.size() == completed and level == FIRST+(completed-1)*5+4
	if checkpoint == "nm_map": return level == FIRST+mini(completed,3)*5 and route.size() == completed and completed < 4
	if checkpoint == "nm_complete": return level == LAST and route.size() == 4 and completed == 4
	if checkpoint not in ["nm_travel","nm_playing","nm_shop","nm_boss","nm_level_shop"]: return false
	if level < FIRST or level > LAST or route.size() != completed+1: return false
	if checkpoint == "nm_level_shop" and not (level >= 67 and level <= 71 and completed == 3 and route.back() == 3): return false
	if int(float(level-FIRST)/5) != completed: return false
	if checkpoint == "nm_travel" and mission(level) != 1: return false
	if checkpoint in ["nm_shop","nm_boss"] and mission(level) != 5: return false
	return true

static func draw_background(c: Node2D, time: float, id: int, opacity: float = 1.0, stage: int = 1) -> void:
	SCENERY.draw(c,time,id,stage,opacity)

static var enemy_meshes: Dictionary = {}
static var boss_meshes: Dictionary = {}

static func sentinel_plates(hp: float, maximum: float = 32.0) -> int:
	if hp <= 0: return 0
	var fraction := hp/maxf(1,maximum)
	return 2 if fraction <= .34 else (4 if fraction <= .67 else 6)

static func enemy_mesh(kind: int, frame: int, armor: int = 0) -> ArrayMesh:
	var key := kind*1000+frame*10+armor
	if enemy_meshes.has(key): return enemy_meshes[key]
	var b := SCENERY.Geometry.new()
	var phase := float(frame)*TAU/32
	var p := Vector2.ZERO
	match kind:
		6:
			var wing := 15+sin(phase)*10
			var outline := PackedVector2Array([Vector2(0,-28),Vector2(49,wing),Vector2(17,17),Vector2(0,36),Vector2(-17,17),Vector2(-49,wing)])
			b.polygon(outline,Color(.07,.25,.35))
			b.polygon(PackedVector2Array([Vector2(0,-23),Vector2(44,wing),Vector2(13,11),Vector2(0,29),Vector2(-13,11),Vector2(-44,wing)]),Color(.16,.62,.65))
			for side in [-1,1]:
				b.line(Vector2(0,-17),Vector2(side*38,wing),2,Color(.62,.86,.65))
				b.line(Vector2(side*14,7),Vector2(side*35,wing-1),2,Color(.1,.4,.53))
			b.polygon(PackedVector2Array([Vector2(0,-26),Vector2(9,4),Vector2(0,29),Vector2(-9,4)]),Color(.13,.34,.45))
			b.line(Vector2(0,25),Vector2(sin(phase)*12,55),3,Color(.5,.79,.68))
			b.disc(Vector2(0,-8),5,Color(.92,.76,.35))
		7:
			var points := PackedVector2Array()
			for n in range(6): points.append(Vector2.from_angle(n*TAU/6-PI/2)*38)
			b.polygon(points,Color(.25,.20,.16))
			for n in range(6):
				if (armor == 1 and n in [1,4]) or (armor == 2 and n in [0,1,3,4]): continue
				var a := Vector2.from_angle(n*TAU/6-PI/2)
				var z := Vector2.from_angle((n+1)*TAU/6-PI/2)
				b.polygon(PackedVector2Array([a*34,z*34,z*18,a*18]),Color(.68,.43,.19) if n%2 == 0 else Color(.45,.30,.17))
				b.line(a*34,z*34,2,Color(.92,.72,.35))
			b.disc(p,13,Color(.08,.31,.43))
			b.disc(p,8,Color(.36,.82,.89))
			for side in [-1,1]:
				b.rect(side*40-5,3,10,24,Color(.38,.32,.22))
				b.rect(side*40-3,23,6,6,Color(.94,.71,.31))
		8:
			b.disc(p,33,Color(.13,.11,.25),24)
			b.disc(p,29,Color(.35,.22,.47),24)
			var previous := Vector2.ZERO
			for n in range(1,45):
				var next := Vector2.from_angle(n*.32+phase)*n*.61
				b.line(previous,next,3,Color(.86,.63,.37))
				previous = next
			for n in range(4):
				b.line(Vector2(-21+n*14,21),Vector2(-26+n*17,46+sin(phase+n)*8),4,Color(.55,.35,.69))
			b.disc(Vector2(0,-5),5,Color(.83,.88,.72))
		9:
			for n in range(6,-1,-1):
				var q := Vector2(sin(phase-n*.65)*14,n*10-24)
				b.disc(q,15-n,Color(.17,.11,.26),12)
				b.disc(q-Vector2(1,2),12-n,Color(.51-n*.045,.27,.68-n*.04),12)
				b.line(q+Vector2(-4,-4),q+Vector2(4,-4),2,Color(.76,.49,.73))
			b.disc(Vector2(sin(phase)*14,-26),5,Color(1,.77,.29))
	# Shared faction engraving; kept within each established silhouette.
	b.line(Vector2(-3,-10),Vector2(0,-6),1.5,Color(.8,.96,.94))
	b.line(Vector2(0,-6),Vector2(3,-10),1.5,Color(.8,.96,.94))
	enemy_meshes[key] = FINAL_LOOK.hull_mesh(b)
	return enemy_meshes[key]

static func warm_art() -> void:
	FINAL_ART.prepare()

static func draw_enemy(c: Node2D, e: Dictionary, time: float) -> void:
	FINAL_ART.enemy(c,e,time)

static func bronze_warden(c: Node2D, p: Vector2, time: float, phase: int) -> void:
	if not boss_meshes.has(0):
		var b := SCENERY.Geometry.new()
		b.polygon(PackedVector2Array([Vector2(-48,-62),Vector2(48,-62),Vector2(68,-12),Vector2(51,59),Vector2(0,78),Vector2(-51,59),Vector2(-68,-12)]),Color(.27,.21,.15))
		b.polygon(PackedVector2Array([Vector2(-39,-52),Vector2(39,-52),Vector2(51,-9),Vector2(37,45),Vector2(0,61),Vector2(-37,45),Vector2(-51,-9)]),Color(.65,.43,.23))
		for side in [-1,1]:
			b.polygon(PackedVector2Array([Vector2(side*51,-41),Vector2(side*88,-22),Vector2(side*92,31),Vector2(side*65,49),Vector2(side*50,12)]),Color(.46,.31,.20))
			b.line(Vector2(side*58,-23),Vector2(side*79,24),5,Color(.88,.65,.32))
			b.rect(side*69-9,45,18,20,Color(.21,.23,.22))
			b.rect(side*69-5,56,10,8,Color(.40,.87,.83))
		for y in [-35,-13,10,33]: b.line(Vector2(-29,y),Vector2(29,y),3,Color(.88,.66,.32))
		b.disc(Vector2.ZERO,19,Color(.09,.26,.32))
		boss_meshes[0] = FINAL_LOOK.hull_mesh(b)
	c.draw_mesh(boss_meshes[0],null,Transform2D(sin(time*.65)*.045,p))
	c.draw_circle(p,11+sin(time*4)*2,Color(.38,.9,.91) if phase == 1 else Color(1,.57,.2))

static func move_enemy(e: Dictionary, delta: float) -> void:
	if e.get("nm_waiting",false): return
	e["prev_pos"] = e["pos"]
	var slow: float = float(e.get("tesla_slow",0.0))
	e["tesla_slow"] = maxf(0,slow-delta)
	e["age"] = float(e.get("age",0.0))+delta*(0.75 if slow>0 else 1.0)
	var t := float(e["age"])
	var id: int = e["kind"]
	var fraction := clampf(t/2.7,0,1)
	var p: Vector2 = Vector2(e["start"]).lerp(e["target"],smoothstep(0,1,fraction))
	if fraction == 1:
		var a := t-2.7
		match id:
			6: p += Vector2(sin(a*1.8)*65,sin(a*2.5)*17)
			7: p += Vector2(sin(a*.8)*28,sin(a*.5)*9)
			8: p += Vector2(cos(a*1.6)*29-29,sin(a*1.6)*29)
			9: p += Vector2(sin(a*2.3)*78,sin(a*4.6)*12)
		if e.has("nm_formation_slot"):
			# Keep each class's oscillation and attack identity inside its formation
			# lane; dense waves must not cross solid hitboxes or the frontline.
			var offset := p-Vector2(e["target"])
			p = Vector2(e["target"])+Vector2(offset.x*10.0/[65,28,58,78][id-6],offset.y*6.0/[17,9,29,12][id-6])
	e["pos"] = p

static func draw_boss(c: Node2D, pos: Vector2, id: int, time: float, phase: int = 1) -> void:
	FINAL_ART.boss(c,pos,id,time,phase)

static func spiral_oracle(c: Node2D, p: Vector2, time: float, phase: int) -> void:
	if not boss_meshes.has(1):
		var b := SCENERY.Geometry.new()
		b.disc(Vector2.ZERO,77,Color(.14,.12,.24),32)
		b.disc(Vector2.ZERO,69,Color(.36,.24,.45),32)
		var previous := Vector2.ZERO
		for i in range(1,82):
			var next := Vector2.from_angle(i*.26)*i*.77
			b.line(previous,next,4,Color(.87,.64,.37))
			previous = next
		for n in range(6):
			var direction := Vector2.from_angle(n*TAU/6)
			b.polygon(PackedVector2Array([direction*66+direction.orthogonal()*12,direction*101,direction*66-direction.orthogonal()*12]),Color(.56,.40,.61))
			b.disc(direction*81,4,Color(.73,.90,.85))
		b.disc(Vector2.ZERO,17,Color(.11,.23,.30))
		boss_meshes[1] = FINAL_LOOK.hull_mesh(b)
	c.draw_mesh(boss_meshes[1],null,Transform2D(time*.12,p))
	c.draw_circle(p,11+sin(time*5)*2,Color(.64,.86,.91) if phase == 1 else Color(1,.65,.27))

static func rift_devourer(c: Node2D, p: Vector2, time: float, phase: int) -> void:
	if not boss_meshes.has(2):
		var b := SCENERY.Geometry.new()
		for i in range(6,-1,-1):
			var center := Vector2(sin(i*.9)*33,-61+i*19)
			b.disc(center,42-i*2,Color(.19,.14,.29),16)
			b.disc(center+Vector2(-4,-5),33-i*2,Color(.45-i*.025,.29,.48),16)
			for side in [-1,1]:
				b.polygon(PackedVector2Array([center+Vector2(side*(30-i*2),-10),center+Vector2(side*(62-i*4),8),center+Vector2(side*(26-i*2),13)]),Color(.58,.43,.53))
		b.polygon(PackedVector2Array([Vector2(-50,15),Vector2(0,-16),Vector2(50,15),Vector2(40,62),Vector2(0,82),Vector2(-40,62)]),Color(.39,.25,.39))
		b.polygon(PackedVector2Array([Vector2(-31,32),Vector2(0,13),Vector2(31,32),Vector2(0,65)]),Color(.10,.14,.25))
		for side in [-1,1]:
			b.disc(Vector2(side*23,11),6,Color(.95,.74,.33))
			b.line(Vector2(side*32,34),Vector2(side*11,46),5,Color(.77,.68,.47))
		boss_meshes[2] = FINAL_LOOK.hull_mesh(b)
	c.draw_mesh(boss_meshes[2],null,Transform2D(sin(time*1.2)*.045,p))
	c.draw_circle(p+Vector2(0,39),9+sin(time*6)*2,Color(.64,.35,.83) if phase == 1 else Color(.98,.49,.39))

static func orichalc_sovereign(c: Node2D, p: Vector2, time: float, phase: int) -> void:
	var key := 30+clampi(phase,1,3)
	var core: Color = [Color(.35,.84,.89),Color(.70,.43,.91),Color(1,.48,.22)][clampi(phase,1,3)-1]
	if not boss_meshes.has(key):
		var b := SCENERY.Geometry.new()
		b.polygon(PackedVector2Array([Vector2(-57,-91),Vector2(57,-91),Vector2(88,-23),Vector2(67,74),Vector2(0,111),Vector2(-67,74),Vector2(-88,-23)]),Color(.24,.25,.28))
		b.polygon(PackedVector2Array([Vector2(-43,-76),Vector2(43,-76),Vector2(69,-16),Vector2(48,59),Vector2(0,84),Vector2(-48,59),Vector2(-69,-16)]),Color(.64,.45,.22))
		for side in [-1,1]:
			var extent := 155.0 if phase >= 2 else 139.0
			b.polygon(PackedVector2Array([Vector2(side*53,-65),Vector2(side*extent,-39),Vector2(side*(extent-7),29),Vector2(side*91,63),Vector2(side*64,29)]),Color(.42,.35,.26))
			b.line(Vector2(side*75,-35),Vector2(side*(extent-18),4),5,Color(.88,.67,.31))
			b.disc(Vector2(side*100,31),16,Color(.10,.24,.32),16)
			b.disc(Vector2(side*100,31),10,core,16)
			b.rect(side*82-10,63,20,20,Color(.16,.22,.28))
			b.rect(side*82-6,77,12,8,core)
		# The crown and segmented mantle distinguish the Guardian from the Warden.
		for n in range(5):
			var x := -48+n*24.0
			b.polygon(PackedVector2Array([Vector2(x-10,-72),Vector2(x,-122-absf(n-2)*4),Vector2(x+10,-72)]),Color(.84,.64,.31))
		for n in range(6):
			var angle := n*TAU/6-PI/2
			if phase == 3 and n%2 == 0: continue
			b.line(Vector2.from_angle(angle)*48,Vector2.from_angle(angle)*72,10,Color(.85,.65,.32))
		b.disc(Vector2.ZERO,47,Color(.11,.22,.29),32)
		b.disc(Vector2.ZERO,32,core.darkened(.35),24)
		for side in [-1,1]: b.line(Vector2(side*39,-16),Vector2(side*27,32),3,Color(.83,.69,.42))
		boss_meshes[key] = FINAL_LOOK.hull_mesh(b)
	c.draw_mesh(boss_meshes[key],null,Transform2D(sin(time*.6)*.025,p))
	c.draw_circle(p,24+sin(time*(3+phase))*2,core)
	c.draw_circle(p+Vector2(-5,-7),11,Color(.88,.92,.78,.75))

static func draw_weapon(c: Node2D, bullet: Dictionary) -> void:
	FINAL_LOOK.projectile(c,bullet)
