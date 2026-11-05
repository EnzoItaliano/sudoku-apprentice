extends GdUnitTestSuite
## Tests for the offline solver (story 026): Solver validation and steps,
## StepExplainer templates, the stuck path with fill-by-search, and SolverSession
## navigation. Reads only the shipped res:// data (techniques, puzzle pool), as the
## practice tests do.

## "AI Escargot", published by Arto Inkala (2006) as one of the hardest sudokus; a
## classic hard-puzzle benchmark. Valid and unique, but after one hidden single
## the app's 10 techniques find nothing more, so the solver is stuck.
const STUCK_PUZZLE: String = "1....7.9..3..2...8..96..5....53..9...1..8...26....4...3......1..4......7..7...3.."
## Two 5s in row 1 (cells 0 and 4).
const CONFLICT_PUZZLE: String = "5...5............................................................................"
## Row 1 holds 1..8, so R1C9 must be 9, but R2C9 is a 9: no givens clash, no solution.
const NO_SOLUTION_PUZZLE: String = "12345678.........9..............................................................."
## An empty grid has many solutions.
const EMPTY_PUZZLE: String = "................................................................................."

var _old_locale: String


func before_test() -> void:
	_old_locale = TranslationServer.get_locale()
	TranslationServer.set_locale("en")


func after_test() -> void:
	TranslationServer.set_locale(_old_locale)


func _solver() -> Solver:
	return Solver.new(TechniqueDetector.from_file())


func _pool() -> Array[Dictionary]:
	var lib: PuzzleLibrary = PuzzleLibrary.from_directory()
	var out: Array[Dictionary] = []
	for tid: String in TechniqueDetector.KNOWN_IDS:
		out.append_array(lib.puzzles_for(tid))
	return out


func _first_of(technique: String) -> Dictionary:
	return PuzzleLibrary.from_directory().puzzles_for(technique)[0]


# "simple_chains_wrap" / "simple_chains_trap" for coloring steps, else the id.
func _step_type(step: Dictionary) -> String:
	if step["technique"] != "simple_chains":
		return step["technique"]
	var wrap: bool = (step["cells"] as Array).has(int(step["eliminations"][0]["cell"]))
	return "simple_chains_wrap" if wrap else "simple_chains_trap"


func test_solve_conflicting_givens_reports_conflict_cells() -> void:
	# Arrange
	var solver: Solver = _solver()

	# Act
	var result: Dictionary = solver.solve(CONFLICT_PUZZLE)

	# Assert
	assert_int(result["status"]).is_equal(Solver.Status.CONFLICT)
	assert_array(result["conflicts"]).is_equal([0, 4])
	assert_array(result["steps"]).is_empty()


func test_solve_no_solution_returns_no_solution_and_no_steps() -> void:
	# Arrange
	var solver: Solver = _solver()

	# Act
	var result: Dictionary = solver.solve(NO_SOLUTION_PUZZLE)

	# Assert
	assert_int(result["status"]).is_equal(Solver.Status.NO_SOLUTION)
	assert_array(result["conflicts"]).is_empty()
	assert_array(result["steps"]).is_empty()


func test_solve_multiple_solutions_returns_multiple_and_no_steps() -> void:
	# Arrange
	var solver: Solver = _solver()

	# Act
	var result: Dictionary = solver.solve(EMPTY_PUZZLE)

	# Assert
	assert_int(result["status"]).is_equal(Solver.Status.MULTIPLE_SOLUTIONS)
	assert_array(result["steps"]).is_empty()


func test_solve_malformed_text_returns_malformed() -> void:
	# Arrange
	var solver: Solver = _solver()

	# Act / Assert
	assert_int(solver.solve("123")["status"]).is_equal(Solver.Status.MALFORMED)
	assert_int(solver.solve(EMPTY_PUZZLE.substr(1) + "x")["status"]).is_equal(Solver.Status.MALFORMED)


func test_solve_zeros_read_as_empty_cells() -> void:
	# Arrange
	var puzzle: Dictionary = _first_of("naked_single")
	var with_zeros: String = (puzzle["givens"] as String).replace(".", "0")

	# Act
	var result: Dictionary = _solver().solve(with_zeros)

	# Assert
	assert_int(result["status"]).is_equal(Solver.Status.SOLVED)
	assert_str(result["givens"]).is_equal(puzzle["givens"])


