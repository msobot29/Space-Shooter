extends RefCounted
## Shared north-up map projection. No save/progression IDs are stored here.
const DATA = preload("res://campaign_geography_data.gd")
const CITY_POINTS = DATA.CAMPAIGN_POINTS
const PODGORICA = DATA.CITY_POINTS[10]
const COS_STANDARD_PARALLEL := 0.7193398003386512 # cos(44 degrees)
const PIXELS_PER_DEGREE := 550.0/6.0
const MAP_LEFT := 360.0-8.6*COS_STANDARD_PARALLEL*PIXELS_PER_DEGREE/2.0
# Official fictional base, established by story direction. WGS84 (longitude, latitude).
# Broad Baske Ostarije / Velebit reference, NOT an actual building or cave.
const HQ_NAME := "VELEBIT RESISTANCE BASE"
const HQ_REGION := "VELEBIT MOUNTAINS, LIKA, CROATIA"
const HQ_LON_LAT := Vector2(15.15,44.55)
static var cached_rings: Array = []

static func project(lon_lat: Vector2) -> Vector2:
	# Spherical equidistant cylindrical, standard parallel 44N, uniform XY fit.
	return Vector2(MAP_LEFT+(lon_lat.x-12.6)*COS_STANDARD_PARALLEL*PIXELS_PER_DEGREE,
		205.0+(47.2-lon_lat.y)*PIXELS_PER_DEGREE)

static func unproject(point: Vector2) -> Vector2:
	return Vector2(12.6+(point.x-MAP_LEFT)/(COS_STANDARD_PARALLEL*PIXELS_PER_DEGREE),
		47.2-(point.y-205.0)/PIXELS_PER_DEGREE)

static func has_hq_position() -> bool:
	return HQ_LON_LAT.is_finite()

static func hq_position() -> Vector2:
	return project(HQ_LON_LAT) if has_hq_position() else Vector2.INF

static func draw_hq_marker(canvas: Node2D, zoom: float = 1.0, labels: bool = true) -> void:
	var p := hq_position()
	# Symbolic mountain/hangar icon; its anchor alone is geographic, not surveyed terrain.
	var unit := 1.0/zoom
	canvas.draw_colored_polygon(PackedVector2Array([p+Vector2(-15,7)*unit,p+Vector2(-6,-12)*unit,p+Vector2(1,-3)*unit,p+Vector2(7,-16)*unit,p+Vector2(17,7)*unit]),Color(.34,.43,.40))
	canvas.draw_rect(Rect2(p-Vector2(4,3)*unit,Vector2(8,10)*unit),Color(.035,.09,.11))
	canvas.draw_arc(p,9*unit,0,TAU,24,Color(.44,1,.73),1.5*unit,true)
	canvas.draw_circle(p,2.5*unit,Color(.66,1,.85))
	if labels:
		canvas.text_at(HQ_NAME,p.x+19*unit,p.y+4*unit,maxi(1,ceili(13*unit)),Color(.66,1,.85))

static func draw_hq_scene(canvas: Node2D, elapsed: float, opacity: float = 1.0, labels: bool = true) -> void:
	# Original fictional rock-cut facility, never a likeness of a real cave or building.
	canvas.draw_rect(Rect2(0,0,720,960),Color(.025,.065,.10,opacity))
	for ridge in range(3):
		var points := PackedVector2Array([Vector2(0,960),Vector2(0,290+ridge*95)])
		for n in range(9):
			points.append(Vector2(n*90,230+ridge*110+sin(n*1.9+ridge)*65))
		points.append(Vector2(720,960))
		canvas.draw_colored_polygon(points,Color(.16-ridge*.035,.23-ridge*.035,.25-ridge*.035,opacity))
	canvas.draw_colored_polygon(PackedVector2Array([Vector2(70,960),Vector2(150,610),Vector2(255,405),Vector2(330,460),Vector2(440,360),Vector2(590,600),Vector2(670,960)]),Color(.28,.30,.27,opacity))
	for x in [196,290,465,540]:
		canvas.draw_line(Vector2(x,600),Vector2(x-45,880),Color(.17,.20,.19,opacity),4,true)
	canvas.draw_colored_polygon(PackedVector2Array([Vector2(235,800),Vector2(245,680),Vector2(280,645),Vector2(440,645),Vector2(475,680),Vector2(485,800)]),Color(.08,.12,.13,opacity))
	canvas.draw_rect(Rect2(263,674,194,125),Color(.015,.04,.065,opacity))
	for n in range(5):
		canvas.draw_line(Vector2(267+n*44,676),Vector2(267+n*44,796),Color(.15,.24,.23,opacity),2,true)
	canvas.draw_colored_polygon(PackedVector2Array([Vector2(265,800),Vector2(455,800),Vector2(560,960),Vector2(160,960)]),Color(.15,.20,.21,opacity))
	for side in [-1,1]:
		for n in range(5):
			var p := Vector2(360+side*(100+n*17),807+n*30)
			canvas.draw_circle(p,2.5,Color(.35,.85,.65,(.7+.2*sin(elapsed*2))*opacity))
	if labels:
		canvas.text_at(HQ_NAME,143,126,29,Color(.72,1,.86,opacity))
		canvas.text_at(HQ_REGION,151,156,17,Color(.65,.80,.77,opacity))
		canvas.text_at("CONCEALED UNDERGROUND HEADQUARTERS",151,855,17,Color(.65,.92,.81,opacity))

