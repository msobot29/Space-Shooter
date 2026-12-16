extends RefCounted
## Shipping-terrain UVs. Art pass: edit rectangles / short shoreline segments here.
## Bounds are deliberately conservative. Bridge and wreck rectangles veto marks.
const WATER := {
	"ZADAR": [Rect2(.72,0,.27,1),[Rect2(.61,.17,.18,.10),Rect2(.60,.77,.18,.10)],false],
	"RIJEKA": [Rect2(.80,0,.19,1),[Rect2(.6,.50,.27,.36)],false],
	"SPLIT": [Rect2(.93,0,.065,1),[],false],
	"OSIJEK": [Rect2(.44,0,.12,1),[Rect2(.30,.72,.42,.15)],true],
	"MOSTAR": [Rect2(.43,0,.12,1),[Rect2(.2,.44,.6,.18)],true],
	"NEUM": [Rect2(.42,0,.16,1),[],false],
	"BANJA LUKA": [Rect2(.43,0,.12,1),[Rect2(.2,.56,.6,.09)],true],
	"SARAJEVO": [Rect2(.43,0,.10,1),[Rect2(.2,.50,.6,.13)],true]}
const SHORE := {
	"ZADAR": [Vector4(.649,.36,.647,.41),Vector4(.651,.53,.650,.57),Vector4(.650,.68,.650,.72)],
	"RIJEKA": [Vector4(.670,.29,.670,.33),Vector4(.670,.40,.670,.44)],
	"SPLIT": [Vector4(.790,.46,.790,.48),Vector4(.790,.67,.790,.69)],
	"NEUM": [Vector4(.273,.176,.266,.184)]}
