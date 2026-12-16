extends "res://tests/debug_campaign_parity_suite.gd"
const COMBAT = preload("res://macedonia_combat.gd")
const LEVELS := [5,10,15,20,25,30,35,40,45,50,56,61,66,71]
var results: Array = []
class BossFixture extends TraceFixture:
	# Rendering/display QA must never write the player's video preferences.
	func save_video_settings() -> void: pass
	func load_video_settings() -> void: pass

func traced(lv: int) -> TraceFixture:
	serial += 1
	var g := BossFixture.new()
	g.profile = ProjectSettings.globalize_path(output.path_join("profile-%d-%d" % [Time.get_ticks_usec(),serial]))
	DirAccess.make_dir_recursive_absolute(g.profile)
	g.font = ThemeDB.fallback_font
	g.reset_bindings()
	g.score_name_field = LineEdit.new()
	g.add_child(g.score_name_field)
	g.score_name_field.hide()
	g.state = "playing"
	g.level = lv
	g.city_blocks_completed = mini(10,int((lv-1)/5.0))
	g.city_route.assign([0,1,2,3,4,5,6,8,9,7].slice(0,mini(10,int((lv-1)/5)+1)))
	if lv >= 51: g.city_route.assign([0,1,2,3,4,5,6,8,9,7])
	if lv >= 52:
		g.nm_route.assign([0,1,2,3].slice(0,int((lv-52)/5)+1))
		g.nm_completed = int((lv-52)/5)
		g.nm_story_done = true
		g.nm_weapons_unlocked = true
		g.brimstone_unlocked = true
		g.brimstone_level = 1
		g.brimstone_charge = 50
	g.plasma_cannon_active = lv > 25
	g.damage_level = 6 if lv <= 25 else 0
	g.rate_level = 2
	add_child(g)
	return g

func encounter(number: int):
	var g := traced(number)
	g.W = 900.0
	g.H = 1200.0
	g.PLAYER_Y = 960.0
	g.player_x = 450.0
	g.start_level(true)
	expect(g.state == "boss_intro","Natural checkpoint introduction %d" % number)
	g.step(g.BOSS_INTRO_SECONDS+.01)
	expect(g.boss_active and g.state == "playing","Campaign boss launch %d" % number)
	return g

func geometry_tests() -> void:
	for number in LEVELS:
		var g = encounter(number)
		var p: Dictionary = g.BOSS_VISUALS.profile(g)
		var initial_hp: float = g.boss.hp
		var initial_shield: float = g.boss_shield_hp
		expect(is_equal_approx(initial_shield,initial_hp*.7),"Preserved shield HP %d" % number)
		for width in [720.0,900.0,1080.0]:
			g.W = width
			var body_width: float = float(p.width)*g.boss_visual_scale()
			expect(is_equal_approx(body_width/width,float(p.fraction)),"Silhouette proportion %d / %s" % [number,width])
			g.launch_boss()
			var size_before: float = g.boss_visual_scale()
			g.launch_boss()
			expect(is_equal_approx(size_before,g.boss_visual_scale()),"No cumulative spawn scaling %d" % number)
			g.boss.prev_pos = g.boss.pos
			var center: Vector2 = g.boss.pos
			var axes: Vector2 = g.boss_shield_axes()
			expect(g.boss_hit_fraction(center+Vector2(axes.x*.99,0),center+Vector2(axes.x*.99,0)) >= 0,"Shield visible boundary intercepts %d" % number)
			expect(g.boss_hit_fraction(center+Vector2(axes.x+5,0),center+Vector2(axes.x+5,0)) < 0,"No invisible outer shield hitbox %d" % number)
			g.boss_shield_hp = 0
			g.boss_shields = 0
			expect(g.boss_hit_fraction(center+Vector2(0,200),center-Vector2(0,200)) >= 0,"Swept hull hit %d" % number)
		g.W = 900
		g.launch_boss()
		for frame in range(1800):
			g.update_boss(1.0/60)
			var axes: Vector2 = g.boss_shield_axes()
			expect(g.boss.pos.x-axes.x >= 0 and g.boss.pos.x+axes.x <= g.W,"No horizontal boss clipping %d" % number)
			if g.in_macedonia():
				g.boss.hp = g.boss.max_hp*(.25 if frame >= 1200 else (.45 if frame >= 600 else 1.0))
		g.boss_shield_hp = 0
		g.boss_shields = 0
		g.boss.hp = g.boss.max_hp*.4
		for frame in range(120): g.update_boss(1.0/60)
		expect(g.boss_shield_hp == 0 and g.boss_shields == 0,"No shield regeneration %d" % number)
		results.append({"level":number,"city":g.city_name(),"raw_width":p.width,"new_width":900*float(p.fraction),"fraction":p.fraction,"hp":initial_hp,"shield_hp":initial_shield})
		g.free()

