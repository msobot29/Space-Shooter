extends RefCounted
const SR = preload("res://serbia.gd")
const GEO = preload("res://campaign_geography.gd")
const TRAVEL = preload("res://brimstone.gd")
const MAP = preload("res://macedonia_map_data.gd")
static var map_meshes: Array = []

static func reset(g) -> void:
	g.sr_route.clear()
	g.sr_completed = 0
	g.sr_selected = 0
	g.sr_elapsed = 0.0
	g.sr_city_shop = false
	g.sr_notice = ""
	g.sr_scenery_profile = Vector2i(-1,0)
	g.sr_scenery_previous = Vector2i(-1,0)
	g.sr_scenery_blend = 1.0

static func save_fields(g, cfg: ConfigFile) -> void:
	cfg.set_value("campaign","sr_route",g.sr_route)
	cfg.set_value("campaign","sr_completed",g.sr_completed)

static func decode(cfg: ConfigFile, data: Dictionary) -> bool:
	var route: Variant = cfg.get_value("campaign","sr_route",[])
	var completed: Variant = cfg.get_value("campaign","sr_completed",0)
	if not SR.valid_route(route) or not completed is int: return false
	data["sr_route"] = route
	data["sr_completed"] = completed
	if String(data.checkpoint).begins_with("sr_"):
		return SR.validate(data.level,data.checkpoint,route,completed)
	return route.is_empty() and completed == 0

static func load_fields(g, data: Dictionary) -> void:
	g.sr_route.assign(data.get("sr_route",[]))
	g.sr_completed = int(data.get("sr_completed",0))
	g.sr_city_shop = false
	g.sr_elapsed = 0
	g.sr_notice = ""

static func show_map(g) -> void:
	if g.nm_completed != 4: return
	if g.sr_completed >= 4:
		reserve(g)
		return
	g.level = SR.FIRST+mini(3,g.sr_completed)*7
	g.state = "sr_map"
	g.game_paused = false
	g.ship_status_open = false
	g.sr_city_shop = false
	g.sr_notice = ""
	for id in range(4):
		if SR.selectable(id,g.sr_route,g.sr_completed):
			g.sr_selected = id
			break
	g.save_campaign_checkpoint("sr_map")
	g.queue_redraw()

static func origin(g) -> Vector2:
	if g.sr_completed > 0: return GEO.project(SR.LON_LAT[g.sr_route[g.sr_completed-1]])
	if g.macedonia_white_orb_delivered: return GEO.hq_position()
	return GEO.project(g.MACEDONIA.LON_LAT[3]) # Depart from liberated Skopje.

static func select_city(g, id: int) -> bool:
	if g.state != "sr_map" or not SR.selectable(id,g.sr_route,g.sr_completed):
		g.sr_notice = "BELGRADE REQUIRES THREE LIBERATED CITIES" if id == 3 else "CITY UNAVAILABLE"
		return false
	g.sr_route.append(id)
	g.level = SR.FIRST+g.sr_completed*7
	g.state = "sr_travel"
	g.sr_elapsed = 0
	g.sr_notice = ""
	g.game_paused = false
	g.level_time = 0
	g.waves_spawned = 0
	g.enemies.clear()
	g.boss.clear()
	g.boss_active = false
	g.player_bullets.clear()
	g.enemy_bullets.clear()
	g.radial_bullets.clear()
	g.save_campaign_checkpoint("sr_travel")
	return true

static func reserve(g) -> void:
	# Compatibility entry for old RESERVED checkpoints. No placeholder remains.
	if g.final_campaign_completed: g.FINALE.restore_ending(g)
	else: g.FINALE.start(g)
	return

