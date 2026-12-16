extends RefCounted
const FINAL_LOOK = preload("res://final_visuals.gd")
const MOTION = preload("res://environment_motion.gd")
## Original stylized aerial scenery. Landmark silhouettes are interpretations,
## not survey models; gameplay maps continue using campaign_geography.gd.
const TITLES := [
	["LAKE APPROACH","KANEO HEADLAND","OLD TOWN HEIGHTS","FORTRESS SHORE","BRONZE HORIZON"],
	["PELISTER APPROACH","SIROK SOKAK","CLOCK TOWER SQUARE","HERACLEA TERRACES","SPIRAL OVER BITOLA"],
	["PELAGONIA FIELDS","GRANITE PASS","VAROS HEIGHTS","MARKO'S TOWERS","RIFT ABOVE PRILEP"],
	["VARDAR APPROACH","STONE BRIDGE","KALE HEIGHTS","CITY UNDER SIEGE","THE SOVEREIGN'S GATE"]
]
static var cache: Dictionary = {}

class Geometry extends RefCounted:
	var vertices := PackedVector3Array()
	var colors := PackedColorArray()
	var emitters: Array[Vector2] = []
	func polygon(points: PackedVector2Array, color: Color) -> void:
		var triangles := Geometry2D.triangulate_polygon(points)
		for index in triangles:
			vertices.append(Vector3(points[index].x,points[index].y,0))
			colors.append(color)
	func rect(x: float, y: float, w: float, h: float, color: Color) -> void:
		polygon(PackedVector2Array([Vector2(x,y),Vector2(x+w,y),Vector2(x+w,y+h),Vector2(x,y+h)]),color)
	func line(a: Vector2, b: Vector2, width: float, color: Color) -> void:
		var n := (b-a).orthogonal().normalized()*width*.5
		polygon(PackedVector2Array([a+n,b+n,b-n,a-n]),color)
	func disc(p: Vector2, radius: float, color: Color, sides: int = 16) -> void:
		var points := PackedVector2Array()
		for i in range(sides): points.append(p+Vector2.from_angle(i*TAU/sides)*radius)
		polygon(points,color)
	func mesh() -> ArrayMesh:
		var arrays := []
		arrays.resize(Mesh.ARRAY_MAX)
		arrays[Mesh.ARRAY_VERTEX] = vertices
		arrays[Mesh.ARRAY_COLOR] = colors
		var result := ArrayMesh.new()
		if not vertices.is_empty(): result.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
		return result
	func append_clipped(other: Geometry, bounds: Rect2) -> void:
		# Clip triangles once while baking, rather than adding canvas clip nodes or
		# changing the terrain/structure draw order. Damage uses flat face colors.
		var outline := PackedVector2Array([bounds.position,Vector2(bounds.end.x,bounds.position.y),bounds.end,Vector2(bounds.position.x,bounds.end.y)])
		for i in range(0,other.vertices.size(),3):
			var face := PackedVector2Array()
			for n in range(3): face.append(Vector2(other.vertices[i+n].x,other.vertices[i+n].y))
			for clipped in Geometry2D.intersect_polygons(face,outline):
				polygon(clipped,other.colors[i])

static func title(id: int, stage: int) -> String: return TITLES[clampi(id,0,3)][clampi(stage,1,5)-1].to_upper()

static func house(b: Geometry, p: Vector2, width: float, height: float, wall: Color, roof: Color) -> void:
	b.polygon(PackedVector2Array([p+Vector2(8,8),p+Vector2(width+13,8),p+Vector2(width+13,height+12),p+Vector2(8,height+12)]),Color(0,0,0,.19))
	b.rect(p.x,p.y,width,height,wall)
	b.rect(p.x+width-9,p.y,9,height,wall.darkened(.23))
	b.polygon(PackedVector2Array([p+Vector2(-5,0),p+Vector2(width*.5,-17),p+Vector2(width+5,0)]),roof)
	b.line(p+Vector2(3,0),p+Vector2(width*.5,-13),2,roof.lightened(.16))
	for x in range(2):
		for y in range(2): b.rect(p.x+8+x*(width-24),p.y+9+y*21,7,11,Color(.12,.21,.25))
	b.rect(p.x+width*.46,p.y+height-19,10,19,wall.darkened(.5))
	damage(b,p,width,height,int(p.x+p.y)%5)

