extends Node2D
## Developer-only visual sweep. Combat callbacks and wave directors retain ownership.
const DURATION := .60
const KILLS_PER_FRAME := 3
var g
var elapsed := -1.0
var origin := Vector2.ZERO
var targets: Array = []
var boss_target: Dictionary = {}
var source_level := 0
var source_phase := ""
var activations := 0
var max_kills_in_frame := 0

func _init(game) -> void:
	g = game
	z_index = 100

func allowed() -> bool:
	return g.DEBUG_SELECT.enabled() and g.god_mode and g.state == "playing" and g.lives > 0 and not g.game_paused and not g.debug_level_menu and not g.debug_weapon_menu and g.brimstone_trial_stage != 1 and (not g.FINALE.active(g) or g.FINALE.combat(g))

func cancel() -> void:
	elapsed = -1
	targets.clear()
	boss_target = {}
	queue_redraw()

func trigger() -> bool:
	if not allowed() or elapsed >= 0: return false
	# Also safe when God Mode was selected through F2 instead of the O shortcut.
	g.get_debug_selector().capture()
	g.debug_run = true
	origin = Vector2(g.player_x,g.PLAYER_Y-30)
	source_level = g.level
	source_phase = String(g.finale.get("phase",""))
	targets = g.enemies.filter(func(e): return not e.get("nm_waiting",false) and float(e.get("age",0)) >= float(e.get("delay",0)))
	boss_target = g.boss
	elapsed = 0
	activations += 1
	g.enemy_bullets.clear()
	g.radial_bullets.clear()
	g.play_arcade_sfx("storm_charge")
	queue_redraw()
	return true

func advance(delta: float) -> void:
	if elapsed < 0: return
	if g.game_paused or g.debug_level_menu or g.debug_weapon_menu: return
	if not allowed() or g.level != source_level or String(g.finale.get("phase","")) != source_phase:
		cancel()
		return
	elapsed += maxf(0,delta)
	var front := lerpf(origin.y,-90,clampf(elapsed/DURATION,0,1))
	g.enemy_bullets.clear()
	g.radial_bullets.clear()
	var count := 0
	for slot in range(targets.size()-1,-1,-1):
		var enemy: Dictionary = targets[slot]
		var index := -1
		for i in range(g.enemies.size()):
			if is_same(g.enemies[i],enemy):
				index = i
				break
		if index < 0:
			targets.remove_at(slot)
			continue
		if count >= KILLS_PER_FRAME: continue
		if Vector2(enemy.pos).y < front and elapsed < DURATION: continue
		# Existing armor, tentacle replacement, loot and single kill-credit paths.
		g.apply_enemy_weapon_damage(index,1000000,1000)
		targets.remove_at(slot)
		count += 1
	max_kills_in_frame = maxi(max_kills_in_frame,count)
	if not boss_target.is_empty() and is_same(g.boss,boss_target) and (Vector2(g.boss.pos).y >= front or elapsed >= DURATION):
		g.apply_boss_weapon_damage({"boss_damage":1000000.0})
		boss_target = {}
	if g.FINALE.installed(g) and elapsed >= DURATION:
		# Delivery already happened. Use the real sacrifice entry, never survival.
		g.finale.shield = 0.0
		g.finale.health = 0.0
		g.FINALE.transition(g,"charge")
	if elapsed >= DURATION and targets.is_empty(): cancel()
	queue_redraw()

func _draw() -> void:
	if g.DEBUG_SELECT.enabled() and g.god_mode and g.font != null and g.state == "playing":
		draw_string(g.font,Vector2(g.W-200,g.H-120),"G — SCREEN WIPE",HORIZONTAL_ALIGNMENT_LEFT,-1,15,Color(.45,.9,1,.8))
	if elapsed < 0: return
	var t := clampf(elapsed/DURATION,0,1)
	var y := lerpf(origin.y,-90,t)
	var half := lerpf(28,g.W+absf(origin.x-g.W*.5),minf(1,t*4))
	var left := maxf(0,origin.x-half)
	var right := minf(g.W,origin.x+half)
	var fade := 1.0-smoothstep(.82,1,t)
	# Fixed small geometry budget: no shader, pixels, particles or actor nodes.
	for band in range(4):
		var width := float(4-band)*12
		draw_line(Vector2(left,y),Vector2(right,y),Color(.12,.55+band*.12,1,fade*(.12+band*.12)),width,true)
	draw_line(Vector2(left,y),Vector2(right,y),Color(.9,1,1,fade),5,true)
	draw_line(Vector2(left,y+22),Vector2(right,y+22),Color(.2,.85,1,fade*.35),2,true)
