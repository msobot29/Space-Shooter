extends SceneTree
const CAPTURE = preload("res://tests/enemy_size_ohrid_capture_suite.gd")
func _initialize() -> void:
	var suite = CAPTURE.new()
	root.add_child.call_deferred(suite)