## Deterministic masonry damage. Built into cached meshes, never gameplay RNG.
static func damage(b: Geometry, p: Vector2, width: float, height: float, variant: int = 0) -> void:
	b.emitters.append(p+Vector2(width*(.24 if variant%2 == 0 else .52),height*.18))
	var pieces := Geometry.new()
	damage_pieces(pieces,p,width,height,variant)
	# Keep cavities on the facade and rubble within a small local apron. Shared
	# by coastal patches, Macedonian houses and Serbian apartment/industrial art.
	b.append_clipped(pieces,Rect2(p-Vector2(3,5),Vector2(width+6,height+13)))

static func damage_pieces(b: Geometry, p: Vector2, width: float, height: float, variant: int) -> void:
	var x := p.x+width*(.24 if variant%2 == 0 else .52)
	var y := p.y+height*.18
	var dark := Color(.065,.075,.08)
	# Jagged roof cavity, exposed snapped rafters and a scorched facade.
	b.polygon(PackedVector2Array([Vector2(x-8,y-14),Vector2(x+width*.27,y-8),Vector2(x+width*.18,y+height*.30),Vector2(x+2,y+height*.40),Vector2(x-12,y+9)]),dark)
	b.line(Vector2(x-6,y-8),Vector2(x+width*.17,y+height*.17),3,Color(.30,.25,.20))
	b.line(Vector2(x+width*.23,y-3),Vector2(x+3,y+height*.28),2,Color(.38,.30,.23))
	b.line(p+Vector2(width*.72,height*.43),p+Vector2(width*.60,height*.65),2,dark)
	b.line(p+Vector2(width*.60,height*.65),p+Vector2(width*.69,height*.85),2,dark)
	for i in range(7):
		var q := p+Vector2(width*.12+float((i*19+variant*7)%int(maxf(12,width*.8))),height+3+(i%3)*5)
		b.polygon(PackedVector2Array([q,q+Vector2(8,-6-i%3),q+Vector2(14,4),q+Vector2(3,7)]),Color(.32+i%2*.07,.30,.25))

static func crater(b: Geometry, p: Vector2, radius: float) -> void:
	b.disc(p,radius+7,Color(.075,.075,.075,.38),14)
	b.disc(p,radius,Color(.24,.22,.19),12)
	b.disc(p+Vector2(1,-2),radius*.73,Color(.075,.085,.085),11)
	for i in range(5):
		var d := Vector2.from_angle(i*TAU/5+.3)
		b.line(p+d*radius,p+d*(radius+17),2,Color(.09,.10,.10,.7))

static func breach(b: Geometry, p: Vector2, width: float = 25.0) -> void:
	b.polygon(PackedVector2Array([p+Vector2(-width,-12),p+Vector2(-5,-5),p+Vector2(2,-12),p+Vector2(width,1),p+Vector2(width-8,26),p+Vector2(1,20),p+Vector2(-width,30)]),Color(.065,.14,.16))
	for i in range(4):
		b.line(p+Vector2(-width+i*7,0),p+Vector2(-width+10+i*6,17+i*3),2,Color(.34,.31,.25))

static func fortress(b: Geometry, p: Vector2, width: float, color: Color) -> void:
	b.rect(p.x+10,p.y+10,width,35,color.darkened(.25))
	b.rect(p.x,p.y,width,30,color)
	for i in range(int(width/16)):
		b.rect(p.x+i*16,p.y-8,9,10,color.lightened(.08))
	for x in [0.0,width-28]:
		b.rect(p.x+x-4,p.y-26,32,59,color.lightened(.08))
		b.rect(p.x+x+18,p.y-26,10,59,color.darkened(.2))
		for n in range(3): b.rect(p.x+x-4+n*12,p.y-33,7,10,color.lightened(.15))
		b.rect(p.x+x+8,p.y-7,5,11,color.darkened(.55))
	b.rect(p.x+width*.45,p.y+11,19,19,color.darkened(.65))
	breach(b,p+Vector2(width*.7,0),17)

