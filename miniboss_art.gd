extends RefCounted
## Read-only presentation. No RNG, timers, geometry or damage values are owned here.
const SETTINGS = preload("res://assets/minibosses/defaults.tres")
const SHADER = preload("res://assets/minibosses/readability.gdshader")
const MANIFEST = preload("res://miniboss_art_manifest.gd")
const PILOT = preload("res://assets/minibosses/pilot.res")
const PILOT_SHADER = preload("res://assets/minibosses/pilot-glass.gdshader")
const IDS := ["zadar","rijeka","split","osijek","mostar","neum","banja_luka","tuzla"]
static var enabled := true
static var textures: Dictionary = {}
static var materials: Dictionary = {}

static func settings(id: String):
	return MANIFEST.PROFILES[id]

class Highlights extends Node2D:
	var profile = SETTINGS
	var charge := 0.0
	var hit := 0.0
	var shield := false
	var bosnia := false
	var eyes_y := -38.0
	var axes := Vector2(90,90)
	var red_shots := PackedVector2Array()
	var shot_scale := 1.0
	var radial_draws: Array = []
	var player_draws: Array = []
	func _draw() -> void:
		var cfg = profile
		for side in [-1,1]:
			draw_circle(Vector2(side*6,eyes_y),1.3,Color(cfg.secondary_color,(.2+charge*.6)*cfg.glow_intensity))
		var lanes := [-1,0,1] if bosnia else [-2,-1,0,1,2]
		for lane in lanes:
			var socket := Vector2(lane*42,38)
			# Never put new permanent geometry outside the original silhouette.
			if absf(socket.x)>axes.x-14: continue
			draw_arc(socket,2.6,0,TAU,12,Color(cfg.armor_color,.9),1.2,true)
			draw_circle(socket,1.4,Color(cfg.secondary_color,.25+charge*.65))
		if hit>0 and shield:
			var arc := PackedVector2Array()
			for i in range(25): arc.append(Vector2.from_angle(.25+float(i)/24*2.5)*axes)
			draw_polyline(arc,Color(cfg.rim_color,hit*.9),2,true)
		# Repeat only overlapping danger sprites above the artwork. Positions and
		# radii come from the original projectile renderer; no projectile is moved.
		for shot in red_shots:
			draw_circle(shot,8/shot_scale,Color(.04,.045,.09))
			draw_circle(shot,6.5/shot_scale,Color(1,.30,.16))
			draw_circle(shot+Vector2(-1,-1)/shot_scale,2.6/shot_scale,Color(1,.92,.60))
		for item in radial_draws:
			draw_mesh(item.mesh,null,Transform2D(0,Vector2.ONE/shot_scale,0,item.pos))
		draw_set_transform(Vector2.ZERO,0,Vector2.ONE/shot_scale)
		for bullet in player_draws:
			preload("res://final_visuals.gd").projectile(self,bullet)
		draw_set_transform(Vector2.ZERO)

static func applies(g) -> bool:
	return enabled and g.level <= 50 and g.level not in [25,50] and IDS.has(g.city_name().to_lower().replace(" ","_"))

static func prepare() -> void:
	if not textures.is_empty(): return
	textures = MANIFEST.TEXTURES

