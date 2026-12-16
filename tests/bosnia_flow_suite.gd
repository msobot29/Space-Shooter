extends "res://tests/serbian_roster_suite.gd"
var orders_checked := 0

func bosnia_entry():
	var g := traced(25)
	g.city_route.assign([0,1,2,3,4])
	g.city_blocks_completed = 5
	g.state = "hq_dialogue"
	g.hq_dialogue_index = g.current_hq_lines().size()-1
	g.advance_hq_dialogue()
	return g

func choose(g, id: int) -> void:
	var completed: int = g.city_blocks_completed
	g.show_mission_briefing(id)
	expect(g.state == "mission_briefing","Map selection opens real briefing")
	g.start_city_flight(id)
	expect(g.state == "city_flight" and g.city_blocks_completed == completed,"Selecting/travel never liberates active city")
	g.step(g.CITY_FLIGHT_SECONDS)
	if g.state == "intermission": g.step(g.LEVEL_INTRO.DURATION)

func drive_block(g, ending: int, id: int) -> bool:
	var starting_completed: int = g.city_blocks_completed
	var checked_boss := false
	for frame in range(4000):
		if ending == 50 and g.city_blocks_completed == 10:
			return g.state == "shop_arrival" and g.departure_destination == "hq"
		if g.state == "shop" and not g.pre_boss_shop:
			expect(g.level == ending and g.CITY_PROGRESS.completion_shop(g),"Only completed miniboss block opens city-completion Shop")
			expect(g.city_blocks_completed == starting_completed+1,"Exactly one liberation credit after real boss/reward window")
			return true
		if g.state == "shop" and g.pre_boss_shop: press(g,KEY_ENTER)
		g.invulnerable = 1000
		g.step(.1)
		if g.state == "playing":
			if g.boss_active and not g.boss.is_empty():
				if not checked_boss:
					expect(g.level == ending and g.boss.city == id and g.boss.city_name == g.CITY_NAMES[id],"Miniboss identity follows chosen city and block")
					checked_boss = true
				g.apply_boss_weapon_damage({"boss_damage":10000.0})
			else:
				for index in range(g.enemies.size()-1,-1,-1):
					if g.enemies[index].pos.y > 110: g.apply_enemy_weapon_damage(index,10000,6)
		if g.state in ["boss_intro","boss_rewards"] and g.city_blocks_completed == starting_completed:
			expect(g.city_blocks_completed == starting_completed,"Boss introduction/reward collection cannot prematurely credit city")
	return false

func entry_and_orders() -> void:
	for a in [5,6,8,9]:
		for b in [5,6,8,9]:
			if b == a: continue
			for c in [5,6,8,9]:
				if c in [a,b]: continue
				var d: int = [5,6,8,9].filter(func(id):return id not in [a,b,c])[0]
				var order := [a,b,c,d]
				var g = bosnia_entry()
				expect(g.state == "city_select" and g.level == 26 and g.city_blocks_completed == 5,"HQ opens Bosnia map, never level-26 completion Shop")
				expect([5,6,8,9].all(func(id):return g.city_selectable(id)) and not g.city_selectable(7),"Four noncapitals available, Sarajevo locked")
				for block in range(4):
					var before_scroll: float = g.scenery_time
					choose(g,order[block])
					expect(g.level == 26+block*5 and g.state == "playing" and g.waves_spawned == 1,"Selected city enters correct first level, Wave 1")
					expect(g.city_blocks_completed == 5+block and not g.CITY_PROGRESS.completion_shop(g),"Active city is not liberated at entry")
					expect(not g.city_selectable(7),"Sarajevo cannot unlock from appending active fourth city")
					if g.level%5 == 0: g.complete_level()
					else: g.begin_departure("shop")
					expect(g.state == "playing" and g.city_blocks_completed == 5+block,"Invalid Shop/completion call cannot manufacture liberation")
					expect(drive_block(g,30+block*5,order[block]),"Natural five-level block and required miniboss: "+str(order))
					expect(g.scenery_time > before_scroll,"Combat/transition backgrounds keep scrolling")
					var completed: int = g.city_blocks_completed
					g.complete_level()
					expect(g.city_blocks_completed == completed,"Duplicate completion callback does not credit twice")
					press(g,KEY_ENTER)
					expect(g.state == "city_select" and g.level == 31+block*5 and g.city_route.size() == completed,"Shop returns to selection without automatically choosing next city")
					expect(g.city_selectable(7) == (block == 3),"Sarajevo unlocks only after all four proven city victories")
				choose(g,7)
				expect(g.level == 46 and g.city_name() == "SARAJEVO","Sarajevo always occupies final Bosnia block")
				expect(drive_block(g,50,7),"Sarajevo 46-50 reaches real HQ ending")
				expect(g.city_blocks_completed == 10 and g.city_route.back() == 7,"Drowned King victory credits final city once")
				g.finish_shop_arrival()
				for line in range(g.current_hq_lines().size()):
					if g.state == "hq_dialogue": g.advance_hq_dialogue()
				expect(g.state == "montenegro_travel" and g.level == 50,"Level 50 preserves subsequent Montenegro story flow")
				var checkpoint := ConfigFile.new()
				checkpoint.load(g.campaign_save_path())
				var decoded: Dictionary = g.decode_campaign_save(checkpoint)
				expect(not decoded.is_empty() and decoded.checkpoint == "montenegro_travel" and decoded.city_blocks_completed == 10,"Post-Level50 story checkpoint preserves all victories")
				orders_checked += 1
				g.free()

