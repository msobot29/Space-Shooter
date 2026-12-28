extends RefCounted
## One authoritative state machine; F2 only selects real starting states.
const SIEGE_SECONDS := 600.0
const HEAD_SECONDS := 300.0
const WAVE_DELAY := 20.0
const BEAM_DAMAGE := 150.0
const BEAM_DURATION := .60
const BEAM_INTERVAL := 2.4
const BEAM_RANGE := 470.0
const PROJECTILE_CAP := 48
const DEBUG_LABELS := ["TENTACLE SIEGE 0/600","TENTACLE SIEGE 590/600","HQ RADIO","GIANT HEAD 0/300","GIANT HEAD 290/300","WEAPON DELIVERY","SHIELD / HEALTH BATTLE","FINAL SACRIFICE","ENDING SCREEN"]
const PHASES := ["siege","hq","reveal","head","delivery","approach","battle","charge","ram","impact","fade","ending"]
const HQ_LINES := ["Captain, we've combined the energy of the three white orbs. We've developed a weapon with an unlimited energy supply.","The weapon is on its way to you now!"]
const DELIVERY_LINES := ["Captain, the weapon has been delivered. We don't know its effective range.","Looks like we'll have to get closer."]
const SACRIFICE_LINES := ["Gentlemen, it has been an honor serving with you.","No, sir. The honor was ours."]
# CREATOR APPROVAL PENDING: editable epilogue wording, exactly the supplied draft.
const EPILOGUE := ["The invasion was over.","The crew of the last resistance ship never returned.","Their sacrifice gave the Balkans a future."]

static func active(g) -> bool: return g.level == 100 and not g.finale.is_empty()
static func combat(g) -> bool: return active(g) and g.state == "playing" and g.finale.phase in ["siege","head","battle"]
static func installed(g) -> bool: return combat(g) and g.finale.phase == "battle"
static func protected(g) -> bool: return active(g) and not combat(g)
static func core(g) -> Vector2: return Vector2(g.W*.5+sin(float(g.finale.motion)*.36)*g.W*.035,g.H*.34+sin(float(g.finale.motion)*.9)*5)

static func restore_ending(g) -> void:
	start(g)
	g.finale.ship_destroyed = true
	g.finale.leviathan_destroyed = true
	g.finale.completion_credited = true
	g.finale.phase = "ending"
	g.state = "final_ending"

static func start(g) -> void:
	g.level = 100
	g.enemies.clear()
	g.drops.clear()
	g.player_bullets.clear()
	g.enemy_bullets.clear()
	g.radial_bullets.clear()
	g.armor_fragments.clear()
	g.coral_armor_sparks.clear()
	g.destruction_effects.clear()
	g.explosions.clear()
	g.arc_lightning_effects.clear()
	g.boss.clear()
	g.boss_active = false
	g.boss_pending = false
	g.ship_status_open = false
	g.game_paused = false
	g.awaiting_score_name = false
	if g.score_name_field != null: g.score_name_field.hide()
	g.reset_player_spawn_position()
	g.reset_brimstone_skill()
	g.level_time = 0
	g.waves_spawned = 0
	g.kills = 0
	g.fire_clock = 0
	g.fire_held = false
	g.ability_time = 0
	g.ability_cooldown = 0
	g.invulnerable = 1.0
	g.finale = {"phase":"siege","elapsed":0.0,"siege_seconds":0.0,"head_seconds":0.0,"motion":0.0,"wave_active":false,"wave_clock":0.0,"wave_serial":0,"wave_sizes":[],
		"tentacle_clocks":[0.0,0.0,0.0,0.0],"enemy_fire":1.8,"attack_clock":1.5,"warning":0.0,"salvo":[],"attack_index":0,
		"shield":1000.0,"health":1000.0,"cooldown":0.0,"beam_time":0.0,"beam_connected":false,"beam_id":0,"last_hit_id":-1,"beam_hits":0,
		"line":0,"line_time":0.0,"ship_y":g.H*.8,"completion_credited":false,"ship_destroyed":false,"leviathan_destroyed":false,"scores_started":false}
	g.state = "playing"
	g.FINAL_ART.prepare()
	g.save_campaign_checkpoint("sr_final")

