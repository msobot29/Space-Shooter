extends Control
## Self-contained presentation clock. Campaign initialization belongs to the caller.
signal finished(skipped: bool)
const HOLD_SECONDS := 2.0
@export var presentation: Resource = preload("res://assets/cinematic_intro/presentation.tres")
var timeline: Dictionary = {}
var scenes: Array = []
var textures: Array[Texture2D] = []
var audio_cache: Dictionary = {}
var music: Array[AudioStreamPlayer] = []
var ambience: Array[AudioStreamPlayer] = []
var voice: AudioStreamPlayer
var elapsed := 0.0
var total_duration := 120.0
var scene_index := 0
var previous_index := -1
var active_cue := ""
var skip_progress := 0.0
var skip_armed := true
var f_held := false
var finishing := false
var completed := false
var skipped := false
var exit_elapsed := 0.0
var audio_enabled := true
var music_enabled := true
var music_volume := 0.35
var sfx_volume := 0.75
var voice_missing := 0
var font: Font
var bold: Font
var glow: Texture2D
var subtitle_lines: PackedStringArray = []
var subtitle_rect := Rect2()
var skip_rect := Rect2()
var picture_rect := Rect2()
var subtitle_key := ""

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	font = ThemeDB.fallback_font
	bold = SystemFont.new()
	bold.font_names = PackedStringArray(["Segoe UI", "Arial"])
	bold.font_weight = 700
	var gradient := Gradient.new()
	gradient.colors = PackedColorArray([Color(1,1,1,.5),Color(1,1,1,.12),Color(1,1,1,0)])
	gradient.offsets = PackedFloat32Array([0,.3,1])
	var radial := GradientTexture2D.new()
	radial.gradient = gradient
	radial.width = 128
	radial.height = 128
	radial.fill = GradientTexture2D.FILL_RADIAL
	radial.fill_from = Vector2(.5,.5)
	radial.fill_to = Vector2(.5,1)
	glow = radial
	load_timeline()
	for i in range(2):
		var m := AudioStreamPlayer.new()
		var a := AudioStreamPlayer.new()
		add_child(m)
		add_child(a)
		music.append(m)
		ambience.append(a)
	voice = AudioStreamPlayer.new()
	add_child(voice)
	skip_armed = not Input.is_physical_key_pressed(KEY_F) and not Input.is_key_pressed(KEY_F)
	_sync_audio(true)
	queue_redraw()

func load_timeline() -> void:
	timeline = JSON.parse_string(FileAccess.get_file_as_string(presentation.timeline_path))
	scenes = timeline.get("scenes",[]).duplicate(true)
	var start := 0.0
	for scene in scenes:
		scene["start"] = start
		var last_end := -0.2
		for cue in scene.cues:
			cue.at = maxf(float(cue.at),last_end+.2)
			var stream := cached_audio(cue.voice)
			if stream != null:
				cue.end = float(cue.at)+stream.get_length()
			else: voice_missing += 1
			last_end = float(cue.end)
		scene.duration = maxf(float(scene.duration),last_end+.5)
		start += float(scene.duration)
		var texture: Texture2D = load(scene.art) if ResourceLoader.exists(scene.art) else null
		textures.append(texture)
		cached_audio(scene.music)
		cached_audio(scene.ambience)
	total_duration = start

func cached_audio(path: String) -> AudioStream:
	if not audio_cache.has(path):
		audio_cache[path] = load(path) if ResourceLoader.exists(path) else null
	return audio_cache[path]

func handle_input(event: InputEvent) -> void:
	if event is InputEventKey and (event.keycode == KEY_F or event.physical_keycode == KEY_F):
		if event.echo: return
		if not event.pressed:
			skip_armed = true
			f_held = false
			skip_progress = 0
		elif skip_armed: f_held = true
	# All cinematic input is consumed by the host, including Escape.

func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT:
		f_held = false
		skip_progress = 0
		skip_armed = false

func _process(delta: float) -> void:
	advance(delta)

