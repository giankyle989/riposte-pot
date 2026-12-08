extends GutTest
## Elite reward (P2.21): winning an elite stop pays elite gold (the duel's overkill gold, base
## Tuning.GOLD_BASE_ELITE by the foe's rank), then offers 1 of 3 charms as at a shrine. The stop
## completes only after the choice.

const MAIN_SCENE: PackedScene = preload("res://scenes/main.tscn")
const TWINS: FoeData = preload("res://data/foes/twin_kunoichi.tres")
const ACT1: ActMapData = preload("res://data/acts/act1.tres")


func after_each() -> void:
	RunState.reset()


func _settle() -> void:
	await get_tree().process_frame
	await get_tree().process_frame


## Seed 1's run with its first stop turned into an elite stop against the twins, entered.
func _main_at_elite(seed_value: int = 1) -> MainFlow:
	var main: MainFlow = MAIN_SCENE.instantiate() as MainFlow
	add_child_autofree(main)
	main.start_run(seed_value)
	var stop: MapStop = RunState.act_map.columns[0][0]
	stop.type = MapStop.Type.ELITE
	stop.foe = TWINS
	main.on_stop_chosen(0)
	await _settle()
	return main


func test_act1_elites_pay_elite_gold() -> void:
	for foe: FoeData in ACT1.elite_foes:
		assert_eq(foe.rank, FoeData.Rank.ELITE, foe.display_name)
	var mods: DuelModifiers = DuelModifiers.for_build(
		preload("res://data/blades/katana.tres"), [] as Array[CharmData]
	)
	assert_eq(mods.overkill_gold(FoeData.Rank.ELITE, 0.0, 100.0), Tuning.GOLD_BASE_ELITE)


func test_winning_an_elite_pays_gold_then_offers_charms() -> void:
	var main: MainFlow = await _main_at_elite()
	main.on_duel_finished(true, 4, 25, 30.0)
	await _settle()
	assert_eq(RunState.gold, 25, "gold first")
	assert_true(main.current_screen is ShrineScreen)
	var reward: ShrineScreen = main.current_screen as ShrineScreen
	assert_eq(reward.offer.size(), Tuning.CHARM_OFFER_SIZE)
	assert_eq(reward.title, "Elite reward: choose a charm")
	assert_eq(RunState.map_column, 0, "the stop completes after the choice")


func test_taking_the_reward_completes_the_stop() -> void:
	var main: MainFlow = await _main_at_elite()
	main.on_duel_finished(true, 4, 25, 30.0)
	await _settle()
	var charm: CharmData = (main.current_screen as ShrineScreen).offer[1]
	main.on_shrine_finished(charm, -1)
	await _settle()
	assert_eq(RunState.charms.items, [charm] as Array[CharmData])
	assert_true(main.current_screen is MapScreen)
	assert_eq(RunState.map_column, 1)
	assert_eq(RunState.foes_defeated, 1)


func test_skipping_the_reward_completes_the_stop() -> void:
	var main: MainFlow = await _main_at_elite()
	main.on_duel_finished(true, 4, 25, 30.0)
	await _settle()
	main.on_shrine_finished(null, -1)
	await _settle()
	assert_true(main.current_screen is MapScreen)
	assert_eq(RunState.map_column, 1)
	assert_eq(RunState.charms.items.size(), 0)


func test_the_same_seed_offers_the_same_reward() -> void:
	var main: MainFlow = await _main_at_elite(7)
	main.on_duel_finished(true, 4, 25, 30.0)
	await _settle()
	var first: Array[CharmData] = (main.current_screen as ShrineScreen).offer
	var again: MainFlow = await _main_at_elite(7)
	again.on_duel_finished(true, 4, 25, 30.0)
	await _settle()
	assert_eq((again.current_screen as ShrineScreen).offer, first)


func test_losing_an_elite_gives_no_reward() -> void:
	var main: MainFlow = await _main_at_elite()
	main.on_duel_finished(false, 0, 0, 0.0)
	await _settle()
	assert_true(main.current_screen is RunEndScreen)


func test_a_regular_duel_gives_no_reward() -> void:
	var main: MainFlow = MAIN_SCENE.instantiate() as MainFlow
	add_child_autofree(main)
	main.start_run(1)
	RunState.act_map.columns[0][0].type = MapStop.Type.DUEL
	main.on_stop_chosen(0)
	await _settle()
	main.on_duel_finished(true, 4, 10, 30.0)
	await _settle()
	assert_true(main.current_screen is MapScreen)
	assert_eq(RunState.map_column, 1)


func test_an_empty_pool_skips_the_reward_with_a_notice() -> void:
	var main: MainFlow = await _main_at_elite()
	main.pools = RewardPools.new()
	main.on_duel_finished(true, 4, 25, 30.0)
	await _settle()
	assert_true(main.current_screen is MapScreen)
	assert_ne((main.current_screen as MapScreen).notice, "")
	assert_eq(RunState.map_column, 1)