func save_and_debug_tests() -> void:
	var g = bosnia_entry()
	g.save_campaign_checkpoint("city_select")
	var cfg := ConfigFile.new()
	cfg.load(g.campaign_save_path())
	cfg.erase_section_key("campaign","city_blocks_completed")
	cfg.set_value("campaign","checkpoint","shop")
	cfg.save(g.campaign_save_path())
	var saved := FileAccess.get_file_as_bytes(g.campaign_save_path())
	g.continue_campaign()
	expect(g.save_available and g.state == "city_select" and g.level == 26 and g.city_blocks_completed == 5,"Known old Shop26 checkpoint migrates to Bosnia selection")
	expect(FileAccess.get_file_as_bytes(g.campaign_save_path()) == saved,"Migration does not rewrite real progress on load")
	press(g,KEY_F2)
	var selector = g.get_debug_selector()
	selector.select(26)
	press(g,KEY_ENTER)
	expect(g.debug_session_active() and g.city_blocks_completed == 5 and g.city_route.size() == 6,"F2 scaffolds prior victories, never active-city liberation")
	g.step(g.LEVEL_INTRO.DURATION)
	var active_city: int = g.city_route[5]
	expect(g.level == 26 and g.waves_spawned == 1 and g.state == "playing","F2 Level26 uses real first wave")
	expect(drive_block(g,30,active_city),"F2 block completes via normal AI/scheduler/rewards")
	press(g,KEY_ENTER)
	expect(g.state == "city_select" and g.city_blocks_completed == 6,"F2 completion returns to Bosnia map")
	expect(FileAccess.get_file_as_bytes(g.campaign_save_path()) == saved,"Entire F2 city block leaves real save bytes untouched")
	selector.restore()
	expect(not g.debug_session_active() and g.state == "city_select" and g.city_blocks_completed == 5,"Return to campaign restores original map ledger")
	# An explicit contradictory victory count is rejected, never downgraded silently.
	cfg.set_value("campaign","city_route",[0,1,2,3,4,5])
	cfg.set_value("campaign","checkpoint","playing")
	cfg.set_value("campaign","city_blocks_completed",6)
	cfg.save(g.campaign_save_path())
	saved = FileAccess.get_file_as_bytes(g.campaign_save_path())
	g.read_campaign_save()
	expect(not g.save_available and g.campaign_progress_notice.contains("NEEDS REVIEW"),"Contradictory active-city victory requires review")
	expect(FileAccess.get_file_as_bytes(g.campaign_save_path()) == saved,"Inconsistent save is preserved verbatim")
	g.request_new_campaign()
	expect(g.state == "menu_confirm_new" and FileAccess.get_file_as_bytes(g.campaign_save_path()) == saved,"Invalid save still requires confirmation before a new campaign")
	g.level = 26
	g.city_route.assign([0,1,2,3,4,5])
	g.city_blocks_completed = 6
	g.save_campaign_checkpoint("playing")
	expect(FileAccess.get_file_as_bytes(g.campaign_save_path()) == saved,"Inconsistent live state cannot overwrite existing campaign save")
	cfg.erase_section_key("campaign","city_blocks_completed")
	cfg.set_value("campaign","checkpoint","shop")
	var decoded: Dictionary = g.decode_campaign_save(cfg)
	expect(decoded.checkpoint == "playing" and decoded.city_blocks_completed == 5,"Old selected-city Shop26 resumes unfinished city rather than granting victory")
	cfg.set_value("campaign","level",30)
	decoded = g.decode_campaign_save(cfg)
	expect(decoded.checkpoint == "shop" and decoded.city_blocks_completed == 6,"Legitimate old post-miniboss Shop keeps liberation")
	cfg.set_value("campaign","level",46)
	cfg.set_value("campaign","checkpoint","playing")
	cfg.set_value("campaign","city_route",[0,1,2,3,4,5,6,7,8,9])
	expect(g.decode_campaign_save(cfg).is_empty(),"Unfinished obsolete capital order is not silently relabelled")
	cfg.set_value("campaign","level",50)
	cfg.set_value("campaign","checkpoint","hq_dialogue")
	decoded = g.decode_campaign_save(cfg)
	expect(not decoded.is_empty() and decoded.city_blocks_completed == 10 and decoded.city_route.back() == 9,"Already finished historical region retains all progress into later campaigns")
	g.free()