func advance(delta: float) -> void:
	if completed or scenes.is_empty(): return
	var dt := maxf(0,delta)
	if finishing:
		exit_elapsed += dt
		_sync_volumes()
		if exit_elapsed >= presentation.exit_fade_seconds:
			completed = true
			stop_audio()
			finished.emit(skipped)
		queue_redraw()
		return
	if f_held and skip_armed:
		skip_progress = minf(HOLD_SECONDS,skip_progress+dt)
		if skip_progress >= HOLD_SECONDS:
			finish(true)
			return
	else: skip_progress = 0
	elapsed = minf(total_duration,elapsed+dt)
	if elapsed >= total_duration:
		finish(false)
		return
	_sync_audio()
	queue_redraw()

func finish(was_skipped: bool) -> void:
	if finishing or completed: return
	finishing = true
	skipped = was_skipped
	exit_elapsed = 0
	f_held = false
	queue_redraw()

func seek(seconds: float) -> void:
	# Useful to art directors and QA; never touches campaign progression.
	elapsed = clampf(seconds,0,total_duration-.001)
	active_cue = ""
	_sync_audio(true)
	queue_redraw()

func index_at(seconds: float) -> int:
	for i in range(scenes.size()-1,-1,-1):
		if seconds >= float(scenes[i].start): return i
	return 0

func cue_at(index: int, seconds: float) -> Dictionary:
	var local := seconds-float(scenes[index].start)
	for cue in scenes[index].cues:
		if local >= float(cue.at) and local < float(cue.end): return cue
	return {}

func _sync_audio(force: bool = false) -> void:
	var next := index_at(elapsed)
	if next != scene_index or force:
		previous_index = scene_index if next != scene_index else -1
		scene_index = next
		var slot := scene_index%2
		for pair in [[music,scenes[next].music],[ambience,scenes[next].ambience]]:
			var player: AudioStreamPlayer = pair[0][slot]
			player.stop()
			player.stream = cached_audio(pair[1])
			if player.stream != null and audio_enabled:
				player.play(maxf(0,elapsed-float(scenes[next].start)))
	var cue := cue_at(scene_index,elapsed)
	var id := String(cue.get("id",""))
	if id != active_cue:
		active_cue = id
		voice.stop()
		voice.stream = cached_audio(cue.voice) if not cue.is_empty() else null
		if voice.stream != null and audio_enabled:
			voice.play(maxf(0,elapsed-float(scenes[scene_index].start)-float(cue.at)))
	_sync_volumes()

func transition_alpha() -> float:
	if scene_index == 0: return 1
	return smoothstep(0,presentation.crossfade_seconds,elapsed-float(scenes[scene_index].start))

func _sync_volumes() -> void:
	var fade := 1.0-smoothstep(0,presentation.exit_fade_seconds,exit_elapsed) if finishing else 1.0
	var blend := transition_alpha()
	var duck: float = presentation.narration_duck_db if voice != null and voice.playing else 0.0
	for i in range(2):
		var weight := 1.0
		if i == scene_index%2: weight = blend
		elif previous_index >= 0 and i == previous_index%2: weight = 1.0-blend
		else: weight = 0
		music[i].volume_db = _db(music_volume*fade*weight if music_enabled and audio_enabled else 0.0)+presentation.music_db+duck
		ambience[i].volume_db = _db(sfx_volume*fade*weight if audio_enabled else 0.0)+presentation.ambience_db+duck*.55
		if (i != scene_index%2 and weight <= .0001) or not audio_enabled:
			music[i].stop()
			ambience[i].stop()
	voice.volume_db = _db(sfx_volume*fade if audio_enabled else 0.0)+presentation.narration_db

func _db(linear: float) -> float:
	return -80.0 if linear <= .0001 else linear_to_db(linear)

func stop_audio() -> void:
	for player in music+ambience:
		player.stop()
		player.stream = null
	if voice != null:
		voice.stop()
		voice.stream = null

func _exit_tree() -> void:
	stop_audio()

