extends RefCounted
const SR = preload("res://serbia.gd")
const ART = preload("res://serbia_art.gd")
const WEAK_SLOTS := 12
const TANK_SLOTS := 4
const PROJECTILE_CAP := 36

static func target(slot: int, width: float) -> Vector2:
	var pitch := (width-170)/3.0
	return Vector2(width*.5+(float(slot-12)-1.5)*pitch,700) if slot >= 12 else Vector2(width*.5+(float(slot%4)-1.5)*pitch,190+floorf(slot/4.0)*165)

static func admit(g) -> void:
	var occupied := {}
	var rear_alive := false
	for enemy in g.enemies:
		if enemy.get("nm_waiting",false): continue
		occupied[int(enemy.nm_formation_slot)] = true
		if int(enemy.kind) != 11: rear_alive = true
	if rear_alive: return
	for enemy in g.enemies:
		if not enemy.get("nm_waiting",false): continue
		var slots = range(12,16) if int(enemy.kind) == 11 else range(11,-1,-1)
		for slot in slots:
			if occupied.has(slot): continue
			occupied[slot] = true
			enemy.nm_waiting = false
			enemy.nm_formation_slot = slot
			enemy.target = target(slot,g.W)
			enemy.start = enemy.target-Vector2(0,850)
			enemy.pos = enemy.start
			enemy.prev_pos = enemy.pos
			enemy.age = 0.0
			break

static func spawn(g) -> void:
	g.waves_spawned += 1
	var city_id := SR.city(g.level,g.sr_route)
	var pool := enemy_pool(city_id,SR.mission(g.level))
	var tank_limit := 4 if city_id == 2 else (clampi(2+int(SR.mission(g.level)/3.0),2,4) if city_id == 3 else 2)
	var tanks := 0
	for enemy in g.enemies:
		if enemy.kind == 11: tanks += 1
	for i in range(g.enemies_per_wave()):
		var kind: int = pool[(i+g.waves_spawned+SR.mission(g.level))%pool.size()]
		if kind == 11:
			if tanks >= tank_limit: kind = 10 if i%2 == 0 else 12
			else: tanks += 1
		var start := Vector2(g.W*.5,-1400)
		g.enemies.append({"kind":kind,"hp":float(SR.STATS[kind].hp),"visual_armor_max_hp":float(SR.STATS[kind].hp),
			"pos":start,"prev_pos":start,"start":start,"target":start,"age":0.0,"delay":0.0,"path":0,"side":1.0,"offset":0.0,
			"nm_waiting":true,"nm_formation_slot":-1,"sr_wave":g.waves_spawned,"sr_warning":0.0})
	admit(g)

static func enemy_pool(city: int, mission: int) -> Array:
	match city:
		0:
			if mission == 1: return [10,10,10,10]
			if mission == 2: return [10,10,10,12]
			if mission == 3: return [10,12,10,12]
			return [10,12,10,11,10,12,10,13]
		1: return [12,13,12,10,13,11,12,10]
		2: return [11,10,11,13,10,12,11,10]
	return [10,11,12,13,10,12,11,13]

static func fire_interval(level: int) -> float:
	# Actual campaign progress, independent of which city was selected first.
	return lerpf(1.25,.78,clampf((level-72)/27.0,0,1))

static func move(g, enemy: Dictionary, delta: float) -> void:
	enemy.prev_pos = enemy.pos
	var slow: float = float(enemy.get("tesla_slow",0))
	enemy.tesla_slow = maxf(0,slow-delta)
	enemy.age = float(enemy.age)+delta*(.75 if slow > 0 else 1.0)
	var age: float = enemy.age
	var p: Vector2 = Vector2(enemy.start).lerp(enemy.target,smoothstep(0,1,clampf(age/2.8,0,1)))
	if age >= 2.8:
		match int(enemy.kind):
			10: p += Vector2(sin((age-2.8)*2.8)*18,cos(age*1.5)*4)
			11: p += Vector2(sin(age*.8)*3,cos(age)*2)
			12: p += Vector2(sin((age-2.8)*1.4)*20,sin(age*1.8)*5)
			13: p += Vector2(sin(age*.65)*6,cos(age*.8)*3)
	if enemy.get("armor_shock",0.0) > 0: enemy.armor_shock = maxf(0,float(enemy.armor_shock)-delta)
	enemy.pos = p
	g.enforce_player_spawn_clearance(enemy)

