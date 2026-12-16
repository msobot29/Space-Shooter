extends RefCounted
## Serbia content IDs are independent of the order in which cities are chosen.
const FIRST := 72
const LAST_PLAYABLE := 99
const RESERVED := 100
const CITIES := ["NIS","NOVI SAD","KRAGUJEVAC","BELGRADE"]
const LON_LAT := [Vector2(21.9033,43.3247),Vector2(19.8369,45.2517),Vector2(20.9167,44.0167),Vector2(20.4651,44.8040)]
const BOSSES := ["CITADEL BREAKER","DANUBE DREADNOUGHT","IRON FORGE TITAN"]
const BOSS_HP := [1450.0,1550.0,1650.0]
const BOSS_PROFILES := [
	{"width":200.0,"half_height":88.0,"fraction":.25},
	{"width":240.0,"half_height":70.0,"fraction":.27},
	{"width":200.0,"half_height":104.0,"fraction":.26}]
const STATS := {
	10:{"name":"TRIDENT LANCER","hp":20,"score":300,"scrap":18},
	11:{"name":"ORICHALC BASTION","hp":44,"score":480,"scrap":30},
	12:{"name":"NEREID PHANTOM","hp":22,"score":330,"scrap":20},
	13:{"name":"ATLAS RINGCASTER","hp":26,"score":360,"scrap":22},
	# Encounter-only weak section; excluded from all regular Serbian wave pools.
	14:{"name":"LEVIATHAN TENTACLE SECTION","hp":150,"score":350,"scrap":20}}
const HIT_RADII := {10:21.0,11:31.0,12:20.0,13:22.0,14:32.0}
# Authored world units, no spawn-time/nested scale. Tank / regular width = 74/(54..55).
const VISUAL_SIZES := {10:Vector2(54,60),11:Vector2(74,68),12:Vector2(54,62),13:Vector2(55,55)}
const TITLES := [
	["NISAVA APPROACH","RIVER BRIDGES","FORTRESS WALLS","HISTORIC QUARTER","EASTERN RAMPART","CITADEL SIEGE","CITADEL BREAKER"],
	["DANUBE APPROACH","BRIDGEHEAD","PETROVARADIN HEIGHTS","OLD TOWN SHORE","RIVER BLOCKADE","FORTRESS HORIZON","DANUBE DREADNOUGHT"],
	["SUMADIJA HILLS","ARSENAL APPROACH","INDUSTRIAL QUARTER","FOUNDRY ROAD","RESISTANCE WORKS","IRON ENCIRCLEMENT","IRON FORGE TITAN"],
	["SAVA APPROACH","NEW BELGRADE","BRIDGE ASSAULT","CONFLUENCE","OLD CITY SKYLINE","KALEMEGDAN SIEGE","FINAL APPROACH"]]

static func slot(level: int) -> int: return clampi(int((level-FIRST)/7.0),0,3)
static func mission(level: int) -> int: return 8 if level == RESERVED else (level-FIRST)%7+1
static func city(level: int, route: Array) -> int:
	var index := slot(level)
	return int(route[index]) if index < route.size() else (3 if level >= 93 else 0)
static func miniboss(level: int) -> bool: return level in [78,85,92]
static func selectable(id: int, route: Array, completed: int) -> bool:
	return id >= 0 and id < 4 and route.size() == completed and not route.has(id) and (id < 3 if completed < 3 else id == 3 and completed == 3)
static func valid_route(route: Variant) -> bool:
	if not route is Array or route.size() > 4: return false
	var seen := []
	for i in range(route.size()):
		if not route[i] is int or route[i] < 0 or route[i] > 3 or seen.has(route[i]) or (route[i] == 3 and i != 3): return false
		seen.append(route[i])
	return true
static func validate(level: int, checkpoint: String, route: Variant, completed: int) -> bool:
	if not valid_route(route) or completed < 0 or completed > 4: return false
	if checkpoint in ["sr_reserved","sr_final","sr_ending"]: return level == RESERVED and completed == 4 and route.size() == 4
	if checkpoint == "sr_map": return completed < 4 and route.size() == completed and level == FIRST+completed*7
	if checkpoint == "sr_city_shop": return completed in [1,2,3] and route.size() == completed and level == FIRST+completed*7-1
	if checkpoint not in ["sr_travel","sr_playing","sr_shop","sr_boss"]: return false
	if level < FIRST or level > LAST_PLAYABLE or slot(level) != completed or route.size() != completed+1: return false
	if checkpoint == "sr_travel" and mission(level) != 1: return false
	if checkpoint in ["sr_shop","sr_boss"] and not miniboss(level): return false
	return true
