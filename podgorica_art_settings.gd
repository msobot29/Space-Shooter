extends Resource
## Level51 presentation only. Research time, combat and rewards live in main.gd.
@export var dusk_tint := Color(.86,.91,1.0)
@export var siege_tint := Color(1.0,.86,.73)
@export_range(0.0,1.0) var siege_grading := .62
@export_range(0.0,2.0) var smoke_intensity := .9
@export_range(0.0,2.0) var fire_intensity := .8
@export_range(0.0,2.0) var current_intensity := .75
@export_range(0.0,1.0) var ember_intensity := .65
@export_range(0.0,1.0) var ash_intensity := .45
@export_range(0.0,1.0) var haze_intensity := .35
@export var fire_anchors := PackedVector2Array([Vector2(.26,.465),Vector2(.86,.665),Vector2(.13,.72),Vector2(.10,.90),Vector2(.95,.345),Vector2(.32,.07)])
@export var fire_thresholds := PackedFloat32Array([0,0,.25,.40,.50,.75])
