extends SceneTree
const CONTENT = preload("res://brimstone.gd")
class Fixture extends "res://main.gd":
	var profile := ""
	var mode := "soak"
	var target_x := 360.0
	var pilot_clock := 0.0
	var births: Array = []
	var peak_burst := 0
	var last_update_ms := 0.0
	func _ready() -> void: pass
	func _process(delta: float) -> void:
		var started := Time.get_ticks_usec()
		super._process(delta)
		last_update_ms = float(Time.get_ticks_usec()-started)/1000.0
	func campaign_save_path() -> String: return profile.path_join("campaign_save.cfg")
	func take_damage() -> void:
		if mode != "soak": super.take_damage()
	func emit_survival_burst() -> void:
		var serial := survival_spawn_serial
		super.emit_survival_burst()
		peak_burst = maxi(peak_burst,survival_spawn_serial-serial)
		for enemy in enemies:
			if int(enemy.get("horde_serial",-1)) >= serial:
				births.append({"time":level_time,"kind":int(enemy["kind"]),"serial":int(enemy["horde_serial"]),
					"warned":bool(enemy["horde_warned"]),"hp":int(enemy["hp"]),"left":float(enemy["side"])<0,
					"slot":int(enemy["horde_slot"]),"start":enemy["start"]})
	func key_down(action: int) -> bool:
		if mode == "soak": return false
		if action == 0: return target_x < player_x-5.0
		if action == 1: return target_x > player_x+5.0
		if action == 2: return fposmod(level_time,0.18)<0.115
		return false
	func update_player(delta: float) -> void:
		if mode == "soak": return
		pilot_clock -= delta
		if pilot_clock <= 0:
			pilot_clock = 0.12
			var xs: Array = []
			for shot in radial_bullets:
				if Vector2(shot["pos"]).y < PLAYER_Y+28: xs.append(Vector2(shot["pos"]).x)
			var closest := INF
			for sample in range(43):
				var candidate := clampf(28.0+float(sample)*16.0,28,692)
				var safe := true
				for x in xs:
					if absf(candidate-float(x)) < 40: safe = false
				if safe and absf(candidate-player_x) < closest:
					closest = absf(candidate-player_x)
					target_x = candidate
		# Fixed QA loadout only: production pickups and weapon logic are unchanged.
		arc_lightning_owned = mode == "arc"
		plasma_cannon_active = mode == "plasma"
		super.update_player(delta)

