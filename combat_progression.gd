extends RefCounted
## One kill-credit path, shared by regular attacks, chains and nonrecursive splash.
const REQUIRED := 50
const TRIAL_ENEMIES := 20
const FIRE_WAVE_SECONDS := 2.5
const COMPLETION_SCREEN_SECONDS := 3.0
const TRIAL_ENTRANCE_SECONDS := 1.8
const COMPLETION_SPEAKERS := ["RESISTANCE SCIENTIST", "CAPTAIN", "CAPTAIN"]
const COMPLETION_LINES := ["The weapon is ready!", "We're coming to pick it up!", "Time to mop up the rest of them!"]
const PRIMARY_GRADES := ["SINGLE SHOT", "DOUBLE SHOT", "TRIPLE SHOT", "ARC LIGHTNING", "PLASMA CANNON", "TESLA RESONATOR", "ABYSSAL PRISM"]

static func equipped_grade(g) -> int:
	if g.nm_weapon > 0: return g.nm_weapon+4
	if g.plasma_cannon_active: return 4
	if g.arc_lightning_owned: return 3
	return 2 if g.damage_level >= 6 else (1 if g.damage_level >= 3 else 0)

static func downgrade(g) -> void:
	# Reuse the existing F4 primary ordering; do not demote a hidden backup too.
	var grade := equipped_grade(g)
	if grade == 0: return
	var next := grade-1
	g.nm_weapon = next-4 if next >= 5 else 0
	if next < 5:
		g.arc_lightning_owned = next == 3
		g.plasma_cannon_active = next == 4
	if next <= 2: g.damage_level = [0,3,6][next]
	g.arc_lightning_cooldown = 0

static func credit(g, enemy: Dictionary, boss: bool = false) -> void:
	if enemy.get("charge_credited",false) or float(enemy.get("hp",1)) > 0: return
	enemy["charge_credited"] = true
	if enemy.get("brimstone_trial",false) and g.brimstone_trial_stage == 2:
		g.brimstone_trial_remaining = maxi(0,g.brimstone_trial_remaining-1)
	if not g.brimstone_unlocked or g.brimstone_active or g.brimstone_trial_stage > 0: return
	if g.state != "playing" or g.game_paused or g.debug_level_menu or g.debug_weapon_menu: return
	var points := (20 if g.is_region_boss() else 10) if boss else (3 if int(enemy.get("kind",0)) in [1,4,7,11] else 1)
	g.brimstone_charge = mini(REQUIRED,g.brimstone_charge+points)

static func activate(g) -> bool:
	if g.state != "playing" or g.game_paused or g.debug_level_menu or g.debug_weapon_menu or g.lives <= 0 or g.brimstone_active: return false
	var trial: bool = g.brimstone_trial_stage == 1 and g.level == 51
	if g.brimstone_trial_stage >= 3: return false
	if not trial and (not g.brimstone_unlocked or g.brimstone_level < 1): return false
	if not trial and g.brimstone_charge < REQUIRED: return false
	g.brimstone_charge = 0
	g.brimstone_active = true
	g.brimstone_time = 4.0 if trial else 4.0*clampi(g.brimstone_level,1,3)
	if trial:
		g.brimstone_trial_stage = 2
		g.brimstone_trial_remaining = TRIAL_ENEMIES
		# One atomic formation, using the normal enemy movement and damage paths.
		for i in range(TRIAL_ENEMIES):
			var kind: int = [0,2,3,5][i%4]
			var pos := Vector2(112+(i%5)*124,235+int(i/5)*98)
			var start := Vector2(pos.x,-360+int(i/5)*96)
			g.enemies.append({"kind":kind,"hp":g.regular_enemy_hp(kind,25),
				"pos":start,"prev_pos":start,"start":start,"target":pos,
				"age":0.0,"delay":0.0,"path":0,"side":1.0,"offset":0.0,
				"armor_left":0,"brimstone_trial":true})
	else: g.persist_brimstone_charge()
	return true

static func update(g, delta: float) -> void:
	if g.game_paused or g.debug_level_menu or g.debug_weapon_menu or g.state != "playing": return
	if g.brimstone_active and g.brimstone_trial_stage != 2:
		g.brimstone_time = maxf(0,g.brimstone_time-maxf(0,delta))
		if g.brimstone_time < 0.000000001:
			g.brimstone_time = 0
			g.brimstone_active = false

