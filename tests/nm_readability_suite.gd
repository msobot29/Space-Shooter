extends "res://tests/debug_campaign_parity_suite.gd"
const COMBAT = preload("res://macedonia_combat.gd")
const ENEMY_VISUALS = preload("res://enemy_visual_config.gd")
const MAIN_ART = preload("res://main.gd")
var measured_bounds := {}
var cadence: Array = []
var progression: Array = []
var homing_launches: Array[float] = []
var visual_widths: Dictionary = {}

func atlas_tile_width(image: Image, tile: int) -> int:
	var left := 128
	var right := -1
	var x0 := (tile%16)*128
	var y0 := int(float(tile)/16)*128
	for y in range(y0,min(image.get_height(),y0+128)):
		for x in range(x0,min(image.get_width(),x0+128)):
			if image.get_pixel(x,y).a > .1:
				left=min(left,x-x0)
				right=max(right,x-x0)
	return right-left+1

func launch_default(g, number: int, max_equipment: bool = false) -> void:
	press(g,KEY_F2)
	var ui = g.get_debug_selector()
	ui.select(number)
	ui.max_upgrades = max_equipment
	ui.test_brimstone = false
	ui.disable_brimstone = false
	ui.god.set_pressed_no_signal(false)
	press(g,KEY_ENTER)
	if g.state == "shop": press(g,KEY_ENTER)

func measure_art() -> void:
	var nm = preload("res://macedonia.gd")
	var authored_widths := {0:60.0,1:74.0,2:59.0,3:45.0,4:75.0,5:58.0}
	for kind in authored_widths:
		var scale := ENEMY_VISUALS.scale_for(kind,false)
		var width := float(authored_widths[kind])*scale
		visual_widths["manual_%d"%kind]={"before":authored_widths[kind],"after":width,"player_ratio_after":width/72.0}
		print("MANUAL SILHOUETTE: ",kind," raw=",authored_widths[kind]," scaled=",width," player_ratio=",width/72.0)
		if kind == 1:
			var tank_width := float(authored_widths[kind])*ENEMY_VISUALS.scale_for(kind,true)
			visual_widths["croatian_crab_tank"]={"before":authored_widths[kind],"after":tank_width,"player_ratio_after":tank_width/72.0,"regular_ratio":tank_width/width}
			print("CROATIAN TANK: raw=",authored_widths[kind]," scaled=",tank_width," regular_ratio=",tank_width/width)
	var atlas: Image = MAIN_ART.HORDE_ATLAS.get_image()
	var atlas_tiles := {"horde_0":100,"horde_2":34,"horde_3":0,"horde_5":1}
	for label in atlas_tiles:
		var width := float(atlas_tile_width(atlas,int(atlas_tiles[label])))*ENEMY_VISUALS.scale_for(int(label.get_slice("_",1)))
		visual_widths[label]={"atlas_tile":atlas_tiles[label],"after":width,"player_ratio_after":width/72.0}
		print("HORDE SILHOUETTE: ",label," tile_width=",atlas_tile_width(atlas,int(atlas_tiles[label]))," scaled=",width," player_ratio=",width/72.0)
	var regular_widths: Array[float] = []
	for kind in range(6,10):
		var bounds := Rect2()
		for frame in range(32):
			var box: AABB = nm.enemy_mesh(kind,0 if kind == 7 else frame).get_aabb()
			var rect := Rect2(Vector2(box.position.x,box.position.y),Vector2(box.size.x,box.size.y))
			bounds = rect if frame == 0 else bounds.merge(rect)
		measured_bounds[kind] = bounds
		var visual_width := bounds.size.x*ENEMY_VISUALS.scale_for(kind,kind == 7)
		visual_widths[kind] = {"before":bounds.size.x,"after":visual_width,"player_ratio_before":bounds.size.x/72.0,"player_ratio_after":visual_width/72.0}
		print("NM SILHOUETTE: ",kind," raw=",bounds.size.x," scaled=",visual_width," player_ratio=",visual_width/72.0)
		if kind != 7:
			regular_widths.append(visual_width)
		expect(kind == 7 or (visual_width/72.0 >= .60 and visual_width/72.0 <= .80),"NM regular visual width remains within 60-80 percent of the player")
	var mean_regular := 0.0
	for width in regular_widths: mean_regular += width
	mean_regular /= maxf(1.0,float(regular_widths.size()))
	var tank_ratio := 90.0*ENEMY_VISUALS.scale_for(7,true)/mean_regular
	print("NM SENTINEL / regular mean ratio: ",tank_ratio)
	expect(tank_ratio >= 1.30 and tank_ratio <= 1.40,"Orichalc Sentinel is 30-40 percent wider than NM regular mean")

