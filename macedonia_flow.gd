extends RefCounted
const NM = preload("res://macedonia.gd")
const GEO = preload("res://campaign_geography.gd")
const TRAVEL = preload("res://brimstone.gd")

static func reset(g) -> void:
	g.nm_shop_mode = ""
	g.nm_shop_prepared_level = 0
	g.nm_route.clear()
	g.nm_completed = 0
	g.nm_story_done = false
	g.nm_weapons_unlocked = false
	g.nm_weapon = 0
	g.nm_elapsed = 0.0
	g.nm_selected = 0
	g.nm_notice = ""

static func save_fields(g, cfg: ConfigFile) -> void:
	for key in ["nm_route","nm_completed","nm_story_done","nm_weapons_unlocked","nm_weapon"]:
		cfg.set_value("campaign",key,g.get(key))
	cfg.set_value("campaign","nm_hq_index",g.hq_dialogue_index if g.state == "nm_hq" else 0)

static func decode(cfg: ConfigFile, data: Dictionary) -> bool:
	var defaults := {"nm_route":[],"nm_completed":0,"nm_story_done":false,"nm_weapons_unlocked":false,"nm_weapon":0,"nm_hq_index":0}
	for key in defaults:
		var value: Variant = cfg.get_value("campaign",key,defaults[key])
		if typeof(value) != typeof(defaults[key]): return false
		data[key] = value
	if data["nm_weapon"] < 0 or data["nm_weapon"] > 2 or data["nm_hq_index"] < 0 or data["nm_hq_index"] >= NM.LINES.size(): return false
	if data["nm_completed"] < 0 or data["nm_completed"] > 4: return false
	if data["nm_story_done"] != data["nm_weapons_unlocked"]: return false
	if data["nm_weapon"] > 0 and not data["nm_weapons_unlocked"]: return false
	if String(data["checkpoint"]).begins_with("sr_"):
		return data["brimstone_unlocked"] and NM.validate(71,"nm_complete",data["nm_route"],data["nm_completed"],data["nm_story_done"],data["nm_weapons_unlocked"])
	if String(data["checkpoint"]).begins_with("nm_"):
		return data["brimstone_unlocked"] and NM.validate(data["level"],data["checkpoint"],data["nm_route"],data["nm_completed"],data["nm_story_done"],data["nm_weapons_unlocked"])
	return data["nm_route"].is_empty() and data["nm_completed"] == 0

static func load_fields(g, data: Dictionary) -> void:
	g.nm_shop_mode = ""
	g.nm_shop_prepared_level = 0
	for key in ["nm_route","nm_completed","nm_story_done","nm_weapons_unlocked","nm_weapon"]:
		if key == "nm_route": g.nm_route.assign(data.get(key,[]))
		elif key in ["nm_completed","nm_weapon"]: g.set(key,int(data.get(key,0)))
		else: g.set(key,bool(data.get(key,false)))

static func begin_return(g) -> void:
	if g.state != "brimstone_complete" or not g.brimstone_unlocked: return
	if g.nm_story_done:
		show_map(g)
		return
	g.state = "nm_return"
	g.nm_elapsed = 0
	g.player_bullets.clear()
	g.enemy_bullets.clear()
	g.radial_bullets.clear()
	g.reset_brimstone_skill()
	g.save_campaign_checkpoint("nm_return")
	g.queue_redraw()

static func advance_hq(g) -> void:
	if g.state != "nm_hq": return
	g.hq_elapsed = 0
	if g.hq_dialogue_index < NM.LINES.size()-1:
		g.hq_dialogue_index += 1
		g.save_campaign_checkpoint("nm_hq")
	else:
		g.nm_story_done = true
		g.nm_weapons_unlocked = true
		show_map(g) # Boolean rewards, once; no extra orbs, score or Scrap.

