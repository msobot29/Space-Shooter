extends RefCounted
## Cached raster art, bounded 2.5D motion and visual events only.
const SETTINGS = preload("res://assets/north_macedonia/art-settings.tres")
const ENEMY_VISUALS = preload("res://enemy_visual_config.gd")
const BACKGROUNDS := [preload("res://assets/north_macedonia/backgrounds/ohrid.res"),preload("res://assets/north_macedonia/backgrounds/bitola.res"),preload("res://assets/north_macedonia/backgrounds/prilep.res"),preload("res://assets/north_macedonia/backgrounds/skopje.res")]
const ENEMIES := [preload("res://assets/north_macedonia/enemies/ray-atlas.res"),preload("res://assets/north_macedonia/enemies/sentinel-atlas.res"),preload("res://assets/north_macedonia/enemies/nautilus-atlas.res"),preload("res://assets/north_macedonia/enemies/worm-atlas.res")]
const BOSSES := [preload("res://assets/north_macedonia/bosses/warden-atlas.res"),preload("res://assets/north_macedonia/bosses/oracle-atlas.res"),preload("res://assets/north_macedonia/bosses/devourer-atlas.res"),preload("res://assets/north_macedonia/bosses/sovereign-atlas.res")]
const ENEMY_RIMS := [preload("res://assets/north_macedonia/enemies/ray-rim.res"),preload("res://assets/north_macedonia/enemies/sentinel-rim.res"),preload("res://assets/north_macedonia/enemies/nautilus-rim.res"),preload("res://assets/north_macedonia/enemies/worm-rim.res")]
const BOSS_RIMS := [preload("res://assets/north_macedonia/bosses/warden-rim.res"),preload("res://assets/north_macedonia/bosses/oracle-rim.res"),preload("res://assets/north_macedonia/bosses/devourer-rim.res"),preload("res://assets/north_macedonia/bosses/sovereign-rim.res")]
# Exact measured legacy envelopes, including decorative appendages. Hitboxes live elsewhere.
const ENEMY_BOUNDS := [Rect2(-50.225,-28,100.45,85.646),Rect2(-46.125,-38.25,92.25,77.90),Rect2(-33.825,-33.125,67.65,89.4821),Rect2(-29.725,-39.275,59.45,86.10001)]
const BOSS_BOUNDS := [Rect2(-92,-78,184,156),Rect2(-101,-101,202,202),Rect2(-80.19775,-105,160.3955,210),Rect2(-155,-130,310,260)]
static var puff: GradientTexture2D
static var preview_time := NAN
static var hp_cache: Dictionary = {}
# Art-local anchors; normalized to painted terrain and scrolled with that terrain.
static func prepare() -> void:
	if puff != null: return
	var gradient := Gradient.new()
	gradient.offsets = PackedFloat32Array([0,.32,1])
	gradient.colors = PackedColorArray([Color.WHITE,Color(1,1,1,.4),Color(1,1,1,0)])
	puff = GradientTexture2D.new()
	puff.gradient = gradient
	puff.width = 64
	puff.height = 64
	puff.fill = GradientTexture2D.FILL_RADIAL
	puff.fill_from = Vector2(.5,.5)
	puff.fill_to = Vector2(1,.5)
	for id in range(4):
		for frame in range(32): boss_quads[Vector2i(id,frame)] = make_quad(padded(BOSS_BOUNDS[id],512 if id==3 else 256),Rect2((frame%8)/8.0,int(float(frame)/8.0)/4.0,1.0/8,1.0/4))
	light_quads["unit"] = make_quad(Rect2(-1,-1,2,2))
static func padded(rect: Rect2,tile: float) -> Rect2:
	var inset := rect.size*(8.0/(tile-16))
	return Rect2(rect.position-inset,rect.size+inset*2)
static func atlas(c, texture: Texture2D, rect: Rect2, time: float, tile: int, state: int = 0, tint: Color = Color.WHITE) -> void:
	var cycle := fposmod(time*1.55,TAU)/TAU*32
	var index := int(cycle)
	var blend := cycle-index
	var destination := padded(rect,tile)
	for pass_index in range(2):
		var frame := (index+pass_index)%32
		var source := Rect2((frame%8)*tile,(state*4+int(float(frame)/8.0))*tile,tile,tile)
		var color := tint
		color.a *= 1.0 if pass_index==0 else blend
		c.draw_texture_rect_region(texture,destination,source,color)
static func glow(c, p: Vector2, radius: Vector2, color: Color) -> void:
	prepare()
	c.draw_texture_rect(puff,Rect2(p-radius,radius*2),false,color)
