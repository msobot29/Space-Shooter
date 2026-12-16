extends Resource
## Presentation-only controls. No campaign state is stored in this resource.
@export_file("*.json") var timeline_path := "res://assets/cinematic_intro/timeline.en.json"
@export_range(0.2,2.5) var crossfade_seconds := 1.25
@export_range(0.2,2.0) var exit_fade_seconds := 0.85
@export_range(0.0,0.12) var camera_zoom := 0.035
@export_range(0.0,1.0) var animation_intensity := 0.65
@export_range(0.0,1.0) var particle_intensity := 0.6
@export var color_grade := Color(1,0.98,0.95,1)
@export_range(0.0,1.0) var vignette_strength := 0.3
@export_range(14,36) var subtitle_font_size := 24
@export_range(-36.0,0.0) var music_db := -10.0
@export_range(-36.0,0.0) var ambience_db := -12.0
@export_range(-24.0,6.0) var narration_db := 0.0
@export_range(-24.0,0.0) var narration_duck_db := -7.0
