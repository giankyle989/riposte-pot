class_name DuelTestCase
extends GutTest
## Shared builders for the duel rule tests (docs/PROJECT_CONTEXT.md, "The duel").
## With lead 1.0 the first strike of the first phrase lands at
## DUEL_FIRST_PHRASE_DELAY + 1.0 = 2.4 s.

const LEAD: float = 1.0
const FIRST_IMPACT: float = 2.4


func _foe(phrases: Array, red: float = 0.0, hp: float = 60.0) -> FoeData:
	var foe: FoeData = FoeData.new()
	foe.hp = hp
	foe.gap_min = 5.0
	foe.gap_max = 5.0
	foe.lead = LEAD
	foe.red_chance = red
	for offsets: Array in phrases:
		foe.phrases.append(PackedFloat64Array(offsets))
	return foe


func _model(foe: FoeData, hero_hp: int = 5, mods: DuelModifiers = null) -> DuelModel:
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = 7
	return DuelModel.new(foe, rng, hero_hp, 5, mods)


func _go_to(model: DuelModel, time: float) -> void:
	model.advance(time - model.clock)


func _types(events: Array[DuelEvent]) -> Array[DuelEvent.Type]:
	var out: Array[DuelEvent.Type] = []
	for e: DuelEvent in events:
		out.append(e.type)
	return out


func _has(events: Array[DuelEvent], type: DuelEvent.Type) -> bool:
	return _types(events).has(type)


func _first(events: Array[DuelEvent], type: DuelEvent.Type) -> DuelEvent:
	for e: DuelEvent in events:
		if e.type == type:
			return e
	return null
