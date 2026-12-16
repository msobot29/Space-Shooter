extends "res://tests/final_encounter_suite.gd"
const ART=preload("res://player_ship_art.gd")
@export var mcp_hold:=false
var measurements: Array=[]

class Preview extends Node2D:
	var game
	func _draw() -> void:
		var font:=ThemeDB.fallback_font
		draw_rect(Rect2(0,0,1600,1200),Color(.025,.045,.065))
		draw_string(font,Vector2(35,48),"ADRIATIC UPRISING / MULTINATIONAL COMMAND VESSEL",HORIZONTAL_ALIGNMENT_LEFT,-1,30)
		draw_string(font,Vector2(35,86),"27 m visual design / silver-red armor / six-person bridge",HORIZONTAL_ALIGNMENT_LEFT,-1,22,Color(.5,.8,.88))
		ART.preview_time=12
		ART.preview_bank=0
		ART.draw(self,Vector2(460,450),1,8)
		# draw() only reads the gameplay fixture; these getters expose it to the renderer.
		var labels: Array=[
			[Vector2(0,-28.4),Vector2(35,140),"CLOSED WHITE-ORB RESERVE"],
			[Vector2(-7,-14),Vector2(35,270),"ARMORED PANORAMIC BRIDGE"],
			[Vector2(0,-2.5),Vector2(35,425),"BRIMSTONE ENERGY BAY"],
			[Vector2(0,7.5),Vector2(35,560),"CENTRAL REACTOR"],
			[Vector2(26,-3),Vector2(790,390),"INTEGRATED WEAPON MODULES"],
			[Vector2(11.5,3.8),Vector2(790,500),"SHIELD GENERATORS"],
			[Vector2(18,22),Vector2(790,640),"TWIN BLUE MAIN ENGINES"]]
		for label in labels:
			var start: Vector2=Vector2(460,450)+Vector2(label[0])*8
			var finish: Vector2=label[1]
			draw_line(start,finish+Vector2(0,5),Color(.43,.66,.71,.65),1.5,true)
			draw_string(font,finish,label[2],HORIZONTAL_ALIGNMENT_LEFT,-1,17,Color(.72,.87,.91))
		draw_string(font,Vector2(1120,165),"COMMAND BRIDGE ROSTER",HORIZONTAL_ALIGNMENT_LEFT,-1,25,Color(.9,.35,.3))
		for i in range(ART.CREW.size()):
			var member: Dictionary=ART.CREW[i]
			draw_string(font,Vector2(1120,215+i*58),member.role,HORIZONTAL_ALIGNMENT_LEFT,-1,21)
			draw_string(font,Vector2(1120,239+i*58),member.country,HORIZONTAL_ALIGNMENT_LEFT,-1,17,Color(.5,.8,.88))
		draw_string(font,Vector2(35,775),"EXISTING GAMEPLAY FOOTPRINT RETAINED",HORIZONTAL_ALIGNMENT_LEFT,-1,23,Color(.55,.87,.72))
		for item in [[300,-.055,"BANK LEFT"],[800,0,"CRUISE"],[1300,.055,"BRIMSTONE ACTIVE"]]:
			ART.preview_bank=item[1]
			var old: bool=game.brimstone_active
			var old_time: float=game.brimstone_time
			game.brimstone_active=item[0]==1300
			game.brimstone_time=5
			ART.draw(self,Vector2(item[0],970),1,3)
			game.brimstone_active=old
			game.brimstone_time=old_time
			draw_string(font,Vector2(item[0]-100,1135),item[2],HORIZONTAL_ALIGNMENT_LEFT,-1,22,Color(.65,.84,.9))
		ART.preview_bank=NAN
	# Read-only proxy. The artwork composes its transforms with this CanvasItem.
	var player_x: float:
		get: return game.player_x
	var fire_clock: float:
		get: return game.fire_clock
	var state: String:
		get: return game.state
	var brimstone_active: bool:
		get: return game.brimstone_active
	var brimstone_time: float:
		get: return game.brimstone_time

func shot(g, stem: String) -> void:
	g.invulnerable=0
	g.queue_redraw()
	await get_tree().process_frame
	await RenderingServer.frame_post_draw
	expect(playfield.get_texture().get_image().save_png(output.path_join(stem+".png"))==OK,"Capture "+stem)

func footprint_checks() -> void:
	expect(ART.ENVELOPE==Rect2(-36,-34,72,59),"Original 72x59 hull envelope")
	for bank in [-.08,-.055,0,.055,.08]:
		var t: Transform2D=ART.fitted_transform(Vector2.ZERO,bank)
		for point in [Vector2(-36,-34),Vector2(36,-34),Vector2(36,25),Vector2(-36,25)]:
			expect(ART.ENVELOPE.grow(.001).has_point(t*point),"Bank remains inside original envelope")
	expect(ART.CREW.size()==6,"Six visible command stations")
	var countries: Array=[]
	for member in ART.CREW:
		if not countries.has(member.country): countries.append(member.country)
		if member.role=="Captain": expect(member.country=="Serbia","Captain is Serbian")
	expect(countries.size()==5,"Five nations represented")

