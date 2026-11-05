extends GdUnitTestSuite
## Integration test (reads src/data/lessons/*.json from disk): verifies every lesson
## against the real TechniqueDetector. Ported from prototypes/lesson-capture/verify_lessons.gd.
## Each lesson is its own parameterized case, so a failure names the lesson id.

const LESSONS_DIR: String = "res://src/data/lessons/"


func _load_lesson(id: String) -> Dictionary:
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(LESSONS_DIR + id + ".json"))
	return parsed as Dictionary


func _level_of(detector: TechniqueDetector, id: String) -> int:
	for t: Dictionary in detector.techniques:
		if t["id"] == id:
			return int(t["level"])
	return -1


## Board with the lesson's candidate masks applied (when the lesson defines them).
func _lesson_board(lesson: Dictionary) -> BoardState:
	var board: BoardState = BoardState.from_string(lesson["board"])
	if lesson.has("candidates"):
		for cell: int in 81:
			var mask: int = 0
			for ch: String in (lesson["candidates"][cell] as String):
				mask |= 1 << (ch.to_int() - 1)
			board.candidates[cell] = mask
	return board


func _solutions(lesson: Dictionary) -> Array[BoardState]:
	var sols: Array[BoardState] = []
	_solve(BoardState.from_string(lesson["board"]), sols)
	return sols


func _next_step(id: String, board: BoardState) -> Dictionary:
	var detector: TechniqueDetector = TechniqueDetector.from_file()
	return detector.next_step(board, _level_of(detector, id))


func _solve(b: BoardState, out: Array[BoardState]) -> void:
	if out.size() >= 2:
		return
	var best: int = -1
	var best_n: int = 10
	for cell: int in 81:
		if b.values[cell] == 0:
			var n: int = TechniqueDetector._popcount(b.candidates[cell])
			if n < best_n:
				best_n = n
				best = cell
	if best == -1:
		out.append(b)
		return
	for d: int in range(1, 10):
		if b.has_candidate(best, d):
			var c: BoardState = b.copy()
			c.place(best, d)
			if c.is_valid():
				_solve(c, out)


func test_lesson_files_match_ladder_one_to_one() -> void:
	# Arrange
	var detector: TechniqueDetector = TechniqueDetector.from_file()
	var ladder_ids: Array[String] = []
	for t: Dictionary in detector.techniques:
		ladder_ids.append(t["id"])
	ladder_ids.sort()
	var files: Array[String] = []
	for f: String in DirAccess.get_files_at(LESSONS_DIR):
		if f.ends_with(".json"):
			files.append(f.trim_suffix(".json"))
	files.sort()
	# Act
	var matches: bool = files == ladder_ids
	# Assert
	assert_bool(matches).override_failure_message("lesson files %s != ladder %s" % [files, ladder_ids]).is_true()


func test_technique_field_matches_file_id(id: String, test_parameters := [["hidden_pair"], ["hidden_single"], ["naked_pair"], ["naked_single"], ["naked_triple"], ["pointing_pair"], ["simple_chains"], ["swordfish"], ["x_wing"], ["xy_wing"]]) -> void:
	# Arrange
	var lesson: Dictionary = _load_lesson(id)
	# Act
	var technique: String = lesson["technique"]
	# Assert
	assert_str(technique).is_equal(id)


func test_board_has_a_solution(id: String, test_parameters := [["hidden_pair"], ["hidden_single"], ["naked_pair"], ["naked_single"], ["naked_triple"], ["pointing_pair"], ["simple_chains"], ["swordfish"], ["x_wing"], ["xy_wing"]]) -> void:
	# Arrange
	var lesson: Dictionary = _load_lesson(id)
	# Act
	var sols: Array[BoardState] = _solutions(lesson)
	# Assert
	assert_int(sols.size()).is_greater_equal(1)