static func ridge(b: Geometry, y: float, color: Color, ridge_phase: float, high: float) -> void:
	var points := PackedVector2Array([Vector2(-50,y+170)])
	for x in range(-50,801,50): points.append(Vector2(x,y-sin(x*.012+ridge_phase)*high-cos(x*.023+ridge_phase)*high*.3))
	points.append(Vector2(800,y+170))
	var first := b.vertices.size()
	b.polygon(points,color)
	# Blend the closing edge into the base instead of scrolling a straight cut
	# across the lake/fields. Cached vertex colors add no per-frame geometry work.
	for i in range(first,b.vertices.size()):
		var tint := color
		tint.a *= 1.0-smoothstep(y+55,y+170,b.vertices[i].y)
		b.colors[i] = tint

static func street_half_width(y: float) -> float:
	return 110-25*cos(y*TAU/1440)

static func river_shift(y: float) -> float:
	return sin(y*TAU/1440)*25

static func invasion(b: Geometry, stage: int, tint: Color) -> void:
	# Angular cyan/violet machines are separate from warm masonry landmarks.
	for i in range(stage+1):
		var p := Vector2(36 if i%2 == 0 else 650,230+i*215)
		b.polygon(PackedVector2Array([p+Vector2(0,-40),p+Vector2(22,-14),p+Vector2(16,40),p+Vector2(-16,40),p+Vector2(-22,-14)]),Color(.075,.13,.21))
		b.line(p+Vector2(0,-27),p+Vector2(0,28),3,tint)
		b.line(p+Vector2(-13,11),p+Vector2(0,-5),2,tint.darkened(.2))

static func ohrid(stage: int, far: Geometry, middle: Geometry, near: Geometry) -> void:
	var greens := Color(.17,.32,.27)
	ridge(far,230,Color(.12,.26,.33),stage*.2,55)
	ridge(far,290,Color(.18,.36,.37),2+stage*.2,42)
	# Shore peninsulas are asymmetrical, leaving the lake as the clear play lane.
	middle.polygon(PackedVector2Array([Vector2(0,120),Vector2(130,150),Vector2(215,290),Vector2(200,480),Vector2(90,590),Vector2(0,620)]),greens)
	middle.polygon(PackedVector2Array([Vector2(720,420),Vector2(580,470),Vector2(510,670),Vector2(555,880),Vector2(720,970)]),greens.darkened(.12))
	for i in range(6+stage):
		var house_position := Vector2(14+(i%3)*49,190+int(float(i)/3)*69+(stage%2)*20)
		house(middle,house_position,38,43,Color(.68,.65,.51),Color(.43,.22,.16))
	fortress(middle,Vector2(22,135+stage*9),153,Color(.50,.46,.32))
	if stage in [1,4]:
		middle.rect(180,840,150,16,Color(.43,.39,.29))
		for x in [190,235,280]: middle.rect(x,850,8,45,Color(.31,.30,.25))
	if stage == 5:
		middle.line(Vector2(565,1090),Vector2(415,1230),5,Color(.20,.62,.68,.25))
		middle.line(Vector2(415,1230),Vector2(510,1320),5,Color(.20,.62,.68,.25))
	# Kaneo: cross-in-square church with an octagonal drum on a lake headland.
	var p := Vector2(100,430 if stage in [1,2,5] else 580)
	middle.polygon(PackedVector2Array([p+Vector2(-82,65),p+Vector2(-45,-15),p+Vector2(70,18),p+Vector2(91,85),p+Vector2(-40,108)]),Color(.40,.40,.28))
	middle.rect(p.x-28,p.y,57,57,Color(.72,.51,.33))
	middle.rect(p.x-45,p.y+15,91,28,Color(.63,.43,.29))
	middle.polygon(PackedVector2Array([p+Vector2(-48,15),p+Vector2(0,-12),p+Vector2(48,15)]),Color(.46,.23,.19))
	middle.rect(p.x-14,p.y-34,28,29,Color(.72,.52,.33))
	middle.polygon(PackedVector2Array([p+Vector2(-20,-34),p+Vector2(0,-53),p+Vector2(20,-34)]),Color(.48,.23,.20))
	for x in [-8,5]: middle.rect(p.x+x,p.y-25,4,12,Color(.17,.24,.24))
	middle.line(p+Vector2(0,-56),p+Vector2(0,-66),2,Color(.68,.53,.35))
	middle.line(p+Vector2(-4,-62),p+Vector2(4,-62),2,Color(.68,.53,.35))
	# Lake surface motion belongs to the middle terrain layer, not near props.
	for i in range(9):
		var p2 := Vector2(700 if i%2 == 0 else 9,70+i*156)
		near.disc(p2,22,Color(.09,.23,.17))
	invasion(near,stage,Color(.20,.72,.76,.65))

