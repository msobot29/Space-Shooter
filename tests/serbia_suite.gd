extends "res://tests/boss_viewport_suite.gd"
const SR = preload("res://serbia.gd")
var stage_records: Array = []

func serbia_game(lv: int = 72, order: Array = [0,1,2,3]):
	var g := traced(71)
	g.nm_completed = 4
	g.nm_route.assign([0,1,2,3])
	g.nm_story_done = true
	g.nm_weapons_unlocked = true
	g.level = lv
	g.sr_completed = 4 if lv == 100 else SR.slot(lv)
	g.sr_route.assign(order.slice(0,mini(4,g.sr_completed+1)))
	g.W = 900
	g.H = 1200
	g.PLAYER_Y = 960
	g.scale = Vector2.ONE*g.DESIGN_TO_GAME_SCALE
	g.reset_player_spawn_position()
	return g

func formation_check(g) -> void:
	var live: Array = g.enemies.filter(func(e):return not e.nm_waiting)
	expect(live.size() <= 16,"Bounded subgroup, all overflow tickets retained")
	for enemy in live:
		var slot: int = enemy.nm_formation_slot
		var box: AABB = g.SR_ART.enemy_mesh(enemy.kind).get_aabb()
		var t: Vector2 = enemy.target
		expect((slot >= 12) == (enemy.kind == 11),"Only Bastion occupies the front row")
		expect(t.x+box.position.x-10 >= 20 and t.x+box.end.x+10 <= g.W-20,"Complete silhouette inside arena")
		expect(t.y+box.end.y+110 < g.PLAYER_Y-30,"Dive and tank envelope clear of ship")
		for other in live:
			if is_same(enemy,other): continue
			var diff: Vector2 = (t-Vector2(other.target)).abs()
			expect(diff.x >= 120 or diff.y >= 150,"Formation silhouette spacing")

func formation_tests() -> void:
	for id in range(4):
		for stage in range(1,8):
			var order := [id]
			if id == 3: order = [0,1,2,3]
			var number := 93+stage-1 if id == 3 else 72+stage-1
			var g = serbia_game(number,order)
			g.start_level()
			expect(g.waves_spawned == 1 and g.enemies.size() == g.enemies_per_wave(),"Wave one count %d" % number)
			expect(g.enemies.all(func(e):return e.pos.y < 0),"Natural entry above viewport")
			g.update_enemies(2.8)
			formation_check(g)
			g.level_time = 5.01
			g.spawn_wave()
			expect(g.waves_spawned == 2 and g.enemies.size() == g.target_kills,"Two logical waves preserve density")
			var killed := 0
			for group in range(12):
				g.SR_COMBAT.admit(g)
				g.update_enemies(2.8)
				formation_check(g)
				for i in range(g.enemies.size()-1,-1,-1):
					if not g.enemies[i].nm_waiting:
						g.apply_enemy_weapon_damage(i,10000,6)
						killed += 1
				if g.enemies.is_empty(): break
			expect(g.enemies.is_empty() and killed == g.target_kills,"No tickets lost or extra waves")
			g.free()

func save_tests() -> void:
	for lv in range(72,101):
		var g = serbia_game(lv)
		g.start_level()
		g.save_campaign_checkpoint("playing") # Level 100 restarts the full finale.
		var cfg := ConfigFile.new()
		expect(cfg.load(g.campaign_save_path()) == OK,"Save written %d" % lv)
		var decoded: Dictionary = g.decode_campaign_save(cfg)
		expect(not decoded.is_empty(),"Serbian checkpoint accepted %d" % lv)
		g.continue_campaign()
		expect(g.level == lv and g.state == "playing","Continue exact level %d" % lv)
		if lv == 100:
			g.finish_run(true)
			expect(g.finale.phase == "siege" and g.city_mission() == 8 and not g.final_campaign_completed,"Ordinary win callback cannot skip the finale")
		if lv < 100:
			var before: PackedByteArray = FileAccess.get_file_as_bytes(g.campaign_save_path())
			debug_start(g,lv)
			g.step(.1)
			expect(FileAccess.get_file_as_bytes(g.campaign_save_path()) == before,"F2 never overwrites campaign %d" % lv)
			var info: Dictionary = g.get_debug_selector().entry(lv)
			expect(info.city == SR.CITIES[SR.city(lv,g.sr_route)],"F2 city identity")
		g.free()
	for invalid in [[0,0],[3],[0,3],[0,1,3],[0,1,2,3,4],["0"]]: expect(not SR.valid_route(invalid),"Reject malformed route")
	for checkpoint in ["sr_map","sr_city_shop","sr_travel","sr_shop","sr_boss"]:
		var g = serbia_game(78 if checkpoint == "sr_city_shop" else (72 if checkpoint == "sr_map" else (79 if checkpoint == "sr_travel" else 85)))
		if checkpoint == "sr_map":
			g.sr_route.clear()
			g.sr_completed = 0
		if checkpoint == "sr_city_shop":
			g.sr_completed = 1
			g.sr_route.assign([0])
		g.SR_FLOW.restore(g,checkpoint)
		g.save_campaign_checkpoint(checkpoint)
		g.continue_campaign()
		var states := {"sr_map":"sr_map","sr_city_shop":"shop","sr_travel":"sr_travel","sr_shop":"shop","sr_boss":"boss_intro"}
		expect(g.save_available and g.state == states[checkpoint],"Continue restores %s without duplicate Shop" % checkpoint)
		g.free()

