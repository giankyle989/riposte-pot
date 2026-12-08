class_name DuelModifiers
extends RefCounted
## The build's numeric effects on one duel (PROJECT_CONTEXT "Modifier rules"): parry windows,
## parry multipliers, draw damage and gold. Defaults are the base rules. Built once per duel
## and not changed after; charm effects that depend on what happens in the duel (first bust,
## every 5th parry) are not numbers and live elsewhere (charm steps, P2.14-P2.16).

const FLOAT_GUARD: float = 1e-9  # not-tuning: keeps floor() from dropping exact gold values

## Added to the good window only ("Good parry window +30 ms").
var good_window_add: float = 0.0
## Multiplies both windows after the additive (Nodachi: 0.8).
var window_mult: float = 1.0
## Parry multipliers after any charm override (a charm wins a conflict), before Cursed.
var good_mult: float = Tuning.PARRY_GOOD_MULT
var perfect_mult: float = Tuning.PARRY_PERFECT_MULT
## Cursed Blade: each multiplier becomes 1 + (mult - 1) x this, applied last.
var ki_growth_mult: float = 1.0
## Multiplies draw damage (blade, omens). The pot itself stays raw Ki.
var draw_mult: float = 1.0
## Multiplies the final gold reward (charms, omens).
var gold_mult: float = 1.0
## Duel charms (P2.15): see CharmData. Not parry multipliers, so Cursed never touches them.
var red_dodge_mult: float = 1.0
var auto_parry_every: int = 0
var kill_heal_band: float = 0.0
var kill_heal_hp: int = 0
var ride_line_mult: float = 1.0
## Bust charms (P2.16): see CharmData.
var bust_keep: float = 0.0
var first_bust_hp: int = 0
var bust_hp_add: int = 0
var last_stand_growth: float = 1.0
## The armed omen (P2.17): see OmenData.
var coin_chance: float = 0.0
var coin_win_mult: float = 0.0
var coin_lose_mult: float = 0.0
var foe_hp_mult: float = 1.0
var first_draw_mult: float = 1.0
var first_hit_hp: int = 0


## The modifiers for a build. Pure: reads only its arguments. Window adds stack, gold
## multipliers multiply, and a charm's parry multiplier replaces the base (the larger wins if two
## charms set the same one, so slot order never matters). The armed omen, if any, applies last.
static func for_build(
	blade: BladeData, charms: Array[CharmData], omen: OmenData = null
) -> DuelModifiers:
	var mods: DuelModifiers = DuelModifiers.new()
	if blade != null:
		mods.window_mult = blade.window_mult
		mods.draw_mult = blade.draw_mult
		mods.ki_growth_mult = blade.ki_growth_mult
	var good: float = 0.0
	var perfect: float = 0.0
	for charm: CharmData in charms:
		mods.good_window_add += charm.good_window_add
		mods.gold_mult *= charm.gold_mult
		mods.red_dodge_mult *= charm.red_dodge_mult
		mods.ride_line_mult *= charm.ride_line_mult
		mods.draw_mult *= charm.draw_mult
		mods.last_stand_growth *= charm.last_stand_growth
		mods.bust_keep = maxf(mods.bust_keep, charm.bust_keep)
		mods.bust_hp_add += charm.bust_hp_add
		if charm.first_bust_hp > 0:
			var first: int = mods.first_bust_hp
			mods.first_bust_hp = (
				charm.first_bust_hp if first == 0 else mini(first, charm.first_bust_hp)
			)
		mods.kill_heal_band = maxf(mods.kill_heal_band, charm.kill_heal_band)
		mods.kill_heal_hp = maxi(mods.kill_heal_hp, charm.kill_heal_hp)
		if charm.auto_parry_every > 0:
			var every: int = mods.auto_parry_every
			mods.auto_parry_every = (
				charm.auto_parry_every if every == 0 else mini(every, charm.auto_parry_every)
			)
		good = maxf(good, charm.good_mult)
		perfect = maxf(perfect, charm.perfect_mult)
	if good > 0.0:
		mods.good_mult = good
	if perfect > 0.0:
		mods.perfect_mult = perfect
	if omen != null:
		mods._apply_omen(omen)
	return mods


func _apply_omen(omen: OmenData) -> void:
	coin_chance = omen.coin_chance
	coin_win_mult = omen.coin_win_mult
	coin_lose_mult = omen.coin_lose_mult
	foe_hp_mult = omen.foe_hp_mult
	gold_mult *= omen.gold_mult
	first_draw_mult = omen.first_draw_mult
	first_hit_hp = omen.first_hit_hp
	ki_growth_mult *= omen.ki_growth_mult
	window_mult *= omen.window_mult


func good_window() -> float:
	return (Tuning.PARRY_GOOD_WINDOW + good_window_add) * window_mult


func perfect_window() -> float:
	return Tuning.PARRY_PERFECT_WINDOW * window_mult


## Whether the next parry, after streak parries in a row, is automatic.
func auto_parries(streak: int) -> bool:
	return auto_parry_every > 0 and streak % auto_parry_every == auto_parry_every - 1


## HP healed by a draw of damage on a body with target_hp left: the band is inclusive.
func kill_heal(damage: float, target_hp: float) -> int:
	if target_hp <= damage and damage <= target_hp * (1.0 + kill_heal_band):
		return kill_heal_hp
	return 0


## The parry multiplier: charm overrides, then the Cursed transform, then Last Stand at 1 HP.
func parry_mult(perfect: bool, hero_hp: int = 0) -> float:
	var mult: float = perfect_mult if perfect else good_mult
	var growth: float = ki_growth_mult
	if hero_hp == 1:
		growth *= last_stand_growth
	return 1.0 + (mult - 1.0) * growth


## HP a bust costs: the first bust charm overrides the foe's cost once, then every add.
func bust_hp(foe_cost: int, first: bool) -> int:
	var cost: int = first_bust_hp if first and first_bust_hp > 0 else foe_cost
	return cost + bust_hp_add


## Gold for a killing draw (PROJECT_CONTEXT "Overkill pays"): base gold by rank x (1 + the
## capped overkill share of the felled body's max HP), then every gold multiplier.
func overkill_gold(rank: FoeData.Rank, excess: float, body_max_hp: float) -> int:
	var base: int = Tuning.GOLD_BASE_DUEL
	if rank == FoeData.Rank.ELITE:
		base = Tuning.GOLD_BASE_ELITE
	elif rank == FoeData.Rank.BOSS:
		base = Tuning.GOLD_BASE_BOSS
	var bonus: float = minf(Tuning.OVERKILL_MAX_BONUS, maxf(0.0, excess) / body_max_hp)
	return gold(base * (1.0 + bonus))


## The final reward: the overkill reward times every gold multiplier, floored once.
func gold(reward: float) -> int:
	return int(floorf(reward * gold_mult + FLOAT_GUARD))