static func fire(g, pos: Vector2, kind: int) -> bool:
	var count := {10:3,11:2,12:2,13:6}
	if g.radial_bullets.size()+g.enemy_bullets.size()+int(count[kind]) > PROJECTILE_CAP: return false
	match kind:
		10:
			for angle in [-.22,0,.22]: g.launch_enemy_shot(pos+Vector2(0,30),Vector2.DOWN.rotated(angle)*260,Color(.3,.88,.94))
		11:
			for side in [-1,1]: g.launch_enemy_shot(pos+Vector2(side*20,34),Vector2(0,200),Color(1,.69,.3))
		12:
			for side in [-1,1]: g.launch_enemy_shot(pos+Vector2(side*12,18),Vector2.DOWN.rotated(side*.12)*235,Color(.4,.95,.85))
		13:
			# Fixed split-crown burst, no rotation/curving/Tesla arcs. Open central cone.
			for angle in [-2.35,-.95,-.58,.58,.95,2.35]: g.launch_enemy_shot(pos,Vector2.DOWN.rotated(angle)*175,Color(.35,.87,.96))
	return true

static func update_enemies(g, delta: float) -> void:
	admit(g)
	for enemy in g.enemies:
		if enemy.nm_waiting: continue
		move(g,enemy,delta)
		if enemy.get("sr_attack_pending",false):
			enemy.sr_warning = maxf(0,float(enemy.sr_warning)-delta)
			if enemy.sr_warning == 0:
				if fire(g,enemy.pos,enemy.kind): enemy.sr_attack_pending = false
				else: enemy.sr_warning = .12
	g.enemy_fire_clock -= delta
	if g.enemy_fire_clock > 0: return
	if g.enemies.any(func(e):return e.get("sr_attack_pending",false)): return
	var candidates: Array = g.enemies.filter(func(e):return not e.nm_waiting and float(e.age) >= 2.8 and e.pos.y >= 135)
	if not candidates.is_empty():
		var enemy: Dictionary = candidates.pick_random()
		if enemy.kind in [11,13]:
			enemy.sr_warning = .85 if enemy.kind == 13 else .7
			enemy.sr_attack_pending = true
		else: fire(g,enemy.pos,enemy.kind)
	g.enemy_fire_clock = fire_interval(g.level)

static func pattern(g) -> Array[Dictionary]:
	var shots: Array[Dictionary] = []
	var id: int = SR.city(g.level,g.sr_route)
	var turn: int = g.boss_attack_index%3
	var tint := Color(1,.67,.3) if id != 1 else Color(.27,.80,1)
	if id == 0:
		if turn == 0:
			for arm in [-2,-1,0,1,2]: shots.append({"origin":g.boss_attack_origin(Vector2(0,70)),"velocity":Vector2.DOWN.rotated(arm*.17)*310,"color":tint})
		else:
			var side := -1 if turn == 1 else 1
			for arm in [-1,0,1]: shots.append({"origin":g.boss_attack_origin(Vector2(side*57,76)),"velocity":Vector2.DOWN.rotated(arm*.23)*275,"color":tint})
	elif id == 1:
		if turn == 2:
			# A single bowed broadside, launched from the ship's lower deck.
			# This is not the Drowned King's three successive full-width walls.
			var start: Vector2 = g.boss_attack_origin(Vector2(0,55))
			for lane in [-3,-2,-1,1,2,3]: shots.append({"origin":start+Vector2(lane*27,abs(lane)*-10),"velocity":Vector2.DOWN.rotated(-lane*.16)*250,"color":tint})
		else:
			var side := -1 if turn == 0 else 1
			for arm in [-1,0,1]: shots.append({"origin":g.boss_attack_origin(Vector2(side*60,38)),"velocity":Vector2.DOWN.rotated(side*.18+arm*.19)*265,"color":tint})
	else:
		if turn == 0:
			for side in [-1,1]: shots.append({"origin":g.boss_attack_origin(Vector2(side*68,84)),"velocity":Vector2(0,320),"color":tint})
		elif turn == 1:
			var turret: float = float(g.boss.get("turret_angle",0))
			for arm in [-2,-1,1,2]:
				var angle: float = arm*.22+turret
				shots.append({"origin":g.boss_attack_origin(Vector2.DOWN.rotated(turret)*64),"velocity":Vector2.DOWN.rotated(angle)*265,"color":tint,"curve":.08})
		else:
			var center := clampf(g.boss_warning_x,g.W*.15,g.W*.85)
			for lane in [-1,0,1]: shots.append({"origin":Vector2(center+lane*24,g.boss_attack_origin(Vector2(0,85)).y),"velocity":Vector2(0,365),"color":Color(1,.40,.20)})
	return shots