static func build(id: int, stage: int) -> Dictionary:
	id = clampi(id,0,3)
	stage = clampi(stage,1,5)
	var far := Geometry.new()
	var middle := Geometry.new()
	var near := Geometry.new()
	match id:
		0: ohrid(stage,far,middle,near)
		1: bitola(stage,far,middle,near)
		2: prilep(stage,far,middle,near)
		3: skopje(stage,far,middle,near)
	return {"layers":[far.mesh(),middle.mesh(),near.mesh()],"vertices":far.vertices.size()+middle.vertices.size()+near.vertices.size(),"sources":middle.emitters}

static func bitola(stage: int, far: Geometry, middle: Geometry, near: Geometry) -> void:
	ridge(far,190,Color(.15,.24,.29),.7+stage*.1,72)
	ridge(far,270,Color(.20,.29,.27),2.3+stage*.1,42)
	# Snowy Pelister ridgeline above the warm street scene.
	for x in [95.0,430.0]:
		far.polygon(PackedVector2Array([Vector2(x,173),Vector2(x+38,120),Vector2(x+82,189),Vector2(x+43,169),Vector2(x+30,181)]),Color(.49,.57,.56))
	var street := PackedVector2Array()
	for row in range(19): street.append(Vector2(360-street_half_width(row*80.0),row*80.0))
	for row in range(18,-1,-1): street.append(Vector2(360+street_half_width(row*80.0),row*80.0))
	middle.polygon(street,Color(.33,.30,.25))
	for row in range(30):
		var y := row*48.0
		middle.line(Vector2(360-street_half_width(y),y),Vector2(360+street_half_width(y),y),1,Color(.41,.37,.30))
		middle.line(Vector2(320,row*48),Vector2(320,row*48+24),1,Color(.37,.34,.28))
		middle.line(Vector2(400,row*48+24),Vector2(400,row*48+47),1,Color(.37,.34,.28))
	for side in [0,1]:
		for row in range(6):
			if stage == 1 and row > 2: continue
			if stage == 4 and side == 0 and row in [1,2,3]: continue
			if side == 1 and ((stage < 4 and row == 1) or (stage >= 4 and row in [2,3])): continue
			var p := Vector2(36 if side == 0 else 548,235+row*182+(stage%2)*18)
			var wall := Color(.59,.45,.31) if row%2 == 0 else Color(.68,.60,.45)
			house(middle,p,102,90,wall,Color(.39,.23,.19))
			middle.rect(p.x-6,p.y+65,114,5,wall.lightened(.13))
			middle.rect(p.x+11,p.y+48,80,4,Color(.31,.27,.23))
			for window in range(3): middle.rect(p.x+15+window*28,p.y+18,12,18,Color(.16,.23,.24))
			if stage == 2: middle.rect(p.x-2,p.y+54,105,9,Color(.42,.23,.21))
	# Bitola Clock Tower: masonry shaft, square clock faces and small bell roof.
	var tower := Vector2(578 if stage != 3 else 559,450 if stage < 4 else 680)
	middle.disc(tower+Vector2(-5,14),65,Color(.27,.34,.23),24)
	middle.rect(tower.x-29,tower.y-156,58,160,Color(.57,.54,.43))
	middle.rect(tower.x+17,tower.y-156,12,160,Color(.40,.39,.33))
	for y in range(4): middle.line(tower+Vector2(-28,-30-y*31),tower+Vector2(27,-30-y*31),2,Color(.45,.43,.36))
	middle.rect(tower.x-33,tower.y-161,66,6,Color(.71,.65,.49))
	middle.rect(tower.x-19,tower.y-190,38,29,Color(.50,.48,.39))
	middle.polygon(PackedVector2Array([tower+Vector2(-27,-190),tower+Vector2(0,-215),tower+Vector2(27,-190)]),Color(.28,.31,.28))
	middle.disc(tower+Vector2(0,-133),17,Color(.23,.25,.24),20)
	middle.disc(tower+Vector2(0,-133),14,Color(.78,.73,.56),20)
	middle.line(tower+Vector2(0,-133),tower+Vector2(0,-143),2,Color(.2,.23,.23))
	middle.line(tower+Vector2(0,-133),tower+Vector2(9,-129),2,Color(.2,.23,.23))
	# Heraclea's theatre terraces, columns and geometric mosaic remain human stone.
	var ruins := Vector2(45,600 if stage == 4 else 940)
	for row in range(4):
		middle.polygon(PackedVector2Array([ruins+Vector2(-10,row*15),ruins+Vector2(160,row*15),ruins+Vector2(147,row*15+12),ruins+Vector2(3,row*15+12)]),Color(.51+row*.025,.46+row*.02,.35))
	for column in range(5):
		var p := ruins+Vector2(8+column*31,-45)
		middle.rect(p.x,p.y,10,45,Color(.69,.64,.49))
		middle.rect(p.x-4,p.y-6,18,6,Color(.77,.70,.53))
	middle.rect(ruins.x+12,ruins.y+67,124,49,Color(.40,.36,.28))
	for n in range(6): middle.rect(ruins.x+20+n*18,ruins.y+78,9,9,Color(.64,.53,.35))
	for i in range(8):
		var p := Vector2(200 if i%2 == 0 else 510,180+i*155)
		near.line(p+Vector2(0,32),p,3,Color(.16,.22,.21))
		near.disc(p,6,Color(.76,.60,.31))
		near.disc(p+Vector2(-35,52),17,Color(.13,.24,.18))
	if stage == 5:
		near.disc(Vector2(365,510),75,Color(.15,.13,.24,.6),32)
		for n in range(12):
			var direction := Vector2.from_angle(n*TAU/12)
			near.line(Vector2(365,510)+direction*54,Vector2(365,510)+direction*68,3,Color(.55,.38,.68,.45))
	invasion(near,stage,Color(.60,.38,.80,.7))

