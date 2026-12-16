extends "res://main.gd"
## MCP/interactive preview. Never calls game startup or writes player profiles.
var art_preview_clock := 0.0
func _notification(_what: int) -> void: pass
func save_campaign_checkpoint(_checkpoint: String = "playing") -> void: pass
func save_high_scores() -> void: pass
func _ready() -> void:
	font = ThemeDB.fallback_font
	reset_bindings()
	state = "playing"
	level = 50
	city_route.assign([0,1,2,3,4,5,6,8,9,7])
	scale = Vector2.ONE*DESIGN_TO_GAME_SCALE
	player_x = W*.5
	spawn_wave()
	for e in enemies:
		e.pos = e.target
		e.age = 4.0
	print("BOSNIA MCP PREVIEW: isolated fixture, no player saves")
func _process(delta: float) -> void:
	art_preview_clock += delta
	level_time += delta
	scenery_time += delta
	update_background(delta)
	queue_redraw()
	if art_preview_clock > 8:
		print("BOSNIA MCP PREVIEW: rendered frames, fps=",Engine.get_frames_per_second())
		set_process(false)
