class_name MainFlow
extends Node
## Scene flow: owns one screen at a time (map, a stop, run end), calls down into each with
## setup data, listens to their signals, and writes the run into RunState. No cross-scene paths:
## screens are instanced here and report back by signal.

const MAP_SCENE: PackedScene = preload("res://scenes/map.tscn")
const DUEL_SCENE: PackedScene = preload("res://scenes/duel.tscn")
const RUN_END_SCENE: PackedScene = preload("res://scenes/ui/run_end.tscn")
const KATANA: BladeData = preload("res://data/blades/katana.tres")

const STOP_NAMES: Dictionary = {
	MapStop.Type.SHRINE: "Shrine",
	MapStop.Type.MERCHANT: "Merchant",
	MapStop.Type.REST: "Rest",
}

@export var act: ActMapData = preload("res://data/acts/act1.tres")

var current_screen: Node = null
## The foe of the duel in progress, named on the run end screen if it wins.
var _foe_name: String = ""


func _ready() -> void:
	start_run(randi())


## Starts a run from a seed: fresh RunState and this act's generated map.
func start_run(seed_value: int) -> void:
	RunState.start_run(seed_value, KATANA)
	RunState.act_map = ActMapGenerator.generate(act, RunState.map_rng())
	_show_map("")


func on_stop_chosen(lane: int) -> void:
	var stop: MapStop = RunState.act_map.columns[RunState.map_column][lane]
	RunState.map_lane = lane
	RunState.map_path.append(lane)
	if not stop.is_fight():
		# Shrine, merchant and rest have no screen until P2.18-P2.20: the stop is passed.
		_complete_stop()
		_show_map("%s: not open yet" % STOP_NAMES[stop.type])
		return
	var foe: FoeData = stop.foe if stop.foe != null else act.duel_foes[0]
	_foe_name = foe.display_name
	var duel: DuelView = DUEL_SCENE.instantiate() as DuelView
	duel.setup(foe, RunState.hp, RunState.max_hp, RunState.duel_rng())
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
	_complete_stop()
	_show_map("")


func on_restart() -> void:
	start_run(randi())


func _complete_stop() -> void:
	RunState.stop_index += 1
	RunState.map_column += 1


## Placeholder until the boss (P2.11): clearing the last column ends the act, and the run.
func _show_map(notice: String) -> void:
	if RunState.map_column >= RunState.act_map.columns.size():
		_show_run_end(true)
		return
	var map: MapScreen = MAP_SCENE.instantiate() as MapScreen
	map.setup(RunState.act_map, RunState.map_column, RunState.map_lane, RunState.map_path, notice)
	map.stop_chosen.connect(on_stop_chosen)
	_show(map)


func _show_run_end(won: bool) -> void:
	var run_end: RunEndScreen = RUN_END_SCENE.instantiate() as RunEndScreen
	run_end.setup(won, _foe_name)
	run_end.restart.connect(on_restart)
	_show(run_end)


## Swaps screens after the current frame, so the press that ended one screen cannot reach the next.
func _show(screen: Node) -> void:
	if current_screen != null:
		current_screen.queue_free()
	current_screen = screen
	add_child.call_deferred(screen)
