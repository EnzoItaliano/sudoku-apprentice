extends GdUnitTestSuite
## Checks the shipped drill files in src/data/drills/ (story 040): every
## technique has enough valid states for a session, and in each state the
## technique really is the next logical step.

const MIN_DRILLS: int = 5


func _ladder() -> Array[Dictionary]:
	return TechniqueDetector.from_file().techniques


func test_every_technique_has_at_least_five_drill_states() -> void:
	# Arrange
	var counts: Dictionary = {}

	# Act
	for t: Dictionary in _ladder():
		counts[t["id"]] = DrillSession.load_drills(t["id"]).size()

	# Assert
	for id: String in counts:
		assert_int(counts[id]).override_failure_message("%s has %d drills" % [id, counts[id]]) \
				.is_greater_equal(MIN_DRILLS)
	assert_int(counts.size()).is_equal(TechniqueDetector.KNOWN_IDS.size())


func test_every_technique_has_enough_drills_for_a_session() -> void:
	# Arrange
	var per_session: int = int(DrillSession.load_settings()["drills_per_session"])

	# Act / Assert
	for t: Dictionary in _ladder():
		assert_int(DrillSession.load_drills(t["id"]).size()).is_greater_equal(per_session)


func test_every_drill_state_has_its_technique_as_next_step() -> void:
	# Arrange
	var detector: TechniqueDetector = TechniqueDetector.from_file()
	var wrong: Array[String] = []

	# Act
	for t: Dictionary in _ladder():
		for drill: Dictionary in DrillSession.load_drills(t["id"]):
			var board: BoardState = BoardState.from_string(drill["values"])
			board.candidates = drill["candidates"]
			var step: Dictionary = detector.next_step(board, int(t["level"]))
			if step["stuck"] or step["technique"] != t["id"]:
				wrong.append(drill["id"])

	# Assert
	assert_array(wrong).is_empty()


func test_drill_ids_are_unique() -> void:
	# Arrange
	var seen: Dictionary = {}
	var repeated: Array[String] = []

	# Act
	for t: Dictionary in _ladder():
		for drill: Dictionary in DrillSession.load_drills(t["id"]):
			if seen.has(drill["id"]):
				repeated.append(drill["id"])
			seen[drill["id"]] = true

	# Assert
	assert_array(repeated).is_empty()


func test_parse_drills_rejects_a_candidate_the_givens_rule_out() -> void:
	# Arrange: cell 1 of this row already holds 1 in cell 0.
	var values: String = "1" + ".".repeat(80)
	var candidates: Array[String] = []
	for cell: int in BoardState.CELLS:
		candidates.append("" if cell == 0 else "123456789")
	var data: Dictionary = {"technique": "x_wing", "drills": [
			{"id": "t-1", "source": "t", "values": values, "candidates": candidates}]}
	var out: Array = []

	# Act
	await assert_error(func() -> void: out.append(DrillSession.parse_drills(data, "x_wing"))) \
			.is_push_error("Drill t-1 has invalid candidates in cell 1")

	# Assert
	assert_array(out[0]).is_empty()


func test_parse_drills_rejects_another_technique() -> void:
	# Arrange
	var data: Dictionary = {"technique": "swordfish", "drills": []}
	var out: Array = []

	# Act
	await assert_error(func() -> void: out.append(DrillSession.parse_drills(data, "x_wing"))) \
			.is_push_error("Drill file is not a drill set for x_wing")

	# Assert
	assert_array(out[0]).is_empty()
