extends Node
## Isolated deterministic real-code profiling. Never reads/writes player profiles.
const GAME = preload("res://main.gd")
var output := "res://build/spawn-intro-qa"
var records: Array = []
var viewport: SubViewport
var label_tag := "before"
class ProfileGame extends "res://main.gd":
	var timings: Dictionary = {}
	var profile := ""
	func _ready() -> void: pass
	func _process(_delta: float) -> void: pass
	func key_down(_action: int) -> bool: return false
	func campaign_save_path() -> String: return profile.path_join("campaign.cfg")
	func controls_save_path() -> String: return profile.path_join("controls.cfg")
	func save_high_scores() -> void: pass
	func save_video_settings() -> void: pass
	func load_video_settings() -> void: pass
	func measure(key: String, tick: int) -> void: timings[key] = float(timings.get(key,0))+(Time.get_ticks_usec()-tick)/1000.0
	func step(delta: float) -> void:
		var tick := Time.get_ticks_usec()
		super._process(delta)
		measure("process",tick)
	func _draw() -> void:
		var tick := Time.get_ticks_usec()
		super._draw()
		measure("draw_script",tick)
	func spawn_wave() -> void:
		var tick := Time.get_ticks_usec()
		super.spawn_wave()
		measure("spawn",tick)
	func update_enemies(delta: float) -> void:
		var tick := Time.get_ticks_usec()
		super.update_enemies(delta)
		measure("enemies",tick)
	func update_bullets(delta: float) -> void:
		var tick := Time.get_ticks_usec()
		super.update_bullets(delta)
		measure("bullets",tick)
	func update_effects(delta: float) -> void:
		var tick := Time.get_ticks_usec()
		super.update_effects(delta)
		measure("effects",tick)
	func update_scenery(delta: float) -> void:
		var tick := Time.get_ticks_usec()
		super.update_scenery(delta)
		measure("scenery",tick)
	func update_pickups(delta: float) -> void:
		var tick := Time.get_ticks_usec()
		super.update_pickups(delta)
		measure("pickups",tick)
	func draw_enemy_destructions() -> void:
		var tick := Time.get_ticks_usec()
		super.draw_enemy_destructions()
		measure("death_draw",tick)
	func draw_campaign_background() -> void:
		var tick := Time.get_ticks_usec()
		super.draw_campaign_background()
		measure("background_draw",tick)

func _ready() -> void: run.call_deferred()

func game(lv: int) -> ProfileGame:
	var g := ProfileGame.new()
	g.profile = ProjectSettings.globalize_path(output.path_join("profile-%s-%d" % [label_tag,lv]))
	DirAccess.make_dir_recursive_absolute(g.profile)
	g.font = ThemeDB.fallback_font
	g.reset_bindings()
	g.W = 900
	g.H = 1200
	g.PLAYER_Y = 960
	g.scale = Vector2.ONE*g.DESIGN_TO_GAME_SCALE
	g.level = lv
	g.state = "playing"
	g.city_route.assign([1,2,0,3,4,5,6,8,9,7]) # Zadar is third city, matching recording.
	if lv >= 52:
		g.nm_route.assign([0,1,2,3])
		g.nm_completed = clampi(int((lv-52)/5.0),0,4)
		g.nm_story_done = true
		g.nm_weapons_unlocked = true
	if lv >= 72:
		g.sr_route.assign([0,1,2,3])
		g.sr_completed = clampi(int((lv-72)/7.0),0,4)
	g.score_name_field = LineEdit.new()
	g.add_child(g.score_name_field)
	viewport.add_child(g)
	g.start_level()
	g.invulnerable = 2000
	return g

func effects(g) -> int: return g.destruction_effects.size()+g.explosions.size()+g.armor_fragments.size()+g.coral_armor_sparks.size()+g.arc_lightning_effects.size()

func sample(g, phase: String, frames: int, simulate: bool = true) -> void:
	var values: Array[float] = []
	var peak := {"enemies":0,"projectiles":0,"effects":0,"nodes":0,"objects":0,"draw_calls":0}
	var sums := {}
	var maxima := {}
	for frame in range(frames):
		g.timings.clear()
		var tick := Time.get_ticks_usec()
		g.invulnerable = 2000
		if simulate: g.step(1.0/60)
		else: g.queue_redraw()
		await get_tree().process_frame
		await RenderingServer.frame_post_draw
		values.append((Time.get_ticks_usec()-tick)/1000.0)
		for key in g.timings:
			sums[key] = float(sums.get(key,0))+float(g.timings[key])
			maxima[key] = maxf(float(maxima.get(key,0)),float(g.timings[key]))
		peak.enemies = maxi(peak.enemies,g.enemies.size())
		peak.projectiles = maxi(peak.projectiles,g.player_bullets.size()+g.enemy_bullets.size()+g.radial_bullets.size())
		peak.effects = maxi(peak.effects,effects(g))
		peak.nodes = maxi(peak.nodes,int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT)))
		peak.objects = maxi(peak.objects,int(Performance.get_monitor(Performance.OBJECT_COUNT)))
		peak.draw_calls = maxi(peak.draw_calls,int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)))
	var total := 0.0
	for value in values: total += value
	values.sort()
	for key in sums: sums[key] /= frames
	var result := {"level":g.level,"phase":phase,"frames":frames,"fps":frames*1000/total,"avg_ms":total/frames,"max_ms":values.back(),"min_fps":1000/values.back(),"p95_ms":values[mini(frames-1,int(frames*.95))],"script_avg_ms":sums,"script_max_ms":maxima,"engine_aggregate_physics_ms":Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS)*1000,"peak":peak}
	if RenderingServer.has_method("get_frame_setup_time_cpu"): result["render_setup_ms"] = RenderingServer.call("get_frame_setup_time_cpu")
	records.append(result)
	print("PROFILE ",JSON.stringify(result))

