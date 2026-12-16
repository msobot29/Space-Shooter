extends "res://tests/gameplay_polish_suite.gd"
var surface: SubViewport
var playfield: SubViewport
var presentation: TextureRect
var graphics: Array = []
class TraceFixture extends Fixture:
	var journal: Array = []
	var elapsed := 0.0
	func start_level(resume_boss: bool = false, opening_intro: bool = false, retry: bool = false) -> void:
		seed(550000+level) # Identical gameplay RNG for each paired mission fixture.
		super.start_level(resume_boss,opening_intro,retry)
	func spawn_wave() -> void:
		var count := enemies.size()
		super.spawn_wave()
		var kinds: Array = []
		var visible_count := 0
		for enemy in enemies.slice(count):
			kinds.append(enemy.kind)
			if enemy.pos.y >= -58: visible_count += 1
		journal.append({"event":"wave","level":level,"time":snappedf(level_time,.001),"wave":waves_spawned,"count":enemies.size()-count,"visible_at_spawn":visible_count,"kinds":kinds})
	func launch_boss() -> void:
		super.launch_boss()
		journal.append({"event":"boss","level":level,"name":boss.get("name","")})
	func step(delta: float) -> void:
		elapsed += delta
		var phase := state
		var number := level
		super.step(delta)
		if phase != state or number != level:
			journal.append({"event":"state","at":snappedf(elapsed,.001),"level":level,"state":state,"from_level":number,"mission_time":snappedf(level_time,.001),"falling_rewards":drops.size()})

func traced(lv: int) -> TraceFixture:
	serial += 1
	var g := TraceFixture.new()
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

func debug_start(g, lv: int, max_equipment: bool = false) -> void:
	press(g,KEY_F2)
	var selector = g.get_debug_selector()
	selector.select(lv)
	selector.god.set_pressed_no_signal(false)
	selector.test_brimstone = lv >= 52
	selector.max_upgrades = max_equipment
	press(g,KEY_ENTER)
	# Compare combat after the same user-facing intro, without simulating enemy AI
	# during it. Dedicated intro tests assert this real F2 pre-wave state itself.
	if g.state == "intermission" and g.level_transition_time <= g.LEVEL_INTRO.DURATION: g.step(g.LEVEL_INTRO.DURATION)

func drive(g, _frame: int) -> void:
	var aim: float = g.player_x
	if not g.boss.is_empty(): aim = g.boss.pos.x
	elif not g.enemies.is_empty():
		var nearest := INF
		for enemy in g.enemies:
			if enemy.pos.y < 120: continue
			var distance: float = absf(enemy.pos.x-g.player_x)
			if distance < nearest:
				nearest = distance
				aim = enemy.pos.x
	hold(KEY_A,g.state == "playing" and aim < g.player_x-12)
	hold(KEY_D,g.state == "playing" and aim > g.player_x+12)
	var automatic_arc: bool = g.arc_lightning_owned and not g.plasma_cannon_active and g.nm_weapon == 0
	hold(KEY_SPACE,g.state == "playing" and (automatic_arc or (not g.fire_held and g.fire_clock <= 1.0/60)))
	g.invulnerable = 1000 # Protection only; no God Mode damage or spawn changes.
	g.step(1.0/60)

func release_controls() -> void:
	for key in [KEY_A,KEY_D,KEY_SPACE]: hold(key,false)

func run_to(g, destination: int, seconds: int = 300) -> bool:
	for frame in range(seconds*60):
		if g.level == destination and g.state == "playing" and (g.boss_active or g.waves_spawned > 0):
			release_controls()
			return true
		if g.state == "shop": press(g,KEY_ENTER)
		elif g.state == "nm_map": press(g,KEY_ENTER)
		elif g.state == "city_select": press(g,KEY_ENTER)
		elif g.state == "mission_briefing": press(g,KEY_ENTER)
		drive(g,frame)
	release_controls()
	return false

func initial_state_tests() -> void:
	for number in range(1,72):
		var normal := traced(number)
		var debug := traced(number)
		normal.start_level()
		debug_start(debug,number)
		for field in ["state","level","city_route","nm_route","nm_completed","nm_story_done","nm_weapons_unlocked","nm_weapon","waves_spawned","level_time","boss_pending","target_kills","fire_clock","fire_held","enemies"]:
			expect(normal.get(field) == debug.get(field),"Shared initialization %d / %s" % [number,field])
		if normal.state == "shop" and normal.nm_shop_mode == "level":
			press(normal,KEY_ENTER)
			press(debug,KEY_ENTER)
			expect(normal.state == debug.state and normal.enemies == debug.enemies,"Same pre-level Shop exit %d" % number)
		normal.free()
		debug.free()
	var g := traced(55)
	debug_start(g,55)
	g.apply_debug_weapon(3)
	g.debug_selected_level = 4
	g.get_debug_selector().launch()
	expect(not g.arc_lightning_owned and g.nm_weapon == 0 and not g.nm_weapons_unlocked,"Old region gates temporary advanced gear")
	g.debug_selected_level = 55
	g.get_debug_selector().launch()
	expect(g.arc_lightning_owned,"Explicit F4 primary survives region round trip")
	g.state = "gameover"
	g.awaiting_score_name = true
	g.score_name_field.show()
	g.level_time = 90
	g.waves_spawned = 2
	g.brimstone_trial_stage = 0
	g.debug_selected_level = 67
	g.get_debug_selector().launch()
	expect(g.state == "shop" and not g.awaiting_score_name and not g.score_name_field.visible and g.level_time == 0 and g.waves_spawned == 0,"Mandatory shop starts from fully reset shared mission state")
	g.get_debug_selector().restore()
	expect(not g.debug_session_active() and g.level == 55,"Exit restores original session")
	g.free()
	g = traced(55)
	debug_start(g,55)
	g.nm_route.assign([0,2]) # The player chooses Prilep after the initial city.
	g.nm_completed = 1
	g.level = 57
	g.get_debug_selector().open()
	expect(g.get_debug_selector().entry(60).city == "PRILEP","F2 follows the current temporary city order after natural selection")
	g.get_debug_selector().close()
	g.free()