func test_solve_every_pool_puzzle_steps_are_correct_and_explained() -> void:
	# Arrange
	var solver: Solver = _solver()
	var explainer := StepExplainer.new()
	var wrong: Array[String] = []
	var seen_types: Array[String] = []

	# Act: one pass over the whole pool
	for puzzle: Dictionary in _pool():
		var solution: String = puzzle["solution"]
		var result: Dictionary = solver.solve(puzzle["givens"])
		if result["status"] != Solver.Status.SOLVED or result["grid"] != solution:
			wrong.append("%s not solved to its solution" % puzzle["id"])
			continue
		for step: Dictionary in result["steps"]:
			var text: String = step["explanation"]
			if not seen_types.has(_step_type(step)):
				seen_types.append(_step_type(step))
			if step["trial"] or step["name"] == "" or text == "":
				wrong.append("%s: %s step lacks name or explanation" % [puzzle["id"], step["technique"]])
			for cell: int in step["cells"]:
				if not text.contains(explainer.cell_name(cell)):
					wrong.append("%s: %s text misses a pattern cell" % [puzzle["id"], step["technique"]])
			for p: Dictionary in step["placements"]:
				if str(p["digit"]) != solution[p["cell"]]:
					wrong.append("%s: placement %s" % [puzzle["id"], p])
				if not text.contains(str(p["digit"])):
					wrong.append("%s: text misses the placed digit" % puzzle["id"])
			for e: Dictionary in step["eliminations"]:
				if str(e["digit"]) == solution[e["cell"]]:
					wrong.append("%s: elimination removes the solution digit %s" % [puzzle["id"], e])
				if not text.contains(explainer.cell_name(e["cell"])) or not text.contains(str(e["digit"])):
					wrong.append("%s: %s text misses an eliminated cell or digit" % [puzzle["id"], step["technique"]])

	# Assert
	assert_array(wrong).is_empty()
	for tid: String in TechniqueDetector.KNOWN_IDS:
		if tid != "simple_chains":
			assert_array(seen_types).contains([tid])
	assert_array(seen_types).contains(["simple_chains_wrap", "simple_chains_trap"])


func test_explain_pt_br_locale_translates_every_step_type() -> void:
	# Arrange: the first pool puzzle of each technique, solved in English then pt_BR
	var solver: Solver = _solver()
	var english: Dictionary = {}
	for tid: String in TechniqueDetector.KNOWN_IDS:
		for step: Dictionary in solver.solve(_first_of(tid)["givens"])["steps"]:
			english[_step_type(step)] = step["explanation"]
	TranslationServer.set_locale("pt_BR")

	# Act
	var translated: Dictionary = {}
	for tid: String in TechniqueDetector.KNOWN_IDS:
		for step: Dictionary in solver.solve(_first_of(tid)["givens"])["steps"]:
			translated[_step_type(step)] = step["explanation"]

	# Assert: same step types, every text differs from English and names cells as "L#C#"
	assert_array(translated.keys()).contains_exactly_in_any_order(english.keys())
	for key: String in translated:
		assert_str(translated[key]).is_not_equal(english[key])
		assert_bool(RegEx.create_from_string("L\\dC\\d").search(translated[key]) != null).is_true()
	assert_str(StepExplainer.new().trial_text()).is_equal("Encontrado por tentativa, sem explicação.")


func test_explain_names_cells_and_units_as_players_read_them() -> void:
	# Arrange
	var explainer := StepExplainer.new()

	# Act / Assert: cell 22 is row 3, column 5; units 0, 13, 26 are row 1, column 5, box 9
	assert_str(explainer.cell_name(22)).is_equal("R3C5")
	assert_str(explainer.unit_name(0)).is_equal("row 1")
	assert_str(explainer.unit_name(13)).is_equal("column 5")
	assert_str(explainer.unit_name(26)).is_equal("box 9")


func test_solve_stuck_puzzle_marks_stuck_and_keeps_steps() -> void:
	# Arrange
	var solver: Solver = _solver()

	# Act
	var result: Dictionary = solver.solve(STUCK_PUZZLE)

	# Assert
	assert_int(SolutionCounter.count(STUCK_PUZZLE, 2)).is_equal(1)
	assert_int(result["status"]).is_equal(Solver.Status.STUCK)
	assert_array(result["steps"]).is_not_empty()
	assert_bool((result["grid"] as String).contains(".")).is_true()


