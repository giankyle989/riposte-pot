extends Node
## State of the current run. Reset at the start of every run.
## Determinism (PROJECT_CONTEXT): run_seed is set at run start, and each duel's RNG is seeded
## from run_seed plus stop_index.

var run_active: bool = false
var run_seed: int = 0
## 0-based index of the current stop in the run; the scene flow advances it (P2.3).
var stop_index: int = 0
var hp: int = 0
var max_hp: int = 0
var gold: int = 0
var blade: BladeData = null
var charms: CharmSlots = CharmSlots.new()
var omens: OmenSlots = OmenSlots.new()
## The omen armed on the map for the next duel; used up when that duel starts.
var armed_omen: OmenData = null
var act: int = 1
## The current act's generated map, built at run start (and at each new act).
var act_map: ActMap = null
## The next column to pick from; 0 before the first stop.
var map_column: int = 0
## Lane of the last visited stop; -1 before the first stop.
var map_lane: int = -1
## Lanes visited so far, one per column.
var map_path: Array[int] = []

# Run stats for the end screen.
var foes_defeated: int = 0
var duels_fought: int = 0
var biggest_draw: float = 0.0


func _ready() -> void:
	reset()


func reset() -> void:
	run_active = false
	run_seed = 0
	stop_index = 0
	max_hp = Tuning.HERO_MAX_HP
	hp = Tuning.HERO_START_HP
	gold = 0
	blade = null
	charms = CharmSlots.new()
	omens = OmenSlots.new()
	armed_omen = null
	act = 1
	act_map = null
	map_column = 0
	map_lane = -1
	map_path.clear()
	foes_defeated = 0
	duels_fought = 0
	biggest_draw = 0.0


## Starts a fresh run from a seed with the chosen blade.
func start_run(seed_value: int, start_blade: BladeData) -> void:
	reset()
	run_seed = seed_value
	blade = start_blade
	run_active = true


## Moves the run to another act (P2.22): a fresh map position, while gold, HP, charms, omens and
## stats carry. stop_index keeps counting so duel seeds never repeat. The caller generates the
## new act's map. Phase 2 has one act, so nothing calls this until acts 2-3 (Phase 4).
func begin_act(act_number: int) -> void:
	act = act_number
	act_map = null
	map_column = 0
	map_lane = -1
	map_path.clear()


func duel_seed() -> int:
	return run_seed + stop_index


## A new RNG for the duel at the current stop; the same seed and stop give the same rolls.
func duel_rng() -> RandomNumberGenerator:
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = duel_seed()
	return rng


## A new RNG for generating the current act's map. Its own stream: hashing the run seed with a
## tag and the act keeps it apart from the duel seeds (run_seed + stop_index).
func map_rng() -> RandomNumberGenerator:
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = hash([run_seed, "map", act])
	return rng


## A new RNG for the reward offer at the current stop (shrine, merchant, elite). Hashing a tag
## keeps it apart from the duel and map streams; the same seed and stop give the same offer.
func stop_rng(tag: String) -> RandomNumberGenerator:
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = hash([run_seed, tag, act, stop_index])
	return rng


## Merchant buys (P2.19): MerchantStock checks every rule and changes the slots; this only pays.
## False (and nothing spent) when refused.
func buy_charm(stock: MerchantStock, index: int, replace_index: int) -> bool:
	return _pay(stock.buy_charm(index, charms, replace_index, gold))


func buy_omen(stock: MerchantStock, index: int, replace_index: int) -> bool:
	return _pay(stock.buy_omen(index, omens, replace_index, gold))


## Heals Tuning.HEAL_HP, capped at max HP.
func buy_heal(stock: MerchantStock) -> bool:
	if not _pay(stock.buy_heal(gold, hp, max_hp)):
		return false
	hp = mini(hp + Tuning.HEAL_HP, max_hp)
	return true


## A rest's heal: Tuning.REST_HEAL HP, capped at max HP. False (nothing done) at full HP.
func rest_heal() -> bool:
	if hp >= max_hp:
		return false
	hp = mini(hp + Tuning.REST_HEAL, max_hp)
	return true


func _pay(price: int) -> bool:
	if price < 0:
		return false
	gold -= price
	return true


## Arms the held omen in slot index for the next duel; one at a time.
func arm_omen(index: int) -> bool:
	if armed_omen != null:
		return false
	armed_omen = omens.remove(index)
	return armed_omen != null


## The armed omen, used up: the next duel starts with it.
func take_armed_omen() -> OmenData:
	var omen: OmenData = armed_omen
	armed_omen = null
	return omen
