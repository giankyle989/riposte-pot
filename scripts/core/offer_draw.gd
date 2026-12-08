class_name OfferDraw
extends RefCounted
## Reward offers (P2.18): a uniform draw from a pool with no duplicates and nothing already held
## (PROJECT_CONTEXT "Merchant stock"; shrine and elite offers use the same rule). The result
## depends only on the pool order and the RNG, so a seeded RNG gives a repeatable offer.


## Up to count charms from pool, in draw order. Null entries, repeated ids and held charms are
## dropped first (the first copy of an id is kept); a short pool gives fewer, an empty one [].
static func charms(
	pool: Array[CharmData], owned: CharmSlots, count: int, rng: RandomNumberGenerator
) -> Array[CharmData]:
	var left: Array[CharmData] = []
	var seen: Dictionary = {}
	for charm: CharmData in pool:
		if charm == null or seen.has(charm.id) or owned.has(charm.id):
			continue
		seen[charm.id] = true
		left.append(charm)
	# Partial Fisher-Yates: slot i takes a uniform pick from the slots not yet taken.
	var taken: int = mini(count, left.size())
	for i: int in taken:
		var j: int = rng.randi_range(i, left.size() - 1)
		var swap: CharmData = left[i]
		left[i] = left[j]
		left[j] = swap
	return left.slice(0, taken)


## Up to count omens from pool, in draw order: no id twice in one offer, but held omens may be
## offered (omens may be held twice). Null entries and repeated ids are dropped first.
static func omens(pool: Array[OmenData], count: int, rng: RandomNumberGenerator) -> Array[OmenData]:
	var left: Array[OmenData] = []
	var seen: Dictionary = {}
	for omen: OmenData in pool:
		if omen == null or seen.has(omen.id):
			continue
		seen[omen.id] = true
		left.append(omen)
	var taken: int = mini(count, left.size())
	for i: int in taken:
		var j: int = rng.randi_range(i, left.size() - 1)
		var swap: OmenData = left[i]
		left[i] = left[j]
		left[j] = swap
	return left.slice(0, taken)
