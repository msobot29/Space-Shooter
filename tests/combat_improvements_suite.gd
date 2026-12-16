extends "res://tests/gameplay_polish_suite.gd"
const COMBAT = preload("res://macedonia_combat.gd")
var surface: SubViewport
var playfield: SubViewport
var presentation: TextureRect

func capture(g, name: String) -> void:
	if not visual: return
	g.reparent(playfield)
	g.queue_redraw()
	# The native playfield texture is sampled by a second viewport. Let both
	# render passes settle; a single frame can capture the preceding fixture.
	for frame in range(3): await RenderingServer.frame_post_draw
	surface.get_texture().get_image().save_png(output.path_join(name+".png"))

func plasma_tests() -> void:
	for rate in range(5):
		var g := game()
		g.plasma_cannon_active = true
		g.rate_level = rate
		hold(KEY_SPACE,true)
		g.update_player(0)
		expect(is_equal_approx(g.fire_clock,(.34-rate*.05)/.8),"Fast Plasma ROF tier %d" % rate)
		expect(is_equal_approx(g.player_bullets[0].damage,21.6),"Plasma base damage scaled once")
		expect(is_equal_approx(g.player_bullets[0].boss_damage,21.6),"Plasma boss damage scaled consistently")
		expect(is_equal_approx(g.player_bullets[0].velocity.length(),4059),"Plasma keeps high speed")
		hold(KEY_SPACE,false)
		g.free()
	for fps in [30,60,144,240]:
		for coated in [false,true]:
			var g := game()
			g.plasma_cannon_active = true
			g.brimstone_active = coated
			g.brimstone_time = 4.0 if coated else 0.0
			g.enemies.assign([target(6,100,Vector2(360,700))])
			g.fire_weapon()
			for frame in range(20): g.update_bullets(1.0/fps)
			expect(is_equal_approx(g.enemies[0].hp,100-21.6*(1.75 if coated else 1)),"Swept Plasma single hit + coating %s / %d FPS" % [coated,fps])
			g.free()

func formation_tests() -> void:
	for city in range(4):
		var g := game(52+city*5)
		g.nm_route.assign([0,1,2,3])
		COMBAT.spawn_wave(g)
		COMBAT.spawn_wave(g)
		for frame in range(240):
			for enemy in g.enemies:
				g.MACEDONIA.move_enemy(enemy,1.0/60)
			for a in g.enemies:
				if a.get("nm_waiting",false): continue
				expect(a.pos.x >= 32 and a.pos.x <= g.W-32 and a.pos.y <= 680,"Formation enters vertically inside safe lanes")
				for b in g.enemies:
					if b.get("nm_waiting",false): continue
					if is_same(a,b): continue
					if a.kind == 7 and b.kind != 7: expect(a.pos.y > b.pos.y+60,"Tank physically leads weak units")
					expect(a.pos.distance_to(b.pos) >= 64,"Formation core spacing")
		g.free()

func homing_tests() -> void:
	var g := game()
	g.player_x = 650
	var serpent := target(9,100,Vector2(360,400))
	serpent.nm_homing_clock = 0.0
	g.enemies.append(serpent)
	COMBAT.update_serpent(g,serpent,0)
	expect(serpent.nm_fire_pending and is_equal_approx(serpent.nm_fire_warning,.3),"Serpent telegraphs for .3 seconds")
	COMBAT.update_serpent(g,serpent,.299)
	expect(g.radial_bullets.is_empty(),"No shot before telegraph")
	COMBAT.update_serpent(g,serpent,.0011)
	expect(g.radial_bullets.size() == 1,"Telegraph launches one orb")
	var shot: Dictionary = g.radial_bullets[0]
	expect(is_equal_approx(shot.velocity.length(),171.6),"Homing 65% standard bullet speed")
	var angle: float = shot.velocity.angle()
	COMBAT.steer_homing(g,shot,.1)
	expect(absf(wrapf(shot.velocity.angle()-angle,-PI,PI)) <= deg_to_rad(7)+.00001,"Homing maximum 70 degrees/sec")
	g.game_paused = true
	var remaining: float = shot.homing_remaining
	COMBAT.steer_homing(g,shot,10)
	expect(shot.homing_remaining == remaining,"Pause preserves tracking timer")
	g.game_paused = false
	COMBAT.steer_homing(g,shot,1.1)
	expect(is_zero_approx(shot.homing_remaining),"Tracking expires at 1.2 sec")
	angle = shot.velocity.angle()
	g.player_x = 20
	COMBAT.steer_homing(g,shot,1)
	expect(is_equal_approx(angle,shot.velocity.angle()),"Ballistic after timeout")
	for i in range(12): COMBAT.fire_enemy(g,Vector2(360,425),9)
	expect(COMBAT.homing_count(g) == 4,"Hard cap four active homing orbs")
	g.radial_bullets.clear()
	COMBAT.fire_enemy(g,Vector2(-40,300),9)
	expect(g.radial_bullets.is_empty(),"No offscreen homing launch")
	COMBAT.fire_enemy(g,Vector2(360,425),6)
	expect(g.radial_bullets.size() == 2 and not g.radial_bullets[0].get("homing",false),"Abyssal Ray retains paired ballistic shots")
	g.radial_bullets.clear()
	COMBAT.fire_enemy(g,Vector2(360,425),9)
	shot = g.radial_bullets[0]
	g.lives = 0
	COMBAT.steer_homing(g,shot,.1)
	expect(shot.homing_remaining == 0,"Death cancels homing")
	g.free()

