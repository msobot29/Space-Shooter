extends RefCounted
const FINAL_LOOK = preload("res://final_visuals.gd")
const MOTION = preload("res://environment_motion.gd")
const ART = preload("res://macedonia_scenery.gd")
const DATA = preload("res://serbia.gd")
const PERIOD := 1440.0
static var cache: Dictionary = {}
static var source_cache: Dictionary = {}

static func bridge(b, x: float, y: float, width: float, modern: bool) -> void:
	b.rect(x+8,y+13,width,34,Color(.025,.065,.09,.38))
	b.rect(x,y,width,30,Color(.48,.52,.49))
	b.line(Vector2(x,y+3),Vector2(x+width,y+3),4,Color(.76,.74,.62))
	b.line(Vector2(x,y+27),Vector2(x+width,y+27),3,Color(.25,.32,.32))
	for n in range(7):
		var px := x+n*width/6
		b.line(Vector2(px,y-10),Vector2(px,y+40),4,Color(.65,.67,.57))
		if modern: b.line(Vector2(x+width*.5,y-48),Vector2(px,y),1.5,Color(.63,.73,.69))
	if modern: b.rect(x+width*.5-4,y-65,8,90,Color(.67,.70,.62))

	ART.breach(b,Vector2(x+width*.28,y+3),36)

static func arsenal(b, p: Vector2, width: float, chimneys: bool) -> void:
	ART.house(b,p,width,85,Color(.45,.27,.20),Color(.25,.18,.17))
	for n in range(4):
		var x := p.x+8+n*(width-20)/4
		b.rect(x,p.y+33,12,29,Color(.10,.18,.21))
		b.line(Vector2(x+6,p.y+33),Vector2(x+6,p.y+62),2,Color(.58,.47,.34))
	if chimneys:
		b.rect(p.x+width-22,p.y-69,14,70,Color(.37,.23,.19))
		b.rect(p.x+width-26,p.y-71,22,8,Color(.57,.39,.28))

static func build(id: int, stage: int) -> Array:
	var far := ART.Geometry.new()
	var middle := ART.Geometry.new()
	var near := ART.Geometry.new()
	var land := Color(.18,.30,.25) if id != 2 else Color(.27,.32,.22)
	if id != 2:
		var left := PackedVector2Array([Vector2(0,0)])
		var right := PackedVector2Array([Vector2(900,0)])
		var river_width := 200.0 if id == 0 else 350.0
		var previous := Vector2.ZERO
		for n in range(37):
			var y := n*PERIOD/36.0
			var center := 450+sin(y*TAU/PERIOD+stage*.15)*45
			left.append(Vector2(center-river_width*.5,y))
			right.append(Vector2(center+river_width*.5,y))
			if n > 0: far.line(previous,left[-1],5,Color(.44,.48,.34))
			previous = left[-1]
		left.append(Vector2(0,PERIOD))
		right.append(Vector2(900,PERIOD))
		far.polygon(left,land)
		far.polygon(right,land.darkened(.08))
	# Ground and shore silhouettes repeat without a horizontal closing edge.
	for i in range(9):
		var y := i*160.0
		if id == 2:
			for side in [-1,1]: far.disc(Vector2(450+side*(330+sin(i+stage)*34),y),150,land.darkened(.15),32)
		if id == 3 and i == 4:
			# Sava joins the Danube from the southwest in the stylized aerial scene.
			far.polygon(PackedVector2Array([Vector2(0,y+160),Vector2(0,y+60),Vector2(460,y-70),Vector2(540,y-30)]),Color(.035,.16,.23))
	for n in range(12+stage):
		var side := n%2
		var x := 28+(n%3)*57 if side == 0 else 690+(n%3)*58
		var y := 100+floorf(n/2.0)*130
		if id == 2: arsenal(middle,Vector2(x,y),64+n%2*18,n%3 == 0)
		elif id == 3 and side == 0:
			# New Belgrade: separated rectilinear apartment blocks.
			middle.rect(x+8,y+10,53,98,Color(.045,.09,.13,.4))
			middle.rect(x,y,52,92,Color(.37,.43,.43))
			middle.rect(x+40,y,12,92,Color(.24,.31,.33))
			for row in range(5):
				for col in range(3): middle.rect(x+6+col*11,y+8+row*16,5,8,Color(.65,.68,.54))
		else: ART.house(middle,Vector2(x,y),47+n%3*6,52+n%2*18,Color(.60,.56,.43),Color(.39,.23,.20))
		if id == 3 and side == 0: ART.damage(middle,Vector2(x,y),52,92,n)
	if id == 0:
		ART.fortress(middle,Vector2(34,340+(stage%3)*110),210,Color(.53,.50,.35))
		ART.fortress(middle,Vector2(660,990-(stage%2)*90),180,Color(.46,.44,.32))
		bridge(near,250,660+stage*22,400,false)
	elif id == 1:
		# Petrovaradin's raised, terraced citadel and pale clock tower.
		for terrace in range(3): middle.rect(620+terrace*17,300+terrace*22,240-terrace*30,125,Color(.42+terrace*.04,.43+terrace*.03,.30))
		ART.fortress(middle,Vector2(662,290),155,Color(.65,.61,.43))
		middle.rect(688,236,25,55,Color(.78,.75,.57))
		middle.disc(Vector2(700,250),8,Color(.15,.23,.25))
		middle.line(Vector2(700,250),Vector2(700,244),2,Color(.92,.88,.69))
		bridge(near,175,760-stage*23,550,true)
	elif id == 2:
		for n in range(4): arsenal(middle,Vector2(40+n%2*610,370+n*200),165,true)
		near.rect(360,0,180,1440,Color(.24,.24,.20,.45))
		for n in range(16): near.line(Vector2(410,n*90),Vector2(490,n*90),2,Color(.59,.53,.38,.3))
	else:
		ART.fortress(middle,Vector2(590,370),235,Color(.57,.53,.37))
		ART.fortress(middle,Vector2(650,421),157,Color(.43,.42,.30))
		bridge(near,175,790-stage*18,570,true)
		bridge(near,230,1170-stage*11,470,false)
	# Invasion structures increase, but stay on the banks outside the dodge lane.
	for n in range(stage+(3 if id == 3 else 0)):
		var p := Vector2(225 if n%2 == 0 else 655,150+n*151)
		near.polygon(PackedVector2Array([p+Vector2(0,-38),p+Vector2(23,-16),p+Vector2(18,40),p+Vector2(-18,40),p+Vector2(-23,-16)]),Color(.08,.14,.20))
		near.line(p-Vector2(0,25),p+Vector2(0,24),3,Color(.28,.66,.72,.65))
	source_cache[id*10+stage] = middle.emitters
	return [far.mesh(),middle.mesh(),near.mesh()]