static func draw(g) -> void:
	prepare()
	var id: String = g.city_name().to_lower().replace(" ","_")
	var cfg = settings(id)
	var p: Dictionary = g.BOSS_VISUALS.profile(g)
	var size := Vector2(float(p.width),float(p.half_height)*2)
	var rect := Rect2(-size*.5,size)
	var charge: float = maxf(clampf(1-g.boss_fire_clock/.35,0,1),1-g.spin_countdown/g.SPIN_WARNING if g.spin_countdown>0 else 0)
	if g.boss_warning_time>0: charge = maxf(charge,1-g.boss_warning_time/.7)
	var damage: float = 1-float(g.boss.hp)/maxf(1,g.boss.max_hp)
	var hit: float = clampf((float(g.boss.get("art_hit_until",-10))-g.level_time)/.13,0,1)
	if not materials.has(g.get_instance_id()):
		var mat := ShaderMaterial.new()
		mat.shader = SHADER
		materials[g.get_instance_id()] = mat
	var material: ShaderMaterial = materials[g.get_instance_id()]
	for pair in [["primary",cfg.main_color],["secondary",cfg.secondary_color],["rim_color",cfg.rim_color],["armor_color",cfg.armor_color],["rim_intensity",cfg.rim_intensity],["glow_intensity",cfg.glow_intensity],["damage",damage],["charge",charge],["hit",hit],["breath",g.level_time],["animation_amount",cfg.animation_intensity],["idle_strength",cfg.idle_strength],["fin_speed",cfg.fin_speed],["fin_strength",cfg.fin_strength],["jaw_speed",cfg.jaw_speed],["jaw_strength",cfg.jaw_strength],["jaw_center",cfg.jaw_center],["jaw_extent",cfg.jaw_extent]]:
		material.set_shader_parameter(pair[0],pair[1])
	# One continuous body texture eliminates alpha-mask partition keylines.
	var visual = g.get_node_or_null("MinibossArtwork")
	if visual == null:
		visual = Node2D.new()
		visual.name = "MinibossArtwork"
		g.add_child(visual)
		var sprite := Sprite2D.new()
		sprite.name = "Creature"
		sprite.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		sprite.texture_repeat = CanvasItem.TEXTURE_REPEAT_DISABLED
		visual.add_child(sprite)
		var capsule := Sprite2D.new()
		capsule.name = "Pilot"
		capsule.texture = PILOT
		capsule.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		capsule.texture_repeat = CanvasItem.TEXTURE_REPEAT_DISABLED
		var glass := ShaderMaterial.new()
		glass.shader = PILOT_SHADER
		capsule.material = glass
		visual.add_child(capsule)
		var overlay := Highlights.new()
		overlay.name = "Highlights"
		visual.add_child(overlay)
	visual.visible = true
	visual.position = g.boss.pos
	visual.scale = Vector2.ONE*g.boss_visual_scale()
	var creature: Sprite2D = visual.get_node("Creature")
	creature.texture = textures[id].sprite
	creature.material = material
	creature.scale = size/512.0
	var pilot: Sprite2D = visual.get_node("Pilot")
	pilot.position = cfg.pilot_offset
	pilot.scale = cfg.pilot_size/Vector2(256,320)
	(pilot.material as ShaderMaterial).set_shader_parameter("glow",cfg.pilot_glow)
	(pilot.material as ShaderMaterial).set_shader_parameter("pulse",g.level_time*2.1)
	# Shadow uses the same cached silhouette and stays inside the authored bounds.
	g.draw_texture_rect(textures[id].sprite,Rect2(rect.position+Vector2(0,2),size),false,Color(0,.015,.025,cfg.shadow_strength))
	# Fixed muzzle sockets exactly match existing spread lanes (outer Croatian
	# lanes intentionally sit just outside the hull, as in the original code).
	var highlights: Highlights = visual.get_node("Highlights")
	highlights.profile = cfg
	highlights.charge = charge
	highlights.hit = hit
	highlights.shield = g.boss_shield_hp>0
	highlights.bosnia = g.in_bosnia()
	highlights.eyes_y = -38 if g.in_bosnia() else 35
	highlights.axes = g.boss_shield_axes()/g.boss_visual_scale()
	highlights.red_shots.clear()
	highlights.shot_scale = g.boss_visual_scale()
	for shot in g.enemy_bullets:
		var local: Vector2 = (shot-Vector2(g.boss.pos))/g.boss_visual_scale()
		if rect.grow(10).has_point(local): highlights.red_shots.append(local)
	highlights.radial_draws.clear()
	for shot in g.radial_bullets:
		var local: Vector2 = (Vector2(shot.pos)-Vector2(g.boss.pos))/g.boss_visual_scale()
		if rect.grow(12).has_point(local): highlights.radial_draws.append({"pos":local,"mesh":g.BOSS_PROJECTILE_VISUALS.mesh_for(shot.get("color",Color(1,.35,.65)))})
	highlights.player_draws.clear()
	for shot in g.player_bullets:
		if shot.get("arc_pulse",false) or shot.get("arc",false): continue
		var local: Vector2 = (Vector2(shot.pos)-Vector2(g.boss.pos))/g.boss_visual_scale()
		if rect.grow(20).has_point(local):
			var copy: Dictionary = shot.duplicate()
			copy.pos=Vector2(shot.pos)-Vector2(g.boss.pos)
			highlights.player_draws.append(copy)
	highlights.queue_redraw()

static func hide(g) -> void:
	var visual = g.get_node_or_null("MinibossArtwork")
	if visual != null: visual.visible = false
	# Discard fixture material references after the actor disappears.
	for key in materials.keys():
		if not is_instance_id_valid(key): materials.erase(key)

static func impact(g) -> void:
	if not applies(g): return
	g.boss["art_hit_until"] = g.level_time+.13

static func tag_death(g, effect: Dictionary) -> void:
	if not applies(g): return
	effect["miniboss_art"] = g.city_name().to_lower().replace(" ","_")
	var cfg = settings(effect.miniboss_art)
	effect["color"] = cfg.explosion_color
	effect["pieces"] = int(cfg.particle_density)

static func destruction(g, effect: Dictionary) -> void:
	prepare()
	var age: float = float(effect.duration)-float(effect.time)
	var fade: float = clampf(float(effect.time)/float(effect.duration),0,1)
	var tex: Texture2D = textures[effect.miniboss_art].shard
	var cfg = settings(effect.miniboss_art)
	for i in range(int(effect.pieces)):
		var angle := i*2.39996+float(effect.seed)
		var direction := Vector2.from_angle(angle)
		var pos: Vector2 = effect.pos+direction*(18+age*(90+i%3*35))*float(effect.scale)
		g.draw_set_transform(pos,angle+age*(i%2*2-1)*4,Vector2.ONE*float(effect.scale))
		g.draw_texture_rect(tex,Rect2(-5,-6,10,12),false,Color(cfg.armor_color,fade*fade))
	g.draw_set_transform(Vector2.ZERO)
	for i in range(int(effect.pieces)):
		var direction := Vector2.from_angle(i*2.39996+float(effect.seed))
		var pos: Vector2 = effect.pos+direction*age*(150+i%3*35)*float(effect.scale)
		g.draw_line(pos,pos-direction*5,Color(cfg.explosion_color,fade*fade),1.4,true)
