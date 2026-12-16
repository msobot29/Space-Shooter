extends RefCounted
const FINAL_LOOK = preload("res://final_visuals.gd")
const CITY_DAMAGE = preload("res://destroyed_city.gd")
const MOTION = preload("res://environment_motion.gd")
const FINAL_ENV = preload("res://podgorica_art.gd")
## Original procedural art and content for the single playable Montenegro mission.
const CAMPAIGN_DENSITY = preload("res://campaign_density.gd")

const LEVEL := 51
const DURATION := 600.0
const PHASE_SECONDS := 120.0
const ENEMY_CAPS := [25,35,45,55,65]
const TANK_CAPS := [0,1,2,3,4]
const WAVE_INTERVALS := [[6.0,5.5,5.0],[5.0,4.5,4.0],[4.5,4.0,3.5],[4.0,3.5,3.0],[3.6,3.2,3.0]]
const GROUP_SIZES := [[12,15,18],[18,22,25],[25,30,35],[30,38,45],[40,50,60]]
const MIN_VISIBLE := [12,18,25,32,40]
const MAX_ENEMIES := 65
const BURST_SIZE := 6
const BURST_SECONDS := 0.16
const RETREAT_SECONDS := 45.0
const EXIT_SECONDS := 51.0
const FORMATION_SLOTS := 72 # Nine columns x eight rows; sway remains on screen.
const MAX_PROJECTILES := 24
const WARNING_SECONDS := 1.5
const MIN_DODGE_GAP := 96.0
const REGULAR_KINDS := [0,1,2,3,4,5]
const TANK_KINDS := [1,4]

static func wave_spec(phase: int, sequence: int, elapsed: float, next_tank: int) -> Dictionary:
	var sizes: Array = GROUP_SIZES[phase-1]
	var intervals: Array = WAVE_INTERVALS[phase-1]
	var size: int = CAMPAIGN_DENSITY.survival_group_size(int(sizes[sequence%sizes.size()]))
	var interval: float = intervals[sequence%intervals.size()]
	# Pressure ramps within the existing final phase, strongest at 90..100%.
	if phase == 5 and elapsed >= 540.0:
		size = CAMPAIGN_DENSITY.survival_group_size(60)
		interval = 2.4
	var kinds: Array[int] = []
	var light_pool := [0,3,0,2,3,0] if phase == 1 else [0,3,2,0,3,5,0,2]
	var heavy := phase >= 2 and (phase >= 4 or sequence%3 == 0)
	for slot in range(size):
		var tank := heavy and (slot == 2 or (phase == 5 and elapsed >= 540 and slot == 32))
		kinds.append((next_tank if slot == 2 else (4 if next_tank == 1 else 1)) if tank else int(light_pool[(slot+sequence)%light_pool.size()]))
	return {"phase":phase,"kinds":kinds,"interval":interval,"lane":sequence%3,"path":sequence%4}

static func formation_point(slot: int) -> Vector2:
	return Vector2(106.0+float(slot%9)*63.5,175.0+floorf(float(slot)/9.0)*65.0)

static func dodge_gap(shot_xs: Array) -> Vector2:
	var ordered := shot_xs.duplicate()
	ordered.sort()
	var cursor := 28.0
	var best := Vector2(28,28)
	for value in ordered:
		var left := clampf(float(value)-28.0,28.0,692.0)
		var right := clampf(float(value)+28.0,28.0,692.0)
		if left-cursor > best.y-best.x:
			best = Vector2(cursor,left)
		cursor = maxf(cursor,right)
	if 692.0-cursor > best.y-best.x:
		best = Vector2(cursor,692)
	return best
const DEPARTURE_SECONDS := 3.0
const MAP_TRAVEL_SECONDS := 6.0
const ARRIVAL_SECONDS := 3.0
const TRAVEL_SECONDS := DEPARTURE_SECONDS + MAP_TRAVEL_SECONDS + ARRIVAL_SECONDS
const OPENING_SPEAKERS := ["CAPTAIN", "RESISTANCE SCIENTIST", "CAPTAIN", "RESISTANCE SCIENTIST", "CAPTAIN"]
const OPENING_LINES := [
	"We received your distress call. We're here to help.",
	"That's great! We're so glad you made it!",
	"What do you need us to do?",
	"Buy us as much time as you can to finish the weapon!",
	"We'll do everything we can!"
]
const OPENING_BUBBLE_LINES := [
	["We received your distress call.", "We're here to help."],
	["That's great! We're so glad", "you made it!"],
	["What do you need us to do?"],
	["Buy us as much time as you can", "to finish the weapon!"],
	["We'll do everything we can!"]
]
const OPENING_OBJECTIVE := "DEFEND PODGORICA — PROTECT PROJECT BRIMSTONE"
# Legacy schematic endpoint only, retained while the HQ geography is unresolved.
# The accurate destination is GEOGRAPHY.PODGORICA, passed explicitly by main.gd
# once the established HQ longitude/latitude is supplied. Do not invert this pixel.
const PODGORICA_MAP_POSITION := Vector2(550,735)
const ROUTE_MAP_ZOOM := 1.8

