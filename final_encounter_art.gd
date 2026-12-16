extends RefCounted
## Entirely original code-native art. No film/anime models, textures or tracing.
const GEOMETRY = preload("res://macedonia_scenery.gd")
static var head_mesh: ArrayMesh
static var fragment_mesh: ArrayMesh

static func prepare() -> void:
	if head_mesh != null: return
	var b := GEOMETRY.Geometry.new()
	b.polygon(PackedVector2Array([Vector2(-650,-300),Vector2(-510,-90),Vector2(-550,80),Vector2(-340,205),Vector2(-140,275),Vector2(0,242),Vector2(140,275),Vector2(340,205),Vector2(550,80),Vector2(510,-90),Vector2(650,-300)]),Color(.045,.12,.19))
	for side in [-1,1]:
		for n in range(4):
			var p := Vector2(side*(105+n*120),-130+n*30)
			b.polygon(PackedVector2Array([p+Vector2(-side*60,-88),p+Vector2(side*95,-45),p+Vector2(side*67,76),p+Vector2(-side*42,122)]),Color(.12+n*.016,.27+n*.008,.32+n*.012))
			b.line(p+Vector2(-side*38,-37),p+Vector2(side*35,48),5,Color(.37,.58,.48))
			b.line(p+Vector2(side*35,48),p+Vector2(side*57,29),3,Color(.18,.75,.77))
		b.polygon(PackedVector2Array([Vector2(side*28,-145),Vector2(side*87,-198),Vector2(side*148,-110),Vector2(side*108,38),Vector2(side*33,89)]),Color(.17,.35,.40))
		b.polygon(PackedVector2Array([Vector2(side*145,86),Vector2(side*310,45),Vector2(side*265,157),Vector2(side*108,223)]),Color(.11,.25,.32))
		for n in range(8):
			var p := Vector2(side*(58+n*24),68+sin(n*.5)*36)
			b.disc(p,4,Color(.20,.76,.78),8)
	b.polygon(PackedVector2Array([Vector2(0,-190),Vector2(-65,-93),Vector2(-38,99),Vector2(0,137),Vector2(38,99),Vector2(65,-93)]),Color(.23,.40,.42))
	b.line(Vector2(0,-145),Vector2(0,64),8,Color(.43,.69,.61))
	b.disc(Vector2(0,192),80,Color(.025,.07,.12),12)
	b.disc(Vector2(0,192),62,Color(.08,.23,.28),12)
	for n in range(8):
		var axis := Vector2.from_angle(n*TAU/8)
		b.polygon(PackedVector2Array([Vector2(0,192)+axis*44+axis.orthogonal()*8,Vector2(0,192)+axis*79,Vector2(0,192)+axis*44-axis.orthogonal()*8]),Color(.53,.61,.50))
	head_mesh = b.mesh()
	var shard := GEOMETRY.Geometry.new()
	shard.polygon(PackedVector2Array([Vector2(-12,-21),Vector2(17,-11),Vector2(7,24),Vector2(-9,11)]),Color(.15,.38,.42))
	shard.line(Vector2(-5,-13),Vector2(4,12),3,Color(.4,.88,.87))
	fragment_mesh = shard.mesh()

static func draw_tentacle(g, enemy: Dictionary) -> void:
	var slot: int = enemy.final_tentacle
	var p: Vector2 = enemy.pos
	var root := Vector2([-85.0,g.W*.29,g.W*.72,g.W+85.0][slot],-110)
	var points := PackedVector2Array()
	for n in range(15):
		var t := n/14.0
		points.append(root.lerp(p,t)+Vector2(sin(t*PI+float(g.finale.motion)*.7+slot)*55*sin(t*PI),0))
	g.draw_polyline(points,Color(.025,.07,.12),85,true)
	g.draw_polyline(points,Color(.10,.25,.33),69,true)
	g.draw_polyline(points,Color(.18,.38,.43),40,true)
	for n in range(2,14,2):
		var at: Vector2 = points[n]
		g.draw_arc(at,28,.2,PI-.2,12,Color(.48,.58,.44),7,true)
		g.draw_circle(at+Vector2(18,-9),4,Color(.23,.81,.79))
	var health: float = enemy.hp/150.0
	g.draw_circle(p,36,Color(.025,.09,.14))
	g.draw_circle(p,29,Color(.30,.74,.73).lerp(Color(.92,.45,.28),1-health))
	g.draw_circle(p,15,Color(.72,.98,.92))
	g.draw_arc(p,43,-PI/2,-PI/2+TAU*health,28,Color(.71,.84,.61),4,true)