static func granite(b: Geometry, p: Vector2, scale: float = 1.0) -> void:
	var silhouette := PackedVector2Array([Vector2(-42,44),Vector2(-49,6),Vector2(-20,-42),Vector2(18,-53),Vector2(47,-14),Vector2(38,41)])
	var points := PackedVector2Array()
	for point in silhouette: points.append(p+point*scale)
	b.polygon(points,Color(.34,.32,.29))
	b.polygon(PackedVector2Array([p+Vector2(-20,-42)*scale,p+Vector2(18,-53)*scale,p+Vector2(5,3)*scale,p+Vector2(-42,44)*scale,p+Vector2(-49,6)*scale]),Color(.46,.43,.37))
	b.polygon(PackedVector2Array([p+Vector2(5,3)*scale,p+Vector2(47,-14)*scale,p+Vector2(38,41)*scale,p+Vector2(-42,44)*scale]),Color(.29,.28,.27))
	b.line(p+Vector2(-21,-32)*scale,p+Vector2(-7,5)*scale,2*scale,Color(.24,.25,.24))

static func prilep(stage: int, far: Geometry, middle: Geometry, near: Geometry) -> void:
	ridge(far,230,Color(.24,.25,.28),float(stage)*.18,75)
	ridge(far,310,Color(.30,.30,.27),2.4+stage*.16,44)
	# Pelagonia's agricultural floor is separated from the granite hill country.
	for row in range(7):
		var y := 180+row*167.0
		var field := Color(.30,.31,.22) if row%2 == 0 else Color(.35,.31,.22)
		middle.polygon(PackedVector2Array([Vector2(215,y),Vector2(506,y+18),Vector2(477,y+140),Vector2(237,y+125)]),field)
		for line_index in range(5): middle.line(Vector2(246+line_index*42,y+23),Vector2(251+line_index*38,y+114),1,Color(.41,.37,.25))
	if stage == 1:
		for n in range(6): middle.rect(260+n*32,730,19,58,Color(.34,.38,.24))
	for side in [0,1]:
		for i in range(5):
			var p := Vector2(49 if side == 0 else 663,240+i*240)
			var scale := 1.15+(i%2)*.25
			if stage == 2: scale += .45
			granite(middle,p,scale)
	# Markovi Kuli: fragmented stone ramparts/towers on an irregular granite hill.
	var towers := Vector2(91,365 if stage == 4 else 590)
	granite(middle,towers+Vector2(0,35),2.05)
	granite(middle,towers+Vector2(66,52),1.3)
	for index in range(3):
		var p := towers+Vector2(-60+index*58,-15-absf(index-1)*20)
		middle.rect(p.x,p.y-44,28,57,Color(.48,.43,.35))
		middle.rect(p.x+21,p.y-44,7,57,Color(.34,.32,.28))
		for tooth in range(3): middle.rect(p.x+tooth*11,p.y-50,6,9,Color(.56,.49,.38))
		middle.rect(p.x+9,p.y-29,5,13,Color(.19,.21,.22))
		if index < 2: middle.rect(p.x+27,p.y-9,32,17,Color(.44,.39,.32))
	if stage >= 3:
		for i in range(4): house(middle,Vector2(20+i%2*69,800+int(float(i)/2)*100),48,54,Color(.57,.48,.36),Color(.37,.24,.21))
	for i in range(7):
		var p := Vector2(13 if i%2 == 0 else 705,165+i*185)
		granite(near,p,.7)
	if stage >= 4:
		var rift := Vector2(570,440)
		var points := [rift+Vector2(0,-80),rift+Vector2(-30,-20),rift+Vector2(20,16),rift+Vector2(-12,72),rift+Vector2(11,110)]
		for i in range(1,points.size()):
			near.line(points[i-1],points[i],12,Color(.20,.16,.32,.75))
			near.line(points[i-1],points[i],3,Color(.61,.39,.77,.65))
	invasion(near,stage,Color(.60,.33,.74,.7))

