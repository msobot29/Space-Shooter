extends SceneTree
const NM = preload("res://macedonia.gd")
const FLOW = preload("res://macedonia_flow.gd")
const GEO = preload("res://campaign_geography.gd")
class Fixture extends "res://main.gd":
	var profile := ""
	var test_hq := GEO.hq_position()
	func _ready() -> void: pass
	func campaign_save_path() -> String: return profile.path_join("campaign_save.cfg")
	func campaign_hq_position() -> Vector2: return test_hq
	func save_high_scores() -> void: pass
var checks := 0
var failures := 0
var serial := 0
var directory := ""
func expect(ok: bool, label: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		print("FAIL: ",label)
func game():
	serial += 1
	var g := Fixture.new()
	g.profile = directory.path_join(str(serial))
	DirAccess.make_dir_recursive_absolute(g.profile)
	g.reset_bindings()
	g.score_name_field = LineEdit.new()
	root.add_child(g.score_name_field)
	g.score_name_field.hide()
	g.city_route.assign([0,1,2,3,4,5,6,8,9,7])
	g.level = 51
	g.state = "brimstone_complete"
	g.survival_complete = true
	g.level_time = 600
	g.brimstone_unlocked = true
	g.brimstone_level = 1
	g.bosnia_white_orb_secured = true
	g.white_orb_collected = true
	g.collected_orb_mask = 15
	return g
func dispose(g) -> void:
	g.score_name_field.free()
	g.free()
func press(g,code: Key) -> void:
	var e := InputEventKey.new()
	e.keycode = code
	e.physical_keycode = code
	e.pressed = true
	g._unhandled_key_input(e)
func config(g) -> ConfigFile:
	var cfg := ConfigFile.new()
	expect(cfg.load(g.campaign_save_path()) == OK,"Isolated checkpoint written")
	return cfg
func unlock(g) -> void:
	g.nm_story_done = true
	g.nm_weapons_unlocked = true
func target(kind: int, hp: float, p: Vector2) -> Dictionary:
	return {"kind":kind,"hp":hp,"visual_armor_max_hp":hp,"armor_left":3,"pos":p,"prev_pos":p,"age":0.0,"start":p,"target":p,"side":1.0,"path":0,"delay":0.0}

func test_story() -> void:
	var g = game()
	g.scrap = 999
	g.damage_level = 6
	press(g,KEY_N)
	expect(g.state == "nm_return" and not g.nm_weapons_unlocked,"Post-BRIMSTONE continuation returns to HQ before rewards")
	g.take_damage()
	expect(g.lives == 3,"Return damage blocked")
	press(g,KEY_P)
	g._process(30)
	expect(g.nm_elapsed == 0,"P freezes return")
	press(g,KEY_ESCAPE)
	for t in [0.0,1.5,3.0,4.5]:
		var pose := FLOW.return_pose(t)
		var p: Vector2 = pose["route_position"]
		expect(p.is_finite() and p.distance_to(GEO.hq_position()) <= GEO.PODGORICA.distance_to(GEO.hq_position())+.001,"Podgorica return follows the Velebit route")
	expect(Vector2(FLOW.return_pose(0)["route_position"]).is_equal_approx(GEO.PODGORICA) and Vector2(FLOW.return_pose(6)["route_position"]).is_equal_approx(GEO.hq_position()),"Six-second return begins at Podgorica and ends at the shared HQ")
	g._process(6)
	expect(g.state == "nm_hq","Return precedes dialogue")
	for i in range(6):
		expect(g.hq_dialogue_index == i and g.current_hq_lines()[i] == NM.LINES[i] and g.current_hq_speakers()[i] == NM.SPEAKERS[i],"Exact ordered HQ dialogue")
		expect(not g.nm_weapons_unlocked,"No early weapon rewards")
		if i == 2:
			var restored = game()
			restored.profile = g.profile
			var before := FileAccess.get_file_as_bytes(g.campaign_save_path())
			restored.continue_campaign()
			expect(restored.state == "nm_hq" and restored.hq_dialogue_index == 2 and before == FileAccess.get_file_as_bytes(g.campaign_save_path()),"HQ Continue resumes current line without rewriting")
			dispose(restored)
		press(g,KEY_ENTER)
	expect(g.state == "nm_map" and g.nm_weapons_unlocked and g.level == 52,"Final HQ line unlocks both primaries, opens new map")
	expect(g.damage_level == 6 and g.scrap == 999 and g.white_orb_collected and g.bosnia_white_orb_secured,"Story preserves weapons, Scrap and orb flags")
	var before := FileAccess.get_file_as_bytes(g.campaign_save_path())
	FLOW.advance_hq(g)
	expect(before == FileAccess.get_file_as_bytes(g.campaign_save_path()),"Repeated completion gives no reward twice")
	g.test_hq = Vector2.INF # Defensive invalid-provider test, not production geography.
	expect(not FLOW.select_city(g,0) and g.nm_route.is_empty() and g.state == "nm_map","Invalid HQ provider cannot corrupt progression")
	g.test_hq = GEO.hq_position()
	g.lives = 1
	press(g,KEY_R)
	expect(g.state == "nm_map" and g.level == 52,"North Macedonia map cannot replay a successful Level 51")
	# Independent combat fixture; there is no longer a story replay shortcut.
	g.lives = 3
	g.start_podgorica()
	press(g,KEY_8)
	expect(g.state == "playing" and g.level == 51 and g.nm_weapon == 1 and g.lives == 3,"Earned weapons remain usable in a separate Podgorica combat fixture")
	dispose(g)

func test_geography_travel() -> void:
	var country := {}
	for entry in NM.MAP.COUNTRIES:
		if entry["name"] == "North Macedonia": country = entry
	expect(not country.is_empty(),"Full licensed Macedonia boundary present")
	for id in range(4):
		var p := GEO.project(NM.LON_LAT[id])
		expect(GEO.unproject(p).distance_to(NM.LON_LAT[id]) < 0.00001,"Shared EQC round trip")
		var inside := false
		for ring in country["rings"]:
			if Geometry2D.is_point_in_polygon(NM.LON_LAT[id],PackedVector2Array(ring["lon_lat"])): inside = not inside
		expect(inside,"City within verified country: "+NM.CITIES[id])
		for other in range(id):
			var delta := p-GEO.project(NM.LON_LAT[other])
			var ll: Vector2 = NM.LON_LAT[id]-NM.LON_LAT[other]
			expect(signf(delta.x)==signf(ll.x) and signf(delta.y)==-signf(ll.y),"Every city pair preserves geographic direction")
	for id in range(3):
		var g = game()
		unlock(g)
		g.test_hq = GEO.hq_position()
		FLOW.show_map(g)
		expect(FLOW.select_city(g,id),"Travel supports every unlocked first destination")
		expect(not g.fire_weapon(),"Travel firing blocked")
		g.spawn_wave()
		g.take_damage()
		expect(g.enemies.is_empty() and g.lives == 3,"Travel spawns and player damage blocked")
		g._process(3)
		press(g,KEY_P)
		g._process(50)
		expect(g.nm_elapsed == 3,"Travel pauses")
		press(g,KEY_ESCAPE)
		g._process(5.999)
		expect(g.state == "nm_travel" and g.enemies.is_empty(),"Map travel combat-free")
		g._process(3.001)
		expect(g.state == "playing" and g.level_time == 0 and g.nm_route == [id] and g.enemies.size() > 0,"Only complete 3+6+3 arrival starts selected city")
		expect(not g.decode_campaign_save(config(g)).is_empty(),"Arrival checkpoint valid")
		dispose(g)

func clear_wave(g) -> void:
	for i in range(g.enemies.size()-1,-1,-1): g.apply_enemy_weapon_damage(i,10000,3)
	g.drops.clear()
func finish_mission(g, city: int) -> void:
	if g.state == "shop" and g.nm_shop_mode == "level":
		expect(city == 3,"Only Skopje has per-level preparation")
		press(g,KEY_ENTER)
	if g.state not in ["pre_boss_shop_wait","boss_intro"]:
		clear_wave(g)
		g.level_time = g.WAVE_DELAY
		g._process(0)
		clear_wave(g)
		g._process(0)
	if g.state == "pre_boss_shop_wait":
		g.drops.clear()
		g._process(g.PRE_BOSS_SHOP_DELAY_SECONDS)
	if g.state == "shop" and g.pre_boss_shop:
		expect(city != 3,"Skopje pre-level shop already satisfies boss preparation")
		press(g,KEY_ENTER)
	if g.state == "boss_intro":
		g._process(g.BOSS_INTRO_SECONDS)
		expect(g.boss_active and g.boss["city"] == city and g.boss["name"] == NM.BOSSES[city],"Boss identity follows selected city")
		g.boss_shields = 0
		g.boss_shield_hp = 0
		g.boss["hp"] = 1.0
		g.player_bullets.clear()
		g.fire_weapon()
		g.player_bullets[0]["pos"] = Vector2(g.boss["pos"])+Vector2(0,130)
		g.player_bullets[0]["velocity"] = Vector2(0,-1000)
		g.update_bullets(.2)
		expect(g.boss.is_empty(),"Real bullet defeats boss")
		var white_orbs: Array = g.drops.filter(func(d):return d.get("kind","") == "white_orb")
		expect(white_orbs.size() == (1 if city == 3 else 0),"Only level 71 Guardian awards third white orb")
		g._process(0)
		g.drops.clear()
		g._process(g.BOSS_REWARD_SECONDS)
		if g.state == "nm_orb_return": g._process(g.ORB_PROGRESS.DELIVERY_SECONDS)
		if g.state == "shop" and g.nm_shop_mode == "map":
			expect(city != 3,"Post-miniboss shop only before city continuation")
			press(g,KEY_ENTER)
	if g.state == "intermission": g._process(g.LEVEL_TRANSITION_SECONDS+g.LEVEL_TITLE_SECONDS)

func test_orders() -> void:
	for order in [[0,1,2],[0,2,1],[1,0,2],[1,2,0],[2,0,1],[2,1,0]]:
		var g = game()
		unlock(g)
		g.test_hq = GEO.hq_position()
		g.damage_level = 6
		g.extra_bullet_level = 8
		FLOW.show_map(g)
		var full: Array = order.duplicate()
		full.append(3)
		for block in range(4):
			expect(g.state == "nm_map" and g.level == 52+block*5 and g.nm_completed == block,"Sequential city block numbering")
			if block < 3: expect(not FLOW.select_city(g,3),"Skopje locked before three liberations")
			if block > 0: expect(FLOW.origin(g).is_equal_approx(GEO.project(NM.LON_LAT[order[block-1]])),"Later flight starts at last liberated city")
			expect(FLOW.select_city(g,full[block]),"Chosen next city available")
			g._process(12)
			for mission in range(5):
				expect(g.level == 52+block*5+mission and g.city_name() == NM.CITIES[full[block]] and g.city_mission() == mission+1,"All 20 sequential levels match order")
				expect(not g.decode_campaign_save(config(g)).is_empty(),"Every mission checkpoint valid")
				finish_mission(g,full[block])
			expect(g.nm_completed == block+1,"One city completion per boss")
		expect(g.state == "sr_map" and g.level == 72 and g.nm_route == full and g.city_route.size() == 10,"All orders reach final Guardian 71 preserving old IDs")
		var before := FileAccess.get_file_as_bytes(g.campaign_save_path())
		g.complete_level()
		expect(before == FileAccess.get_file_as_bytes(g.campaign_save_path()),"No duplicate final completion")
		var restored = game()
		restored.profile = g.profile
		restored.continue_campaign()
		expect(restored.state == "sr_map" and restored.level == 72 and restored.nm_completed == 4 and restored.nm_route == full,"All six final saves reload")
		dispose(restored)
		dispose(g)

func test_weapons_death_corruption() -> void:
	var g = game()
	unlock(g)
	g.test_hq = GEO.hq_position()
	FLOW.show_map(g)
	FLOW.select_city(g,1)
	g._process(12)
	var text := config(g).encode_to_text()
	for bad in [{"level":67},{"nm_route":[3]},{"nm_route":[0,0]},{"nm_completed":3},{"nm_story_done":false},{"nm_weapon":3},{"level":72}]:
		var cfg := ConfigFile.new()
		cfg.parse(text)
		for key in bad: cfg.set_value("campaign",key,bad[key])
		expect(g.decode_campaign_save(cfg).is_empty(),"Corruption cannot bypass capital/progression/unlock gate")
	g.lives = 1
	g.invulnerable = 0
	g.take_damage()
	g._process(0)
	expect(g.state == "gameover" and g.level == 52,"Death retains selected NM level")
	g.continue_campaign()
	expect(g.state == "playing" and g.level == 52 and g.city_name() == "BITOLA" and g.lives == 3,"Continue retries NM without HQ/Croatia")
	for weapon in [1,2]:
		g.nm_weapon = weapon
		g.player_bullets.clear()
		g.enemies.assign([target(0,100,Vector2(360,340)),target(1,100,Vector2(390,340)),target(3,100,Vector2(330,340))])
		g.brimstone_charge = 50
		g.activate_brimstone()
		g.fire_weapon()
		g.player_bullets[0]["pos"] = Vector2(360,410)
		g.player_bullets[0]["velocity"] = Vector2(0,-600)
		g.update_bullets(.12)
		if weapon == 1:
			expect(g.enemies[0]["hp"] == 82.5 and g.enemies[1]["hp"] == 82.5 and g.enemies[2]["hp"] == 82.5,"Tesla multi-target x1.75 once")
			expect(g.enemies[1].get("tesla_slow",0) == 1.2,"Armored unit gets bounded 25 percent slowdown")
			g.update_bullets(.01)
			expect(g.enemies[0]["hp"] == 82.5,"One ring cannot hit same target twice")
		else:
			expect(g.player_bullets.size() == 2 and g.player_bullets[0]["secondary"] and is_equal_approx(g.player_bullets[0]["damage"],5.6),"Prism splits twice at 40 percent base damage")
			for index in range(g.player_bullets.size()):
				g.player_bullets[index]["pos"] = Vector2(390 if index == 0 else 330,400)
				g.player_bullets[index]["velocity"] = Vector2(0,-600)
			g.update_bullets(.12)
			expect(g.player_bullets.is_empty(),"Secondaries never recursively split")
			expect(g.enemies[0]["hp"] == 75.5 and is_equal_approx(g.enemies[1]["hp"],90.2) and is_equal_approx(g.enemies[2]["hp"],90.2),"No target damaged twice per Prism volley; both secondaries x1.75 once")
		g.reset_brimstone_skill()
	for weapon in [1,2]:
		for extra in range(9):
			g.nm_weapon = weapon
			g.extra_bullet_level = extra
			g.player_bullets.clear()
			for n in range(5+extra): expect(g.fire_weapon(),"Each new primary occupies real projectile slot")
			expect(not g.fire_weapon() and g.player_bullets.size() == 5+extra,"Extra Bullets cap preserved")
	expect(g.COMBAT_PROGRESS.REQUIRED == 50 and g.BRIMSTONE_MULTIPLIER == 1.75,"Charge requirement updated; existing damage balance unchanged")
	dispose(g)

func _initialize() -> void:
	directory = ProjectSettings.globalize_path("res://build/north-macedonia-qa/profiles-%d" % Time.get_ticks_usec())
	call_deferred("run_tests")
func test_ai_and_damage() -> void:
	var g = game()
	unlock(g)
	g.debug_run = true
	g.state = "playing"
	g.level = 52
	g.nm_route.assign([0])
	for kind in range(6,10):
		var e := target(kind,100,Vector2(360,300))
		NM.move_enemy(e,3)
		var before: Vector2 = e["pos"]
		NM.move_enemy(e,.3)
		expect(Vector2(e["pos"]).distance_to(before)>0,"Each new class has continuous movement")
		g.radial_bullets.clear()
		g.MAC_COMBAT.fire_enemy(g,Vector2(360,300),kind)
		expect(g.radial_bullets.size() == [2,2,3,1][kind-6],"Own attack pattern for each new enemy")
	for weapon in [1,2]:
		for kind in range(6,10):
			g.reset_brimstone_skill()
			g.brimstone_charge = 50
			g.activate_brimstone()
			g.nm_weapon = weapon
			g.player_bullets.clear()
			g.enemies.assign([target(kind,100,Vector2(360,340))])
			g.fire_weapon()
			g.player_bullets[0]["pos"] = Vector2(360,410)
			g.player_bullets[0]["velocity"] = Vector2(0,-600)
			g.update_bullets(.12)
			expect(g.enemies[0]["hp"] == 100-(10 if weapon == 1 else 14)*1.75,"New weapons and BRIMSTONE against every new class")
		g.reset_brimstone_skill()
		g.brimstone_charge = 50
		g.activate_brimstone()
		g.nm_weapon = weapon
		g.player_bullets.clear()
		g.enemies.assign([target(6,1,Vector2(360,340)),target(6,1,Vector2(410,340)),target(6,100,Vector2(480,340))])
		g.fire_weapon()
		g.player_bullets[0]["pos"] = Vector2(360,410)
		g.player_bullets[0]["velocity"] = Vector2(0,-600)
		g.update_bullets(.12)
		expect(g.enemies.size() == 1 and g.enemies[0]["hp"] == 100,"New primary direct kill triggers existing nonrecursive fire explosion")
	for id in range(4):
		g.level = 71 if id == 3 else 56
		g.nm_route.assign([0,1,2,3] if id == 3 else [id])
		g.nm_completed = 3 if id == 3 else 0
		g.launch_boss()
		g.invulnerable = 10000
		g.radial_bullets.clear()
		g.enemy_bullets.clear()
		g.player_bullets.clear()
		var warnings := 0
		var peak := 0
		for frame in range(2400):
			g.level_time += 1.0/60
			g.update_boss(1.0/60)
			if g.boss_warning_time > 0: warnings += 1
			peak = maxi(peak,g.radial_bullets.size()+g.enemy_bullets.size())
			g.update_bullets(1.0/60)
		expect(warnings > 0 and peak > 0 and peak <= 24,"All four bosses telegraph attacks within projectile budget")
		for weapon in [1,2]:
			g.reset_brimstone_skill()
			g.brimstone_charge = 50
			g.activate_brimstone()
			g.nm_weapon = weapon
			g.player_bullets.clear()
			g.boss_shields = 2
			g.boss_shield_hp = 1000
			g.fire_weapon()
			g.player_bullets[0]["pos"] = Vector2(g.boss["pos"])+Vector2(0,130)
			g.player_bullets[0]["velocity"] = Vector2(0,-1000)
			g.update_bullets(.2)
			expect(g.boss_shield_hp == 1000-(10 if weapon == 1 else 14)*1.75,"New weapons multiply boss shield damage once")
			if weapon == 2:
				for bullet in g.player_bullets:
					bullet["pos"] = Vector2(g.boss["pos"])+Vector2(0,130)
					bullet["velocity"] = Vector2(0,-1000)
				g.update_bullets(.2)
				expect(g.boss_shield_hp == 975.5,"Prism cannot duplicate boss damage within volley")
	dispose(g)
func test_rate_capacity_and_selection_save() -> void:
	var g = game()
	unlock(g)
	g.level = 52
	g.state = "playing"
	g.nm_route.assign([0])
	for key in [KEY_8,KEY_9,KEY_0]:
		press(g,key)
		var restored = game()
		restored.profile = g.profile
		restored.continue_campaign()
		expect(restored.nm_weapon == (1 if key == KEY_8 else (2 if key == KEY_9 else 0)),"Selection hotkeys persist across Continue")
		dispose(restored)
	for weapon in [1,2]:
		g.nm_weapon = weapon
		press(g,KEY_F4)
		expect(g.debug_weapon_menu and g.debug_weapon_selection == weapon+4,"F4 highlights the actual selected experimental primary")
		press(g,KEY_F4)
	g.nm_weapon = 0
	var before := FileAccess.get_file_as_bytes(g.campaign_save_path())
	g.save_campaign_checkpoint("nm_unrecognized")
	expect(before == FileAccess.get_file_as_bytes(g.campaign_save_path()),"Unknown NM checkpoint cannot overwrite a valid campaign")
	g.lives = 0
	press(g,KEY_8)
	expect(g.nm_weapon == 0 and before == FileAccess.get_file_as_bytes(g.campaign_save_path()),"Pending death cannot write invalid save through weapon hotkey")
	g.lives = 3
	for weapon in [1,2]:
		g.nm_weapon = weapon
		for previous_plasma in [false,true]:
			g.plasma_cannon_active = previous_plasma
			for rate in range(5):
				g.rate_level = rate
				g.player_bullets.clear()
				g.fire_clock = 0
				g.fire_held = false
				var click := InputEventMouseButton.new()
				click.button_index = MOUSE_BUTTON_LEFT
				click.pressed = true
				Input.parse_input_event(click)
				Input.flush_buffered_events()
				g.update_player(0)
				expect(is_equal_approx(g.fire_clock,maxf(.12,.34-rate*.05)),"New primary uses current ROF, independent of previous Plasma")
				click = InputEventMouseButton.new()
				click.button_index = MOUSE_BUTTON_LEFT
				Input.parse_input_event(click)
				Input.flush_buffered_events()
	for extra in range(9):
		g.nm_weapon = 2
		g.extra_bullet_level = extra
		g.boss_active = false
		g.player_bullets.clear()
		g.enemies.assign([target(0,1000,Vector2(360,340))])
		for n in range(5+extra): g.fire_weapon()
		g.player_bullets[0]["pos"] = Vector2(360,410)
		g.player_bullets[0]["velocity"] = Vector2(0,-600)
		g.update_bullets(.12)
		expect(g.player_bullets.size() <= 5+extra,"Prism children obey occupied Extra Bullets capacity")
	dispose(g)
func run_tests() -> void:
	test_story()
	test_geography_travel()
	test_orders()
	test_weapons_death_corruption()
	test_ai_and_damage()
	test_rate_capacity_and_selection_save()
	for weapon in [1,2]:
		var g = game()
		unlock(g)
		g.nm_weapon = weapon
		g.start_podgorica()
		g.invulnerable = 0
		g.level_time = 50
		g.lives = 1
		g.take_damage()
		g._process(0)
		press(g,KEY_R)
		var expected_grade: int = weapon+3
		expect(g.is_survival_retry_shop() and g.COMBAT_PROGRESS.equipped_grade(g) == expected_grade and g.scrap == 500,"Retry retains exactly one-grade experimental death downgrade")
		g.scrap = 1000
		g.buy_upgrade(3)
		expect(g.COMBAT_PROGRESS.equipped_grade(g) == expected_grade and g.scrap == 1000,"Retry Double purchase preserves stronger downgraded primary")
		dispose(g)
	print("MACEDONIA QA: ",checks," checks, ",failures," failures")
	quit(1 if failures else 0)
