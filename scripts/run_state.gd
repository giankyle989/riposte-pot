extends Node
## State of the current run. Reset at the start of every run.

var hp: int = 0
var max_hp: int = 0
var gold: int = 0
var blade: Resource = null
var charms: Array[Resource] = []
var omens: Array[Resource] = []
var act: int = 1
var map_column: int = 0
var map_lane: int = 0

# Run stats for the end screen.
var foes_defeated: int = 0
var duels_fought: int = 0
var biggest_draw: float = 0.0


func _ready() -> void:
	reset()


func reset() -> void:
	max_hp = Tuning.HERO_MAX_HP
	hp = Tuning.HERO_START_HP
	gold = 0
	blade = null
	charms.clear()
	omens.clear()
	act = 1
	map_column = 0
	map_lane = 0
	foes_defeated = 0
	duels_fought = 0
	biggest_draw = 0.0