static func show_map(g) -> void:
	if not g.nm_story_done: return
	if g.nm_completed == 4:
		g.SR_FLOW.show_map(g)
		return
	g.level = NM.FIRST+mini(g.nm_completed,3)*5
	g.state = "nm_complete" if g.nm_completed == 4 else "nm_map"
	if g.nm_completed == 4: g.level = NM.LAST
	g.game_paused = false
	g.ship_status_open = false
	g.nm_notice = ""
	for id in range(4):
		if NM.selectable(id,g.nm_route,g.nm_completed):
			g.nm_selected = id
			break
	g.save_campaign_checkpoint(g.state)
	g.queue_redraw()

static func origin(g) -> Vector2:
	return GEO.project(NM.LON_LAT[int(g.nm_route[g.nm_completed-1])]) if g.nm_completed > 0 else g.campaign_hq_position()

static func return_pose(elapsed: float) -> Dictionary:
	# Preserve the established six-second return; reuse the same geographic camera.
	return TRAVEL.travel_pose(clampf(elapsed,0,6)*2,GEO.PODGORICA,Vector2(360,800),GEO.hq_position())

static func select_city(g, id: int) -> bool:
	if g.state != "nm_map" or not g.nm_story_done or not NM.selectable(id,g.nm_route,g.nm_completed): return false
	if not origin(g).is_finite():
		g.nm_notice = "CROATIAN HQ COORDINATES REQUIRED FOR DEPARTURE"
		g.queue_redraw()
		return false # Never put a fabricated HQ marker on the real map.
	g.nm_route.append(id)
	g.level = NM.FIRST+g.nm_completed*5
	g.state = "nm_travel"
	g.nm_elapsed = 0
	g.game_paused = false
	g.ship_status_open = false
	g.level_time = 0.0
	g.waves_spawned = 0
	g.enemies.clear()
	g.player_bullets.clear()
	g.enemy_bullets.clear()
	g.radial_bullets.clear()
	g.save_campaign_checkpoint("nm_travel")
	return true

static func restore(g, checkpoint: String, data: Dictionary) -> void:
	g.nm_elapsed = 0
	g.nm_notice = ""
	g.nm_shop_mode = ""
	g.nm_shop_prepared_level = 0
	match checkpoint:
		"nm_orb_return": g.ORB_PROGRESS.begin_delivery(g)
		"nm_return": g.state = "nm_return"
		"nm_hq":
			g.state = "nm_hq"
			g.hq_dialogue_index = data["nm_hq_index"]
			g.hq_elapsed = 0
		"nm_map","nm_complete": show_map(g)
		"nm_travel":
			g.state = "nm_travel"
			g.level_time = 0.0
			g.waves_spawned = 0
		"nm_shop": g.open_pre_boss_shop()
		"nm_level_shop": open_level_shop(g)
		"nm_city_shop": open_city_shop(g)
		"nm_boss": g.start_level(true)
		_:
			g.nm_shop_prepared_level = g.level # Playing checkpoint already passed its shop.
			g.enter_level()

static func open_level_shop(g) -> void:
	if g.state == "shop" and g.nm_shop_mode == "level": return
	g.nm_shop_mode = "level"
	g.state = "shop"
	g.pre_boss_shop = false
	g.game_paused = false
	g.level_time = 0
	g.waves_spawned = 0
	g.boss.clear()
	g.boss_active = false
	g.boss_pending = false
	g.enemies.clear()
	g.player_bullets.clear()
	g.enemy_bullets.clear()
	g.radial_bullets.clear()
	g.save_campaign_checkpoint("nm_level_shop")
	g.queue_redraw()

static func open_city_shop(g) -> void:
	if g.state == "shop" and g.nm_shop_mode == "map": return
	g.state = "shop"
	g.nm_shop_mode = "map"
	g.pre_boss_shop = false
	g.player_bullets.clear()
	g.enemy_bullets.clear()
	g.radial_bullets.clear()
	g.save_campaign_checkpoint("nm_city_shop")
	g.queue_redraw()