func pause_retry_tests() -> void:
	for debug in [false,true]:
		var g := traced(55)
		if debug: debug_start(g,55)
		else: g.start_level()
		g.step(2)
		g.game_paused = true
		var positions: Array = g.enemies.duplicate(true)
		var scenery: float = g.scenery_time
		g.step(10)
		expect(g.level_time == 2 and g.scenery_time == scenery and g.enemies == positions,"Intentional pause freezes clocks and movement / %s" % debug)
		g.game_paused = false
		g.step(3.1)
		expect(g.waves_spawned == 2 and g.enemies.size() == 44 and g.level == 55,"Resume uses remaining active time, no catch-up wave burst")
		g.step(15)
		expect(g.level == 55 and g.state == "playing" and g.enemies.size() == 44,"No extra spawns or completion while normal enemies remain")
		g.free()
	for number in [51,55,67]:
		var g := traced(number)
		g.save_campaign_checkpoint("playing")
		var bytes := FileAccess.get_file_as_bytes(g.campaign_save_path())
		debug_start(g,number)
		if g.state == "shop": press(g,KEY_ENTER)
		g.lives = 1
		g.invulnerable = 0
		g.take_damage()
		g.step(.01)
		expect(g.state == "gameover","Debug retains actual Game Over flow %d" % number)
		press(g,KEY_R)
		if g.state == "shop": press(g,KEY_ENTER)
		expect(g.level == number and g.level_time == 0 and g.lives > 0,"Retry starts selected mission from zero %d" % number)
		expect(FileAccess.get_file_as_bytes(g.campaign_save_path()) == bytes,"Death/retry do not overwrite normal checkpoint")
		g.free()

func comparison_test() -> void:
	var comparison := {}
	for debug in [false,true]:
		var g := traced(55)
		g.save_campaign_checkpoint("playing")
		var bytes := FileAccess.get_file_as_bytes(g.campaign_save_path())
		if debug: debug_start(g,55)
		else:
			g.state = "main_menu"
			g.continue_campaign() # Real normal campaign save/load entry, isolated profile.
			expect(g.state == "playing" and g.level == 55,"Normal Continue starts saved Level 55")
		expect(run_to(g,56),"Natural weapon/input progression reaches 56 / debug=%s" % debug)
		var reached_at: float = g.elapsed
		var current_time: float = g.scenery_time
		for frame in range(361): drive(g,frame)
		release_controls()
		expect(g.scenery_time > current_time+5.9,"Uninterrupted scenery after 55 to 56")
		g.journal.append({"event":"reached_56","at":snappedf(reached_at,.001)})
		comparison["debug" if debug else "normal"] = g.journal.duplicate(true)
		if debug: expect(FileAccess.get_file_as_bytes(g.campaign_save_path()) == bytes,"Debug playing and progression never modifies original checkpoint")
		g.free()
	expect(comparison.normal == comparison.debug,"Normal and debug full 55 to 56 gameplay traces match exactly")
	var report := FileAccess.open(output.path_join("level55-comparison.json"),FileAccess.WRITE)
	report.store_string(JSON.stringify(comparison,"\t"))

func continuation_tests() -> void:
	var records := {}
	for pair in [[54,55],[60,61],[66,67],[70,71],[4,5],[5,6],[29,30],[30,31]]:
		var g := traced(pair[0])
		debug_start(g,pair[0],true) # Explicit F2 equipment option; no damage bypass.
		expect(run_to(g,pair[1],420),"Natural debug continuation %d to %d" % [pair[0],pair[1]])
		if pair[1] == 67:
			expect(g.nm_route == [0,1,2,3] and g.nm_completed == 3,"Skopje reached only after three liberated cities")
		if pair[1] == 71: expect(g.boss_active and g.enemies.is_empty() and g.waves_spawned == 0,"Final Guardian remains standalone after mandatory Shop")
		for event in g.journal:
			if event.event == "state" and event.state == "shop": expect(event.falling_rewards == 0,"Shop waits for all falling rewards")
		if pair[1] in [67,71]:
			var shops := g.journal.filter(func(e): return e.event == "state" and e.state == "shop" and e.level == pair[1])
			expect(shops.size() == 1,"One pre-level Shop at %d" % pair[1])
		records[str(pair)] = g.journal.duplicate(true)
		g.free()
	var report := FileAccess.open(output.path_join("continuations.json"),FileAccess.WRITE)
	report.store_string(JSON.stringify(records,"\t"))

