extends RefCounted
## Data-driven regular-wave density targets. Boss-only fights are excluded.
const CROATIA_MULTIPLIER := 1.15
const BOSNIA_MULTIPLIER := 1.20
const MACEDONIA_MULTIPLIER := 1.25
const SERBIA_MULTIPLIER := 1.25
const MONTENEGRO_MULTIPLIER := 1.15

static func even_total(base_total: int, multiplier: float) -> int:
	# Keep the logical waves balanced. Flooring to even avoids exceeding the
	# target multiplier on the small legacy stages with coarse group sizes.
	return maxi(0,int(float(base_total)*multiplier/2.0)*2)

static func per_wave(base_total: int, multiplier: float, _wave_number: int = 1) -> int:
	return int(even_total(base_total,multiplier)/2)

static func legacy_region_total(stage: int, multiplier: float) -> int:
	var base: int = [20,20,30,30,40][clampi(stage-1,0,4)]
	return even_total(base,multiplier)

static func macedonia_level_total(mission: int) -> int:
	return even_total((10+mission*2)*2,MACEDONIA_MULTIPLIER)

static func survival_group_size(size: int) -> int:
	return maxi(size,roundi(float(size)*MONTENEGRO_MULTIPLIER))

static func survival_visible_target(target: int) -> int:
	return maxi(target,roundi(float(target)*MONTENEGRO_MULTIPLIER))

static func scrap_pickup_chance(region_multiplier: float, base_chance: float = 0.85) -> float:
	# Slightly lowers bonus pickup frequency as the number of kills grows,
	# while preserving the direct per-kill Scrap award and existing pity drops.
	return clampf(base_chance/maxf(1.0,region_multiplier),0.55,base_chance)
