extends "res://tests/boss_viewport_suite.gd"
const ART = preload("res://miniboss_art.gd")
const NUMBERS := [5,10,15,20,30,35,40,45]
var measurements: Array = []
@export var mcp_smoke := false
func shot(stem: String) -> void:
	await get_tree().process_frame
	await RenderingServer.frame_post_draw
	expect(playfield.get_texture().get_image().save_png(output.path_join(stem+".png"))==OK,"Capture "+stem)

func run() -> void:
	output = "res://build/miniboss-final-qa"
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(output))
	var before := "--before" in OS.get_cmdline_user_args()
	ART.enabled = not before
	var tag := "before" if before else "after"
	playfield = SubViewport.new()
	playfield.size = Vector2i(960,1280)
	playfield.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(playfield)
	print("MINIBOSS DEVICE ",RenderingServer.get_video_adapter_name())
	for number in NUMBERS:
		var g := traced(1)
		debug_start(g,number)
		expect(g.level==number,"F2 selected level "+str(number))
		g.reparent(playfield)
		g.scale = Vector2.ONE*g.DESIGN_TO_GAME_SCALE
		g.W = 900
		g.H = 1200
		g.PLAYER_Y = 960
		g.player_x = 450
		g.enemies.clear()
		g.begin_boss_intro()
		g.step(g.BOSS_INTRO_SECONDS+.01)
		g.boss.pos = Vector2(450,340)
		g.boss.prev_pos = g.boss.pos
		g.level_time = 12
		g.invulnerable = 0
		var id: String = g.city_name().to_lower().replace(" ","_")
		expect(ART.IDS.has(id),"Existing city mapping "+id)
		var hp: float = g.boss.hp
		var shields: float = g.boss_shield_hp
		var scale_before: float = g.boss_visual_scale()
		g.queue_redraw()
		await shot(tag+"-"+id+"-gameplay")
		if not before:
			g.boss_fire_clock = .1
			g.boss_warning_time = .2
			g.spin_countdown = .3
			g.queue_redraw()
			await shot(tag+"-"+id+"-charge")
			for fraction in [.66,.33]:
				g.boss.hp = hp*fraction
				g.boss_shield_hp = 0
				g.boss_shields = 0
				g.queue_redraw()
				await shot(tag+"-"+id+"-damage"+str(roundi(fraction*100)))
			g.boss.hp = hp
			g.boss_shield_hp = shields
			g.boss_shields = 2
			g.apply_boss_weapon_damage({"boss_damage":1.0})
			g.queue_redraw()
			await shot(tag+"-"+id+"-shield-impact")
			expect(g.boss.hp==hp and is_equal_approx(g.boss_shield_hp,shields-1),"Shield damage preserved "+id)
			expect(g.boss_visual_scale()==scale_before,"Dimensions preserved "+id)
		var samples: Array[float] = []
		for frame in range(28 if mcp_smoke else 100):
			var start := Time.get_ticks_usec()
			g.level_time += 1.0/60
			g.update_scenery(1.0/60)
			g.queue_redraw()
			await get_tree().process_frame
			await RenderingServer.frame_post_draw
			if frame>=20: samples.append((Time.get_ticks_usec()-start)/1000.0)
		samples.sort()
		measurements.append({"city":id,"level":number,"median_frame_ms":samples[int(samples.size()*.5)],"p95_frame_ms":samples[mini(samples.size()-1,int(samples.size()*.95))]})
		if not before:
			g.boss_shield_hp = 0
			g.boss_shields = 0
			g.boss.hp = 1
			var scrap_before: int = g.scrap
			g.apply_boss_weapon_damage({"boss_damage":2.0})
			expect(g.boss.is_empty() and g.scrap==scrap_before+300,"Death and reward preserved "+id)
			ART.hide(g)
			g.update_destruction_effects(.22)
			g.queue_redraw()
			await shot(tag+"-"+id+"-destruction")
			g.update_destruction_effects(1.0)
			expect(g.destruction_effects.is_empty(),"No persistent debris "+id)
		g.free()
	var file := FileAccess.open(output.path_join("mcp-results.json" if mcp_smoke else tag+"-results.json"),FileAccess.WRITE)
	file.store_string(JSON.stringify({"checks":checks,"failures":failures,"device":RenderingServer.get_video_adapter_name(),"measurements":measurements},"\t"))
	print("MINIBOSS QA ",tag," checks=",checks," failures=",failures," ",JSON.stringify(measurements))
	# MCP keeps the scene alive so its complete diagnostic stream can be read.
	if mcp_smoke: return
	get_tree().quit(1 if failures else 0)
