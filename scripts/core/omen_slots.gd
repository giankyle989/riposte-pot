class_name OmenSlots
extends RefCounted
## The run's held omens (P2.17): at most Tuning.OMEN_SLOTS. Omens are consumables, so the same
## omen may be held twice. When full, a new omen replaces one (replace) or is skipped (no call).

var items: Array[OmenData] = []


func is_full() -> bool:
	return items.size() >= Tuning.OMEN_SLOTS


## Adds an omen to the next free slot. Refused (false) when full or null.
func add(omen: OmenData) -> bool:
	if omen == null or is_full():
		return false
	items.append(omen)
	return true


## Puts an omen in slot index and returns the one discarded; null for a bad index or null.
func replace(index: int, omen: OmenData) -> OmenData:
	if omen == null or index < 0 or index >= items.size():
		return null
	var old: OmenData = items[index]
	items[index] = omen
	return old


## Takes the omen out of slot index (to arm or discard it); null for a bad index.
func remove(index: int) -> OmenData:
	if index < 0 or index >= items.size():
		return null
	return items.pop_at(index)