static func route_map_offset(hq: Vector2, destination: Vector2 = PODGORICA_MAP_POSITION, zoom: float = ROUTE_MAP_ZOOM) -> Vector2:
	# A single map-space transform is shared by relief, markers, trail and ship.
	return Vector2(360,520)-(hq+destination)*0.5*zoom
const SPEAKERS := ["CAPTAIN", "HQ SCIENTIST", "HQ OFFICER", "CAPTAIN", "HQ OFFICER", "HQ OFFICER", "CAPTAIN"]
const LINES := [
	"When we defeated the Guardian of the Bosnian Zone, we found another white orb. Any idea what these things are?",
	"Not yet, Captain. But the energy readings are extraordinary. I believe we could harness this power to make our ship even deadlier.",
	"Captain, we have an urgent mission for you.",
	"I'm listening.",
	"We've received a distress call from Podgorica, Montenegro. The city is under heavy enemy attack, and the local resistance desperately needs our help.",
	"They're developing an experimental weapon called Project BRIMSTONE. If completed, it could give us the firepower we need to turn the tide of this war.",
	"We're leaving immediately."
]

static func travel_pose(elapsed: float, hq: Vector2, landing: Vector2, destination: Vector2 = PODGORICA_MAP_POSITION) -> Dictionary:
	var time := clampf(elapsed,0.0,TRAVEL_SECONDS)
	var direction := (destination-hq).normalized()
	var departure_distance := 20.0
	var route_start := hq+direction*departure_distance
	var heading := direction.angle()+PI/2.0
	var route_pos := hq
	var zoom := ROUTE_MAP_ZOOM
	# Fit any verified HQ-to-city route using one isotropic camera transform.
	if destination != PODGORICA_MAP_POSITION:
		var extent := (destination-hq).abs()
		zoom = minf(2.0,minf(400.0/maxf(extent.x,1.0),330.0/maxf(extent.y,1.0)))
	var overview_zoom := zoom
	var overview_offset := route_map_offset(hq,destination,overview_zoom)
	var offset := overview_offset
	var ship_scale := 0.52
	var engine := 1.8
	var blend := 0.0
	var phase := "BALKANS MAP TRAVEL"
	if time < DEPARTURE_SECONDS:
		phase = "HQ DEPARTURE"
		var t := time/DEPARTURE_SECONDS
		var eased := smoothstep(0.0,1.0,t)
		route_pos = hq+direction*departure_distance*t*t
		zoom = lerpf(3.0,overview_zoom,eased)
		offset = (Vector2(360,480)-hq*3.0).lerp(overview_offset,eased)
		ship_scale = lerpf(1.2,0.52,eased)
		engine = lerpf(1.0,1.8,eased)
	elif time < DEPARTURE_SECONDS+MAP_TRAVEL_SECONDS:
		var t := (time-DEPARTURE_SECONDS)/MAP_TRAVEL_SECONDS
		# Hermite departure tangent matches phase one's velocity; arrival is at rest.
		var tangent := (2.0*departure_distance/DEPARTURE_SECONDS)*MAP_TRAVEL_SECONDS/route_start.distance_to(destination)
		var progress := (t*t*t-2.0*t*t+t)*tangent+(-2.0*t*t*t+3.0*t*t)
		route_pos = route_start.lerp(destination,progress)
	else:
		phase = "PODGORICA ARRIVAL"
		route_pos = destination
		blend = smoothstep(0.0,1.0,(time-DEPARTURE_SECONDS-MAP_TRAVEL_SECONDS)/ARRIVAL_SECONDS)
		ship_scale = lerpf(0.52,1.0,blend)
		heading = lerp_angle(heading,0.0,blend)
		engine = lerpf(1.8,1.0,blend)
	var screen_pos := route_pos*zoom+offset
	if time >= DEPARTURE_SECONDS+MAP_TRAVEL_SECONDS:
		screen_pos = (destination*overview_zoom+overview_offset).lerp(landing,blend)
	return {"phase":phase,"route_position":route_pos,"position":screen_pos,"rotation":heading,
		"scale":ship_scale,"engine":engine,"zoom":zoom,"offset":offset,"arrival_blend":blend}

static func draw_background(canvas: Node2D, elapsed: float, opacity: float = 1.0) -> void:
	FINAL_ENV.background(canvas,elapsed,opacity)

static func draw_impact(canvas: Node2D, pos: Vector2, time: float) -> void:
	FINAL_LOOK.brimstone_blast(canvas,pos,time)
