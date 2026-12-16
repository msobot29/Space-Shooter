extends SceneTree
const SUITE = preload("res://tests/nm_final_art_suite.gd")
func _initialize() -> void: root.add_child.call_deferred(SUITE.new())