func _draw() -> void:
	if scenes.is_empty(): return
	var field := get_viewport_rect().size
	draw_rect(Rect2(Vector2.ZERO,field),Color(.008,.014,.022))
	# Preserve every illustration's complete composition on portrait and wide screens.
	var frame_height := minf(field.y*.76,field.x*9.0/16.0)
	picture_rect = Rect2(0,(field.y-frame_height)*.45,field.x,frame_height)
	var alpha := transition_alpha()
	if scene_index > 0 and alpha < 1:
		paint_scene(scene_index-1,1.0,picture_rect)
	paint_scene(scene_index,alpha,picture_rect)
	var local := elapsed-float(scenes[scene_index].start)
	var title_alpha := minf(smoothstep(.3,1.4,local),1-smoothstep(4,5.5,local))
	var header_y := maxf(24,picture_rect.position.y-34)
	centered(scenes[scene_index].title,Rect2(25,header_y,field.x-50,32),20,Color(.79,.84,.84,title_alpha))
	if scene_index == scenes.size()-1:
		var black_alpha := smoothstep(13.8,15.2,local)
		var title_alpha_end := smoothstep(14.9,16.1,local)
		draw_rect(Rect2(Vector2.ZERO,field),Color(0,0,0,black_alpha))
		centered(timeline.title,Rect2(25,field.y*.43,field.x-50,64),mini(54,int(field.x*.065)),Color(.92,.96,.97,title_alpha_end))
		centered(timeline.tagline,Rect2(30,field.y*.43+70,field.x-60,44),mini(22,int(field.x*.026)),Color(.65,.78,.82,title_alpha_end))
	draw_subtitle(field)
	if finishing:
		draw_rect(Rect2(Vector2.ZERO,field),Color(0,0,0,smoothstep(0,presentation.exit_fade_seconds,exit_elapsed)))
	# Persistent until completion, including transitions and the exit fade.
	draw_skip(field)

func paint_scene(index: int, alpha: float, frame: Rect2) -> void:
	var texture: Texture2D = textures[index]
	if texture == null: return
	var local := clampf((elapsed-float(scenes[index].start))/float(scenes[index].duration),0,1)
	var zoom: float = 1.0+presentation.camera_zoom*smoothstep(0,1,local)
	var pan: Vector2 = Vector2(scenes[index].pan[0],scenes[index].pan[1])*frame.size*(local-.5)*presentation.animation_intensity
	# Region cropping keeps zoom/pan inside the frame, no seams or UI bleed.
	var source_size := texture.get_size()/zoom
	var source := Rect2((texture.get_size()-source_size)*.5-pan/frame.size*source_size,source_size)
	var tint: Color = presentation.color_grade
	tint.a = alpha
	draw_texture_rect_region(texture,frame,source,tint)
	var source_normalized := Rect2(source.position/texture.get_size(),source.size/texture.get_size())
	if scenes[index].effect == "launch" and local*float(scenes[index].duration) < 3.6:
		# Separate moving foreground doors reuse the painting's own steel surfaces.
		var opening := smoothstep(.1,3.5,local*float(scenes[index].duration))
		var shutter_alpha := alpha*(1-smoothstep(.65,1,opening))
		for side in range(2):
			var door := Rect2(frame.position+Vector2((-.5*opening if side == 0 else .5+.5*opening)*frame.size.x,0),Vector2(frame.size.x*.5,frame.size.y))
			var visible_door := door.intersection(frame)
			if visible_door.size.x > 0:
				var uv_start := 0.0 if side == 0 else .82
				var crop := Rect2(Vector2(uv_start*texture.get_width(),0),Vector2(texture.get_width()*.18,texture.get_height()))
				crop.position.x += (visible_door.position.x-door.position.x)/door.size.x*crop.size.x
				crop.size.x *= visible_door.size.x/door.size.x
				draw_texture_rect_region(texture,visible_door,crop,Color(1,1,1,shutter_alpha))
	draw_effects(index,frame,alpha,source_normalized)
	for j in range(12):
		var shade: float = presentation.vignette_strength*alpha*float(12-j)/120.0
		draw_rect(frame.grow(-float(j)*2),Color(0,0,0,shade),false,4)

