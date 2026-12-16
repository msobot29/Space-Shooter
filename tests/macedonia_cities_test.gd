extends SceneTree
const NM = preload("res://macedonia.gd")
const SCENE = preload("res://macedonia_scenery.gd")
class Fixture extends "res://main.gd":
	var profile := ""
	func _ready() -> void: pass
	func campaign_save_path() -> String: return profile.path_join("campaign_save.cfg")
var checks := 0
var failures := 0
var serial := 0
var directory := ""
func expect(ok: bool, title: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		print("FAIL: ",title)
func game(id: int, block: int = 0):
	serial += 1
	var g := Fixture.new()
	g.profile = directory.path_join(str(serial))
	DirAccess.make_dir_recursive_absolute(g.profile)
	g.reset_bindings()
	g.score_name_field = LineEdit.new()
	root.add_child(g.score_name_field)
	g.score_name_field.hide()
	g.city_route.assign([0,1,2,3,4,5,6,8,9,7])
	var others := [0,1,2]
	others.erase(id)
	g.nm_route.assign(others.slice(0,block)+[id])
	g.nm_completed = block
	g.level = 52+block*5
	g.nm_story_done = true
	g.nm_weapons_unlocked = true
	g.brimstone_unlocked = true
	g.brimstone_level = 3
	g.state = "playing"
	return g
func dispose(g) -> void:
	g.score_name_field.free()
	g.free()
func clear_wave(g) -> void:
	for index in range(g.enemies.size()-1,-1,-1): g.apply_enemy_weapon_damage(index,10000,3)
	g.drops.clear()
func progression(id: int, block: int) -> void:
	var g = game(id,block)
	g.start_level()
	for stage in range(1,6):
		if g.state == "shop" and g.nm_shop_mode == "level":
			expect(id == 3,"Pre-level Skopje preparation")
			g.MAC_FLOW.leave_campaign_shop(g)
		expect(g.level == 51+block*5+stage and g.city_name() == NM.CITIES[id],"Five-level numbering/city block")
		var first := SCENE.prepare(id,stage)
		expect(first.layers.size() == 3 and first.vertices > 100,"Three populated cached parallax layers")
		expect(is_same(first,SCENE.prepare(id,stage)),"Stable mesh cache, no per-frame rebuild")
		for layer in first.layers: expect(layer.get_surface_count() == 1,"Valid triangulated scenery mesh")
		if stage == 5 and id == 3:
			expect(g.state == "boss_intro","One Skopje shop, then Guardian intro")
		else:
			clear_wave(g)
			g.level_time = g.WAVE_DELAY
			g._process(0)
			expect(g.waves_spawned == 2 and g.enemies.size() > 0,"Second normal wave, not survival")
			clear_wave(g)
			g._process(0)
		if stage < 5:
			expect(g.state == "intermission","Normal inter-level transition")
			g._process(g.LEVEL_TRANSITION_SECONDS+g.LEVEL_TITLE_SECONDS)
		else:
			g.drops.clear()
			if g.state == "pre_boss_shop_wait": g._process(g.PRE_BOSS_SHOP_DELAY_SECONDS)
			if id != 3:
				expect(g.state == "shop" and g.pre_boss_shop,"Existing preparation Shop")
				g.leave_pre_boss_shop()
			g._process(g.BOSS_INTRO_SECONDS)
			expect(g.boss_active and g.boss.name == NM.BOSSES[id],"City-bound boss at fifth mission")
			g.boss_shields = 0
			g.boss_shield_hp = 0
			g.boss.hp = 1
			g.player_bullets.assign([{"pos":Vector2(g.boss.pos)+Vector2(0,130),"velocity":Vector2(0,-1000),"boss_damage":10,"damage":10,"armor_damage":1}])
			g.update_bullets(.2)
			var score: int = g.score
			g.update_bullets(0)
			expect(g.boss.is_empty() and g.score == score,"Boss removed/rewarded once")
			for drop in g.drops: expect(drop.get("kind","") != "white_orb","No additional white orb")
			g._process(0)
			g.drops.clear()
			g._process(g.BOSS_REWARD_SECONDS)
			if id != 3:
				expect(g.state == "shop" and g.nm_shop_mode == "map","Miniboss reward gate precedes post-city shop")
				g.MAC_FLOW.leave_campaign_shop(g)
			expect(g.nm_completed == block+1 and g.state == ("sr_map" if id == 3 else "nm_map"),"Liberation returns to correct map/finale")
	dispose(g)
func weapons(id: int) -> void:
	for choice in range(7):
		for enhanced in [false,true]:
			var g = game(id,3 if id == 3 else 0)
			g.level += 4
			g.apply_debug_weapon(choice)
			g.state = "playing"
			g.launch_boss()
			g.brimstone_charge = 50
			if enhanced: expect(g.activate_brimstone(),"BRIMSTONE full-charge activation")
			var rounds := 0
			var phases := []
			while not g.boss.is_empty() and rounds < 2300:
				g.player_bullets.clear()
				g.arc_lightning_cooldown = 0
				g.player_x = g.boss.pos.x
				g.fire_weapon()
				if g.boss.is_empty(): break # Instant Arc pulse can defeat it on emission.
				for shot in g.player_bullets:
					shot.pos = Vector2(g.boss.pos)+Vector2(0,130)
					shot.velocity = Vector2(0,-1000)
				g.update_bullets(.2)
				g.update_brimstone_skill(.2)
				g.update_effects(.2)
				if not g.boss.is_empty():
					g.update_boss(0)
					if not phases.has(g.boss_phase): phases.append(g.boss_phase)
				rounds += 1
			expect(g.boss.is_empty() and g.score == 2500,"Full-HP boss/shields defeated by weapon%d enhanced%s city%d" % [choice,enhanced,id])
			expect(phases.size() == (3 if id == 3 else 2),"All boss phases reached with every primary")
			expect(g.brimstone_charge <= 50 and g.brimstone_level == 3,"Charge/unlock retained without reward duplication")
			if id == 3: expect(g.destruction_effects.size() == 1 and is_equal_approx(g.destruction_effects[0].scale,minf(3,g.W*.38/140.0)) and g.destruction_effects[0].pieces <= 24,"Guardian death burst follows approved viewport sizing")
			dispose(g)
func regular_weapons() -> void:
	for choice in range(7):
		for kind in range(6,10):
			for enhanced in [false,true]:
				var g = game(0)
				g.apply_debug_weapon(choice)
				g.state = "playing"
				g.brimstone_charge = 50
				if enhanced: g.activate_brimstone()
				g.enemies.assign([{"pos":Vector2(360,330),"prev_pos":Vector2(360,330),"kind":kind,"hp":NM.ENEMY_STATS[kind].hp,"visual_armor_max_hp":NM.ENEMY_STATS[kind].hp,"age":3.0}])
				var volleys := 0
				while not g.enemies.is_empty() and volleys < 40:
					g.player_bullets.clear()
					g.arc_lightning_cooldown = 0
					g.fire_weapon()
					for shot in g.player_bullets:
						shot.pos = Vector2(360,420)
						shot.velocity = Vector2(0,-900)
					g.update_bullets(.14)
					g.update_brimstone_skill(.14)
					g.update_effects(.14)
					volleys += 1
				expect(g.enemies.is_empty() and g.kills == 1 and g.score == NM.ENEMY_STATS[kind].score,"All primaries hit/kill each full-HP class exactly once")
				g.update_bullets(0)
				expect(g.kills == 1 and g.total_kills == 1,"Multi-hit/split/splash cannot duplicate regular rewards")
				dispose(g)
func behaviors(id: int) -> void:
	var g = game(id,3 if id == 3 else 0)
	g.start_level()
	if g.nm_shop_mode == "level": g.MAC_FLOW.leave_campaign_shop(g)
	for e in g.enemies:
		expect(Vector2(e.pos).distance_to(Vector2(g.player_x,g.PLAYER_Y)) > 150,"Frontline spawns safely ahead of ship")
		if e.get("nm_waiting",false):
			expect(e.nm_slot == -1 and e.pos.y < -1000,"Same-wave overflow remains queued outside the combat area")
			continue
		NM.move_enemy(e,4)
		var before: Vector2 = e.pos
		NM.move_enemy(e,.2)
		expect(Vector2(e.pos).distance_to(before) > 0,"Continuous class motion")
	var e := {"kind":6,"pos":Vector2(360,300),"nm_fire_pending":true,"nm_fire_warning":.32}
	g.radial_bullets.clear()
	g.MAC_COMBAT.update_telegraph(g,e,.31)
	expect(g.radial_bullets.is_empty(),"No regular attack before warning expires")
	g.MAC_COMBAT.update_telegraph(g,e,.02)
	expect(g.radial_bullets.size() == 2 and not e.nm_fire_pending,"Warned normal pattern fires once")
	g.MAC_COMBAT.update_telegraph(g,e,1)
	expect(g.radial_bullets.size() == 2,"No duplicated telegraph shot")
	var names := []
	for stage in range(1,6):
		var title := SCENE.title(id,stage)
		expect(not names.has(title),"Distinct stage title/profile")
		names.append(title)
	g.spawn_wave()
	var slots := []
	var sentinels := 0
	var kinds := []
	for target in g.enemies:
		if target.get("nm_waiting",false):
			expect(target.nm_slot == -1 and target.pos.y < -1000,"Same-wave overflow waits outside combat")
		else:
			expect(not slots.has(target.nm_slot),"Admitted subformations keep separate formation slots")
			slots.append(target.nm_slot)
		if int(target.kind) == 7: sentinels += 1
		if not kinds.has(target.kind): kinds.append(target.kind)
	expect(sentinels <= 2+int(float(g.level-52)/5) and kinds.size() == 4,"All classes mixed with bounded armored count")
	dispose(g)
func boss_patterns(id: int) -> void:
	var g = game(id,3 if id == 3 else 0)
	g.level += 4
	g.debug_run = true
	g.launch_boss()
	for phase in range(1,4 if id == 3 else 3):
		g.boss.hp = g.boss.max_hp*[.9,.46,.2][phase-1]
		g.boss_warning_time = 0
		g.boss_fire_clock = 0
		g.radial_bullets.clear()
		g.update_boss(.01)
		expect(g.boss_phase == phase and g.boss_warning_time > .9,"HP-derived boss phase with readable warning")
		var shots: Array = g.boss.salvo
		expect(shots.size() >= 3 and shots.size() <= 10,"Bounded city-specific salvo")
		g.game_paused = true
		var warning: float = g.boss_warning_time
		var position: Vector2 = g.boss.pos
		g._process(.5)
		expect(g.boss_warning_time == warning and g.boss.pos == position,"Pause freezes warning and movement")
		g.game_paused = false
		g.update_boss(warning-.05)
		expect(g.radial_bullets.is_empty(),"No untelegraphed premature salvo")
		g.update_boss(.06)
		expect(g.radial_bullets.size() == shots.size(),"Warned pattern launches once")
		if id == 1:
			var angles: Array[float] = []
			for shot in shots:
				expect(shot.has("curve"),"Oracle projectiles have original spiral curvature")
				angles.append(Vector2.DOWN.angle_to(shot.velocity))
			angles.sort()
			var gap := 0.0
			for i in range(1,angles.size()): gap = maxf(gap,angles[i]-angles[i-1])
			expect(gap >= .45,"Oracle spiral leaves a broad angular dodge corridor")
			var before: Vector2 = g.radial_bullets[0].velocity
			g.update_bullets(.2)
			expect(Vector2(g.radial_bullets[0].velocity).distance_to(before) > 1,"Actual Oracle projectile follows curved spiral path")
		var attack_index: int = g.boss_attack_index
		g.boss_fire_clock = 0
		g.update_boss(.01)
		g.radial_bullets.clear()
		for i in range(24): g.radial_bullets.append({"pos":Vector2(300,400),"velocity":Vector2(0,200)})
		g.update_boss(1.1)
		expect(g.radial_bullets.size() == 24 and g.boss_attack_index == attack_index and g.boss_warning_time > 0,"Full projectile budget defers whole salvo without deleting bullets")
		g.radial_bullets.clear()
		g.update_boss(.13)
		expect(g.radial_bullets.size() <= 10 and g.boss_attack_index == attack_index+1,"Deferred salvo fires only once when room opens")
	if id == 2:
		g.boss_phase = 2
		for aim in [28,692]:
			g.boss_warning_x = aim
			var lanes := []
			for shot in g.MAC_COMBAT.pattern(g,id):
				if shot.velocity.x == 0:
					expect(not lanes.has(shot.origin.x),"Edge-aimed rift lanes never duplicate projectiles")
					lanes.append(shot.origin.x)
		var turns := 0
		var direction: float = g.boss.direction
		var bounded := true
		for frame in range(800):
			g.update_boss(.05)
			g.radial_bullets.clear()
			var margin: float = g.BOSS_VISUALS.movement_margin(g)
			bounded = bounded and g.boss.pos.x >= margin-.01 and g.boss.pos.x <= g.W-margin+.01
			if g.boss.direction != direction:
				turns += 1
				direction = g.boss.direction
		expect(turns >= 2 and bounded,"Rift Devourer changes direction within readable arena bounds")
	dispose(g)
func _initialize() -> void:
	directory = ProjectSettings.globalize_path("res://build/macedonia-polish-qa/profiles-%d" % Time.get_ticks_usec())
	call_deferred("run")
func run() -> void:
	var ids := [0,1,2,3]
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--city="): ids = [int(arg.trim_prefix("--city="))]
	for id in ids:
		for block in ([3] if id == 3 else [0,1,2]): progression(id,block)
		weapons(id)
		behaviors(id)
		boss_patterns(id)
	if ids.size() == 4: regular_weapons()
	print("MACEDONIA CITIES QA: %d checks, %d failures; cities=%s" % [checks,failures,str(ids)])
	quit(0 if failures == 0 else 1)
