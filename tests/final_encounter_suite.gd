extends "res://tests/serbia_suite.gd"
var evidence: Dictionary = {}

func final_game():
	var g = serbia_game(100)
	g.macedonia_white_orb_secured = true
	g.macedonia_white_orb_delivered = true
	g.start_level()
	return g

func finale_clock_tests() -> void:
	var g = final_game()
	g.invulnerable = 2000
	for frame in range(11999):
		g.step(.05)
		if frame%100 == 0:
			for i in range(g.enemies.size()-1,-1,-1): g.apply_enemy_weapon_damage(i,10000,6)
	expect(g.finale.phase == "siege" and absf(float(g.finale.siege_seconds)-599.95) < .00001,"Siege cannot finish before 600 active seconds")
	var time_before: float = g.finale.siege_seconds
	g.game_paused = true
	g.step(120)
	expect(g.finale.siege_seconds == time_before,"Pause excludes time")
	g.game_paused = false
	g.debug_level_menu = true
	g.step(120)
	expect(g.finale.siege_seconds == time_before,"F2 excludes time")
	g.debug_level_menu = false
	g.debug_weapon_menu = true
	g.step(120)
	expect(g.finale.siege_seconds == time_before,"F4 excludes time")
	g.debug_weapon_menu = false
	g.step(.05)
	expect(g.finale.phase == "hq" and g.finale.siege_seconds == 600.0,"Exactly 600 active seconds enter approved HQ message")
	expect(g.radial_bullets.is_empty() and g.enemies.is_empty(),"Transition clears damage and actors")
	var lives: int = g.lives
	g.invulnerable = 0
	g.take_damage()
	expect(g.lives == lives,"Radio is protected")
	g.step(80)
	expect(g.finale.phase == "hq" and g.finale.line == 1 and g.finale.head_seconds == 0,"One radio line per callback; cinematic time is not survival time")
	g.step(80)
	expect(g.finale.phase == "reveal","Approved HQ second line precedes reveal")
	g.step(4)
	expect(g.finale.phase == "head" and g.finale.head_seconds == 0,"Reveal duration excluded from head timer")
	g.invulnerable = 1000
	for frame in range(5999): g.step(.05)
	expect(g.finale.phase == "head" and absf(float(g.finale.head_seconds)-299.95) < .00001,"Head survival cannot finish before 300 active seconds")
	g.game_paused = true
	g.step(100)
	g.game_paused = false
	g.step(.05)
	expect(g.finale.phase == "delivery" and g.finale.head_seconds == 300,"Exactly 300 active seconds enter delivery once")
	evidence["timers"] = {"siege":g.finale.siege_seconds,"head":g.finale.head_seconds,"wave_sizes":g.finale.wave_sizes.duplicate()}
	g.free()

func wave_tentacle_tests() -> void:
	var g = final_game()
	g.invulnerable = 1000
	g.step(.01)
	expect(g.enemies.filter(func(e):return e.kind == 14).size() == 4,"Four original vulnerable tentacle sections")
	expect(g.enemies.filter(func(e):return e.kind != 14).size() == 10,"First normal wave contains ten")
	var victim: Dictionary = g.enemies.filter(func(e):return e.kind == 14)[0]
	var slot: int = victim.final_tentacle
	var i: int = g.enemies.find(victim)
	g.apply_enemy_weapon_damage(i,10000,6)
	expect(g.finale.phase == "siege" and not g.enemies.any(func(e):return int(e.get("final_tentacle",-1)) == slot),"Tentacle destruction never completes timed phase")
	for frame in range(79): g.step(.05)
	expect(not g.enemies.any(func(e):return int(e.get("final_tentacle",-1)) == slot),"Replacement waits through retraction")
	for frame in range(2): g.step(.05)
	expect(g.enemies.any(func(e):return int(e.get("final_tentacle",-1)) == slot and float(e.age) < .2),"Replacement emerges naturally from above")
	for wave in range(6):
		for index in range(g.enemies.size()-1,-1,-1):
			if g.enemies[index].kind != 14: g.apply_enemy_weapon_damage(index,10000,6)
		g.step(.01)
		var serial_before: int = g.finale.wave_serial
		for frame in range(199): g.step(.1)
		expect(g.finale.wave_serial == serial_before,"No overlapping wave during twenty-second rest")
		g.step(.100001)
		expect(g.finale.wave_serial == serial_before+1,"Next group after approximately twenty active seconds")
		var count: int = g.enemies.filter(func(e):return e.kind != 14).size()
		expect(count >= 10 and count <= 15,"Every group has ten to fifteen normal enemies")
		for bullet in g.radial_bullets: expect(bullet.velocity.x == 0 and bullet.velocity.y > 0 and not bullet.has("homing") and not bullet.has("nm_curve"),"All siege hostile trajectories remain downward")
	g.finale.siege_seconds = 590
	var previous: int = g.finale.wave_serial
	g.step(10)
	expect(g.finale.phase == "hq" and g.finale.wave_serial <= previous+1,"Near-end jump never admits hundreds of missed groups")
	g.free()

