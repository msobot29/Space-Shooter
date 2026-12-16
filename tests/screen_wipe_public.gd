extends Node
class PublicGame extends "res://main.gd":
	func _ready() -> void: pass
	func _process(_delta: float) -> void: pass
	func _draw() -> void: pass
func _ready() -> void:
	var g := PublicGame.new()
	add_child(g)
	g.reset_bindings()
	g.state = "playing"
	g.lives = 3
	var event := InputEventKey.new()
	event.pressed = true
	event.keycode = KEY_O
	g._unhandled_key_input(event)
	var locked: bool = not g.DEBUG_SELECT.enabled() and not g.god_mode and not g.debug_run
	g.god_mode = true # Even an injected bool cannot authorize the weapon.
	locked = locked and not g.get_debug_wipe().trigger()
	print("PUBLIC RELEASE SCREEN WIPE LOCK: ",locked," editor=",OS.has_feature("editor")," debug=",OS.has_feature("debug"))
	get_tree().quit(0 if locked else 1)