func envelope(enemy: Dictionary) -> Rect2:
	var rect: Rect2 = measured_bounds[int(enemy.kind)]
	var margin := Vector2(14,8) if enemy.kind == 7 else Vector2(10,6)
	return Rect2(Vector2(enemy.target)+rect.position-margin,rect.size+margin*2)

func check_formation(g) -> void:
	var active: Array = g.enemies.filter(func(e):return not e.get("nm_waiting",false))
	expect(active.size() <= 16,"At most twelve rear enemies and four tanks admitted")
	for enemy in active:
		var a := envelope(enemy)
		expect(a.position.x >= 20 and a.end.x <= g.W-20 and a.position.y >= 130,"Whole moving silhouette inside responsive gameplay lanes kind=%d slot=%d bounds=%s width=%.1f" % [int(enemy.kind),int(enemy.nm_formation_slot),a,g.W])
		expect(a.end.y <= 716 and g.PLAYER_Y-34-a.end.y >= 90,"Clear corridor before player nose")
		for other in active:
			if is_same(enemy,other): continue
			var b := envelope(other)
			expect(not a.intersects(b),"Motion envelopes do not overlap")
			if enemy.kind == 7 and other.kind != 7: expect(a.position.y-b.end.y >= 50,"Tank silhouette physically leads rear rows")
			if a.position.y < b.end.y and b.position.y < a.end.y:
				expect(maxf(b.position.x-a.end.x,a.position.x-b.end.x) >= 32,"Horizontal silhouette gap >=32 native px")
			if a.position.x < b.end.x and b.position.x < a.end.x:
				expect(maxf(b.position.y-a.end.y,a.position.y-b.end.y) >= 50,"Vertical silhouette gap >=50 native px")

func formation_tests() -> void:
	for number in [56,61,66,70]:
		var normal := traced(number)
		var debug := traced(number)
		normal.start_level()
		if normal.state == "shop": press(normal,KEY_ENTER)
		launch_default(debug,number)
		for g in [normal,debug]:
			seed(550000+number)
			g.invulnerable = 1000
			for frame in range(601): g.step(1.0/60)
			expect(g.waves_spawned == 2 and g.enemies.size() == 2*g.enemies_per_wave(),"Two logical waves retain every designed enemy %d" % number)
			expect(g.enemies.any(func(e):return e.get("nm_waiting",false)),"Overflow retained as same-wave subformations")
			expect(g.state == "playing" and g.level == number,"No early boss or completion while queue remains")
		expect(normal.enemies == debug.enemies,"Normal/debug use identical admission and movement")
		var expected: int = debug.enemies.size()
		var cohorts := 0
		while not debug.enemies.is_empty() and cohorts < 8:
			COMBAT.admit_formation(debug)
			debug.update_enemies(3.0)
			check_formation(debug)
			for i in range(debug.enemies.size()-1,-1,-1):
				if not debug.enemies[i].get("nm_waiting",false): debug.apply_enemy_weapon_damage(i,100000,6)
			cohorts += 1
		expect(debug.enemies.is_empty() and debug.kills == expected and debug.waves_spawned == 2,"All tickets die/count once; no extra campaign waves")
		normal.free()
		debug.free()
	var g := traced(56)
	launch_default(g,56)
	var waiting := g.enemies.filter(func(e):return e.get("nm_waiting",false))
	var hp: float = waiting[0].hp
	g.fire_weapon()
	g.update_bullets(.6)
	expect(waiting[0].hp == hp,"Fast swept Plasma cannot hit queued offscreen enemies")
	g.free()