static func skopje(stage: int, far: Geometry, middle: Geometry, near: Geometry) -> void:
	ridge(far,190,Color(.10,.17,.25),1.7,70)
	# Human skyline: subdued stone, roofs and window lights, no Atlantean glyphs.
	for i in range(17):
		var height := 45+float((i*37)%75)
		var x := i*44.0
		far.rect(x,290-height,33,height,Color(.19,.24,.28))
		far.rect(x+25,290-height,8,height,Color(.14,.20,.25))
		for window in range(3): far.rect(x+6,278-window*22,7,8,Color(.54,.48,.30,.7))
	# Vardar follows a curved channel through the city; its map marker is untouched.
	var river := PackedVector2Array()
	for row in range(19):
		var y := row*80.0
		river.append(Vector2(235+river_shift(y),y))
	for row in range(18,-1,-1):
		var y := row*80.0
		river.append(Vector2(485+river_shift(y),y))
	middle.polygon(river,Color(.035,.17,.26))
	for row in range(18):
		var y := row*80.0
		var shift := river_shift(y)
		middle.line(Vector2(248+shift,y),Vector2(302+shift,y),2,Color(.24,.52,.60,.16))
		middle.line(Vector2(404+shift,y+27),Vector2(469+shift,y+27),2,Color(.24,.52,.60,.16))
	for side in [0,1]:
		for row in range(6):
			if side == 0 and row in ([1,2] if stage == 3 else [3,4]): continue
			if stage == 1 and row%2 == 1: continue
			var p := Vector2(31 if side == 0 else 570,245+row*187)
			house(middle,p,96,81,Color(.42,.45,.43),Color(.32,.31,.30))
			if stage >= 4:
				for window in range(3): middle.rect(p.x+14+window*27,p.y+13,8,12,Color(.68,.51,.27))
	# Stone Bridge: warm masonry parapets and a row of river-facing arches.
	var bridge_y := 475.0 if stage == 2 else 815.0
	var center := 360+sin(bridge_y*.004)*25
	middle.rect(center-180,bridge_y+12,360,42,Color(.26,.32,.34))
	middle.rect(center-180,bridge_y,360,43,Color(.57,.56,.46))
	for arch in range(8):
		var p := Vector2(center-112+arch*32,bridge_y+43)
		var opening := PackedVector2Array()
		for n in range(9): opening.append(p+Vector2(cos(PI+n*PI/8)*12,sin(PI+n*PI/8)*18))
		middle.polygon(opening,Color(.035,.17,.26))
	middle.rect(center-184,bridge_y-9,368,9,Color(.68,.65,.51))
	middle.line(Vector2(center-178,bridge_y+5),Vector2(center+178,bridge_y+5),2,Color(.76,.71,.55))
	breach(middle,Vector2(center-105,bridge_y+5),22)
	# Kale is a historic fortress on a hill on the bank, separate from the gate.
	var hill := Vector2(100,330 if stage == 3 else 650)
	middle.polygon(PackedVector2Array([hill+Vector2(-110,80),hill+Vector2(-90,-55),hill+Vector2(-20,-94),hill+Vector2(75,-50),hill+Vector2(113,89)]),Color(.25,.31,.25))
	fortress(middle,hill+Vector2(-84,-36),167,Color(.53,.50,.39))
	for i in range(10):
		var p := Vector2(213 if i%2 == 0 else 523,205+i*127)
		near.line(p,p+Vector2(0,31),3,Color(.19,.26,.28))
		near.disc(p,4,Color(.84,.65,.33))
	if stage >= 4:
		for i in range(stage-2):
			var p := Vector2(46 if i%2 == 0 else 675,520+i*210)
			near.disc(p,18,Color(.67,.30,.17,.20))
			near.polygon(PackedVector2Array([p+Vector2(-6,9),p+Vector2(-2,-18),p+Vector2(4,-8),p+Vector2(8,10)]),Color(.75,.43,.21,.65))
	if stage == 5:
		# Fictional detached energy gate, never drawn onto the real Stone Bridge.
		for side in [-1,1]:
			var p := Vector2(360+side*145,395)
			middle.polygon(PackedVector2Array([p+Vector2(-20,90),p+Vector2(-27,-50),p+Vector2(0,-91),p+Vector2(27,-50),p+Vector2(20,90)]),Color(.10,.17,.26))
			middle.line(p+Vector2(0,-59),p+Vector2(0,66),4,Color(.37,.69,.78,.65))
		middle.line(Vector2(219,330),Vector2(360,287),4,Color(.38,.63,.78,.35))
		middle.line(Vector2(360,287),Vector2(501,330),4,Color(.38,.63,.78,.35))
	invasion(near,stage,Color(.25,.63,.78,.75))

static func prepare(id: int, stage: int) -> Dictionary:
	var key := clampi(id,0,3)*5+clampi(stage,1,5)-1
	if not cache.has(key): cache[key] = build(clampi(id,0,3),clampi(stage,1,5))
	return cache[key]

static func layer_offset(time: float, layer: int) -> float:
	return fposmod(time*float([4.0,14.0,36.0][layer]),1440)

static func draw(c: Node2D, time: float, id: int, stage: int, opacity: float) -> void:
	preload("res://nm_final_art.gd").background(c,time,id,stage,opacity)