var checks := 0
var failures := 0
var number := 0
var report: Dictionary = {}
func expect(ok: bool, label: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		print("FAIL: ",label)
func game():
	number += 1
	var instance := Fixture.new()
	instance.profile = ProjectSettings.globalize_path("res://build/horde-qa/profile-%d-%d" % [Time.get_ticks_usec(),number])
	DirAccess.make_dir_recursive_absolute(instance.profile)
	instance.reset_bindings()
	instance.score_name_field = LineEdit.new()
	root.add_child(instance.score_name_field)
	instance.score_name_field.hide()
	instance.city_route.assign([0,1,2,3,4,5,6,8,9,7])
	instance.debug_run = true
	instance.brimstone_unlocked = true # Director-only replay fixture; first-unlock trial has its own suite.
	instance.brimstone_level = 1
	return instance
func dispose(instance) -> void:
	instance.score_name_field.free()
	instance.free()
func snapshot(instance) -> Dictionary:
	var data := {}
	for key in ["level_time","player_x","lives","score","scrap","speed_level","rate_level","extra_bullet_level","damage_level","arc_lightning_owned","plasma_cannon_active","enemies","player_bullets","radial_bullets","enemy_bullets","drops","destruction_effects","armor_fragments","coral_armor_sparks","coral_energy_flashes","brimstone_impacts","arc_lightning_effects"]:
		var value: Variant = instance.get(key)
		data[key] = value.duplicate(true) if value is Array or value is Dictionary else value
	return data
func simulate(mode: String) -> Dictionary:
	var instance = game()
	instance.mode = mode
	instance.speed_level = 4
	instance.rate_level = 4
	instance.extra_bullet_level = 8
	instance.damage_level = 6
	seed(7301)
	instance.start_podgorica()
	var phases: Array = []
	for phase in range(5): phases.append({"births":[0,0,0,0,0,0],"peak_active":0,"peak_visible":0,"peak_tanks":0,"peak_projectiles":0,"frames":0,"visible_sum":0,"empty_seconds":0.0})
	var prior := [0,0,0,0,0,0]
	var captures := {}
	var caps_ok := true
	var shots_ok := true
	var gap_ok := true
	var queue_ok := true
	var early_visible := 0
	var final_visible := 0
	var early_frames := 0
	var final_frames := 0
	var start := Time.get_ticks_usec()
	for frame in range(18002):
		var index: int = instance.survival_phase()-1
		var p: Dictionary = phases[index]
		for kind in range(6):
			p["births"][kind] += int(instance.survival_spawn_totals[kind])-int(prior[kind])
		prior = instance.survival_spawn_totals.duplicate()
		var visible: int = instance.survival_visible_count()
		var tanks := 0
		for enemy in instance.enemies:
			if int(enemy["kind"]) in CONTENT.TANK_KINDS: tanks += 1
		if visible > int(p["peak_visible"]): captures[index] = snapshot(instance)
		p["peak_active"] = maxi(p["peak_active"],instance.enemies.size())
		p["peak_visible"] = maxi(p["peak_visible"],visible)
		p["peak_tanks"] = maxi(p["peak_tanks"],tanks)
		p["peak_projectiles"] = maxi(p["peak_projectiles"],instance.radial_bullets.size()+instance.enemy_bullets.size())
		p["visible_sum"] += visible
		p["frames"] += 1
		if visible == 0 and instance.level_time > 3 and instance.state == "playing": p["empty_seconds"] += 1.0/30.0
		if instance.level_time >= 480 and instance.level_time < 540:
			early_visible += visible
			early_frames += 1
		elif instance.level_time >= 540 and instance.state == "playing":
			final_visible += visible
			final_frames += 1
		caps_ok = caps_ok and instance.enemies.size() <= int(CONTENT.ENEMY_CAPS[index]) and tanks <= int(CONTENT.TANK_CAPS[index])
		shots_ok = shots_ok and instance.radial_bullets.size()+instance.enemy_bullets.size() <= CONTENT.MAX_PROJECTILES
		queue_ok = queue_ok and instance.survival_spawn_queue.size() <= CONTENT.FORMATION_SLOTS and instance.survival_pending_wave.size() <= CONTENT.FORMATION_SLOTS
		var xs: Array = []
		for shot in instance.radial_bullets:
			if Vector2(shot["pos"]).y <= instance.PLAYER_Y+28: xs.append(Vector2(shot["pos"]).x)
		var gap: Vector2 = CONTENT.dodge_gap(xs)
		gap_ok = gap_ok and gap.y-gap.x >= 96-0.001
		if instance.state != "playing": break
		instance._process(1.0/30.0)
	var hp_ok := true
	var tank_order := true
	var warned := true
	var last_tank := -1
	var sides := [0,0]
	var early := 0
	var final := 0
	for birth in instance.births:
		var kind: int = birth["kind"]
		hp_ok = hp_ok and int(birth["hp"]) == instance.regular_enemy_hp(kind,25)
		sides[0 if birth["left"] else 1] += 1
		if kind in CONTENT.TANK_KINDS:
			tank_order = tank_order and kind != last_tank
			last_tank = kind
			warned = warned and birth["warned"]
		if float(birth["time"]) >= 480 and float(birth["time"]) < 540: early += 1
		if float(birth["time"]) >= 540: final += 1
	for p in phases:
		p["mean_visible"] = snappedf(float(p["visible_sum"])/maxi(p["frames"],1),0.01)
		p["empty_seconds"] = snappedf(p["empty_seconds"],0.001)
	expect(caps_ok and queue_ok,mode+": live caps, tank caps and queues bounded independently")
	expect(shots_ok and gap_ok,mode+": projectile budget and projected 96px dodge gap")
	expect(instance.peak_burst <= 6 and instance.survival_spawn_serial > 0,mode+": short six-unit bursts instead of full-wave frame spikes")
	expect(hp_ok and tank_order and warned,mode+": original HP, rare alternating tanks, full-wave warnings")
	# Vacancy admission depends on the pilot's kills. The now-faster Plasma changes
	# that distribution, while the director's scheduled tickets remain balanced.
	expect(sides[0] > 0 and sides[1] > 0 and (mode == "plasma" or float(mini(sides[0],sides[1]))/maxi(sides[0],sides[1]) > 0.65),mode+": both flanks active; non-Plasma admission balance unchanged")
	expect(instance.brimstone_trial_stage == 3 and instance.level_time == 600 and instance.survival_spawn_queue.is_empty(),mode+": exactly 600 active seconds to fire wave, discarding all outstanding spawn tickets")
	for index in range(5):
		expect(int(phases[index]["peak_visible"]) >= [20,28,37,45,55][index],mode+": measured visible horde reaches phase target %d" % (index+1))
	var capture_file := FileAccess.open("res://build/horde-qa/snapshots-%s.bin" % mode,FileAccess.WRITE)
	capture_file.store_var(captures)
	capture_file.close()
	var result := {"phases":phases,"spawned":instance.survival_spawn_serial,"kinds":instance.survival_spawn_totals,"waves":instance.waves_spawned,
		"lives":instance.lives,"kills":instance.kills,"state":instance.state,"elapsed":instance.level_time,"sides":sides,
		"last_phase_first60_births":early,"last60_births":final,"first_phase5_minute_mean_visible":float(early_visible)/maxi(early_frames,1),
		"final_minute_mean_visible":float(final_visible)/maxi(final_frames,1),"max_burst":instance.peak_burst,"cpu_seconds":float(Time.get_ticks_usec()-start)/1000000.0}
	print("HORDE MEASUREMENTS ",mode,": ",JSON.stringify(result))
	dispose(instance)
	return result
func test_contracts() -> void:
	var instance = game()
	seed(883)
	var expected_rng := randf()
	seed(883)
	instance.start_podgorica()
	expect(instance.HORDE_ATLAS.get_width() == 2048 and instance.HORDE_ATLAS.get_height() == 2048,"Original-art horde atlas is available without editor import or external assets")
	expect(is_equal_approx(randf(),expected_rng),"Director does not consume shared loot RNG")
	expect(instance.enemies.size() == 6 and instance.survival_spawn_queue.size() == 8 and instance.survival_last_wave["kinds"].size() == 14,"Initial phase-one assault uses the +15% ticket count in six-unit bursts")
	instance._process(0.17)
	expect(instance.enemies.size() == 12 and instance.survival_spawn_queue.size() == 2,"Second six-unit burst leaves only the final two tickets")
	instance._process(0.17)
	expect(instance.enemies.size() == 14 and instance.survival_spawn_queue.is_empty(),"Final initial-wave tickets are admitted after the third bounded burst")
	var slots := {}
	for index in range(72): slots[CONTENT.formation_point(index)] = true
	expect(slots.size() == 72,"72 unique formation positions remove the old sixteen-slot bottleneck")
	for phase in range(1,6):
		for sequence in range(12):
			var spec := CONTENT.wave_spec(phase,sequence,float((phase-1)*120),1)
			var minimum_sizes := [14,21,29,35,46]
			var maximum_sizes := [21,29,40,52,69]
			expect(spec["kinds"].size() >= minimum_sizes[phase-1] and spec["kinds"].size() <= maximum_sizes[phase-1],"Main-wave size meets scaled density target")
			expect(spec == CONTENT.wave_spec(phase,sequence,float((phase-1)*120),1),"Repeatable wave specification")
			for kind in spec["kinds"]: expect(kind in [0,1,2,3,4,5],"Only six existing enemy IDs")
	expect(CONTENT.wave_spec(5,0,550,1)["kinds"].size() == 69 and CONTENT.wave_spec(5,0,550,1)["interval"] < CONTENT.wave_spec(5,0,500,1)["interval"],"Scaled maximum scheduled pressure stays in the last ten percent and within formation capacity")
	instance.level_time = 540
	var before_final: float = instance.survival_fire_interval()
	instance.level_time = 600
	expect(instance.survival_fire_interval() < before_final and instance.survival_fire_interval() == 0.75,"Final ten percent independently and smoothly ramps fire density, never the per-enemy patterns")
	instance.enemies.clear()
	instance.survival_spawn_queue.clear()
	instance.survival_pending_wave.clear()
	instance.waves_spawned = 0
	instance.level_time = 360
	instance.survival_wave_clock = 0
	instance.prepare_survival_wave()
	var planned_left := 0
	for ticket in instance.survival_pending_wave:
		if ticket["left"]: planned_left += 1
	expect(absi(planned_left*2-instance.survival_pending_wave.size()) <= 1,"Scheduled waves retain balanced flank tickets independent of weapon speed")
	expect(instance.survival_warning and instance.enemies.is_empty(),"Armored assault announced before actual admission")
	instance.game_paused = true
	instance._process(100)
	instance.update_survival_director(100)
	expect(instance.level_time == 360 and instance.survival_wave_clock == 1.5 and instance.enemies.is_empty(),"Pause freezes both warnings and births")
	instance.game_paused = false
	instance.update_survival_director(1.5)
	expect(instance.enemies.size() == 6 and not instance.survival_spawn_queue.is_empty(),"Large warned wave emits a bounded burst and retains remaining tickets")
	instance.radial_bullets.clear()
	for index in range(24): instance.radial_bullets.append({"pos":Vector2(100,200+index),"velocity":Vector2(0,200)})
	var prior: Array = instance.radial_bullets.duplicate(true)
	instance.fire_bosnia_enemy_pattern(Vector2(400,300),5)
	expect(instance.radial_bullets == prior,"Projectile cap never removes existing bullets or emits partial salvos")
	instance.radial_bullets.clear()
	var original = game()
	original.level = 25
	for kind in range(6):
		original.radial_bullets.clear()
		instance.radial_bullets.clear()
		if kind >= 3:
			original.fire_bosnia_enemy_pattern(Vector2(300,250),kind)
			instance.fire_bosnia_enemy_pattern(Vector2(300,250),kind)
		else:
			original.fire_advanced_enemy_pattern(Vector2(300,250),kind)
			instance.fire_advanced_enemy_pattern(Vector2(300,250),kind)
		expect(original.radial_bullets == instance.radial_bullets,"Existing regular projectile geometry/velocity/color retained")
	instance.lives = 0
	instance._process(0.01)
	expect(instance.state == "gameover","Normal zero-life Game Over")
	instance.retry_podgorica()
	expect(instance.state == "shop" and instance.level_time == 0 and instance.enemies.is_empty() and instance.survival_spawn_queue.is_empty(),"Failed survival retry prepares in shop without horde spawns")
	var retry_key := InputEventKey.new()
	retry_key.keycode = KEY_ENTER
	retry_key.pressed = true
	instance._unhandled_key_input(retry_key)
	expect(instance.state == "playing" and instance.level_time == 0 and instance.enemies.size() == 6 and instance.survival_spawn_serial == 6,"Retry resets horde queues and begins the scaled first assault")
	dispose(original)
	dispose(instance)
func _initialize() -> void: call_deferred("run_tests")
func run_tests() -> void:
	test_contracts()
	for mode in ["soak","triple","arc","plasma"]: report[mode] = simulate(mode)
	var file := FileAccess.open("res://build/horde-qa/metrics.json",FileAccess.WRITE)
	file.store_string(JSON.stringify(report,"\t"))
	file.close()
	print("SURVIVAL DIRECTOR QA: ",checks," checks, ",failures," failures")
	quit(1 if failures else 0)