func beam_cinematic_tests() -> void:
	var g = final_game()
	var loadout: Array = [g.nm_weapon,g.plasma_cannon_active,g.arc_lightning_owned,g.damage_level]
	g.FINALE.transition(g,"head")
	for primary in range(7):
		g.apply_debug_weapon(primary)
		g.fire_weapon()
		g.update_bullets(.2)
		expect(g.finale.shield == 1000 and g.finale.health == 1000,"Ordinary weapon cannot deplete survival head bars")
	g.nm_weapon = loadout[0]
	g.plasma_cannon_active = loadout[1]
	g.arc_lightning_owned = loadout[2]
	g.damage_level = loadout[3]
	g.FINALE.transition(g,"delivery")
	g.step(100)
	expect(g.finale.line == 1 and g.finale.phase == "delivery","Pilot then Captain delivery lines")
	g.step(100)
	expect(g.finale.phase == "approach","Delivery precedes safe cinematic advance")
	g.step(3)
	expect(g.finale.phase == "battle" and is_equal_approx(g.finale.ship_y,g.H*.68),"Temporary forward position, horizontal controls retained")
	expect([g.nm_weapon,g.plasma_cannon_active,g.arc_lightning_owned,g.damage_level] == loadout,"Three-orb installation does not replace primary inventory")
	g.invulnerable = 1000
	for pulse in range(7):
		g.finale.cooldown = 0 # Isolate one pulse; production cadence tested below.
		g.player_x = g.FINALE.core(g).x
		expect(g.fire_weapon(),"Special beam pulse admitted")
		expect(not g.fire_weapon(),"No every-frame duplicate beam")
		for frame in range(59): g.step(.01)
		expect(g.finale.beam_hits == pulse,"Animation frames cannot damage early/repeatedly")
		g.step(.010001)
		expect(g.finale.shield == maxf(0,1000-(pulse+1)*150) and g.finale.health == maxf(0,1000-(pulse+1)*150),"Exactly 150 to BOTH bars per connected pulse")
	expect(g.finale.phase == "charge" and not g.finale.leviathan_destroyed and not g.final_campaign_completed,"Zero bars start sacrifice while creature stays alive")
	var saved_phase: String = g.finale.phase
	g.finish_run(true)
	expect(g.finale.phase == saved_phase and not g.final_campaign_completed,"Generic victory callback cannot bypass cinematic")
	g.step(100)
	expect(g.finale.phase == "charge" and g.finale.line == 1,"Captain then Crew final lines")
	g.step(100)
	expect(g.finale.phase == "ram","Ram begins only after Crew reply")
	var y_before: float = g.finale.ship_y
	g.step(1)
	expect(g.finale.ship_y < y_before and not g.finale.ship_destroyed,"Ship accelerates toward head while projecting wave")
	g.step(1.5)
	expect(g.finale.phase == "impact" and g.finale.ship_destroyed and g.finale.leviathan_destroyed,"Ship and leviathan are lost at impact")
	expect(not g.final_campaign_completed,"Impact alone is not persisted victory")
	var lives: int = g.lives
	g.take_damage()
	expect(g.lives == lives,"Sacrifice is not damage/respawn/Game Over")
	g.step(4)
	g.step(2.5)
	expect(g.finale.phase == "ending" and g.final_campaign_completed,"Completed cinematic enters memorial ending")
	var points: int = g.score
	g.FINALE.complete(g)
	g.FINALE.complete(g)
	expect(g.score == points,"Completion and rewards are idempotent")
	g.free()
	# Real firing cadence and miss path are separate from isolated pulse tests.
	g = final_game()
	g.FINALE.transition(g,"battle")
	g.invulnerable = 1000
	g.player_x = g.W*.5
	g.fire_weapon()
	for frame in range(239):
		g.step(.01)
		expect(not g.fire_weapon(),"Beam cadence blocks repeated successful starts")
	g.step(.02)
	expect(g.fire_weapon(),"Unlimited energy admits next pulse after cadence")
	g.player_x = 28
	var hits: int = g.finale.beam_hits
	g.step(.61)
	expect(g.finale.beam_hits == hits,"Disconnected pulse cannot deal damage")
	g.free()

