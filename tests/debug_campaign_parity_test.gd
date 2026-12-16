extends SceneTree
const SUITE = preload("res://tests/debug_campaign_parity_suite.gd")
func _initialize() -> void: root.add_child.call_deferred(SUITE.new())
