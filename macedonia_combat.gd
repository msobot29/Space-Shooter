extends RefCounted
const NM = preload("res://macedonia.gd")
const ENEMY_VISUALS = preload("res://enemy_visual_config.gd")
const HOMING_CAP := 4
const HOMING_SECONDS := 1.2
const HOMING_TURN := deg_to_rad(70.0)
const HOMING_INTERVAL := 4.0
const HOMING_WARNING := 0.3
const WEAK_SLOTS := 12 # Four columns, three readable silhouette-sized rows.
const TANK_SLOTS := 4
# Animated mesh unions: Ray 98x83.56, Nautilus 66x87.30, Serpent 58x84;
# include +/-10x6 sway. At 720p's .75 scale these pitches leave >=28.5px
# horizontally and >=43px vertically. Tanks include their recoil envelope.
const COLUMN_PITCH := 156.0
const ROW_PITCH := 164.0

static func formation_target(slot: int, arena_width: float = 720.0) -> Vector2:
	var pitch := clampf((arena_width-160.0)/3.0,COLUMN_PITCH,300.0)
	var center := arena_width*0.5
	return Vector2(center+(float(slot-WEAK_SLOTS)-1.5)*pitch,670) if slot >= WEAK_SLOTS else Vector2(center+(float(slot%4)-1.5)*pitch,182+floorf(slot/4.0)*ROW_PITCH)

static func admit_formation(g) -> void:
	# Overflow remains part of its original logical wave in enemies[]. Never
	# drop a ticket or increment waves_spawned when a subformation enters.
	var occupied := {}
	var active_weak := false
	for enemy in g.enemies:
		if not enemy.has("nm_formation_slot") or enemy.get("nm_waiting",false): continue
		occupied[int(enemy.nm_formation_slot)] = true
		if int(enemy.kind) != 7: active_weak = true
	# Admit a new rear formation only after its preceding rear rows are clear.
	# This prevents replacements flying through surviving rows to lower slots.
	if active_weak: return
	for enemy in g.enemies:
		if not enemy.get("nm_waiting",false): continue
		var slots = range(WEAK_SLOTS,WEAK_SLOTS+TANK_SLOTS) if int(enemy.kind) == 7 else range(WEAK_SLOTS-1,-1,-1)
		for slot in slots:
			if occupied.has(slot): continue
			occupied[slot] = true
			enemy.nm_formation_slot = slot
			enemy.nm_slot = slot
			enemy.nm_waiting = false
			enemy.target = formation_target(slot,g.W)
			enemy.start = enemy.target-Vector2(0,800)
			enemy.pos = enemy.start
			enemy.prev_pos = enemy.pos
			enemy.age = 0.0
			break

static func homing_count(g) -> int:
	var count := 0
	for bullet in g.radial_bullets:
		if bullet.get("homing",false): count += 1
	return count

static func spawn_wave(g) -> void:
	g.waves_spawned += 1
	var count: int = g.enemies_per_wave()
	var city_id: int = NM.city(g.level,g.nm_route)
	var pools := [[6,8,6,9,7,6,8,9],[8,6,8,7,9,8,6,9],[9,6,9,8,7,9,6,8],[6,8,7,9,6,9,7,8]]
	var pool: Array = pools[clampi(city_id,0,3)]
	var sentinels := 0
	for enemy in g.enemies:
		if int(enemy["kind"]) == 7: sentinels += 1
	var sentinel_cap := 2+int(float(g.level-52)/5)
	for index in range(count):
		var kind: int = pool[(index+g.waves_spawned+NM.mission(g.level))%pool.size()]
		if kind == 7:
			if sentinels >= sentinel_cap: kind = 6 if index%2 == 0 else 9
			else: sentinels += 1
		var side := -1.0 if index%2 == 0 else 1.0
		var start := Vector2(g.W*0.5,-1200)
		g.enemies.append({"kind":kind,"hp":NM.ENEMY_STATS[kind]["hp"],"visual_armor_max_hp":float(NM.ENEMY_STATS[kind]["hp"]),
			"pos":start,"prev_pos":start,"start":start,"target":start,"age":0.0,"path":kind-6,"side":side,"delay":0.0,"nm_slot":-1,"nm_formation_slot":-1,"nm_waiting":true,"nm_wave":g.waves_spawned,
			"nm_homing_clock":HOMING_INTERVAL+float(index%4)*.2})
	admit_formation(g)

