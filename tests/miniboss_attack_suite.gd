extends "res://tests/boss_viewport_suite.gd"
const NUMBERS := [5,10,15,20,30,35,40,45]
const ATTACKS=preload("res://miniboss_attacks.gd")
var records: Array=[]
@export var mcp_hold := false

func fixture(number: int):
	var g=traced(1)
	debug_start(g,number)
	g.W=900
	g.H=1200
	g.PLAYER_Y=960
	g.player_x=450
	g.enemies.clear()
	g.begin_boss_intro()
	g.step(g.BOSS_INTRO_SECONDS+.01)
	g.boss.pos=Vector2(450,395)
	g.boss.prev_pos=g.boss.pos
	g.invulnerable=0
	return g

func old_count(g, origin: Vector2) -> int:
	var aimed: float=(Vector2(g.player_x,g.PLAYER_Y)-origin).angle()
	var count:=0
	for i in range(g.SPIN_PROJECTILES):
		var angle: float=TAU*i/g.SPIN_PROJECTILES
		if absf(wrapf(angle-aimed,-PI,PI))<g.SPIN_GAP_PRIMARY or absf(wrapf(angle-aimed-.62,-PI,PI))<g.SPIN_GAP_SECONDARY: continue
		count+=1
	return count

func capture_frame(g, stem: String) -> void:
	g.queue_redraw()
	await get_tree().process_frame
	await RenderingServer.frame_post_draw
	expect(playfield.get_texture().get_image().save_png(output.path_join(stem+".png"))==OK,"Screenshot "+stem)

func run() -> void:
	output="res://build/miniboss-attack-qa"
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(output))
	var before: bool="--before" in OS.get_cmdline_user_args()
	playfield=SubViewport.new()
	playfield.size=Vector2i(960,1280)
	playfield.render_target_update_mode=SubViewport.UPDATE_ALWAYS
	add_child(playfield)
	for number in NUMBERS:
		var g=fixture(number)
		var id: String=g.city_name().to_lower().replace(" ","_")
		g.reparent(playfield)
		g.scale=Vector2.ONE*g.DESIGN_TO_GAME_SCALE
		g.level_time=12
		g.scenery_time=7
		g.spin_countdown=.9
		g.spin_rotation=TAU*.4
		g.boss_fire_clock=.8
		await capture_frame(g,("before-" if before else "after-")+id+"-warning")
		var samples: Array=[]
		for phase in [1,2]:
			g.boss_phase=phase
			for px in [28.0,450.0,872.0]:
				g.player_x=px
				g.radial_bullets.clear()
				g.fire_radial_barrage(g.boss.pos)
				var shots: Array=[]
				for b in g.radial_bullets: shots.append({"x":b.pos.x,"y":b.pos.y,"vx":b.velocity.x,"vy":b.velocity.y})
				samples.append({"phase":phase,"player_x":px,"count":g.radial_bullets.size(),"shots":shots})
				expect(g.radial_bullets.size()==old_count(g,g.boss.pos),"Exact legacy projectile count "+id)
		if not before: await verify(g,id)
		records.append({"level":number,"city":id,"samples":samples})
		g.free()
	if not before: scope_tests()
	var report: Dictionary={"checks":checks,"failures":failures,"bosses":records}
	FileAccess.open(output.path_join("mcp-results.json" if mcp_hold else ("before.json" if before else "after.json")),FileAccess.WRITE).store_string(JSON.stringify(report,"\t"))
	print("MINIBOSS ATTACK QA checks=",checks," failures=",failures)
	if not mcp_hold: get_tree().quit(1 if failures else 0)

func path_safe(shots: Array, start_x: float, destination: float, row_y: float, speed: float, lead: float) -> bool:
	var travel:=absf(destination-start_x)/speed
	var stop:=travel-lead
	var vx:=signf(destination-start_x)*speed
	for shot in shots:
		var velocity: Vector2=shot.velocity
		# Closest approach during movement, then while holding the safe position.
		if stop>0:
			var moving_relative: Vector2=shot.pos-Vector2(start_x+vx*lead,row_y)
			var drift:=velocity-Vector2(vx,0)
			var moving_time:=clampf(-moving_relative.dot(drift)/maxf(.001,drift.length_squared()),0,stop)
			if (moving_relative+drift*moving_time).length()<32: return false
		var relative: Vector2=shot.pos-Vector2(destination,row_y)
		var time:=maxf(maxf(0,stop),-relative.dot(velocity)/velocity.length_squared())
		if (relative+velocity*time).length()<32: return false
	return true

