extends "res://tests/serbia_suite.gd"
const ROSTER = preload("res://serbian_enemy_art.gd")

func actor(g, kind: int, slot: int = 9) -> Dictionary:
	var p: Vector2 = g.SR_COMBAT.target(12 if kind == 11 else slot,g.W)
	return {"kind":kind,"hp":float(SR.STATS[kind].hp),"visual_armor_max_hp":float(SR.STATS[kind].hp),"pos":p,"prev_pos":p,"target":p,"start":p-Vector2(0,850),"age":2.8,"nm_waiting":false,"nm_formation_slot":12 if kind == 11 else slot,"sr_warning":0.0}

func roster_tests() -> void:
	for kind in range(10,14):
		var g = serbia_game(96)
		g.start_level()
		g.enemies.assign([actor(g,kind)])
		var enemy: Dictionary = g.enemies[0]
		var hp_before: float = enemy.hp
		var box: AABB = ROSTER.mesh(kind).get_aabb()
		expect(box.size.x <= SR.VISUAL_SIZES[kind].x+.1 and box.size.y <= SR.VISUAL_SIZES[kind].y+.1,"Authored mesh fits centralized visual dimensions")
		var min_y := 10000.0
		var max_y := 0.0
		for frame in range(720):
			g.SR_COMBAT.move(g,enemy,1.0/60)
			min_y = minf(min_y,enemy.pos.y)
			max_y = maxf(max_y,enemy.pos.y)
			expect(absf(enemy.pos.x-enemy.target.x) <= 20.1 and enemy.pos.y+40 < g.PLAYER_Y-110,"Bounded lateral movement clear of lower safe zone")
			expect(min_y >= enemy.target.y-5.1 and max_y <= enemy.target.y+5.1,"No obsolete Harrier dive")
		g.radial_bullets.clear()
		g.enemy_fire_clock = 0
		g.SR_COMBAT.update_enemies(g,.01)
		if kind in [11,13]:
			expect(g.radial_bullets.is_empty() and enemy.sr_warning > 0,"Heavy/support attack telegraphs before damage")
			g.SR_COMBAT.update_enemies(g,.5)
			expect(g.radial_bullets.is_empty(),"Charge cannot fire early")
			g.SR_COMBAT.update_enemies(g,.36)
		var count: int = {10:3,11:2,12:2,13:6}[kind]
		expect(g.radial_bullets.size() == count,"Archetype-specific salvo count")
		for bullet in g.radial_bullets:
			expect(not bullet.has("homing") and not bullet.has("nm_curve"),"Conventional straight trajectories")
			if kind == 13:
				expect(absf(Vector2.DOWN.angle_to(bullet.velocity)) >= .57,"Atlas fixed crown leaves wide central opening")
		while g.radial_bullets.size() < 36: g.radial_bullets.append({"pos":Vector2.ZERO,"velocity":Vector2.DOWN})
		expect(not g.SR_COMBAT.fire(g,enemy.pos,kind) and g.radial_bullets.size() == 36,"No partial salvos or projectile cap overflow")
		g.radial_bullets.clear()
		if kind == 12:
			enemy.age = 6.2
			expect(ROSTER.echoes(enemy) and g.enemies.size() == 1,"Two drawn echoes never create enemy actors")
			expect(enemy.hp == hp_before and g.kills == 0,"Echo animation changes no HP/kill accounting")
		var kills_before: int = g.kills
		var scrap_before: int = g.scrap
		var score_before: int = g.score
		g.brimstone_charge = 0
		g.apply_enemy_weapon_damage(0,1000,6)
		expect(g.enemies.is_empty() and g.kills == kills_before+1,"Exactly one real kill, no echo blockers")
		expect(g.scrap == scrap_before+int(SR.STATS[kind].scrap) and g.score > score_before and g.brimstone_charge == (3 if kind == 11 else 1),"Normal Scrap, score and established kill-based charge")
		if kind in [10,12,13]: expect(g.destruction_effects.back().sr_kind == kind,"Unique death uses bounded existing effect lifetime")
		g.update_effects(2)
		expect(g.destruction_effects.is_empty() and g.armor_fragments.is_empty() and g.coral_armor_sparks.is_empty(),"Death effects clean up, no ring artifacts")
		g.free()