func arc_tests() -> void:
	for count in [1,3,6]:
		for extra in [0,8]:
			for coated in [false,true]:
				var g := game()
				g.arc_lightning_owned = true
				g.extra_bullet_level = extra
				g.brimstone_active = coated
				g.brimstone_time = 4.0 if coated else 0.0
				for i in range(count): g.enemies.append(target(6,100,Vector2(360+i*45,600-i*35)))
				g.fire_weapon()
				var hits := 0
				var total := 0.0
				for enemy in g.enemies:
					if enemy.hp < 100: hits += 1
					total += 100-enemy.hp
				var expected := 8.0 if count == 1 else 18.5
				expect(hits == mini(count,3),"Arc max three distinct targets per pulse")
				expect(is_equal_approx(total,expected*(1.75 if coated else 1)),"Arc visible chain damage / coating applied once")
				var branches := 0
				for effect in g.arc_lightning_effects:
					if not effect.get("impact",false): branches += 1
				expect(branches == hits,"Visible branches match actual damage targets")
				g.update_bullets(.15)
				g.update_effects(.15)
				expect(g.player_bullets.is_empty() and g.arc_lightning_effects.is_empty(),"Pulse disappears within .15 seconds")
				g.free()
	var g := game()
	g.arc_lightning_owned = true
	g.enemies.assign([target(6,100,Vector2(50,700)),target(6,100,Vector2(g.player_x,130)),target(6,100,Vector2(g.player_x,g.PLAYER_Y+20))])
	g.fire_weapon()
	expect(g.enemies.all(func(e):return e.hp == 100),"No map-wide, sideways or backward autoaim")
	expect(g.arc_lightning_effects.size() == 1 and g.arc_lightning_effects[0].get("empty",false),"No-target forward electrical pulse")
	g.free()

func evasion_tests() -> void:
	for fps in [30,60,144]:
		var g := game()
		g.invulnerable = 0
		g.ability_time = 0
		COMBAT.fire_enemy(g,Vector2(360,640),9)
		for frame in range(fps*4):
			# Move normally, then reverse after tracking expires instead of
			# remaining stationary against the right-hand arena boundary.
			var elapsed := (frame+1)/float(fps)
			g.player_x = clampf(360+g.BASE_SPEED*(elapsed if elapsed <= 1.2 else 2.4-elapsed),28,692)
			g.update_bullets(1.0/fps)
		expect(g.lives == 3,"Homing avoidable with base movement and no Shield at %d FPS" % fps)
		g.free()
	for protection in ["ability_time","god_mode"]:
		var g := game()
		g.set(protection,2.0 if protection == "ability_time" else true)
		COMBAT.fire_enemy(g,Vector2(360,700),9)
		g.radial_bullets[0].pos = Vector2(360,g.PLAYER_Y-10)
		g.update_bullets(.01)
		expect(g.lives == 3 and g.radial_bullets.is_empty(),"Existing protection absorbs homing: "+protection)
		g.free()