static func draw_head(g) -> void:
	var f: Dictionary = g.finale
	if f.leviathan_destroyed: return
	var slide := smoothstep(0,1,clampf(float(f.elapsed)/4.0,0,1)) if f.phase == "reveal" else 1.0
	var p := Vector2(g.W*.5+sin(float(f.motion)*.36)*g.W*.035,lerpf(-560,g.H*.18,slide)+sin(float(f.motion)*.9)*5)
	var factor: float = g.W/900.0
	g.draw_set_transform(p,0,Vector2.ONE*factor)
	g.draw_mesh(head_mesh,null)
	for side in [-1,1]:
		for eye in range(3):
			var at := Vector2(side*(78+eye*70),-12-eye*23)
			var pulse := .65+.25*sin(float(f.motion)*1.1+eye)
			g.draw_circle(at,17+eye*3,Color(.18,.87,.93,.13*pulse))
			g.draw_line(at-Vector2(14+eye*3,0),at+Vector2(14+eye*3,0),Color(.50,.95,.85),7,true)
			g.draw_circle(at,4,Color(.02,.10,.14))
	g.draw_circle(Vector2(0,192),36,Color(.15,.85,.86,.45+.1*sin(float(f.motion)*2)))
	if f.phase == "battle" and f.shield > 0:
		g.draw_arc(Vector2(0,192),97,0,TAU,48,Color(.5,.86,1,.65),4,true)
	g.draw_set_transform(Vector2.ZERO)

static func draw_beam(g, sacrifice: bool = false) -> void:
	var f: Dictionary = g.finale
	var begin := Vector2(g.player_x,float(f.ship_y)-34)
	var finish := Vector2(g.player_x,g.FINALE.core(g).y)
	var charge := clampf(float(f.elapsed)/2.5,0,1) if sacrifice else 1.0
	var width := (68.0 if sacrifice else 56.0)*maxf(.18,charge)
	var flicker := sin(float(f.motion)*32)*3
	g.draw_line(begin,finish,Color(.8,.63,.3,.12),width*1.7+flicker,true)
	g.draw_line(begin,finish,Color(1,.78,.37,.4),width+flicker,true)
	g.draw_line(begin,finish,Color(1,.94,.72,.88),width*.63,true)
	g.draw_line(begin,finish,Color(1,1,.98),width*.25,true)
	for n in range(6):
		var t := fposmod(float(f.motion)*2.5+n/6.0,1)
		var p := begin.lerp(finish,t)
		g.draw_arc(p,15+width*.35,0,PI,16,Color(1,.88,.5,.28),3,true)
	g.draw_circle(begin,24+flicker,Color(1,.9,.55,.32))
	if not sacrifice and f.beam_connected: g.draw_circle(finish,29+flicker,Color(1,1,.86,.55))

static func wrapped(g, text_value: String) -> Array:
	var result: Array = []
	var line := ""
	for word in text_value.split(" "):
		var candidate: String = (line+" "+word).strip_edges()
		if g.font.get_string_size(candidate,HORIZONTAL_ALIGNMENT_LEFT,-1,19).x > 416 and not line.is_empty():
			result.append(line)
			line = word
		else: line = candidate
	if not line.is_empty(): result.append(line)
	return result

static func dialogue(g) -> void:
	var f: Dictionary = g.finale
	var lines: Array = g.FINALE.radio_lines(g)
	var speaker := "HQ SCIENTIST" if f.phase == "hq" else (("HQ PILOT" if f.line == 0 else "CAPTAIN") if f.phase == "delivery" else ("CAPTAIN" if f.line == 0 else "CREW"))
	# Shared bubble and ship anchor; split the first long HQ line into two
	# readable pages without changing its words or adding story dialogue.
	var words := wrapped(g,lines[int(f.line)])
	if words.size() <= 3: g.draw_chat_bubble(speaker,words,speaker == "CAPTAIN")
	else:
		var w := 460.0
		var x := clampf(g.player_x-w*.5,14,g.W-w-14)
		var height := 72+words.size()*25
		var y: float = maxf(g.H*.46,float(f.ship_y)-height-70)
		g.draw_rect(Rect2(x,y,w,height),Color(.05,.16,.27,.97))
		g.draw_rect(Rect2(x,y,w,4),Color(.38,.85,1))
		g.text_at(speaker+":",x+18,y+28,20,Color(.46,.9,1))
		for i in range(words.size()): g.text_at(words[i],x+18,y+59+i*25,19)