func plasma_tests() -> void:
	for fps in [30,60,144,240]:
		for rate in [0,2,4]:
			var g := traced(56)
			g.rate_level = rate
			g.bindings[2] = KEY_J
			var interval: float = (.34-rate*.05)/.8
			var launch_times: Array[float] = []
			hold(KEY_J,true)
			g.update_player(0)
			launch_times.append(0)
			expect(is_equal_approx(g.fire_clock,interval),"New Plasma interval derived from real ROF timer")
			var peak := 0
			for frame in range(1,fps*10):
				var before: int = g.plasma_shot_sequence
				g.update_player(1.0/fps)
				if g.plasma_shot_sequence > before: launch_times.append(frame/float(fps))
				peak = maxi(peak,g.player_bullets.size())
				g.update_bullets(1.0/fps)
			for i in range(1,launch_times.size()): expect(absf(launch_times[i]-launch_times[i-1]-interval) <= 1.0/fps+.0001,"Rhythmic Plasma within one render frame")
			expect(absi(launch_times.size()-ceili(10/interval)) <= 1 and peak <= 5,"Ten-second held FIRE count and cap")
			cadence.append({"fps":fps,"rof":rate,"interval":interval,"shots_10s":launch_times.size(),"peak_projectiles":peak})
			hold(KEY_J,false)
			var count: int = g.plasma_shot_sequence
			g.update_player(1)
			expect(g.plasma_shot_sequence == count,"Release stops new Plasma shots")
			hold(KEY_J,true)
			g.update_player(5)
			count = g.plasma_shot_sequence
			g.update_player(0)
			expect(g.plasma_shot_sequence == count,"Long frame cannot cause a catch-up burst")
			hold(KEY_J,false)
			g.free()

func homing_spacing_test() -> void:
	var g := traced(56)
	launch_default(g,56)
	g.enemies.clear()
	for i in range(20):
		var enemy := target(9,1000,Vector2(100+(i%5)*125,260+int(i/5)*70))
		enemy.nm_formation_slot = i
		enemy.nm_homing_clock = 0.0
		g.enemies.append(enemy)
	for frame in range(360):
		var pending: Array = g.enemies.map(func(e): return bool(e.get("nm_fire_pending",false)))
		g.update_enemies(1.0/60)
		for i in range(g.enemies.size()):
			if pending[i] and not g.enemies[i].get("nm_fire_pending",false): homing_launches.append(frame/60.0)
		g.invulnerable = 1000
		g.update_bullets(1.0/60)
		expect(COMBAT.homing_count(g) <= 4,"Many Serpents preserve global cap")
	expect(homing_launches.size() >= 4,"Stress actually emits homing shots")
	for i in range(1,homing_launches.size()): expect(homing_launches[i]-homing_launches[i-1] >= .3-.0001,"Global launch staggering >=.3 seconds")
	g.free()

func ability_tests() -> void:
	var g := traced(1)
	g.save_campaign_checkpoint("playing")
	var original := FileAccess.get_file_as_bytes(g.campaign_save_path())
	launch_default(g,56)
	expect(g.brimstone_unlocked and g.brimstone_level == 1 and g.brimstone_charge == 0,"Default F2 NM prerequisite grants isolated L1 at 0%")
	expect(g.COMBAT_PROGRESS.hud_label(g) == "BRIMSTONE 0%","Default percentage HUD label")
	for i in range(50):
		g.enemies.assign([target(6,1,Vector2(360,500))])
		g.apply_direct_weapon_damage(0,21.6,3,"plasma",false)
	expect(g.brimstone_charge == 50 and g.COMBAT_PROGRESS.hud_label(g).contains("READY"),"Legitimate credited deaths fill percentage charge")
	press(g,KEY_T)
	expect(g.brimstone_active and g.brimstone_time == 4 and g.brimstone_charge == 0,"T activates standard L1, no trial override")
	press(g,KEY_R)
	expect(g.ability_time == 2,"Shield remains independently on R")
	g.update_brimstone_skill(4)
	expect(not g.brimstone_active and g.brimstone_unlocked,"Active expires without losing ownership or timed cooldown")
	g.get_debug_selector().disable_brimstone = true
	g.debug_selected_level = 56
	g.get_debug_selector().launch()
	expect(not g.brimstone_unlocked and not g.activate_brimstone(),"Only explicit disable removes debug NM ownership")
	g.get_debug_selector().disable_brimstone = false
	g.get_debug_selector().test_brimstone = true
	g.get_debug_selector().launch()
	expect(g.brimstone_unlocked and g.brimstone_charge == 50,"Explicit ready option preserves immediate testing")
	expect(FileAccess.get_file_as_bytes(g.campaign_save_path()) == original,"Debug ownership/charge never modifies real checkpoint")
	g.get_debug_selector().restore()
	expect(g.level == 1 and not g.brimstone_unlocked,"Exiting debug restores locked original profile")
	g.free()
	g = traced(56)
	g.brimstone_level = 3
	g.brimstone_charge = 17
	g.save_campaign_checkpoint("playing")
	g.continue_campaign()
	expect(g.brimstone_unlocked and g.brimstone_level == 3 and g.brimstone_charge == 17,"Normal save/load preserves earned tier and charge")
	g.invulnerable = 0
	g.take_damage()
	expect(g.brimstone_unlocked and g.brimstone_level == 3 and g.brimstone_charge == 17,"Normal death downgrade preserves skill ownership")
	launch_default(g,4)
	expect(g.brimstone_unlocked and g.brimstone_level == 3,"An actually earned skill stays owned even in an earlier debug region")
	g.free()

