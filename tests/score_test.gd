extends SceneTree
## Run after importing the project: godot --headless --script res://tests/score_test.gd
func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	# Keep game logic and profile writes outside the tree. Only audio needs a tree.
	var g = preload("res://main.gd").new()
	g.setup_retro_music()
	g.remove_child(g.music_player)
	root.add_child(g.music_player)
	g.music_enabled = true
	g.music_volume = 0.35
	g.game_paused = false
	for theme in ["menu","boss","leviathan","ending"]:
		var stream: AudioStreamOggVorbis = g.music_streams[theme]
		assert(stream.loop and stream.get_length() > 35)
		print(theme, " ", stream.get_length())
	for pair in [["main_menu","menu"],["menu_options","menu"],["playing","stage"],["boss_intro","boss"],["boss_rewards","boss"],["victory","ending"]]:
		g.state = pair[0]
		g.update_retro_music()
		assert(g.current_music == pair[1] and g.music_player.playing)
	g.level = 100
	g.finale = {"phase":"battle","elapsed":0.0}
	g.state = "playing"
	g.update_retro_music()
	assert(g.current_music == "leviathan")
	var battle_db: float = g.music_player.volume_db
	g.state = "final_charge"
	g.finale.phase = "charge"
	g.update_retro_music()
	assert(g.current_music == "leviathan" and g.music_player.volume_db < battle_db)
	g.game_paused = true
	g.update_retro_music()
	assert(g.music_player.stream_paused)
	g.game_paused = false
	g.finale.phase = "fade"
	g.state = "final_fade"
	g.update_retro_music()
	assert(g.current_music == "ending" and not g.music_player.stream_paused)
	g.finale.phase = "ending"
	g.state = "final_ending"
	g.update_retro_music()
	assert(g.current_music == "ending")
	g.music_volume = 0.0
	g.update_retro_music()
	assert(g.music_player.volume_db <= -80)
	g.music_enabled = false
	g.update_retro_music()
	assert(not g.music_player.playing)
	await create_timer(0.35).timeout
	g.music_player.free()
	g.free()
	print("Music routing OK")
	quit()