static func leave_campaign_shop(g) -> void:
	if g.state != "shop": return
	var mode: String = g.nm_shop_mode
	g.nm_shop_mode = ""
	if mode == "level":
		g.nm_shop_prepared_level = g.level
		g.enter_level()
	elif mode == "map": show_map(g)

static func process(g, delta: float) -> bool:
	if not g.state in ["nm_return","nm_hq","nm_map","nm_travel","nm_complete"]: return false
	g.ship_status_open = false
	if not g.game_paused:
		if g.state == "nm_return":
			g.nm_elapsed = minf(6,g.nm_elapsed+delta)
			if g.nm_elapsed >= 6:
				g.state = "nm_hq"
				g.hq_dialogue_index = 0
				g.hq_elapsed = 0
				g.save_campaign_checkpoint("nm_hq")
		elif g.state == "nm_hq":
			g.hq_elapsed += delta
			if g.hq_elapsed >= g.hq_line_duration(): advance_hq(g)
		elif g.state == "nm_travel":
			if origin(g).is_finite():
				g.nm_elapsed = minf(12,g.nm_elapsed+delta)
				if g.nm_elapsed >= 12-0.000000001:
					g.nm_elapsed = 12.0
					g.enter_level() # Discard overshoot, never simulate combat during travel.
	g.queue_redraw()
	return true

static func input(g, event: InputEventKey) -> bool:
	if g.state == "brimstone_complete" and event.keycode == KEY_N:
		begin_return(g)
		return true
	if g.state == "playing" and g.lives > 0 and g.nm_weapons_unlocked and not g.game_paused and not g.debug_level_menu and not g.debug_weapon_menu and event.keycode in [KEY_8,KEY_9,KEY_0]:
		g.nm_weapon = 1 if event.keycode == KEY_8 else (2 if event.keycode == KEY_9 else 0)
		g.save_campaign_checkpoint("playing")
		return true
	if not g.state in ["nm_return","nm_hq","nm_map","nm_travel","nm_complete"]: return false
	if event.keycode in [KEY_P,KEY_ESCAPE] or event.keycode == g.bindings[4] or event.physical_keycode == g.bindings[4]:
		g.game_paused = not g.game_paused
	elif event.keycode == KEY_M:
		g.return_to_main_menu()
	elif not g.game_paused:
		if g.state == "nm_hq" and event.keycode in [KEY_ENTER,KEY_KP_ENTER,KEY_SPACE]: advance_hq(g)
		elif g.state == "nm_map":
			if event.keycode in [KEY_LEFT,KEY_UP]: g.nm_selected = posmod(g.nm_selected-1,4)
			elif event.keycode in [KEY_RIGHT,KEY_DOWN]: g.nm_selected = posmod(g.nm_selected+1,4)
			elif event.keycode in [KEY_ENTER,KEY_KP_ENTER]: select_city(g,g.nm_selected)
	g.queue_redraw()
	return true

static func mouse_input(g, event: InputEvent) -> bool:
	if g.state != "nm_map" or g.game_paused or not event is InputEventMouseButton or not event.pressed or event.button_index != MOUSE_BUTTON_LEFT: return false
	var center := GEO.project(Vector2(21.35,41.53))
	for id in range(4):
		var marker := Vector2(360,475)+(GEO.project(NM.LON_LAT[id])-center)*3.2
		if event.position.distance_to(marker) <= 24 or Rect2(125,669+id*29,470,29).has_point(event.position):
			g.nm_selected = id
			select_city(g,id)
			return true
	return false

static func city_complete(g) -> void:
	if g.state in ["shop","intermission","nm_map","nm_complete"]: return
	if NM.mission(g.level) != 5:
		g.play_arcade_sfx("level_clear")
		g.level += 1
		g.begin_level_transition()
		return
	if g.nm_completed != int((g.level-NM.FIRST)/5): return
	g.play_arcade_sfx("level_clear")
	g.nm_completed += 1
	if g.level == NM.LAST: g.ORB_PROGRESS.begin_delivery(g)
	else: open_city_shop(g) # Called only after the existing boss reward gate.