func actual_continuation() -> void:
	var g := traced(1)
	g.save_campaign_checkpoint("playing")
	var original := FileAccess.get_file_as_bytes(g.campaign_save_path())
	launch_default(g,55,true)
	g.apply_debug_weapon(4)
	var activated := false
	var charged := false
	for frame in range(600*60):
		if g.brimstone_charge > 0: charged = true
		if g.brimstone_charge == 50 and not activated:
			press(g,KEY_T)
			activated = g.brimstone_active
		if g.state in ["shop","nm_map","city_select","mission_briefing"]: press(g,KEY_ENTER)
		drive(g,frame)
		if g.level == 57 and g.state == "playing" and g.waves_spawned > 0: break
	release_controls()
	expect(g.level == 57 and g.state == "playing","Real weapons/input complete 55, 56, boss/rewards/Shop and enter 57")
	expect(charged and activated and g.brimstone_unlocked and g.brimstone_level >= 1,"Earned charge/T activation persists through actual next-city transition")
	expect(FileAccess.get_file_as_bytes(g.campaign_save_path()) == original,"Full debug gameplay keeps original save bytes")
	progression = g.journal.duplicate(true)
	g.free()

func capture(g, label_text: String) -> void:
	if not visual: return
	g.reparent(playfield)
	var protection: float = g.invulnerable
	g.invulnerable = 0 # Keep the ship visible rather than its QA protection blink.
	g.queue_redraw()
	for frame in range(3): await RenderingServer.frame_post_draw
	surface.get_texture().get_image().save_png(output.path_join(label_text+".png"))
	g.invulnerable = protection
	var report := FileAccess.open(output.path_join(label_text+".json"),FileAccess.WRITE)
	report.store_string(JSON.stringify({"level":g.level,"time":g.level_time,"waves":g.waves_spawned,"enemies":g.enemies,"player_bullets":g.player_bullets,"brimstone_unlocked":g.brimstone_unlocked,"brimstone_level":g.brimstone_level,"brimstone_charge_percent":g.brimstone_charge*2,"brimstone_active":g.brimstone_active,"hud_label":g.COMBAT_PROGRESS.hud_label(g)},"\t"))
	report.close()

func capture_size_pair(g, label_text: String) -> void:
	ENEMY_VISUALS.capture_original_size = true
	await capture(g,label_text+"-before")
	ENEMY_VISUALS.capture_original_size = false
	await capture(g,label_text+"-after")

