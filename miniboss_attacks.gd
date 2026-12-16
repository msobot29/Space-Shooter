extends RefCounted
## Croatia/BiH lieutenants only. Final Guardians and later regions keep their
## original dispatcher, projectile physics and timings in main.gd.
const FORMATION_FACTOR := .8
const ROW_SPACING := 42.0*FORMATION_FACTOR
const SAFETY_RADIUS := 32.0 # Existing hit radius 26, plus six units of QA margin.
const WARNING_TEXT := "DANGER!"
const PROFILES := {
	"ZADAR":{"kind":"split_v","name":"Rascepljeni V","clear":88.0},
	"RIJEKA":{"kind":"bell_curtain","name":"Zavesa zvona","clear":84.0},
	"SPLIT":{"kind":"pincer","name":"Dvostruka kljesta","clear":80.0},
	"OSIJEK":{"kind":"river_comb","name":"Recni cesalj","clear":76.0},
	"MOSTAR":{"kind":"bridge_gates","name":"Tri kapije mosta","clear":60.0},
	"NEUM":{"kind":"crosscurrent","name":"Ukrstene struje","clear":56.0},
	"BANJA LUKA":{"kind":"diamond","name":"Dijamant Vrbasa","clear":52.0},
	"TUZLA":{"kind":"trident","name":"Trokraki lom","clear":48.0}}

static func applies(g) -> bool:
	return g.level>=1 and g.level<=50 and g.level%5==0 and g.level not in [25,50]

static func spacing(g, original: float) -> float:
	return original*FORMATION_FACTOR if applies(g) else original

static func warning_active(g) -> bool:
	return applies(g) and g.boss_active and not g.boss.is_empty() and g.spin_countdown>0

static func projectile_count(g, origin: Vector2) -> int:
	# The former ring skipped two dodge corridors, so its actual count depended
	# on the player's bearing. Keep precisely that count, without consuming RNG.
	var bearing := (Vector2(g.player_x,g.PLAYER_Y)-origin).angle()
	var count := 0
	for i in range(g.SPIN_PROJECTILES):
		var angle: float = TAU*i/g.SPIN_PROJECTILES
		if absf(wrapf(angle-bearing,-PI,PI))<g.SPIN_GAP_PRIMARY or absf(wrapf(angle-bearing-.62,-PI,PI))<g.SPIN_GAP_SECONDARY: continue
		count+=1
	return count

static func gates(g, origin: Vector2) -> Array:
	var p: Dictionary=PROFILES[g.city_name()]
	var width: float=p.clear
	match p.kind:
		"split_v": return [{"center":origin.x,"clear":width,"rank":0}]
		"river_comb": return [{"center":g.W*.34,"clear":width,"rank":0},{"center":g.W*.66,"clear":width,"rank":0}]
		"bridge_gates": return [{"center":g.W*.47,"clear":width,"rank":0},{"center":g.W*.50,"clear":width,"rank":1},{"center":g.W*.53,"clear":width,"rank":2}]
		"diamond": return [{"center":g.W*.33,"clear":width,"rank":0},{"center":g.W*.67,"clear":width,"rank":0}]
		"trident": return [{"center":g.W*.30,"clear":width,"rank":0},{"center":g.W*.70,"clear":width,"rank":0}]
	return [{"center":g.W*.5,"clear":width,"rank":0}]

static func intervals(width: float, holes: Array, region: Vector2 = Vector2(-1,-1)) -> Array:
	var spans: Array=[Vector2(32,width-32) if region.x<0 else region]
	for hole in holes:
		var next: Array=[]
		for span in spans:
			if hole.y<=span.x or hole.x>=span.y:
				next.append(span)
			else:
				if hole.x>span.x: next.append(Vector2(span.x,minf(span.y,hole.x)))
				if hole.y<span.y: next.append(Vector2(maxf(span.x,hole.y),span.y))
		spans=next
	return spans

static func samples(spans: Array, count: int) -> PackedFloat32Array:
	var total:=0.0
	for span in spans: total+=maxf(0,span.y-span.x)
	var result:=PackedFloat32Array()
	assert(total>0 and count>0,"Pattern has no firing interval")
	assert(count>=spans.size(),"Too few projectiles for pattern intervals")
	var allocations: Array[int]=[]
	var remaining:=count
	for span in spans:
		var n:=1+floori((count-spans.size())*(span.y-span.x)/total)
		allocations.append(n)
		remaining-=n
	for i in range(remaining): allocations[i%allocations.size()]+=1
	for index in range(spans.size()):
		var span: Vector2=spans[index]
		var n: int=allocations[index]
		# Anchor both sides of every hole. Otherwise midpoint sampling silently
		# widens gaps and makes a dense Bosnia wall as forgiving as Croatia.
		for i in range(n): result.append(lerpf(span.x,span.y,.5 if n==1 else i/float(n-1)))
	return result

static func wall_holes(doors: Array, drift: float = 0.0, cosine: float = 1.0) -> Array:
	var holes: Array=[]
	for door in doors:
		var half: float=door.clear*.5+SAFETY_RADIUS/cosine
		holes.append(Vector2(door.center-drift-half,door.center-drift+half))
	return holes

static func aimed_holes(source: Vector2, row: float, doors: Array) -> Array:
	# Enlarge each angular exclusion to protect the whole advertised player-
	# center interval, even for oblique rays from an off-center boss.
	var holes: Array=[]
	var dy:=maxf(80,row-source.y)
	for door in doors:
		var left:=Vector2(door.center-door.clear*.5-source.x,dy)
		var right:=Vector2(door.center+door.clear*.5-source.x,dy)
		var a:=atan2(left.x,left.y)-asin(clampf(SAFETY_RADIUS/left.length(),0,.9))
		var b:=atan2(right.x,right.y)+asin(clampf(SAFETY_RADIUS/right.length(),0,.9))
		holes.append(Vector2(source.x+tan(a)*dy,source.x+tan(b)*dy))
	return holes