static func draw_map(g, offset: Vector2, zoom: float, labels: bool = true) -> void:
	if NM.meshes.is_empty(): NM.meshes = GEO.build_rings(NM.MAP.COUNTRIES,true)
	var center_offset := Vector2((g.W-720.0)*0.5,0)
	g.draw_set_transform(center_offset+offset,0,Vector2.ONE*zoom)
	g.draw_rect(Rect2(-300,-300,2000,2000),Color(.025,.09,.16))
	for ring in NM.meshes:
		g.draw_mesh(ring["mesh"],null)
		g.draw_polyline(ring["outline"],Color(.65,.82,.74,.8),1/zoom,true)
	for id in range(4):
		var p := GEO.project(NM.LON_LAT[id])
		var locked: bool = id == 3 and g.nm_completed < 3
		var done: bool = g.nm_route.has(id) and g.nm_route.find(id) < g.nm_completed
		var color := Color(.3,1,.6) if done else (Color(.5,.55,.61) if locked else Color(1,.74,.22))
		g.draw_circle(p,4/zoom,color)
		if labels: g.text_at(NM.CITIES[id]+(" [LOCKED]" if locked else ""),p.x+8/zoom,p.y,ceili(14/zoom),color)
	if GEO.has_hq_position():
		GEO.draw_hq_marker(g,zoom,labels)
	g.draw_set_transform(Vector2.ZERO)

