extends "res://tests/miniboss_attack_suite.gd"
const PATHS=preload("res://tests/miniboss_pattern_paths.gd")
var details: Array=[]
var signatures: Array=[]

func run() -> void:
	output="res://build/miniboss-pattern-qa"
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(output))
	var rendering:=DisplayServer.get_name()!="headless"
	if rendering:
		playfield=SubViewport.new()
		playfield.size=Vector2i(960,1280)
		playfield.render_target_update_mode=SubViewport.UPDATE_ALWAYS
		add_child(playfield)
	for number in NUMBERS:
		var g=fixture(number)
		var id: String=g.city_name().to_lower().replace(" ","_")
		var profile: Dictionary=ATTACKS.PROFILES[g.city_name()]
		var signature: Array=[]
		for shot in ATTACKS.pattern(g,g.boss.pos): signature.append([shot.pos.x,shot.pos.y,shot.velocity.x,shot.velocity.y])
		var fingerprint:=JSON.stringify(signature).sha256_text()
		expect(not signatures.has(fingerprint),"Distinct geometry "+id)
		signatures.append(fingerprint)
		for phase in [1,2]:
			g.boss_phase=phase
			for width in [720.0,900.0,1080.0]:
				g.W=width
				g.H=width*4/3
				g.PLAYER_Y=g.H*.8
				var margin: float=g.BOSS_VISUALS.movement_margin(g)
				for bx in [margin,width*.5,width-margin]:
					g.boss.pos=Vector2(bx,395)
					for px in [28.0,width*.5,width-28]:
						g.player_x=px
						var shots: Array=ATTACKS.pattern(g,g.boss.pos)
						expect(shots.size()==old_count(g,g.boss.pos),"Same count "+id)
						for shot in shots:
							expect(shot.velocity.y>0,"Downward shots "+id)
							expect(is_equal_approx(shot.velocity.length(),350 if phase==1 else 410),"Same speed "+id)
							expect(shot.pos.x>=-25 and shot.pos.x<=width+25 and shot.pos.y>=-25,"Valid initial position "+id)
						var reachable: bool=PATHS.reachable(shots,px,width,g.PLAYER_Y,g.BASE_SPEED,g.SPIN_WARNING-.2)
						if not reachable:
							var clearances: Array=[]
							for door in ATTACKS.gates(g,g.boss.pos):
								var closest:=INF
								for shot in shots:
									var rel: Vector2=shot.pos-Vector2(door.center,g.PLAYER_Y)
									var v: Vector2=shot.velocity
									closest=minf(closest,(rel+v*maxf(0,-rel.dot(v)/v.length_squared())).length())
								clearances.append(closest)
							print("PATH PROBE ",id," ",clearances)
						expect(reachable,"Reachable path without Shield "+id+" w="+str(width)+" boss="+str(bx)+" player="+str(px))
		g.W=900
		g.H=1200
		g.PLAYER_Y=960
		g.player_x=450
		g.boss.pos=Vector2(450,395)
		g.boss.prev_pos=g.boss.pos
		g.spin_countdown=0
		g.boss_warning_time=0
		g.boss_attack_index=1
		g.boss_fire_clock=0
		g.enemy_bullets.clear()
		g.radial_bullets.clear()
		g.update_boss(0)
		expect(g.spin_countdown==g.SPIN_WARNING,"Same prep timing "+id)
		g.update_boss(g.SPIN_WARNING-.001)
		expect(ATTACKS.warning_active(g) and g.radial_bullets.is_empty(),"DANGER until release "+id)
		g.update_boss(.002)
		expect(not ATTACKS.warning_active(g) and not g.radial_bullets.is_empty(),"Warning ends on release "+id)
		if rendering:
			g.reparent(playfield)
			g.scale=Vector2.ONE*g.DESIGN_TO_GAME_SCALE
			g.boss.pos=Vector2(450,395)
			g.boss.prev_pos=g.boss.pos
			g.level_time=12
			g.scenery_time=7
			g.radial_bullets.clear()
			g.spin_countdown=.8
			await capture_frame(g,id+"-danger")
			g.spin_countdown=0
			g.fire_radial_barrage(g.boss.pos)
			await capture_frame(g,id+"-release")
			for shot in g.radial_bullets: shot.pos+=shot.velocity*.55
			await capture_frame(g,id+"-pattern")
			for shot in g.radial_bullets: shot.pos+=shot.velocity*.65
			await capture_frame(g,id+"-approach")
		g.ability_time=0
		g.ability_cooldown=0
		g.invulnerable=0
		g.god_mode=false
		press(g,KEY_R)
		var lives: int=g.lives
		g.radial_bullets.assign([{"pos":Vector2(g.player_x,g.PLAYER_Y-2),"velocity":Vector2(0,350)}])
		g.update_bullets(1.0/120)
		expect(g.ability_time>0 and g.lives==lives,"R still works "+id)
		details.append({"city":id,"kind":profile.kind,"clear_center_window":profile.clear,"signature":fingerprint})
		g.free()
	combined_tests()
	scope_tests()
	expect(ATTACKS.WARNING_TEXT=="DANGER!","Exact warning text")
	var result: Dictionary={"checks":checks,"failures":failures,"patterns":details,"rendered":rendering}
	FileAccess.open(output.path_join("mcp-results.json" if mcp_hold else ("render-results.json" if rendering else "numeric-results.json")),FileAccess.WRITE).store_string(JSON.stringify(result,"\t"))
	print("MINIBOSS PATTERN QA ",JSON.stringify(result))
	if not mcp_hold: get_tree().quit(1 if failures else 0)

func combined_tests() -> void:
	for number in NUMBERS:
		var g=fixture(number)
		for phase in [1,2]:
			for width in [720.0,900.0,1080.0]:
				for px in [28.0,width*.5,width-28]:
					g.W=width
					g.H=width*4/3
					g.PLAYER_Y=g.H*.8
					g.player_x=px
					g.boss.pos=Vector2(width*.5,395)
					g.boss.direction=1.0
					g.boss_phase=phase
					g.boss_attack_index=1
					g.boss_fire_clock=0
					g.boss_warning_time=0
					g.spin_countdown=0
					g.enemy_bullets.clear()
					g.radial_bullets.clear()
					var shots: Array=[]
					var reds:=0
					var fans:=0
					for frame in range(900):
						g.update_boss(1.0/120)
						var born: float=(frame+1)/120.0-g.SPIN_WARNING
						for i in range(fans,g.radial_bullets.size()):
							var copy: Dictionary=g.radial_bullets[i].duplicate()
							copy["born"]=born
							shots.append(copy)
						for i in range(reds,g.enemy_bullets.size()):
							var factor: float=g.BOSNIA_BOSS_RED_SPEED_FACTOR if g.in_bosnia() else g.BOSS_RED_PROJECTILE_SPEED_FACTOR
							shots.append({"pos":g.enemy_bullets[i],"velocity":Vector2(0,(240+number*18)*factor),"born":born})
						reds=g.enemy_bullets.size()
						fans=g.radial_bullets.size()
						if g.boss_attack_index>=4: break
					expect(PATHS.reachable(shots,px,width,g.PLAYER_Y,g.BASE_SPEED,g.SPIN_WARNING-.2),"Combined special/aimed/spread escape "+str(number)+" phase="+str(phase)+" width="+str(width)+" x="+str(px))
		g.free()
