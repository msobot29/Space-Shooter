extends SceneTree
## Fresh isolated profiles; no reads/writes of developer campaign or controls.

const GAME = preload("res://main.gd")
const ROUTE := [0,1,2,3,4,5,6,8,9,7]
var checks := 0
var failures := 0
var directory := ""
var profile_number := 0
var probe_profile := ""

class Fixture:
	extends "res://main.gd"
	var profile := ""
	func _ready() -> void:
		pass
	func campaign_save_path() -> String:
		return profile.path_join("campaign_save.cfg")

func expect(ok: bool, label: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		print("FAIL: ",label)

func game(profile: String = ""):
	var instance := Fixture.new()
	if profile.is_empty():
		profile_number += 1
		profile = directory.path_join(str(profile_number))
	DirAccess.make_dir_recursive_absolute(profile)
	instance.profile = profile
	instance.reset_bindings()
	instance.score_name_field = LineEdit.new()
	root.add_child(instance.score_name_field)
	instance.score_name_field.hide()
	instance.level = 50
	instance.state = "hq_dialogue"
	instance.city_route.assign(ROUTE)
	instance.hq_dialogue_index = 6
	instance.player_x = 179.0
	instance.lives = 2
	instance.score = 34567
	instance.scrap = 4321
	instance.speed_level = 3
	instance.rate_level = 4
	instance.extra_bullet_level = 7
	instance.damage_level = 6
	instance.ability_level = 3
	instance.arc_lightning_owned = true
	instance.brimstone_unlocked = true
	instance.white_orb_collected = true
	instance.bosnia_white_orb_secured = true
	return instance

func dispose(instance) -> void:
	instance.score_name_field.free()
	instance.free()

func inventory(instance) -> Array:
	return [instance.lives,instance.score,instance.scrap,instance.speed_level,instance.rate_level,
		instance.extra_bullet_level,instance.damage_level,instance.ability_level,instance.arc_lightning_owned,
		instance.plasma_cannon_active,instance.brimstone_unlocked,instance.brimstone_active,
		instance.white_orb_collected,instance.bosnia_white_orb_secured,instance.city_route.duplicate()]

func press(instance, code: Key) -> void:
	var event := InputEventKey.new()
	event.keycode = code
	event.physical_keycode = code
	event.pressed = true
	instance._unhandled_key_input(event)

func finish_opening(instance) -> void:
	for stage in range(7):
		if instance.state == "podgorica_intro":
			instance._process(instance.podgorica_intro_time)

func test_flow_and_protection() -> void:
	var instance = game()
	var original := inventory(instance)
	instance.advance_hq_dialogue()
	expect(instance.state == "montenegro_travel" and instance.montenegro_travel_elapsed == 0.0,"Final Captain line automatically starts departure and closes modal")
	expect(instance.level == 50 and instance.level_time == 0.0 and instance.enemies.is_empty() and instance.waves_spawned == 0,"No Level 51 combat/countdown at departure")
	var saved := FileAccess.get_file_as_bytes(instance.campaign_save_path())
	seed(883)
	var expected_rng := randf()
	seed(883)
	instance._process(1.0)
	instance.begin_montenegro_travel()
	expect(instance.montenegro_travel_elapsed == 1.0 and saved == FileAccess.get_file_as_bytes(instance.campaign_save_path()),"Duplicate begin does not restart travel or save twice")
	instance.finish_montenegro_travel()
	expect(instance.state == "montenegro_travel","Premature finish cannot start gameplay")
	for code in [KEY_A,KEY_D,KEY_SPACE,KEY_R,KEY_TAB,KEY_F2,KEY_F3,KEY_F4,KEY_O,KEY_ENTER,KEY_M]:
		press(instance,code)
		expect(instance.state == "montenegro_travel" and not instance.god_mode and not instance.debug_level_menu and not instance.debug_weapon_menu and not instance.ship_status_open,"Normal/debug key is blocked during travel: %s" % OS.get_keycode_string(code))
	instance.take_damage()
	expect(inventory(instance) == original,"Travel damage guard preserves lives and all equipment")
	expect(not instance.fire_weapon(),"Combat fire is disabled during travel")
	instance.spawn_wave()
	instance.spawn_survival_wave()
	expect(instance.enemies.is_empty() and instance.waves_spawned == 0,"Wave entry points cannot spawn during travel")
	press(instance,KEY_P)
	instance._process(100.0)
	expect(instance.game_paused and instance.montenegro_travel_elapsed == 1.0,"Pause freezes cinematic time even with large delta")
	press(instance,KEY_ESCAPE)
	instance._process(2.0)
	expect(instance.BRIMSTONE.travel_pose(instance.montenegro_travel_elapsed,instance.CAMPAIGN_BASE,Vector2(179,840))["phase"] == "BALKANS MAP TRAVEL","Map phase starts at three seconds")
	instance._process(6.0)
	expect(instance.montenegro_travel_elapsed == 9.0 and instance.enemies.is_empty(),"Arrival starts at nine seconds with no combat")
	instance._process(2.999)
	expect(instance.level_time == 0.0 and instance.state == "montenegro_travel" and inventory(instance) == original,"All progression remains intact until end of arrival")
	expect(is_equal_approx(randf(),expected_rng),"Travel consumes no gameplay RNG")
	instance._process(0.1)
	expect(instance.state == "podgorica_intro" and instance.level == 51 and instance.level_time == 0.0 and instance.waves_spawned == 0 and instance.enemies.is_empty(),"Twelve-second travel enters opening title, without first wave or forwarded time")
	expect(instance.player_x == 179.0 and instance.montenegro_just_arrived and inventory(instance) == original,"Arrival preserves ship position, equipment, orbs, score and route")
	var after_arrival := FileAccess.get_file_as_bytes(instance.campaign_save_path())
	instance.finish_montenegro_travel()
	expect(instance.state == "podgorica_intro" and instance.enemies.is_empty() and after_arrival == FileAccess.get_file_as_bytes(instance.campaign_save_path()),"Repeated travel finish never restarts opening/checkpoint")
	finish_opening(instance)
	instance._process(0.1)
	expect(instance.level_time > 0.0,"Survival timer advances on subsequent gameplay frames")
	instance.retry_podgorica()
	expect(instance.level == 51 and instance.state == "playing" and instance.level_time == 0.0 and not instance.montenegro_just_arrived,"Retry skips both HQ and travel")
	dispose(instance)

func test_continue() -> void:
	var instance = game()
	instance.begin_montenegro_travel()
	instance._process(7.0)
	var saved := FileAccess.get_file_as_bytes(instance.campaign_save_path())
	var resumed = game(instance.profile)
	resumed.state = "main_menu"
	resumed.continue_campaign()
	expect(resumed.save_available and resumed.state == "montenegro_travel" and resumed.montenegro_travel_elapsed == 0.0,"Continue at travel boundary resumes cinematic, not HQ debriefing")
	expect(saved == FileAccess.get_file_as_bytes(resumed.campaign_save_path()) and inventory(resumed) == inventory(instance),"Travel Continue preserves checkpoint bytes and campaign inventory")
	press(resumed,KEY_P)
	press(resumed,KEY_M)
	expect(resumed.state == "main_menu" and not resumed.game_paused and resumed.save_available,"Paused travel can exit safely to menu")
	resumed.continue_campaign()
	resumed._process(12.0)
	finish_opening(resumed)
	var playing_bytes := FileAccess.get_file_as_bytes(resumed.campaign_save_path())
	var in_mission = game(instance.profile)
	in_mission.continue_campaign()
	expect(in_mission.state == "playing" and in_mission.level == 51 and in_mission.level_time == 0.0,"Continue after arrival skips cinematic and starts mission checkpoint")
	expect(playing_bytes == FileAccess.get_file_as_bytes(in_mission.campaign_save_path()),"Mission Continue does not rewrite save")
	var legacy := ConfigFile.new()
	legacy.parse(saved.get_string_from_utf8())
	legacy.set_value("campaign","checkpoint","brimstone_briefing")
	legacy.save(instance.campaign_save_path())
	var old_bytes := FileAccess.get_file_as_bytes(instance.campaign_save_path())
	var old_save = game(instance.profile)
	old_save.continue_campaign()
	expect(old_save.state == "montenegro_travel" and old_save.hq_dialogue_index == 6,"Earlier BRIMSTONE announcement saves migrate to travel without replaying seven lines")
	expect(old_bytes == FileAccess.get_file_as_bytes(old_save.campaign_save_path()),"Legacy travel migration never rewrites source checkpoint")
	dispose(old_save)
	dispose(in_mission)
	dispose(resumed)
	dispose(instance)

func test_pose_continuity() -> void:
	var instance = game()
	var content = instance.BRIMSTONE
	expect(instance.campaign_hq_position() == instance.GEOGRAPHY.project(Vector2(15.15,44.55)),"Official Velebit HQ is shared")
	expect(content.TRAVEL_SECONDS == 12.0 and content.DEPARTURE_SECONDS == 3.0 and content.MAP_TRAVEL_SECONDS == 6.0 and content.ARRIVAL_SECONDS == 3.0,"Three phases total exactly twelve active seconds")
	var hq: Vector2 = instance.campaign_hq_position()
	var destination: Vector2 = instance.GEOGRAPHY.PODGORICA
	expect(destination.is_equal_approx(instance.GEOGRAPHY.project(instance.GEOGRAPHY.DATA.CITY_LON_LAT[10])) and destination.x > hq.x and destination.y > hq.y,"Velebit HQ to Podgorica route heads southeast")
	var prior_distance := hq.distance_to(destination)
	var forward_only := true
	var aligned := true
	for sample in range(901):
		var pose: Dictionary = content.travel_pose(float(sample)/100.0,hq,Vector2(360,840),destination)
		var point: Vector2 = pose["route_position"]
		var distance := point.distance_to(destination)
		forward_only = forward_only and distance <= prior_distance+0.0001
		aligned = aligned and Vector2(pose["position"]).is_equal_approx(point*float(pose["zoom"])+Vector2(pose["offset"]))
		prior_distance = distance
	expect(forward_only and prior_distance < 0.001,"Ship always advances toward Montenegro and reaches its destination")
	expect(aligned,"Ship, route and markers share the camera transform throughout map flight")
	var overview: Dictionary = content.travel_pose(6.0,hq,Vector2(360,840),destination)
	var start_screen := hq*float(overview["zoom"])+Vector2(overview["offset"])
	var end_screen := destination*float(overview["zoom"])+Vector2(overview["offset"])
	expect(start_screen.distance_to(end_screen) > 100 and (start_screen+end_screen).is_equal_approx(Vector2(720,1040)),"Overview camera centers actual geographic endpoints")
	for resolution in [Vector2(1280,720),Vector2(1920,1080),Vector2(960,720),Vector2(720,960)]:
		# The project's canvas stretch applies the same viewport mapping to all art.
		var factor := minf(resolution.x/720.0,resolution.y/960.0)
		var margin: Vector2 = (resolution-Vector2(720,960)*factor)*0.5
		var start_pixel: Vector2 = start_screen*factor+margin
		var end_pixel: Vector2 = end_screen*factor+margin
		expect(Rect2(Vector2.ZERO,resolution).has_point(start_pixel) and Rect2(Vector2.ZERO,resolution).has_point(end_pixel) and end_pixel.x > start_pixel.x and end_pixel.y > start_pixel.y,"Both markers remain visible and southeast-directed at %s" % resolution)
	for x in [28.0,360.0,692.0]:
		var landing := Vector2(x,instance.PLAYER_Y)
		var previous: Dictionary = content.travel_pose(0,hq,landing,destination)
		var maximum_step := 0.0
		var all_finite := true
		for frame in range(1,1201):
			var pose: Dictionary = content.travel_pose(float(frame)/100.0,hq,landing,destination)
			var pos: Vector2 = pose["position"]
			maximum_step = maxf(maximum_step,pos.distance_to(previous["position"]))
			all_finite = all_finite and pos.is_finite() and float(pose["scale"]) > 0.0
			previous = pose
		expect(all_finite and maximum_step < 3.1,"1200 trajectory samples have no teleport/stall-sized position jumps")
		for boundary in [3.0,9.0]:
			var before: Dictionary = content.travel_pose(boundary-0.001,hq,landing,destination)
			var at: Dictionary = content.travel_pose(boundary,hq,landing,destination)
			var after: Dictionary = content.travel_pose(boundary+0.001,hq,landing,destination)
			var velocity_before: Vector2 = (Vector2(at["position"])-Vector2(before["position"]))/0.001
			var velocity_after: Vector2 = (Vector2(after["position"])-Vector2(at["position"]))/0.001
			expect(velocity_before.distance_to(velocity_after) < 1.0,"Phase boundary has continuous ship velocity")
			expect(absf(float(before["scale"])-float(after["scale"])) < 0.001 and Vector2.from_angle(before["rotation"]).dot(Vector2.from_angle(after["rotation"])) > 0.9999,"Scale and rotation are continuous at phase boundary")
		var final: Dictionary = content.travel_pose(12.0,hq,landing,destination)
		expect(Vector2(final["position"]).is_equal_approx(landing) and is_equal_approx(final["scale"],1.0) and is_zero_approx(final["rotation"]) and is_equal_approx(final["engine"],1.0),"Cinematic ends at exact live ship pose")
	dispose(instance)

func _initialize() -> void:
	directory = ProjectSettings.globalize_path("res://build/montenegro-travel-qa/profile-%d" % Time.get_ticks_usec())
	for argument in OS.get_cmdline_user_args():
		if argument.begins_with("--probe-profile="):
			probe_profile = argument.trim_prefix("--probe-profile=")
	call_deferred("run_tests" if probe_profile.is_empty() else "probe_restart")

func probe_restart() -> void:
	if not probe_profile.begins_with(ProjectSettings.globalize_path("res://build/montenegro-travel-qa/")):
		quit(2)
		return
	var instance = game(probe_profile)
	var saved := FileAccess.get_file_as_bytes(instance.campaign_save_path())
	var config := ConfigFile.new()
	config.parse(saved.get_string_from_utf8())
	var expected_state: String = config.get_value("campaign","checkpoint")
	instance.continue_campaign()
	expect(instance.state == expected_state and instance.level_time == 0.0,"New process resumes the correct side of the arrival boundary")
	expect(saved == FileAccess.get_file_as_bytes(instance.campaign_save_path()),"New process Continue preserves checkpoint bytes")
	if instance.state == "montenegro_travel":
		instance._process(12.0)
	finish_opening(instance)
	expect(instance.level == 51 and instance.state == "playing" and instance.level_time == 0.0 and instance.waves_spawned == 1,"New process reaches gameplay with exactly one wave and fresh timer")
	dispose(instance)
	print("MONTENEGRO RESTART QA: ",checks," checks, ",failures," failures")
	quit(1 if failures else 0)

func run_tests() -> void:
	test_flow_and_protection()
	test_continue()
	test_pose_continuity()
	var probe = game()
	probe.begin_montenegro_travel()
	var marker := FileAccess.open("res://build/montenegro-travel-qa/profile-for-probe.txt",FileAccess.WRITE)
	marker.store_string(probe.profile)
	marker.close()
	dispose(probe)
	var intro_probe = game()
	intro_probe.begin_montenegro_travel()
	intro_probe._process(12.0)
	var intro_marker := FileAccess.open("res://build/montenegro-travel-qa/intro-profile-for-probe.txt",FileAccess.WRITE)
	intro_marker.store_string(intro_probe.profile)
	intro_marker.close()
	dispose(intro_probe)
	print("MONTENEGRO TRAVEL QA: ",checks," checks, ",failures," failures")
	quit(1 if failures else 0)