func save_debug_orb_tests() -> void:
	var g = final_game()
	g.finale.siege_seconds = 590
	g.save_campaign_checkpoint("playing")
	g.continue_campaign()
	expect(g.finale.phase == "siege" and g.finale.siege_seconds == 0,"Normal Continue restarts whole encounter; no generous phase checkpoints")
	g.lives = 1
	g.invulnerable = 0
	g.take_damage()
	g.step(.01)
	expect(g.state == "gameover" and not g.final_campaign_completed,"Combat death is normal Game Over")
	g.retry_podgorica()
	expect(g.state == "playing" and g.finale.phase == "siege" and g.finale.siege_seconds == 0,"Retry cannot skip to weapon or sacrifice")
	var bytes := FileAccess.get_file_as_bytes(g.campaign_save_path())
	press(g,KEY_F2)
	var selector = g.get_debug_selector()
	for phase in range(9):
		selector.launch_final_phase(phase)
		expect(g.debug_session_active() and g.FINALE.active(g),"F2 phase shortcut uses actual encounter")
		expect(FileAccess.get_file_as_bytes(g.campaign_save_path()) == bytes,"F2 phase shortcut never changes real campaign save")
	selector.restore()
	expect(not g.debug_session_active() and FileAccess.get_file_as_bytes(g.campaign_save_path()) == bytes,"Return from F2 restores actual campaign")
	g.FINALE.transition(g,"impact")
	g.FINALE.transition(g,"ending")
	g.continue_campaign()
	expect(g.final_campaign_completed and g.finale.phase == "ending" and g.state == "final_ending","Completed Continue never restarts level 100")
	g.step(12)
	expect(g.awaiting_score_name,"Genuine ending permits normal high-score submission")
	g._on_score_name_submitted("FINALE QA")
	var score_count: int = g.high_scores.size()
	g.continue_campaign()
	g.step(12)
	expect(g.final_high_score_submitted and not g.awaiting_score_name and g.high_scores.size() == score_count,"Completed Continue cannot submit the same final score twice")
	press(g,KEY_P)
	expect(g.game_paused,"Final cinematic/ending keeps pause controls")
	press(g,KEY_P)
	expect(not g.game_paused,"Final pause resumes through established binding")
	g.free()
	g = traced(71)
	g.nm_completed = 3
	g.nm_route.assign([0,1,2,3])
	g.macedonia_white_orb_secured = false
	g.macedonia_white_orb_delivered = false
	g.start_level(true)
	g.step(g.BOSS_INTRO_SECONDS+.01)
	g.boss_shield_hp = 0
	g.boss_shields = 0
	g.boss.hp = 1
	g.apply_boss_weapon_damage({"boss_damage":10.0})
	g.step(.01)
	expect(g.drops.filter(func(d):return d.get("orb_id",0) == 3).size() == 1,"Orichalc Sovereign drops exactly ONE third white orb")
	g.ORB_PROGRESS.drop(g,Vector2(450,350))
	expect(g.drops.filter(func(d):return d.get("orb_id",0) == 3).size() == 1,"Repeated reward callback cannot duplicate orb")
	for drop in g.drops:
		if drop.get("orb_id",0) == 3: drop.pos.y = g.H+1
	g.update_pickups(0)
	expect(g.macedonia_white_orb_secured,"Third orb cannot be permanently lost offscreen")
	for frame in range(200):
		if g.state == "nm_orb_return": break
		g.step(.1)
	expect(g.state == "nm_orb_return" and not g.macedonia_white_orb_delivered,"Physical HQ delivery follows level 71 reward gate")
	g.game_paused = true
	g.step(30)
	expect(g.orb_delivery_elapsed == 0,"HQ return respects pause")
	g.game_paused = false
	g.step(12)
	expect(g.macedonia_white_orb_delivered and g.state == "sr_map" and g.level == 72,"Orb reaches Velebit before Serbia selection")
	g.continue_campaign()
	expect(g.macedonia_white_orb_secured and g.macedonia_white_orb_delivered,"Third orb collection and HQ delivery survive Continue")
	expect(g.SR_FLOW.origin(g).is_equal_approx(g.GEOGRAPHY.hq_position()),"Following flight departs from HQ after delivery")
	var cfg := ConfigFile.new()
	cfg.load(g.campaign_save_path())
	cfg.erase_section_key("campaign","macedonia_white_orb_secured")
	cfg.erase_section_key("campaign","macedonia_white_orb_delivered")
	var decoded: Dictionary = g.decode_campaign_save(cfg)
	expect(decoded.macedonia_white_orb_secured and decoded.macedonia_white_orb_delivered,"Legacy completed Guardian save recovers omitted reward without replay")
	g.free()

