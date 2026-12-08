extends GutTest
## Run seed, run start and reset (P2.2). Each duel's RNG is seeded from the run seed plus the
## stop index (PROJECT_CONTEXT "Determinism").

var _katana: BladeData = preload("res://data/blades/katana.tres")


func after_each() -> void:
	RunState.reset()


func test_reset_clears_the_run() -> void:
	RunState.start_run(1234, _katana)
	RunState.gold = 80
	RunState.stop_index = 4
	RunState.hp = 2
	RunState.reset()
	assert_false(RunState.run_active)
	assert_eq(RunState.run_seed, 0)
	assert_eq(RunState.stop_index, 0)
	assert_null(RunState.blade)
	assert_eq(RunState.gold, 0)
	assert_eq(RunState.hp, Tuning.HERO_START_HP)


func test_start_run_sets_seed_blade_and_fresh_state() -> void:
	RunState.gold = 99
	RunState.stop_index = 3
	RunState.start_run(1234, _katana)
	assert_true(RunState.run_active)
	assert_eq(RunState.run_seed, 1234)
	assert_eq(RunState.blade, _katana)
	assert_eq(RunState.stop_index, 0)
	assert_eq(RunState.gold, 0, "gold starts at 0 each run")
	assert_eq(RunState.hp, Tuning.HERO_START_HP)
	assert_eq(RunState.max_hp, Tuning.HERO_MAX_HP)


func test_duel_seed_is_run_seed_plus_stop_index() -> void:
	RunState.start_run(1000, _katana)
	RunState.stop_index = 7
	assert_eq(RunState.duel_seed(), 1007)
	assert_eq(RunState.duel_rng().seed, 1007)


func test_same_seed_and_stop_give_the_same_duel_rolls() -> void:
	RunState.start_run(42, _katana)
	RunState.stop_index = 2
	var a: RandomNumberGenerator = RunState.duel_rng()
	var b: RandomNumberGenerator = RunState.duel_rng()
	for i: int in 5:
		assert_eq(a.randf(), b.randf())


func test_each_call_returns_a_fresh_rng() -> void:
	RunState.start_run(42, _katana)
	var a: RandomNumberGenerator = RunState.duel_rng()
	a.randf()
	var b: RandomNumberGenerator = RunState.duel_rng()
	assert_ne(a, b)
	assert_eq(b.state, RunState.duel_rng().state, "a new rng starts from the seed")


func test_map_rng_is_seeded_and_separate_from_duels() -> void:
	RunState.start_run(42, _katana)
	var a: RandomNumberGenerator = RunState.map_rng()
	var b: RandomNumberGenerator = RunState.map_rng()
	assert_eq(a.seed, b.seed, "same run and act, same map")
	assert_ne(a.seed, RunState.duel_rng().seed, "the map never shares the stop 0 duel stream")
	RunState.act = 2
	assert_ne(RunState.map_rng().seed, a.seed, "each act gets its own map")


func test_reset_clears_the_act_map_and_lane() -> void:
	RunState.start_run(42, _katana)
	RunState.act_map = ActMap.new()
	RunState.map_lane = 2
	RunState.reset()
	assert_null(RunState.act_map)
	assert_eq(RunState.map_lane, -1, "no stop visited yet")