static func fire_enemy(g, pos: Vector2, kind: int) -> void:
	if g.radial_bullets.size()+g.enemy_bullets.size() > 20: return
	match kind:
		6:
			for angle in [-.12,.12]: g.launch_enemy_shot(pos,Vector2.DOWN.rotated(angle)*250,Color(.25,.9,.8))
		7:
			for x in [-25,25]: g.launch_enemy_shot(pos+Vector2(x,0)*ENEMY_VISUALS.scale_for(kind,true),Vector2(0,210),Color(1,.68,.22))
		8:
			var twist := sin(g.level_time*1.4)*.25
			for angle in [-.3,0,.3]: g.launch_enemy_shot(pos,Vector2.DOWN.rotated(angle+twist)*225,Color(.8,.4,1))
		9:
			if pos.x < 40 or pos.x > g.W-40 or pos.y < 135 or pos.y >= 705 or g.lives <= 0 or g.state != "playing" or homing_count(g) >= HOMING_CAP: return
			g.launch_enemy_shot(pos,Vector2(0,330*.65),Color(.76,.3,1))
			g.radial_bullets.back()["homing"] = true
			g.radial_bullets.back()["homing_remaining"] = HOMING_SECONDS

static func steer_homing(g, bullet: Dictionary, delta: float) -> void:
	if g.game_paused or g.debug_level_menu or g.debug_weapon_menu: return
	bullet["homing_age"] = float(bullet.get("homing_age",0))+maxf(0,delta)
	if g.lives <= 0 or g.state != "playing": bullet["homing_remaining"] = 0.0
	var remaining: float = maxf(0,float(bullet.get("homing_remaining",0)))
	var steering_time := minf(maxf(0,delta),remaining)
	if steering_time > 0:
		var velocity: Vector2 = bullet["velocity"]
		var desired := (Vector2(g.player_x,g.PLAYER_Y)-Vector2(bullet["pos"])).angle()
		var turn := clampf(wrapf(desired-velocity.angle(),-PI,PI),-HOMING_TURN*steering_time,HOMING_TURN*steering_time)
		bullet["velocity"] = velocity.rotated(turn)
	bullet["homing_remaining"] = maxf(0,remaining-maxf(0,delta))

static func update_serpent(g, enemy: Dictionary, delta: float) -> void:
	if g.state != "playing" or g.lives <= 0 or g.game_paused or g.debug_level_menu or g.debug_weapon_menu: return
	var pos: Vector2 = enemy["pos"]
	if pos.x < 40 or pos.x > g.W-40 or pos.y < 170 or pos.y >= 650:
		enemy["nm_fire_pending"] = false
		enemy["nm_fire_warning"] = 0.0
		return
	if enemy.get("nm_fire_pending",false):
		enemy["nm_fire_warning"] = maxf(0,float(enemy.get("nm_fire_warning",0))-maxf(0,delta))
		if enemy["nm_fire_warning"] > 0: return
		for bullet in g.radial_bullets:
			if bullet.get("homing",false) and float(bullet.get("homing_age",0)) < .3:
				enemy["nm_fire_warning"] = .05
				return # Stagger eligible Serpents instead of one simultaneous volley.
		var count: int = g.radial_bullets.size()
		fire_enemy(g,pos+Vector2(0,25)*ENEMY_VISUALS.scale_for(9),9)
		if g.radial_bullets.size() == count:
			enemy["nm_fire_warning"] = .12
			return
		enemy["nm_fire_pending"] = false
		enemy["nm_homing_clock"] = HOMING_INTERVAL-HOMING_WARNING
	else:
		enemy["nm_homing_clock"] = maxf(0,float(enemy.get("nm_homing_clock",HOMING_INTERVAL))-maxf(0,delta))
		if enemy["nm_homing_clock"] > 0: return
		var pending := 0
		for e in g.enemies:
			if int(e["kind"]) == 9 and e.get("nm_fire_pending",false): pending += 1
		if homing_count(g)+pending >= HOMING_CAP: return
		enemy["nm_fire_pending"] = true
		enemy["nm_fire_warning"] = HOMING_WARNING

