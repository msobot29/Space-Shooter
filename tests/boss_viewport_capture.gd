extends SceneTree
const SUITE = preload("res://tests/boss_viewport_capture_suite.gd")
func _initialize() -> void: root.add_child.call_deferred(SUITE.new())
