extends SceneTree

const MAIN := preload("res://main.tscn")
const ROUTE := [0,1,2,3,4,5,6,7,8,9]

func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	for scenario in [{"level":1,"city":"ZADAR"},{"level":26,"city":"MOSTAR"},{"level":52,"city":"OHRID"},{"level":56,"city":"OHRID MINIBOSS"}]:
		var game = MAIN.instantiate()
		root.add_child(game)
		await process_frame
		game.debug_run = true
		game.god_mode = true
		game.level = int(scenario["level"])
		game.city_route.assign(ROUTE)
		if game.level >= 52:
			game.nm_route.assign([0,1,2,3])
			game.nm_completed = int(float(game.level-52)/5.0)
			game.nm_story_done = true
			game.nm_weapons_unlocked = true
		game.start_level()
		var visible_peak := 0
		var projectile_peak := 0
		var frames := 0
		var frame_total_usec := 0
		var frame_max_usec := 0
		for frame in range(900): # 30 seconds of level time, 30 simulated updates per second.
			var started := Time.get_ticks_usec()
			game._process(1.0/30.0)
			var elapsed_usec := Time.get_ticks_usec()-started
			frame_total_usec += elapsed_usec
			frame_max_usec = maxi(frame_max_usec,elapsed_usec)
			frames += 1
			var visible := 0
			for enemy in game.enemies:
				var pos: Vector2 = enemy["pos"]
				if not enemy.get("nm_waiting",false) and pos.x >= 0 and pos.x <= game.W and pos.y >= 0 and pos.y <= game.H:
					visible += 1
			visible_peak = maxi(visible_peak,visible)
			projectile_peak = maxi(projectile_peak,game.enemy_bullets.size()+game.radial_bullets.size())
		print("DENSITY SIM %s: total=%d active_peak=%d projectile_peak=%d avg_update=%.3fms max_update=%.3fms" % [scenario["city"],game.enemies.size(),visible_peak,projectile_peak,float(frame_total_usec)/frames/1000.0,float(frame_max_usec)/1000.0])
		game.queue_free()
		await process_frame
	for requested_count in [10,40,55,65]:
		var game = MAIN.instantiate()
		root.add_child(game)
		await process_frame
		game.debug_run = true
		game.god_mode = true
		game.level = 26
		game.city_route.assign(ROUTE)
		game.start_level()
		game.enemies.clear()
		game.waves_spawned = 2
		game.level_time = 12.0
		for index in range(requested_count):
			var kind := index%6
			var pos := Vector2(45.0+float(index%9)*78.0,145.0+floorf(float(index)/9.0)*62.0)
			game.enemies.append({"kind":kind,"hp":10.0,"pos":pos,"prev_pos":pos,"start":pos-Vector2(0,60),"target":pos,
				"age":4.0,"delay":0.0,"path":index%4,"side":1.0 if index%2 else -1.0,"offset":float(index)*.26,
				"armor_left":3 if kind==4 else 0})
		var total_usec := 0
		var max_usec := 0
		for frame in range(300):
			var started := Time.get_ticks_usec()
			game._process(1.0/30.0)
			var elapsed_usec := Time.get_ticks_usec()-started
			total_usec += elapsed_usec
			max_usec = maxi(max_usec,elapsed_usec)
		print("DENSITY STRESS %d: avg_update=%.3fms max_update=%.3fms projectiles=%d" % [requested_count,float(total_usec)/300000.0,float(max_usec)/1000.0,game.enemy_bullets.size()+game.radial_bullets.size()])
		game.queue_free()
		await process_frame
	quit(0)