static func enemy(c, e: Dictionary, time: float) -> void:
	prepare()
	var kind := int(e.kind)
	var id := kind-6
	var pos: Vector2 = c.coral_colossus_draw_position(e) if kind==7 else Vector2(e.pos)
	var scale: float = ENEMY_VISUALS.scale_for(kind,kind==7)
	var local_rect: Rect2 = ENEMY_BOUNDS[id]
	var rect := Rect2(pos+local_rect.position*scale,local_rect.size*scale)
	var armor := 0
	if kind==7:
		var fraction := float(e.hp)/maxf(1,float(e.get("visual_armor_max_hp",32)))
		armor = 2 if fraction<=.34 else (1 if fraction<=.67 else 0)
	var tint: Color = SETTINGS.armor_tint if kind==7 else SETTINGS.body_tint
	var clock: float = preview_time if not is_nan(preview_time) else time
	atlas(c,ENEMIES[id],Rect2(rect.position+Vector2(0,2),rect.size),clock*SETTINGS.animation_intensity+pos.x*.003,128,armor,Color(0,0,0,SETTINGS.shadow_strength))
	atlas(c,ENEMIES[id],rect,clock*SETTINGS.animation_intensity+pos.x*.003,128,armor,tint)
	atlas(c,ENEMY_RIMS[id],rect,clock*SETTINGS.animation_intensity+pos.x*.003,128,armor,Color(SETTINGS.rim_color,SETTINGS.rim_intensity))
	var muzzles := [Vector2(0,25)]
	if kind==7: muzzles = [Vector2(-25,25),Vector2(25,25)]
	for muzzle in muzzles:
		glow(c,pos+muzzle*scale,Vector2(3,2)*scale,Color(.17,.73,.87,.40))
	var warning := float(e.get("nm_fire_warning",0))
	if warning>0:
		var power: float = SETTINGS.charge_intensity*(.55+.45*absf(sin(time*12)))
		# Existing emitter origin: no full-body ring or invented projectile origin.
		var muzzle := pos+Vector2(0,25)*scale
		glow(c,muzzle,Vector2(9,7)*scale,Color(.35,.73,.85,.48*power))
		for side in [-1,1]: glow(c,pos+Vector2(side*6,8)*scale,Vector2(4,3)*scale,Color(SETTINGS.eye_color,.65*power))
	if float(e.get("armor_shock",0))>0:
		glow(c,pos,Vector2(28,22)*scale,Color(SETTINGS.damage_color,.17))
static func boss(c,pos: Vector2,id: int,time: float,phase: int) -> void:
	prepare()
	var rect: Rect2 = BOSS_BOUNDS[id]
	var angle: float = [sin(time*.65)*.045,time*.12,sin(time*1.2)*.045,sin(time*.6)*.025][id]
	var rotation := Transform2D(angle,pos)
	var object_id: int = c.get_instance_id()
	var hp: float = float(c.boss.get("hp",1))
	if not hp_cache.has(object_id): hp_cache[object_id] = {"hp":hp,"flash":-100.0}
	if hp < float(hp_cache[object_id].hp): hp_cache[object_id].flash = time
	hp_cache[object_id].hp = hp
	var hit := time-float(hp_cache[object_id].flash)<.13
	# Textured meshes compose with the caller's existing boss transform.
	var frame_time: float = preview_time if not is_nan(preview_time) else time
	var cycle := fposmod(frame_time*1.55*SETTINGS.animation_intensity,TAU)/TAU*32
	var index := int(cycle)
	var box := padded(rect,512 if id==3 else 256)
	for pass_index in range(2):
		var frame := (index+pass_index)%32
		var key := Vector2i(id,frame)
		if not boss_quads.has(key): boss_quads[key] = make_quad(box,Rect2((frame%8)/8.0,int(float(frame)/8.0)/4.0,1.0/8,1.0/4))
		var tint: Color = SETTINGS.body_tint
		if hit: tint = Color(tint.r*1.4,tint.g*1.4,tint.b*1.4,tint.a)
		tint.a *= 1.0 if pass_index==0 else cycle-index
		c.draw_mesh(boss_quads[key],BOSSES[id],Transform2D(angle,pos+Vector2(0,2)),Color(0,0,0,SETTINGS.shadow_strength*tint.a))
		c.draw_mesh(boss_quads[key],BOSSES[id],rotation,tint)
		c.draw_mesh(boss_quads[key],BOSS_RIMS[id],rotation,Color(SETTINGS.rim_color,SETTINGS.rim_intensity*tint.a))
	var charge := float(c.boss_warning_time)>0
	var power: float = SETTINGS.charge_intensity*(.6+.4*absf(sin(time*12))) if charge else .12
	var core: Vector2 = [Vector2(0,0),Vector2(0,10),Vector2(0,39),Vector2(0,0)][id]
	var core_tint := Color(.20,.75,.84,power*.28)
	if phase>=2: core_tint = Color(.83,.45,.21,power*.26)
	# Soft light is bounded to the painted core, never an aura around the boss.
	var quad: ArrayMesh = light_quads.unit
	c.draw_mesh(quad,puff,Transform2D(0,Vector2(17,13),0,rotation*core),core_tint)
	if charge:
		for side in [-1,1]:
			var eye := rotation*(core+Vector2(side*15,-17))
			c.draw_mesh(quad,puff,Transform2D(0,Vector2(5,4),0,eye),Color(SETTINGS.eye_color,power*.8))
