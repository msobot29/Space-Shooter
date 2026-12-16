extends RefCounted
## One final visual path for normal arrival, combat, F2, trial and return.
const TERRAIN=preload("res://assets/podgorica/podgorica.res")
const WATER=preload("res://assets/podgorica/river-mask.res")
const SETTINGS=preload("res://assets/podgorica/visual-settings.tres")
const BOSNIA=preload("res://bosnia_art.gd")
const CACHED=preload("res://cached_combat_art.gd")
const SIZES=preload("res://enemy_visual_config.gd")
const LAYOUT=preload("res://assets/podgorica/creature_layouts.gd")
const CREATURES:={0:preload("res://assets/podgorica/jelly-atlas.res"),1:preload("res://assets/podgorica/crab-atlas.res"),2:preload("res://assets/podgorica/eel-atlas.res")}
const ASSET_ID := "PODGORICA_FINAL_V1"
const ENEMY_SOURCES := {0:"assets/minibosses/rijeka-sprite.res -> podgorica/jelly-atlas.res",1:"assets/minibosses/split-sprite.res -> podgorica/crab-atlas.res",2:"assets/minibosses/osijek-sprite.res -> podgorica/eel-atlas.res",3:"assets/bosnia/enemy-atlas.res / lancer",4:"assets/bosnia/enemy-atlas.res / coral colossus",5:"assets/bosnia/enemy-atlas.res / siren"}
static var puff: GradientTexture2D
static var water_pixels: Image
static func prepare() -> void:
	if puff!=null: return
	var gradient:=Gradient.new()
	gradient.colors=PackedColorArray([Color.WHITE,Color(1,1,1,.4),Color(1,1,1,0)])
	gradient.offsets=PackedFloat32Array([0,.35,1])
	puff=GradientTexture2D.new()
	puff.gradient=gradient
	puff.width=64
	puff.height=64
	puff.fill=GradientTexture2D.FILL_RADIAL
	puff.fill_from=Vector2(.5,.5)
	puff.fill_to=Vector2(1,.5)
	water_pixels=WATER.get_image()
static func research(c) -> float:
	return c.brimstone_development_progress() if c.level==51 else 0.0
static func siege_stage(progress: float) -> int:
	return mini(3,int(clampf(progress,0,1)*4))
static func glow(c,pos: Vector2,radius: Vector2,color: Color) -> void:
	c.draw_texture_rect(puff,Rect2(pos-radius,radius*2),false,color)
static func background(c,elapsed: float,opacity: float=1.0) -> void:
	prepare()
	var progress:=research(c)
	var scale: float=c.W/1024.0
	var period:=1536.0*scale
	var offset:=fposmod(elapsed*18.0,period)
	var tint: Color=SETTINGS.dusk_tint.lerp(SETTINGS.siege_tint,pow(progress,1.65)*SETTINGS.siege_grading)
	tint.a=opacity
	var anchors: PackedVector2Array=SETTINGS.get("fire_anchors")
	var thresholds: PackedFloat32Array=SETTINGS.get("fire_thresholds")
	for repeat in range(-1,ceili(c.H/period)+1):
		var origin:=Vector2(0,offset+repeat*period)
		c.draw_texture_rect(TERRAIN,Rect2(origin,Vector2(c.W,period)),false,tint)
		for i in range(anchors.size()):
			var threshold: float=thresholds[mini(i,thresholds.size()-1)]
			var active:=1.0 if i<2 else smoothstep(threshold,threshold+.12,progress)
			if active<=0: continue
			var p:=origin+anchors[i]*Vector2(c.W,period)
			if p.y< -40 or p.y>c.H+220: continue
			burn(c,p,elapsed,float(i),scale,progress,active*opacity)
		for i in range(22):
			var uv:=Vector2(.26+fposmod(i*.6180339,1)*.42,fposmod(i*.381966+elapsed*.012,1))
			var sample:=Vector2i(int(uv.x*127),int(uv.y*191))
			if water_pixels.get_pixelv(sample).a<.5: continue
			var p:=origin+uv*Vector2(c.W,period)
			var amount: float=(.5+.5*sin(elapsed*.8+i))*SETTINGS.current_intensity*opacity
			glow(c,p,Vector2(24,2.3)*scale,Color(.22,.53,.58,.12*amount))
	# Haze is behind actors/projectiles and capped to protect dodge readability.
	for i in range(3):
		var p:=Vector2(fposmod(i*c.W*.43+elapsed*2,c.W+180)-90,c.H*(.25+i*.26)+sin(elapsed*.06+i)*18)
		glow(c,p,Vector2(240,65)*scale,Color(.36+.08*progress,.29,.22,(.025+.065*progress)*SETTINGS.haze_intensity*opacity))
	for i in range(int((6+12*progress)*SETTINGS.ash_intensity)):
		var p:=Vector2(fposmod(i*173.17+elapsed*(3+i%3),c.W),fposmod(i*239.31+elapsed*(7+i%5),c.H))
		c.draw_circle(p,.6,Color(.54,.47,.36,.17*opacity))
	c.draw_rect(Rect2(0,0,c.W,c.H),Color(.025,.035,.055,.10*opacity))
	c.draw_rect(Rect2(0,0,c.W,177),Color(.012,.025,.035,.48*opacity))
