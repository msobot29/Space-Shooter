extends "res://tests/serbian_roster_suite.gd"

func transition_tests() -> void:
	for lv in [12,13,35,55,75,96]:
		var g = serbia_game(lv) if lv >= 72 else traced(lv)
		g.W = 900
		g.H = 1200
		g.PLAYER_Y = 960
		g.start_level()
		g.enemies.clear()
		g.waves_spawned = 2
		g.level = lv+1
		g.brimstone_charge = 23
		g.begin_level_transition()
		var lives: int = g.lives
		var primary: int = g.COMBAT_PROGRESS.equipped_grade(g)
		expect(g.waves_spawned == 0 and g.level_time == 0 and g.enemies.is_empty(),"New mission clears stale wave counters immediately")
		var duration: float = g.level_transition_time
		expect(duration == g.LEVEL_TRANSITION_SECONDS+g.LEVEL_TITLE_SECONDS,"Existing automatic first-wave activation time unchanged")
		g.step(duration-g.LEVEL_INTRO.DURATION)
		var remaining: float = g.level_transition_time
		var scroll: float = g.scenery_time
		g.game_paused = true
		g.step(10)
		expect(g.level_transition_time == remaining and g.scenery_time == scroll,"Pause freezes intro and gameplay clocks")
		g.game_paused = false
		g.step(.5)
		expect(g.enemies.is_empty() and g.waves_spawned == 0 and g.scenery_time > scroll,"Intro scrolls without spawning behind panel")
		g.step(g.level_transition_time-.001)
		expect(g.state == "intermission" and g.enemies.is_empty(),"No premature wave in last intro frame")
		g.step(.002)
		# Skopje retains its scheduled pre-level shop, not an overlapping banner.
		if g.state == "playing": expect(g.waves_spawned == 1 and g.level_time == 0,"Exactly one initial wave after banner, no overshoot")
		expect(g.lives == lives and g.COMBAT_PROGRESS.equipped_grade(g) == primary and g.brimstone_charge == 23,"Lives, primary and kill charge survive normal intro")
		g.free()
	var g := traced(12)
	g.enter_level()
	expect(g.state == "intermission" and g.waves_spawned == 0 and g.enemies.is_empty(),"Direct user entry shares real pre-wave state")
	g.save_campaign_checkpoint("playing")
	g.continue_campaign()
	expect(g.state == "intermission" and g.waves_spawned == 0,"Continue begins clean intro without stale wave state")
	var bytes := FileAccess.get_file_as_bytes(g.campaign_save_path())
	press(g,KEY_F2)
	g.get_debug_selector().select(14)
	press(g,KEY_ENTER)
	expect(g.debug_session_active() and g.state == "intermission" and g.waves_spawned == 0,"F2 uses same intro and wave initialization")
	g.step(g.LEVEL_INTRO.DURATION)
	expect(g.state == "playing" and g.waves_spawned == 1,"F2 starts real scheduled wave after intro")
	expect(bytes == FileAccess.get_file_as_bytes(g.campaign_save_path()),"F2 intro never overwrites actual save")
	g.get_debug_selector().restore()
	g.free()
	g = traced(68)
	g.enter_level()
	expect(g.state == "shop" and not g.level_intro_view.visible,"Scheduled Skopje Shop precedes intro")
	press(g,KEY_ENTER)
	expect(g.state == "intermission" and g.enemies.is_empty(),"Shop exit enters one pre-wave intro")
	g.step(g.LEVEL_INTRO.DURATION)
	expect(g.state == "playing" and g.waves_spawned == 1,"Shop exit creates only one first wave")
	g.free()
	g = traced(25)
	g.enter_level()
	expect(g.state == "pre_boss_shop_wait" and not g.level_intro_view.visible,"Regional boss retains established Shop and warning")
	g.free()

func layout_tests() -> void:
	var g := traced(12)
	g.W = 900
	g.H = 1200
	g.enter_level()
	g.level_transition_time = .9
	var city_names: Array = []
	city_names.append_array(g.CITY_NAMES)
	city_names.append_array(g.MACEDONIA.CITIES)
	city_names.append_array(g.SERBIA.CITIES)
	city_names.append("OPERATION BRIMSTONE")
	for city_label in city_names:
		g.level_intro_view.present(Vector2(g.W,g.H),city_label,g.level,"",.9,1.8,g.font)
		for frame in range(2): await get_tree().process_frame
		var panel: PanelContainer = g.level_intro_view.panel
		var title_label: Label = g.level_intro_view.title
		var center_pos: Vector2 = panel.position+panel.size*.5+g.level_intro_view.center.position
		expect(absf(center_pos.x-g.W*.5) < 1 and absf(center_pos.y-(177+(g.H-177)*.5)) < 1,"Container centers complete banner in usable field: "+city_label)
		expect(title_label.get_minimum_size().x <= panel.size.x-50,"Long city title fits internal padding: "+city_label)
		expect(title_label.horizontal_alignment == HORIZONTAL_ALIGNMENT_CENTER,"Title centering belongs to layout, not fixed offsets")
	g.free()

func run() -> void:
	output = "res://build/spawn-intro-qa"
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(output))
	transition_tests()
	await layout_tests()
	older_armor_regression()
	armor_tests()
	var file := FileAccess.open(output.path_join("qa-report.json"),FileAccess.WRITE)
	file.store_string(JSON.stringify({"checks":checks,"failures":failures},"\t"))
	print("SPAWN / INTRO QA: %d checks, %d failures" % [checks,failures])
	get_tree().quit(1 if failures else 0)