static func transition(g, phase: String) -> void:
	if not active(g) or not phase in PHASES: return
	if phase == "hq": g.finale["retracting"] = g.enemies.filter(func(e):return e.kind == 14).duplicate(true)
	g.finale.phase = phase
	g.finale.elapsed = 0.0
	g.finale.line = 0
	g.finale.line_time = 0.0
	g.finale.warning = 0.0
	g.finale.salvo = []
	g.finale.beam_time = 0.0
	g.state = "playing" if phase in ["siege","head","battle"] else "final_"+phase
	if phase not in ["siege","head","battle"]:
		g.enemy_bullets.clear()
		g.radial_bullets.clear()
		g.player_bullets.clear()
	if phase in ["hq","reveal","head","delivery","approach","battle","charge"]: g.enemies.clear()
	if phase == "battle":
		g.finale.shield = 1000.0
		g.finale.health = 1000.0
		g.finale.cooldown = 0.0
		g.finale.ship_y = g.H*.68
	if phase == "impact":
		g.play_arcade_sfx("boss")
		g.finale.ship_destroyed = true
		g.finale.leviathan_destroyed = true
	if phase == "ending": complete(g)

static func spawn_tentacle(g, slot: int) -> void:
	var p := Vector2(g.W*[.16,.38,.62,.84][slot],g.H*[.25,.33,.27,.36][slot])
	g.enemies.append({"kind":14,"hp":150.0,"visual_armor_max_hp":150.0,"pos":p-Vector2(0,190),"prev_pos":p-Vector2(0,190),"start":p-Vector2(0,190),"target":p,
		"age":0.0,"delay":0.0,"path":0,"side":1.0,"offset":0.0,"nm_waiting":false,"final_tentacle":slot})

static func spawn_wave(g) -> void:
	var count := 10+int(g.finale.wave_serial)%6
	g.finale.wave_serial += 1
	g.finale.wave_sizes.append(count)
	g.finale.wave_active = true
	g.waves_spawned += 1
	for index in range(count):
		var kind: int = [10,12,13][index%3]
		var p := Vector2(g.W*(.12+float(index%5)*.19),g.H*.43+floorf(index/5.0)*104)
		var entry := p-Vector2(0,1000)
		g.enemies.append({"kind":kind,"hp":float(g.SERBIA.STATS[kind].hp),"visual_armor_max_hp":float(g.SERBIA.STATS[kind].hp),"pos":entry,"prev_pos":entry,"start":entry,"target":p,
			"age":0.0,"delay":0.0,"path":0,"side":1.0,"offset":0.0,"nm_waiting":false,"final_wave":int(g.finale.wave_serial)})

static func tentacle_feedback(g, enemy: Dictionary, before: float) -> void:
	var old_plates: int = g.SR_ART.plates(before,150)
	var remaining: int = g.SR_ART.plates(enemy.hp,150)
	if remaining < old_plates:
		g.spawn_armor_fragments(enemy.pos,old_plates,remaining,"plasma",true,true,6,true,1.1)
		g.spawn_coral_armor_feedback(enemy,old_plates,remaining,true,6,true)
	if float(enemy.hp) <= 0:
		g.finale.tentacle_clocks[int(enemy.final_tentacle)] = 4.0

static func update_siege(g, delta: float) -> void:
	for slot in range(4):
		if g.enemies.any(func(e):return int(e.get("final_tentacle",-1)) == slot): continue
		g.finale.tentacle_clocks[slot] = maxf(0,float(g.finale.tentacle_clocks[slot])-delta)
		if g.finale.tentacle_clocks[slot] == 0: spawn_tentacle(g,slot)
	var regular: Array = g.enemies.filter(func(e):return not e.has("final_tentacle"))
	if regular.is_empty():
		if g.finale.wave_active:
			g.finale.wave_active = false
			g.finale.wave_clock = WAVE_DELAY
		else:
			g.finale.wave_clock = maxf(0,float(g.finale.wave_clock)-delta)
			if g.finale.wave_clock == 0: spawn_wave(g)
	for enemy in g.enemies:
		enemy.prev_pos = enemy.pos
		enemy.age = float(enemy.age)+minf(delta,.1)
		var p: Vector2 = Vector2(enemy.start).lerp(enemy.target,smoothstep(0,1,clampf(float(enemy.age)/(1.5 if enemy.kind == 14 else 3.2),0,1)))
		p.x += sin(float(enemy.age)*1.4+float(enemy.kind))*7
		enemy.pos = p
	g.finale.enemy_fire -= delta
	if g.finale.enemy_fire <= 0:
		var eligible: Array = regular.filter(func(e):return e.age >= 3.2)
		if not eligible.is_empty():
			var enemy: Dictionary = eligible[int(g.finale.attack_index)%eligible.size()]
			vertical_shot(g,enemy.pos+Vector2(0,25),215,Color(.35,.86,.8))
		g.finale.enemy_fire = 1.6

static func vertical_shot(g, pos: Vector2, speed: float, tint: Color) -> void:
	if g.radial_bullets.size() >= PROJECTILE_CAP: return
	g.radial_bullets.append({"pos":pos,"velocity":Vector2(0,speed),"color":tint,"final_downward":true})