func verify(g, id: String) -> void:
	for phase in [1,2]:
		g.boss_phase=phase
		for width in [720.0,900.0,1080.0]:
			g.W=width
			var margin: float=g.BOSS_VISUALS.movement_margin(g)
			for bx in [margin,width*.5,width-margin]:
				g.boss.pos=Vector2(bx,395)
				for px in [28.0,width*.5,width-28]:
					g.player_x=px
					g.radial_bullets.clear()
					g.fire_radial_barrage(g.boss.pos)
					expect(g.radial_bullets.size()==old_count(g,g.boss.pos),"Preserved count across arena "+id)
					for shot in g.radial_bullets:
						expect(shot.velocity.y>0,"Every shot points downward "+id)
						expect(is_equal_approx(shot.velocity.length(),350.0 if phase==1 else 410.0),"Preserved speed "+id)
					var safe:=false
					for destination in range(28,int(width)-27,12):
						if path_safe(g.radial_bullets,px,destination,g.PLAYER_Y,g.BASE_SPEED,g.SPIN_WARNING-.2):
							safe=true
							break
					# Moving gates can require more than one horizontal segment.
					if not safe: safe=preload("res://tests/miniboss_pattern_paths.gd").reachable(g.radial_bullets,px,width,g.PLAYER_Y,g.BASE_SPEED,g.SPIN_WARNING-.2)
					expect(safe,"Dodge path reachable with 0.2s reaction margin "+id)
		# Regular and aimed formations: same number, exactly 80% spacing.
		g.W=900
		g.player_x=450
		g.boss.pos=Vector2(450,395)
		g.spin_countdown=0
		g.boss_warning_time=0
		g.boss_attack_index=0
		g.boss_fire_clock=0
		g.enemy_bullets.clear()
		g.update_boss(0)
		expect(g.enemy_bullets.size()==(3 if g.in_bosnia() else 5),"Spread count "+id)
		for i in range(1,g.enemy_bullets.size()):
			expect(is_equal_approx(g.enemy_bullets[i].x-g.enemy_bullets[i-1].x,33.6*g.boss_visual_scale()),"Spread spacing minus 20 percent "+id)
		var interval: float=(2.15 if phase==1 else 1.75) if g.in_bosnia() else (1.5 if phase==1 else 1.2)
		expect(is_equal_approx(g.boss_fire_clock,interval),"Unchanged attack cooldown "+id)
		g.enemy_bullets.clear()
		g.boss_warning_x=450
		g.boss_warning_time=.1
		g.boss_fire_clock=10
		g.update_boss(.1)
		expect(g.enemy_bullets.size()==(2 if g.in_bosnia() else 3),"Aimed count "+id)
		if g.enemy_bullets.size()>1:
			var expected:=35.2 if g.in_bosnia() else 17.6
			expect(is_equal_approx(g.enemy_bullets[1].x-g.enemy_bullets[0].x,expected),"Aimed spacing minus 20 percent "+id)
	# Follow the real existing preparation timer through release.
	g.enemy_bullets.clear()
	g.radial_bullets.clear()
	g.spin_countdown=0
	g.boss_warning_time=0
	g.boss_attack_index=1
	g.boss_fire_clock=0
	g.update_boss(0)
	expect(is_equal_approx(g.spin_countdown,g.SPIN_WARNING) and ATTACKS.warning_active(g),"Existing preparation and DANGER active "+id)
	g.update_boss(g.SPIN_WARNING-.001)
	expect(g.radial_bullets.is_empty() and ATTACKS.warning_active(g),"No early release "+id)
	g.update_boss(.002)
	expect(not g.radial_bullets.is_empty() and not ATTACKS.warning_active(g),"DANGER hidden exactly at release "+id)
	g.boss.pos=Vector2(450,395)
	g.boss.prev_pos=g.boss.pos
	g.player_x=450
	g.boss_attack_index=2
	g.boss_warning_time=0
	g.boss_fire_clock=10
	g.radial_bullets.clear()
	g.fire_radial_barrage(g.boss.pos)
	await capture_frame(g,"after-"+id+"-release")
	for b in g.radial_bullets: b.pos+=b.velocity*.55
	await capture_frame(g,"after-"+id+"-spread")
	# R still activates the actual Shield binding and blocks the same collision.
	g.ability_time=0
	g.ability_cooldown=0
	g.invulnerable=0
	g.god_mode=false
	press(g,KEY_R)
	var lives: int=g.lives
	g.radial_bullets.assign([{"pos":Vector2(g.player_x,g.PLAYER_Y-2),"velocity":Vector2(0,350)}])
	g.enemy_bullets.clear()
	g.update_bullets(1.0/120)
	expect(g.ability_time>0 and g.lives==lives,"R Shield active and protects "+id)

func scope_tests() -> void:
	var selected: Array=[]
	var g=fixture(5)
	for number in range(1,101):
		g.level=number
		if ATTACKS.applies(g): selected.append(number)
	expect(selected==NUMBERS,"Only the eight Croatian/Bosnian miniboss levels")
	g.free()
	for number in [25,50]:
		g=fixture(number)
		expect(not ATTACKS.applies(g),"Guardian excluded "+str(number))
		expect(ATTACKS.spacing(g,42)==42 and ATTACKS.spacing(g,22)==22,"Guardian formation unchanged")
		g.radial_bullets.clear()
		g.fire_radial_barrage(g.boss.pos)
		expect(g.radial_bullets.any(func(b):return b.velocity.y<0),"Legacy Guardian helper untouched")
		g.free()
