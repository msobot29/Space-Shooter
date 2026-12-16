extends SceneTree
const SUITE=preload("res://tests/miniboss_attack_suite.gd")
func _initialize() -> void: root.add_child.call_deferred(SUITE.new())