func test_fill_rest_stuck_puzzle_marks_trial_cells_and_matches_unique_solution() -> void:
	# Arrange
	var solver: Solver = _solver()
	var result: Dictionary = solver.solve(STUCK_PUZZLE)
	var board: BoardState = BoardState.from_string(result["grid"])
	var empty_before: int = (result["grid"] as String).count(".")

	# Act
	var rest: Array[Dictionary] = solver.fill_rest(result)

	# Assert: one trial step per empty cell, then the grid is a solution of the
	# givens; with exactly one solution it is THE solution
	assert_int(rest.size()).is_equal(empty_before)
	for step: Dictionary in rest:
		assert_bool(step["trial"]).is_true()
		assert_str(step["explanation"]).is_equal("Found by trial, no explanation.")
		board.place(step["placements"][0]["cell"], step["placements"][0]["digit"])
	assert_bool(board.is_solved()).is_true()
	for cell: int in BoardState.CELLS:
		if STUCK_PUZZLE[cell] != ".":
			assert_str(str(board.values[cell])).is_equal(STUCK_PUZZLE[cell])
	assert_int(SolutionCounter.count(STUCK_PUZZLE, 2)).is_equal(1)
	assert_int(result["status"]).is_equal(Solver.Status.STUCK)


func test_fill_rest_solved_puzzle_returns_nothing() -> void:
	# Arrange
	var solver: Solver = _solver()
	var result: Dictionary = solver.solve(_first_of("naked_single")["givens"])

	# Act / Assert
	assert_array(solver.fill_rest(result)).is_empty()


func test_session_forward_and_back_move_through_the_steps() -> void:
	# Arrange
	var solver: Solver = _solver()
	var puzzle: Dictionary = _first_of("x_wing")
	var session := SolverSession.new(solver, solver.solve(puzzle["givens"]))
	var last: int = session.step_count()

	# Act / Assert
	assert_int(session.position).is_equal(0)
	assert_bool(session.back()).is_false()
	assert_dict(session.current_step()).is_empty()
	assert_bool(session.forward()).is_true()
	assert_bool(session.forward()).is_true()
	assert_int(session.position).is_equal(2)
	assert_bool(is_same(session.current_step(), session.result["steps"][1])).is_true()
	assert_bool(session.back()).is_true()
	assert_int(session.position).is_equal(1)
	assert_bool(session.go_to(last)).is_true()
	assert_bool(session.forward()).is_false()
	assert_int(session.position).is_equal(last)
	assert_str(session.board().to_string_81()).is_equal(puzzle["solution"])


func test_session_board_at_matches_replaying_the_steps() -> void:
	# Arrange
	var solver: Solver = _solver()
	var puzzle: Dictionary = _first_of("hidden_pair")
	var session := SolverSession.new(solver, solver.solve(puzzle["givens"]))
	var replay: BoardState = BoardState.from_string(puzzle["givens"])
	var detector: TechniqueDetector = TechniqueDetector.from_file()

	# Act / Assert: values and candidates equal a manual replay at every position
	for i: int in session.step_count() + 1:
		var shown: BoardState = session.board_at(i)
		assert_array(shown.values).is_equal(replay.values)
		assert_array(shown.candidates).is_equal(replay.candidates)
		if i < session.step_count():
			detector.apply_step(replay, session.step(i))
	assert_object(session.board_at(session.step_count() + 1)).is_null()


func test_session_steps_are_computed_once_and_boards_are_copies() -> void:
	# Arrange
	var solver: Solver = _solver()
	var result: Dictionary = solver.solve(_first_of("naked_pair")["givens"])
	var session := SolverSession.new(solver, result)

	# Act
	session.board_at(0).place(0, 1)
	session.go_to(session.step_count())
	session.go_to(0)

	# Assert: the session serves the solve result's own steps and copies of its boards
	assert_bool(is_same(session.result["steps"], result["steps"])).is_true()
	for i: int in session.step_count():
		assert_bool(is_same(session.step(i), result["steps"][i])).is_true()
	assert_str(session.board_at(0).to_string_81()).is_equal(result["givens"])


func test_session_show_rest_appends_trial_steps_once() -> void:
	# Arrange
	var solver: Solver = _solver()
	var session := SolverSession.new(solver, solver.solve(STUCK_PUZZLE))
	var found: int = session.step_count()

	# Act
	var added: int = session.show_rest()
	var added_again: int = session.show_rest()

	# Assert
	assert_bool(session.is_stuck()).is_true()
	assert_int(added).is_greater(0)
	assert_int(added_again).is_equal(0)
	assert_int(session.step_count()).is_equal(found + added)
	assert_bool(session.step(found - 1)["trial"]).is_false()
	assert_bool(session.step(found)["trial"]).is_true()
	assert_bool(session.go_to(session.step_count())).is_true()
	assert_bool(session.board().is_solved()).is_true()
