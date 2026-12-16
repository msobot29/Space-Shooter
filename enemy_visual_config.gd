extends RefCounted
## Central visual sizing for regular campaign enemies, expressed relative to
## each archetype's original authored artwork. Bosses and the player are excluded.
const SCALE_BY_KIND := {
	0: 0.78, # Croatian jellyfish / survival atlantean
	1: 0.62, # Regular crab; armored Croatian crab uses CROATIAN_TANK_SCALE
	2: 0.75, # Croatian eel / survival horde
	3: 1.05, # Bosnian lancer / Podgorica lance sprite
	4: 0.82, # Coral Colossus frontline tank
	5: 0.80, # Bosnian siren
	6: 0.51, # Abyssal Ray
	7: 0.75, # Orichalc Sentinel frontline tank
	8: 0.75, # Spiral Nautilus
	9: 0.85  # Rift Serpent
}
const CROATIAN_TANK_SCALE := 0.82
static var capture_original_size := false

static func scale_for(kind: int, croatian_tank: bool = false) -> float:
	if capture_original_size: return 1.0
	if croatian_tank and kind == 1:
		return CROATIAN_TANK_SCALE
	return float(SCALE_BY_KIND.get(kind, 1.0))
