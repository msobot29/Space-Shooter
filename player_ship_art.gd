extends RefCounted
## One shared visual model for gameplay, maps, HQ, travel and Level 100.
## Fixed authored envelope and presentation cache; never writes gameplay state.
const SETTINGS=preload("res://assets/player_ship/visual-settings.tres")
const HULL=preload("res://assets/player_ship/command.res")
const RED=preload("res://assets/player_ship/red-panels.res")
const GLASS=preload("res://assets/player_ship/bridge-light.res")
const HULL_GAME=preload("res://assets/player_ship/command-game.res")
const RED_GAME=preload("res://assets/player_ship/red-panels-game.res")
const GLASS_GAME=preload("res://assets/player_ship/bridge-light-game.res")
const ICON=preload("res://assets/player_ship/icon.res")
const ENVELOPE:=Rect2(-36,-34,72,59)
const LENGTH_METERS:=27.0
const CREW := [
	{"role":"Croatian officer","country":"Croatia","position":Vector2(-5.6,-15.4)},
	{"role":"Captain","country":"Serbia","position":Vector2(0,-15.4)},
	{"role":"Bosnian officer","country":"Bosnia and Herzegovina","position":Vector2(5.4,-15.4)},
	{"role":"Montenegrin officer","country":"Montenegro","position":Vector2(-5.6,-11.4)},
	{"role":"Macedonian officer","country":"North Macedonia","position":Vector2(0,-11.4)},
	{"role":"Serbian officer","country":"Serbia","position":Vector2(5.4,-11.4)}]
static var preview_time:=NAN
static var preview_bank:=NAN
static var states: Dictionary={}
static var hull_mesh: ArrayMesh
static var unit_mesh: ArrayMesh
static var disc_mesh: ArrayMesh
static var puff: GradientTexture2D

static func quad(rect: Rect2) -> ArrayMesh:
	var arrays:=[]
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX]=PackedVector3Array([Vector3(rect.position.x,rect.position.y,0),Vector3(rect.end.x,rect.position.y,0),Vector3(rect.end.x,rect.end.y,0),Vector3(rect.position.x,rect.end.y,0)])
	arrays[Mesh.ARRAY_TEX_UV]=PackedVector2Array([Vector2(0,0),Vector2(1,0),Vector2(1,1),Vector2(0,1)])
	arrays[Mesh.ARRAY_INDEX]=PackedInt32Array([0,1,2,0,2,3])
	var mesh:=ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
	return mesh

static func prepare() -> void:
	if hull_mesh!=null: return
	hull_mesh=quad(ENVELOPE)
	unit_mesh=quad(Rect2(-.5,-.5,1,1))
	var arrays:=[]
	arrays.resize(Mesh.ARRAY_MAX)
	var vertices:=PackedVector3Array()
	for n in range(16):
		vertices.append(Vector3.ZERO)
		var a:=Vector2.from_angle(n*TAU/16)
		var b:=Vector2.from_angle((n+1)*TAU/16)
		vertices.append(Vector3(a.x,a.y,0))
		vertices.append(Vector3(b.x,b.y,0))
	arrays[Mesh.ARRAY_VERTEX]=vertices
	disc_mesh=ArrayMesh.new()
	disc_mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
	var gradient:=Gradient.new()
	gradient.offsets=PackedFloat32Array([0,.3,1])
	gradient.colors=PackedColorArray([Color.WHITE,Color(1,1,1,.65),Color(1,1,1,0)])
	puff=GradientTexture2D.new()
	puff.width=64
	puff.height=64
	puff.gradient=gradient
	puff.fill=GradientTexture2D.FILL_RADIAL
	puff.fill_from=Vector2(.5,.5)
	puff.fill_to=Vector2(1,.5)

static func fitted_transform(pos: Vector2, bank: float, scale_factor: float = 1.0, heading: float = 0.0) -> Transform2D:
	var rotated_size:=Vector2(absf(cos(bank))*72+absf(sin(bank))*59,absf(sin(bank))*72+absf(cos(bank))*59)
	var fit:=minf(72/rotated_size.x,59/rotated_size.y)
	# The envelope is offset in Y. Rotate around its center, then fit it back.
	var center:=ENVELOPE.get_center()
	var transform:=Transform2D(heading+bank,Vector2.ONE*scale_factor*fit,0,pos)
	transform.origin+=center.rotated(heading)*scale_factor-transform.basis_xform(center)
	return transform

static func disc(g, t: Transform2D, at: Vector2, radius: float, color: Color) -> void:
	g.draw_mesh(disc_mesh,null,t*Transform2D(0,Vector2.ONE*radius,0,at),color)

static func glow(g, t: Transform2D, at: Vector2, size: Vector2, color: Color) -> void:
	g.draw_mesh(unit_mesh,puff,t*Transform2D(0,size,0,at),color)

static func line(g, t: Transform2D, a: Vector2, b: Vector2, width: float, color: Color) -> void:
	g.draw_line(t*a,t*b,color,maxf(.35,width*t.x.length()),true)

static func crew(g, t: Transform2D, elapsed: float, opacity: float) -> void:
	var crew_positions: PackedVector2Array = SETTINGS.get("crew_positions")
	for i in range(CREW.size()):
		var base: Vector2=crew_positions[i] if i<crew_positions.size() else CREW[i].position
		base.x+=sin(elapsed*.7+i*1.2)*.12*SETTINGS.crew_motion
		var reach:=sin(elapsed*.9+i*.8)*.18*SETTINGS.crew_motion
		var body:=Color(SETTINGS.crew_color,opacity)
		disc(g,t,base+Vector2(0,.55),.90,body)
		line(g,t,base+Vector2(-.75,.4),base+Vector2(.75,.4),.5,Color(.50,.17,.18,opacity) if i==1 else Color(.15,.27,.32,opacity))
		disc(g,t,base+Vector2(0,-.45),.52,Color(SETTINGS.crew_head_color,opacity))
		for side in [-1,1]:
			line(g,t,base+Vector2(side*.65,.35),base+Vector2(side*.95,-.55+reach),.4,body)