static func begin_trial(g) -> void:
	if g.level != 51 or g.survival_complete or g.brimstone_trial_stage in [1,2]: return
	g.state = "playing"
	g.level_time = 600.0
	g.brimstone_trial_pending = true
	g.brimstone_trial_stage = 1
	g.brimstone_trial_remaining = TRIAL_ENEMIES
	g.reset_brimstone_skill()
	g.brimstone_charge = REQUIRED # Temporary permission; no permanent unlock.
	g.survival_spawn_queue.clear()
	g.survival_pending_wave.clear()
	g.survival_pending_spec.clear()
	g.survival_warning = false
	g.enemies.clear()
	g.player_bullets.clear()
	g.enemy_bullets.clear()
	g.radial_bullets.clear()
	g.drops.clear()
	g.save_campaign_checkpoint("brimstone_trial")
	g.queue_redraw()

static func begin_completion(g) -> void:
	if g.brimstone_trial_stage != 0 or g.survival_complete: return
	g.brimstone_trial_stage = 3
	g.brimstone_sequence_time = 0.0
	g.brimstone_wave_origin = Vector2(g.player_x,g.PLAYER_Y+66.0)
	g.reset_brimstone_skill()
	g.survival_spawn_queue.clear()
	g.survival_pending_wave.clear()
	g.survival_pending_spec.clear()
	g.survival_warning = false
	g.player_bullets.clear()
	g.drops.clear()
	g.ship_status_open = false
	g.queue_redraw()

static func wave_pose(g) -> Vector3:
	# Gameplay coordinates share the existing portrait canvas/camera transform.
	# Expand before reaching the formation; even an edge-positioned ship covers W.
	var t: float = clampf(g.brimstone_sequence_time/FIRE_WAVE_SECONDS,0,1)
	var spread := smoothstep(0.0,0.18,t)
	var half_width: float = lerpf(42,maxf(g.brimstone_wave_origin.x,g.W-g.brimstone_wave_origin.x)+110,spread)
	return Vector3(lerpf(g.brimstone_wave_origin.y,-300,t),half_width,lerpf(12,185,spread))

static func wave_front_y(pose: Vector3, u: float) -> float:
	return pose.x+pose.z*u*u

static func wave_reached(g, pos: Vector2, pose: Vector3) -> bool:
	# Offscreen entrances are frozen too. Project them onto the playfield edge,
	# so no queued/partly entered regular enemy can survive or enter behind us.
	var u: float = (clampf(pos.x,0,g.W)-g.brimstone_wave_origin.x)/pose.y
	return absf(u) <= 1.0 and clampf(pos.y,0,g.H) >= wave_front_y(pose,u)

static func process_completion(g, delta: float) -> bool:
	if g.state != "playing" or g.brimstone_trial_stage < 3: return false
	g.brimstone_sequence_time += maxf(0,delta)
	g.update_effects(delta)
	if g.brimstone_trial_stage == 3:
		var pose := wave_pose(g)
		# Freeze combat and distribute existing destruction effects over frames.
		# Never call the reward/death/charge path for cinematic cleanup.
		var budget := 6
		for i in range(g.enemies.size()-1,-1,-1):
			if budget == 0: break
			if wave_reached(g,Vector2(g.enemies[i]["pos"]),pose):
				g.spawn_enemy_destruction(g.enemies[i])
				g.enemies.remove_at(i)
				budget -= 1
		# Hostile shots remain frozen and visible until this same curved front
		# reaches them. Player immunity is independent of projectile cleanup.
		for i in range(g.enemy_bullets.size()-1,-1,-1):
			if wave_reached(g,g.enemy_bullets[i],pose): g.enemy_bullets.remove_at(i)
		for i in range(g.radial_bullets.size()-1,-1,-1):
			if wave_reached(g,Vector2(g.radial_bullets[i]["pos"]),pose): g.radial_bullets.remove_at(i)
		if g.brimstone_sequence_time >= FIRE_WAVE_SECONDS+0.7 and g.enemies.is_empty():
			g.brimstone_trial_stage = 4
			g.brimstone_sequence_time = 0
	elif g.brimstone_sequence_time >= g.FINAL_DIALOGUE_LINE_SECONDS:
		if g.brimstone_trial_stage < 3+COMPLETION_LINES.size():
			g.brimstone_trial_stage += 1
			g.brimstone_sequence_time = 0
		else: begin_trial(g)
	g.queue_redraw()
	return true

