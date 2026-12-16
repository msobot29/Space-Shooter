extends Resource
## Visual controls only. Never consulted by combat, movement or collision.
@export var main_color := Color.WHITE
@export var secondary_color := Color(.42,.88,.85)
@export var rim_color := Color(.77,.97,1)
@export_range(0,2) var rim_intensity := .65
@export_range(0,2) var glow_intensity := .7
@export var armor_color := Color(.66,.42,.19)
@export_range(0,1) var shadow_strength := .32
@export_range(0,2) var animation_intensity := 1.0
@export_group("Organic motion and command capsule")
@export_range(0,2) var idle_strength := 1.0
@export_range(0,3) var fin_speed := 1.5
@export_range(0,2) var fin_strength := 1.0
@export_range(0,3) var jaw_speed := 1.1
@export_range(0,2) var jaw_strength := 1.0
@export var jaw_center := Vector2(.5,.78)
@export var jaw_extent := Vector2(.12,.12)
@export var pilot_size := Vector2(36,45)
@export var pilot_offset := Vector2(0,-2)
@export_range(0,2) var pilot_glow := .55
@export_group("Destruction")
@export var explosion_color := Color(.35,.85,.88)
@export_range(0,20,1) var particle_density := 12