func mapped_point(uv: Vector2, frame: Rect2, source: Rect2) -> Vector2:
	return frame.position+(uv-source.position)/source.size*frame.size

func draw_effects(index: int, frame: Rect2, alpha: float, source: Rect2) -> void:
	var scene: Dictionary = scenes[index]
	var effect := String(scene.effect)
	var local := elapsed-float(scene.start)
	var power: float = alpha*presentation.animation_intensity
	var count := int(24*presentation.particle_intensity)
	for i in range(count):
		var seed_x := fposmod(float(i)*.6180339,1)
		var seed_y := fposmod(float(i)*.381966,1)
		var p := frame.position+Vector2(seed_x*frame.size.x,seed_y*frame.size.y)
		if effect == "sea":
			# Only water, never painted people, boats or stone streets.
			p = mapped_point(Vector2(.75+seed_x*.24,.65+seed_y*.30),frame,source)
			p.x += sin(elapsed*.5+i)*4
			var shimmer := .5+.5*sin(elapsed*.9+i*1.7)
			draw_line(p,p+Vector2(12+seed_y*20,0),Color(.37,.66,.72,.09*power*shimmer),1,true)
		elif effect in ["fire","weld"]:
			p.y = frame.position.y+fposmod(seed_y*frame.size.y-elapsed*(9+seed_x*16),frame.size.y)
			var pulse := .5+.5*sin(elapsed*2+i)
			draw_circle(p,1+seed_x,Color(1,.46,.12,.5*power*pulse))
		elif effect == "signals":
			if i%4==0:
				var flicker := pow(.5+.5*sin(elapsed*.8+i),4)
				draw_texture_rect(glow,Rect2(p-Vector2(18,18),Vector2(36,36)),false,Color(.7,.22,.08,.22*power*flicker))
		else:
			p.x = frame.position.x+fposmod(seed_x*frame.size.x+elapsed*(2+seed_y*3),frame.size.x)
			p.y = frame.position.y+fposmod(seed_y*frame.size.y-elapsed*2,frame.size.y)
			draw_circle(p,.7+seed_y,Color(.7,.8,.86,.18*power))
	for light in scene.get("lights",[]):
		var p := mapped_point(Vector2(light.at[0],light.at[1]),frame,source)
		var radius_px: float = float(light.radius)*frame.size.x
		var color := Color(light.color[0],light.color[1],light.color[2],float(light.get("alpha",.4))*power)
		var mode := String(light.get("mode","steady"))
		if mode == "fire": color.a *= .65+.25*sin(elapsed*5.7)+.10*sin(elapsed*13)
		elif mode == "weld": color.a *= pow(.5+.5*sin(elapsed*7.3),5)
		elif mode == "engine": color.a *= smoothstep(2.0,7.0,local)*(.8+.2*sin(elapsed*11))
		draw_texture_rect(glow,Rect2(p-Vector2.ONE*radius_px,Vector2.ONE*radius_px*2),false,color)
		if mode == "fire":
			for j in range(4):
				var rise := fposmod(elapsed*.13+float(j)*.25,1)
				var smoke := p+Vector2(sin(elapsed*.3+j)*radius_px*.5,-rise*radius_px*3)
				draw_texture_rect(glow,Rect2(smoke-Vector2.ONE*radius_px,Vector2.ONE*radius_px*2),false,Color(.15,.16,.18,.18*power*(1-rise)))
	# Six subtle crew heads/shoulders occupy the launch painting's bridge seats.
	for seat in scene.get("crew_stations",[]):
		var p := mapped_point(Vector2(seat[0],seat[1])+Vector2(sin(elapsed*.7+seat[0])*.0005,0),frame,source)
		var radius := maxf(1.0,frame.size.x*.0024)
		draw_line(p+Vector2(-radius,radius*2),p+Vector2(radius,radius*2),Color(.04,.10,.12,alpha),radius*1.8,true)
		draw_circle(p,radius,Color(.38,.48,.47,alpha*.85))
	# Soft atmospheric foreground layer moves independently of the painting.
	if effect in ["fire","depth","launch"]:
		for i in range(3):
			var p := frame.position+Vector2(frame.size.x*(.2+i*.3)+sin(elapsed*.12+i)*12,frame.size.y*(.68-i*.1))
			draw_texture_rect(glow,Rect2(p-Vector2(100,70),Vector2(200,140)),false,Color(.13,.17,.19,.18*power))

