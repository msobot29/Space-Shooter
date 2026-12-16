extends "res://tests/bosnia_flow_suite.gd"
var timings: Array = []

func arm(g) -> void:
	if not g.god_mode: press(g,KEY_O)
	expect(g.god_mode and g.debug_run and g.debug_session_active(),"O creates authorized isolated God Mode session")

func sweep(g) -> void:
	press(g,KEY_G)
	for frame in range(50):
		var tick := Time.get_ticks_usec()
		g.step(1.0/60)
		timings.append((Time.get_ticks_usec()-tick)/1000.0)

func controls_and_waves() -> void:
	var g := traced(26)
	g.start_level()
	g.step(3)
	var before: int = g.enemies.size()
	press(g,KEY_G)
	expect(g.enemies.size() == before and not is_instance_valid(g.debug_wipe),"G off does nothing")
	g.save_campaign_checkpoint("playing")
	var saved := FileAccess.get_file_as_bytes(g.campaign_save_path())
	arm(g)
	var kills: int = g.kills
	press(g,KEY_G)
	var wipe = g.debug_wipe
	var event := InputEventKey.new()
	event.keycode = KEY_G
	event.pressed = true
	event.echo = true
	g._unhandled_key_input(event)
	expect(wipe.activations == 1 and not wipe.trigger(),"Held/reentrant G never retriggers")
	g.game_paused = true
	g.step(5)
	expect(wipe.elapsed == 0,"Paused wipe and gameplay freeze")
	g.game_paused = false
	for frame in range(50): g.step(1.0/60)
	expect(g.kills == kills+before and g.enemies.is_empty(),"Wave one deaths credited once")
	g._unhandled_key_input(event)
	expect(wipe.activations == 1,"Echo after sweep ends still cannot repeat")
	expect(g.level == 26 and g.waves_spawned == 1,"G does not increment level or force scheduled wave")
	g.step(3)
	expect(g.waves_spawned == 2 and not g.enemies.is_empty(),"Authoritative scheduler delivers wave two")
	g.step(3)
	sweep(g)
	for frame in range(180): g.step(.05)
	expect(g.level == 27,"Normal completion advances regular level")
	expect(wipe.max_kills_in_frame <= wipe.KILLS_PER_FRAME,"Elimination budget bounded per frame")
	g.save_campaign_checkpoint("playing")
	expect(FileAccess.get_file_as_bytes(g.campaign_save_path()) == saved,"God Mode writes never touch campaign checkpoint")
	press(g,KEY_O)
	expect(not g.god_mode and g.debug_run,"Turning God Mode off cannot launder debug rewards")
	g.return_to_main_menu()
	expect(not g.debug_run and not g.god_mode and g.level == 26 and g.kills == kills,"Sandbox return restores pre-God Mode campaign")
	arm(g)
	press(g,KEY_O)
	g.lives = 1
	g.invulnerable = 0
	g.ability_time = 0
	g.take_damage()
	g.step(.01)
	expect(g.state == "gameover" and not g.awaiting_score_name,"Combat death retains Game Over and cannot submit debug score")
	press(g,KEY_ENTER)
	expect(g.state == "playing" and not g.debug_run and g.lives > 0,"Existing debug return restores original playable run after Game Over")
	g.free()

func bosses_and_armor() -> void:
	for lv in [25,30,50,56,61,66,71,78,85,92]:
		var g = serbia_game(lv) if lv >= 72 else traced(lv)
		g.start_level(true)
		g.step(g.BOSS_INTRO_SECONDS+.01)
		arm(g)
		sweep(g)
		expect(g.boss.is_empty() and g.boss_shields == 0 and g.boss_shield_hp == 0,"One wipe uses complete shield/HP death callback at "+str(lv))
		expect(g.state == "boss_rewards" and not g.drops.is_empty() or g.state == "boss_rewards" and g.boss_reward_time > 0,"Required boss reward interval retained")
		if lv == 25 or lv == 50: expect(g.drops.any(func(d): return d.kind == "white_orb"),"Guardian keeps white orb reward "+str(lv))
		if lv == 71: expect(g.drops.any(func(d): return d.get("orb_id",0) == 3),"Third orb reward preserved")
		var earned: int = g.score
		sweep(g)
		expect(g.score == earned,"No repeated boss reward after death")
		g.free()
	var g = serbia_game(96)
	g.start_level()
	g.enemies.clear()
	for kind in [10,11,12,13]: g.enemies.append(actor(g,kind))
	var waiting: Dictionary = actor(g,13)
	waiting.nm_waiting = true
	g.enemies.append(waiting)
	arm(g)
	press(g,KEY_G)
	for frame in range(30): g.step(1.0/60)
	expect(not g.armor_fragments.is_empty(),"Bastion reuses detached armor destruction")
	for frame in range(20): g.step(1.0/60)
	expect(g.kills == 4 and g.enemies.size() == 1 and is_same(g.enemies[0],waiting),"Four Serbian archetypes die once; unadmitted subgroup survives")
	g.free()

