class_name MapStop
extends RefCounted
## One stop on an act map (PROJECT_CONTEXT "Run structure").

enum Type { DUEL, ELITE, SHRINE, MERCHANT, REST }

var column: int = 0
var lane: int = 0
var type: Type = Type.DUEL
## The foe for DUEL and ELITE stops; null for the others.
var foe: FoeData = null
## Lanes this stop links to in the next column. In the last column, [0] means the boss.
var next: Array[int] = []


func _init(stop_column: int, stop_lane: int) -> void:
	column = stop_column
	lane = stop_lane


func is_fight() -> bool:
	return type == Type.DUEL or type == Type.ELITE
