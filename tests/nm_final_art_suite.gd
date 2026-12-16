extends "res://tests/boss_viewport_suite.gd"
@export var mcp_hold := false
var tag := "before"
var records: Array = []
var stress: Array = []
var showcase
class ArtFixture extends BossFixture:
	func brimstone_unlock_path() -> String: return profile.path_join("skill.cfg")
func traced(lv: int) -> TraceFixture:
	serial += 1
	var g := ArtFixture.new()
	g.profile = ProjectSettings.globalize_path(output.path_join("profiles/%d-%d" % [Time.get_ticks_usec(),serial]))
	DirAccess.make_dir_recursive_absolute(g.profile)
	g.font = ThemeDB.fallback_font
	g.reset_bindings()
	g.score_name_field = LineEdit.new()
	g.add_child(g.score_name_field)
	g.score_name_field.hide()
	g.state = "playing"
	g.level = lv
	g.city_route.assign([0,1,2,3,4,5,6,8,9,7])
	g.nm_route.assign([0,1,2,3].slice(0,mini(4,int(float(maxi(lv,52)-52)/5.0)+1)))
	g.nm_completed = int(float(maxi(lv,52)-52)/5.0)
	g.nm_story_done = true
	g.nm_weapons_unlocked = true
	g.brimstone_unlocked = true
	g.brimstone_level = 1
	add_child(g)
	return g
func capture(g, stem: String) -> void:
	g.invulnerable = 0
	g.queue_redraw()
	await get_tree().process_frame
	await RenderingServer.frame_post_draw
	expect(playfield.get_texture().get_image().save_png(output.path_join(tag+"-"+stem+".png")) == OK,"Screenshot "+stem)
func setup_level(number: int):
	var g = traced(52)
	debug_start(g,number)
	if g.state == "shop": press(g,KEY_ENTER)
	g.reparent(playfield)
	g.scale = Vector2.ONE*g.DESIGN_TO_GAME_SCALE
	g.sync_playfield_width()
	g.reset_player_spawn_position()
	g.invulnerable = 1000
	return g
func atlas_checks() -> void:
	var art = preload("res://nm_final_art.gd")
	for id in range(4):
		var terrain: Image = art.BACKGROUNDS[id].get_image()
		var error := 0.0
		for x in range(terrain.get_width()):
			var a := terrain.get_pixel(x,0)
			var b := terrain.get_pixel(x,terrain.get_height()-1)
			error = maxf(error,maxf(absf(a.r-b.r),maxf(absf(a.g-b.g),absf(a.b-b.b))))
		expect(error<.009,"Seamless terrain boundary city %d" % id)
		for texture in [art.ENEMIES[id],art.BOSSES[id],art.ENEMY_RIMS[id],art.BOSS_RIMS[id]]:
			expect(texture != null and texture.get_width()>0,"Cached sprite/rim texture exists")
			var image: Image = texture.get_image()
			var tile := 128 if texture in [art.ENEMIES[id],art.ENEMY_RIMS[id]] else 256
			if id==3 and texture in [art.BOSSES[id],art.BOSS_RIMS[id]]: tile = 512
			var gutter_ok := true
			for y in range(0,image.get_height(),tile):
				for x in range(0,image.get_width(),tile):
					for pixel in range(tile):
						if image.get_pixel(x+pixel,y).a>0 or image.get_pixel(x+pixel,y+tile-1).a>0 or image.get_pixel(x,y+pixel).a>0 or image.get_pixel(x+tile-1,y+pixel).a>0: gutter_ok = false
			expect(gutter_ok,"Transparent atlas gutters prevent bleeding")
	for kind in range(6,10):
		var old: Array = JSON.parse_string(FileAccess.get_file_as_string(output.path_join("before-bounds.json")))[str(kind)]
		var current: Rect2 = art.ENEMY_BOUNDS[kind-6]
		expect(current.position.distance_to(Vector2(old[0],old[1]))<.002 and current.size.distance_to(Vector2(old[2],old[3]))<.002,"Preserved authored scale/envelope kind %d" % kind)
