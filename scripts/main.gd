class_name MainFlow
extends Node
## Scene flow: owns one screen at a time (map, a stop, run end), calls down into each with
## setup data, listens to their signals, and writes the run into RunState. No cross-scene paths:
## screens are instanced here and report back by signal.

const MAP_SCENE: PackedScene = preload("res://scenes/map.tscn")
const DUEL_SCENE: PackedScene = preload("res://scenes/duel.tscn")
const RUN_END_SCENE: PackedScene = preload("res://scenes/ui/run_end.tscn")
const SHRINE_SCENE: PackedScene = preload("res://scenes/ui/shrine.tscn")
const MERCHANT_SCENE: PackedScene = preload("res://scenes/ui/merchant.tscn")
const REST_SCENE: PackedScene = preload("res://scenes/ui/rest.tscn")
const PAUSE_SCENE: PackedScene = preload("res://scenes/ui/pause_menu.tscn")
const KATANA: BladeData = preload("res://data/blades/katana.tres")

@export var act: ActMapData = preload("res://data/acts/act1.tres")
## The pools reward offers are drawn from.
@export var pools: RewardPools = preload("res://data/pools/base_pools.tres")

var current_screen: Node = null
## The foe of the duel in progress, named on the run end screen if it wins.
var _foe_name: String = ""
## The charm offer (shrine or elite reward), drawn once; and the screen's title.
var _offer: Array[CharmData] = []
var _offer_title: String = ""
## True while the stop being played is an elite stop: winning it earns the charm reward.
var _elite_stop: bool = false


func _ready() -> void:
	start_run(randi())


## Starts a run from a seed: fresh RunState and this act's generated map.
func start_run(seed_value: int) -> void:
	RunState.start_run(seed_value, KATANA)
	RunState.act_map = ActMapGenerator.generate(act, RunState.map_rng())
	_show_map("")


## omen_index: the held omen to arm for this stop's duel, or -1. It is armed only for a fight,
## so an omen is never spent outside a duel.
func on_stop_chosen(lane: int, omen_index: int = -1) -> void:
	_elite_stop = false
	if RunState.map_column >= RunState.act_map.columns.size():
		_start_duel(RunState.act_map.boss, omen_index)
		return
	var stop: MapStop = RunState.act_map.columns[RunState.map_column][lane]
	RunState.map_lane = lane
	RunState.map_path.append(lane)
	_elite_stop = stop.type == MapStop.Type.ELITE
	if stop.type == MapStop.Type.SHRINE:
		_offer_charms("shrine", "Shrine")
		return
	if stop.type == MapStop.Type.MERCHANT:
		_enter_merchant()
		return
	if stop.type == MapStop.Type.REST:
		_show_rest()
		return
	_start_duel(stop.foe if stop.foe != null else act.duel_foes[0], omen_index)


func _start_duel(foe: FoeData, omen_index: int = -1) -> void:
	if omen_index >= 0:
		RunState.arm_omen(omen_index)
	_foe_name = foe.display_name
	var duel: DuelView = DUEL_SCENE.instantiate() as DuelView
	var mods: DuelModifiers = DuelModifiers.for_build(
		RunState.blade, RunState.charms.items, RunState.take_armed_omen()
	)
	duel.setup(foe, RunState.hp, RunState.max_hp, RunState.duel_rng(), mods)
	duel.finished.connect(on_duel_finished)
	duel.quit_run.connect(on_quit_run)
	_show(duel)


## Draws a charm offer once (a shrine, or an elite's reward after the win) on its own seeded
## stream, and shows it; an empty pool passes the stop with a notice.
func _offer_charms(tag: String, label: String) -> void:
	var pool: Array[CharmData] = pools.charms if pools != null else ([] as Array[CharmData])
	_offer = OfferDraw.charms(
		pool, RunState.charms, Tuning.CHARM_OFFER_SIZE, RunState.stop_rng(tag)
	)
	_offer_title = "%s: choose a charm" % label
	if _offer.is_empty():
		_complete_stop()
		_show_map("%s: nothing left to offer" % label)
		return
	_show_shrine()


func _show_shrine() -> void:
	var shrine: ShrineScreen = SHRINE_SCENE.instantiate() as ShrineScreen
	shrine.setup(_offer, RunState.charms, _offer_title)
	shrine.finished.connect(on_shrine_finished)
	_show(shrine)


## charm null: skipped. replace_index -1: added to a free slot; otherwise it replaces that slot.
## A choice the slots refuse reopens the shrine rather than spending the stop.
func on_shrine_finished(charm: CharmData, replace_index: int) -> void:
	if charm != null:
		var taken: bool = (
			RunState.charms.add(charm)
			if replace_index < 0
			else RunState.charms.replace(replace_index, charm) != null
		)
		if not taken:
			push_warning("Shrine choice refused: %s at %d" % [charm.id, replace_index])
			_show_shrine()
			return
	_complete_stop()
	_show_map("")


