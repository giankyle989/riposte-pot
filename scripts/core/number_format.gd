class_name NumberFormat
extends RefCounted
## Short number format (ADR 0005): 3 significant figures, K/M/B/T/Qa/Qi, then scientific.
## Ki rounds down; foe HP rounds up, so the display never shows a kill that is not there.

const SUFFIXES: Array[String] = ["", "K", "M", "B", "T", "Qa", "Qi"]
const BASE: float = 1000.0  # not-tuning: thousands separator of the suffix system
const TEN: float = 10.0  # not-tuning: decimal base
const HUNDRED: float = 100.0  # not-tuning: decimal base
const EPSILON: float = 1e-9  # not-tuning: guards float noise before floor/ceil


static func short(value: float, round_up: bool = false) -> String:
	if value < 0.0:
		return "-" + short(-value, not round_up)
	var tier: int = 0
	var mantissa: float = value
	while mantissa >= BASE and tier < SUFFIXES.size() - 1:
		mantissa /= BASE
		tier += 1
	if mantissa >= BASE:
		return _scientific(value, round_up)
	var decimals: int = _decimals(tier, mantissa)
	var rounded: float = _round(mantissa, decimals, round_up)
	if rounded >= BASE:
		if tier == SUFFIXES.size() - 1:
			return _scientific(value, round_up)
		tier += 1
		rounded = _round(rounded / BASE, _decimals(tier, rounded / BASE), round_up)
		decimals = _decimals(tier, rounded)
	return _fixed(rounded, decimals) + SUFFIXES[tier]


static func _decimals(tier: int, mantissa: float) -> int:
	if tier == 0:
		return 0
	if mantissa < TEN:
		return 2  # not-tuning: three significant figures
	if mantissa < HUNDRED:
		return 1
	return 0


static func _round(mantissa: float, decimals: int, round_up: bool) -> float:
	var scale: float = pow(TEN, decimals)
	if round_up:
		return ceilf(mantissa * scale - EPSILON) / scale
	return floorf(mantissa * scale + EPSILON) / scale


static func _fixed(number: float, decimals: int) -> String:
	if decimals == 0:
		return str(int(number))
	return ("%." + str(decimals) + "f") % number


static func _scientific(value: float, round_up: bool) -> String:
	var exponent: int = int(floorf(log(value) / log(TEN) + EPSILON))
	var mantissa: float = _round(value / pow(TEN, exponent), 2, round_up)  # not-tuning: 3 sig figs
	if mantissa >= TEN:
		mantissa /= TEN
		exponent += 1
	return _fixed(mantissa, 2) + "e" + str(exponent)  # not-tuning: 3 sig figs
