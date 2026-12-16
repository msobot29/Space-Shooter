extends RefCounted
## Background-only reusable drawing. No scene actors, gameplay RNG or clocks.
static var settings = preload("res://assets/environment/motion-settings.tres")
const LAYOUTS = preload("res://environment_motion_layouts.gd")
static var soft_puff: GradientTexture2D

static func region(city: String) -> String:
	if city in ["ZADAR","RIJEKA","SPLIT","OSIJEK","ZAGREB"]: return "croatia"
	if city in ["MOSTAR","NEUM","BANJA LUKA","TUZLA","SARAJEVO"]: return "bosnia"
	if city == "PODGORICA": return "montenegro"
	if city in ["OHRID","BITOLA","PRILEP","SKOPJE"]: return "macedonia"
	return "serbia"

static func active(area: String) -> bool:
	return settings.enabled and settings.region_enabled.get(area,false)

static func prepare() -> void:
	if soft_puff != null: return
	var gradient := Gradient.new()
	gradient.offsets = PackedFloat32Array([0.0,.35,1.0])
	gradient.colors = PackedColorArray([Color.WHITE,Color(1,1,1,.55),Color(1,1,1,0)])
	soft_puff = GradientTexture2D.new()
	soft_puff.width = 64
	soft_puff.height = 64
	soft_puff.gradient = gradient
	soft_puff.fill = GradientTexture2D.FILL_RADIAL
	soft_puff.fill_from = Vector2(.5,.5)
	soft_puff.fill_to = Vector2(1,.5)

static func source_limit(area: String) -> int:
	return clampi(int(settings.source_limits.get(area,0)),0,6)

static func ruin(c, p: Vector2, time: float, variation: float, size: float, opacity: float, area: String) -> void:
	if not active(area) or opacity <= 0 or p.y < -12 or p.y > c.H+180: return
	prepare()
	var variant := posmod(int(variation),3)
	if settings.smoke_enabled:
		var tint: Color = settings.cool_smoke_color if area == "macedonia" else settings.smoke_color
		var density: float = settings.smoke_intensity*float(settings.smoke_weights.get(area,1.0))*opacity
		for n in range(clampi(settings.puffs_per_source,1,6)):
			var age := fposmod(time*settings.smoke_speed/(5.5+variant)+n/float(maxi(1,settings.puffs_per_source))+variation*.173,1.0)
			var envelope := pow(sin(age*PI),2)
			var drift: float = settings.wind_drift*(1.0 if variant != 1 else -.55)
			var q := p+Vector2(age*drift+sin(age*TAU+variation)*5,-8-age*settings.smoke_height*(.8+variant*.15))*size
			var extent := Vector2(24+age*48,19+age*42)*size
			c.draw_texture_rect(soft_puff,Rect2(q-extent*.5,extent),false,Color(tint,tint.a*density*envelope))
	if settings.fire_enabled:
		var flicker: float = 1.0+settings.flicker_amount*(sin(time*5.1*settings.flicker_speed+variation)*.55+sin(time*8.3*settings.flicker_speed+variation*2)*.25)
		var tint: Color = settings.fire_color
		tint.a *= settings.fire_intensity*float(settings.fire_weights.get(area,1.0))*opacity
		c.draw_texture_rect(soft_puff,Rect2(p-Vector2(15,14)*size,Vector2(30,27)*size),false,Color(tint,tint.a*.18*flicker))
		for n in range(3):
			var base := p+Vector2((n-1)*4,2)*size
			var tip := base+Vector2(sin(time*3+variation+n)*2,-(7+n%2*5)*flicker)*size
			c.draw_line(base,tip,Color(tint,tint.a*flicker),maxf(1,3*size),true)
	if settings.embers_enabled:
		for n in range(clampi(settings.embers_per_source,0,4)):
			var age := fposmod(time*.22+variation*.37+n*.31,1.0)
			var q := p+Vector2(age*12,-5-age*36)*size
			var tint: Color = settings.ember_color
			c.draw_circle(q,maxf(.5,size*.9),Color(tint,tint.a*sin(age*PI)*opacity))

static func sources(c, anchors: Array, origin: Vector2, scale: Vector2, time: float, area: String, opacity: float = 1.0) -> void:
	if not c.CITY_DAMAGE.animated_effects_enabled: return
	var count := mini(anchors.size(),source_limit(area))
	for n in range(count):
		# Spread selected sources across the authored list rather than one block.
		var index := int(float(n)*anchors.size()/maxi(1,count))
		ruin(c,origin+anchors[index]*scale,time,index,.65,opacity,area)

static func safe_segment(a: Vector2, b: Vector2, bounds: Rect2, exclusions: Array) -> bool:
	if not bounds.has_point(a) or not bounds.has_point(b): return false
	for hole in exclusions:
		if hole.intersects(Rect2(a,b-a).abs().grow(.00001)): return false
	return true

static func surface(c, origin: Vector2, size: Vector2, time: float, bounds: Rect2, exclusions: Array, area: String, opacity: float = 1.0, river: bool = true) -> void:
	if not active(area) or not settings.water_enabled: return
	for n in range(clampi(settings.surface_marks,0,32)):
		var age := fposmod(time*settings.water_speed*(.065 if river else .035)+n*.618,1.0)
		var x := bounds.position.x+bounds.size.x*(.15+fposmod(n*.381,1.0)*.68)
		var y := bounds.position.y+bounds.size.y*age
		var a := Vector2(x,y)
		var b := a+Vector2(.008 if river else .026,.025 if river else .002)
		if not safe_segment(a,b,bounds,exclusions): continue
		var tint: Color = settings.water_color
		var alpha: float = sin(age*PI)*settings.water_intensity*opacity*(.65 if area == "macedonia" else 1.0)
		if area in ["croatia","bosnia"]:
			# Soft, water-tinted glints replace subpixel hairlines. Validate the
			# entire footprint, including its feather, against shores and bridges.
			var extent := Vector2(.016,.004)
			var footprint := Rect2((a+b)*.5-extent*.5,extent)
			if not safe_segment(footprint.position,footprint.end,bounds,exclusions): continue
			prepare()
			c.draw_texture_rect(soft_puff,Rect2(origin+footprint.position*size,footprint.size*size),false,Color(tint,tint.a*alpha*.75))
		else:
			c.draw_line(origin+a*size,origin+b*size,Color(tint,tint.a*alpha),1.1,true)

static func shore(c, origin: Vector2, size: Vector2, time: float, segments: Array, area: String, opacity: float = 1.0) -> void:
	if not active(area) or not settings.water_enabled: return
	for n in range(segments.size()):
		var segment: Vector4 = segments[n]
		var age := fposmod(time*settings.wave_speed*.3+n*.37,1.0)
		var offset := Vector2(sin(age*PI)*.004,0)
		var a := Vector2(segment.x,segment.y)+offset
		var b := Vector2(segment.z,segment.w)+offset
		var tint: Color = settings.foam_color
		c.draw_line(origin+a*size,origin+b*size,Color(tint,tint.a*sin(age*PI)*settings.shore_intensity*opacity),1.5,true)

static func terrain(c, city: String, origin: Vector2, size: Vector2, time: float) -> void:
	var area := region(city)
	if LAYOUTS.WATER.has(city):
		var layout: Array = LAYOUTS.WATER[city]
		surface(c,origin,size,time,layout[0],layout[1],area,1.0,layout[2])
	shore(c,origin,size,time,LAYOUTS.SHORE.get(city,[]),area)
