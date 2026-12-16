extends Node
const FILM = preload("res://cinematic_intro.tscn")
const SETTINGS = preload("res://cinematic_intro_settings.gd")
@export var hold_after_tests := false
var checks := 0
var failures := 0
var output := "res://build/cinematic-intro-qa"
var viewport: SubViewport
var serial := 0
var run_id := str(Time.get_ticks_usec())
var metrics: Array = []

class Game extends "res://main.gd":
	var profile := ""
	var resets := 0
	func _ready() -> void: pass
	func save_video_settings() -> void: pass
	func load_video_settings() -> void: pass
	func campaign_save_path() -> String: return profile.path_join("campaign.cfg")
	func controls_save_path() -> String: return profile.path_join("controls.cfg")
	func brimstone_unlock_path() -> String: return profile.path_join("skills.cfg")
	func start_new_campaign() -> void:
		resets += 1
		super.start_new_campaign()

func expect(ok: bool, label: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		print("FAIL CINEMATIC: ",label)

func event(code: int, pressed: bool = true) -> InputEventKey:
	var e := InputEventKey.new()
	e.keycode = code as Key
	e.physical_keycode = code as Key
	e.pressed = pressed
	return e

func fixture() -> Game:
	serial += 1
	var g := Game.new()
	g.profile = ProjectSettings.globalize_path(output.path_join("profiles/"+run_id+"-%d" % serial))
	DirAccess.make_dir_recursive_absolute(g.profile)
	g.font = ThemeDB.fallback_font
	g.reset_bindings()
	g.score_name_field = LineEdit.new()
	g.add_child(g.score_name_field)
	g.score_name_field.hide()
	add_child(g)
	g.set_process(false)
	g.state = "main_menu"
	return g

func film() -> Control:
	var f := FILM.instantiate()
	viewport.add_child(f)
	f.set_process(false)
	return f

func drain(f: Control) -> void:
	f.advance(f.presentation.exit_fade_seconds+.01)

func saved(g: Game) -> PackedByteArray:
	g.level = 30
	g.city_route.assign([0,1,2,3,4,5])
	g.city_blocks_completed = 5
	g.score = 145000
	g.scrap = 750
	g.save_campaign_checkpoint("playing")
	return FileAccess.get_file_as_bytes(g.campaign_save_path())

func integration_tests() -> void:
	var g := fixture()
	g.main_menu_selection = 1
	g._unhandled_key_input(event(KEY_ENTER))
	expect(g.state == "cinematic_intro" and g.resets == 0,"New Game begins movie before campaign reset")
	var f = g.story_intro_view
	f.set_process(false)
	expect(not FileAccess.file_exists(g.campaign_save_path()),"No checkpoint written during introduction")
	for frame in range(7200): f.advance(1.0/60)
	f.advance(.01)
	expect(f.finishing and not f.skipped,"Complete 120-second story reaches natural fade")
	drain(f)
	expect(g.state == "city_select" and g.resets == 1 and g.level == 1,"Full New Game enters original Velebit/Croatia map exactly once")
	g._on_story_intro_finished(false)
	expect(g.resets == 1,"Duplicate completion callback cannot reinitialize campaign")
	g.free()
	await get_tree().process_frame

	g = fixture()
	var before := saved(g)
	g.state = "main_menu"
	g.main_menu_selection = 5
	g._unhandled_key_input(event(KEY_ENTER))
	expect(g.state == "cinematic_intro" and g.story_intro_replay,"Replay Intro menu entry starts replay")
	f = g.story_intro_view
	f.set_process(false)
	expect(FileAccess.get_file_as_bytes(g.campaign_save_path()) == before,"Replay does not overwrite save at start")
	f.seek(119.8)
	f.advance(.3)
	drain(f)
	expect(g.state == "main_menu" and g.resets == 0 and g.level == 30 and g.score == 145000,"Complete replay returns to menu with progress intact")
	expect(FileAccess.get_file_as_bytes(g.campaign_save_path()) == before,"Complete replay preserves save bytes")
	g.begin_story_intro(true)
	f = g.story_intro_view
	f.set_process(false)
	f.handle_input(event(KEY_F))
	f.advance(2)
	drain(f)
	expect(g.state == "main_menu" and g.resets == 0,"Skipped replay returns to menu")
	expect(FileAccess.get_file_as_bytes(g.campaign_save_path()) == before,"Skipped replay preserves save bytes")
	g.read_campaign_save()
	g.main_menu_selection = 0
	g._unhandled_key_input(event(KEY_ENTER))
	expect(g.state != "cinematic_intro" and g.level == 30 and g.score == 145000,"Continue decodes existing saved campaign without movie")
	g.free()
	await get_tree().process_frame

	g = fixture()
	before = saved(g)
	g.state = "main_menu"
	g.request_new_campaign()
	expect(g.state == "menu_confirm_new","Existing replacement confirmation is preserved")
	g._unhandled_key_input(event(KEY_ESCAPE))
	expect(g.state == "main_menu" and FileAccess.get_file_as_bytes(g.campaign_save_path()) == before,"Cancel preserves existing campaign")
	g.request_new_campaign()
	g._unhandled_key_input(event(KEY_ENTER))
	f = g.story_intro_view
	f.set_process(false)
	expect(g.state == "cinematic_intro" and FileAccess.get_file_as_bytes(g.campaign_save_path()) == before,"Confirmed New Game defers reset until intro ends")
	g._input(event(KEY_ESCAPE))
	g._input(event(KEY_SPACE))
	g._input(event(KEY_F2))
	expect(g.state == "cinematic_intro" and not g.debug_level_menu,"Escape/fire/debug keys cannot leave movie")
	g._input(event(KEY_F))
	f.advance(2)
	drain(f)
	expect(g.state == "city_select" and g.resets == 1,"Skipped New Game initializes once")
	g.story_intro_f_guard = true
	g._input(event(KEY_F))
	expect(g.state == "city_select" and g.story_intro_f_guard,"Held skip key consumed after exit")
	g._input(event(KEY_F,false))
	expect(not g.story_intro_f_guard,"Release clears skip input guard")
	g.free()
	await get_tree().process_frame

func input_tests() -> void:
	var f: Control
	for i in range(8):
		f = film()
		f.seek(float(f.scenes[i].start)+3)
		f.handle_input(event(KEY_F))
		f.advance(.016)
		f.handle_input(event(KEY_F,false))
		f.advance(.2)
		expect(not f.finishing and f.skip_progress == 0,"Single F press never skips scene %d" % (i+1))
		f.handle_input(event(KEY_F))
		f.advance(1.8)
		f.handle_input(event(KEY_F,false))
		expect(not f.finishing and f.skip_progress == 0,"Release before 2s resets scene %d" % (i+1))
		f.handle_input(event(KEY_F))
		f.advance(1.99)
		expect(not f.finishing,"Cannot skip early scene %d" % (i+1))
		f.advance(.02)
		expect(f.finishing and f.skipped,"Continuous 2s hold skips scene %d" % (i+1))
		var callbacks := [0]
		f.finished.connect(func(_s): callbacks[0] += 1)
		drain(f)
		f.advance(20)
		expect(callbacks[0] == 1,"One completion signal scene %d" % (i+1))
		for player in f.music+f.ambience+[f.voice]:
			expect(not player.playing and player.stream == null,"Audio cleaned after skip scene %d" % (i+1))
		f.free()
	var held := event(KEY_F)
	var g := fixture()
	g._input(held)
	g.begin_story_intro(true)
	f = g.story_intro_view
	f.set_process(false)
	expect(not f.skip_armed,"F held before intro requires release")
	f.handle_input(held)
	f.advance(3)
	expect(not f.finishing and f.skip_progress == 0,"Pre-held F cannot accidentally skip")
	f.handle_input(event(KEY_F,false))
	f.handle_input(held)
	f.advance(2)
	expect(f.finishing,"Fresh press after release can skip")
	g.free()
	f = film()
	f.seek(11.3)
	f.handle_input(held)
	f.advance(.9)
	expect(f.scene_index == 1 and f.skip_progress > .8,"Hold continues through crossfade")
	f.advance(1.11)
	expect(f.finishing and f.skipped,"Cross-scene hold completes normally")
	f.free()

func content_tests() -> void:
	var f := film()
	expect(f.scenes.size() == 8 and is_equal_approx(f.total_duration,120),"Eight scenes, 120-second fallback timeline")
	expect(f.voice_missing == 23,"All 23 narration clips clearly tracked as awaiting final recording")
	var cues := 0
	for i in range(8):
		expect(f.textures[i] != null,"Original illustration loaded %d" % i)
		for kind in ["music","ambience"]:
			expect(f.cached_audio(f.scenes[i][kind]) != null,"Audio loaded %d %s" % [i,kind])
		for cue in f.scenes[i].cues:
			cues += 1
			var mid := float(f.scenes[i].start)+(float(cue.at)+float(cue.end))*.5
			expect(f.cue_at(i,mid).id == cue.id,"Subtitle follows narration cue "+cue.id)
			expect(float(cue.end) <= float(f.scenes[i].duration),"No cue cut by scene transition "+cue.id)
	expect(cues == 23,"Complete official narration preserved")
	f.music_volume = 0
	f.sfx_volume = 0
	f._sync_volumes()
	for player in f.music+f.ambience+[f.voice]: expect(player.volume_db <= -79,"Zero volume respected")
	f.music_volume = 1
	f.music_enabled = false
	f._sync_volumes()
	for player in f.music: expect(player.volume_db <= -79,"Music off respected")
	# Validate optional voice playback/ducking using an explicitly synthetic QA tone.
	var tone := AudioStreamWAV.new()
	tone.format = AudioStreamWAV.FORMAT_16_BITS
	tone.mix_rate = 22050
	var data := PackedByteArray()
	data.resize(22050*2)
	tone.data = data
	f.audio_cache[f.scenes[0].cues[0].voice] = tone
	f.music_enabled = true
	f.sfx_volume = .75
	f.seek(1.0)
	expect(f.voice.playing and f.active_cue == "n01","Optional VO starts at cue and seeks to clock")
	expect(f.music[0].volume_db < f.presentation.music_db-6,"Narration ducks score")
	f.stop_audio()
	expect(not f.voice.playing,"Optional VO cleanup stops playback")
	f.free()

func capture(f: CanvasItem, stem: String) -> void:
	f.queue_redraw()
	await get_tree().process_frame
	await RenderingServer.frame_post_draw
	expect(viewport.get_texture().get_image().save_png(output.path_join(stem+".png")) == OK,"Capture "+stem)

func visual_tests() -> void:
	viewport.size = Vector2i(960,1280)
	var f := film()
	for i in range(8):
		f.seek(float(f.scenes[i].start)+float(f.scenes[i].cues[0].at)+1)
		if i == 7:
			await capture(f,"launch-doors-opening")
			f.seek(float(f.scenes[i].start)+5)
		f.skip_progress = .9
		await capture(f,"scene-"+f.scenes[i].id)
		expect(not f.subtitle_rect.intersects(f.skip_rect),"No subtitle/skip overlap scene %d" % i)
		var before := Time.get_ticks_usec()
		for frame in range(20):
			f.advance(1.0/60)
			await get_tree().process_frame
		metrics.append({"scene":i+1,"mean_ms":float(Time.get_ticks_usec()-before)/20000.0})
	f.seek(119.3)
	await capture(f,"title-and-tagline")
	for size in [Vector2i(720,960),Vector2i(960,1280),Vector2i(1280,720),Vector2i(1920,1080),Vector2i(640,480)]:
		viewport.size = size
		for i in range(8):
			for cue in f.scenes[i].cues:
				f.seek(float(f.scenes[i].start)+(float(cue.at)+float(cue.end))*.5)
				await get_tree().process_frame
				await RenderingServer.frame_post_draw
				expect(f.subtitle_lines.size() <= 2,"Two subtitle lines %s / %s" % [size,cue.id])
				expect(not f.subtitle_rect.intersects(f.skip_rect),"Safe subtitle margins %s / %s" % [size,cue.id])
				expect(Rect2(Vector2.ZERO,Vector2(size)).encloses(f.skip_rect),"Skip stays inside %s" % size)
		await capture(f,"layout-%dx%d" % [size.x,size.y])
	f.free()
	viewport.size = Vector2i(960,1280)
	var g := fixture()
	g.reparent(viewport)
	g.scale = Vector2.ONE*g.DESIGN_TO_GAME_SCALE
	g.sync_playfield_width()
	g.main_menu_selection = 5
	await capture(g,"main-menu-replay-intro")
	g.request_new_campaign()
	var actual = g.story_intro_view
	actual.set_process(false)
	actual.seek(4)
	await capture(actual,"newgame-intro")
	actual.finish(false)
	drain(actual)
	await capture(g,"newgame-campaign-entry")
	g.free()
	# Actual native window modes, with no settings persistence.
	if DisplayServer.get_name() != "headless":
		var window := get_window()
		var prior := window.mode
		window.mode = Window.MODE_FULLSCREEN
		await get_tree().process_frame
		expect(window.mode == Window.MODE_FULLSCREEN,"Fullscreen supported")
		window.mode = Window.MODE_WINDOWED
		await get_tree().process_frame
		expect(window.mode == Window.MODE_WINDOWED,"Windowed supported")
		window.mode = prior

func run() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(output))
	viewport = SubViewport.new()
	viewport.size = Vector2i(960,1280)
	viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(viewport)
	await integration_tests()
	input_tests()
	content_tests()
	await visual_tests()
	var result := {"checks":checks,"failures":failures,"gpu":RenderingServer.get_video_adapter_name(),"scene_frames":metrics,"voice_status":"Final captain recording required; subtitle fallback active"}
	FileAccess.open(output.path_join("results.json"),FileAccess.WRITE).store_string(JSON.stringify(result,"  "))
	print("CINEMATIC INTRO QA ",JSON.stringify(result))
	if hold_after_tests:
		viewport.size = Vector2i(960,1280)
		var display := TextureRect.new()
		display.texture = viewport.get_texture()
		display.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		display.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		add_child(display)
		var live := FILM.instantiate()
		viewport.add_child(live)
		var started := Time.get_ticks_usec()
		live.finished.connect(func(was_skipped: bool):
			var real_result := {"completed":true,"skipped":was_skipped,"wall_seconds":float(Time.get_ticks_usec()-started)/1000000.0,"story_seconds":live.elapsed,"audio_stopped":not live.voice.playing and not live.music[0].playing and not live.music[1].playing and not live.ambience[0].playing and not live.ambience[1].playing}
			FileAccess.open(output.path_join("realtime-results.json"),FileAccess.WRITE).store_string(JSON.stringify(real_result,"  "))
			print("CINEMATIC REALTIME ",JSON.stringify(real_result)))
	else: get_tree().quit(0 if failures == 0 else 1)

func _ready() -> void:
	call_deferred("run")