func state_visuals() -> void:
	var g = setup_level(52)
	g.enemies.clear()
	g.state = "playing"
	for kind in range(6,10):
		g.enemies.append({"kind":kind,"hp":g.MACEDONIA.ENEMY_STATS[kind].hp,"visual_armor_max_hp":g.MACEDONIA.ENEMY_STATS[kind].hp,"pos":Vector2(190+(kind-6)*170,350),"prev_pos":Vector2(190+(kind-6)*170,350),"nm_fire_warning":.5})
	await capture(g,"enemy-roster-gameplay")
	var sentinel := 1
	g.apply_enemy_weapon_damage(sentinel,11,1,"single")
	expect(g.enemies[sentinel].hp == 21 and g.MACEDONIA.sentinel_plates(21)==4,"Sentinel four-plate damage threshold unchanged")
	expect(g.armor_fragments.size()==2,"Two original plates detach at first threshold")
	await capture(g,"sentinel-four-plates-detachment")
	g.apply_enemy_weapon_damage(sentinel,11,1,"single")
	expect(g.enemies[sentinel].hp == 10 and g.MACEDONIA.sentinel_plates(10)==2,"Sentinel two-plate damage threshold unchanged")
	expect(g.armor_fragments.size()==4,"Next original plates detach at second threshold")
	await capture(g,"sentinel-two-plates-detachment")
	g.apply_enemy_weapon_damage(sentinel,20,1,"single")
	await capture(g,"sentinel-destruction")
	g.update_armor_fragments(2)
	g.update_destruction_effects(2)
	expect(g.armor_fragments.is_empty() and g.destruction_effects.is_empty(),"Armor and enemy destruction expire without floating debris")
	var time: float = g.scenery_time
	g.state = "intermission"
	g.update_scenery(.3)
	expect(g.scenery_time>time,"Environmental motion continues in level transition")
	time = g.scenery_time
	g.game_paused = true
	g.update_scenery(.3)
	expect(g.scenery_time==time,"Explicit pause freezes environmental clock")
	g.free()
	for number in [56,61,66,71]:
		g = setup_level(number)
		g.begin_boss_intro()
		g.step(g.BOSS_INTRO_SECONDS+.01)
		var maximum: float = g.boss.max_hp
		var id: int = g.MACEDONIA.city(number,g.nm_route)
		for phase in range(1,4 if number==71 else 3):
			g.boss_phase = phase
			g.boss.hp = maximum*(1.0 if phase==1 else (.55 if number==71 and phase==2 else .3))
			g.boss_shields = 0
			g.boss_shield_hp = 0
			g.boss_warning_time = .6
			g.boss_warning_x = g.W*.5
			g.boss.salvo = g.MAC_COMBAT.pattern(g,id)
			var expected: int = g.boss.salvo.size()
			await capture(g,"boss%d-phase%d-prepare" % [number,phase])
			g.radial_bullets.clear()
			g.MAC_COMBAT.update_boss(g,.61)
			expect(g.radial_bullets.size()==expected,"Original boss salvo count/timing %d phase%d" % [number,phase])
			await capture(g,"boss%d-phase%d-attack" % [number,phase])
			expect(g.boss.max_hp==maximum,"Boss HP unchanged by presentation")
		g.spawn_enemy_destruction(g.boss,true)
		g.boss_active = false
		await capture(g,"boss%d-destruction" % number)
		g.update_destruction_effects(2)
		expect(g.destruction_effects.is_empty(),"Boss destruction cleans up %d" % number)
		g.free()
func stress_tests() -> void:
	for size in [Vector2i(720,960),Vector2i(1280,720),Vector2i(1920,1080)]:
		playfield.size = size
		var g = setup_level(70)
		g.enemies.clear()
		for i in range(64):
			var kind := 6+i%4
			var pos: Vector2 = Vector2(g.W*(.08+(i%8)*.12),190+int(float(i)/8.0)*65)
			g.enemies.append({"kind":kind,"hp":10000,"visual_armor_max_hp":10000,"pos":pos,"prev_pos":pos,"nm_fire_warning":.2})
		var values: Array[float] = []
		for frame in range(120):
			var began := Time.get_ticks_usec()
			g.scenery_time += 1.0/60
			g.level_time += 1.0/60
			g.queue_redraw()
			await get_tree().process_frame
			values.append(float(Time.get_ticks_usec()-began)/1000.0)
		values.sort()
		stress.append({"resolution":str(size),"enemies":64,"median_ms":values[60],"p95_ms":values[114]})
		await capture(g,"stress-%dx%d" % [size.x,size.y])
		g.free()
	playfield.size = Vector2i(960,1280)
	if DisplayServer.get_name()!="headless":
		var window := get_window()
		var mode := window.mode
		var size := window.size
		window.mode = Window.MODE_FULLSCREEN
		await get_tree().process_frame
		expect(window.mode==Window.MODE_FULLSCREEN,"Fullscreen works")
		window.mode = Window.MODE_WINDOWED
		window.size = Vector2i(800,700)
		await get_tree().process_frame
		expect(window.mode==Window.MODE_WINDOWED and window.size==Vector2i(800,700),"Resized Windowed works")
		window.size = size
		window.mode = mode
