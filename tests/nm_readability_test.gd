extends SceneTree
const SUITE = preload("res://tests/nm_readability_suite.gd")
func _initialize() -> void: root.add_child.call_deferred(SUITE.new())
