extends SceneTree
const SUITE = preload("res://tests/spawn_intro_suite.gd")
func _initialize() -> void: root.add_child.call_deferred(SUITE.new())
