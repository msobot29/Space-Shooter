extends RefCounted
## Authored silhouette measurements, not node scales. Recomputed from the arena
## on every query, so spawning/retrying never compounds a transform.
const CROATIA := [
	{"width":166.0,"half_height":83.0,"fraction":.22},
	{"width":166.0,"half_height":74.0,"fraction":.23},
	{"width":166.0,"half_height":77.0,"fraction":.24},
	{"width":166.0,"half_height":70.0,"fraction":.22}]
const BOSNIA := [
	{"width":120.0,"half_height":70.0,"fraction":.22},
	{"width":120.0,"half_height":70.0,"fraction":.23},
	{"width":120.0,"half_height":70.0,"fraction":.22},
	{"width":120.0,"half_height":70.0,"fraction":.24}]
const MACEDONIA := [
	{"width":184.0,"half_height":78.0,"fraction":.24},
	{"width":202.0,"half_height":101.0,"fraction":.26},
	{"width":160.3955,"half_height":105.0,"fraction":.24},
	{"width":310.0,"half_height":130.0,"fraction":.38}]
const ZAGREB := {"width":216.0,"half_height":108.0,"fraction":.36}
const DROWNED := {"width":120.0,"half_height":85.0,"fraction":.36}

static func profile(g) -> Dictionary:
	if g.in_serbia(): return g.SERBIA.BOSS_PROFILES[g.SERBIA.city(g.level,g.sr_route)]
	if g.in_macedonia(): return MACEDONIA[g.MACEDONIA.city(g.level,g.nm_route)]
	if g.level == g.CROATIA_FINAL_LEVEL: return ZAGREB
	if g.level == g.BOSNIA_FINAL_LEVEL: return DROWNED
	var city: int = g.CITY_NAMES.find(g.city_name())
	return BOSNIA[clampi(city-5,0,3)] if g.in_bosnia() else CROATIA[clampi(city,0,3)]

static func scale_for(g) -> float:
	var p := profile(g)
	return g.W*float(p.fraction)/float(p.width)

static func shield_radius(g) -> float:
	return shield_axes(g).x

static func shield_axes(g) -> Vector2:
	var p := profile(g)
	return Vector2(float(p.width)*.5+12.0,float(p.half_height)+12.0)*scale_for(g)

static func origin(g, offset: Vector2) -> Vector2:
	return Vector2(g.boss.pos)+offset.rotated(art_rotation(g))*scale_for(g)

static func art_rotation(g) -> float:
	if not g.in_macedonia(): return 0.0
	match g.MACEDONIA.city(g.level,g.nm_route):
		0: return sin(g.level_time*.65)*.045
		1: return g.level_time*.12
		2: return sin(g.level_time*1.2)*.045
		3: return sin(g.level_time*.6)*.025
	return 0.0

static func movement_margin(g) -> float:
	return shield_radius(g)+12.0
