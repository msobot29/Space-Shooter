extends SceneTree

const GAME = preload("res://main.tscn")
var checks := 0
var failures := 0

func expect(value: bool, label: String) -> void:
	checks += 1
	if not value:
		failures += 1
		push_error("RESOLUTION QA: " + label)

func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	var window := get_root()
	var game = GAME.instantiate()
	window.add_child(game)
	await process_frame
	for size in [Vector2i(720,960),Vector2i(960,1280),Vector2i(1080,1920)]:
		window.size = size
		await process_frame
		await process_frame
		game.sync_playfield_width()
		expect(is_equal_approx(game.W,900.0),"World width is 25%% wider at %s: %s" % [size,game.W])
		expect(is_equal_approx(game.H,1200.0),"Portrait world height is preserved at %s: %s" % [size,game.H])
		game.player_x = 45.0
		game.reset_player_spawn_position()
		expect(is_equal_approx(game.PLAYER_Y,game.H*0.8),"Player spawn stays at 80%% of visible world height at %s" % size)
		expect(is_equal_approx(game.player_x,game.W*0.5),"Player spawn is horizontally centered at %s" % size)
		expect(game.player_x >= 28 and game.player_x <= game.W-28,"Player remains inside the widened playfield")
		var test_enemy := {"pos":Vector2(game.player_x,game.PLAYER_Y-20.0),"kind":7}
		game.enforce_player_spawn_clearance(test_enemy)
		expect(game.PLAYER_Y-float(test_enemy["pos"].y) >= 162.0,"Armored enemy stays outside the protected vertical spawn gap at %s" % size)
	print("RESOLUTION QA: %d checks, %d failures" % [checks,failures])
	window.remove_child(game)
	game.free()
	quit(1 if failures else 0)