func wall_tests() -> void:
	for number in [25,50]:
		var g = encounter(number)
		for width in [720.0,900.0,1080.0]:
			g.W = width
			for player in [28.0,width*.5,width-28]:
				g.player_x = player
				g.radial_bullets.clear()
				if number == 25:
					g.begin_adriatic_storm()
					g.fire_adriatic_storm_pulse()
				else: g.fire_drowned_horizontal_wave()
				var shots: Array = g.radial_bullets
				expect(is_zero_approx(shots.front().pos.x) and is_equal_approx(shots.back().pos.x,width),"Wall covers BOTH edges %d / %s" % [number,width])
				var openings := 0
				var clear_width := 0.0
				for i in range(1,shots.size()):
					var gap: float = shots[i].pos.x-shots[i-1].pos.x
					if gap > 52:
						openings += 1
						clear_width = gap-52
						var center: float = (shots[i].pos.x+shots[i-1].pos.x)*.5
						var travel: float = absf(center-player)/g.BASE_SPEED
						var available: float = (g.STORM_WARNING_SECONDS if number == 25 else 0.0)+(g.PLAYER_Y-shots[i].pos.y)/shots[i].velocity.y
						expect(travel < available,"Safe gap reachable at base speed %d" % number)
					expect(gap <= (g.STORM_BULLET_SPACING if number == 25 else g.DROWNED_WAVE_SPACING)+.01 or gap > 52,"No accidental narrow seams")
				expect(openings == 1 and clear_width >= 26,"Exactly one usable safe gap %d" % number)
		g.free()
		g = encounter(number)
		g.boss_attack_index = 3 if number == 25 else 1
		g.boss_fire_clock = 0
		g.update_boss(0)
		var releases: Array = []
		var previous_count := 0
		for frame in range(600):
			g.update_boss(1.0/60)
			if g.radial_bullets.size() > previous_count: releases.append(frame/60.0)
			previous_count = g.radial_bullets.size()
		expect(releases.size() == 3,"Exactly three successive special waves %d" % number)
		if releases.size() >= 3:
			var interval: float = g.STORM_PULSE_INTERVAL if number == 25 else g.DROWNED_WAVE_INTERVAL
			for i in [1,2]: expect(absf(float(releases[i])-float(releases[i-1])-interval) <= .034,"Preserved special interval %d" % number)
		g.free()

func pattern_tests() -> void:
	for number in [56,61,66,71]:
		var g = encounter(number)
		var id: int = g.MACEDONIA.city(number,g.nm_route)
		for phase in range(1,4 if number == 71 else 3):
			g.boss_phase = phase
			for player in [28.0,450.0,872.0]:
				g.boss_warning_x = player
				var shots := COMBAT.pattern(g,id)
				for shot in shots:
					expect(shot.origin.x >= 0 and shot.origin.x <= g.W,"Special origin in arena %d phase%d" % [number,phase])
					expect(shot.origin.y < g.PLAYER_Y-100,"Special origin above player corridor")
				# Numerically follow the exact curved trajectories to the player's row.
				var impact_x: Array[float] = []
				for shot in shots:
					var pos: Vector2 = shot.origin
					var velocity: Vector2 = shot.velocity*g.REGULAR_ENEMY_PROJECTILE_SPEED_FACTOR
					for frame in range(1200):
						velocity = velocity.rotated(float(shot.get("curve",0))/120.0)
						pos += velocity/120.0
						if pos.x < -25 or pos.x > g.W+25 or pos.y < -25: break
						if pos.y >= g.PLAYER_Y:
							impact_x.append(pos.x)
							break
				var safe_samples := 0
				for x in range(28,873,4):
					var safe := true
					for impact in impact_x:
						if absf(x-impact) < 26: safe = false
					if safe: safe_samples += 1
				expect(safe_samples >= 20,"Numerical dodge openings remain %d phase%d" % [number,phase])
		g.free()