static func draw_homing(g, bullet: Dictionary) -> void:
	var pos: Vector2 = bullet["pos"]
	var tail: Vector2 = Vector2(bullet["velocity"]).normalized()*13
	g.draw_line(pos-tail,pos,Color(.8,.26,1,.5),5,true)
	g.draw_circle(pos,9,Color(.67,.15,1,.18))
	g.draw_circle(pos,5,Color(.72,.27,.95))
	g.draw_arc(pos,6,0,TAU,16,Color(1,.6,.18,.9),1.5,true)
	g.draw_circle(pos,2,Color(1,.8,.43))

static func update_telegraph(g, enemy: Dictionary, delta: float) -> void:
	if int(enemy["kind"]) == 9:
		update_serpent(g,enemy,delta)
		return
	if not enemy.get("nm_fire_pending",false): return
	enemy["nm_fire_warning"] = maxf(0,float(enemy.get("nm_fire_warning",0))-delta)
	if enemy["nm_fire_warning"] > 0: return
	if g.radial_bullets.size()+g.enemy_bullets.size() > 20:
		enemy["nm_fire_warning"] = .12
		return
	var pos: Vector2 = enemy["pos"]
	if pos.x >= 40 and pos.x <= g.W-40 and pos.y >= 110 and pos.y < 680: fire_enemy(g,pos+Vector2(0,25)*ENEMY_VISUALS.scale_for(int(enemy["kind"]),int(enemy["kind"]) == 7),int(enemy["kind"]))
	enemy["nm_fire_pending"] = false

static func fire_weapon(g) -> bool:
	if not g.nm_weapons_unlocked or g.nm_weapon not in [1,2]: return false
	var tesla: bool = g.nm_weapon == 1
	g.player_bullets.append({"pos":Vector2(g.player_x,g.PLAYER_Y-34),"velocity":Vector2(0,-450 if tesla else -1500),
		"tesla":tesla,"prism":not tesla,"age":0.0,"tesla_hits":[],"volley":{"targets":[],"boss":false},
		"damage":10.0 if tesla else 14.0,"boss_damage":10.0 if tesla else 14.0,"armor_damage":1 if tesla else 2})
	g.play_arcade_sfx("tesla_shoot" if tesla else "prism_shoot")
	return true

static func seen(bullet: Dictionary, enemy: Dictionary) -> bool:
	var hits: Array = bullet.get("volley",{}).get("targets",[]) if bullet.get("prism",false) else bullet.get("tesla_hits",[])
	for hit in hits:
		if is_same(hit,enemy): return true
	return false

static func update_tesla(g, bullet: Dictionary, previous: Vector2, next: Vector2) -> void:
	var radius := minf(90,14+float(bullet["age"])*110)
	for index in range(g.enemies.size()-1,-1,-1):
		if bullet["tesla_hits"].size() >= 6: break
		var enemy: Dictionary = g.enemies[index]
		if enemy.get("nm_waiting",false): continue
		if seen(bullet,enemy): continue
		# Tesla's expanding ring is an authored weapon radius, independent of the
		# target sprite size; keep its multi-target range and damage behavior intact.
		if g.swept_hit_fraction(previous,next,enemy.get("prev_pos",enemy["pos"]),enemy["pos"],radius+18) < 0: continue
		bullet["tesla_hits"].append(enemy)
		if g.has_reactive_armor(enemy): enemy["tesla_slow"] = maxf(1.2,float(enemy.get("tesla_slow",0)))
		g.apply_direct_weapon_damage(index,float(bullet["damage"]),int(bullet["armor_damage"]),"arc",bool(bullet.get("brimstone",false)))

