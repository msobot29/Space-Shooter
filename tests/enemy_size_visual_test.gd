extends SceneTree
const SUITE = preload("res://tests/nm_readability_suite.gd")
func _initialize() -> void:
	var suite = SUITE.new()
	suite.visual = true
	suite.output = "res://build/enemy-size-qa"
	root.add_child.call_deferred(suite)
