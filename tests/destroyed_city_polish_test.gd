extends SceneTree
const SUITE = preload("res://tests/destroyed_city_polish_suite.gd")
func _initialize() -> void: root.add_child.call_deferred(SUITE.new())
