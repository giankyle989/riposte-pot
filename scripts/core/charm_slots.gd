class_name CharmSlots
extends RefCounted
## The run's charms (P2.13): at most Tuning.CHARM_SLOTS, each held once. When the slots are
## full, a new charm either replaces one (replace) or is skipped (no call).

var items: Array[CharmData] = []


func is_full() -> bool:
	return items.size() >= Tuning.CHARM_SLOTS


func has(id: StringName) -> bool:
	return items.any(func(c: CharmData) -> bool: return c.id == id)


## Adds a charm to the next free slot. Refused (false) when full, null or already held.
func add(charm: CharmData) -> bool:
	if charm == null or is_full() or has(charm.id):
		return false
	items.append(charm)
	return true


## Takes the charm out of slot index (a rest removes one); null for a bad index.
func remove(index: int) -> CharmData:
	if index < 0 or index >= items.size():
		return null
	return items.pop_at(index)


## Puts a charm in slot index and returns the charm it removed. Refused (null) for a bad index,
## null, or a charm held in another slot.
func replace(index: int, charm: CharmData) -> CharmData:
	if charm == null or index < 0 or index >= items.size():
		return null
	for i: int in items.size():
		if i != index and items[i].id == charm.id:
			return null
	var old: CharmData = items[index]
	items[index] = charm
	return old