static func split_prism(g, bullet: Dictionary, pos: Vector2) -> void:
	if not bullet.get("prism",false) or bullet.get("secondary",false): return
	var available: int = maxi(0,5+g.extra_bullet_level-g.player_bullets.size()+1)
	for side in range(mini(2,available)):
		var velocity := Vector2.UP.rotated(-.32 if side == 0 else .32)*1500
		g.player_bullets.append({"pos":pos,"velocity":velocity,"prism":true,"secondary":true,
			"volley":bullet["volley"],"damage":float(bullet["damage"])*.4,"boss_damage":float(bullet["boss_damage"])*.4,
			"armor_damage":1,"brimstone":bool(bullet.get("brimstone",false))})

static func pattern(g, id: int) -> Array[Dictionary]:
	var shots: Array[Dictionary] = []
	var field_scale: float = g.W/720.0
	match id:
		0:
			var center := clampf(g.boss_warning_x,75*field_scale,g.W-75*field_scale)
			for x in [-55,0,55]: shots.append({"origin":Vector2(center+x*field_scale,g.boss_attack_origin(Vector2(0,64)).y),"velocity":Vector2(0,250),"color":Color(1,.7,.25)})
		1:
			var arms := 9 if g.boss_phase == 2 else 7
			var spacing := .23 if arms == 9 else .28
			var spiral_offset := sin(g.boss_attack_index*.7)*.18
			for n in range(arms):
				if n == int(float(arms)/2): continue # A wide rotating, always open corridor.
				var angle: float = (n-(arms-1)*.5)*spacing+spiral_offset
				shots.append({"origin":g.boss_attack_origin(Vector2(0,42)),"velocity":Vector2.DOWN.rotated(angle)*240,"color":Color(.8,.45,1),"curve":.09})
		2:
			for side in [-1,1]: shots.append({"origin":g.boss_attack_origin(Vector2(side*30,35)),"velocity":Vector2(side*85,270),"color":Color(.8,.3,1)})
			var margin := (155 if g.boss_phase == 2 else 45)*field_scale
			var center := clampf(g.boss_warning_x,margin,g.W-margin)
			for offset in ([-110,0,110] if g.boss_phase == 2 else [0]): shots.append({"origin":Vector2(center+offset*field_scale,g.boss_attack_origin(Vector2(0,35)).y),"velocity":Vector2(0,330),"color":Color(1,.7,.25)})
		3:
			if g.boss_phase == 1:
				for arm in [-2,-1,1,2]: shots.append({"origin":g.boss_attack_origin(Vector2(0,51)),"velocity":Vector2.DOWN.rotated(arm*.24)*235,"color":Color(1,.72,.25)})
			elif g.boss_phase == 2:
				for side in [-1,1]:
					for arm in [-1,0,1]: shots.append({"origin":g.boss_attack_origin(Vector2(side*100,31)),"velocity":Vector2.DOWN.rotated(arm*.30)*245,"color":Color(.74,.46,1),"curve":side*.10})
			else:
				var center := clampf(g.boss_warning_x,170*field_scale,g.W-170*field_scale)
				for offset in [-130,0,130]: shots.append({"origin":Vector2(center+offset*field_scale,g.boss_attack_origin(Vector2(0,60)).y),"velocity":Vector2(0,295),"color":Color(1,.51,.24)})
				for side in [-1,1]:
					shots.append({"origin":g.boss_attack_origin(Vector2(side*100,31)),"velocity":Vector2(side*110,245),"color":Color(.89,.64,.26)})
					shots.append({"origin":g.boss_attack_origin(Vector2(side*82,80)),"velocity":Vector2(side*70,310),"color":Color(.91,.43,.30)})
	return shots

