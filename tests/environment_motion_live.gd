extends Node
const FX = preload("res://environment_motion.gd")
class Game extends "res://main.gd":
	func _ready() -> void: pass
	func _process(_delta: float) -> void: pass
	func step(delta: float) -> void: super._process(delta)
	func _notification(_what: int) -> void: pass
	func update_window_tracking(_delta: float) -> void: pass
	func save_video_settings() -> void: pass
	func save_campaign_checkpoint(_checkpoint: String = "playing") -> void: pass
	func save_high_scores() -> void: pass
const CASES := [3,13,28,38,51,53,68,74,88]
var elapsed := 0.0
var case_index := -1
var g: Game
var samples := {false:[],true:[]}
var cpu := {false:[],true:[]}
var captured := false
func _ready() -> void:
	FX.prepare()
	print("MOTION LIVE: active combat, isolated from startup and save writes")
func report() -> void:
	for on in [false,true]:
		var times: Array = samples[on]
		var costs: Array = cpu[on]
		if times.is_empty(): continue
		times.sort()
		costs.sort()
		print("LIVE PROFILE level=",g.level," city=",g.city_name()," enabled=",on," samples=",times.size()," frame_median_ms=",times[int(times.size()*.5)]," frame_p95_ms=",times[int(times.size()*.95)]," cpu_p95_ms=",costs[int(costs.size()*.95)])
func screenshot() -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("res://build/environment-motion-qa/live-%d.png"%g.level)
func _process(delta: float) -> void:
	elapsed += delta
	var next := int(elapsed/5.0)
	if next >= CASES.size():
		report()
		FX.settings.enabled = true
		print("ENVIRONMENT LIVE COMPLETE")
		set_process(false)
		return
	if next != case_index:
		if g != null:
			report()
			g.free()
		case_index = next
		samples = {false:[],true:[]}
		cpu = {false:[],true:[]}
		captured = false
		g = Game.new()
		g.font = ThemeDB.fallback_font
		g.reset_bindings()
		g.scale = Vector2.ONE*g.DESIGN_TO_GAME_SCALE
		g.level = CASES[next]
		g.state = "playing"
		g.debug_run = true
		g.invulnerable = 1000
		g.city_route.assign([0,1,2,3,4,5,6,8,9,7])
		g.nm_route.assign([0,1,2,3])
		g.sr_route.assign([0,1,2,3])
		add_child(g)
		g.sync_playfield_width()
		g.player_x = g.W*.5
		g.level_time = 5
		g.scenery_time = 8
		g.spawn_wave()
		for e in g.enemies:
			e.pos = e.target
			e.age = 4.0
	var local := fmod(elapsed,5.0)
	var on := local >= 2.5
	FX.settings.enabled = on
	var start := Time.get_ticks_usec()
	g.step(delta)
	if Engine.get_process_frames()%30 == 0: g.fire_weapon()
	var cost := (Time.get_ticks_usec()-start)/1000.0
	if (local > .5 and local < 2.0) or (local > 3 and local < 4.5):
		samples[on].append(delta*1000)
		cpu[on].append(cost)
	if local > 4.6 and not captured:
		captured = true
		screenshot.call_deferred()