func lethal_arc_trial() -> void:
	var g := game(51)
	g.debug_run = true
	g.arc_lightning_owned = true
	g.COMBAT_PROGRESS.begin_trial(g)
	expect(g.activate_brimstone() and g.enemies.size() == 20,"Existing Level 51 trial starts with twenty enemies")
	for enemy in g.enemies:
		enemy.pos = enemy.target
		enemy.prev_pos = enemy.pos
		enemy.hp = 1.0
	for pulse in range(30):
		if g.enemies.is_empty(): break
		g.player_x = g.enemies[0].pos.x
		g.arc_lightning_cooldown = 0
		g.player_bullets.clear()
		g.fire_weapon()
		g.update_bullets(.15)
	expect(g.enemies.is_empty() and g.brimstone_trial_remaining == 0 and g.kills == 20,"Instant Arc chains and simultaneous splash count twenty distinct deaths")
	g.complete_survival()
	var score: int = g.score
	g.complete_survival()
	expect(g.state == "brimstone_complete" and g.score == score and g.level == 51,"Arc trial completion remains idempotent and never restarts")
	g.free()

func combat_visuals() -> void:
	if not visual: return
	for size in [Vector2i(1280,720),Vector2i(1920,1080),Vector2i(720,1280)]:
		surface.size = size
		var scale_factor := minf(size.x/960.0,size.y/1280.0)
		presentation.position = (Vector2(size)-Vector2(960,1280)*scale_factor)/2
		presentation.size = Vector2(960,1280)*scale_factor
		await get_tree().process_frame
		var suffix := "%dx%d" % [size.x,size.y]
		for count in [1,3,6]:
			var g := game()
			g.arc_lightning_owned = true
			for i in range(count): g.enemies.append(target(6,100,Vector2(360+i*45,600-i*35)))
			g.fire_weapon()
			await capture(g,"arc-%d-" % count+suffix)
			g.free()
		var formation := game(67)
		COMBAT.spawn_wave(formation)
		COMBAT.spawn_wave(formation)
		for enemy in formation.enemies: enemy.pos = enemy.target
		await capture(formation,"tank-front-"+suffix)
		formation.free()
		for weapon in ["brimstone-arc","plasma-impact","homing","tesla","prism"]:
			var demo := game()
			demo.enemies.assign([target(6,100,Vector2(360,600)),target(9,100,Vector2(430,540)),target(8,100,Vector2(500,490))])
			match weapon:
				"brimstone-arc":
					demo.arc_lightning_owned = true
					demo.brimstone_active = true
					demo.brimstone_time = 4
				"plasma-impact": demo.plasma_cannon_active = true
				"tesla": demo.nm_weapon = 1
				"prism": demo.nm_weapon = 2
				"homing":
					COMBAT.fire_enemy(demo,Vector2(360,500),9)
					demo.enemies[1].nm_fire_pending = true
					demo.enemies[1].nm_fire_warning = .2
			if weapon != "homing": demo.fire_weapon()
			if weapon in ["plasma-impact","tesla","prism"]: demo.update_bullets(.055 if weapon == "plasma-impact" else .4)
			await capture(demo,weapon+"-"+suffix)
			demo.free()
		for population in [10,40,65]:
			var g := game()
			g.reparent(playfield)
			g.invulnerable = 1000
			g.arc_lightning_owned = true
			for i in range(population): g.enemies.append(target(6+i%4,10000,Vector2(65+(i%10)*65,190+int(i/10)*73)))
			for enemy in g.enemies: enemy.nm_homing_clock = 0.0
			hold(KEY_SPACE,true)
			var times: Array[float] = []
			var prior := Time.get_ticks_usec()
			for frame in range(120):
				g.level_time += 1.0/60
				g.update_player(1.0/60)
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
			expect(g.enemies.size() == population,"Stress keeps entire enemy population alive")
			performance.append({"resolution":suffix,"enemies":population,"fps":120000/total,"p95_ms":times[114],"homing_orbs":COMBAT.homing_count(g)})
			hold(KEY_SPACE,false)
			g.free()

func run() -> void:
	output = "res://build/combat-improvements-qa"
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(output))
	plasma_tests()
	formation_tests()
	homing_tests()
	evasion_tests()
	arc_tests()
	lethal_arc_trial()
	if visual:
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
	await combat_visuals()
	var report := FileAccess.open(output.path_join("visual-report.json" if visual else "headless-report.json"),FileAccess.WRITE)
	report.store_string(JSON.stringify({"checks":checks,"failures":failures,"performance":performance},"\t"))
	print("COMBAT IMPROVEMENTS QA: %d checks, %d failures" % [checks,failures])
	get_tree().quit(1 if failures else 0)
