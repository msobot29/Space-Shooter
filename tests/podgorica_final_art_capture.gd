extends SceneTree
func _initialize() -> void:
	root.add_child.call_deferred(preload("res://tests/podgorica_final_art_suite.gd").new())
