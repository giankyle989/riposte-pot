class_name MainFlow
extends Node
## Scene flow: owns one screen at a time (map, a stop, run end), calls down into each with
## setup data, listens to their signals, and writes the run into RunState. No cross-scene paths:
## screens are instanced here and report back by signal.

const MAP_SCENE: PackedScene = preload("res://scenes/map.tscn")
const DUEL_SCENE: PackedScene = preload("res://scenes/duel.tscn")
const RUN_END_SCENE: PackedScene = preload("res://scenes/ui/run_end.tscn")
const KATANA: BladeData = preload("res://data/blades/katana.tres")

@export var act: ActMapData = preload("res://data/acts/act1.tres")

var current_screen: Node = null


func _ready() -> void:
	_start_run()


func on_stop_chosen() -> void:
	# Placeholder until the map generator (P2.4): every stop is a duel with the first act foe.
	var duel: DuelView = DUEL_SCENE.instantiate() as DuelView
	duel.setup(act.duel_foes[0], RunState.hp, RunState.max_hp, RunState.duel_rng())
	duel.finished.connect(on_duel_finished)
	_show(duel)


func on_duel_finished(won: bool, hero_hp: int, gold: int, biggest_draw: float) -> void:
	RunState.hp = hero_hp
	RunState.gold += gold
	RunState.duels_fought += 1
	RunState.biggest_draw = maxf(RunState.biggest_draw, biggest_draw)
	if not won:
		_show_run_end(false)
		return
	RunState.foes_defeated += 1
	RunState.stop_index += 1
	RunState.map_column += 1
	# Placeholder run-progress rule until the map generator (P2.4) and boss (P2.11) own it.
	if RunState.map_column >= act.columns:
		_show_run_end(true)
	else:
		_show_map()


func on_restart() -> void:
	_start_run()


func _start_run() -> void:
	RunState.start_run(randi(), KATANA)
	_show_map()


func _show_map() -> void:
	var map: MapScreen = MAP_SCENE.instantiate() as MapScreen
	map.setup(act.act, act.columns)
	map.stop_chosen.connect(on_stop_chosen)
	_show(map)


func _show_run_end(won: bool) -> void:
	var run_end: RunEndScreen = RUN_END_SCENE.instantiate() as RunEndScreen
	run_end.won = won
	run_end.restart.connect(on_restart)
	_show(run_end)


## Swaps screens after the current frame, so the press that ended one screen cannot reach the next.
func _show(screen: Node) -> void:
	if current_screen != null:
		current_screen.queue_free()
	current_screen = screen
	add_child.call_deferred(screen)