func mechanics_tests() -> void:
	for id in range(3):
		var g = serbia_game(78,[id])
		g.start_level(true)
		g.step(g.BOSS_INTRO_SECONDS+.01)
		expect(g.boss.name == SR.BOSSES[id],"Miniboss follows city identity")
		for turn in range(3):
			g.boss_attack_index = turn
			g.boss_warning_x = g.player_x
			var shots: Array = g.SR_COMBAT.pattern(g)
			expect(shots.size() in [2,3,4,5,6],"Bounded distinct boss pattern")
			for shot in shots: expect(shot.origin.x >= 0 and shot.origin.x <= g.W and shot.origin.y < g.PLAYER_Y-150,"Boss origins stay above player corridor")
			g.boss_fire_clock = 0
			g.boss_warning_time = 0
			g.radial_bullets.clear()
			g.update_boss(.01)
			expect(g.boss_warning_time > 0 and g.radial_bullets.is_empty(),"Telegraph precedes damage")
			g.update_boss(.5)
			expect(g.radial_bullets.is_empty(),"Warning cannot fire early")
			g.update_boss(.8)
			expect(not g.radial_bullets.is_empty(),"Full salvo released after warning")
		g.boss_shield_hp = 0
		g.boss_shields = 0
		g.apply_boss_weapon_damage({"boss_damage":400.0})
		if id == 2: expect(not g.armor_fragments.is_empty() and not g.coral_armor_sparks.is_empty(),"Titan plates break into rotating debris and sparks")
		for weapon in range(7):
			g.apply_debug_weapon(weapon)
			g.player_x = g.boss.pos.x
			g.boss.prev_pos = g.boss.pos
			g.boss_shield_hp = g.boss_shield_max_hp
			g.boss_shields = 2
			g.player_bullets.clear()
			var hp: float = g.boss_shield_hp
			g.fire_weapon()
			for frame in range(300): g.update_bullets(1.0/120)
			expect(g.boss_shield_hp < hp,"Every primary hits %s: %d" % [SR.BOSSES[id],weapon])
		g.ability_time = 0
		g.ability_cooldown = 0
		g.invulnerable = 0
		press(g,KEY_R)
		var lives_before: int = g.lives
		g.radial_bullets.append({"pos":Vector2(g.player_x,g.PLAYER_Y),"velocity":Vector2.ZERO})
		g.update_bullets(.01)
		expect(g.lives == lives_before and g.ability_time > 0,"R shield protects during Serbian special")
		g.free()
	for weapon in range(7):
		var g = serbia_game(75) # Nis introduces Bastion in the later mixed stages.
		g.start_level()
		g.update_enemies(2.8)
		g.apply_debug_weapon(weapon)
		g.player_x = g.enemies.filter(func(e):return not e.nm_waiting and e.kind == 11)[0].pos.x
		var hp_before := 0.0
		for e in g.enemies: hp_before += float(e.hp)
		g.fire_weapon()
		for frame in range(300): g.update_bullets(1.0/120)
		var hp_after := 0.0
		for e in g.enemies: hp_after += float(e.hp)
		expect(hp_after < hp_before,"Primary weapon %d hits Serbian formation" % weapon)
		g.invulnerable = 0
		g.ability_time = 0
		g.lives = 3
		g.take_damage()
		expect(g.lives == 2 and g.COMBAT_PROGRESS.equipped_grade(g) == maxi(0,weapon-1),"Death downgrade %d" % weapon)
		g.brimstone_charge = 50
		expect(g.activate_brimstone(),"Kill-charge BRIMSTONE remains available")
		g.free()
	var dead = serbia_game(79)
	dead.start_level()
	dead.lives = 1
	dead.invulnerable = 0
	dead.take_damage()
	dead.step(.01)
	expect(dead.state == "gameover","Serbian last-life death enters real Game Over")
	dead.continue_campaign()
	expect(dead.level == 79 and dead.state == "playing" and dead.lives >= 3,"Continue resumes death checkpoint in same Serbian mission")
	dead.free()