static func update_boss(g, delta: float) -> void:
	if g.boss.is_empty(): return
	var id: int = NM.city(g.level,g.nm_route)
	var p: Vector2 = g.boss["pos"]
	g.boss["prev_pos"] = p
	var motion: float = float(g.boss.get("motion_time",0))
	if g.boss_warning_time <= 0: motion += delta
	g.boss["motion_time"] = motion
	if id == 2:
		var horizontal_limit: float = g.BOSS_VISUALS.movement_margin(g)
		var horizontal_max: float = g.W-horizontal_limit
		if g.boss_warning_time <= 0:
			p.x += float(g.boss.get("direction",1))*(185 if g.boss_phase == 2 else 155)*delta
			if p.x >= horizontal_max:
				p.x = horizontal_max
				g.boss["direction"] = -1.0
			elif p.x <= horizontal_limit:
				p.x = horizontal_limit
				g.boss["direction"] = 1.0
	else: p.x = g.W*.5+sin(motion*(.8 if id == 0 else 1.05))*minf(g.W*.5-g.BOSS_VISUALS.movement_margin(g),(150 if id == 3 else 210))
	p.y = maxf(330.0 if id == 3 else 250.0,180.0+g.boss_shield_axes().y)+sin(motion*.7)*18
	g.boss["pos"] = p
	var fraction: float = float(g.boss["hp"])/maxf(1,float(g.boss["max_hp"]))
	g.boss_phase = (3 if fraction <= .34 else (2 if fraction <= .67 else 1)) if id == 3 else (2 if fraction < .5 else 1)
	if g.boss_warning_time > 0:
		g.boss_warning_time = maxf(0,g.boss_warning_time-delta)
		if g.boss_warning_time == 0:
			var shots: Array = g.boss.get("salvo",pattern(g,id))
			if g.radial_bullets.size()+g.enemy_bullets.size()+shots.size() <= 24:
				for shot in shots:
					g.launch_enemy_shot(shot.origin,shot.velocity,shot.color)
					if shot.has("curve"): g.radial_bullets.back()["nm_curve"] = shot.curve
				g.boss_attack_index += 1
				g.boss.erase("salvo")
			else: g.boss_warning_time = .12 # Wait for complete pattern admission.
	else:
		g.boss_fire_clock -= delta
		if g.boss_fire_clock <= 0:
			g.boss_warning_time = 1.1 if id == 3 and g.boss_phase == 3 else 1.0
			g.boss_warning_x = g.player_x
			g.boss["salvo"] = pattern(g,id)
			g.boss_fire_clock = [2.1,1.8,1.55][g.boss_phase-1] if id == 3 else (1.7 if g.boss_phase == 2 else 2.1)

static func draw_warning(g) -> void:
	var id: int = NM.city(g.level,g.nm_route)
	var shots: Array = g.boss.get("salvo",pattern(g,id))
	for shot in shots:
		var start: Vector2 = shot.origin
		var velocity: Vector2 = shot.velocity*g.REGULAR_ENEMY_PROJECTILE_SPEED_FACTOR
		for segment in range(10):
			velocity = velocity.rotated(float(shot.get("curve",0))*.35)
			var end := start+velocity*.35
			g.draw_line(start,end,Color(1,.55,.22,.20),2,true)
			start = end
		g.draw_circle(shot.origin,4,Color(1,.7,.25,.7))
	var pulse := .76+.24*absf(sin(g.level_time*7))
	g.text_at("DANGER!",g.W*.5-58,230,26,Color(1,.22,.16,pulse))