static func draw_completion(g) -> void:
	if g.state != "playing": return
	if g.brimstone_trial_stage == 3:
		var pose := wave_pose(g)
		var fade := 1.0-clampf((g.brimstone_sequence_time-FIRE_WAVE_SECONDS)/0.7,0,1)
		var growth := clampf(pose.y/300,0.14,1.0)
		# Pointed wings and a broad curved fire body form an upward-facing crescent.
		# Shared analytic leading edge for drawing and destruction; no particle nodes.
		for layer in range(4):
			var crescent := PackedVector2Array()
			var thickness: float = float([100,69,43,20][layer])*growth
			for i in range(65):
				var u := float(i)/32-1.0
				crescent.append(Vector2(g.brimstone_wave_origin.x+u*pose.y,wave_front_y(pose,u)))
			for i in range(63,0,-1):
				var u := float(i)/32-1.0
				var tail := pow(maxf(0,1-u*u),0.65)*thickness
				crescent.append(Vector2(g.brimstone_wave_origin.x+u*pose.y,wave_front_y(pose,u)+tail))
			g.draw_colored_polygon(crescent,[Color(1,.10,.015,fade*.24),Color(1,.19,.02,fade*.48),Color(1,.39,.025,fade*.75),Color(1,.67,.10,fade*.9)][layer])
		var edge := PackedVector2Array()
		for i in range(65):
			var u := float(i)/32-1.0
			edge.append(Vector2(g.brimstone_wave_origin.x+u*pose.y,wave_front_y(pose,u)))
		g.draw_polyline(edge,Color(1,.34,.025,fade*.22),23,true)
		g.draw_polyline(edge,Color(1,.78,.18,fade),7,true)
		g.draw_polyline(edge,Color(1,.98,.66,fade),2,true)
		for i in range(48):
			var u := sin(float(i)*2.39996) # Deterministic; never consumes loot RNG.
			var life := fposmod(float(i)*.173+g.brimstone_sequence_time*1.4,1.0)
			var x: float = g.brimstone_wave_origin.x+u*pose.y
			var y := wave_front_y(pose,u)+life*145*growth*sqrt(1-u*u)
			var ember := Vector2(x,y)
			g.draw_line(ember,ember+Vector2(u*9,9+life*13),Color(1,.32+life*.5,.035,fade*(1-life)),2.2,true)
	elif g.brimstone_trial_stage >= 4 and g.brimstone_trial_stage < 4+COMPLETION_LINES.size():
		var line: int = g.brimstone_trial_stage-4
		g.draw_chat_bubble(COMPLETION_SPEAKERS[line],[COMPLETION_LINES[line]],COMPLETION_SPEAKERS[line] == "CAPTAIN")

static func hud_label(g) -> String:
	if g.brimstone_active:
		return "BRIMSTONE — TRIAL ACTIVE" if g.brimstone_trial_stage == 2 else "BRIMSTONE — ACTIVE"
	if g.brimstone_trial_stage == 1 or g.brimstone_charge == REQUIRED: return "T — BRIMSTONE READY"
	return "BRIMSTONE %d%%" % (g.brimstone_charge*100/REQUIRED)

static func hud(g) -> void:
	if g.brimstone_trial_stage >= 3 or (not g.brimstone_unlocked and g.brimstone_trial_stage == 0): return
	var text := hud_label(g)
	var fraction: float = 1.0 if g.brimstone_trial_stage == 1 else float(g.brimstone_charge)/REQUIRED
	g.text_at(text,20,119,11,Color(1,.65,.27))
	g.draw_rect(Rect2(20,124,156,5),Color(.20,.11,.08))
	g.draw_rect(Rect2(20,124,156*clampf(fraction,0,1),5),Color(1,.36,.06))
	# Framed ember gauge, using existing charge/active state only.
	g.draw_line(Vector2(20,123),Vector2(176,123),Color(.63,.38,.22,.7),1)
	for tick in range(1,4): g.draw_line(Vector2(20+tick*39,125),Vector2(20+tick*39,129),Color(.10,.10,.16,.7),1)
	if fraction >= 1 or g.brimstone_active:
		var pulse := .65+.18*sin(g.level_time*5)
		g.draw_line(Vector2(20,124),Vector2(176,124),Color(1,.84,.39,pulse),1.5)
		g.draw_circle(Vector2(181,126),2.2,Color(1,.72,.26,pulse))

	if g.brimstone_trial_stage == 1:
		g.draw_rect(Rect2(40,325,640,185),Color(.035,.07,.13,.98))
		g.text_at("BRIMSTONE FINAL TRIAL",150,381,28,Color(1,.65,.18))
		g.text_at("PRESS T TO ACTIVATE BRIMSTONE",83,433,24)
		g.text_at("Defeat all 20 enemies with the Level 1 prototype.",85,475,19)
	elif g.brimstone_trial_stage == 2:
		g.text_at("FINAL TRIAL — ENEMIES %d/20" % g.brimstone_trial_remaining,178,169,20,Color(1,.65,.18))
