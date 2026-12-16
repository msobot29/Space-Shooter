extends SceneTree
## Every save uses a fresh workspace profile; no developer saves or scores.
class Fixture extends "res://main.gd":
	var profile := ""
	var score_writes := 0
	func _ready() -> void: pass
	func campaign_save_path() -> String: return profile.path_join("campaign_save.cfg")
	func save_high_scores() -> void: score_writes += 1

const ROUTE := [0,1,2,3,4,5,6,8,9,7]
var checks := 0
var failures := 0
var directory := ""
var serial := 0
var probe := ""
func finish_cinematic(g) -> void:
	for frame in range(1500):
		if g.brimstone_trial_stage == 1: return
		g._process(1.0/60.0)

func expect(ok: bool, label: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		print("FAIL: ",label)
func game(profile: String = ""):
	serial += 1
	var g := Fixture.new()
	g.profile = directory.path_join(str(serial)) if profile.is_empty() else profile
	DirAccess.make_dir_recursive_absolute(g.profile)
	g.reset_bindings()
	g.score_name_field = LineEdit.new()
	root.add_child(g.score_name_field)
	g.score_name_field.hide()
	g.level = 51
	g.state = "playing"
	g.city_route.assign(ROUTE)
	g.bosnia_white_orb_secured = true
	g.white_orb_collected = true
	g.collected_orb_mask = 15
	g.campaign_orbs_found_mask = 15
	return g
func dispose(g) -> void:
	g.score_name_field.free()
	g.free()
func press(g, code: Key) -> void:
	var event := InputEventKey.new()
	event.keycode = code
	event.physical_keycode = code
	event.pressed = true
	g._unhandled_key_input(event)
func saved(g) -> Dictionary:
	var config := ConfigFile.new()
	expect(config.load(g.campaign_save_path()) == OK,"Checkpoint on disk")
	return g.decode_campaign_save(config)
func die(g) -> void:
	g.state = "playing"
	g.lives = 1
	g.invulnerable = 0.0
	g.ability_time = 0.0
	g.god_mode = false
	g.take_damage()
	g._process(0.0)

func test_failure_and_purchase() -> void:
	var g = game()
	g.scrap = 0
	g.speed_level = 4
	g.rate_level = 4
	g.extra_bullet_level = 8
	g.ability_level = 3
	g.level_time = 457.0
	g.total_kills = 120
	g.save_campaign_checkpoint("playing")
	die(g)
	expect(g.state == "gameover" and g.lives == 0,"Actual last life loss keeps Game Over")
	expect(g.survival_retry_grant_used and g.scrap == 540 and not g.brimstone_unlocked,"Minimal grant top-up guarantees Double without unlocking BRIMSTONE")
	expect([g.speed_level,g.rate_level,g.extra_bullet_level,g.ability_level] == [3,3,7,3],"Existing life penalties applied once; Shield upgrade preserved")
	var data := saved(g)
	expect(data["checkpoint"] == "survival_retry_shop" and data["lives"] == 3 and data["scrap"] == 540 and data["survival_retry_grant_used"],"Failure atomically records retry destination, grant flag, Scrap and ready lives")
	expect(data["city_route"] == ROUTE and data["bosnia_white_orb_secured"] and data["white_orb_collected"] and data["collected_orb_mask"] == 15 and data["total_kills"] == 120,"Completed campaign, white orbs and kill rewards preserved")
	g.finish_run(false)
	expect(g.scrap == 540,"Repeated finish helper cannot repeat grant")
	press(g,KEY_R)
	expect(g.is_survival_retry_shop() and g.lives == 3 and g.level_time == 0 and g.enemies.is_empty() and g.waves_spawned == 0,"R Retry opens existing Shop before spawns or time")
	g._process(300.0)
	press(g,KEY_T)
	press(g,KEY_R)
	expect(g.state == "shop" and g.level_time == 0 and g.brimstone_development_progress() == 0 and not g.brimstone_active and g.ability_time == 0,"Preparation freezes mission and blocks abilities")
	expect(g.upgrade_cost(3) == 540,"Existing actual Double price remains 540")
	press(g,KEY_3)
	expect(g.damage_level == 3 and g.scrap == 0,"Normal Double purchase costs actual price")
	data = saved(g)
	expect(data["checkpoint"] == "survival_retry_shop" and data["damage_level"] == 3 and data["scrap"] == 0 and data["survival_retry_grant_used"],"Shop purchase saves equipment and exact remaining Scrap")
	press(g,KEY_3)
	expect(g.damage_level == 3 and g.scrap == 0,"Already owned Double not charged twice")
	press(g,KEY_ESCAPE)
	expect(g.state == "main_menu" and g.save_available,"Main Menu keeps retry preparation checkpoint")
	g.continue_campaign()
	expect(g.is_survival_retry_shop() and g.damage_level == 3 and g.scrap == 0,"Continue returns to purchased Shop without new grant")
	press(g,KEY_ENTER)
	expect(g.state == "playing" and g.level == 51 and g.lives == 3 and g.damage_level == 3 and g.scrap == 0,"Shop Enter starts actual survival, never false campaign victory")
	expect(g.level_time == 0 and g.waves_spawned == 1 and g.enemies.size() == 6 and g.survival_spawn_queue.size() == 8 and not g.montenegro_just_arrived,"Normal full mission restart skips already finished opening and travel with the scaled phase-one group")
	data = saved(g)
	expect(data["checkpoint"] == "playing" and data["survival_retry_grant_used"] and data["scrap"] == 0,"Active retry checkpoint retains consumed grant")
	for attempt in range(3):
		die(g)
		expect(g.scrap == 0 and g.state == "gameover","Repeated death has no preparation bonus")
		press(g,KEY_ENTER)
		expect(g.is_survival_retry_shop() and g.scrap == 0,"Repeated retry opens Shop without farmable Scrap")
		var current_power: int = g.damage_level
		press(g,KEY_3)
		expect(g.scrap == 0 and g.damage_level == current_power,"Insufficient Scrap uses original purchase rejection")
		press(g,KEY_ENTER)
		expect(g.lives == 3 and g.level_time == 0 and g.state == "playing","Every failure restarts same Level 51 with normal lives")
	g.level_time = 599.75
	g._process(0.25)
	finish_cinematic(g)
	expect(g.brimstone_trial_stage == 1 and not g.brimstone_unlocked,"Successful first retry needs 600 seconds before the final trial")
	press(g,KEY_T)
	for burst in range(10): g.update_survival_director(.2)
	for index in range(g.enemies.size()-1,-1,-1): g.apply_direct_weapon_damage(index,100,3,"normal",true)
	g._process(0)
	expect(g.state == "brimstone_complete" and g.brimstone_unlocked and g.brimstone_level == 1 and g.survival_retry_grant_used,"Successful trial unlocks once after the survival retry")
	var before: PackedByteArray = FileAccess.get_file_as_bytes(g.campaign_save_path())
	g.complete_survival()
	expect(before == FileAccess.get_file_as_bytes(g.campaign_save_path()),"No duplicate victory reward/checkpoint")
	dispose(g)

func test_grant_amounts_and_reload() -> void:
	for earned in [0,20,39,40,500,1000]:
		var g = game()
		g.scrap = earned
		die(g)
		var expected_scrap := maxi(earned+500,540)
		expect(g.scrap == expected_scrap and g.scrap-earned >= 500 and g.scrap >= g.upgrade_cost(3),"Preserve earned Scrap, add only required affordability top-up")
		var before: PackedByteArray = FileAccess.get_file_as_bytes(g.campaign_save_path())
		for reload_count in range(3):
			var loaded = game(g.profile)
			loaded.continue_campaign()
			expect(loaded.is_survival_retry_shop() and loaded.scrap == expected_scrap and loaded.survival_retry_grant_used,"Fresh instance Continue cannot duplicate first-failure grant")
			expect(before == FileAccess.get_file_as_bytes(loaded.campaign_save_path()),"Loading retry checkpoint never rewrites it")
			dispose(loaded)
		var cfg := ConfigFile.new()
		cfg.load(g.campaign_save_path())
		cfg.set_value("campaign","level",50)
		expect(g.decode_campaign_save(cfg).is_empty(),"Retry checkpoint forbidden on earlier levels")
		cfg.set_value("campaign","level",51)
		cfg.set_value("campaign","survival_retry_grant_used",false)
		expect(g.decode_campaign_save(cfg).is_empty(),"Retry checkpoint must contain its consumed grant")
		dispose(g)

func test_weapons_and_upgrades() -> void:
	for choice in range(5):
		var g = game()
		g.apply_debug_weapon(choice)
		g.debug_run = false
		g.scrap = 2000
		var initial_weapon: String = g.equipped_weapon_name()
		g.survival_retry_grant_used = true
		g.open_survival_retry_shop()
		expect(g.equipped_weapon_name() == initial_weapon and g.scrap == 2000,"Opening Shop never forces Double over current weapon")
		press(g,KEY_3)
		if choice > 0:
			expect(g.equipped_weapon_name() == initial_weapon and g.scrap == 2000,"Owned Double/Triple/Arc/Plasma cannot be downgraded by preparation purchase")
		else:
			expect(g.damage_level == 3 and g.scrap == 1460,"Single can purchase normal Double")
		press(g,KEY_1)
		press(g,KEY_2)
		var remaining: int = g.scrap
		press(g,KEY_ENTER)
		expect(g.speed_level == 1 and g.rate_level == 1 and g.scrap == remaining and g.lives == 3,"Purchased movement/fire upgrades and remaining Scrap carry into restart")
		dispose(g)
	for advanced in ["arc_lightning_owned","plasma_cannon_active"]:
		var g = game()
		g.set(advanced,true)
		die(g)
		var expected_grade := 2 if advanced == "arc_lightning_owned" else 3
		expect(g.scrap == 500 and g.COMBAT_PROGRESS.equipped_grade(g) == expected_grade,"Stronger primary drops one grade and needs no extra affordability top-up")
		press(g,KEY_R)
		expect(g.COMBAT_PROGRESS.equipped_grade(g) == expected_grade and not g.brimstone_unlocked,"Shop preserves downgraded primary without granting skill")
		dispose(g)

func test_scoreboard_and_legacy() -> void:
	var g = game()
	g.score = 12345
	g.total_kills = 100
	die(g)
	expect(g.state == "gameover" and g.awaiting_score_name,"Original qualifying score requests pilot name")
	press(g,KEY_R)
	expect(g.state == "gameover" and g.awaiting_score_name,"Cannot bypass outstanding high score submission")
	g._on_score_name_submitted("  CAPTAIN  ")
	expect(not g.awaiting_score_name and g.state == "gameover" and g.high_scores.size() == 1 and g.high_scores[0]["name"] == "CAPTAIN" and g.high_scores[0]["score"] == 12345 and g.score_writes == 1,"Score sorting/persistence preserved, then retry choices remain")
	g._on_score_name_submitted("DUPLICATE")
	expect(g.score_writes == 1,"Score submission cannot duplicate leaderboard entry")
	press(g,KEY_M)
	expect(g.state == "main_menu" and g.save_available,"Explicit Main Menu choice preserves retry access")
	g.continue_campaign()
	expect(g.is_survival_retry_shop() and g.score == 12345 and g.total_kills == 100,"Continue preserves original score and campaign kills")
	# Older active checkpoints have no grant flag and remain compatible.
	var cfg := ConfigFile.new()
	cfg.load(g.campaign_save_path())
	cfg.set_value("campaign","checkpoint","playing")
	cfg.erase_section_key("campaign","survival_retry_grant_used")
	var data: Dictionary = g.decode_campaign_save(cfg)
	expect(not data.is_empty() and not data["survival_retry_grant_used"],"Legacy saves default unused flag without granting on load")
	# Saving/entering normal shops still uses the unchanged ordinary rules.
	g.level = 26
	g.city_route.assign([0,1,2,3,4,5])
	g.lives = 1
	g.survival_retry_grant_used = false
	g.scrap = 20
	die(g)
	expect(g.state == "gameover" and g.scrap == 20 and not g.survival_retry_grant_used and not FileAccess.file_exists(g.campaign_save_path()),"Earlier Game Over neither grants Scrap nor retains campaign checkpoint")
	# New Game explicitly starts a new campaign, not another retry grant cycle.
	g.debug_run = true
	g.survival_retry_grant_used = true
	g.start_new_campaign()
	expect(g.level == 1 and not g.survival_retry_grant_used,"Only explicit New Game resets campaign-specific grant flag")
	dispose(g)

func prepare_process_probe() -> void:
	var g = game()
	g.scrap = 25
	die(g)
	var marker := FileAccess.open("res://build/survival-retry-shop-qa/profile-for-probe.txt",FileAccess.WRITE)
	marker.store_string(g.profile)
	dispose(g)
func probe_restart() -> void:
	if not probe.begins_with(ProjectSettings.globalize_path("res://build/survival-retry-shop-qa/")):
		quit(2)
		return
	var g = game(probe)
	g.continue_campaign()
	expect(g.is_survival_retry_shop() and g.scrap == 540 and g.survival_retry_grant_used,"New OS process resumes granted preparation, not HQ or gameplay")
	press(g,KEY_3)
	expect(g.damage_level == 3 and g.scrap == 0,"Purchase persisted from restarted process")
	var loaded = game(probe)
	loaded.continue_campaign()
	expect(loaded.is_survival_retry_shop() and loaded.damage_level == 3 and loaded.scrap == 0,"Second load cannot regenerate spent grant")
	press(loaded,KEY_ENTER)
	die(loaded)
	loaded.continue_campaign()
	expect(loaded.is_survival_retry_shop() and loaded.scrap == 0,"Further failure/reload cannot farm preparation grant")
	dispose(loaded)
	dispose(g)
	print("SURVIVAL RETRY RESTART QA: ",checks," checks, ",failures," failures")
	quit(1 if failures else 0)
func _initialize() -> void:
	directory = ProjectSettings.globalize_path("res://build/survival-retry-shop-qa/profiles-%d" % Time.get_ticks_usec())
	for argument in OS.get_cmdline_user_args():
		if argument.begins_with("--probe-profile="): probe = argument.trim_prefix("--probe-profile=")
	call_deferred("run_tests" if probe.is_empty() else "probe_restart")
func run_tests() -> void:
	test_failure_and_purchase()
	test_grant_amounts_and_reload()
	test_weapons_and_upgrades()
	test_scoreboard_and_legacy()
	prepare_process_probe()
	print("SURVIVAL RETRY SHOP QA: ",checks," checks, ",failures," failures")
	quit(1 if failures else 0)