static func draw(g) -> bool:
	if not g.state in ["nm_return","nm_hq","nm_map","nm_travel","nm_complete"]: return false
	g.draw_rect(Rect2(0,0,g.W,g.H),Color(.025,.065,.12))
	if g.state == "nm_hq": g.draw_hq_debriefing()
	elif g.state == "nm_return":
		var pose := return_pose(g.nm_elapsed)
		draw_map(g,pose["offset"],pose["zoom"],false)
		g.draw_set_transform(Vector2((g.W-720.0)*0.5,0)+pose["offset"],0,Vector2.ONE*float(pose["zoom"]))
		g.draw_line(GEO.PODGORICA,GEO.hq_position(),Color(.3,.8,1,.25),1,true)
		g.draw_line(GEO.PODGORICA,pose["route_position"],Color(.5,1,1,.8),2,true)
		GEO.draw_hq_marker(g,pose["zoom"],false)
		g.draw_set_transform(Vector2.ZERO)
		if float(pose["arrival_blend"]) > 0:
			GEO.draw_hq_scene(g,g.nm_elapsed,float(pose["arrival_blend"]))
		g.draw_set_transform(Vector2((g.W-720.0)*0.5,0)+Vector2(pose["position"]),pose["rotation"],Vector2.ONE*float(pose["scale"]))
		g.draw_player_ship_25d(Vector2.ZERO,pose["engine"])
		g.draw_set_transform(Vector2.ZERO)
		g.text_at("RETURN TO VELEBIT HQ",165,205,26,Color(.8,.94,1))
	elif g.state == "nm_map":
		var center := GEO.project(Vector2(21.35,41.53))
		var zoom := 3.2
		draw_map(g,Vector2(360,475)-center*zoom,zoom,false)
		g.draw_set_transform(Vector2((g.W-720.0)*0.5,0))
		g.text_at("NORTH MACEDONIA",155,95,32,Color(1,.79,.31))
		g.text_at("TESLA RESONATOR + ABYSSAL PRISM UNLOCKED",74,129,18,Color(.7,.85,1))
		for id in range(4):
			var p := Vector2(360,475)+(GEO.project(NM.LON_LAT[id])-center)*zoom
			var locked: bool = id == 3 and g.nm_completed < 3
			g.text_at(NM.CITIES[id],p.x+12,p.y,17,Color(.7,.8,.9))
			if id == g.nm_selected: g.draw_arc(p,12,0,TAU,24,Color(1,.8,.2),2,true)
			g.text_at(("> " if id == g.nm_selected else "  ")+NM.CITIES[id]+(" [LOCKED]" if locked else (" [FREE]" if g.nm_route.has(id) else "")),140,690+id*29,21)
		g.text_at("ARROWS SELECT   ENTER DEPART   M MENU",120,840,18,Color(.6,.9,1))
		if not GEO.has_hq_position() and g.nm_completed == 0:
			g.text_at("HQ GEOGRAPHIC POSITION IS UNDEFINED",96,880,18,Color(1,.72,.35))
			g.text_at("DEPARTURE REQUIRES THE ESTABLISHED HQ COORDINATES",43,907,15,Color(1,.72,.35))
		if not g.nm_notice.is_empty(): g.text_at(g.nm_notice,30,935,14,Color(1,.55,.3))
	elif g.state == "nm_travel":
		var source := origin(g)
		var dest := GEO.project(NM.LON_LAT[g.nm_route.back()])
		if not source.is_finite():
			g.text_at("HQ COORDINATES UNDEFINED - M: MENU",100,450,22)
		else:
			var pose := TRAVEL.travel_pose(g.nm_elapsed,source,Vector2(g.player_x,g.PLAYER_Y),dest)
			draw_map(g,pose["offset"],pose["zoom"],false)
			var center_offset := Vector2((g.W-720.0)*0.5,0)
			g.draw_set_transform(center_offset+pose["offset"],0,Vector2.ONE*float(pose["zoom"]))
			g.draw_line(source,dest,Color(.3,.8,1,.25),1,true)
			g.draw_line(source,pose["route_position"],Color(.5,1,1,.8),2,true)
			g.draw_circle(source,4,Color(.4,1,.7))
			g.draw_circle(dest,4,Color(1,.8,.25))
			g.draw_set_transform(Vector2.ZERO)
			if float(pose["arrival_blend"]) < .1:
				var source_screen: Vector2 = source*float(pose["zoom"])+Vector2(pose["offset"])+center_offset
				var destination_screen: Vector2 = dest*float(pose["zoom"])+Vector2(pose["offset"])+center_offset
				var source_name: String = "VELEBIT HQ" if g.nm_completed == 0 else NM.CITIES[g.nm_route[g.nm_completed-1]]
				g.text_at(source_name,clampf(source_screen.x-45,24,540),clampf(source_screen.y-20,205,840),16,Color(.6,1,.8))
				g.text_at(NM.CITIES[g.nm_route.back()],clampf(destination_screen.x+8,24,570),clampf(destination_screen.y+22,205,875),16,Color(1,.8,.3))
			if float(pose["arrival_blend"])>0:
				NM.draw_background(g,0,int(g.nm_route.back()),float(pose["arrival_blend"]))
			g.draw_set_transform(center_offset+Vector2(pose["position"]),pose["rotation"],Vector2.ONE*float(pose["scale"]))
			g.draw_player_ship_25d(Vector2.ZERO,pose["engine"])
			g.draw_set_transform(Vector2.ZERO)
			g.text_at("FLYING TO "+NM.CITIES[g.nm_route.back()],180,160,28,Color(.8,.95,1))
	else:
		g.text_at("NORTH MACEDONIA LIBERATED",80,400,30,Color(1,.8,.3))
		g.text_at("THE ORICHALC SOVEREIGN DEFEATED",91,450,24,Color(.7,.9,1))
		g.text_at("M - MAIN MENU",250,550,22)
	if g.game_paused:
		g.draw_rect(Rect2(110,420,500,110),Color(.02,.04,.08,.95))
		g.text_at("PAUSED - P / ESC RESUME",155,485,25)
	return true