func handoff_tests() -> void:
	var g := traced(71)
	g.nm_route.assign([0,1,2,3])
	g.nm_completed = 3
	g.start_level(true)
	g.step(g.BOSS_INTRO_SECONDS+.01)
	g.boss_shield_hp = 0
	g.boss_shields = 0
	g.boss.hp = 1
	g.apply_boss_weapon_damage({"boss_damage":10.0})
	g.step(.01)
	for frame in range(6000):
		if g.state == "sr_map": break
		g.step(1.0/60)
	expect(g.state == "sr_map" and g.level == 72 and g.nm_completed == 4,"Natural level 71 rewards hand off to Serbian map")
	expect(g.macedonia_white_orb_delivered and g.SR_FLOW.origin(g).is_equal_approx(g.GEOGRAPHY.hq_position()),"Third orb delivered before first Serbian flight from HQ")
	g.sr_route.clear()
	g.sr_completed = 0
	g.level = 71
	g.state = "nm_complete"
	g.save_campaign_checkpoint("nm_complete")
	var cfg := ConfigFile.new()
	cfg.load(g.campaign_save_path())
	cfg.erase_section_key("campaign","sr_route")
	cfg.erase_section_key("campaign","sr_completed")
	cfg.save(g.campaign_save_path())
	var bytes := FileAccess.get_file_as_bytes(g.campaign_save_path())
	g.continue_campaign()
	expect(g.state == "sr_map" and g.level == 72,"Pre-Serbia level 71 save migrates to selection")
	expect(FileAccess.get_file_as_bytes(g.campaign_save_path()) == bytes,"Legacy Continue does not rewrite save on load")
	var e := InputEventMouseButton.new()
	e.button_index = MOUSE_BUTTON_LEFT
	e.pressed = true
	e.position = g.get_global_transform()*Vector2(g.W*.5,700)
	expect(g.SR_FLOW.mouse_input(g,e) and g.state == "sr_travel" and g.sr_route == [0],"Mouse city selection respects gameplay transform")
	g.free()
	var scenery_game = serbia_game()
	scenery_game.start_level()
	scenery_game.update_scenery(3)
	var time_before: float = scenery_game.scenery_time
	scenery_game.complete_level()
	scenery_game.update_scenery(.25)
	expect(scenery_game.level == 73 and scenery_game.state == "intermission" and is_equal_approx(scenery_game.scenery_time,time_before+.25),"Intermission keeps Serbian scroll clock continuous")
	expect(scenery_game.sr_scenery_previous == Vector2i(0,1) and scenery_game.sr_scenery_blend > 0 and scenery_game.sr_scenery_blend < 1,"Scenery variation blends without an abrupt scroll restart")
	scenery_game.free()

func advance_block(g, end: int, real_weapons: bool = false) -> bool:
	var seen_bosses := {}
	for frame in range(60000):
		if g.boss_active and not g.boss.is_empty() and not seen_bosses.has(g.level):
			seen_bosses[g.level] = true
			expect(g.boss.name == SR.BOSSES[g.sr_route[SR.slot(g.level)]],"Dynamic boss identity at level %d" % g.level)
		if g.level == 100 and g.FINALE.active(g): return end == 99
		if g.state == "shop":
			if g.sr_city_shop: return g.level == end
			press(g,KEY_ENTER)
		if real_weapons:
			drive(g,frame)
		else:
			g.invulnerable = 1000
			g.step(.05)
			if g.state == "playing":
				for i in range(g.enemies.size()-1,-1,-1):
					if not g.enemies[i].nm_waiting and float(g.enemies[i].age) >= 2.8: g.apply_enemy_weapon_damage(i,1000,6)
				if g.boss_active and not g.boss.is_empty(): g.apply_boss_weapon_damage({"boss_damage":100.0})
		if frame%240 == 0 and g.level > end and not (end == 99 and g.level == 100): return false
	return false

