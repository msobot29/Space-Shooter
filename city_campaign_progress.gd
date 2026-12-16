extends RefCounted
## Croatia/Bosnia selected route is NOT a liberation ledger.
const BOSNIA_CITIES := [5,6,8,9]
const BOSNIA_CAPITAL := 7

static func selectable(g, id: int) -> bool:
	if id < 0 or id >= 10 or g.city_route.has(id) or g.city_route.size() != g.city_blocks_completed: return false
	if g.city_blocks_completed < 5: return id in [0,1,2,3] or (id == 4 and g.city_blocks_completed == 4)
	return id in BOSNIA_CITIES or (id == BOSNIA_CAPITAL and g.city_blocks_completed == 9)

static func complete_city(g) -> bool:
	if g.level < 1 or g.level > 50 or g.level%5 != 0: return false
	var slot := int((g.level-1)/5.0)
	if g.city_blocks_completed != slot or g.city_route.size() != slot+1: return false
	if g.city_boss_defeated_level != g.level or g.state != "boss_rewards" or not g.boss.is_empty() or not g.drops.is_empty() or g.boss_reward_time > 0: return false
	g.city_blocks_completed += 1
	return true

static func completion_shop(g) -> bool:
	return g.level >= 1 and g.level <= 50 and g.level%5 == 0 and g.city_blocks_completed == int(g.level/5.0) and g.city_route.size() == g.city_blocks_completed

static func map_ready(g) -> bool:
	return g.city_blocks_completed < 10 and g.city_route.size() == g.city_blocks_completed

static func decode(g, cfg: ConfigFile, data: Dictionary) -> bool:
	var level: int = data.level
	var checkpoint: String = data.checkpoint
	var route: Array = Array(data.city_route)
	var expected := clampi(int((level-1)/5.0),0,10)
	if level >= 51 or checkpoint.begins_with("nm_") or checkpoint.begins_with("sr_"): expected = 10
	elif level == 50 and checkpoint in ["montenegro_travel","brimstone_briefing"]: expected = 10
	elif checkpoint in ["hq_flight","hq_dialogue"]: expected = int(level/5.0)
	elif checkpoint in ["shop","city_select"]: expected = route.size()
	var declared: Variant = cfg.get_value("campaign","city_blocks_completed",expected)
	if not declared is int or declared != expected or declared < 0 or declared > 10:
		g.campaign_progress_notice = "SAVE NEEDS REVIEW: inconsistent city victories; original file kept."
		return false
	if checkpoint in ["city_select","shop","hq_flight","hq_dialogue"] and route.size() != declared: return false
	if level <= 50 and checkpoint in ["playing","pre_boss","pre_boss_shop"] and route.size() != declared+1: return false
	# Fully completed historical routes remain intact for Montenegro/NM/Serbia.
	# An unfinished old Sarajevo-before-Tuzla route cannot be silently relabelled.
	if level <= 50 and not (level == 50 and checkpoint in ["hq_flight","hq_dialogue","montenegro_travel","brimstone_briefing"]):
		for slot in range(5,mini(9,route.size())):
			if route[slot] == 7:
				g.campaign_progress_notice = "SAVE NEEDS REVIEW: legacy Bosnia capital order; original file kept."
				return false
		if route.size() == 10 and route[9] != 7:
			g.campaign_progress_notice = "SAVE NEEDS REVIEW: legacy Bosnia capital order; original file kept."
			return false
	data["city_blocks_completed"] = declared
	if String(cfg.get_value("campaign","checkpoint","")) == "shop" and checkpoint != "shop":
		g.campaign_progress_notice = "Recovered premature Shop checkpoint; no city victory was added."
	return true