func run() -> void:
	output = "res://build/nm-final-art-qa"
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(output))
	tag = "before" if "--before" in OS.get_cmdline_user_args() else "after"
	playfield = SubViewport.new()
	playfield.size = Vector2i(960,1280)
	playfield.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(playfield)
	var art_bounds: Dictionary = {}
	for kind in range(6,10):
		var bounds := Rect2()
		for frame in range(32):
			var box: AABB = preload("res://macedonia.gd").enemy_mesh(kind,0 if kind == 7 else frame).get_aabb()
			var rect := Rect2(Vector2(box.position.x,box.position.y),Vector2(box.size.x,box.size.y))
			bounds = rect if frame == 0 else bounds.merge(rect)
		art_bounds[str(kind)] = [bounds.position.x,bounds.position.y,bounds.size.x,bounds.size.y]
	FileAccess.open(output.path_join(tag+"-bounds.json"),FileAccess.WRITE).store_string(JSON.stringify(art_bounds,"  "))
	for number in range(52,72):
		var g = setup_level(number)
		expect(g.level == number and g.in_macedonia(),"F2 loads exact North Macedonia level %d" % number)
		g.scenery_time = 23
		if (number-52)%5 == 4:
			g.enemies.clear()
			g.begin_boss_intro()
			g.step(g.BOSS_INTRO_SECONDS+.01)
			g.boss_warning_time = .6
			g.boss_warning_x = g.W*.5
			g.boss.pos = Vector2(g.W*.5,330 if number == 71 else 300)
			g.boss.salvo = g.MAC_COMBAT.pattern(g,g.MACEDONIA.city(number,g.nm_route))
		else:
			g.invulnerable = 1000
			for frame in range(180): g.step(1.0/60)
		await capture(g,"level%d" % number)
		var before := Time.get_ticks_usec()
		for frame in range(30):
			g.scenery_time += 1.0/60
			g.level_time += 1.0/60
			g.queue_redraw()
			await get_tree().process_frame
		var entry := {"level":number,"city":g.city_name(),"stage":g.city_mission(),"enemy_count":g.enemies.size(),"active_enemies":g.enemies.filter(func(e):return not e.get("nm_waiting",false)).size(),"mean_ms":float(Time.get_ticks_usec()-before)/30000.0,"boss":g.boss.get("name","")}
		if g.boss_active:
			entry.hp = g.boss.hp
			entry.pattern = g.MAC_COMBAT.pattern(g,g.MACEDONIA.city(number,g.nm_route))
		records.append(entry)
		g.free()
	if tag=="after":
		atlas_checks()
		await state_visuals()
		await stress_tests()
	FileAccess.open(output.path_join(tag+"-results.json"),FileAccess.WRITE).store_string(JSON.stringify({"checks":checks,"failures":failures,"gpu":RenderingServer.get_video_adapter_name(),"levels":records,"stress":stress},"  "))
	print("NM FINAL ART ",tag," checks=",checks," failures=",failures)
	if not mcp_hold: get_tree().quit(0 if failures == 0 else 1)
	else:
		var screen := TextureRect.new()
		screen.texture = playfield.get_texture()
		screen.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		screen.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		add_child(screen)
		showcase = setup_level(71)
		showcase.begin_boss_intro()
		showcase.step(showcase.BOSS_INTRO_SECONDS+.01)
		showcase.boss_shields = 0
		showcase.boss_shield_hp = 0
func _process(delta: float) -> void:
	if is_instance_valid(showcase):
		showcase.invulnerable = 1000
		showcase.step(delta)
		showcase.queue_redraw()
func _ready() -> void: call_deferred("run")