func city_flow() -> void:
	var g = bosnia_entry()
	choose(g,5)
	arm(g)
	var start_completed: int = g.city_blocks_completed
	for frame in range(3600):
		if g.state == "shop" and not g.pre_boss_shop: break
		if g.state == "shop": press(g,KEY_ENTER)
		if g.state == "playing" and (not g.boss.is_empty() or g.enemies.any(func(e):return not e.get("nm_waiting",false) and e.pos.y > 100)):
			press(g,KEY_G)
		g.step(.05)
	expect(g.state == "shop" and g.level == 30 and g.city_blocks_completed == start_completed+1,"Wipes naturally complete five-level block, rewards, Shop and one liberation")
	press(g,KEY_ENTER)
	expect(g.state == "city_select" and g.city_selectable(6) and not g.city_selectable(7),"Shop returns to Bosnia choice; Sarajevo remains locked")
	g.free()
	for lv in [66,92]:
		g = serbia_game(lv) if lv == 92 else traced(lv)
		if lv == 66:
			g.nm_route.assign([0,1,2])
			g.nm_completed = 2
		else:
			g.sr_route.assign([0,1,2])
			g.sr_completed = 2
		g.start_level(true)
		g.step(g.BOSS_INTRO_SECONDS+.01)
		arm(g)
		sweep(g)
		for frame in range(400):
			if g.state == "shop": break
			g.step(.1)
		press(g,KEY_ENTER)
		var unlocked: bool = g.MACEDONIA.selectable(3,g.nm_route,g.nm_completed) if lv == 66 else g.SERBIA.selectable(3,g.sr_route,g.sr_completed)
		expect(unlocked,"Real miniboss callback unlocks capital "+str(lv))
		g.free()

func special_missions() -> void:
	var g := traced(51)
	g.start_level()
	g.state = "playing"
	g.level_time = 100
	g.enemies.clear()
	g.enemies.append({"kind":0,"hp":2,"pos":Vector2(300,250),"prev_pos":Vector2(300,250),"target":Vector2(300,250),"start":Vector2(300,-100),"age":3.0,"delay":0.0,"path":0,"side":1.0,"offset":0.0})
	arm(g)
	sweep(g)
	expect(g.level_time < 101 and not g.survival_complete,"Level51 timer not fast-forwarded")
	g.COMBAT_PROGRESS.begin_trial(g)
	press(g,KEY_G)
	expect(g.debug_wipe.elapsed < 0 and g.brimstone_trial_stage == 1,"G cannot replace required T trial activation")
	expect(g.COMBAT_PROGRESS.activate(g) and g.enemies.size() == 20,"Real trial retains exactly 20 enemies")
	sweep(g)
	for frame in range(70): g.step(.05)
	expect(g.brimstone_trial_remaining == 0 and g.survival_complete,"G kills active trial through normal completion callbacks")
	g.free()
	g = serbia_game(100)
	g.start_level()
	arm(g)
	g.step(1)
	var time_before: float = g.finale.siege_seconds
	sweep(g)
	expect(g.finale.phase == "siege" and absf(float(g.finale.siege_seconds)-time_before-50.0/60) < .001,"600-second siege remains authoritative")
	expect(g.enemies.all(func(e):return not e.has("final_tentacle")),"Current tentacles retract through death callbacks")
	g.step(5)
	expect(g.enemies.any(func(e):return e.has("final_tentacle")),"Tentacles naturally replace after wipe")
	g.FINALE.transition(g,"head")
	sweep(g)
	expect(g.finale.phase == "head" and float(g.finale.head_seconds) < 1,"300-second head phase cannot be skipped")
	g.FINALE.transition(g,"delivery")
	press(g,KEY_G)
	expect(g.finale.phase == "delivery" and g.debug_wipe.elapsed < 0,"Delivery dialogue protected")
	g.FINALE.transition(g,"battle")
	sweep(g)
	expect(g.finale.phase == "charge" and g.finale.shield == 0 and g.finale.health == 0 and not g.final_campaign_completed,"Battle defeat enters real sacrifice, never immediate victory")
	expect(g.FINALE.radio_lines(g) == g.FINALE.SACRIFICE_LINES,"Final dialogue preserved")
	g.free()

func run() -> void:
	output = "res://build/screen-wipe-qa"
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(output))
	controls_and_waves()
	bosses_and_armor()
	city_flow()
	special_missions()
	timings.sort()
	var report := {"checks":checks,"failures":failures,"samples":timings.size(),"cpu_step_max_ms":timings.back(),"cpu_step_p95_ms":timings[int(timings.size()*.95)]}
	var file := FileAccess.open(output.path_join("report.json"),FileAccess.WRITE)
	file.store_string(JSON.stringify(report,"\t"))
	print("SCREEN WIPE QA: ",JSON.stringify(report))
	get_tree().quit(1 if failures else 0)