static func burn(c,p: Vector2,time: float,seed_value: float,scale: float,progress: float,opacity: float) -> void:
	var flicker:=.82+.12*sin(time*5.3+seed_value)+.06*sin(time*11.1+seed_value*1.3)
	var heat: float=(.30+.70*progress)*SETTINGS.fire_intensity*opacity
	glow(c,p,Vector2(20,16)*scale,Color(1,.37,.08,.48*heat*flicker))
	glow(c,p,Vector2(53,38)*scale,Color(.95,.32,.06,.10*heat))
	for i in range(4):
		var age:=fposmod(time*(.10+seed_value*.004)+i*.247+seed_value*.19,1)
		var drift:=Vector2(age*(20+progress*15)+sin(time*.4+seed_value)*5,-age*(95+progress*35))*scale
		var size:=Vector2(18+age*38,13+age*32)*scale
		var density: float=(.11+.17*progress)*SETTINGS.smoke_intensity*pow(sin(age*PI),2)*opacity
		glow(c,p+drift,size,Color(.13,.14,.15,density))
	if progress>=.5:
		for i in range(2):
			var age:=fposmod(time*.3+seed_value*.17+i*.43,1)
			var q:=p+Vector2(age*15,-age*54)*scale
			c.draw_circle(q,.8*scale,Color(1,.43,.12,sin(age*PI)*.5*SETTINGS.ember_intensity*opacity))
static func enemy(c,e: Dictionary,time: float) -> void:
	var kind:=int(e.kind)
	var size: float=SIZES.scale_for(kind,kind==1)
	var p: Vector2=c.coral_colossus_draw_position(e) if kind in [1,4] else Vector2(e.pos)
	match kind:
		0,1,2: creature(c,e,p,size,time)
		3,5: BOSNIA.enemy(c,p,kind,time,size)
		4: BOSNIA.enemy(c,p,4,time,size,int(e.get("armor_left",3)))
static func creature(c,e: Dictionary,p: Vector2,size: float,time: float) -> void:
	var kind:=int(e.kind)
	var id: String=["jelly","crab","eel"][kind]
	var old: Rect2=LAYOUT.BOUNDS[id]
	var pad:=old.size*(8.0/112.0)
	var dest:=Rect2(p+(old.position-pad)*size,(old.size+pad*2)*size)
	var phase:=fposmod(time*float([3.5,4.8,7.5][kind])+p.x*.012,TAU)/TAU*16
	var frame:=int(phase)
	var state:=0
	if kind==1:
		var maximum:=maxf(1,float(e.get("visual_armor_max_hp",e.hp)))
		state=clampi(9-ceili(float(e.hp)/maximum*9),0,8)
	for pass_index in range(2):
		var index: int=(frame+pass_index)%16
		var source:=Rect2((index%8)*128,(state*2+int(float(index)/8))*128,128,128)
		c.draw_texture_rect_region(CREATURES[kind],dest,source,Color(1,1,1,1.0 if pass_index==0 else phase-frame))
	if kind==1 and state>=6: c.draw_reactive_armor_core(p,Vector2(-5,6),size)
