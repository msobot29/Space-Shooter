extends RefCounted
## Original offline terrain assets; no gameplay state, RNG or runtime image work.
const PIPELINE = preload("res://bosnia_art.gd")
const CITIES := {
	"ZADAR": preload("res://assets/croatia/zadar.res"),
	"RIJEKA": preload("res://assets/croatia/rijeka.res"),
	"SPLIT": preload("res://assets/croatia/split.res"),
	"OSIJEK": preload("res://assets/croatia/osijek.res"),
	"ZAGREB": preload("res://assets/croatia/zagreb.res")}
const SPEEDS := {"ZADAR":22.0,"RIJEKA":46.0,"SPLIT":44.0,"OSIJEK":43.0,"ZAGREB":43.0}
# Authored on shipping tiles, outside the 128px baked edge overlap. Fire/smoke
# share their terrain instance origin, uniform scale, scroll and repeat period.
const FIRE_ANCHORS := {
	"ZADAR": [Vector2(.444,.271),Vector2(.215,.864)],
	"RIJEKA": [Vector2(.366,.439),Vector2(.375,.828)],
	"SPLIT": [Vector2(.552,.176),Vector2(.535,.910)],
	"OSIJEK": [Vector2(.835,.256),Vector2(.879,.601)],
	"ZAGREB": [Vector2(.300,.192),Vector2(.811,.814)]}

static func tile_period(width: float) -> float:
	return width*1024.0/768.0

static func scroll(city: String, elapsed: float) -> float:
	# Continuous visual clock avoids inherited procedural layer wrap discontinuities.
	return elapsed*float(SPEEDS[city])

static func background(c, city: String) -> void:
	# Uniform scaling fills responsive arena width without stretching architecture
	# or the old decorative gutters. Bosnia owns the shared cached repeat renderer.
	PIPELINE.repeat(c,CITIES[city],scroll(city,c.scenery_time),tile_period(c.W),Color(.72,.76,.79),FIRE_ANCHORS[city])
	c.draw_rect(Rect2(0,0,c.W,c.H),Color(.025,.035,.055,.12))
