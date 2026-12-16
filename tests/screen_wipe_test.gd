extends SceneTree
func _initialize() -> void:
	root.add_child.call_deferred(preload("res://tests/screen_wipe_suite.gd").new())