func city_tests(id: int, real_weapons: bool = true) -> void:
	var g = serbia_game(93 if id == 3 else 72,[0,1,2,3] if id == 3 else [id])
	if id == 3:
		g.sr_route.assign([0,1,2])
		g.sr_completed = 3
	else:
		g.sr_route.clear()
		g.sr_completed = 0
	g.SR_FLOW.show_map(g)
	if id < 3: expect(not g.SR_FLOW.select_city(g,3),"Belgrade locked before liberation")
	expect(g.SR_FLOW.select_city(g,id),"Select city %s" % SR.CITIES[id])
	g.step(12)
	g.apply_debug_weapon(4)
	g.rate_level = 4
	g.extra_bullet_level = 4
	var scenery: float = g.scenery_time
	expect(advance_block(g,99 if id == 3 else 78,real_weapons),"Seven-level city block %s" % SR.CITIES[id])
	release_controls()
	expect((g.sr_completed == 4 and g.FINALE.active(g) if id == 3 else g.sr_completed == 1 and g.state == "shop") and g.drops.is_empty(),"Post-city transition waits for all rewards")
	expect(g.scenery_time > scenery,"Background never resets through seven levels")
	expect(g.sr_route == [0,1,2,3] and g.level == 100 if id == 3 else g.sr_route == [id] and g.level == 78,"Dynamic city completion slot")
	stage_records.append({"city":SR.CITIES[id],"level":g.level,"state":g.state,"real_weapons":real_weapons,"elapsed":g.elapsed})
	g.free()

func order_tests() -> void:
	for order in [[0,1,2],[0,2,1],[1,0,2],[1,2,0],[2,0,1],[2,1,0]]:
		var g = serbia_game()
		g.sr_route.clear()
		g.sr_completed = 0
		g.SR_FLOW.show_map(g)
		for block in range(3):
			expect(g.SR_FLOW.select_city(g,order[block]),"Free city order %s" % str(order))
			g.step(12)
			expect(g.level == 72+block*7,"Seven-level block start")
			expect(advance_block(g,78+block*7),"Normal level scheduling through miniboss block")
			expect(g.sr_completed == block+1,"One liberation credit")
			press(g,KEY_ENTER)
			expect(g.state == "sr_map","Exactly one post-city Shop returns to map")
		expect(g.SR_FLOW.select_city(g,3),"Belgrade unlocks after three cities")
		g.step(12)
		expect(g.level == 93 and g.state == "intermission" and g.waves_spawned == 0,"Belgrade travel reaches existing pre-wave intro")
		g.step(g.LEVEL_INTRO.DURATION)
		expect(g.level == 93 and g.waves_spawned == 1,"Belgrade entry")
		expect(advance_block(g,99),"Belgrade 93-99 reaches approved finale")
		expect(g.level == 100 and g.FINALE.active(g) and g.sr_completed == 4,"Level 100 natural entry")
		for frame in range(120): g.step(1.0/60)
		expect(g.level == 100 and g.finale.phase == "siege" and not g.final_campaign_completed,"No replay or premature victory")
		g.save_campaign_checkpoint("sr_reserved")
		g.continue_campaign()
		expect(g.level == 100 and g.finale.phase == "siege" and g.finale.siege_seconds == 0,"Legacy reserved checkpoint enters real finale on Continue")
		g.free()

func parity_tests() -> void:
	for lv in range(72,101):
		var normal = serbia_game(lv)
		var debug = serbia_game(71)
		normal.start_level()
		debug_start(debug,lv)
		expect(normal.state == debug.state and normal.level == debug.level and normal.sr_route == debug.sr_route,"F2 prerequisites and state %d" % lv)
		for frame in range(301):
			# Pair the shared gameplay RNG as well as input/time. Telegraph state
			# now records which support enemy was chosen to shoot.
			var paired_rng := randi()
			seed(paired_rng)
			normal.step(1.0/60)
			seed(paired_rng)
			debug.step(1.0/60)
		expect(normal.waves_spawned == debug.waves_spawned and normal.enemies == debug.enemies,"Identical normal/debug waves %d" % lv)
		expect(is_equal_approx(normal.PLAYER_Y,960),"Approved lower ship placement")
		normal.free()
		debug.free()

func run() -> void:
	output = "res://build/serbia-qa"
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(output))
	var city_filter := -1
	var flow_only := "--flow-only" in OS.get_cmdline_user_args()
	var orders_only := "--orders-only" in OS.get_cmdline_user_args()
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--city="): city_filter = int(arg.trim_prefix("--city="))
	if city_filter >= 0:
		city_tests(city_filter)
	elif flow_only:
		save_tests()
		handoff_tests()
	elif orders_only:
		order_tests()
	else:
		formation_tests()
		save_tests()
		mechanics_tests()
		handoff_tests()
		parity_tests()
		order_tests()
	var name := "orders-report.json" if orders_only else ("flow-report.json" if flow_only else ("city%d-report.json" % city_filter if city_filter >= 0 else "headless-report.json"))
	var file := FileAccess.open(output.path_join(name),FileAccess.WRITE)
	file.store_string(JSON.stringify({"checks":checks,"failures":failures,"city_runs":stage_records},"\t"))
	print("SERBIA QA: %d checks, %d failures" % [checks,failures])
	get_tree().quit(1 if failures else 0)