## Stocks the merchant once, on entering the stop: charms and omens on their own seeded streams,
## so a change to one count never shifts the other draw.
func _enter_merchant() -> void:
	var charm_pool: Array[CharmData] = pools.charms if pools != null else ([] as Array[CharmData])
	var omen_pool: Array[OmenData] = pools.omens if pools != null else ([] as Array[OmenData])
	var stock: MerchantStock = MerchantStock.new(
		OfferDraw.charms(
			charm_pool, RunState.charms, Tuning.CHARM_OFFER_SIZE, RunState.stop_rng("merchant")
		),
		OfferDraw.omens(omen_pool, Tuning.OMEN_OFFER_SIZE, RunState.stop_rng("merchant_omens"))
	)
	var merchant: MerchantScreen = MERCHANT_SCENE.instantiate() as MerchantScreen
	merchant.setup(stock)
	merchant.buy_charm.connect(on_merchant_buy_charm)
	merchant.buy_omen.connect(on_merchant_buy_omen)
	merchant.buy_heal.connect(on_merchant_buy_heal)
	merchant.left.connect(on_merchant_left)
	_show(merchant)


func on_merchant_buy_charm(index: int, replace_index: int) -> void:
	var merchant: MerchantScreen = current_screen as MerchantScreen
	merchant.refresh(RunState.buy_charm(merchant.stock, index, replace_index))


func on_merchant_buy_omen(index: int, replace_index: int) -> void:
	var merchant: MerchantScreen = current_screen as MerchantScreen
	merchant.refresh(RunState.buy_omen(merchant.stock, index, replace_index))


func on_merchant_buy_heal() -> void:
	var merchant: MerchantScreen = current_screen as MerchantScreen
	merchant.refresh(RunState.buy_heal(merchant.stock))


func on_merchant_left() -> void:
	_complete_stop()
	_show_map("")


func _show_rest() -> void:
	var rest: RestScreen = REST_SCENE.instantiate() as RestScreen
	rest.finished.connect(on_rest_finished)
	_show(rest)


## heal true: rest heals. Otherwise remove_index >= 0 removes that charm; -1 takes nothing.
func on_rest_finished(heal: bool, remove_index: int) -> void:
	if heal:
		RunState.rest_heal()
	elif remove_index >= 0:
		RunState.charms.remove(remove_index)
	_complete_stop()
	_show_map("")


func on_duel_finished(won: bool, hero_hp: int, gold: int, biggest_draw: float) -> void:
	RunState.hp = hero_hp
	RunState.gold += gold
	RunState.duels_fought += 1
	RunState.biggest_draw = maxf(RunState.biggest_draw, biggest_draw)
	if not won:
		_show_run_end(false)
		return
	RunState.foes_defeated += 1
	if _elite_stop:
		# Elite gold is already paid (the duel's gold uses the foe's rank); then the reward.
		_elite_stop = false
		_offer_charms("elite", "Elite reward")
		return
	_complete_stop()
	_show_map("")


func on_restart() -> void:
	start_run(randi())


func _complete_stop() -> void:
	RunState.stop_index += 1
	RunState.map_column += 1


## After the last column comes the boss stop; beating it (or an act with no boss yet) ends the
## act, which for now ends the run.
func _show_map(notice: String) -> void:
	var columns: int = RunState.act_map.columns.size()
	var at_boss: bool = RunState.map_column == columns and RunState.act_map.boss != null
	if RunState.map_column >= columns and not at_boss:
		_show_run_end(true)
		return
	var map: MapScreen = MAP_SCENE.instantiate() as MapScreen
	map.setup(
		RunState.act_map,
		RunState.map_column,
		RunState.map_lane,
		RunState.map_path,
		notice,
		RunState.omens.items
	)
	map.stop_chosen.connect(on_stop_chosen)
	map.pause_requested.connect(_show_pause)
	_show(map)


## The map's pause menu: Resume returns to the map as it was (RunState holds the position).
func _show_pause() -> void:
	var menu: PauseMenu = PAUSE_SCENE.instantiate() as PauseMenu
	menu.opaque = true
	menu.resumed.connect(_show_map.bind(""))
	menu.quit_confirmed.connect(on_quit_run)
	_show(menu)


## Quit run (pause menu, map or duel): the run ends as abandoned, its gold lost.
func on_quit_run() -> void:
	_show_run_end(false, true)


func _show_run_end(won: bool, abandoned: bool = false) -> void:
	var run_end: RunEndScreen = RUN_END_SCENE.instantiate() as RunEndScreen
	run_end.setup(won, "" if abandoned else _foe_name, abandoned)
	run_end.restart.connect(on_restart)
	_show(run_end)


## Swaps screens after the current frame, so the press that ended one screen cannot reach the next.
func _show(screen: Node) -> void:
	if current_screen != null:
		current_screen.queue_free()
	current_screen = screen
	add_child.call_deferred(screen)