func survival_parity() -> void:
	var runs: Array = []
	for debug in [false,true]:
		var g := traced(51)
		if debug: debug_start(g,51)
		else: g.start_level()
		for frame in range(720):
			g.invulnerable = 1000
			g.step(1.0/60)
		runs.append({"time":g.level_time,"waves":g.waves_spawned,"totals":g.survival_spawn_totals.duplicate(),"enemies":g.enemies.duplicate(true),"queue":g.survival_spawn_queue.duplicate(true)})
		g.free()
	expect(runs[0] == runs[1],"Level 51 normal/debug authoritative survival directors match after twelve active seconds")

func capture(g, label_text: String) -> void:
	if not visual: return
	g.reparent(playfield)
	g.queue_redraw()
	for frame in range(3): await RenderingServer.frame_post_draw
	surface.get_texture().get_image().save_png(output.path_join(label_text+".png"))
	var report := FileAccess.open(output.path_join(label_text+".json"),FileAccess.WRITE)
	report.store_string(JSON.stringify({"enemies":g.enemies,"god_mode":g.god_mode,"level_time":g.level_time},"\t"))

func visual_tests() -> void:
	if not visual: return
	surface = SubViewport.new()
	surface.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(surface)
	playfield = SubViewport.new()
	playfield.size = Vector2i(720,960)
	playfield.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(playfield)
	presentation = TextureRect.new()
	presentation.texture = playfield.get_texture()
	presentation.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	surface.add_child(presentation)
	for size in [Vector2i(1280,720),Vector2i(1920,1080),Vector2i(720,1280)]:
		surface.size = size
		var scale_factor := minf(size.x/720.0,size.y/960.0)
		presentation.position = (Vector2(size)-Vector2(720,960)*scale_factor)/2
		presentation.size = Vector2(720,960)*scale_factor
		var suffix := "%dx%d" % [size.x,size.y]
		var sequences := {}
		var actors := {}
		for debug in [false,true]:
			var g := traced(55)
			if debug: debug_start(g,55)
			else: g.start_level()
			g.reparent(playfield)
			var mode := "debug" if debug else "normal"
			actors[mode] = []
			for frame in range(391):
				g.invulnerable = 1000
				g.step(1.0/60)
				g.queue_redraw()
				await get_tree().process_frame
				if frame in [0,59,161,293,305,389]:
					actors[mode].append(g.enemies.duplicate(true))
					await capture(g,"%s-55-f%03d-%s" % [mode,frame,suffix])
			expect(g.waves_spawned == 2 and g.enemies.size() == 36 and g.state == "playing","Rendered gameplay has two waves, no early completion / "+mode)
			sequences[mode] = g.journal.duplicate(true)
			g.free()
		graphics.append({"resolution":suffix,"normal":sequences.normal,"debug":sequences.debug})
		expect(sequences.normal == sequences.debug,"Rendered normal/debug spawn sequences match")
		expect(actors.normal == actors.debug,"Rendered normal/debug live actors match at every captured frame")
		for population in [10,40,65]:
			var g := traced(56)
			debug_start(g,56)
			g.reparent(playfield)
			g.enemies.clear()
			g.waves_spawned = 2 # Fixed diagnostic population; no campaign density change.
			for i in range(population):
				var enemy := target(6+i%4,10000,Vector2(65+(i%10)*65,190+int(i/10)*73))
				enemy.nm_homing_clock = 0.0
				g.enemies.append(enemy)
			var times: Array[float] = []
			for frame in range(120):
				var begin := Time.get_ticks_usec()
				g.invulnerable = 1000
				g.step(1.0/60)
				await get_tree().process_frame
				times.append(float(Time.get_ticks_usec()-begin)/1000)
			var total := 0.0
			for time in times: total += time
			times.sort()
			performance.append({"resolution":suffix,"enemies":population,"fps":120000/total,"p95_ms":times[114]})
			g.free()

func run() -> void:
	output = "res://build/debug-parity-qa"
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(output))
	initial_state_tests()
	pause_retry_tests()
	comparison_test()
	continuation_tests()
	survival_parity()
	await visual_tests()
	var report := FileAccess.open(output.path_join("visual-report.json" if visual else "headless-report.json"),FileAccess.WRITE)
	report.store_string(JSON.stringify({"checks":checks,"failures":failures,"graphics":graphics,"performance":performance},"\t"))
	print("DEBUG CAMPAIGN PARITY QA: %d checks, %d failures" % [checks,failures])
	get_tree().quit(1 if failures else 0)