static func update_boss(g, delta: float) -> void:
	if g.boss.is_empty(): return
	var id: int = SR.city(g.level,g.sr_route)
	g.boss.prev_pos = g.boss.pos
	var motion: float = float(g.boss.get("motion_time",0))
	if g.boss_warning_time <= 0: motion += delta
	g.boss.motion_time = motion
	g.boss.pos = Vector2(g.W*.5+sin(motion*.72)*minf(185,g.W*.5-g.BOSS_VISUALS.movement_margin(g)),maxf(310,180+g.boss_shield_axes().y)+sin(motion*.6)*12)
	g.boss.turret_angle = sin(motion*1.3)*.6
	g.boss_phase = 2 if float(g.boss.hp) < float(g.boss.max_hp)*.5 else 1
	if g.boss_warning_time > 0:
		g.boss_warning_time = maxf(0,g.boss_warning_time-delta)
		if g.boss_warning_time == 0:
			var shots: Array = g.boss.get("salvo",[])
			if g.radial_bullets.size()+shots.size() > PROJECTILE_CAP:
				g.boss_warning_time = .12
				return
			for shot in shots:
				g.launch_enemy_shot(shot.origin,shot.velocity,shot.color)
				if shot.has("curve"): g.radial_bullets.back()["nm_curve"] = shot.curve
			g.boss_attack_index += 1
			g.boss.erase("salvo")
	else:
		g.boss_fire_clock -= delta
		if g.boss_fire_clock <= 0:
			g.boss_warning_x = g.player_x
			g.boss["salvo"] = pattern(g)
			g.boss_warning_time = 1.2 if id == 1 and g.boss_attack_index%3 == 2 else 1.0
			g.boss_fire_clock = [2.2,2.4,2.3][id]

static func draw_warning(g) -> void:
	var id: int = SR.city(g.level,g.sr_route)
	for shot in g.boss.get("salvo",[]):
		var p: Vector2 = shot.origin
		var velocity: Vector2 = shot.velocity*g.REGULAR_ENEMY_PROJECTILE_SPEED_FACTOR
		for n in range(10):
			velocity = velocity.rotated(float(shot.get("curve",0))*.3)
			var next := p+velocity*.3
			g.draw_line(p,next,Color(.3,.8,1,.25) if id == 1 else Color(1,.57,.27,.23),2,true)
			p = next
	g.text_at(["SIEGE VOLLEY","DANUBE ENERGY BROADSIDE","FORGE CANNONS CHARGING"][id],g.W*.5-200,490,20,Color(.6,.9,1) if id == 1 else Color(1,.73,.34))

static func boss_armor_damage(g, old_hp: float) -> void:
	if SR.city(g.level,g.sr_route) != 2: return
	var old := ART.plates(old_hp,g.boss.max_hp)
	var remaining := ART.plates(g.boss.hp,g.boss.max_hp)
	if remaining >= old: return
	var scale: float = g.boss_visual_scale()*55.0/26.0
	g.spawn_armor_fragments(g.boss.pos,old,remaining,"plasma",true,true,6,true,scale)
	for plate in range(remaining,old):
		var p: Vector2 = g.boss_attack_origin(Vector2.from_angle(-PI/2+(float([2,5,0,3,1,4][plate])+.5)*TAU/6)*55)
		for spark in range(6):
			g.coral_armor_sparks.append({"pos":p,"velocity":Vector2.from_angle(spark*TAU/6)*110,"time":.22,"size_scale":1.0,"sentinel_shell":true})
