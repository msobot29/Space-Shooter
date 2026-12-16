extends RefCounted
## Cache the two concentric discs instead of tessellating both for every shot,
## every frame of a full-width curtain. Physics and the 9/4-unit art stay intact.
const GEOMETRY = preload("res://macedonia_scenery.gd")
static var meshes: Dictionary = {}

static func mesh_for(tint: Color) -> ArrayMesh:
	if not meshes.has(tint):
		var geometry := GEOMETRY.Geometry.new()
		geometry.disc(Vector2.ZERO,9,tint,32)
		geometry.disc(Vector2.ZERO,4,Color(1.0,.88,.7),24)
		meshes[tint] = geometry.mesh()
	return meshes[tint]