func test_empty_cells_keep_solution_digit_as_candidate(id: String, test_parameters := [["hidden_pair"], ["hidden_single"], ["naked_pair"], ["naked_single"], ["naked_triple"], ["pointing_pair"], ["simple_chains"], ["swordfish"], ["x_wing"], ["xy_wing"]]) -> void:
	# Arrange
	var lesson: Dictionary = _load_lesson(id)
	var board: BoardState = _lesson_board(lesson)
	var sols: Array[BoardState] = _solutions(lesson)
	assert_int(sols.size()).is_greater_equal(1)
	if sols.is_empty():
		return
	var solution: PackedInt32Array = sols[0].values
	# Act
	var lost: Array[int] = []
	for cell: int in 81:
		if board.values[cell] == 0 and not board.has_candidate(cell, solution[cell]):
			lost.append(cell)
	# Assert
	assert_array(lost).override_failure_message("cells lost their solution digit: %s" % [lost]).is_empty()


func test_next_step_returns_lesson_technique(id: String, test_parameters := [["hidden_pair"], ["hidden_single"], ["naked_pair"], ["naked_single"], ["naked_triple"], ["pointing_pair"], ["simple_chains"], ["swordfish"], ["x_wing"], ["xy_wing"]]) -> void:
	# Arrange
	var board: BoardState = _lesson_board(_load_lesson(id))
	# Act
	var step: Dictionary = _next_step(id, board)
	# Assert
	assert_bool(step["stuck"]).is_false()
	assert_str(step.get("technique", "stuck")).is_equal(id)


func test_answer_is_one_of_step_moves(id: String, test_parameters := [["hidden_pair"], ["hidden_single"], ["naked_pair"], ["naked_single"], ["naked_triple"], ["pointing_pair"], ["simple_chains"], ["swordfish"], ["x_wing"], ["xy_wing"]]) -> void:
	# Arrange
	var lesson: Dictionary = _load_lesson(id)
	var board: BoardState = _lesson_board(lesson)
	var ans: Dictionary = lesson["answer"]
	var cell: int = int(ans["cell"])
	var digit: int = int(ans["digit"])
	# Act
	var step: Dictionary = _next_step(id, board)
	var in_step: bool = false
	if ans["type"] == "place":
		for p: Dictionary in step["placements"]:
			in_step = in_step or (p["cell"] == cell and p["digit"] == digit)
	else:
		for e: Dictionary in step["eliminations"]:
			in_step = in_step or (e["cell"] == cell and e["digit"] == digit)
	# Assert
	assert_bool(in_step).override_failure_message("answer is not one of the step's moves").is_true()


func test_answer_agrees_with_solution(id: String, test_parameters := [["hidden_pair"], ["hidden_single"], ["naked_pair"], ["naked_single"], ["naked_triple"], ["pointing_pair"], ["simple_chains"], ["swordfish"], ["x_wing"], ["xy_wing"]]) -> void:
	# Arrange
	var lesson: Dictionary = _load_lesson(id)
	var sols: Array[BoardState] = _solutions(lesson)
	assert_int(sols.size()).is_greater_equal(1)
	if sols.is_empty():
		return
	var solution: PackedInt32Array = sols[0].values
	var ans: Dictionary = lesson["answer"]
	var cell: int = int(ans["cell"])
	var digit: int = int(ans["digit"])
	# Act
	var agrees: bool = solution[cell] == digit if ans["type"] == "place" else solution[cell] != digit
	# Assert
	assert_bool(agrees).override_failure_message("answer %s contradicts the solution" % [ans]).is_true()


func test_step_eliminations_never_remove_solution_digit(id: String, test_parameters := [["hidden_pair"], ["hidden_single"], ["naked_pair"], ["naked_single"], ["naked_triple"], ["pointing_pair"], ["simple_chains"], ["swordfish"], ["x_wing"], ["xy_wing"]]) -> void:
	# Arrange
	var lesson: Dictionary = _load_lesson(id)
	var board: BoardState = _lesson_board(lesson)
	var sols: Array[BoardState] = _solutions(lesson)
	assert_int(sols.size()).is_greater_equal(1)
	if sols.is_empty():
		return
	var solution: PackedInt32Array = sols[0].values
	# Act
	var step: Dictionary = _next_step(id, board)
	var bad: Array[Dictionary] = []
	if lesson["answer"]["type"] != "place":
		for e: Dictionary in step["eliminations"]:
			if solution[e["cell"]] == e["digit"]:
				bad.append(e)
	# Assert
	assert_array(bad).override_failure_message("eliminations remove solution digits: %s" % [bad]).is_empty()


