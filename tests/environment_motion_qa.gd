extends SceneTree
const FX = preload("res://environment_motion.gd")
const MAC = preload("res://macedonia_scenery.gd")
const SR = preload("res://serbia_scenery.gd")
class Canvas extends RefCounted:
	const CITY_DAMAGE = preload("res://destroyed_city.gd")
	var W := 720.0
	var H := 960.0
	var calls: Array = []
	func draw_texture_rect(_t, rect: Rect2, _tile: bool, color: Color) -> void: calls.append(["texture",rect,color])
	func draw_line(a: Vector2, b: Vector2, color: Color, _width: float, _aa: bool) -> void: calls.append(["line",a,b,color])
	func draw_circle(p: Vector2, radius: float, color: Color) -> void: calls.append(["circle",p,radius,color])
func _initialize() -> void:
	seed(6491)
	var expected_random := randi()
	seed(6491)
	var c := Canvas.new()
	var checks := 0
	var settings = FX.settings
	var saved := {}
	for p in settings.get_property_list():
		if p.usage & PROPERTY_USAGE_SCRIPT_VARIABLE: saved[p.name] = settings.get(p.name)
	for area in settings.region_enabled:
		FX.ruin(c,Vector2(100,500),2,0,.65,1,area)
		assert(not c.calls.is_empty())
		c.calls.clear()
		settings.region_enabled[area] = false
		FX.ruin(c,Vector2(100,500),2,0,.65,1,area)
		assert(c.calls.is_empty())
		settings.region_enabled[area] = true
		checks += 2
	settings.enabled = false
	FX.ruin(c,Vector2(100,500),3,0,.65,1,"croatia")
	FX.terrain(c,"ZADAR",Vector2.ZERO,Vector2(720,960),3)
	assert(c.calls.is_empty())
	settings.enabled = true
	settings.smoke_enabled = false
	settings.fire_enabled = false
	settings.embers_enabled = false
	FX.ruin(c,Vector2(100,500),3,0,.65,1,"serbia")
	assert(c.calls.is_empty())
	settings.smoke_enabled = true
	for area in settings.source_limits:
		var anchors := [Vector2(80,200),Vector2(120,300),Vector2(200,400),Vector2(520,500),Vector2(560,600),Vector2(640,700)]
		FX.sources(c,anchors,Vector2.ZERO,Vector2.ONE,3,area)
		assert(c.calls.size()==FX.source_limit(area)*settings.puffs_per_source)
		c.calls.clear()
		checks += 1
	# Every authored water stroke stays within safe UVs and outside bridge/wreck boxes.
	for city in FX.LAYOUTS.WATER:
		var layout: Array = FX.LAYOUTS.WATER[city]
		for frame in range(240):
			FX.surface(c,Vector2.ZERO,Vector2.ONE,frame*.1,layout[0],layout[1],FX.region(city),1,layout[2])
			for call in c.calls:
				if call[0]=="texture":
					assert(FX.safe_segment(call[1].position,call[1].end,layout[0],layout[1]))
				else:
					assert(FX.safe_segment(call[1],call[2],layout[0],layout[1]))
				checks += 1
			c.calls.clear()
	# Geometry metadata is populated from real building damage in every mission.
	for id in range(4):
		for stage in range(1,6):
			var data := MAC.prepare(id,stage)
			if id != 2 or stage >= 3: assert(not data.sources.is_empty())
			checks += 1
	for id in range(4):
		SR.prepare(id,3)
		assert(not SR.source_cache[id*10+3].is_empty())
		checks += 1
	for key in saved: settings.set(key,saved[key])
	assert(randi()==expected_random,"Environment drawing must never consume combat RNG")
	print("ENVIRONMENT MOTION QA PASS checks=",checks," switches/budgets/water exclusions/20 Macedonia stages/Serbia sources")
	quit()
