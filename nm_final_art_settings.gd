extends Resource
## North Macedonia presentation only; no gameplay parameters.
@export_group("Environment")
@export var terrain_tint := Color(.96,.94,.89)
@export_range(0.0,2.0) var water_motion := 0.65
@export_range(0.0,2.0) var smoke_intensity := 0.75
@export_range(0.0,2.0) var fire_intensity := 0.65
@export_range(0.0,1.0) var ash_intensity := 0.45
@export_range(0.0,1.0) var fog_intensity := 0.16
@export_range(0.0,2.0) var parallax_intensity := 0.6
@export_group("Painted world anchors")
@export var fire_sources: Array[PackedVector2Array] = [PackedVector2Array([Vector2(.10,.255),Vector2(.205,.36),Vector2(.46,.75)]),PackedVector2Array([Vector2(.17,.16),Vector2(.62,.24),Vector2(.56,.66)]),PackedVector2Array([Vector2(.59,.28),Vector2(.46,.41),Vector2(.84,.76)]),PackedVector2Array([Vector2(.107,.156),Vector2(.15,.79),Vector2(.89,.82)])]
@export var water_regions: Array[Rect2] = [Rect2(.74,0,.26,1),Rect2(),Rect2(),Rect2(.42,0,.16,1)]
@export var water_exclusions: Array = [[Rect2(.70,.31,.22,.25),Rect2(.63,.55,.17,.10)],[],[],[Rect2(.18,.38,.65,.09),Rect2(.18,.655,.70,.09)]]
@export_group("Creatures")
@export var body_tint := Color.WHITE
@export var rim_color := Color(.25,.76,.83)
@export_range(0.0,1.0) var rim_intensity := 0.3
@export var armor_tint := Color(1,.95,.86)
@export var eye_color := Color(.18,.86,.93)
@export_range(0.0,2.0) var animation_intensity := 1.0
@export_range(0.0,2.0) var charge_intensity := 0.8
@export_range(0.0,1.0) var shadow_strength := 0.3
@export var damage_color := Color(.19,.62,.72)