static func prepare(id: int, stage: int) -> void:
	var key := id*10+stage
	if not cache.has(key): cache[key] = build(id,stage)

static func update(g, delta: float) -> void:
	var profile := Vector2i(DATA.city(g.level,g.sr_route),7 if g.level == DATA.RESERVED else DATA.mission(g.level))
	if profile != g.sr_scenery_profile:
		g.sr_scenery_previous = g.sr_scenery_profile
		g.sr_scenery_blend = 0.0 if g.sr_scenery_profile.x == profile.x else 1.0
		g.sr_scenery_profile = profile
	g.sr_scenery_blend = minf(1,g.sr_scenery_blend+maxf(0,delta))

static func layers(g, key: int, opacity: float) -> void:
	for layer in range(3):
		var scroll := fposmod(g.scenery_time*[5.0,16.0,37.0][layer],PERIOD)
		for tile in range(-1,int(ceil(g.H/PERIOD))+1):
			var transform := Transform2D(0,Vector2(0,tile*PERIOD+scroll))
			transform.x *= g.W/900.0
			g.draw_mesh(cache[key][layer],null,transform,Color(1,1,1,opacity))
			if layer == 0 and int(float(key)/10) != 2:
				MOTION.surface(g,transform.origin,Vector2(g.W,PERIOD),g.scenery_time,Rect2(.47,0,.06,1),[],"serbia",opacity)
			if layer == 1:
				MOTION.sources(g,source_cache[key],transform.origin,Vector2(g.W/900.0,1),g.scenery_time,"serbia",opacity)

static func draw(g) -> void:
	var id: int = DATA.city(g.level,g.sr_route)
	var stage: int = 7 if g.level == DATA.RESERVED else DATA.mission(g.level)
	var key := id*10+stage
	prepare(id,stage)
	if id != 2: FINAL_LOOK.water(g,Rect2(0,0,g.W,g.H),g.scenery_time,4)
	else: g.draw_rect(Rect2(0,0,g.W,g.H),Color(.16,.24,.19))
	if g.sr_scenery_blend < 1 and g.sr_scenery_previous.x == id:
		prepare(id,g.sr_scenery_previous.y)
		layers(g,id*10+g.sr_scenery_previous.y,1.0-g.sr_scenery_blend)
		layers(g,key,g.sr_scenery_blend)
	else: layers(g,key,1.0)
	# Render river motion between the water and land layers; no marks over bridges.
	g.draw_rect(Rect2(0,0,g.W,177),Color(.015,.035,.065,.56))
	g.text_at(DATA.TITLES[id][stage-1],20,158,14,Color(.70,.85,.86))