static func append_aimed(shots: Array, source: Vector2, targets: PackedFloat32Array, row: float, speed: float) -> void:
	for x in targets: shots.append({"pos":source,"velocity":(Vector2(x,row)-source).normalized()*speed})

static func pattern(g, origin: Vector2) -> Array:
	var p: Dictionary=PROFILES[g.city_name()]
	var doors:=gates(g,origin)
	var count:=projectile_count(g,origin)
	var speed:=350.0 if g.boss_phase==1 else 410.0
	var shots: Array=[]
	match p.kind:
		"split_v":
			var lanes:=ceili(count/2.0)
			var edge:=Vector2(float(p.clear)*.5,maxf(80,g.PLAYER_Y-origin.y))
			var opening:=atan2(edge.x,edge.y)+asin(SAFETY_RADIUS/edge.length())
			var step: float=TAU/g.SPIN_PROJECTILES*FORMATION_FACTOR
			for i in range(count):
				var lane:=i%lanes
				var angle:=PI*.5+(-1.0 if lane%2==0 else 1.0)*(opening+floorf(lane/2.0)*step)
				var direction:=Vector2.from_angle(angle)
				shots.append({"pos":origin-direction*ROW_SPACING*floorf(i/float(lanes)),"velocity":direction*speed})
		"bell_curtain","river_comb","bridge_gates","crosscurrent":
			var ranks:=3 if p.kind in ["river_comb","bridge_gates"] else 2
			for rank in range(ranks):
				var n:=floori(count/float(ranks))+(1 if rank<count%ranks else 0)
				var active_doors: Array=[doors[rank]] if p.kind=="bridge_gates" else doors
				var source_y: float=origin.y-rank*(110.0 if p.kind=="crosscurrent" else 90.0)
				var angle:=deg_to_rad(12.0 if rank==0 else -12.0) if p.kind=="crosscurrent" else 0.0
				var velocity:=Vector2(sin(angle),cos(angle))*speed
				var drift: float=(g.PLAYER_Y-source_y)*velocity.x/velocity.y
				var positions:=samples(intervals(g.W,wall_holes(active_doors,drift,cos(angle))),n)
				for x in positions:
					var y:=source_y
					if p.kind=="river_comb": y+=sin(x/g.W*TAU*1.5+rank*.8)*30
					shots.append({"pos":Vector2(x,y),"velocity":velocity})
		"pincer","trident":
			var lobes:=2 if p.kind=="pincer" else 3
			for lobe in range(lobes):
				var n:=floori(count/float(lobes))+(1 if lobe<count%lobes else 0)
				var source: Vector2=origin+Vector2((lobe-(lobes-1)*.5)*84/maxi(1,lobes-1),14)*g.boss_visual_scale()
				var region:=Vector2(32,g.W*.5) if lobe==0 else Vector2(g.W*.5,g.W-32)
				if lobes==3:
					region=[Vector2(32,g.W*.30),Vector2(g.W*.30,g.W*.70),Vector2(g.W*.70,g.W-32)][lobe]
				var targets:=samples(intervals(g.W,aimed_holes(source,g.PLAYER_Y,doors),region),n)
				append_aimed(shots,source,targets,g.PLAYER_Y,speed)
		"diamond":
			var center:=Vector2(g.W*.5,origin.y-20)
			var vertices: Array[Vector2]=[center+Vector2(0,-110),center+Vector2(g.W*.42,0),center+Vector2(0,110),center-Vector2(g.W*.42,0)]
			var candidates: Array[Vector2]=[]
			var holes:=wall_holes(doors)
			for i in range(512):
				var point: Vector2=vertices[floori(i/128.0)].lerp(vertices[(floori(i/128.0)+1)%4],float(i%128)/128)
				var blocked:=false
				for hole in holes:
					if point.x>hole.x and point.x<hole.y: blocked=true
				if not blocked: candidates.append(point)
			for i in range(count): shots.append({"pos":candidates[int((i+.5)*candidates.size()/count)],"velocity":Vector2(0,speed)})
	assert(shots.size()==count,"Pattern must preserve projectile count")
	return shots

static func fire(g, origin: Vector2) -> void:
	for shot in pattern(g,origin): g.radial_bullets.append(shot)

static func draw_warning(g) -> void:
	if not warning_active(g): return
	var progress: float = clampf(1-g.spin_countdown/g.SPIN_WARNING,0,1)
	var pulse := .5+.5*sin(progress*TAU*3)
	var size := 28+roundi(pulse)
	var font: Font = g.font if g.font!=null else ThemeDB.fallback_font
	var label := WARNING_TEXT
	var position := Vector2((g.W-font.get_string_size(label,HORIZONTAL_ALIGNMENT_LEFT,-1,size).x)*.5,230)
	var red := Color(1,.07,.08,.88+pulse*.12)
	g.draw_string_outline(font,position,label,HORIZONTAL_ALIGNMENT_LEFT,-1,size,4,Color(.10,.015,.025,.95))
	# Small second stroke gives the existing fallback typeface a bold weight.
	g.draw_string(font,position,label,HORIZONTAL_ALIGNMENT_LEFT,-1,size,red)
	g.draw_string(font,position+Vector2(.7,0),label,HORIZONTAL_ALIGNMENT_LEFT,-1,size,red)
