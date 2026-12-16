extends SceneTree
const GEO = preload("res://campaign_geography.gd")
const BRIMSTONE = preload("res://brimstone.gd")
class Fixture extends "res://main.gd":
	func _ready() -> void:
		font = ThemeDB.fallback_font
		debug_run = true

var checks := 0
var failures := 0
func expect(condition: bool, message: String) -> void:
	checks += 1
	if not condition:
		failures += 1
		push_error("FAIL: "+message)

func _initialize() -> void:
	call_deferred("run_tests")

func run_tests() -> void:
	var game := Fixture.new()
	root.add_child(game)
	game.set_process(false)
	expect(game.CITY_NAMES.size() == 10 and game.CITY_POINTS.size() == 10,"Geographic data never adds a campaign city ID")
	expect(game.CITY_NAMES == ["ZADAR","RIJEKA","SPLIT","OSIJEK","ZAGREB","MOSTAR","NEUM","SARAJEVO","BANJA LUKA","TUZLA"],"Save city IDs retain their original order")
	expect(GEO.has_hq_position() and GEO.HQ_LON_LAT == Vector2(15.15,44.55) and GEO.HQ_NAME == "VELEBIT RESISTANCE BASE","Official fictional Velebit HQ uses WGS84 longitude/latitude")
	expect(GEO.unproject(game.campaign_hq_position()).distance_to(GEO.HQ_LON_LAT) < .00001,"All campaigns resolve the same projected HQ")
	var inside_croatia := false
	for country in GEO.DATA.COUNTRIES:
		if country["name"] != "Croatia": continue
		for ring in country["rings"]:
			if Geometry2D.is_point_in_polygon(GEO.HQ_LON_LAT,PackedVector2Array(ring["lon_lat"])): inside_croatia = not inside_croatia
	expect(inside_croatia,"Fictional base reference is inside licensed Croatia boundary")
	game.city_route.assign([0])
	expect(game.campaign_city_departure() == GEO.hq_position(),"First Croatia deployment departs Velebit")
	game.city_route.assign([0,1,2,3,4,5])
	expect(game.campaign_city_departure() == GEO.hq_position(),"First Bosnia deployment departs the same HQ after debriefing")
	game.city_route.append(6)
	expect(game.campaign_city_departure() == game.CITY_POINTS[5],"Later city deployment retains the last liberated city")
	var destinations: Array = GEO.CITY_POINTS.duplicate()
	destinations.append(GEO.PODGORICA)
	for ll in preload("res://macedonia.gd").LON_LAT: destinations.append(GEO.project(ll))
	for destination: Vector2 in destinations:
		var actual_delta := destination-GEO.hq_position()
		var ll_delta := GEO.unproject(destination)-GEO.HQ_LON_LAT
		expect(signf(actual_delta.x) == signf(ll_delta.x) and signf(actual_delta.y) == -signf(ll_delta.y),"Every HQ route preserves geographic direction")
		for reverse in [false,true]:
			var source: Vector2 = destination if reverse else GEO.hq_position()
			var target: Vector2 = GEO.hq_position() if reverse else destination
			var previous := source.distance_to(target)
			for time in [0.0,1.5,3.0,6.0,9.0]:
				var pose := BRIMSTONE.travel_pose(time,source,Vector2(360,840),target)
				var point: Vector2 = pose["route_position"]
				expect(point.distance_to(target) <= previous+.0001,"HQ departure and return approach shared geographic endpoints")
				previous = point.distance_to(target)
				expect(Vector2(pose["position"]).is_equal_approx(point*float(pose["zoom"])+Vector2(pose["offset"])),"HQ route, marker and ship share camera transform")
	for index in range(11):
		var lon_lat: Vector2 = GEO.DATA.CITY_LON_LAT[index]
		var point := GEO.project(lon_lat)
		expect(point.distance_to(GEO.DATA.CITY_POINTS[index]) < 0.001,"Generated and runtime projection agree within float32 precision: "+GEO.DATA.CITY_KEYS[index])
		expect(GEO.unproject(point).distance_to(lon_lat) < 0.000001,"Projection round-trips: "+GEO.DATA.CITY_KEYS[index])
		expect(Rect2(42,205,636,550).has_point(point),"City lies within geographic map frame")
		for other in range(index):
			var other_lon_lat: Vector2 = GEO.DATA.CITY_LON_LAT[other]
			var difference := point-GEO.project(other_lon_lat)
			expect(signf(difference.x) == signf(lon_lat.x-other_lon_lat.x) and signf(difference.y) == -signf(lon_lat.y-other_lon_lat.y),"Every city pair preserves east/west and north/south direction")
	var north_degree := GEO.project(Vector2(17,44))-GEO.project(Vector2(17,45))
	var east_degree := GEO.project(Vector2(18,44))-GEO.project(Vector2(17,44))
	expect(north_degree.is_equal_approx(Vector2(0,550.0/6.0)) and is_equal_approx(east_degree.x/north_degree.y,cos(deg_to_rad(44.0))),"Spacing follows the documented 44N equidistant cylindrical projection")
	# Compare map distances with independent spherical great-circle distances.
	for a in range(11):
		for b in range(a):
			var p: Vector2 = GEO.DATA.CITY_LON_LAT[a]*PI/180.0
			var q: Vector2 = GEO.DATA.CITY_LON_LAT[b]*PI/180.0
			var hav := pow(sin((p.y-q.y)*0.5),2)+cos(p.y)*cos(q.y)*pow(sin((p.x-q.x)*0.5),2)
			var great_circle := 2.0*6371.0088*asin(sqrt(hav))
			var map_km: float = GEO.DATA.CITY_POINTS[a].distance_to(GEO.DATA.CITY_POINTS[b])*deg_to_rad(1.0)*6371.0088/GEO.PIXELS_PER_DEGREE
			expect(absf(map_km/great_circle-1.0) < 0.04,"All intercity distances remain within four percent of great-circle distance")
	GEO.prepare()
	var mesh_count := GEO.cached_rings.size()
	GEO.prepare()
	expect(mesh_count > 10 and GEO.cached_rings.size() == mesh_count,"Country meshes are prepared once and reused")
	game.city_route.assign([0,1,2,3])
	expect(game.city_selectable(4),"Zagreb remains the fifth Croatian city")
	game.city_route.assign([0,1,2,3,4,5,6,8,9])
	expect(game.city_selectable(7),"Sarajevo remains the final locked Bosnia city")
	game.city_route.assign([0,1,2])
	expect(not game.city_selectable(4),"Zagreb cannot unlock early")
	game.city_route.assign([0,1,2,3,4,5,6,8])
	expect(not game.city_selectable(7),"Sarajevo cannot unlock early")
	# Verify the parameterized flight with real city anchors, never a made-up HQ.
	for origin in GEO.CITY_POINTS.slice(0,5):
		var last_distance: float = origin.distance_to(GEO.PODGORICA)
		for time in [0.0,1.5,3.0,6.0,9.0]:
			var pose := BRIMSTONE.travel_pose(time,origin,Vector2(360,840),GEO.PODGORICA)
			var point: Vector2 = pose["route_position"]
			expect(point.distance_to(GEO.PODGORICA) <= last_distance+0.0001,"Verified geographic route always approaches Podgorica")
			last_distance = point.distance_to(GEO.PODGORICA)
			expect(Vector2(pose["position"]).is_equal_approx(point*float(pose["zoom"])+Vector2(pose["offset"])),"Geographic ship pose shares the map camera transform")
	game.free()
	print("CAMPAIGN GEOGRAPHY QA: ",checks," checks, ",failures," failures")
	quit(1 if failures else 0)
