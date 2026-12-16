extends SceneTree
const HORDE = preload("res://tests/survival_director_test.gd")
## Isolated profiles only. No _ready(), player save or controls writes.
class Fixture extends "res://main.gd":
	var profile := ""
	func _ready() -> void: pass
	func campaign_save_path() -> String: return profile.path_join("campaign_save.cfg")

var checks := 0
var failures := 0
var serial := 0
var directory := ""
var stress: Array = []
var simulations: Array = []
func expect(ok: bool, message: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		print("FAIL: ", message)
func game():
	serial += 1
	var g := Fixture.new()
	g.profile = directory.path_join(str(serial))
	DirAccess.make_dir_recursive_absolute(g.profile)
	g.reset_bindings()
	g.score_name_field = LineEdit.new()
	root.add_child(g.score_name_field)
	g.score_name_field.hide()
	g.city_route.assign([0,1,2,3,4,5,6,8,9,7])
	g.level = 51
	g.state = "playing"
	g.debug_run = true
	return g
func dispose(g) -> void:
	g.score_name_field.free()
	g.free()
func press(g, code: int) -> void:
	var e := InputEventKey.new()
	e.keycode = code
	e.physical_keycode = code
	e.pressed = true
	g._unhandled_key_input(e)
func target(kind: int, hp: float, pos: Vector2 = Vector2(360,340)) -> Dictionary:
	return {"kind":kind,"hp":hp,"pos":pos,"prev_pos":pos,"armor_left":3,"visual_armor_max_hp":hp,"age":0.0}
func unlock(g, lv: int = 1) -> void:
	g.brimstone_unlocked = true
	g.brimstone_level = lv
	g.brimstone_charge = 50 # Explicit full-meter fixture for weapon/duration tests.
func test_activation() -> void:
	var g = game()
	press(g,KEY_T)
	expect(not g.brimstone_active,"First mission attempt cannot activate locked skill")
	unlock(g)
	for blocked in ["menu","shop","hq_dialogue","montenegro_travel","podgorica_intro","boss_intro","boss_rewards","brimstone_complete","gameover"]:
		g.state = blocked
		expect(not g.activate_brimstone(),"No activation in "+blocked)
	g.state = "playing"
	var original_keys: Array = g.bindings.duplicate()
	press(g,KEY_T)
	press(g,KEY_R)
	expect(g.ability_time == 2 and g.brimstone_time == 4 and g.bindings == original_keys,"R and T remain independent")
	g.ability_time = 0
	g.reset_brimstone_skill()
	g.brimstone_charge = 50
	for flag in ["game_paused","debug_level_menu","debug_weapon_menu"]:
		g.set(flag,true)
		expect(not g.activate_brimstone(),"Blocked by "+flag)
		g.set(flag,false)
	for lv in range(1,4):
		g.reset_brimstone_skill()
		unlock(g,lv)
		press(g,KEY_T)
		expect(g.brimstone_active and g.brimstone_time == lv*4 and g.brimstone_charge == 0,"Exact duration and charge consumption")
		expect(not g.activate_brimstone(),"Cannot reactivate while active")
		g.game_paused = true
		g._process(50)
		expect(g.brimstone_time == lv*4,"Pause freezes duration")
		g.game_paused = false
		g.update_brimstone_skill(lv*4-.01)
		expect(g.brimstone_active,"Active until exact boundary")
		g.update_brimstone_skill(.01)
		expect(not g.brimstone_active and g.brimstone_charge == 0,"End has no cooldown")
		g.update_brimstone_skill(100)
		expect(not g.activate_brimstone(),"No passive recharge")
		g.brimstone_charge = 50
		expect(g.activate_brimstone(),"Full meter can immediately reactivate after expiry")
	g.reset_brimstone_skill()
	g.brimstone_charge = 25
	g.invulnerable = 0
	g.take_damage()
	expect(g.brimstone_charge == 25 and g.lives == 2,"Death preserves charge")
	g.retry_podgorica()
	expect(not g.brimstone_active and g.brimstone_charge == 25 and g.brimstone_level == 3,"Retry retains earned charge and permanent level")
	dispose(g)

func test_weapons() -> void:
	for choice in range(5):
		var plain = game()
		var g = game()
		plain.apply_debug_weapon(choice)
		g.apply_debug_weapon(choice)
		unlock(g)
		g.brimstone_charge = 50
		g.activate_brimstone()
		plain.fire_weapon()
		g.fire_weapon()
		expect(plain.equipped_weapon_name() == g.equipped_weapon_name(), "Skill preserves equipped name %d" % choice)
		expect(plain.player_bullets.size() == g.player_bullets.size(), "Skill preserves volley size %d" % choice)
		for i in range(g.player_bullets.size()):
			var actual: Dictionary = g.player_bullets[i].duplicate()
			expect(actual.get("brimstone",false), "Every projectile enhanced")
			actual.erase("brimstone")
			expect(actual == plain.player_bullets[i], "All original projectile properties preserved")
		for rate in range(5):
			g.rate_level = rate
			plain.rate_level = rate
			expect(g.shots_per_second() == plain.shots_per_second(), "ROF unchanged")
		for extra in range(9):
			g.extra_bullet_level = extra
			plain.extra_bullet_level = extra
			g.player_bullets.clear()
			plain.player_bullets.clear()
			g.arc_lightning_cooldown = 0
			plain.arc_lightning_cooldown = 0
			for shot in range(15):
				g.arc_lightning_cooldown = 0
				plain.arc_lightning_cooldown = 0
				expect(g.fire_weapon() == plain.fire_weapon(), "Whole-volley capacity matches")
			expect(g.player_bullets.size() == plain.player_bullets.size() and g.player_bullets.size() <= 5+extra, "Extra Bullets capacity unchanged")
		# Actual swept collision, including Arc chain attenuation.
		g.player_bullets.clear()
		g.arc_lightning_cooldown = 0
		g.enemies.assign([target(0,1000.0)])
		g.fire_weapon()
		var shot: Dictionary = g.player_bullets[0]
		shot["pos"] = Vector2(360,400)
		shot["velocity"] = Vector2(0,-600)
		g.player_bullets.assign([shot])
		var base := float(shot["damage"])
		g.reset_brimstone_skill() # Already flying shot retains enhancement.
		g.update_bullets(0.1)
		expect(is_equal_approx(g.enemies[0]["hp"],1000.0-base*1.75), "Exactly one direct multiplier through real hit path %d" % choice)
		expect(g.brimstone_blast_queue.is_empty(), "No explosion on nonlethal hit")
		dispose(plain)
		dispose(g)
	var g = game()
	unlock(g)
	g.brimstone_charge = 50
	g.activate_brimstone()
	g.enemies.assign([target(0,100.0,Vector2(100,200)),target(0,100.0,Vector2(200,200)),target(0,100.0,Vector2(300,200))])
	g.arc_chain_impact(0,true)
	expect(g.enemies[0]["hp"] == 86.0 and g.enemies[1]["hp"] == 89.5 and g.enemies[2]["hp"] == 92.125, "Arc links multiply original 8/6/4.5 once")
	g.apply_debug_weapon(5)
	expect(g.equipped_weapon_name() == "SINGLE" and g.brimstone_active, "Debug has no sixth weapon and does not cancel skill")
	press(g,KEY_6)
	expect(g.equipped_weapon_name() == "SINGLE", "6 cannot equip retired cannon")
	dispose(g)

func test_blasts_and_armor() -> void:
	var g = game()
	g.enemies.assign([target(0,1.0),target(0,10.0,Vector2(435,340)),target(0,10.0,Vector2(436,340))])
	g.apply_direct_weapon_damage(0,10.0,1,"normal",true)
	expect(g.kills == 1 and g.brimstone_blast_queue.size() == 1, "One enhanced direct kill queues one blast")
	g.process_brimstone_blasts()
	expect(g.enemies[0]["hp"] == 7.0 and g.enemies[1]["hp"] == 10.0, "30 percent of original base damage; radius inclusive 75, outside 76")
	g.enemies.assign([target(0,1.0),target(0,1.0,Vector2(400,340)),target(0,1.0,Vector2(470,340))])
	g.apply_direct_weapon_damage(0,10.0,1,"normal",true)
	g.process_brimstone_blasts()
	expect(g.enemies.size() == 1 and g.enemies[0]["pos"] == Vector2(470,340) and g.brimstone_blast_queue.is_empty(), "Explosion kill never chains to next enemy")
	g.enemies.assign([target(1,9.0)])
	g.apply_direct_weapon_damage(0,2.0,1,"normal",true)
	expect(g.enemies[0]["hp"] == 5.5 and not g.armor_fragments.is_empty(), "Croatian tank damage and armor visuals")
	g.enemies.assign([target(4,24.0)])
	g.apply_direct_weapon_damage(0,100.0,1,"normal",true)
	expect(g.enemies[0]["armor_left"] == 2 and g.enemies[0]["hp"] == 24.0, "Coral Colossus armor durability preserved")
	g.apply_direct_weapon_damage(0,100.0,1,"normal",true)
	g.apply_direct_weapon_damage(0,100.0,1,"normal",true)
	expect(g.enemies.is_empty() and g.brimstone_blast_queue.size() == 1, "One Colossus final kill event")
	g.process_brimstone_blasts()
	for size in [40,50,60,65]:
		g.enemies.clear()
		g.brimstone_blast_queue.clear()
		g.brimstone_impacts.clear()
		g.kills = 0
		g.total_kills = 0
		g.score = 0
		g.scrap = 0
		for i in range(size): g.enemies.append(target(0,1.0,Vector2(300+i%8*7,300+i/8*7)))
		var began := Time.get_ticks_usec()
		for i in range(size-1,-1,-1): g.apply_direct_weapon_damage(i,10.0,1,"normal",true)
		expect(g.kills == size and g.total_kills == size and g.score == size*100 and g.scrap == size*12, "One kill/score/Scrap per direct death %d" % size)
		var frames := 0
		while not g.brimstone_blast_queue.is_empty():
			var before: int = g.brimstone_blast_queue.size()
			g.process_brimstone_blasts()
			expect(before-g.brimstone_blast_queue.size() <= 8, "Bounded explosion work")
			frames += 1
		expect(g.kills == size and g.brimstone_impacts.size() <= 16 and frames == ceili(size/8.0), "No recursion or duplicate rewards under horde stress")
		var ms := float(Time.get_ticks_usec()-began)/1000.0
		stress.append({"enemies":size,"cpu_ms":ms,"blast_frames":frames})
		print("SKILL STRESS: ",stress.back())
	# Area damage crosses the same tank/regular death and reward path.
	g.enemies.assign([target(1,2.0),target(3,2.0,Vector2(380,340)),target(4,24.0,Vector2(390,340))])
	g.queue_brimstone_blast(Vector2(360,340),10.0)
	g.process_brimstone_blasts()
	expect(g.enemies.size() == 1 and g.enemies[0]["kind"] == 4 and g.enemies[0]["armor_left"] == 3, "Area kills regular/tank without stripping Colossus plates")
	dispose(g)

func test_bosses() -> void:
	for lv in [5,25,30,50]:
		for choice in range(3 if lv <= 25 else 5):
			test_boss_weapon(lv,choice)
	for choice in range(5):
		for kind in range(6):
			var g = game()
			g.apply_debug_weapon(choice)
			unlock(g)
			g.brimstone_charge = 50
			g.activate_brimstone()
			g.enemies.assign([target(kind,1000.0)])
			g.fire_weapon()
			var shot: Dictionary = g.player_bullets[0]
			shot["pos"] = Vector2(360,400)
			shot["velocity"] = Vector2(0,-600)
			g.player_bullets.assign([shot])
			g.update_bullets(0.1)
			if kind == 4:
				var remaining := maxi(0,3-int(shot["armor_damage"]))
				expect(g.enemies.is_empty() if remaining == 0 else g.enemies[0]["armor_left"] == remaining, "All weapons preserve Colossus armor")
			else:
				expect(g.enemies[0]["hp"] == 1000.0-float(shot["damage"])*1.75, "All weapons against every existing regular kind")
			dispose(g)

func test_boss_weapon(lv: int, choice: int) -> void:
	var g = game()
	g.level = lv
	g.launch_boss()
	g.state = "playing"
	g.apply_debug_weapon(choice)
	unlock(g)
	g.brimstone_charge = 50
	g.activate_brimstone()
	if choice == 3:
		# Arc now resolves at the muzzle on emission, rather than travelling into
		# a boss later. Exercise real pulses against a visible forward boss.
		g.boss["pos"] = Vector2(360,340)
		g.boss["hp"] = 100.0
		g.boss_shield_hp = 100.0
		g.boss_shield_max_hp = 100.0
		g.boss_shields = 2
		g.fire_weapon()
		expect(g.boss_shield_hp == 86.0 and g.boss.hp == 100.0,"Arc pulse damages boss shield once")
		g.player_bullets.clear()
		g.arc_lightning_cooldown = 0
		g.boss_shield_hp = 0.0
		g.boss_shields = 0
		g.fire_weapon()
		expect(g.boss.hp == 86.0,"Arc pulse damages boss HP once")
		g.player_bullets.clear()
		g.arc_lightning_cooldown = 0
		g.boss.hp = 1.0
		g.fire_weapon()
		g.update_bullets(.2) # Flush the existing deferred BRIMSTONE death splash.
		expect(g.boss.is_empty() and g.score == 2500 and g.brimstone_blast_queue.is_empty(),"Arc boss death rewards once")
		dispose(g)
		return
	g.boss_shield_hp = 0.0
	g.boss_shields = 0
	g.boss["hp"] = 100.0
	g.fire_weapon()
	var shot: Dictionary = g.player_bullets[0]
	var base: float = shot["boss_damage"]
	g.boss_shield_hp = 100.0
	g.boss_shield_max_hp = 100.0
	g.boss_shields = 2
	shot["pos"] = Vector2(g.boss["pos"])+Vector2(0,130)
	shot["velocity"] = Vector2(0,-1000)
	g.player_bullets.assign([shot])
	g.update_bullets(0.2)
	expect(g.boss_shield_hp == 100.0-base*1.75 and g.boss["hp"] == 100.0, "Boss shield damage enhanced once, no HP bypass")
	g.boss_shield_hp = 0.0
	g.boss_shields = 0
	shot["pos"] = Vector2(g.boss["pos"])+Vector2(0,130)
	g.player_bullets.assign([shot])
	g.update_bullets(0.2)
	expect(g.boss["hp"] == 100.0-base*1.75, "Miniboss/final boss direct damage x1.75 level%d weapon%d" % [lv,choice])
	g.boss["hp"] = 1.0
	g.arc_lightning_cooldown = 0
	g.fire_weapon()
	g.player_bullets[0]["pos"] = Vector2(g.boss["pos"])+Vector2(0,130)
	g.player_bullets[0]["velocity"] = Vector2(0,-1000)
	g.update_bullets(0.2)
	expect(g.boss.is_empty() and g.score == 2500 and g.brimstone_blast_queue.is_empty(), "Boss reward once, no recursive blast level%d" % lv)
	dispose(g)

func test_saves() -> void:
	var g = game()
	g.debug_run = false
	for old_active in [false,true]:
		var cfg := ConfigFile.new()
		for key in {"version":1,"level":51,"checkpoint":"brimstone_complete","lives":3,"city_route":[0,1,2,3,4,5,6,8,9,7],"brimstone_unlocked":true,"brimstone_active":old_active}:
			var fields := {"version":1,"level":51,"checkpoint":"brimstone_complete","lives":3,"city_route":[0,1,2,3,4,5,6,8,9,7],"brimstone_unlocked":true,"brimstone_active":old_active}
			cfg.set_value("campaign",key,fields[key])
		cfg.save(g.campaign_save_path())
		var bytes := FileAccess.get_file_as_bytes(g.campaign_save_path())
		g.continue_campaign()
		expect(g.brimstone_unlocked and g.brimstone_level == 1 and not g.brimstone_active, "Migrate completed legacy weapon save")
		expect(bytes == FileAccess.get_file_as_bytes(g.campaign_save_path()), "Migration does not rewrite save on load")
	var legacy := ConfigFile.new()
	legacy.set_value("unlock","brimstone",true)
	legacy.save(g.brimstone_unlock_path())
	g.brimstone_level = 0
	g.load_brimstone_unlock()
	expect(g.brimstone_level == 1, "Legacy permanent boolean becomes level1")
	g.brimstone_level = 3 # Future progression API only; no acquisition source.
	g.persist_brimstone_unlock()
	g.state = "playing"
	g.plasma_cannon_active = true
	g.save_campaign_checkpoint("playing")
	var restored = game()
	restored.profile = g.profile
	restored.debug_run = false
	restored.continue_campaign()
	expect(restored.brimstone_level == 3 and restored.brimstone_unlocked and restored.plasma_cannon_active and not restored.brimstone_active, "Continue retains skill level and primary weapon")
	restored.level_time = 600.0
	restored.complete_survival()
	var bytes := FileAccess.get_file_as_bytes(restored.campaign_save_path())
	restored.complete_survival()
	expect(restored.brimstone_level == 3 and restored.plasma_cannon_active and bytes == FileAccess.get_file_as_bytes(restored.campaign_save_path()), "Victory never downgrades level/equipment or duplicates unlock")
	dispose(restored)
	dispose(g)

func test_full_missions() -> void:
	for weapon in ["triple","arc","plasma"]:
		seed(5100+["triple","arc","plasma"].find(weapon))
		var g := HORDE.Fixture.new()
		g.profile = directory.path_join("horde-"+weapon)
		DirAccess.make_dir_recursive_absolute(g.profile)
		g.reset_bindings()
		g.score_name_field = LineEdit.new()
		root.add_child(g.score_name_field)
		g.score_name_field.hide()
		g.city_route.assign([0,1,2,3,4,5,6,8,9,7])
		g.debug_run = true
		g.mode = weapon
		g.start_podgorica()
		g.speed_level = 4
		g.rate_level = 4
		g.extra_bullet_level = 8
		g.damage_level = 6
		unlock(g)
		g.brimstone_charge = 0
		var activations := 0
		var peak_queue := 0
		var peak_active := 0
		var peak_visible := 0
		var peak_bullets := 0
		var start := Time.get_ticks_usec()
		for frame in range(18002):
			if g.state != "playing": break
			if g.activate_brimstone(): activations += 1
			g._process(1.0/30.0)
			peak_queue = maxi(peak_queue,g.brimstone_blast_queue.size())
			peak_active = maxi(peak_active,g.enemies.size())
			peak_visible = maxi(peak_visible,g.survival_visible_count())
			peak_bullets = maxi(peak_bullets,g.radial_bullets.size()+g.enemy_bullets.size())
		# Finish cinematic, then explicitly press T.
		for frame in range(1500):
			if g.brimstone_trial_stage == 1: break
			g._process(1.0/60.0)
		press(g,KEY_T)
		for i in range(g.enemies.size()-1,-1,-1): g.apply_direct_weapon_damage(i,100,3,"normal",true)
		g._process(0)
		expect(g.state == "brimstone_complete" and g.level_time == 600.0 and g.lives > 0, "Full powerful ship mission with skill: "+weapon)
		expect(activations > 0 and activations <= ceili(float(g.kills*3)/50)+1 and g.brimstone_level == 1, "Kill-based activations remain bounded; no passive cycle or invented upgrade")
		expect(peak_active <= 65 and peak_bullets <= 24, "Horde budgets preserved with skill")
		var result := {"weapon":weapon,"elapsed":g.level_time,"activations":activations,"kills":g.kills,"spawned":g.survival_spawn_serial,"lives":g.lives,"peak_active":peak_active,"peak_visible":peak_visible,"peak_hostile_projectiles":peak_bullets,"peak_blast_queue":peak_queue,"cpu_seconds":float(Time.get_ticks_usec()-start)/1000000.0}
		simulations.append(result)
		print("SKILL 600S: ",JSON.stringify(result))
		dispose(g)

func _initialize() -> void:
	directory = ProjectSettings.globalize_path("res://build/brimstone-skill-qa/profiles-%d" % Time.get_ticks_usec())
	call_deferred("run_tests")
func run_tests() -> void:
	test_activation()
	test_weapons()
	test_blasts_and_armor()
	test_bosses()
	test_saves()
	test_full_missions()
	var file := FileAccess.open("res://build/brimstone-skill-qa/stress.json",FileAccess.WRITE)
	file.store_string(JSON.stringify(stress,"\t"))
	file = FileAccess.open("res://build/brimstone-skill-qa/simulations.json",FileAccess.WRITE)
	file.store_string(JSON.stringify(simulations,"\t"))
	print("BRIMSTONE SKILL QA: ",checks," checks, ",failures," failures")
	quit(1 if failures else 0)