static func complete(g) -> void:
	if g.state in ["shop","sr_map","sr_reserved","intermission"]: return
	if g.level == SR.RESERVED:
		if not g.FINALE.active(g): g.FINALE.start(g)
	elif g.level == SR.LAST_PLAYABLE:
		# Persist the reserved entry immediately, so closing during the final
		# pickup window cannot replay 99. The normal reward gate keeps rewards
		# visible and collectible before displaying the development message.
		g.play_arcade_sfx("level_clear")
		g.level = 100
		g.sr_completed = 4
		g.save_campaign_checkpoint("sr_final")
		if not g.drops.is_empty():
			g.begin_boss_reward_time()
		else: g.FINALE.start(g)
	elif SR.miniboss(g.level):
		if g.sr_completed != SR.slot(g.level): return
		g.play_arcade_sfx("level_clear")
		g.sr_completed += 1
		g.sr_city_shop = true
		g.pre_boss_shop = false
		g.state = "shop"
		g.save_campaign_checkpoint("sr_city_shop")
	else:
		g.play_arcade_sfx("level_clear")
		g.level += 1
		g.begin_level_transition()

static func restore(g, checkpoint: String) -> void:
	match checkpoint:
		"sr_final": g.FINALE.start(g)
		"sr_ending":
			g.FINALE.restore_ending(g)
		"sr_map": show_map(g)
		"sr_reserved": g.FINALE.start(g)
		"sr_city_shop":
			g.state = "shop"
			g.pre_boss_shop = false
			g.sr_city_shop = true
		"sr_travel":
			g.state = "sr_travel"
			g.sr_elapsed = 0
		"sr_shop": g.open_pre_boss_shop()
		"sr_boss": g.start_level(true)
		_: g.enter_level()

static func process(g, delta: float) -> bool:
	if g.state == "sr_reserved":
		reserve(g)
		return true
	if g.state not in ["sr_map","sr_travel"]: return false
	if not g.game_paused and g.state == "sr_travel":
		g.sr_elapsed = minf(12,g.sr_elapsed+delta)
		if g.sr_elapsed >= 12: g.enter_level()
	g.queue_redraw()
	return true

static func input(g, event: InputEventKey) -> bool:
	if g.state == "shop" and g.in_serbia() and g.sr_city_shop and event.keycode in [KEY_ENTER,KEY_KP_ENTER]:
		show_map(g)
		return true
	if g.state not in ["sr_map","sr_travel","sr_reserved"]: return false
	if event.keycode == KEY_M: g.return_to_main_menu()
	elif event.keycode in [KEY_P,KEY_ESCAPE] or event.keycode == g.bindings[4]: g.game_paused = not g.game_paused
	elif not g.game_paused and g.state == "sr_map":
		if event.keycode in [KEY_LEFT,KEY_UP]: g.sr_selected = posmod(g.sr_selected-1,4)
		elif event.keycode in [KEY_RIGHT,KEY_DOWN]: g.sr_selected = (g.sr_selected+1)%4
		elif event.keycode in [KEY_ENTER,KEY_KP_ENTER]: select_city(g,g.sr_selected)
	return true

static func mouse_input(g, event: InputEvent) -> bool:
	if g.state != "sr_map" or g.game_paused or g.debug_level_menu or g.debug_weapon_menu or not event is InputEventMouseButton or not event.pressed or event.button_index != MOUSE_BUTTON_LEFT: return false
	var cursor: Vector2 = g.get_global_transform().affine_inverse()*event.position
	var center := GEO.project(Vector2(20.8,44.25))
	for id in range(4):
		var marker := Vector2(g.W*.5,410)+(GEO.project(SR.LON_LAT[id])-center)*2
		if cursor.distance_to(marker) <= 24 or Rect2(g.W*.5-170,675+id*34,420,34).has_point(cursor):
			g.sr_selected = id
			select_city(g,id)
			return true
	return false