func run() -> void:
	output = "res://build/finale-qa"
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(output))
	finale_clock_tests()
	wave_tentacle_tests()
	beam_cinematic_tests()
	save_debug_orb_tests()
	var g = final_game()
	g.step(.01)
	g.invulnerable = 0
	var lives_before: int = g.lives
	press(g,KEY_R)
	g.radial_bullets.append({"pos":Vector2(g.player_x,g.PLAYER_Y),"velocity":Vector2(0,215),"final_downward":true})
	g.update_bullets(.01)
	expect(g.ability_time > 0 and g.lives == lives_before,"R shield protects against real final encounter projectiles")
	g.brimstone_charge = 50
	expect(g.activate_brimstone(),"Existing kill-charged BRIMSTONE remains available during siege")
	g.ability_time = 0
	g.invulnerable = 0
	g.take_damage()
	expect(g.lives == lives_before-1 and is_equal_approx(g.player_x,g.W*.5) and is_equal_approx(g.PLAYER_Y,g.H*.8),"Final combat preserves normal death, respawn and approved lower position")
	g.FINALE.transition(g,"head")
	for pattern in range(5):
		g.finale.attack_index = pattern
		g.finale.attack_clock = 0
		g.finale.warning = 0
		g.FINALE.attacks(g,.01)
		expect(g.finale.salvo.size() == 5 and g.finale.warning > 0,"Head attack leaves two lanes empty and warns before damage")
		g.radial_bullets.clear()
		g.FINALE.attacks(g,1.15)
		expect(g.radial_bullets.all(func(b):return b.velocity.x == 0 and b.velocity.y == 275),"Every final head pattern travels straight down")
	g.free()
	var memorial := preload("res://final_encounter_art.gd").memorial_music()
	expect(memorial.data.size() == 24*22050*2 and memorial.loop_end == 24*22050,"Original quiet memorial music generates a valid looping stream")
	var file := FileAccess.open(output.path_join("headless-report.json"),FileAccess.WRITE)
	file.store_string(JSON.stringify({"checks":checks,"failures":failures,"evidence":evidence},"\t"))
	print("FINAL ENCOUNTER QA: %d checks, %d failures" % [checks,failures])
	get_tree().quit(1 if failures else 0)
