extends "res://main.gd"
## MCP gameplay QA, actual combat update, isolated from startup and player saves.
var preview_time := 0.0
var preview_city := -1
var frames := 0
var frame_costs: Array[float] = []
var captured_window := false
var captured_fullscreen := false
var changed_mode := false
var previous_mode := DisplayServer.WINDOW_MODE_WINDOWED
func screenshot(label: String) -> void:
	await RenderingServer.frame_post_draw
	var path := "res://build/croatia-final-qa/live-%s-%s.png"%[city_name().to_lower(),label]
	get_viewport().get_texture().get_image().save_png(path)
	print("LIVE CAPTURE ",path," mode=",DisplayServer.window_get_mode()," physical=",DisplayServer.window_get_size()," fps=",Engine.get_frames_per_second())
func _notification(_what: int) -> void: pass
func save_campaign_checkpoint(_checkpoint: String = "playing") -> void: pass
func save_high_scores() -> void: pass
func save_video_settings() -> void: pass
func update_window_tracking(_delta: float) -> void: pass
func _ready() -> void:
	font = ThemeDB.fallback_font
	reset_bindings()
	scale = Vector2.ONE*DESIGN_TO_GAME_SCALE
	city_route.assign([0,1,2,3,4])
	debug_run = true
	# Damage immunity in this fixture avoids the debug god-mode one-shot damage
	# multiplier, so Guardian attack phases remain active during visual QA.
	god_mode = false
	invulnerable = 1000
	if "--guardian-only" in OS.get_cmdline_user_args(): preview_time = 48
	previous_mode = DisplayServer.window_get_mode()
	print("CROATIA MCP: isolated actual gameplay, save writes disabled")
func _process(delta: float) -> void:
	preview_time += delta
	var city := mini(4,int(preview_time/12))
	if city != preview_city:
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
		captured_window = false
		captured_fullscreen = false
		changed_mode = false
		preview_city = city
		level = [3,8,13,18,25][city]
		state = "playing"
		level_time = 3
		player_x = W*.5
		enemies.clear()
		enemy_bullets.clear()
		radial_bullets.clear()
		boss.clear()
		boss_active = false
		waves_spawned = 1
		spawn_wave()
		if city == 4:
			launch_boss()
			boss.pos = Vector2(W*.5,290)
			state = "playing"
		print("LIVE CITY ",city_name()," level=",level," fps=",Engine.get_frames_per_second())
	var start := Time.get_ticks_usec()
	super._process(delta)
	if frames%30 == 0: fire_weapon()
	frames += 1
	frame_costs.append((Time.get_ticks_usec()-start)/1000.0)
	var local_time := fmod(preview_time,12.0)
	if local_time > 5 and not captured_window:
		captured_window = true
		screenshot.call_deferred("windowed")
	if local_time > 6 and not changed_mode:
		changed_mode = true
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN)
	if local_time > 10 and not captured_fullscreen:
		captured_fullscreen = true
		screenshot.call_deferred("fullscreen")
	if preview_time > 60:
		frame_costs.sort()
		print("CROATIA LIVE COMPLETE frames=",frames," fps=",Engine.get_frames_per_second()," update_median_ms=",frame_costs[int(frame_costs.size()*.5)]," update_p95_ms=",frame_costs[int(frame_costs.size()*.95)])
		DisplayServer.window_set_mode(previous_mode)
		set_process(false)
