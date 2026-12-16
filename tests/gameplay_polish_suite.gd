extends Node
class Fixture extends "res://main.gd":
	var profile := ""
	func _ready() -> void: pass
	func _process(_delta: float) -> void: pass
	func step(delta: float) -> void: super._process(delta)
	func key_down(action: int) -> bool:
		# Headless DisplayServer cannot map physical scancodes; retain real Input
		# events and the configured bindings, using their logical equivalents there.
		return Input.is_key_pressed(bindings[action]) if DisplayServer.get_name() == "headless" else super.key_down(action)
	func campaign_save_path() -> String: return profile.path_join("campaign_save.cfg")
	func controls_save_path() -> String: return profile.path_join("controls.cfg")
	func save_high_scores() -> void: pass
var checks := 0
var failures := 0
var serial := 0
var visual := false
var output := "res://build/gameplay-polish-qa"
var performance: Array = []
func expect(ok: bool, label: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		print("FAIL: ",label)
func game(lv: int = 53) -> Fixture:
	serial += 1
	var g := Fixture.new()
	g.profile = ProjectSettings.globalize_path(output.path_join("profile-%d-%d" % [Time.get_ticks_usec(),serial]))
	DirAccess.make_dir_recursive_absolute(g.profile)
	g.font = ThemeDB.fallback_font
	g.reset_bindings()
	g.score_name_field = LineEdit.new()
	g.add_child(g.score_name_field)
	g.score_name_field.hide()
	g.level = lv
	g.state = "playing"
	# Match the runtime design transform and arena bounds in rendered fixtures.
	g.scale = Vector2.ONE * g.DESIGN_TO_GAME_SCALE
	var route := [3,1,0,2,4,9,8,6,5,7]
	g.city_route.assign(route.slice(0,mini(10,int((lv-1)/5)+1)))
	if lv >= 52:
		g.nm_completed = int((lv-52)/5)
		g.nm_route.assign([0,1,2,3].slice(0,g.nm_completed+1))
		g.nm_story_done = true
		g.nm_weapons_unlocked = true
		g.brimstone_unlocked = true
		g.brimstone_level = 1
	add_child(g)
	g.sync_playfield_width()
	return g
func press(g, key: Key) -> void:
	var e := InputEventKey.new()
	e.keycode = key
	e.pressed = true
	g._unhandled_key_input(e)
func hold(key: Key, on: bool) -> void:
	var e := InputEventKey.new()
	e.keycode = key
	e.physical_keycode = key
	e.pressed = on
	Input.parse_input_event(e)
	Input.flush_buffered_events()
func capture(g, name: String) -> void:
	if not visual: return
	g.queue_redraw()
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(output.path_join(name+".png"))
func target(kind: int, hp: float, pos: Vector2) -> Dictionary:
	return {"kind":kind,"hp":hp,"visual_armor_max_hp":hp,"armor_left":3,"pos":pos,"prev_pos":pos,
		"start":pos,"target":pos,"age":4.0,"delay":0.0,"path":0,"side":1.0,"offset":0.0}
func background_tests() -> void:
	var scenery = preload("res://macedonia_scenery.gd")
	expect(is_equal_approx(scenery.street_half_width(0),scenery.street_half_width(1440)),"Bitola street joins at tile edges")
	expect(is_equal_approx(scenery.river_shift(0),scenery.river_shift(1440)),"Vardar river joins at tile edges")
	for lv in range(1,72):
		var g := game(lv)
		for phase in ["playing","intermission","boss_intro","boss_rewards","pre_boss_shop_wait","shop_arrival","shop"]:
			g.state = phase
			var before: float = g.scenery_time
			g.update_scenery(.25)
			expect(is_equal_approx(g.scenery_time,before+.25),"World scroll in level %d / %s" % [lv,phase])
		g.game_paused = true
		var before: float = g.scenery_time
		g.update_scenery(20)
		expect(g.scenery_time == before,"Real pause freezes all scenery level %d" % lv)
		g.free()
	var g := game(53)
	g.god_mode = true
	g.start_level()
	g.scenery_time = 100.0
	g.step(.1)
	g.complete_level()
	expect(g.level == 54 and g.state == "intermission","Reproduce Ohrid 53 to 54 title")
	var time: float = g.scenery_time
	g.step(.5)
	expect(is_equal_approx(g.scenery_time,time+.5),"Ohrid continues through title instead of freezing")
	for layer in range(3):
		var a: float = g.MACEDONIA.SCENERY.layer_offset(time,layer)
		var b: float = g.MACEDONIA.SCENERY.layer_offset(time+.5,layer)
		expect(is_equal_approx(fposmod(b-a,1440),[2.0,7.0,18.0][layer]),"Synchronized parallax layer %d" % layer)
	time = g.scenery_time
	var duration: float = g.level_transition_time
	g.step(duration)
	expect(g.level == 54 and g.state == "playing" and g.level_time == 0 and is_equal_approx(g.scenery_time,time+duration),"Starting next mission does not reset visual phase")
	g.free()
func shop_tests() -> void:
	var pending := game(68)
	pending.drops.append({"kind":"scrap","pos":Vector2(40,100),"fall_speed":0.0,"value":1})
	pending.start_level()
	pending.step(9)
	expect(pending.state == "pre_boss_shop_wait" and pending.enemies.is_empty(),"Skopje preparation does not interrupt leftover rewards")
	pending.drops.clear()
	pending.step(pending.PRE_BOSS_SHOP_DELAY_SECONDS)
	expect(pending.state == "shop" and pending.nm_shop_mode == "level","Existing four clear seconds lead to exactly one level shop")
	press(pending,KEY_ENTER)
	expect(pending.state == "playing" and pending.level == 68,"Reward wait does not mistake regular Skopje mission for boss")
	pending.free()
	for lv in range(67,72):
		var g := game(lv)
		g.start_level()
		expect(g.state == "shop" and g.nm_shop_mode == "level" and g.enemies.is_empty() and g.boss.is_empty(),"Shop before Skopje %d with zero enemies/boss" % lv)
		g.start_level()
		expect(g.state == "shop" and g.waves_spawned == 0,"Duplicate shop request does not initialize level")
		g.scrap = 10000
		g.buy_upgrade(1)
		var cfg := ConfigFile.new()
		cfg.load(g.campaign_save_path())
		expect(cfg.get_value("campaign","checkpoint") == "nm_level_shop" and not g.decode_campaign_save(cfg).is_empty(),"Purchases preserve valid level-shop checkpoint")
		var loaded := game(lv)
		loaded.profile = g.profile
		loaded.continue_campaign()
		expect(loaded.state == "shop" and loaded.nm_shop_mode == "level" and loaded.enemies.is_empty(),"Continue restores exact Skopje shop")
		press(loaded,KEY_ENTER)
		expect(loaded.level == lv and loaded.state == ("boss_intro" if lv == 71 else "playing"),"Shop starts that specific mission normally")
		press(loaded,KEY_ENTER)
		loaded.step(.01)
		expect(loaded.state != "shop","No shop immediately after closing")
		var resumed := game(lv)
		resumed.profile = loaded.profile
		resumed.continue_campaign()
		expect(resumed.state != "shop" and resumed.level == lv,"Playing/boss checkpoint does not repeat pre-level shop")
		resumed.free()
		loaded.free()
		g.free()
	for lv in [5,10,15,20,30,35,40,45,56,61,66]:
		var g := game(lv)
		g.god_mode = true
		g.state = "boss_rewards"
		g.boss_reward_time = 8
		g.drops.append({"kind":"scrap","pos":Vector2(40,100),"fall_speed":0.0,"value":1})
		g.step(9)
		expect(g.state == "boss_rewards" and g.drops.size() == 1,"Falling rewards block post-miniboss shop %d" % lv)
		g.drops.clear()
		g.step(0)
		if lv < 51:
			expect(g.state == "shop_arrival" and g.departure_destination == "shop","Classic miniboss departs to shop after rewards")
			g.step(g.SHOP_ARRIVAL_SECONDS)
		else: expect(g.nm_completed == int((lv-52)/5)+1 and g.nm_shop_mode == "map","NM liberation credits once before city shop")
		expect(g.state == "shop","Post-miniboss Shop %d" % lv)
		g.complete_level()
		expect(g.state == "shop","Duplicate completion cannot duplicate shop/liberation")
		var cfg := ConfigFile.new()
		cfg.load(g.campaign_save_path())
		expect(not g.decode_campaign_save(cfg).is_empty(),"Post-miniboss shop save remains valid %d" % lv)
		press(g,KEY_ENTER)
		expect(g.state == ("nm_map" if lv >= 52 else "city_select"),"Shop continues correct flexible city map")
		g.free()
func weapon_tests() -> void:
	for fps in [30,60,144,240]:
		var g := game(53)
		g.plasma_cannon_active = true
		g.enemies.assign([target(6,100,Vector2(360,300)),target(7,100,Vector2(360,500))])
		g.fire_weapon()
		expect(is_equal_approx(-g.player_bullets[0].velocity.y,4059.0),"Plasma travels at 3x old speed")
		for frame in range(fps): g.update_bullets(1.0/fps)
		expect(is_equal_approx(g.enemies[1].hp,78.4) and g.enemies[0].hp == 100 and g.player_bullets.is_empty(),"Swept Plasma hits nearest target once at %d FPS" % fps)
		g.enemies.assign([target(6,100,Vector2(360,10))])
		g.fire_weapon()
		g.update_bullets(.3)
		expect(is_equal_approx(g.enemies[0].hp,78.4),"Full-screen Plasma segment collides before offscreen removal")
		g.free()
	for key in [KEY_SPACE,KEY_F5]:
		for rate in [0,4]:
			var g := game(26)
			g.bindings[2] = key
			g.arc_lightning_owned = true
			g.rate_level = rate
			g.extra_bullet_level = 8
			hold(key,true)
			expect(g.key_down(2),"Real physical/remapped FIRE input is held")
			for frame in range(121): g.update_player(1.0/60)
			var count: int = g.player_bullets.size()
			expect(count >= (4 if rate == 0 else 8) and count <= (5 if rate == 0 else 10),"Arc repeats at bounded ROF while held")
			hold(key,false)
			for frame in range(60): g.update_player(1.0/60)
			expect(g.player_bullets.size() == count,"Release schedules no extra Arc attacks")
			hold(key,true)
			g.game_paused = true
			g.update_player(1)
			expect(g.player_bullets.size() == count,"Pause cannot schedule Arc")
			g.game_paused = false
			g.lives = 0
			g.update_player(1)
			expect(g.player_bullets.size() == count,"Death cannot schedule Arc")
			hold(key,false)
			g.free()
func armor_tests() -> void:
	var g := game(53)
	g.enemies.assign([target(7,32,Vector2(360,350))])
	g.apply_enemy_weapon_damage(0,10,1)
	expect(g.enemies[0].hp == 22 and g.armor_fragments.is_empty(),"Sentinel HP unchanged before first break")
	g.apply_enemy_weapon_damage(0,1,1)
	expect(g.enemies[0].hp == 21 and g.armor_fragments.size() == 2 and g.armor_fragments.all(func(f): return f.get("sentinel_shell",false)),"First visible stage detaches two bronze plates")
	g.apply_enemy_weapon_damage(0,1,1)
	expect(g.armor_fragments.size() == 2,"Repeated hits inside same stage do not duplicate debris")
	g.apply_enemy_weapon_damage(0,10,1)
	expect(g.armor_fragments.size() == 4 and g.enemies[0].hp == 10 and g.MACEDONIA.sentinel_plates(10,32) == 2,"Second stage exposes core and detaches next pair")
	g.apply_enemy_weapon_damage(0,10,1)
	expect(g.enemies.is_empty() and g.kills == 1 and g.armor_fragments.size() == 6 and g.destruction_effects.size() == 1,"Final pair plus full death explosion, exactly one kill")
	g.update_effects(2)
	expect(g.armor_fragments.is_empty() and g.coral_armor_sparks.is_empty() and g.coral_energy_flashes.is_empty(),"No persistent armor artifacts")
	g.free()
func visuals() -> void:
	if not visual: return
	for size in [Vector2i(1280,720),Vector2i(1920,1080),Vector2i(720,1280)]:
		get_window().size = size
		await get_tree().process_frame
		var suffix := "%dx%d" % [size.x,size.y]
		var g := game(53)
		g.start_level()
		g.scenery_time = 110
		g.step(.01)
		g.complete_level()
		g.step(g.LEVEL_TRANSITION_SECONDS+.01) # Capture the actual title interval.
		await capture(g,"ohrid-title-a-"+suffix)
		g.step(.5)
		await capture(g,"ohrid-title-b-"+suffix)
		g.free()
		g = game(53)
		g.plasma_cannon_active = true
		g.fire_weapon()
		g.update_bullets(.04)
		await capture(g,"plasma-flight-a-"+suffix)
		g.update_bullets(.04)
		await capture(g,"plasma-flight-b-"+suffix)
		g.player_bullets.clear()
		g.plasma_cannon_active = false
		g.arc_lightning_owned = true
		g.enemies.assign([target(6,100,Vector2(360,360)),target(8,100,Vector2(420,330)),target(9,100,Vector2(480,310))])
		hold(KEY_SPACE,true)
		for frame in range(6):
			g.update_player(.1)
			g.update_bullets(.1)
			g.update_effects(.1)
		await capture(g,"arc-hold-"+suffix)
		hold(KEY_SPACE,false)
		g.free()
		g = game(67)
		g.start_level()
		await capture(g,"skopje-shop-"+suffix)
		g.free()
		for population in [40,65]:
			g = game(53)
			g.debug_run = true
			g.god_mode = true
			g.enemies.clear()
			for i in range(population): g.enemies.append(target(7,32,Vector2(60+(i%10)*65,220+int(i/10)*72)))
			var damage_start := Time.get_ticks_usec()
			for i in range(population): g.apply_enemy_weapon_damage(i,22,1,"arc")
			var damage_ms := float(Time.get_ticks_usec()-damage_start)/1000
			await capture(g,"armor-%d-" % population+suffix)
			var times: Array[float] = []
			var prior := Time.get_ticks_usec()
			for frame in range(120):
				g.level_time += 1.0/60
				g.update_enemies(1.0/60)
				g.update_bullets(1.0/60)
				g.update_effects(1.0/60)
				g.update_scenery(1.0/60)
				g.queue_redraw()
				await get_tree().process_frame
				var now := Time.get_ticks_usec()
				times.append(float(now-prior)/1000)
				prior = now
			var total := 0.0
			for time in times: total += time
			times.sort()
			var result := {"resolution":suffix,"enemies":population,"fps":120000/total,"p95_ms":times[114],"armor_burst_cpu_ms":damage_ms}
			performance.append(result)
			print("POLISH PERFORMANCE: ",JSON.stringify(result))
			g.free()
func _ready() -> void:
	visual = DisplayServer.get_name() != "headless"
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(output))
	call_deferred("run")
func run() -> void:
	background_tests()
	shop_tests()
	weapon_tests()
	armor_tests()
	await visuals()
	var report := FileAccess.open(output.path_join("visual-report.json" if visual else "headless-report.json"),FileAccess.WRITE)
	report.store_string(JSON.stringify({"checks":checks,"failures":failures,"performance":performance},"\t"))
	print("GAMEPLAY POLISH QA: %d checks, %d failures" % [checks,failures])
	get_tree().quit(1 if failures else 0)