static func draw(g) -> bool:
	if not g.FINALE.active(g) or g.state in ["gameover","main_menu","menu_highscores"] or not (g.state == "playing" or g.state.begins_with("final_")): return false
	prepare()
	var f: Dictionary = g.finale
	g.draw_rect(Rect2(0,0,g.W,g.H),Color(.012,.045,.09))
	if f.phase != "ending":
		g.SR_SCENERY.draw(g)
		g.CITY_DAMAGE.draw(g,"BELGRADE",g.scenery_time)
		g.draw_rect(Rect2(0,177,g.W,g.H-177),Color(.015,.045,.085,.35))
	if f.phase in ["siege","hq"]:
		for enemy in g.enemies:
			if enemy.kind == 14: draw_tentacle(g,enemy)
		if f.phase == "hq" and f.elapsed < 1.8:
			for original in f.get("retracting",[]):
				var enemy: Dictionary = original.duplicate()
				enemy.pos = Vector2(original.pos).lerp(Vector2(original.start)-Vector2(0,250),smoothstep(0,1,float(f.elapsed)/1.8))
				draw_tentacle(g,enemy)
	else: draw_head(g)
	for enemy in g.enemies:
		if enemy.kind != 14: g.SR_ART.draw_enemy(g,enemy)
	for bullet in g.player_bullets:
		if bullet.get("arc_pulse",false): continue
		if bullet.get("tesla",false) or bullet.get("prism",false): g.MACEDONIA.draw_weapon(g,bullet)
		else:
			var p: Vector2 = bullet.pos
			g.draw_line(p+Vector2(0,18),p-Vector2(0,12),Color(.5,.86,1) if bullet.get("plasma",false) else bullet.get("color",Color(1,.9,.3)),6,true)
	for drop in g.drops:
		var pos: Vector2 = drop.pos
		var kind: String = drop.get("kind","scrap")
		if kind in ["single_shot","double_shot","triple_shot"]:
			g.draw_weapon_pickup_ship(pos,1 if kind == "single_shot" else (2 if kind == "double_shot" else 3),Color(.45,.75,.95))
		else:
			g.draw_circle(pos,10,Color(.9,.72,.32) if kind == "scrap" else Color(.56,.85,.94))
			if kind == "multiplier": g.text_at("x%d" % int(drop.factor),pos.x-12,pos.y+5,16)
	g.draw_enemy_destructions()
	g.draw_armor_fragments()
	g.draw_coral_armor_feedback()
	for effect in g.arc_lightning_effects:
		g.draw_arc_zap(effect.from,effect.to,clampf(float(effect.time)/g.ARC_PULSE_SECONDS,0,1),float(effect.get("seed",0)),bool(effect.get("brimstone",false)))
	if float(f.beam_time) > 0: draw_beam(g)
	if f.phase in ["charge","ram"]: draw_beam(g,true)
	for impact in g.brimstone_impacts: g.BRIMSTONE.draw_impact(g,impact.pos,float(impact.time))
	for effect in g.explosions:
		var alpha := clampf(float(effect.time)/.3,0,1)
		var radius := 8+(1-alpha)*35
		var tint := Color(1,.9,.55,alpha) if effect.get("final_beam",false) else Color(.35,1,.7,alpha)
		g.draw_arc(effect.pos,radius,0,TAU,24,tint,3,true)
		g.draw_circle(effect.pos,8*alpha,Color(1,1,.94,alpha))
	# Hostile shots remain visible above the white/gold beam's light.
	for bullet in g.radial_bullets: g.draw_mesh(g.BOSS_PROJECTILE_VISUALS.mesh_for(bullet.get("color",Color(.3,.8,1))),null,Transform2D(0,bullet.pos))
	if not f.ship_destroyed:
		g.draw_player_ship_25d(Vector2(g.player_x,float(f.ship_y)),2.7 if f.phase == "ram" else (1.8 if f.phase == "charge" else 1.0))
		if g.ability_time > 0: g.draw_arc(Vector2(g.player_x,float(f.ship_y)),43,0,TAU,40,Color(.4,.95,1),5,true)
	for pos in f.salvo:
		g.draw_line(pos,Vector2(pos.x,g.H-90),Color(.35,.88,1,.18),2,true)
	if f.phase != "ending":
		g.draw_rect(Rect2(0,0,g.W,177),Color(.012,.025,.065,.72))
		g.draw_combat_status_hud()
		var title := "TENTACLE SIEGE  %03d / 600" % ceili(f.siege_seconds) if f.phase == "siege" else ("GIANT HEAD  %03d / 300" % ceili(f.head_seconds) if f.phase == "head" else "THE FINAL SACRIFICE")
		g.text_at(title,20,157,17,Color(.73,.93,.92))
	if f.phase == "battle":
		var x: float = g.W*.43
		var w: float = g.W*.52
		for bar in range(2):
			var value: float = f.shield if bar == 0 else f.health
			g.draw_rect(Rect2(x,90+bar*29,w,18),Color(.04,.10,.15,.95))
			g.draw_rect(Rect2(x,90+bar*29,w*value/1000,18),Color(.38,.78,.95) if bar == 0 else Color(.92,.36,.30))
			g.text_at(("SHIELD " if bar == 0 else "HEALTH ")+"%d / 1000" % int(value),x+8,104+bar*29,14)
		g.text_at("THREE-ORB ENERGY  |  HOLD FIRE  |  UNLIMITED",g.W*.5-250,g.H-75,17,Color(1,.87,.54))
	if f.phase in ["hq","delivery","charge"]: dialogue(g)
	if f.phase == "impact":
		var age: float = f.elapsed
		var at: Vector2 = g.FINALE.core(g)
		for n in range(20):
			var axis := Vector2.from_angle(n*TAU/20)
			g.draw_mesh(fragment_mesh,null,Transform2D(age*(2+n%3),at+axis*(30+age*(90+n%4*28))))
		for ring in range(3): g.draw_arc(at,40+age*(140+ring*42),0,TAU,64,Color(1,.85,.49,maxf(0,.85-age*.20)),8-ring*2,true)
		g.draw_rect(Rect2(0,0,g.W,g.H),Color(1,.97,.85,maxf(0,1-age/.8)))
	elif f.phase == "fade": g.draw_rect(Rect2(0,0,g.W,g.H),Color(0,0,0,clampf(float(f.elapsed)/2.5,0,1)))
	elif f.phase == "ending":
		g.draw_rect(Rect2(0,0,g.W,g.H),Color(.003,.007,.014))
		var alpha := clampf(float(f.elapsed)/2.0,0,1)
		for n in range(3):
			var line: String = g.FINALE.EPILOGUE[n]
			var width: float = g.font.get_string_size(line,HORIZONTAL_ALIGNMENT_LEFT,-1,21).x
			g.text_at(line,(g.W-width)*.5,g.H*.36+n*43,21,Color(.85,.88,.91,alpha))
		if f.elapsed >= 12:
			g.text_at("THE END",g.W*.5-96,g.H*.58,40,Color(1,.88,.61))
			g.text_at("ADRIATIC UPRISING",g.W*.5-154,g.H*.64,27,Color(.64,.79,.84))
			g.text_at("M / ENTER - MAIN MENU     H - HIGH SCORES",g.W*.5-267,g.H*.86,19)
			if g.awaiting_score_name: g.text_at("ENTER YOUR NAME",g.W*.5-105,g.H*.74,19)
		if g.victory_show_scores: g.draw_leaderboard()
	if g.debug_weapon_menu: g.draw_debug_weapon_menu()
	g.draw_ship_status_hud()
	g.draw_game_pause_overlay()
	return true

static func memorial_music() -> AudioStreamWAV:
	var rate := 22050
	var seconds := 24
	var bytes := PackedByteArray()
	bytes.resize(rate*seconds*2)
	var notes := [60,67,63,62,58,65,60,55]
	for frame in range(rate*seconds):
		var t := frame/float(rate)
		var local := fposmod(t,3.0)
		var frequency := 440.0*pow(2,(notes[int(t/3)]-69)/12.0)
		var envelope := (1-exp(-local*8))*exp(-local*1.1)
		var sample := (sin(TAU*frequency*t)+.22*sin(TAU*frequency*2*t))*.15*envelope
		sample += sin(TAU*frequency*.5*t)*.04*sin(PI*local/3)
		bytes.encode_s16(frame*2,int(clampf(sample,-1,1)*32767))
	var result := AudioStreamWAV.new()
	result.format = AudioStreamWAV.FORMAT_16_BITS
	result.mix_rate = rate
	result.data = bytes
	result.loop_mode = AudioStreamWAV.LOOP_FORWARD
	result.loop_end = rate*seconds
	return result
