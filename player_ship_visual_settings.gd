extends Resource
## Presentation only. None of these properties are consulted by combat.
@export_group("Materials")
@export var hull_tint := Color.WHITE
@export var red_panels_tint := Color.WHITE
@export var engine_color := Color(.10,.58,1)
@export var cockpit_color := Color(.23,.75,.83)
@export var reactor_color := Color(.08,.85,1)
@export var brimstone_color := Color(1,.57,.10)
@export_range(0,1) var shadow_strength := .26
@export_group("Animation")
@export_range(0,2) var exhaust_intensity := 1.0
@export_range(0,2) var cockpit_illumination := .6
@export_range(0,2) var crew_motion := 1.0
@export var crew_color := Color(.025,.055,.075)
@export var crew_head_color := Color(.57,.64,.60)
@export var crew_positions := PackedVector2Array([Vector2(-5.6,-15.4),Vector2(0,-15.4),Vector2(5.4,-15.4),Vector2(-5.6,-11.4),Vector2(0,-11.4),Vector2(5.4,-11.4)])
@export_range(0,2) var navigation_intensity := .7
@export_range(0,2) var mechanical_motion := 1.0
@export_range(0,.08) var banking_angle := .055
@export_range(0,2) var brimstone_intensity := 1.0