static var boss_quads: Dictionary = {}
static var light_quads: Dictionary = {}
static func make_quad(rect: Rect2,uv: Rect2 = Rect2(0,0,1,1)) -> ArrayMesh:
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = PackedVector3Array([Vector3(rect.position.x,rect.position.y,0),Vector3(rect.end.x,rect.position.y,0),Vector3(rect.end.x,rect.end.y,0),Vector3(rect.position.x,rect.end.y,0)])
	arrays[Mesh.ARRAY_TEX_UV] = PackedVector2Array([uv.position,Vector2(uv.end.x,uv.position.y),uv.end,Vector2(uv.position.x,uv.end.y)])
	arrays[Mesh.ARRAY_INDEX] = PackedInt32Array([0,1,2,0,2,3])
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
	return mesh
static func background(c,time: float,id: int,stage: int,opacity: float) -> void:
	prepare()
	id = clampi(id,0,3)
	var scale: float = c.W/900.0
	var period := 1440.0*scale
	var offset := fposmod(time*14.0,period)
	var tint: Color = SETTINGS.terrain_tint
	tint = tint.darkened(float(clampi(stage,1,5)-1)*.012)
	tint.a = opacity
	var fire_sources: Array = SETTINGS.get("fire_sources")
	var water_zones: Array = SETTINGS.get("water_regions")
	var water_holes: Array = SETTINGS.get("water_exclusions")
	for repeat in range(-1,ceili(c.H/period)+1):
		var origin := Vector2(0,offset+repeat*period)
		c.draw_texture_rect(BACKGROUNDS[id],Rect2(origin,Vector2(c.W,period)),false,tint)
		for i in range(fire_sources[id].size()):
			var uv: Vector2 = fire_sources[id][i]
			var pos := origin+uv*Vector2(c.W,period)
			if pos.y < -40 or pos.y > c.H+220: continue
			ruins(c,pos,time,float(id*7+i),scale,opacity)
		if id in [0,3]:
			var zone: Rect2 = water_zones[id]
			for i in range(16):
				var uv := zone.position+Vector2(fposmod(i*.6180339,1),fposmod(i*.381966+time*(.004 if id==0 else .015),1))*zone.size
				var excluded := false
				for hole in water_holes[id]:
					if hole.has_point(uv): excluded = true
				if excluded: continue
				var p := origin+uv*Vector2(c.W,period)
				var intensity: float = (.5+.5*sin(time*.8+i))*SETTINGS.water_motion*opacity
				glow(c,p,Vector2(18,2)*scale,Color(.24,.51,.52,.09*intensity))
	# Independent soft haze/dust layer; no terrain chunks or detached scenery.
	for i in range(3):
		var x := fposmod(float(i)*c.W*.41+time*2*SETTINGS.parallax_intensity,c.W+200)-100
		var y: float = c.H*(.25+float(i)*.3)+sin(time*.045+i)*20
		glow(c,Vector2(x,y),Vector2(220,55)*scale,Color(.38,.37,.31,SETTINGS.fog_intensity*.12*opacity))
	for i in range(int(18*SETTINGS.ash_intensity)):
		var p := Vector2(fposmod(i*137.17+time*(3+i%3),c.W),fposmod(i*241.31+time*(6+i%4),c.H))
		c.draw_circle(p,.65,Color(.51,.46,.35,.14*opacity))
	c.draw_rect(Rect2(0,0,c.W,177),Color(.015,.025,.035,.43*opacity))
static func ruins(c,pos: Vector2,time: float,seed_value: float,scale: float,opacity: float) -> void:
	var flame: float = .82+.12*sin(time*5.3+seed_value)+.06*sin(time*11.1+seed_value)
	glow(c,pos,Vector2(17,12)*scale,Color(1,.39,.10,.38*SETTINGS.fire_intensity*flame*opacity))
	for i in range(4):
		var age := fposmod(time*(.10+fposmod(seed_value*.03,.04))+i*.249+seed_value*.13,1)
		var p := pos+Vector2(age*26+sin(time*.3+seed_value)*6,-age*110)*scale
		var size := Vector2(16+age*45,12+age*34)*scale
		glow(c,p,size,Color(.16,.16,.15,pow(sin(age*PI),2)*.22*SETTINGS.smoke_intensity*opacity))
