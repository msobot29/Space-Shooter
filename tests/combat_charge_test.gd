extends SceneTree
const CP = preload("res://combat_progression.gd")
class Fixture extends "res://main.gd":
	var profile := ""
	func _ready() -> void: pass
	func campaign_save_path() -> String: return profile.path_join("campaign_save.cfg")
var checks := 0
var failures := 0
var serial := 0
var directory := ""
func finish_cinematic(g) -> void:
	for frame in range(1500):
		if g.brimstone_trial_stage == 1: return
		g._process(1.0/60.0)

func expect(ok: bool, title: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		print("FAIL: ",title)
func game():
	serial += 1
	var g := Fixture.new()
	g.profile = directory.path_join(str(serial))
	DirAccess.make_dir_recursive_absolute(g.profile)
	g.reset_bindings()
	g.font = ThemeDB.fallback_font
	g.score_name_field = LineEdit.new()
	root.add_child(g.score_name_field)
	g.score_name_field.hide()
	g.city_route.assign([0,1,2,3,4,5,6,8,9,7])
	g.state = "playing"
	g.level = 51
	g.brimstone_unlocked = true
	g.brimstone_level = 1
	return g
func dispose(g) -> void:
	g.score_name_field.free()
	g.free()
func press(g, code: Key) -> void:
	var e := InputEventKey.new()
	e.pressed = true
	e.keycode = code
	g._unhandled_key_input(e)
func enemy(kind: int = 0, hp: float = 1, position: Vector2 = Vector2(360,300)) -> Dictionary:
	return {"kind":kind,"hp":hp,"pos":position,"prev_pos":position,"armor_left":3,"visual_armor_max_hp":hp,"age":0.0}
func test_charge() -> void:
	var g = game()
	for points in [0,25,49,50]:
		g.reset_brimstone_skill()
		g.brimstone_charge = points
		press(g,KEY_T)
		expect(g.brimstone_active == (points == 50),"T activation threshold %d/50" % points)
		expect(g.brimstone_charge == (0 if points == 50 else points),"Activation consumes only a full meter")
	for lv in range(1,4):
		g.reset_brimstone_skill()
		g.brimstone_level = lv
		g.brimstone_charge = 50
		expect(g.activate_brimstone() and g.brimstone_time == lv*4,"Exact duration for each skill level")
		g.game_paused = true
		g.update_brimstone_skill(99)
		expect(g.brimstone_time == lv*4,"Pause freezes active duration")
		g.game_paused = false
		g.update_brimstone_skill(lv*4-.01)
		expect(g.brimstone_active,"Still active before exact boundary")
		g.update_brimstone_skill(.01)
		expect(not g.brimstone_active and g.brimstone_charge == 0,"Effect ends without cooldown or passive charge")
		g.update_brimstone_skill(10000)
		expect(not g.activate_brimstone(),"Time never recharges skill")
		g.brimstone_charge = 50
		expect(g.activate_brimstone(),"New legitimate full charge activates with no time cooldown")
	g.reset_brimstone_skill()
	for kind in range(10):
		g.brimstone_charge = 0
		var target := enemy(kind)
		g.enemies.assign([target])
		g.apply_direct_weapon_damage(0,100,3,"normal",false)
		var expected := 3 if kind in [1,4,7] else 1
		expect(g.brimstone_charge == expected and g.enemies.is_empty(),"Real regular/tank kill credit kind%d" % kind)
		CP.credit(g,target)
		g.apply_direct_weapon_damage(0,100,3,"normal",false)
		expect(g.brimstone_charge == expected,"Stale callback/direct hit cannot duplicate credit")
	g.brimstone_charge = 49
	g.enemies.assign([enemy(1)])
	g.apply_direct_weapon_damage(0,100,3,"normal",false)
	expect(g.brimstone_charge == 50,"Charge caps at 50")
	g.activate_brimstone()
	g.enemies.assign([enemy()])
	g.apply_direct_weapon_damage(0,100,3,"normal",true)
	g.process_brimstone_blasts()
	expect(g.brimstone_charge == 0,"Active direct/splash kills cannot recharge")
	g.reset_brimstone_skill()
	g.brimstone_charge = 25
	g.invulnerable = 0
	g.take_damage()
	expect(g.brimstone_charge == 25,"No invented charge loss on death")
	g.start_level()
	expect(g.brimstone_charge == 25,"Normal mission start preserves partial charge")
	g.level = 52
	g.nm_route.assign([2])
	g.nm_story_done = true
	g.nm_weapons_unlocked = true
	g.start_level()
	expect(g.brimstone_charge == 25,"Charge carries into North Macedonia")
	dispose(g)
func test_downgrade() -> void:
	for choice in range(7):
		for shield in ["none","shield","invulnerability","god"]:
			var g = game()
			g.nm_weapons_unlocked = true
			g.apply_debug_weapon(choice)
			g.state = "playing"
			g.speed_level = 4
			g.rate_level = 4
			g.extra_bullet_level = 8
			g.brimstone_charge = 25
			g.ability_time = 1 if shield == "shield" else 0
			g.invulnerable = 1 if shield == "invulnerability" else 0
			g.god_mode = shield == "god"
			g.take_damage()
			var expected := maxi(0,choice-1) if shield == "none" else choice
			expect(CP.equipped_grade(g) == expected,"Exactly one downgrade or blocked damage: weapon%d %s" % [choice,shield])
			expect(g.lives == (2 if shield == "none" else 3),"Exactly one actual life lost")
			expect(g.speed_level == (3 if shield == "none" else 4) and g.rate_level == (3 if shield == "none" else 4) and g.extra_bullet_level == (7 if shield == "none" else 8),"All three existing stat penalties exactly once")
			expect(g.nm_weapons_unlocked and g.brimstone_unlocked and g.brimstone_charge == 25,"Permanent story unlocks and charge survive death")
			g.take_damage()
			expect(g.lives == (2 if shield == "none" else 3) and CP.equipped_grade(g) == expected,"Immediate repeated callback cannot double demote")
			g.fire_weapon()
			var shot: Dictionary = g.player_bullets[0]
			expect(bool(shot.get("tesla",false)) == (expected == 5) and bool(shot.get("prism",false)) == (expected == 6) and bool(shot.get("arc",false)) == (expected == 3) and bool(shot.get("plasma",false)) == (expected == 4),"Firing immediately uses downgraded primary")
			dispose(g)
	var g = game()
	g.nm_weapons_unlocked = true
	g.apply_debug_weapon(6)
	g.lives = 10
	for grade in range(5,-1,-1):
		g.invulnerable = 0
		g.take_damage()
		expect(CP.equipped_grade(g) == grade,"Repeated actual deaths descend one grade")
	g.invulnerable = 0
	g.take_damage()
	expect(CP.equipped_grade(g) == 0 and g.speed_level == 0 and g.rate_level == 0 and g.extra_bullet_level == 0,"Minimum weapon and stats clamp to zero")
	g.lives = 0
	g.invulnerable = 0
	g.take_damage()
	expect(g.lives == 0,"No additional penalty after last actual life")
	dispose(g)
func test_bosses() -> void:
	for lv in [5,25,30,50,56,61,66,71]:
		var g = game()
		g.level = lv
		g.nm_route.assign([2,0,1,3])
		g.launch_boss()
		g.brimstone_charge = 0
		g.boss_shields = 0
		g.boss_shield_hp = 0
		g.boss["hp"] = 1
		g.player_bullets.assign([{"pos":Vector2(g.boss["pos"])+Vector2(0,130),"velocity":Vector2(0,-1000),"damage":10,"boss_damage":10,"armor_damage":1}])
		g.update_bullets(.2)
		var points := 20 if lv in [25,50,71] else 10
		expect(g.boss.is_empty() and g.brimstone_charge == points,"Real miniboss/Guardian kill points level%d" % lv)
		g.update_bullets(0)
		expect(g.brimstone_charge == points and not g.activate_brimstone(),"Boss death cannot duplicate credit or passively refill empty meter")
		dispose(g)
func test_saves() -> void:
	var g = game()
	g.brimstone_charge = 25
	g.save_campaign_checkpoint("playing")
	var bytes := FileAccess.get_file_as_bytes(g.campaign_save_path())
	var restored = game()
	restored.profile = g.profile
	restored.continue_campaign()
	expect(restored.brimstone_charge == 25 and not restored.brimstone_active,"Continue restores exact partial charge")
	expect(bytes == FileAccess.get_file_as_bytes(g.campaign_save_path()),"Continue does not rewrite profile")
	g.brimstone_charge = 49
	g.return_to_main_menu()
	var flushed := ConfigFile.new()
	flushed.load(g.campaign_save_path())
	expect(flushed.get_value("campaign","brimstone_charge") == 49 and flushed.get_value("campaign","checkpoint") == "playing","Menu exit flushes partial charge without changing checkpoint")
	g.state = "playing"
	g.brimstone_charge = 50
	g.activate_brimstone()
	flushed.load(g.campaign_save_path())
	expect(flushed.get_value("campaign","brimstone_charge") == 0,"Activation consumption persists immediately")
	g.reset_brimstone_skill()
	g.brimstone_charge = 25
	g._notification(Node.NOTIFICATION_WM_CLOSE_REQUEST)
	flushed.load(g.campaign_save_path())
	expect(flushed.get_value("campaign","brimstone_charge") == 25,"Ordinary window close preserves earned partial charge")
	g.state = "main_menu"
	g.brimstone_charge = 0
	g._notification(Node.NOTIFICATION_WM_CLOSE_REQUEST)
	flushed.load(g.campaign_save_path())
	expect(flushed.get_value("campaign","brimstone_charge") == 25,"Closing the main menu cannot erase unloaded campaign charge")
	var cfg := ConfigFile.new()
	cfg.load(g.campaign_save_path())
	cfg.erase_section_key("campaign","brimstone_charge")
	expect(g.decode_campaign_save(cfg).brimstone_charge == 0,"Legacy checkpoint without charge defaults to zero")
	for invalid in [-1,51,1.5,"50"]:
		cfg.set_value("campaign","brimstone_charge",invalid)
		expect(g.decode_campaign_save(cfg).is_empty(),"Reject invalid charge value/type")
	dispose(restored)
	dispose(g)
func test_trial() -> void:
	var g = game()
	g.brimstone_unlocked = false
	g.brimstone_level = 0
	g.level_time = 600
	g.complete_survival()
	finish_cinematic(g)
	expect(g.brimstone_trial_stage == 1 and g.brimstone_charge == 50 and not g.brimstone_unlocked,"First survival completion gives only temporary full meter")
	expect(g.enemies.is_empty() and not FileAccess.file_exists(g.brimstone_unlock_path()),"No attacking enemies or permanent unlock before T")
	g._process(100)
	expect(g.brimstone_trial_stage == 1 and g.level_time == 600,"Waiting for T does not advance mission or spawn waves")
	var ready = game()
	ready.profile = g.profile
	ready.continue_campaign()
	expect(ready.brimstone_trial_stage == 1 and ready.brimstone_charge == 50 and not ready.brimstone_unlocked,"Trial checkpoint Continue restores temporary permission")
	dispose(ready)
	press(g,KEY_T)
	expect(g.brimstone_trial_stage == 2 and g.brimstone_active and g.brimstone_charge == 0,"T immediately starts the first trial without 50 kills")
	g.update_brimstone_skill(999)
	expect(g.brimstone_active,"Trial enhancement lasts until all 20 enemies die")
	for i in range(10): g.update_survival_director(.2)
	expect(g.enemies.size() == 20 and g.survival_spawn_queue.is_empty(),"Exactly twenty trial enemies spawn in one event")
	for target in g.enemies: target["age"] = 300
	g.update_enemies(0)
	expect(g.enemies.size() == 20,"Trial targets cannot retreat into a softlock")
	g.lives = 0
	g.finish_run(false)
	var retry = game()
	retry.profile = g.profile
	retry.continue_campaign()
	expect(retry.state == "shop" and not retry.brimstone_trial_pending and retry.lives == 3,"Failed trial Continue retains retry Shop and trial checkpoint")
	var scrap_before: int = retry.scrap
	press(retry,KEY_ENTER)
	expect(retry.brimstone_trial_stage == 0 and retry.level_time == 0 and retry.brimstone_charge == 0,"Shop restarts Level 51 from zero development")
	retry.level_time = 600
	retry.complete_survival()
	finish_cinematic(retry)
	press(retry,KEY_T)
	for i in range(10): retry.update_survival_director(.2)
	for i in range(retry.enemies.size()-1,-1,-1): retry.apply_direct_weapon_damage(i,100,3,"normal",true)
	expect(retry.brimstone_trial_remaining == 0 and retry.brimstone_charge == 0,"All trial kills count once and cannot refill meter")
	retry._process(0)
	expect(retry.state == "brimstone_complete" and retry.brimstone_unlocked and retry.brimstone_level == 1,"Permanent unlock only after successful final trial")
	expect(retry.brimstone_charge == 0 and not retry.brimstone_active and not retry.brimstone_trial_pending,"Trial exits to ordinary empty charge mechanics")
	var bytes := FileAccess.get_file_as_bytes(retry.campaign_save_path())
	retry.complete_survival()
	expect(bytes == FileAccess.get_file_as_bytes(retry.campaign_save_path()) and retry.survival_retry_grant_used,"No duplicate reward/grant")
	var grant_earned: int = retry.scrap
	retry.lives = 0
	retry.finish_run(false)
	expect(retry.scrap == grant_earned and retry.scrap >= scrap_before,"Repeated failure cannot grant extra preparation Scrap")
	dispose(retry)
	dispose(g)
func test_stress() -> void:
	var measurements := []
	for active in [false,true]:
		for count in [40,50,60,65]:
			var g = game()
			g.brimstone_active = active
			g.brimstone_time = 12 if active else 0
			for i in range(count): g.enemies.append(enemy(0,1,Vector2(110+i%10*50,250+int(float(i)/10)*48)))
			var started := Time.get_ticks_usec()
			for i in range(g.enemies.size()-1,-1,-1): g.apply_direct_weapon_damage(i,100,3,"normal",true)
			var frames := 0
			while not g.brimstone_blast_queue.is_empty() and frames < 20:
				g.process_brimstone_blasts()
				frames += 1
			expect(g.kills == count and g.enemies.is_empty(),"Stress deterministic kills/rewards once")
			expect(g.brimstone_charge == (0 if active else mini(50,count)),"Stress charge cap/active suppression")
			expect(frames <= 9 and g.brimstone_blast_queue.is_empty(),"No recursive splash storm")
			measurements.append({"count":count,"active":active,"cpu_ms":float(Time.get_ticks_usec()-started)/1000,"blast_frames":frames})
			dispose(g)
	var file := FileAccess.open("res://build/combat-charge-qa/stress.json",FileAccess.WRITE)
	file.store_string(JSON.stringify(measurements,"\t"))
func _initialize() -> void:
	directory = ProjectSettings.globalize_path("res://build/combat-charge-qa/profiles-%d" % Time.get_ticks_usec())
	call_deferred("run")
func run() -> void:
	test_downgrade()
	test_charge()
	test_bosses()
	test_saves()
	test_trial()
	test_stress()
	print("COMBAT CHARGE QA: %d checks, %d failures" % [checks,failures])
	quit(0 if failures == 0 else 1)