func visual_tests() -> void:
	if not visual: return
	surface = SubViewport.new()
	surface.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(surface)
	playfield = SubViewport.new()
	playfield.size = Vector2i(960,1280)
	playfield.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(playfield)
	presentation = TextureRect.new()
	presentation.texture = playfield.get_texture()
	presentation.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	surface.add_child(presentation)
	for size in [Vector2i(1280,720),Vector2i(1920,1080),Vector2i(720,1280)]:
		surface.size = size
		var scale_factor := minf(size.x/960.0,size.y/1280.0)
		presentation.position = (Vector2(size)-Vector2(960,1280)*scale_factor)/2
		presentation.size = Vector2(960,1280)*scale_factor
		var suffix := "%dx%d" % [size.x,size.y]
		for number in [56,61,66,70]:
			var g := traced(1)
			launch_default(g,number)
			g.apply_debug_weapon(4)
			g.reparent(playfield)
			for frame in range(391):
				g.invulnerable = 1000
				g.step(1.0/60)
				if number == 56: await get_tree().process_frame
			expect(g.enemies.size() == g.enemies_per_wave()*2 and g.waves_spawned == 2,"Rendered city retains every wave enemy")
			check_formation(g)
			var initial_actors: Array = g.enemies.duplicate(true)
			await capture_size_pair(g,"level%d-wave2-%s" % [number,suffix])
			if number == 56:
				for frame in range(6000):
					drive(g,frame)
					if g.brimstone_charge >= 20: break
				release_controls()
				expect(g.brimstone_charge >= 20 and g.brimstone_unlocked,"Rendered charge earned by actual weapon kills")
				await capture(g,"ohrid56-brimstone-charge-"+suffix)
			g.free()
			if number == 56:
				var normal := traced(56)
				normal.brimstone_charge = 0
				normal.save_campaign_checkpoint("playing")
				normal.continue_campaign()
				for frame in range(391):
					normal.invulnerable = 1000
					normal.step(1.0/60)
				expect(normal.enemies == initial_actors,"Rendered normal Continue and default F2 have identical wave2 actors")
				await capture(normal,"normal56-wave2-"+suffix)
				normal.free()
		if suffix == "1280x720":
			for number in [7,27]: # Standard Croatian line and Bosnian Coral Colossus line.
				var regional := traced(1)
				launch_default(regional,number)
				for frame in range(391):
					regional.invulnerable = 1000
					regional.step(1.0/60)
				await capture_size_pair(regional,"level%d-armored-wave" % number)
				regional.free()
			var survival := traced(1)
			launch_default(survival,51)
			survival.enemies.clear()
			for i in range(65):
				var kind: int = [0,1,2,3,4,5][i%6]
				var x := 55.0+float(i%10)*86.0
				var y := 150.0+float(int(i/10))*105.0
				var enemy := target(kind,5.0,Vector2(x,y))
				if kind == 4: enemy.armor_left = 3
				survival.enemies.append(enemy)
			await capture_size_pair(survival,"podgorica-survival-65")
			survival.free()
		var demo := traced(1)
		launch_default(demo,56)
		demo.apply_debug_weapon(4)
		demo.rate_level = 4
		demo.invulnerable = 1000
		for frame in range(391): demo.step(1.0/60)
		hold(KEY_SPACE,true)
		demo.update_player(0)
		for frame in range(42):
			demo.update_player(1.0/240)
			demo.update_bullets(1.0/240)
		expect(demo.player_bullets.size() == 2,"Capture two distinct fast traveling Plasma bolts")
		await capture(demo,"plasma-distinct-shots-"+suffix)
		release_controls()
		demo.free()
		demo = traced(1)
		launch_default(demo,55,true)
		demo.apply_debug_weapon(4)
		var activated := false
		for frame in range(12000):
			if demo.level == 56 and demo.state == "playing" and demo.brimstone_charge == 50:
				demo.apply_debug_weapon(4)
				press(demo,KEY_T)
				activated = demo.brimstone_active
				break
			drive(demo,frame)
		release_controls()
		expect(activated,"Rendered T activation in 56 after genuine 55/56 kill charge")
		await capture(demo,"ohrid56-brimstone-active-"+suffix)
		demo.get_debug_selector().open()
		await capture(demo,"f2-default-options-"+suffix)
		demo.free()
		for population in [10,40,65]:
			var g := traced(1)
			launch_default(g,56)
			g.apply_debug_weapon(4)
			g.rate_level = 4
			g.reparent(playfield)
			g.enemies.clear()
			g.waves_spawned = 2
			for i in range(population):
				var enemy := target(6+i%4,10000,Vector2(65+(i%10)*65,190+int(i/10)*73))
				enemy.nm_formation_slot = i
				enemy.nm_homing_clock = 0.0
				g.enemies.append(enemy)
			var times: Array[float] = []
			hold(KEY_SPACE,true)
			for frame in range(120):
				var begin := Time.get_ticks_usec()
				g.invulnerable = 1000
				g.step(1.0/60)
				await get_tree().process_frame
				times.append(float(Time.get_ticks_usec()-begin)/1000)
			release_controls()
			var total := 0.0
			for time in times: total += time
			times.sort()
			expect(g.enemies.size() == population,"Stress population remains alive and visible")
			performance.append({"resolution":suffix,"enemies":population,"fps":120000/total,"p95_ms":times[114],"homing_count":COMBAT.homing_count(g)})
			g.free()

func run() -> void:
	output = "res://build/enemy-size-qa"
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(output))
	measure_art()
	formation_tests()
	plasma_tests()
	homing_spacing_test()
	ability_tests()
	actual_continuation()
	await visual_tests()
	var report := FileAccess.open(output.path_join("visual-report.json" if visual else "headless-report.json"),FileAccess.WRITE)
	report.store_string(JSON.stringify({"checks":checks,"failures":failures,"silhouettes":measured_bounds,"visual_widths":visual_widths,"visual_scales":ENEMY_VISUALS.SCALE_BY_KIND,"croatian_tank_scale":ENEMY_VISUALS.CROATIAN_TANK_SCALE,"cadence":cadence,"homing_launches":homing_launches,"progression":progression,"performance":performance},"\t"))
	print("NM READABILITY QA: %d checks, %d failures" % [checks,failures])
	get_tree().quit(1 if failures else 0)