static func visual_state(g, elapsed: float) -> Dictionary:
	var id: int=g.get_instance_id()
	if not states.has(id): states[id]={"time":elapsed,"x":g.player_x,"bank":0.0,"clock":g.fire_clock,"recoil":0.0}
	var state: Dictionary=states[id]
	var dt:=clampf(elapsed-float(state.time),0,.1)
	if dt>0:
		var velocity: float=(g.player_x-float(state.x))/dt
		var target:=clampf(velocity/400,-1,1)*SETTINGS.banking_angle if g.state=="playing" else 0.0
		state.bank=move_toward(float(state.bank),target,dt*.7)
		state.recoil=maxf(0,float(state.recoil)-dt*7)
		if g.fire_clock>float(state.clock)+.01 and g.state=="playing": state.recoil=1.0
		state.time=elapsed
		state.x=g.player_x
		state.clock=g.fire_clock
	for key in states.keys():
		if not is_instance_id_valid(key): states.erase(key)
	return state

static func draw(g, pos: Vector2, engine_power: float = 1.0, scale_factor: float = 1.0, heading: float = 0.0, opacity: float = 1.0) -> void:
	prepare()
	var elapsed:=Time.get_ticks_msec()/1000.0 if is_nan(preview_time) else preview_time
	var state:=visual_state(g,elapsed)
	var bank: float=float(state.bank) if is_nan(preview_bank) else preview_bank
	var t:=fitted_transform(pos,bank,scale_factor,heading)
	var cfg=SETTINGS
	# Offline-filtered small textures keep subpixel armor lines stable in play;
	# the full-resolution layers remain available for enlarged art previews.
	var hull: Texture2D=HULL if scale_factor>=2 else HULL_GAME
	var panels: Texture2D=RED if scale_factor>=2 else RED_GAME
	var glass: Texture2D=GLASS if scale_factor>=2 else GLASS_GAME
	# Shadow follows the hull's alpha and cannot become a rectangular backdrop.
	g.draw_mesh(hull_mesh,hull,t*Transform2D(0,Vector2.ONE*.94,0,Vector2(0,1)),Color(0,.01,.025,cfg.shadow_strength*opacity))
	if engine_power>0:
		var shift:=sin(elapsed*20)*2
		var tip:=18+(14+shift)*engine_power
		var length: float=maxf(0,tip-21.5)*cfg.exhaust_intensity
		for side in [-1,1]:
			var nozzle:=Vector2(side*18.0,21.5)
			glow(g,t,nozzle+Vector2(0,length*.5),Vector2(8,length),Color(cfg.engine_color,.70*opacity))
			glow(g,t,nozzle+Vector2(0,length*.32),Vector2(3.6,length*.65),Color(.58,.91,1,.85*opacity))
	g.draw_mesh(hull_mesh,hull,t,Color(cfg.hull_tint,opacity))
	g.draw_mesh(hull_mesh,panels,t,Color(cfg.red_panels_tint,opacity))
	crew(g,t,elapsed,opacity)
	g.draw_mesh(hull_mesh,glass,t,Color(cfg.cockpit_color,opacity*cfg.cockpit_illumination*(.82+.18*sin(elapsed*1.5))))
	for side in [-1,1]:
		var recoil: float=float(state.recoil)*.8*cfg.mechanical_motion
		for barrel in [-.8,.8]:
			line(g,t,Vector2(side*26+barrel,-1.5+recoil),Vector2(side*26+barrel,-6.5+recoil),.45,Color(.68,.75,.77,opacity))
		var nav:=Vector2(side*30,-4)
		var blink:=.25+.75*pow(maxf(0,sin(elapsed*2.2+side*.35)),3)
		var color:=Color(.95,.16,.12) if side<0 else Color(.13,.82,.56)
		disc(g,t,nav,.5,Color(color,opacity*cfg.navigation_intensity))
		glow(g,t,nav,Vector2(2.4,2.4),Color(color,opacity*blink*.35*cfg.navigation_intensity))
		var thruster:=Vector2(side*27,12)
		var thrust: float=absf(bank)/maxf(.001,cfg.banking_angle)
		if thrust>.05: glow(g,t,thruster+Vector2(side,0),Vector2(3,1.6),Color(cfg.engine_color,opacity*thrust*.45))
		glow(g,t,Vector2(side*11.5,3.8),Vector2(3.2,3.2),Color(cfg.reactor_color,opacity*.16))
	glow(g,t,Vector2(0,7.5),Vector2(5,7),Color(cfg.reactor_color,opacity*(.14+.04*sin(elapsed*2))))
	if g.brimstone_active and g.brimstone_time>0:
		var charge:=.75+.25*sin(elapsed*11)
		glow(g,t,Vector2(0,-2.5),Vector2(14,6),Color(cfg.brimstone_color,opacity*charge*.65*cfg.brimstone_intensity))
		for side in [-1,1]: line(g,t,Vector2(side*4,-1),Vector2(side*7,14),1,Color(cfg.brimstone_color,opacity*.6*cfg.brimstone_intensity))

static func draw_icon(g, pos: Vector2, scale_factor: float = .333, heading: float = 0.0, opacity: float = 1.0) -> void:
	prepare()
	g.draw_mesh(hull_mesh,ICON,Transform2D(heading,Vector2.ONE*scale_factor,0,pos),Color(SETTINGS.hull_tint,opacity))