func test_answer_type_matches_step_type(id: String, test_parameters := [["hidden_pair"], ["hidden_single"], ["naked_pair"], ["naked_single"], ["naked_triple"], ["pointing_pair"], ["simple_chains"], ["swordfish"], ["x_wing"], ["xy_wing"]]) -> void:
	# Arrange
	var lesson: Dictionary = _load_lesson(id)
	var board: BoardState = _lesson_board(lesson)
	# Act
	var step: Dictionary = _next_step(id, board)
	# Assert
	assert_bool(lesson["answer"]["type"] == "place").is_equal(step["placements"].size() > 0)


func test_pattern_cells_equal_step_cells(id: String, test_parameters := [["hidden_pair"], ["hidden_single"], ["naked_pair"], ["naked_single"], ["naked_triple"], ["pointing_pair"], ["simple_chains"], ["swordfish"], ["x_wing"], ["xy_wing"]]) -> void:
	# Arrange
	var lesson: Dictionary = _load_lesson(id)
	var board: BoardState = _lesson_board(lesson)
	var pat_cells: Array = []
	for c: Variant in lesson["pattern"]["cells"]:
		pat_cells.append(int(c))
	# Act
	var step: Dictionary = _next_step(id, board)
	var a: Array = pat_cells.duplicate()
	var b: Array = (step["cells"] as Array).duplicate()
	a.sort()
	b.sort()
	# Assert
	assert_array(a).is_equal(b)


func test_pattern_candidates_are_inside_pattern_and_real(id: String, test_parameters := [["hidden_pair"], ["hidden_single"], ["naked_pair"], ["naked_single"], ["naked_triple"], ["pointing_pair"], ["simple_chains"], ["swordfish"], ["x_wing"], ["xy_wing"]]) -> void:
	# Arrange
	var lesson: Dictionary = _load_lesson(id)
	var board: BoardState = _lesson_board(lesson)
	var pat_cells: Array = []
	for c: Variant in lesson["pattern"]["cells"]:
		pat_cells.append(int(c))
	# Act
	var outside: Array[Dictionary] = []
	var not_real: Array[Dictionary] = []
	for m: Dictionary in lesson["pattern"]["candidates"]:
		if not pat_cells.has(int(m["cell"])):
			outside.append(m)
		if not board.has_candidate(int(m["cell"]), int(m["digit"])):
			not_real.append(m)
	# Assert
	assert_array(outside).override_failure_message("pattern candidates outside pattern cells: %s" % [outside]).is_empty()
	assert_array(not_real).override_failure_message("pattern candidates not real: %s" % [not_real]).is_empty()


func test_pattern_has_candidates(id: String, test_parameters := [["hidden_pair"], ["hidden_single"], ["naked_pair"], ["naked_single"], ["naked_triple"], ["pointing_pair"], ["simple_chains"], ["swordfish"], ["x_wing"], ["xy_wing"]]) -> void:
	# Arrange
	var lesson: Dictionary = _load_lesson(id)
	# Act
	var count: int = (lesson["pattern"]["candidates"] as Array).size()
	# Assert
	assert_int(count).is_greater(0)


func test_explain_has_at_most_two_cards(id: String, test_parameters := [["hidden_pair"], ["hidden_single"], ["naked_pair"], ["naked_single"], ["naked_triple"], ["pointing_pair"], ["simple_chains"], ["swordfish"], ["x_wing"], ["xy_wing"]]) -> void:
	# Arrange
	var lesson: Dictionary = _load_lesson(id)
	# Act
	var cards: int = (lesson["explain"] as Array).size()
	# Assert
	assert_int(cards).is_less_equal(2)