func screenshot(g, name_text: String) -> void:
	g.invulnerable = 0
	g.queue_redraw()
	await get_tree().process_frame
	await RenderingServer.frame_post_draw
	viewport.get_texture().get_image().save_png(output.path_join(label_tag+"-"+name_text+".png"))

func run() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--tag="): label_tag = arg.trim_prefix("--tag=")
		if arg.begins_with("--output="): output = arg.trim_prefix("--output=")
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(output))
	viewport = SubViewport.new()
	viewport.size = Vector2i(960,1280)
	viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(viewport)
	var view := TextureRect.new()
	view.texture = viewport.get_texture()
	view.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	view.size = Vector2(540,720)
	view.position.x = 370
	add_child(view)
	get_window().size = Vector2i(1280,720)
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	for lv in [15,35,56,96,50]:
		seed(511000+lv)
		var g := game(lv)
		if lv == 50:
			g.start_level(true)
			g.step(g.BOSS_INTRO_SECONDS+.01)
			g.spin_rotation = 1
			g.fire_adriatic_storm_pulse()
			await sample(g,"boss-projectiles",90)
			g.free()
			continue
		g.enemies.clear()
		g.waves_spawned = 0
		for frame in range(5):
			g.queue_redraw()
			await get_tree().process_frame
			await RenderingServer.frame_post_draw
		await sample(g,"before-entry",15,false)
		var before_objects := Performance.get_monitor(Performance.OBJECT_COUNT)
		var before_nodes := Performance.get_monitor(Performance.OBJECT_NODE_COUNT)
		g.timings.clear()
		g.spawn_wave()
		records.append({"level":lv,"phase":"activation","spawn_ms":g.timings.get("spawn",0),"new_objects":Performance.get_monitor(Performance.OBJECT_COUNT)-before_objects,"new_nodes":Performance.get_monitor(Performance.OBJECT_NODE_COUNT)-before_nodes,"enemies":g.enemies.size()})
		await sample(g,"entry-first-frames",90)
		g.spawn_wave()
		g.update_enemies(6.0)
		g.level_time = 9
		for i in range(32): g.launch_enemy_shot(Vector2(35+i*26,250+(i%4)*60),Vector2(0,180),Color(.9,.4,.5))
		await sample(g,"crowded",90)
		await screenshot(g,"dense-%d" % lv)
		g.timings.clear()
		var kill_tick := Time.get_ticks_usec()
		for index in range(g.enemies.size()-1,-1,-1): g.apply_enemy_weapon_damage(index,10000,6)
		var callback_ms := (Time.get_ticks_usec()-kill_tick)/1000.0
		g.queue_redraw()
		await get_tree().process_frame
		await RenderingServer.frame_post_draw
		records.append({"level":lv,"phase":"mass-kill-callback","ms":callback_ms,"callback_and_first_frame_ms":(Time.get_ticks_usec()-kill_tick)/1000.0,"effects":effects(g),"drops":g.drops.size()})
		viewport.get_texture().get_image().save_png(output.path_join(label_tag+"-destruction-%d.png" % lv))
		await sample(g,"destruction",32,false)
		# Still run effect lifetime updates; frozen draw below isolates worst overdraw.
		g.update_effects(2)
		await sample(g,"following-transition",20)
		g.free()
	for lv in [12,14]:
		var g := game(lv)
		g.enemies.clear()
		g.waves_spawned = 2
		g.begin_level_transition()
		g.level_transition_time = (1.8 if label_tag.contains("after") else g.LEVEL_TITLE_SECONDS)*.5
		await screenshot(g,"intro-%d" % lv)
		g.free()
	var report := FileAccess.open(output.path_join(label_tag+"-profile.json"),FileAccess.WRITE)
	report.store_string(JSON.stringify({"debug_build":OS.is_debug_build(),"gpu":RenderingServer.get_video_adapter_name(),"physics_note":"Coroutine harness engine aggregate includes deferred work; not an isolated game physics timer. Combat uses no PhysicsBody2D nodes.","records":records},"\t"))
	get_tree().quit()