func run() -> void:
	output="res://build/multicrew-ship-qa"
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(output))
	footprint_checks()
	playfield=SubViewport.new()
	playfield.size=Vector2i(960,1280)
	playfield.render_target_update_mode=SubViewport.UPDATE_ALWAYS
	add_child(playfield)
	var preview:=SubViewport.new()
	preview.size=Vector2i(1600,1200)
	preview.render_target_update_mode=SubViewport.UPDATE_ALWAYS
	add_child(preview)
	var dummy=traced(3)
	var board:=Preview.new()
	board.game=dummy
	preview.add_child(board)
	await get_tree().process_frame
	await RenderingServer.frame_post_draw
	expect(preview.get_texture().get_image().save_png(output.path_join("command-ship-detail.png"))==OK,"Detailed preview")
	preview.free()
	dummy.free()
	ART.preview_bank=NAN
	for number in [3,30,51,56,78]:
		var g=traced(1)
		debug_start(g,number)
		g.reparent(playfield)
		g.scale=Vector2.ONE*g.DESIGN_TO_GAME_SCALE
		g.W=900
		g.H=1200
		g.PLAYER_Y=960
		g.player_x=450
		g.state="playing"
		g.boss_active=false
		g.boss.clear()
		if g.enemies.is_empty(): g.spawn_wave()
		for enemy in g.enemies:
			enemy.pos=enemy.target
			enemy.prev_pos=enemy.pos
			enemy.age=3
		g.level_time=12
		g.scenery_time=7
		g.fire_weapon()
		var snapshot: Array=[g.player_x,g.PLAYER_Y,g.lives,g.scrap,g.fire_clock,g.level,g.brimstone_active,g.brimstone_time,g.player_bullets.duplicate(true)]
		ART.preview_time=12
		await shot(g,"gameplay-level"+str(number))
		expect(snapshot==[g.player_x,g.PLAYER_Y,g.lives,g.scrap,g.fire_clock,g.level,g.brimstone_active,g.brimstone_time,g.player_bullets],"Rendering has no combat side effects "+str(number))
		if number==51:
			g.brimstone_unlocked=true
			g.brimstone_level=1
			g.brimstone_charge=50
			expect(g.activate_brimstone(),"Actual BRIMSTONE activation")
			await shot(g,"gameplay-brimstone-active")
		var times: Array[float]=[]
		for frame in range(50):
			var started:=Time.get_ticks_usec()
			ART.preview_time=12+frame/60.0
			g.queue_redraw()
			await get_tree().process_frame
			await RenderingServer.frame_post_draw
			if frame>=10: times.append((Time.get_ticks_usec()-started)/1000.0)
		times.sort()
		measurements.append({"level":number,"median_ms":times[20],"p95_ms":times[38]})
		if number==3:
			g.player_bullets.clear()
			g.fire_clock=0
			g.fire_held=false
			hold(KEY_SPACE,true)
			g.update_player(1.0/60)
			hold(KEY_SPACE,false)
			g.update_player(0)
			ART.preview_time+=1.0/60
			await shot(g,"gameplay-weapon-recoil")
			expect(float(ART.states[g.get_instance_id()].recoil)>0 and not g.player_bullets.is_empty(),"Mechanical movement follows an actual shot")
			hold(KEY_D,true)
			g.update_player(.1)
			hold(KEY_D,false)
			ART.preview_time+=.1
			await shot(g,"gameplay-banking")
			expect(absf(float(ART.states[g.get_instance_id()].bank))>.001,"Visual banking follows real horizontal movement")
			g.state="city_flight"
			g.selected_city=1
			g.city_flight_time=3
			await shot(g,"croatia-city-travel")
			g.state="hq_dialogue"
			g.hq_dialogue_index=0
			await shot(g,"hq-command-center")
			g.state="montenegro_travel"
			g.montenegro_travel_elapsed=3
			await shot(g,"montenegro-travel")
			g.state="shop_arrival"
			g.departure_destination="hq"
			g.level=25
			g.city_route.assign([0,1,2,3,4])
			g.shop_arrival_elapsed=3
			await shot(g,"hq-return-map")
		g.free()
	var final=final_game()
	final.reparent(playfield)
	final.player_x=450
	final.FINALE.transition(final,"battle")
	await shot(final,"level100-final-battle")
	final.FINALE.transition(final,"charge")
	final.finale.elapsed=3
	await shot(final,"level100-captain-sacrifice")
	final.finale.line=1
	await shot(final,"level100-crew-sacrifice")
	final.FINALE.transition(final,"ram")
	final.step(.7)
	await shot(final,"level100-final-ram")
	final.free()
	ART.preview_time=NAN
	var report: Dictionary={"checks":checks,"failures":failures,"gpu":RenderingServer.get_video_adapter_name(),"performance":measurements}
	FileAccess.open(output.path_join("mcp-results.json" if mcp_hold else "render-results.json"),FileAccess.WRITE).store_string(JSON.stringify(report,"\t"))
	print("MULTICREW SHIP QA ",JSON.stringify(report))
	if not mcp_hold: get_tree().quit(1 if failures else 0)