static func draw_hq_interior(canvas: Node2D, opacity: float) -> void:
	# Small cutaway panels below the existing dialogue, with no new story lines.
	for room in range(2):
		var x := 76.0+room*290
		canvas.draw_rect(Rect2(x,602,266,104),Color(.055,.13,.17,opacity))
		canvas.draw_line(Vector2(x,690),Vector2(x+266,690),Color(.25,.40,.42,opacity),3)
		canvas.text_at("RESEARCH LAB" if room == 0 else "COMMAND CENTER",x+15,625,14,Color(.48,.88,.84,opacity))
		for n in range(3):
			var p := Vector2(x+20+n*77,642)
			canvas.draw_rect(Rect2(p,Vector2(57,32)),Color(.025,.06,.09,opacity))
			canvas.draw_line(p+Vector2(5,24),p+Vector2(45,8),Color(.27,.83,1,opacity),2,true)
			if room == 0:
				canvas.draw_circle(p+Vector2(26,14),5,Color(.75,.90,1,opacity))
			else:
				canvas.draw_arc(p+Vector2(26,16),10,0,TAU,16,Color(.42,1,.65,opacity),1,true)

static func prepare() -> void:
	if cached_rings.is_empty(): cached_rings = build_rings(DATA.COUNTRIES)

static func build_rings(countries: Array, highlight_macedonia: bool = false) -> Array:
	var result: Array = []
	for country in countries:
		var name: String = country["name"]
		var fill := Color(0.16,0.25,0.29)
		if highlight_macedonia and name == "North Macedonia": fill = Color(0.32,0.29,0.40)
		elif name == "Croatia": fill = Color(0.25,0.43,0.35)
		elif name == "Bosnia and Herzegovina": fill = Color(0.28,0.36,0.30)
		elif name == "Montenegro": fill = Color(0.38,0.32,0.24)
		for ring in country["rings"]:
			var points := PackedVector2Array()
			var vertices := PackedVector3Array()
			var colors := PackedColorArray()
			for lon_lat in ring["lon_lat"]:
				var point := project(lon_lat)
				points.append(point)
				vertices.append(Vector3(point.x,point.y,0))
				colors.append(Color(0.025,0.09,0.16) if ring["hole"] else fill)
			var indices := Geometry2D.triangulate_polygon(points)
			if indices.is_empty():
				push_error("Cannot triangulate geographic ring: "+name)
				continue
			var arrays := []
			arrays.resize(Mesh.ARRAY_MAX)
			arrays[Mesh.ARRAY_VERTEX] = vertices
			arrays[Mesh.ARRAY_COLOR] = colors
			arrays[Mesh.ARRAY_INDEX] = indices
			var mesh := ArrayMesh.new()
			mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
			points.append(points[0])
			result.append({"mesh":mesh,"outline":points})
	return result

static func draw_map(canvas: Node2D, labels: bool = true) -> void:
	prepare()
	canvas.draw_rect(Rect2(0,0,720,960),Color(0.025,0.09,0.16))
	# Graticule and country geometry use the exact same projection as city markers.
	for lon in range(13,22):
		canvas.draw_line(project(Vector2(lon,41.2)),project(Vector2(lon,47.2)),Color(0.28,0.61,0.69,0.12),1,true)
	for lat in range(42,48):
		canvas.draw_line(project(Vector2(12.6,lat)),project(Vector2(21.2,lat)),Color(0.28,0.61,0.69,0.12),1,true)
	for ring in cached_rings:
		canvas.draw_mesh(ring["mesh"],null)
		canvas.draw_polyline(ring["outline"],Color(0.59,0.79,0.70,0.65),0.9,true)
	if labels:
		for entry in [["CROATIA",Vector2(15.1,45.1)],["BOSNIA &",Vector2(17.1,44.15)],
			["HERZEGOVINA",Vector2(17.1,43.98)],["MONTENEGRO",Vector2(18.8,42.9)],
			["ADRIATIC SEA",Vector2(14.4,43.0)]]:
			var pos := project(entry[1])
			canvas.text_at(entry[0],pos.x-30,pos.y,12,Color(0.65,0.80,0.77))
		canvas.text_at("N",651,218,17,Color(0.74,0.94,1.0))
		canvas.draw_line(Vector2(657,248),Vector2(657,226),Color(0.74,0.94,1.0),2,true)
		canvas.text_at("Natural Earth / GeoNames",32,934,12,Color(0.50,0.70,0.78))
		if not has_hq_position():
			canvas.text_at("CROATIAN HQ: GEOGRAPHIC POSITION UNDEFINED",83,907,15,Color(1.0,0.78,0.48))