static func attacks(g, delta: float) -> void:
	if g.finale.warning > 0:
		g.finale.warning = maxf(0,float(g.finale.warning)-delta)
		if g.finale.warning == 0:
			var before: int = g.radial_bullets.size()
			for pos in g.finale.salvo: vertical_shot(g,pos,245 if g.finale.phase == "siege" else 275,Color(.25,.85,.92))
			if g.radial_bullets.size() > before: g.play_arcade_sfx("leviathan_salvo")
			g.finale.salvo = []
	else:
		g.finale.attack_clock -= delta
		if g.finale.attack_clock <= 0:
			var shots: Array[Vector2] = []
			if g.finale.phase == "siege":
				for enemy in g.enemies:
					if enemy.kind == 14 and enemy.age >= 1.5:
						for side in [-1,1]: shots.append(Vector2(enemy.pos)+Vector2(side*34,26))
			else:
				var gap := int(g.finale.attack_index)%5+1
				for lane in range(7):
					if lane == gap or lane == gap-1: continue
					shots.append(Vector2(g.W*(.08+lane*.14),g.H*.45))
			if not shots.is_empty(): g.play_arcade_sfx("boss_warning")
			g.finale.salvo = shots
			g.finale.warning = 1.15
			g.finale.attack_clock = 2.1
			g.finale.attack_index += 1

static func fire(g) -> bool:
	if not installed(g) or g.finale.cooldown > 0 or g.finale.beam_time > 0: return false
	g.finale.cooldown = BEAM_INTERVAL
	g.finale.beam_time = BEAM_DURATION
	g.finale.beam_connected = true
	g.finale.beam_id += 1
	g.play_arcade_sfx("final_beam")
	return true

static func update_beam(g, delta: float) -> void:
	g.finale.cooldown = maxf(0,float(g.finale.cooldown)-delta)
	if g.finale.beam_time <= 0: return
	var nose := Vector2(g.player_x,g.PLAYER_Y-34)
	var target := core(g)
	var connected: bool = absf(nose.x-target.x) <= g.W*.13 and nose.y-target.y <= BEAM_RANGE and nose.y > target.y
	g.finale.beam_connected = bool(g.finale.beam_connected) and connected
	g.finale.beam_time = maxf(0,float(g.finale.beam_time)-delta)
	if g.finale.beam_time > 0 or g.finale.last_hit_id == g.finale.beam_id: return
	g.finale.last_hit_id = g.finale.beam_id
	if not g.finale.beam_connected: return
	if g.finale.shield > 0.0:
		g.play_arcade_sfx("shield_break" if g.finale.shield <= BEAM_DAMAGE else "shield_hit")
	g.finale.shield = maxf(0,float(g.finale.shield)-BEAM_DAMAGE)
	g.finale.health = maxf(0,float(g.finale.health)-BEAM_DAMAGE)
	g.finale.beam_hits += 1
	g.explosions.append({"pos":target,"time":.3,"plasma":true,"final_beam":true})
	if g.finale.shield == 0 and g.finale.health == 0: transition(g,"charge")

static func radio_lines(g) -> Array:
	return HQ_LINES if g.finale.phase == "hq" else (DELIVERY_LINES if g.finale.phase == "delivery" else SACRIFICE_LINES)

static func next_line(g) -> void:
	if g.finale.line == 0:
		g.finale.line = 1
		g.finale.line_time = 0.0
	else: transition(g,{"hq":"reveal","delivery":"approach","charge":"ram"}[g.finale.phase])

static func complete(g) -> void:
	if not active(g) or g.finale.completion_credited: return
	if not g.finale.ship_destroyed or not g.finale.leviathan_destroyed: return
	g.finale.completion_credited = true
	g.play_arcade_sfx("victory")
	g.final_campaign_completed = true
	g.score += 2500
	g.save_campaign_checkpoint("sr_ending")

