extends RefCounted
## Explicit export dependencies. Sources and preview PNGs are not runtime inputs.
const TEXTURES := {
	"zadar":{"sprite":preload("res://assets/minibosses/zadar-sprite.res"),"body":preload("res://assets/minibosses/zadar-body.res"),"fins":preload("res://assets/minibosses/zadar-fins.res"),"shard":preload("res://assets/minibosses/zadar-shard.res")},
	"rijeka":{"sprite":preload("res://assets/minibosses/rijeka-sprite.res"),"body":preload("res://assets/minibosses/rijeka-body.res"),"fins":preload("res://assets/minibosses/rijeka-fins.res"),"shard":preload("res://assets/minibosses/rijeka-shard.res")},
	"split":{"sprite":preload("res://assets/minibosses/split-sprite.res"),"body":preload("res://assets/minibosses/split-body.res"),"fins":preload("res://assets/minibosses/split-fins.res"),"shard":preload("res://assets/minibosses/split-shard.res")},
	"osijek":{"sprite":preload("res://assets/minibosses/osijek-sprite.res"),"body":preload("res://assets/minibosses/osijek-body.res"),"fins":preload("res://assets/minibosses/osijek-fins.res"),"shard":preload("res://assets/minibosses/osijek-shard.res")},
	"mostar":{"sprite":preload("res://assets/minibosses/mostar-sprite.res"),"body":preload("res://assets/minibosses/mostar-body.res"),"fins":preload("res://assets/minibosses/mostar-fins.res"),"shard":preload("res://assets/minibosses/mostar-shard.res")},
	"neum":{"sprite":preload("res://assets/minibosses/neum-sprite.res"),"body":preload("res://assets/minibosses/neum-body.res"),"fins":preload("res://assets/minibosses/neum-fins.res"),"shard":preload("res://assets/minibosses/neum-shard.res")},
	"banja_luka":{"sprite":preload("res://assets/minibosses/banja_luka-sprite.res"),"body":preload("res://assets/minibosses/banja_luka-body.res"),"fins":preload("res://assets/minibosses/banja_luka-fins.res"),"shard":preload("res://assets/minibosses/banja_luka-shard.res")},
	"tuzla":{"sprite":preload("res://assets/minibosses/tuzla-sprite.res"),"body":preload("res://assets/minibosses/tuzla-body.res"),"fins":preload("res://assets/minibosses/tuzla-fins.res"),"shard":preload("res://assets/minibosses/tuzla-shard.res")}
}
const PROFILES := {
	"zadar":preload("res://assets/minibosses/zadar.tres"),
	"rijeka":preload("res://assets/minibosses/rijeka.tres"),
	"split":preload("res://assets/minibosses/split.tres"),
	"osijek":preload("res://assets/minibosses/osijek.tres"),
	"mostar":preload("res://assets/minibosses/mostar.tres"),
	"neum":preload("res://assets/minibosses/neum.tres"),
	"banja_luka":preload("res://assets/minibosses/banja_luka.tres"),
	"tuzla":preload("res://assets/minibosses/tuzla.tres")
}
