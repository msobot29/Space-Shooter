extends SceneTree
const SELECT = preload("res://debug_level_select.gd")
class Fixture extends "res://main.gd":
	var profile := ""
	func _ready() -> void: pass
	func campaign_save_path() -> String: return profile.path_join("campaign_save.cfg")
	func controls_save_path() -> String: return profile.path_join("controls.cfg")
var checks := 0
var failures := 0
var g
var ui
func expect(ok: bool, message: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		print("FAIL: ",message)
func press(code: Key) -> void:
	var e := InputEventKey.new()
	e.pressed = true
	e.keycode = code
	g._unhandled_key_input(e)
func permutations(values: Array) -> Array:
	if values.is_empty(): return [[]]
	var result := []
	for value in values:
		var remaining := values.duplicate()
		remaining.erase(value)
		for tail in permutations(remaining):
			result.append([value]+tail)
	return result
func _initialize() -> void: call_deferred("run")
func run() -> void:
	g = Fixture.new()
	g.font = ThemeDB.fallback_font
	g.profile = "res://build/debug-select-qa/profile-"+str(Time.get_ticks_usec())
	DirAccess.make_dir_recursive_absolute(g.profile)
	g.reset_bindings()
	g.score_name_field = LineEdit.new()
	g.add_child(g.score_name_field)
	g.score_name_field.hide()
	root.add_child(g)
	g.set_process(false)
	g.state = "playing"
	g.city_route.assign([3,1,0,2,4,9,8,6,5,7])
	g.nm_route.assign([2,0,1,3])
	g.level = 13
	g.level_time = 19.0
	g.scrap = 877
	g.rate_level = 2
	g.speed_level = 1
	g.extra_bullet_level = 3
	g.save_campaign_checkpoint("playing")
	var path: String = g.campaign_save_path()
	var original := FileAccess.get_file_as_bytes(path)
	ui = g.get_debug_selector()
	expect(SELECT.enabled(),"Editor binary enables developer tools")
	press(KEY_F2)
	expect(g.debug_level_menu and ui.panel.visible,"F2 opens native overlay")
	g._process(10)
	expect(g.level_time == 19.0,"Selector freezes gameplay")
	g.take_damage()
	expect(g.lives == 3,"Selector blocks damage callbacks")
	press(KEY_ESCAPE)
	expect(not g.debug_level_menu and not ui.panel.visible and g.level == 13,"Escape closes without launching")
	press(KEY_F2)
	press(KEY_F2)
	expect(not g.debug_level_menu,"F2 toggles closed")
	g.game_paused = true
	ui.open()
	ui.close()
	expect(g.game_paused,"Closing preserves prior pause")
	g.game_paused = false
	ui.open()
	var buttons := 0
	for region in range(SELECT.REGIONS.size()):
		ui.region_select(region)
		for row in ui.rows.get_children():
			if row is GridContainer:
				for b in row.get_children():
					buttons += 1
					b.pressed.emit()
					expect(ui.details.text.contains("LEVEL %02d" % g.debug_selected_level),"Clickable level updates summary")
	expect(buttons == 100,"All 100 level slots are clickable across tabs")
	ui.god.button_pressed = true
	ui.max_upgrades = true
	ui.test_brimstone = true
	for number in range(1,72):
		g.debug_selected_level = number
		var info: Dictionary = ui.entry(number)
		ui.launch()
		expect(g.debug_session_active() and g.debug_run and g.level == number,"Every level starts in sandbox")
		expect(g.city_name() == info.city,"Launch uses displayed route city")
		expect(g.speed_level == 4 and g.rate_level == 4 and g.extra_bullet_level == 8 and g.damage_level == 6,"Max upgrades use real gameplay values")
		expect(g.god_mode and g.brimstone_unlocked and g.brimstone_level >= 1,"Testing options applied")
		if info.kind == "GUARDIAN" or info.kind == "MINIBOSS":
			g.begin_boss_intro()
			g.launch_boss()
			expect(g.boss_active,"Every miniboss/Guardian initializes")
		if number == 51:
			expect(g.level_time == 0 and not g.survival_complete and g.survival_spawn_totals.size() == 6,"51 starts survival at zero")
			expect(g.activate_brimstone(),"51 test BRIMSTONE activation")
		g.save_campaign_checkpoint("playing")
		g.erase_campaign_save()
		g.persist_brimstone_unlock()
		expect(FileAccess.get_file_as_bytes(path) == original,"Every jump preserves campaign file")
		expect(not FileAccess.file_exists(g.brimstone_unlock_path()),"No persistent ability unlock")
	ui.restore()
	expect(g.level == 13 and g.level_time == 19 and g.scrap == 877 and g.rate_level == 2 and g.speed_level == 1 and g.extra_bullet_level == 3,"Exit restores original exact campaign stats/time")
	expect(not g.debug_run and not g.debug_session_active() and not g.god_mode,"Exit restores ordinary behavior")
	expect(g.city_route == [3,1,0,2,4,9,8,6,5,7] and g.nm_route == [2,0,1,3],"Exit restores original routes")
	for order in permutations([0,1,2]):
		g.nm_route.assign(order+[3])
		ui.resolve_routes()
		for number in range(52,72):
			g.debug_selected_level = number
			ui.launch()
			var id: int = (order+[3])[int((number-52)/5)]
			expect(g.city_name() == g.MACEDONIA.CITIES[id],"All six NM orders resolve every level")
			if (number-51)%5 == 0:
				g.launch_boss()
				expect(g.boss.name == g.MACEDONIA.BOSSES[id],"NM boss follows city for all orders")
		ui.restore()
	for order in permutations([5,6,8,9]):
		g.city_route.assign([3,1,0,2,4]+order+[7])
		ui.resolve_routes()
		for number in range(26,51):
			var expected: String = g.CITY_NAMES[(order+[7])[int((number-26)/5)]]
			expect(ui.entry(number).city == expected,"All Bosnia flexible routes and locked Sarajevo")
	for order in permutations([0,1,2,3]):
		g.city_route.assign(order+[4])
		ui.resolve_routes()
		for number in range(1,26):
			expect(ui.entry(number).city == g.CITY_NAMES[(order+[4])[int((number-1)/5)]],"All Croatia routes and locked Zagreb")
	g.city_route.assign([0,1,2,3,4,5,6,7,8,9])
	g.nm_route.assign([3,2,2,99])
	ui.resolve_routes()
	expect(ui.route == g.city_route and ui.nm_route == [2,0,1,3],"Accepted legacy Bosnia order is preserved; corrupt NM normalizes only inside debug")
	ui.open()
	ui.max_upgrades = false
	ui.test_brimstone = false
	ui.god.button_pressed = false
	g.debug_selected_level = 51
	ui.launch()
	expect(not g.brimstone_unlocked and g.brimstone_level == 0 and not g.god_mode,"Off options support first-attempt survival")
	expect(g.rate_level == 2 and g.speed_level == 1 and g.extra_bullet_level == 3,"Max-off retains original loadout")
	g.lives = 1
	g.invulnerable = 0
	g.take_damage()
	g._process(0)
	expect(g.state == "gameover" and not g.awaiting_score_name,"Debug death retains Game Over without leaderboard submission")
	press(KEY_R)
	expect(g.state == "shop" and g.level == 51,"Debug survival retry uses existing Shop")
	press(KEY_ENTER)
	expect(g.state == "playing" and g.level_time == 0,"Debug retry preserves established direct survival restart at zero progress")
	expect(FileAccess.get_file_as_bytes(path) == original,"Death, grant and retry remain isolated")
	g.debug_run = false # Persistence guard must survive other helpers resetting this flag.
	g.erase_campaign_save()
	g.save_campaign_checkpoint("playing")
	expect(FileAccess.get_file_as_bytes(path) == original,"Independent session guard prevents writes/deletion")
	expect(not g.save_bindings() and not FileAccess.file_exists(g.controls_save_path()),"Debug cannot overwrite preferences")
	g.return_to_main_menu()
	expect(not g.debug_session_active() and not g.debug_run and g.level == 13,"Exit via menu restores normal session")
	g.save_campaign_checkpoint("playing")
	expect(FileAccess.get_file_as_bytes(path) != original,"Normal persistence resumes after sandbox exit")
	g.free()
	print("DEBUG LEVEL SELECT QA: %d checks, %d failures" % [checks,failures])
	quit(0 if failures == 0 else 1)
