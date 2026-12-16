extends Node
@export var mcp_hold := false
const SHIP = preload("res://player_ship_art.gd")
class Fixture extends "res://main.gd":
	var profile := ""
	var starts := 0
	func _ready() -> void: pass
	func _process(_delta: float) -> void: pass
	func step(delta: float) -> void: super._process(delta)
	func key_down(_action: int) -> bool: return false
	func save_video_settings() -> void: pass
	func load_video_settings() -> void: pass
	func save_high_scores() -> void: pass
	func campaign_save_path() -> String: return profile.path_join("campaign.cfg")
	func controls_save_path() -> String: return profile.path_join("controls.cfg")
	func start_level(a: bool=false,b: bool=false,c: bool=false) -> void:
		starts += 1
		super.start_level(a,b,c)
var output := "res://build/podgorica-final-art-qa"
var checks := 0
var failures := 0
var serial := 0
var field: SubViewport
var tag := "before"
var metrics: Array = []
var showcase
func expect(ok: bool,label: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		print("FAIL PODGORICA ART: ",label)
func press(g,code: Key) -> void:
	var e := InputEventKey.new()
	e.keycode=code
	e.physical_keycode=code
	e.pressed=true
	g._unhandled_key_input(e)
func make_game() -> Fixture:
	serial += 1
	var g := Fixture.new()
	g.profile=ProjectSettings.globalize_path(output.path_join("profiles/%d-%d" % [Time.get_ticks_usec(),serial]))
	DirAccess.make_dir_recursive_absolute(g.profile)
	g.font=ThemeDB.fallback_font
	g.reset_bindings()
	g.score_name_field=LineEdit.new()
	g.add_child(g.score_name_field)
	g.score_name_field.hide()
	g.city_route.assign([0,1,2,3,4,5,6,8,9,7])
	g.city_blocks_completed=10
	g.city_boss_defeated_level=50
	g.bosnia_white_orb_secured=true
	g.white_orb_collected=true
	g.collected_orb_mask=15
	field.add_child(g)
	g.scale=Vector2.ONE*g.DESIGN_TO_GAME_SCALE
	g.sync_playfield_width()
	g.reset_player_spawn_position()
	return g
func normal_game() -> Fixture:
	var g := make_game()
	g.level=50
	g.state="hq_dialogue"
	g.hq_dialogue_index=0
	for i in range(g.BRIMSTONE.LINES.size()): g.advance_hq_dialogue()
	expect(g.state=="montenegro_travel","Normal post-Bosnia HQ dialogue enters existing flight")
	g.step(g.BRIMSTONE.TRAVEL_SECONDS+.01)
	expect(g.state=="podgorica_intro","Normal flight reaches existing Podgorica dialogue")
	for i in range(12):
		if g.state!="podgorica_intro": break
		g.step(20)
	expect(g.state=="playing" and g.level==51,"Normal campaign reaches Level51 combat")
	expect(g.level_time==0,"Opening dialogue never consumes survival time")
	return g
func debug_game() -> Fixture:
	var g := make_game()
	g.level=1
	g.state="playing"
	press(g,KEY_F2)
	var selector = g.get_debug_selector()
	selector.select(51)
	selector.god.set_pressed_no_signal(false)
	selector.test_brimstone=false
	selector.disable_brimstone=false
	press(g,KEY_ENTER)
	if g.state=="intermission": g.step(g.LEVEL_INTRO.DURATION+.01)
	expect(g.level==51 and g.state=="playing" and g.debug_session_active(),"F2 starts exact survival mission")
	return g
func actors(g,population: int=18) -> void:
	g.enemies.clear()
	g.survival_spawn_queue.clear()
	g.survival_pending_wave.clear()
	g.player_bullets.clear()
	g.enemy_bullets.clear()
	g.radial_bullets.clear()
	for i in range(population):
		var kind:=i%6
		var pos: Vector2=g.BRIMSTONE.formation_point(i) if population>20 else Vector2(g.W*(.10+float(i%6)*.16),245+floorf(i/6.0)*140)
		var hp: float=g.regular_enemy_hp(kind,25)
		g.enemies.append({"kind":kind,"pos":pos,"prev_pos":pos,"start":pos,"target":pos,"hp":hp,"visual_armor_max_hp":hp,"armor_left":3,"age":3.2,"delay":0.0,"path":0,"side":1.0,"horde_slot":i,"horde_serial":i,"offset":float(i%8)*.26,"horde_retreat":45.0})
	g.state="playing"
	g.invulnerable=0
	g.boss_active=false
	g.player_x=g.W*.5
func capture(g,stem: String) -> Image:
	var invulnerability: float=g.invulnerable
	g.invulnerable=0
	g.queue_redraw()
	await get_tree().process_frame
	await RenderingServer.frame_post_draw
	var img:=field.get_texture().get_image()
	g.invulnerable=invulnerability
	expect(img.save_png(output.path_join(tag+"-"+stem+".png"))==OK,"Capture "+stem)
	return img
func render_cases() -> void:
	var normal:=normal_game()
	var debug:=debug_game()
	SHIP.preview_time=7
	SHIP.preview_bank=0
	var first: Image
	for g in [normal,debug]:
		actors(g)
		g.scenery_time=18
		g.level_time=60
		normal.visible=g==normal
		debug.visible=g==debug
		var stem: String="normal-10-percent" if g==normal else "debug-10-percent"
		var img: Image=await capture(g,stem)
		if g==normal: first=img
		elif tag=="after":
			var crop:=Rect2i(0,205,960,660)
			expect(first.get_region(crop).get_data()==img.get_region(crop).get_data(),"Normal/F2 terrain and all six enemy families render identically")
	normal.hide()
	debug.show()
	for percent in [0,25,50,75,95,100]:
		debug.level_time=percent*6.0
		debug.scenery_time=18
		await capture(debug,"siege-%03d" % percent)
	SHIP.preview_time=NAN
	SHIP.preview_bank=NAN
	normal.free()
	debug.free()
func asset_checks() -> void:
	var art=preload("res://podgorica_art.gd")
	expect(art.ENEMY_SOURCES.size()==6,"Every existing Level51 archetype has explicit final asset mapping")
	var img: Image=art.TERRAIN.get_image()
	var seam:=0.0
	for x in range(img.get_width()):
		var a:=img.get_pixel(x,0)
		var b:=img.get_pixel(x,img.get_height()-1)
		seam=maxf(seam,maxf(absf(a.r-b.r),maxf(absf(a.g-b.g),absf(a.b-b.b))))
	expect(seam<.009,"Periodic terrain boundary has no sampling seam")
	for p in [0.0,.2499,.25,.4999,.5,.7499,.75,1.0]:
		expect(art.siege_stage(p)==mini(3,int(p*4)),"Correct visual siege quartile "+str(p))
func full_mission() -> void:
	var g:=normal_game()
	g.invulnerable=1000
	var peak:=0
	for frame in range(5999):
		g.step(.1)
		peak=maxi(peak,g.enemies.size())
		if frame in [1500,3000,4500,5700]: await capture(g,"normal-live-%d-percent" % int(g.brimstone_development_progress()*100))
	expect(g.level_time<600 and g.brimstone_trial_stage==0,"No survival completion before ten active minutes")
	var old_count: int=g.enemies.size()
	var kills: int=g.total_kills
	g.step(.11)
	expect(g.level_time==600 and g.brimstone_trial_stage==3,"Ten-minute boundary starts original crescent")
	expect(g.enemies.size()>0 and old_count>0,"Crescent preserves live enemies until front reaches them")
	await capture(g,"normal-crescent-origin")
	for frame in range(240):
		if g.brimstone_trial_stage==4: break
		g.step(1.0/60)
		if frame==70: await capture(g,"normal-crescent-mid")
	expect(g.enemies.is_empty() and g.brimstone_trial_stage==4,"Original curved front clears every enemy")
	expect(g.total_kills==kills,"Cinematic clearing retains original reward behavior")
	for line in range(3):
		expect(g.brimstone_trial_stage==line+4,"Original completion dialogue order")
		g.step(g.FINAL_DIALOGUE_LINE_SECONDS)
	expect(g.brimstone_trial_stage==1 and not g.brimstone_unlocked,"Trial waits for original activation")
	await capture(g,"normal-trial-ready")
	press(g,KEY_T)
	expect(g.enemies.size()==20 and g.brimstone_trial_stage==2 and g.brimstone_active,"Original T activation creates exactly twenty test enemies")
	for e in g.enemies: g.move_enemy(e,g.COMBAT_PROGRESS.TRIAL_ENTRANCE_SECONDS)
	await capture(g,"normal-final-twenty")
	for i in range(g.enemies.size()-1,-1,-1): g.apply_direct_weapon_damage(i,10000,3,"normal",true)
	g.step(0)
	expect(g.state=="brimstone_complete" and g.brimstone_unlocked,"Final test kills unlock Brimstone normally")
	await capture(g,"normal-completed")
	press(g,KEY_N)
	expect(g.state=="nm_return","Existing return flight starts after completion")
	g.step(3)
	await capture(g,"normal-return-flight")
	g.step(3)
	expect(g.state=="nm_hq" and g.level==51,"Return reaches Croatian Velebit HQ")
	await capture(g,"normal-hq-return")
	metrics.append({"mission_seconds":600,"peak_live_enemies":peak,"entry":"normal campaign","trial_enemies":20})
	g.free()
func armor_checks() -> void:
	var g:=debug_game()
	actors(g)
	g.level_time=420
	g.scenery_time=18
	var hp: float=g.enemies[1].hp
	g.apply_enemy_weapon_damage(1,1,1,"normal")
	expect(g.enemies[1].hp==hp-1 and g.armor_fragments.size()==1,"Croatian tank retains per-HP plate detachment")
	await capture(g,"crab-plate-detachment")
	g.apply_enemy_weapon_damage(4,1,1,"normal")
	expect(g.enemies[4].armor_left==2,"Coral Colossus retains three-plate mechanic")
	await capture(g,"colossus-two-plates")
	g.apply_enemy_weapon_damage(4,1,1,"normal")
	await capture(g,"colossus-one-plate")
	g.update_armor_fragments(2)
	g.update_destruction_effects(2)
	expect(g.armor_fragments.is_empty() and g.destruction_effects.is_empty(),"Detached assets expire normally")
	g.free()
func density_checks() -> void:
	for size in [Vector2i(720,960),Vector2i(1280,720),Vector2i(1920,1080)]:
		field.size=size
		var g:=debug_game()
		actors(g,65)
		g.level_time=594
		g.invulnerable=1000
		var values: Array[float]=[]
		for frame in range(120):
			var began:=Time.get_ticks_usec()
			g.step(1.0/60)
			g.queue_redraw()
			await get_tree().process_frame
			values.append(float(Time.get_ticks_usec()-began)/1000)
		values.sort()
		metrics.append({"resolution":str(size),"initial_enemies":65,"median_ms":values[60],"p95_ms":values[114]})
		await capture(g,"density-%dx%d" % [size.x,size.y])
		g.free()
	field.size=Vector2i(960,1280)
func run() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(output))
	tag="before" if "--before" in OS.get_cmdline_user_args() else "after"
	field=SubViewport.new()
	field.size=Vector2i(960,1280)
	field.render_target_update_mode=SubViewport.UPDATE_ALWAYS
	add_child(field)
	await render_cases()
	if tag=="after":
		asset_checks()
		await full_mission()
		await armor_checks()
		await density_checks()
	FileAccess.open(output.path_join(tag+"-results.json"),FileAccess.WRITE).store_string(JSON.stringify({"checks":checks,"failures":failures,"gpu":RenderingServer.get_video_adapter_name(),"metrics":metrics},"  "))
	print("PODGORICA FINAL ART ",tag," checks=",checks," failures=",failures)
	if not mcp_hold: get_tree().quit(0 if failures==0 else 1)
	else:
		var display:=TextureRect.new()
		display.texture=field.get_texture()
		display.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
		display.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		add_child(display)
		showcase=debug_game()
		showcase.level_time=570
func _process(delta: float) -> void:
	if is_instance_valid(showcase):
		showcase.invulnerable=1000
		showcase.step(delta)
		showcase.queue_redraw()
func _ready() -> void: call_deferred("run")