static func draw_map(g, offset: Vector2, zoom: float) -> void:
	# The older Croatia/Bosnia map is geographically clipped to the west.
	# The existing expanded Balkan dataset includes Serbia's eastern cities.
	if map_meshes.is_empty(): map_meshes = GEO.build_rings(MAP.COUNTRIES)
	g.draw_set_transform(offset,0,Vector2.ONE*zoom)
	for ring in map_meshes:
		g.draw_mesh(ring.mesh,null)
		g.draw_polyline(ring.outline,Color(.5,.7,.64,.6),1/zoom,true)
	GEO.draw_hq_marker(g,zoom,false)
	for id in range(4):
		var p := GEO.project(SR.LON_LAT[id])
		var locked: bool = id == 3 and g.sr_completed < 3
		g.draw_circle(p,5/zoom,Color(.4,.46,.5) if locked else Color(.9,.7,.3))
	g.draw_set_transform(Vector2.ZERO)

static func draw(g) -> bool:
	if g.state not in ["sr_map","sr_travel","sr_reserved"]: return false
	g.draw_rect(Rect2(0,0,g.W,g.H),Color(.025,.065,.12))
	if g.state == "sr_reserved":
		g.text_at("THE FINAL SACRIFICE",g.W*.5-175,440,27,Color(1,.8,.36))
		g.text_at("LEVEL 100 RESERVED",g.W*.5-131,490,21)
		g.text_at("DEBUG RUN - SAVE UNCHANGED" if g.debug_run else "PROGRESS SAVED   M - MAIN MENU",g.W*.5-205,555,19)
	elif g.state == "sr_map":
		var center := GEO.project(Vector2(20.8,44.25))
		var zoom := 2.0
		var offset := Vector2(g.W*.5,410)-center*zoom
		draw_map(g,offset,zoom)
		g.text_at("SERBIA",g.W*.5-64,102,34,Color(1,.78,.34))
		for id in range(4):
			var p := GEO.project(SR.LON_LAT[id])*zoom+offset
			var done: bool = g.sr_route.find(id) >= 0 and g.sr_route.find(id) < g.sr_completed
			var locked: bool = id == 3 and g.sr_completed < 3
			g.text_at(SR.CITIES[id],p.x+12,p.y,15)
			if id == g.sr_selected: g.draw_arc(p,13,0,TAU,24,Color(1,.8,.3),2,true)
			g.text_at(("> " if id == g.sr_selected else "  ")+SR.CITIES[id]+(" [LIBERATED]" if done else (" [LOCKED]" if locked else "")),g.W*.5-150,700+id*34,22)
		g.text_at("ARROWS SELECT   ENTER DEPART   M MENU",g.W*.5-250,880,19,Color(.6,.9,1))
		if not g.sr_notice.is_empty(): g.text_at(g.sr_notice,g.W*.5-255,930,17,Color(1,.6,.3))
	else:
		var destination := GEO.project(SR.LON_LAT[g.sr_route.back()])
		var pose := TRAVEL.travel_pose(g.sr_elapsed,origin(g),Vector2(g.W*.5,g.PLAYER_Y),destination)
		var offset: Vector2 = pose.offset+Vector2((g.W-720)*.5,0)
		draw_map(g,offset,pose.zoom)
		g.draw_line(origin(g)*pose.zoom+offset,destination*pose.zoom+offset,Color(.3,.8,1,.5),2)
		g.draw_set_transform(Vector2(pose.position)+Vector2((g.W-720)*.5*(1-float(pose.arrival_blend)),0),pose.rotation,Vector2.ONE*float(pose.scale))
		g.draw_player_ship_25d(Vector2.ZERO,pose.engine)
		g.draw_set_transform(Vector2.ZERO)
		g.text_at("FLYING TO "+SR.CITIES[g.sr_route.back()],g.W*.5-175,160,27,Color(.8,.95,1))
	if g.game_paused:
		g.draw_rect(Rect2(g.W*.5-250,440,500,100),Color(.02,.04,.08,.96))
		g.text_at("PAUSED - P / ESC RESUME",g.W*.5-205,500,24)
	return true