static func process(g, delta: float) -> bool:
	if not active(g) or g.state in ["gameover","main_menu","menu_highscores"] or not (g.state == "playing" or g.state.begins_with("final_")): return false
	g.update_retro_music()
	if g.game_paused or g.debug_level_menu or g.debug_weapon_menu:
		g.queue_redraw()
		return true
	var dt := maxf(0,delta)
	var f: Dictionary = g.finale
	g.PLAYER_Y = float(f.ship_y)
	if combat(g):
		if g.lives <= 0:
			g.finish_run(false)
			return true
		var amount := dt
		if f.phase == "siege": amount = minf(dt,SIEGE_SECONDS-float(f.siege_seconds))
		elif f.phase == "head": amount = minf(dt,HEAD_SECONDS-float(f.head_seconds))
		f.motion += amount
		g.level_time += amount
		g.scenery_time += amount
		if f.phase == "siege": f.siege_seconds = minf(SIEGE_SECONDS,float(f.siege_seconds)+amount)
		elif f.phase == "head": f.head_seconds = minf(HEAD_SECONDS,float(f.head_seconds)+amount)
		# One current wave/pattern admission per update, no catch-up spawn loop.
		var physics := minf(amount,.1)
		g.invulnerable = maxf(0,g.invulnerable-amount)
		if g.ability_time > 0:
			g.ability_time = maxf(0,g.ability_time-amount)
			if g.ability_time == 0: g.ability_cooldown = g.ABILITY_COOLDOWN
		else: g.ability_cooldown = maxf(0,g.ability_cooldown-amount)
		g.update_brimstone_skill(amount)
		g.update_player(physics)
		if f.phase == "siege": update_siege(g,amount)
		attacks(g,amount)
		g.update_bullets(physics)
		g.update_pickups(physics)
		g.update_effects(physics)
		if f.phase == "battle": update_beam(g,amount)
		if g.lives <= 0: g.finish_run(false)
		elif f.phase == "siege" and SIEGE_SECONDS-float(f.siege_seconds) < .0000001:
			f.siege_seconds = SIEGE_SECONDS
			transition(g,"hq")
		elif f.phase == "head" and HEAD_SECONDS-float(f.head_seconds) < .0000001:
			f.head_seconds = HEAD_SECONDS
			transition(g,"delivery")
	else:
		f.elapsed += dt
		f.motion += dt
		g.update_effects(minf(dt,.1))
		if f.phase in ["hq","delivery","charge"]:
			f.line_time += dt
			var text_line: String = radio_lines(g)[int(f.line)]
			if f.line_time >= maxf(4.0,text_line.split(" ").size()*.38+1.5): next_line(g)
		elif f.phase == "reveal" and f.elapsed >= 4.0: transition(g,"head")
		elif f.phase == "approach":
			f.ship_y = lerpf(g.H*.8,g.H*.68,smoothstep(0,1,clampf(float(f.elapsed)/3.0,0,1)))
			if f.elapsed >= 3.0: transition(g,"battle")
		elif f.phase == "ram":
			f.ship_y = lerpf(g.H*.68,g.H*.34,clampf(pow(float(f.elapsed)/2.5,2),0,1))
			g.player_x = move_toward(g.player_x,core(g).x,dt*300)
			if f.elapsed >= 2.5: transition(g,"impact")
		elif f.phase == "impact" and f.elapsed >= 4.0: transition(g,"fade")
		elif f.phase == "fade" and f.elapsed >= 2.5: transition(g,"ending")
		elif f.phase == "ending" and f.elapsed >= 12 and not f.scores_started:
			f.scores_started = true
			if not g.debug_run and not g.final_high_score_submitted and g.qualifies_for_high_scores(g.score):
				g.awaiting_score_name = true
				g.score_name_field.position = Vector2(g.W*.5-134,g.H*.76)
				g.score_name_field.text = ""
				g.score_name_field.show()
				g.score_name_field.grab_focus()
	g.queue_redraw()
	return true

static func input(g, event: InputEventKey) -> bool:
	if not active(g) or not g.state.begins_with("final_"): return false
	if g.game_paused:
		if event.keycode == KEY_P or event.keycode == g.bindings[4]:
			g.game_paused = false
			return true
		return false # Reuse the normal pause/options/bindings handlers.
	if event.keycode in [KEY_P,KEY_ESCAPE] or event.keycode == g.bindings[4]:
		g.game_paused = not g.game_paused
		g.pause_screen = "menu"
		g.pause_menu_selection = 0
	elif not g.game_paused:
		if g.finale.phase in ["hq","delivery","charge"] and event.keycode in [KEY_ENTER,KEY_KP_ENTER] and g.finale.line_time >= 1.0: next_line(g)
		elif g.finale.phase == "ending" and g.finale.elapsed >= 12:
			if event.keycode == KEY_H: g.victory_show_scores = not g.victory_show_scores
			elif event.keycode in [KEY_M,KEY_ENTER,KEY_KP_ENTER] and not g.awaiting_score_name: g.return_to_main_menu()
	return true

static func debug_enter(g, index: int) -> bool:
	if not g.DEBUG_SELECT.enabled() or not g.debug_session_active() or index < 0 or index > 8: return false
	start(g)
	match index:
		1: g.finale.siege_seconds = 590.0
		2: transition(g,"hq")
		3: transition(g,"head")
		4:
			transition(g,"head")
			g.finale.head_seconds = 290.0
		5: transition(g,"delivery")
		6: transition(g,"battle")
		7:
			g.finale.shield = 0.0
			g.finale.health = 0.0
			g.finale.ship_y = g.H*.68
			transition(g,"charge")
		8:
			g.finale.ship_destroyed = true
			g.finale.leviathan_destroyed = true
			transition(g,"ending")
	return true
