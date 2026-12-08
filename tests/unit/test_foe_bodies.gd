extends GutTest
## FoeBodies (P2.10): HP split, turn order, and the draw target.


func test_same_moment_tie_goes_to_the_higher_id_in_any_order() -> void:
	var bodies: FoeBodies = FoeBodies.new(200.0, 2)
	bodies.note_resolved(1, 5, 2.0)
	bodies.note_resolved(0, 4, 2.0)
	assert_eq(bodies.target, 1, "a lower id at the same moment does not win")
	bodies.note_resolved(0, 3, 2.5)
	assert_eq(bodies.target, 0, "a later moment always wins")


func test_turns_skip_a_fallen_body() -> void:
	var bodies: FoeBodies = FoeBodies.new(200.0, 2)
	assert_eq(bodies.take_turn(), 0)
	bodies.hit(1, 100.0)
	assert_eq([bodies.take_turn(), bodies.take_turn()], [0, 0])


func test_hit_returns_the_excess_and_retargets() -> void:
	var bodies: FoeBodies = FoeBodies.new(200.0, 2)
	assert_eq(bodies.hit(0, 40.0), -60.0)
	assert_eq(bodies.hit(0, 90.0), 30.0)
	assert_eq(bodies.hp, [0.0, 100.0] as Array[float])
	assert_eq(bodies.target, 1)
	assert_eq(bodies.total(), 100.0)


func test_a_fallen_body_cannot_become_the_target() -> void:
	var bodies: FoeBodies = FoeBodies.new(200.0, 2)
	bodies.hit(0, 100.0)
	bodies.note_resolved(0, 9, 5.0)
	assert_eq(bodies.target, 1)
