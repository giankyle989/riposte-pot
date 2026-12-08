class_name MerchantStock
extends RefCounted
## A merchant's stock (P2.19): the charms and omens drawn on entering the stop, each sold once
## (no restock), plus unlimited heals. Every buy rule lives here: a buy checks everything first,
## then changes the slots and marks the item sold, and returns the gold to pay, or -1 when
## refused (nothing changes). The caller only takes the gold. A stop is entered once per run,
## so the stock lives as long as the merchant screen.

const SOLD: String = "Sold"
const POOR: String = "Not enough gold"
const FULL_HP: String = "HP is full"

var charms: Array[CharmData] = []
var omens: Array[OmenData] = []
var charm_sold: Array[bool] = []
var omen_sold: Array[bool] = []


func _init(stock_charms: Array[CharmData], stock_omens: Array[OmenData]) -> void:
	charms = stock_charms.duplicate()
	omens = stock_omens.duplicate()
	for charm: CharmData in charms:
		charm_sold.append(false)
	for omen: OmenData in omens:
		omen_sold.append(false)


## Why charm i cannot be bought with gold ("" when it can, slots aside).
func charm_block(i: int, gold: int) -> String:
	if i < 0 or i >= charms.size() or charm_sold[i]:
		return SOLD
	return POOR if gold < charms[i].price else ""


func omen_block(i: int, gold: int) -> String:
	if i < 0 or i >= omens.size() or omen_sold[i]:
		return SOLD
	return POOR if gold < Tuning.OMEN_PRICE else ""


func heal_block(gold: int, hp: int, max_hp: int) -> String:
	if hp >= max_hp:
		return FULL_HP
	return POOR if gold < Tuning.HEAL_PRICE else ""


func can_buy_charm(i: int, gold: int) -> bool:
	return charm_block(i, gold) == ""


func can_buy_omen(i: int, gold: int) -> bool:
	return omen_block(i, gold) == ""


func can_heal(gold: int, hp: int, max_hp: int) -> bool:
	return heal_block(gold, hp, max_hp) == ""


## Buys charm i into slots: added to a free slot (replace_index -1) or replacing that slot.
func buy_charm(i: int, slots: CharmSlots, replace_index: int, gold: int) -> int:
	if not can_buy_charm(i, gold):
		return -1
	var placed: bool = (
		slots.add(charms[i])
		if replace_index < 0
		else slots.replace(replace_index, charms[i]) != null
	)
	if not placed:
		return -1
	charm_sold[i] = true
	return charms[i].price


## Buys omen i into slots: added to a free slot (replace_index -1) or replacing that slot.
func buy_omen(i: int, slots: OmenSlots, replace_index: int, gold: int) -> int:
	if not can_buy_omen(i, gold):
		return -1
	var placed: bool = (
		slots.add(omens[i]) if replace_index < 0 else slots.replace(replace_index, omens[i]) != null
	)
	if not placed:
		return -1
	omen_sold[i] = true
	return Tuning.OMEN_PRICE


## A heal: the gold to pay, or -1. The caller adds Tuning.HEAL_HP, capped at max HP.
func buy_heal(gold: int, hp: int, max_hp: int) -> int:
	return Tuning.HEAL_PRICE if can_heal(gold, hp, max_hp) else -1
