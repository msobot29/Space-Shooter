extends RefCounted
## Original offline raster assets. All clocks and armor state are read-only.
const ENEMIES = preload("res://assets/bosnia/enemy-atlas.res")
const BOSSES = preload("res://assets/bosnia/boss-atlas.res")
const CITIES := {
	"mostar":preload("res://assets/bosnia/mostar.res"),
	"neum":preload("res://assets/bosnia/neum.res"),
	"banja_luka":preload("res://assets/bosnia/banja_luka.res"),
	"tuzla":preload("res://assets/bosnia/tuzla.res"),
	"sarajevo":preload("res://assets/bosnia/sarajevo.res")}
const DAMAGE = preload("res://destroyed_city.gd")
const MOTION = preload("res://environment_motion.gd")
# UV anchors authored against the SHIPPING 768x1024 terrain textures, below
# their overlap-blended top edge. Every source is a breached roof/ruin, not a
# separate world-space decoration lane. (No gameplay/collision geometry.)
const FIRE_ANCHORS := {
	"mostar": [Vector2(.144,.681),Vector2(.865,.796)],
	"neum": [Vector2(.103,.625),Vector2(.916,.485)],
	"banja_luka": [Vector2(.137,.352),Vector2(.858,.465)],
	"tuzla": [Vector2(.292,.281),Vector2(.841,.407)],
	"sarajevo": [Vector2(.151,.233),Vector2(.785,.210)]}

static func fire_position(tile_origin: Vector2, tile_size: Vector2, anchor: Vector2) -> Vector2:
	return tile_origin+anchor*tile_size

static func tile(c, p: Vector2, row: int, col: int, size: float, tint: Color = Color.WHITE) -> void:
	c.draw_texture_rect_region(ENEMIES,Rect2(p-Vector2.ONE*64*size,Vector2.ONE*128*size),Rect2(col*128,row*128,128,128),tint)

static func enemy(c, p: Vector2, kind: int, elapsed: float, size: float, armor: int = 3, phase: float = NAN) -> void:
	var motion := sin(elapsed*3.5+p.x*.01) if is_nan(phase) else phase
	if kind == 3:
		tile(c,p,0,clampi(roundi(motion+1),0,2),size)
	elif kind == 5:
		tile(c,p,1,clampi(roundi(motion+1),0,2),size)
	else:
		var col: int = {3:0,2:1,1:3,0:2}[clampi(armor,0,3)]
		tile(c,p,2,col,size)
		if armor <= 1: c.draw_reactive_armor_core(p+Vector2(9,8)*size,Vector2.ZERO,size*.65)

static func guardian(c, final: bool, city: String, elapsed: float) -> void:
	var hue := Color.WHITE
	match city:
		"MOSTAR": hue = Color(1,.94,.83)
		"NEUM": hue = Color(.84,.95,1)
		"BANJA LUKA": hue = Color(.88,1,.87)
		"TUZLA": hue = Color(1,.86,.81)
	# Existing boss transform, width and crown envelope are preserved.
	c.draw_texture_rect_region(BOSSES,Rect2(-64,-86 if final else -71,128,170 if final else 140),Rect2(512 if final else 0,0,512,512),hue)
	# Existing eye warning is still drawn by the caller at its authored offsets.
	for side in [-1,1]:
		c.draw_line(Vector2(side*35,26),Vector2(side*35,31),Color(.50,.89,.92,.45+.15*sin(elapsed*4)),2,true)

static func repeat(c, texture: Texture2D, scroll: float, period: float, tint: Color, anchors: Array = []) -> void:
	var offset := fposmod(scroll,period)
	var tile_size := Vector2(c.W,period)
	for n in range(-1,ceili(c.H/period)+1):
		var origin := Vector2(0,n*period+offset)
		c.draw_texture_rect(texture,Rect2(origin,tile_size),false,tint)
		MOTION.terrain(c,c.city_name(),origin,tile_size,c.scenery_time)
		if DAMAGE.animated_effects_enabled:
			MOTION.sources(c,anchors,origin,tile_size,c.scenery_time,MOTION.region(c.city_name()),.75)

static func background(c, city: String) -> void:
	var id: String = city.to_lower().replace(" ","_")
	var scroll: float = c.bg_scroll_far
	var period := 1260.0
	match city:
		"NEUM":
			scroll = c.neum_coast_scroll
			period = c.NEUM_COAST_PERIOD
		"BANJA LUKA":
			scroll = c.banja_fort_scroll
			period = c.BANJA_TILE_PERIOD
		"TUZLA":
			scroll = c.tuzla_industry_scroll
			period = c.TUZLA_TILE_PERIOD
		"SARAJEVO":
			scroll = c.sarajevo_roof_scroll
			period = c.SARAJEVO_TILE_PERIOD
	# Integer subdivisions retain every legacy wrap while keeping painted
	# architecture close to its authored aspect ratio rather than stretching it.
	var tile_period := period/maxi(1,roundi(period/960.0))
	repeat(c,CITIES[id],scroll,tile_period,Color(.72,.76,.79),FIRE_ANCHORS[id])
	# Masked animated water is drawn by repeat(), in the terrain tile transform.
	c.draw_rect(Rect2(0,0,c.W,c.H),Color(.025,.035,.055,.12))