func weapon_lifecycle_tests() -> void:
	for number in [25,50,56,61,66,71]:
		var g = encounter(number)
		# Real F2 path, including waves, dialogue and pre-boss Shop.
		g.free()
		g = traced(1)
		debug_start(g,number,true)
		for frame in range(18000):
			if g.boss_active: break
			if g.state == "shop": press(g,KEY_ENTER)
			drive(g,frame)
		release_controls()
		expect(g.boss_active,"F2 naturally reaches encounter %d" % number)
		if not g.boss_active:
			g.free()
			continue
		g.W = 900
		g.H = 1200
		g.PLAYER_Y = 960
		for weapon in [0,1,2,3,4,5,6]:
			if number == 25 and weapon >= 3: continue # Preserve region unlock rules.
			if number == 50 and weapon >= 5: continue
			g.apply_debug_weapon(weapon)
			g.boss_shield_hp = g.boss_shield_max_hp
			g.boss_shields = 2
			var shield_before: float = g.boss_shield_hp
			g.player_bullets.clear()
			g.player_x = g.boss.pos.x
			g.PLAYER_Y = 960
			g.boss.prev_pos = g.boss.pos
			g.fire_clock = 0
			g.fire_weapon()
			for frame in range(240): g.update_bullets(1.0/120)
			expect(g.boss_shield_hp < shield_before,"Weapon hits resized boss %d / primary%d" % [number,weapon])
		g.PLAYER_Y = 960
		g.brimstone_unlocked = true
		g.brimstone_level = 1
		g.brimstone_charge = 50
		expect(g.activate_brimstone(),"BRIMSTONE activates %d" % number)
		g.apply_debug_weapon(2 if number == 25 else 4)
		g.player_x = g.boss.pos.x
		g.player_bullets.clear()
		var shield_before_enhancement: float = g.boss_shield_hp
		g.fire_weapon()
		expect(not g.player_bullets.is_empty() and g.player_bullets.all(func(shot):return shot.get("brimstone",false)),"BRIMSTONE enhanced real weapon snapshot %d" % number)
		for frame in range(240): g.update_bullets(1.0/120)
		expect(g.boss_shield_hp < shield_before_enhancement,"BRIMSTONE weapon hits boss %d" % number)
		g.ability_time = 0
		g.invulnerable = 0
		var lives_before: int = g.lives
		g.take_damage()
		expect(g.lives == lives_before-1 and g.boss_active and g.boss_shield_hp > 0,"Death preserves fight %d" % number)
		g.invulnerable = 0
		press(g,KEY_R)
		lives_before = g.lives
		g.radial_bullets.append({"pos":Vector2(g.player_x,g.PLAYER_Y-2),"velocity":Vector2(0,420)})
		g.update_bullets(1.0/120)
		expect(g.lives == lives_before and g.ability_time > 0,"Shield blocks active boss projectile %d" % number)
		var scenery_before: float = g.scenery_time
		g.update_scenery(.5)
		expect(g.scenery_time > scenery_before,"Background scroll during boss %d" % number)
		g.boss_shield_hp = 0
		g.boss_shields = 0
		g.boss.hp = 1
		var score_before: int = g.score
		g.apply_boss_weapon_damage({"boss_damage":10.0})
		g.step(.01)
		expect(g.boss.is_empty() and g.score >= score_before+2500 and g.state == "boss_rewards","Reward once %d" % number)
		expect(g.radial_bullets.is_empty() and g.enemy_bullets.is_empty() and g.player_bullets.is_empty(),"Reward projectile cleanup %d" % number)
		g.update_effects(5)
		expect(g.destruction_effects.is_empty(),"Death effect cleanup %d" % number)
		for frame in range(7200):
			if g.state != "boss_rewards": break
			g.step(1.0/60)
		expect(g.state != "boss_rewards" and not g.boss_active,"Natural reward departure %d state=%s" % [number,g.state])
		g.free()

func run() -> void:
	output = "res://build/boss-viewport-qa"
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(output))
	geometry_tests()
	wall_tests()
	pattern_tests()
	weapon_lifecycle_tests()
	var report := FileAccess.open(output.path_join("geometry-report.json"),FileAccess.WRITE)
	report.store_string(JSON.stringify({"checks":checks,"failures":failures,"bosses":results},"\t"))
	print("BOSS VIEWPORT QA: %d checks, %d failures" % [checks,failures])
	get_tree().quit(1 if failures else 0)
