extends "res://tests/miniboss_attack_suite.gd"
var details: Array=[]
func run() -> void:
	output="res://build/miniboss-effect-removal-qa"
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(output))
	playfield=SubViewport.new()
	playfield.size=Vector2i(960,1280)
	playfield.render_target_update_mode=SubViewport.UPDATE_ALWAYS
	add_child(playfield)
	for number in NUMBERS:
		var g=fixture(number)
		g.reparent(playfield)
		g.scale=Vector2.ONE*g.DESIGN_TO_GAME_SCALE
		g.level_time=12
		g.scenery_time=7
		g.spin_countdown=.65
		g.spin_rotation=TAU*.55
		g.boss_fire_clock=.8
		g.enemy_bullets.clear()
		g.radial_bullets.clear()
		var id: String=g.city_name().to_lower().replace(" ","_")
		var hp: float=g.boss.hp
		var shield: float=g.boss_shield_hp
		await capture_frame(g,id+"-legitimate-shield")
		expect(g.boss.hp==hp and g.boss_shield_hp==shield,"Render preserves shield HP "+id)
		g.apply_boss_weapon_damage({"boss_damage":1.0})
		await capture_frame(g,id+"-shield-impact")
		expect(g.boss.hp==hp and is_equal_approx(g.boss_shield_hp,shield-1),"Shield impact mechanics preserved "+id)
		g.boss_shield_hp=0
		g.boss_shields=0
		g.boss["art_hit_until"]=-10
		await capture_frame(g,id+"-warning-no-shield")
		var image:=playfield.get_texture().get_image()
		var center: Vector2=Vector2(g.boss.pos)*g.DESIGN_TO_GAME_SCALE
		var radius: float=(g.boss_shield_radius()+6)*g.DESIGN_TO_GAME_SCALE
		var pink:=0
		for n in range(128):
			var found:=false
			for offset in [-3,0,3]:
				var point: Vector2=center+Vector2.from_angle(n*TAU/128)*(radius+offset)
				var c:=image.get_pixelv(Vector2i(point))
				if c.r>.70 and c.b>.35 and c.g<.55: found=true
			if found: pink+=1
		expect(pink<12,"No surrounding pink warning circle "+id+" samples="+str(pink))
		g.update_boss(.651)
		expect(not ATTACKS.warning_active(g) and not g.radial_bullets.is_empty(),"Attack functional and warning ends "+id)
		for b in g.radial_bullets: b.pos+=b.velocity*.65
		await capture_frame(g,id+"-attack")
		g.ability_time=0
		g.ability_cooldown=0
		g.invulnerable=0
		press(g,KEY_R)
		var lives: int=g.lives
		g.radial_bullets.assign([{"pos":Vector2(g.player_x,g.PLAYER_Y-2),"velocity":Vector2(0,350)}])
		g.update_bullets(1.0/120)
		expect(g.ability_time>0 and g.lives==lives,"R Shield still protects "+id)
		details.append({"city":id,"pink_circle_samples":pink})
		g.free()
	expect(ATTACKS.WARNING_TEXT=="DANGER!","Requested warning text")
	var result: Dictionary={"checks":checks,"failures":failures,"bosses":details}
	FileAccess.open(output.path_join("mcp-results.json" if mcp_hold else "render-results.json"),FileAccess.WRITE).store_string(JSON.stringify(result,"\t"))
	print("MINIBOSS EFFECT REMOVAL QA ",JSON.stringify(result))
	if not mcp_hold: get_tree().quit(1 if failures else 0)