func centered(text: String, rect: Rect2, font_size: int, color: Color) -> void:
	var face: Font = bold if font_size >= 30 else font
	while font_size > 10 and face.get_string_size(text,HORIZONTAL_ALIGNMENT_LEFT,-1,font_size).x > rect.size.x: font_size -= 1
	var width := face.get_string_size(text,HORIZONTAL_ALIGNMENT_LEFT,-1,font_size).x
	draw_string(face,Vector2(rect.position.x+(rect.size.x-width)*.5,rect.position.y+font_size),text,HORIZONTAL_ALIGNMENT_LEFT,-1,font_size,color)

func wrap_two_lines(text: String, width: float, font_size: int) -> PackedStringArray:
	var words := text.split(" ")
	var lines := PackedStringArray([""])
	for word in words:
		var trial := (lines[-1]+" "+word).strip_edges()
		if font.get_string_size(trial,HORIZONTAL_ALIGNMENT_LEFT,-1,font_size).x > width and not lines[-1].is_empty(): lines.append(word)
		else: lines[-1] = trial
	return lines

func draw_subtitle(field: Vector2) -> void:
	var cue := cue_at(scene_index,elapsed)
	var text := String(cue.get("text",""))
	var width := minf(1050,field.x-72)
	var font_size := mini(int(presentation.subtitle_font_size),maxi(14,int(field.x/32)))
	var key := text+str(width)+str(font_size)
	if key != subtitle_key:
		subtitle_key = key
		subtitle_lines = wrap_two_lines(text,width-32,font_size)
		while subtitle_lines.size() > 2 and font_size > 11:
			font_size -= 1
			subtitle_lines = wrap_two_lines(text,width-32,font_size)
	# Recalculate size consistently after cache hits.
	while font_size > 11 and wrap_two_lines(text,width-32,font_size).size() > 2: font_size -= 1
	var height := float(subtitle_lines.size()*(font_size+9)+18)
	var top := minf(field.y-140-height,picture_rect.end.y+24)
	subtitle_rect = Rect2((field.x-width)*.5,maxf(40,top),width,height)
	if text.is_empty(): return
	var local := elapsed-float(scenes[scene_index].start)
	var alpha := minf(smoothstep(float(cue.at),float(cue.at)+.2,local),1-smoothstep(float(cue.end)-.2,float(cue.end),local))
	draw_rect(subtitle_rect,Color(.005,.01,.018,.8*alpha))
	for i in range(subtitle_lines.size()):
		centered(subtitle_lines[i],Rect2(subtitle_rect.position+Vector2(16,9+i*(font_size+9)),Vector2(width-32,font_size+9)),font_size,Color(1,1,1,alpha))

func draw_skip(field: Vector2) -> void:
	var pad := maxf(20,minf(field.x,field.y)*.025)
	skip_rect = Rect2(pad,field.y-pad-50,174,50)
	draw_rect(skip_rect,Color(.005,.01,.018,.80))
	draw_string(font,skip_rect.position+Vector2(12,23),"HOLD F TO SKIP",HORIZONTAL_ALIGNMENT_LEFT,-1,17,Color(.87,.89,.90))
	var bar := Rect2(skip_rect.position+Vector2(12,34),Vector2(150,3))
	draw_rect(bar,Color(.24,.29,.32))
	bar.size.x *= skip_progress/HOLD_SECONDS
	draw_rect(bar,Color(.75,.85,.9))
