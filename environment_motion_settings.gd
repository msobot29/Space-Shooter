extends Resource
## Edit assets/environment/motion-settings.tres in Godot Inspector for art tuning.
@export_group("Switches")
@export var enabled := true
@export var water_enabled := true
@export var smoke_enabled := true
@export var fire_enabled := true
@export var embers_enabled := true
@export var region_enabled := {"croatia":true,"bosnia":true,"montenegro":true,"macedonia":true,"serbia":true}
@export_group("Water")
@export_range(0.0,2.0) var water_intensity := 0.55
@export_range(0.0,3.0) var water_speed := 1.0
@export_range(0,32) var surface_marks := 16
@export var water_color := Color(.44,.65,.69,.16)
@export_range(0.0,2.0) var shore_intensity := 0.50
@export_range(0.0,3.0) var wave_speed := 0.65
@export var foam_color := Color(.65,.79,.77,.20)
@export_group("Smoke")
@export_range(0.0,2.0) var smoke_intensity := 0.70
@export_range(1,6) var puffs_per_source := 4
@export_range(0.0,3.0) var smoke_speed := 1.0
@export var smoke_height := 100.0
@export var wind_drift := 24.0
@export var smoke_color := Color(.16,.17,.18,.28)
@export var cool_smoke_color := Color(.23,.27,.33,.23)
@export var source_limits := {"croatia":2,"bosnia":2,"montenegro":3,"macedonia":2,"serbia":4}
@export_group("Fire and embers")
@export_range(0.0,2.0) var fire_intensity := 0.60
@export_range(0.0,2.0) var flicker_amount := 0.30
@export_range(0.0,3.0) var flicker_speed := 1.0
@export var fire_color := Color(.82,.36,.12,.72)
@export var ember_color := Color(.83,.49,.24,.36)
@export_range(0,4) var embers_per_source := 1
@export_group("Regional mood multipliers")
@export var smoke_weights := {"croatia":0.85,"bosnia":0.95,"montenegro":1.05,"macedonia":0.75,"serbia":1.2}
@export var fire_weights := {"croatia":0.8,"bosnia":0.8,"montenegro":1.05,"macedonia":0.65,"serbia":1.15}
