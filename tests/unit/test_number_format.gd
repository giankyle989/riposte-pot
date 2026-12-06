extends GutTest


func test_small_values_show_whole_numbers() -> void:
	assert_eq(NumberFormat.short(0.0), "0")
	assert_eq(NumberFormat.short(12.5), "12")
	assert_eq(NumberFormat.short(999.9), "999")


func test_round_up_for_hp() -> void:
	assert_eq(NumberFormat.short(12.5, true), "13")
	assert_eq(NumberFormat.short(1201.0, true), "1.21K")
	assert_eq(NumberFormat.short(999.5, true), "1.00K")
	assert_eq(NumberFormat.short(999_999.0, true), "1.00M")


func test_three_significant_figures_round_down() -> void:
	assert_eq(NumberFormat.short(1234.0), "1.23K")
	assert_eq(NumberFormat.short(1999.0), "1.99K")
	assert_eq(NumberFormat.short(12_345.0), "12.3K")
	assert_eq(NumberFormat.short(123_456.0), "123K")
	assert_eq(NumberFormat.short(1_230_000.0), "1.23M")
	assert_eq(NumberFormat.short(1_200_000.0), "1.20M")


func test_suffixes_up_to_qi() -> void:
	assert_eq(NumberFormat.short(5.67e9), "5.67B")
	assert_eq(NumberFormat.short(1e12), "1.00T")
	assert_eq(NumberFormat.short(1e15), "1.00Qa")
	assert_eq(NumberFormat.short(1e18), "1.00Qi")


func test_scientific_after_qi() -> void:
	assert_eq(NumberFormat.short(1e21), "1.00e21")
	assert_eq(NumberFormat.short(3.456e100), "3.45e100")
	assert_eq(NumberFormat.short(1e300), "1.00e300")


func test_kill_display_never_lies() -> void:
	# Ki just below HP must not show a value at or above the HP display.
	var ki: String = NumberFormat.short(1_199_999.0)
	var hp: String = NumberFormat.short(1_200_000.0, true)
	assert_eq(ki, "1.19M")
	assert_eq(hp, "1.20M")