func regional_gate_audit() -> void:
	var g := traced(21)
	g.city_route.assign([0,1,2,3])
	g.city_blocks_completed = 3
	expect(not g.city_selectable(4),"Selecting fourth Croatia city cannot unlock Zagreb")
	g.city_blocks_completed = 4
	expect(g.city_selectable(4),"Four completed Croatia cities unlock Zagreb")
	g.city_route.append(4)
	expect(not g.city_selectable(5),"Active Zagreb cannot unlock Bosnia before victory/HQ")
	expect(not g.MACEDONIA.selectable(3,[0,1,2],2) and g.MACEDONIA.selectable(3,[0,1,2],3),"Skopje already uses separate completion ledger")
	expect(not g.SERBIA.selectable(3,[0,1,2],2) and g.SERBIA.selectable(3,[0,1,2],3),"Belgrade already uses separate completion ledger")
	g.free()
	g = traced(25)
	g.city_route.assign([0,1,2,3,4])
	g.city_blocks_completed = 4
	g.start_level(true)
	g.step(g.BOSS_INTRO_SECONDS+.01)
	g.apply_boss_weapon_damage({"boss_damage":100000.0})
	g.apply_boss_weapon_damage({"boss_damage":100000.0})
	g.step(.01)
	expect(g.city_blocks_completed == 4 and g.state == "boss_rewards","Croatian Guardian death waits for real reward cleanup")
	for frame in range(600):
		if g.state == "shop_arrival": break
		g.step(.1)
	expect(g.city_blocks_completed == 5 and g.departure_destination == "hq","Actual Croatian Guardian victory reaches HQ without skipping ledger")
	g.finish_shop_arrival()
	for line in range(g.current_hq_lines().size()):
		if g.state == "hq_dialogue": g.advance_hq_dialogue()
	expect(g.state == "city_select" and g.level == 26 and g.city_blocks_completed == 5,"Full Guardian25 -> rewards -> HQ -> Bosnia map")
	g.free()

func run() -> void:
	output = "res://build/bosnia-flow-qa"
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(output))
	entry_and_orders()
	save_and_debug_tests()
	regional_gate_audit()
	var f := FileAccess.open(output.path_join("report.json"),FileAccess.WRITE)
	f.store_string(JSON.stringify({"checks":checks,"failures":failures,"orders":orders_checked},"\t"))
	print("BOSNIA FLOW QA: %d checks, %d failures, %d orders" % [checks,failures,orders_checked])
	get_tree().quit(1 if failures else 0)