func armor_tests() -> void:
	var g = serbia_game(96)
	g.start_level()
	g.enemies.assign([actor(g,11)])
	var tank: Dictionary = g.enemies[0]
	expect(tank.hp == 44 and g.SR_ART.plates(44,44) == 6,"Bastion preserves 44 HP / six plate baseline")
	for plate in range(5,-1,-1):
		var hp: float = float(plate)*44/6
		var previous: float = tank.hp
		g.armor_fragments.clear()
		g.apply_enemy_weapon_damage(0,previous-hp,1)
		expect(g.armor_fragments.size() == 1,"Exactly one existing plate detaches at each HP threshold")
		var expected := Vector2(tank.pos)+Vector2.from_angle(-PI/2+(float([2,5,0,3,1,4][plate])+.5)*TAU/6)*26
		expect(Vector2(g.armor_fragments[0].pos).distance_to(expected) < .001,"Fragment starts at authored plate center")
		expect(absf(g.armor_fragments[0].spin) > 0 and not g.coral_armor_sparks.is_empty(),"Existing spinning debris and sparks")
		if plate > 0: expect(tank.armor_shock > 0 and g.SR_ART.plates(tank.hp,44) == plate,"Existing shake / exposed core threshold")
	expect(g.enemies.is_empty() and g.kills == 1,"Last plate and HP use normal final destruction/reward")
	g.free()

func integration_tests() -> void:
	for level_number in range(72,100):
		for city_id in range(4 if level_number >= 93 else 3):
			if (level_number >= 93) != (city_id == 3): continue
			var pool: Array = preload("res://serbia_combat.gd").enemy_pool(city_id,SR.mission(level_number))
			expect(pool.all(func(k):return k in [10,11,12,13]),"Only approved roster in city pools")
			if city_id == 0 and SR.mission(level_number) == 1: expect(pool == [10,10,10,10],"Nis introduces Lancer before Phantom/Bastion")
	for level_number in [72,79,86,93,99]:
		var interval: float = preload("res://serbia_combat.gd").fire_interval(level_number)
		expect(interval >= .78 and interval <= 1.25,"Fire pressure follows actual level block")
	formation_tests()
	parity_tests()

func older_armor_regression() -> void:
	for pair in [[20,1],[35,4],[56,7]]:
		var g := traced(pair[0])
		g.enemies.assign([{"kind":pair[1],"hp":12.0,"visual_armor_max_hp":12.0,"pos":Vector2(360,350),"armor_left":3}])
		g.apply_enemy_weapon_damage(0,5 if pair[1] == 7 else 2,1)
		if pair[1] == 4:
			expect(g.enemies[0].hp == 12 and g.enemies[0].armor_left == 2,"Bosnian Colossus still uses established armor-hit semantics")
		else:
			expect(g.enemies[0].hp == (7 if pair[1] == 7 else 10),"Older Croatian/Macedonian tank HP semantics unchanged")
		expect(not g.armor_fragments.is_empty() and g.has_reactive_armor(g.enemies[0]),"Older armor fragments and reactive behavior remain intact: %d" % pair[1])
		g.apply_enemy_weapon_damage(0,1000,6)
		expect(g.enemies.is_empty() and g.kills == 1,"Older tank death still credits exactly one real kill")
		expect(g.destruction_effects.all(func(e):return not e.has("sr_kind")),"Serbian death art never replaces older families")
		g.free()

func run() -> void:
	output = "res://build/serbian-roster-qa"
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(output))
	roster_tests()
	armor_tests()
	integration_tests()
	older_armor_regression()
	var report := FileAccess.open(output.path_join("headless-report.json"),FileAccess.WRITE)
	report.store_string(JSON.stringify({"checks":checks,"failures":failures},"\t"))
	print("SERBIAN ROSTER QA: %d checks, %d failures" % [checks,failures])
	get_tree().quit(1 if failures else 0)
