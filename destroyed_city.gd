extends RefCounted
## Visual-only occupation layer. No particles, lights, nodes, collision or RNG.
const ART = preload("res://macedonia_scenery.gd")
const MOTION = preload("res://environment_motion.gd")
const PROFILES := {
	"ZADAR": ["coast",.62,0], "RIJEKA": ["industry",.76,1],
	"SPLIT": ["coast",.68,2], "OSIJEK": ["river",.70,3],
	"ZAGREB": ["urban",.82,4], "MOSTAR": ["hill",.78,5],
	"NEUM": ["coast",.65,6], "SARAJEVO": ["hill",.86,7],
	"BANJA LUKA": ["river",.78,8], "TUZLA": ["industry",.83,9],
	"PODGORICA": ["resistance",.86,10], "OHRID": ["historic",.68,11],
	"BITOLA": ["historic",.76,12], "PRILEP": ["hill",.79,13],
	"SKOPJE": ["urban",.88,14], "NIS": ["river",1.10,15],
	"NOVI SAD": ["river",1.16,16], "KRAGUJEVAC": ["industry",1.22,17],
	"BELGRADE": ["urban",1.35,18]
}
static var animated_effects_enabled := true # Accessibility/performance fallback; geometry stays intact.
static var patches: Dictionary = {}
static var burn_frames: Array[ArrayMesh] = []

static func patch(c: Node2D, p: Vector2, size: Vector2, variant: int = 0, elapsed: float = -1.0, opacity: float = 1.0) -> void:
	if p.y > c.H+80 or p.y+size.y < -140 or size.x <= 0 or size.y <= 0: return
	var city: String = c.city_name()
	var profile: Array = PROFILES.get(city,PROFILES["ZAGREB"])
	var key := Vector4i(roundi(size.x),roundi(size.y),posmod(variant,4),int(profile[2]))
	if not patches.has(key): patches[key] = build(city,size,key.z)
	var data: Dictionary = patches[key]
	# Called immediately after the actual roof/facade, in its own scroll transform.
	# Soot goes below cracks/rubble; no independent world-space terrain pass.
	var transform := Transform2D(0,p)
	c.draw_mesh(data.ground,null,transform,Color(1,1,1,opacity))
	c.draw_mesh(data.ruins,null,transform,Color(1,1,1,opacity))
	if elapsed >= 0 and key.z % 2 == 0:
		burn(c,p+data.sources[0],elapsed,float(variant),minf(.8,minf(size.x/70.0,size.y/65.0)),opacity)

static func prepare_burn() -> void:
	if not burn_frames.is_empty(): return
	for frame in range(32):
		var b := ART.Geometry.new()
		var t := float(frame)/32.0
		for n in range(6):
			var age := fposmod(t+float(n)/6.0,1.0)
			var q := Vector2(age*32+sin(age*TAU)*9,-18-age*148)
			b.disc(q,13+age*27,Color(.10,.115,.13,(1-age)*.22),12)
			# A second, low plume shares the same cached frame and draw call.
			b.disc(Vector2(-14-age*16,-9-age*73),9+age*14,Color(.075,.085,.095,(1-age)*.18),10)
		# Muted ash highlights give the column volume without a bright fog sheet.
		b.disc(Vector2(16,-63),19,Color(.27,.25,.23,.055),12)
		b.disc(Vector2.ZERO,24,Color(.38,.16,.07,.15),12)
		var flicker := sin(t*TAU*3)*3
		b.polygon(PackedVector2Array([Vector2(-9,6),Vector2(-11,-2),Vector2(-5,-10-flicker),Vector2(-3,-5),Vector2(2,-22+flicker),Vector2(5,-8),Vector2(9,-13),Vector2(11,1),Vector2(7,7)]),Color(.76,.30,.08,.77))
		b.polygon(PackedVector2Array([Vector2(-4,5),Vector2(-2,-9),Vector2(2,-3),Vector2(4,-12-flicker),Vector2(6,5)]),Color(.87,.47,.16,.70))
		b.polygon(PackedVector2Array([Vector2(-23,7),Vector2(-24,-3),Vector2(-20,-14+flicker),Vector2(-17,-4),Vector2(-13,-8),Vector2(-12,6)]),Color(.65,.25,.065,.68))
		if frame%11 < 2: b.line(Vector2(9,-20),Vector2(10,-23),1.5,Color(.72,.36,.13,.55))
		burn_frames.append(b.mesh())

static func burn(c: Node2D, p: Vector2, elapsed: float, phase: float, strength: float, opacity: float) -> void:
	if not animated_effects_enabled or p.y < -50 or p.y > c.H+220: return
	var area := MOTION.region(c.city_name())
	# Existing caller-supplied building location stays authoritative.
	if posmod(int(phase),7) >= MOTION.source_limit(area): return
	MOTION.ruin(c,p,elapsed,phase,strength,opacity,area)

static func build(city: String, size: Vector2 = Vector2(58,70), variant: int = 0) -> Dictionary:
	var profile: Array = PROFILES.get(city,PROFILES["ZAGREB"])
	var ground := ART.Geometry.new()
	var ruins := ART.Geometry.new()
	# All geometry is local to a caller-supplied, existing building footprint.
	# A narrow debris apron is allowed; no land pads, quay slabs or remote ruins.
	var bounds := Rect2(Vector2(-3,-5),size+Vector2(6,13))
	var soot := ART.Geometry.new()
	var source := size*Vector2(.35,.24)
	soot.disc(source,minf(16,size.x*.22),Color(.035,.04,.045,.24),11)
	ground.append_clipped(soot,bounds)
	ART.damage(ruins,Vector2.ZERO,size.x,size.y,variant)
	if variant%3 == 1 and minf(size.x,size.y) >= 40:
		# Small roof impact: contained in the facade, never a crater in open water.
		var crater := ART.Geometry.new()
		ART.crater(crater,size*Vector2(.68,.55),minf(10,size.x*.12))
		ruins.append_clipped(crater,Rect2(Vector2.ZERO,size))
	return {"ground":ground.mesh(),"ruins":ruins.mesh(),"sources":[source],"intensity":float(profile[1]),"style":profile[0],"bounds":bounds}

static func draw(c: Node2D, city: String, _elapsed: float, opacity: float = 1.0) -> void:
	# Backgrounds own terrain and structures. The final pass only grades contrast;
	# independent scrolling ruin geometry could drift off roofs and across water.
	var profile: Array = PROFILES.get(city,PROFILES["ZAGREB"])
	var is_serbia := float(profile[1]) >= 1
	c.draw_rect(Rect2(0,0,c.W,c.H),Color(.035,.045,.055,(.20 if is_serbia else .16)*opacity))
	c.draw_rect(Rect2(0,0,c.W,177),Color(.015,.025,.04,.22*opacity))
