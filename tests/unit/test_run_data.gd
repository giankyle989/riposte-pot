extends GutTest
## Run content data (P2.1): blades, charms, omens and act maps load as typed Resources.

const KATANA_PATH: String = "res://data/blades/katana.tres"


func test_katana_loads_as_blade_data() -> void:
	var katana: BladeData = load(KATANA_PATH) as BladeData
	assert_not_null(katana, "katana.tres is a BladeData")


func test_katana_is_the_baseline_blade() -> void:
	var katana: BladeData = load(KATANA_PATH) as BladeData
	assert_eq(katana.id, &"katana")
	assert_eq(katana.display_name, "Katana")
	assert_eq(katana.draw_splits, 1, "one strike for the whole pot")
	assert_eq(katana.draw_mult, 1.0)
	assert_eq(katana.window_mult, 1.0)
	assert_eq(katana.ki_growth_mult, 1.0)
	assert_eq(katana.ki_decay_rate, 0.0)


func test_new_blade_defaults_change_nothing() -> void:
	var blade: BladeData = BladeData.new()
	assert_eq(blade.draw_splits, 1)
	assert_eq(blade.draw_mult, 1.0)
	assert_eq(blade.window_mult, 1.0)
	assert_eq(blade.ki_growth_mult, 1.0)
	assert_eq(blade.ki_decay_rate, 0.0)


func test_charm_has_identity_and_price() -> void:
	var charm: CharmData = CharmData.new()
	charm.id = &"test_charm"
	charm.price = 50
	assert_eq(charm.id, &"test_charm")
	assert_eq(charm.price, 50)
	assert_eq(charm.display_name, "")


func test_omen_has_identity() -> void:
	var omen: OmenData = OmenData.new()
	omen.id = &"test_omen"
	assert_eq(omen.id, &"test_omen")
	assert_eq(omen.description, "")


func test_act_map_defaults_match_run_structure() -> void:
	var act: ActMapData = ActMapData.new()
	assert_eq(act.columns, 6)
	assert_eq(act.lanes_min, 2)
	assert_eq(act.lanes_max, 3)
	assert_null(act.boss)
	assert_eq(act.duel_foes.size(), 0)
	assert_eq(act.elite_foes.size(), 0)


func test_act_map_holds_foe_data() -> void:
	var act: ActMapData = ActMapData.new()
	var ronin: FoeData = load("res://data/foes/ronin.tres") as FoeData
	act.duel_foes.append(ronin)
	assert_eq(act.duel_foes[0].display_name, "Ronin")
