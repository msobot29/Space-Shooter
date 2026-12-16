extends RefCounted
## The creator established orb #3 as the level 71 Guardian reward. No mythology.
const DELIVERY_SECONDS := 12.0

static func decode(cfg: ConfigFile, data: Dictionary) -> bool:
	for key in ["macedonia_white_orb_secured","macedonia_white_orb_delivered"]:
		var raw: Variant = cfg.get_value("campaign",key,false)
		if not raw is bool: return false
		data[key] = raw
	# Older releases omitted this reward altogether. The completed Guardian is
	# proof of entitlement; migrate that missing reward without replaying levels.
	if not cfg.has_section_key("campaign","macedonia_white_orb_secured") and int(data.get("nm_completed",0)) == 4:
		data["macedonia_white_orb_secured"] = true
		data["macedonia_white_orb_delivered"] = true
	return not data.macedonia_white_orb_delivered or data.macedonia_white_orb_secured

static func persist(g) -> void:
	if g.debug_run or g.debug_session_active() or g.campaign_loading: return
	var cfg := ConfigFile.new()
	if cfg.load(g.campaign_save_path()) != OK: return
	# Patch the reward flags only, preserving the checkpoint's retry semantics.
	cfg.set_value("campaign","macedonia_white_orb_secured",g.macedonia_white_orb_secured)
	cfg.set_value("campaign","macedonia_white_orb_delivered",g.macedonia_white_orb_delivered)
	cfg.save(g.campaign_save_path())

static func drop(g, pos: Vector2) -> void:
	if g.macedonia_white_orb_secured or g.drops.any(func(d):return d.get("orb_id",0) == 3): return
	g.drop_white_orb(pos)
	g.drops.back()["orb_id"] = 3

static func secure(g) -> void:
	if g.macedonia_white_orb_secured: return
	g.macedonia_white_orb_secured = true
	persist(g)

static func begin_delivery(g) -> void:
	secure(g) # Also recovers an uncollected/offscreen trophy; never a fourth orb.
	if g.macedonia_white_orb_delivered:
		g.SR_FLOW.show_map(g)
		return
	g.state = "nm_orb_return"
	g.orb_delivery_elapsed = 0.0
	g.ship_status_open = false
	g.player_bullets.clear()
	g.enemy_bullets.clear()
	g.radial_bullets.clear()
	g.save_campaign_checkpoint("nm_orb_return")

static func process(g, delta: float) -> bool:
	if g.state != "nm_orb_return": return false
	if not g.game_paused:
		g.orb_delivery_elapsed = minf(DELIVERY_SECONDS,g.orb_delivery_elapsed+maxf(0,delta))
		if g.orb_delivery_elapsed >= DELIVERY_SECONDS:
			g.macedonia_white_orb_delivered = true
			persist(g)
			g.SR_FLOW.show_map(g)
	g.queue_redraw()
	return true

static func draw(g) -> bool:
	if g.state != "nm_orb_return": return false
	g.draw_rect(Rect2(0,0,g.W,g.H),Color(.025,.065,.12))
	var source: Vector2 = g.GEOGRAPHY.project(g.MACEDONIA.LON_LAT[3])
	var destination: Vector2 = g.GEOGRAPHY.hq_position()
	var pose: Dictionary = g.BRIMSTONE.travel_pose(g.orb_delivery_elapsed,source,Vector2(g.W*.5,g.PLAYER_Y),destination)
	var offset: Vector2 = pose.offset+Vector2((g.W-720)*.5,0)
	g.SR_FLOW.draw_map(g,offset,pose.zoom)
	g.draw_line(source*pose.zoom+offset,destination*pose.zoom+offset,Color(.9,.94,1,.65),2)
	g.draw_set_transform(Vector2(pose.position)+Vector2((g.W-720)*.5*(1-float(pose.arrival_blend)),0),pose.rotation,Vector2.ONE*float(pose.scale))
	g.draw_player_ship_25d(Vector2.ZERO,pose.engine)
	g.draw_set_transform(Vector2.ZERO)
	g.text_at("RECOVERED WHITE ORB - RETURN TO VELEBIT HQ",g.W*.5-302,140,21,Color(.85,.96,1))
	if float(pose.arrival_blend) > .5: g.text_at("ORB DELIVERED TO RESISTANCE BASE",g.W*.5-243,210,20)
	if g.game_paused: g.text_at("PAUSED - P / ESC RESUME",g.W*.5-190,560,24)
	return true

static func input(g, event: InputEventKey) -> bool:
	if g.state != "nm_orb_return": return false
	if event.keycode in [KEY_P,KEY_ESCAPE] or event.keycode == g.bindings[4]: g.game_paused = not g.game_paused
	return true
