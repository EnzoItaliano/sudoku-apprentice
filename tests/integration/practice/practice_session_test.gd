extends GdUnitTestSuite
## Integration tests for PracticeSession rules (hearts, judging, restart,
## completion). Integration because they read the real puzzle library, the
## technique ladder and practice.json from res://src/data.
## Ported from prototypes/practice-capture/verify_practice.gd.

const TECHNIQUE: String = "naked_pair"
const SETTINGS: Dictionary = {"hearts": 5, "puzzles_per_session": 2}


func _rng() -> RandomNumberGenerator:
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	return rng


func _session(settings: Dictionary = SETTINGS) -> PracticeSession:
	return PracticeSession.create(PuzzleLibrary.from_directory(), TechniqueDetector.from_file(),
			TECHNIQUE, settings, _rng())


func _wrong_digit(puzzle: Dictionary, cell: int) -> int:
	return (str(puzzle["solution"])[cell].to_int() % 9) + 1


func _first_empty(puzzle: Dictionary) -> int:
	return (puzzle["givens"] as String).find(".")


func _solve_current(s: PracticeSession) -> void:
	var p: Dictionary = s.current_puzzle()
	for c: int in BoardState.CELLS:
		if (p["givens"] as String)[c] == ".":
			s.place(c, str(p["solution"])[c].to_int())


func _count(s: PracticeSession, sig: Signal) -> Array[int]:
	var counter: Array[int] = [0]
	sig.connect(func() -> void: counter[0] += 1)
	return counter


func test_load_settings_default_file_returns_practice_json_values() -> void:
	# Arrange / Act
	var settings: Dictionary = PracticeSession.load_settings()

	# Assert
	assert_dict(settings).is_equal({"hearts": 5, "puzzles_per_session": 2})


func test_place_wrong_digit_costs_exactly_one_heart() -> void:
	# Arrange
	var s: PracticeSession = _session()
	var p: Dictionary = s.current_puzzle()
	var cell: int = _first_empty(p)

	# Act
	var v: PracticeSession.Verdict = s.place(cell, _wrong_digit(p, cell))

	# Assert
	assert_int(v).is_equal(PracticeSession.Verdict.WRONG)
	assert_int(s.hearts).is_equal(4)
	assert_int(s.puzzle_index).is_equal(0)
	assert_bool(s.has_entry(cell)).is_false()


func test_place_correct_digit_costs_no_heart_and_is_recorded() -> void:
	# Arrange
	var s: PracticeSession = _session()
	var p: Dictionary = s.current_puzzle()
	var cell: int = _first_empty(p)
	var sol: int = str(p["solution"])[cell].to_int()
	s.place(cell, _wrong_digit(p, cell))

	# Act
	var v: PracticeSession.Verdict = s.place(cell, sol)

	# Assert
	assert_int(v).is_equal(PracticeSession.Verdict.CORRECT)
	assert_int(s.hearts).is_equal(4)
	assert_bool(s.has_entry(cell)).is_true()
	assert_int(s.entry(cell)).is_equal(sol)


func test_place_on_given_cell_is_ignored_without_heart_loss() -> void:
	# Arrange
	var s: PracticeSession = _session()
	var p: Dictionary = s.current_puzzle()
	var given: int = (p["givens"] as String).find("1") if (p["givens"] as String).find("1") >= 0 else 0
	while (p["givens"] as String)[given] == ".":
		given += 1

	# Act
	var v: PracticeSession.Verdict = s.place(given, 1)

	# Assert
	assert_int(v).is_equal(PracticeSession.Verdict.IGNORED)
	assert_int(s.hearts).is_equal(5)


func test_clear_recorded_entry_unrecords_it() -> void:
	# Arrange
	var s: PracticeSession = _session()
	var p: Dictionary = s.current_puzzle()
	var cell: int = _first_empty(p)
	s.place(cell, str(p["solution"])[cell].to_int())

	# Act
	s.clear(cell)

	# Assert
	assert_bool(s.has_entry(cell)).is_false()
	assert_int(s.entry(cell)).is_equal(0)


func test_place_correct_digit_not_a_naked_single_is_accepted() -> void:
	# Arrange
	var s: PracticeSession = _session()
	var p: Dictionary = s.current_puzzle()
	var board: BoardState = BoardState.from_string(p["givens"])
	var hard_cell: int = -1
	for c: int in BoardState.CELLS:
		if board.values[c] == 0 and board.candidates[c] != (1 << (str(p["solution"])[c].to_int() - 1)):
			hard_cell = c
			break

	# Act
	var v: PracticeSession.Verdict = PracticeSession.Verdict.IGNORED
	if hard_cell >= 0:
		v = s.place(hard_cell, str(p["solution"])[hard_cell].to_int())

	# Assert
	assert_int(hard_cell).is_greater_equal(0)
	assert_int(v).is_equal(PracticeSession.Verdict.CORRECT)


func test_hint_costs_no_heart_and_is_not_stuck() -> void:
	# Arrange
	var s: PracticeSession = _session()
	var p: Dictionary = s.current_puzzle()
	var cell: int = _first_empty(p)
	s.place(cell, _wrong_digit(p, cell))
	var before: int = s.hearts

	# Act
	var step: Dictionary = s.hint()

	# Assert
	assert_int(s.hearts).is_equal(before)
	assert_bool(step["stuck"]).is_false()


func test_place_four_wrong_digits_leaves_one_heart_without_restart() -> void:
	# Arrange
	var r: PracticeSession = _session()
	var restarts: Array[int] = _count(r, r.session_restarted)
	var rp: Dictionary = r.current_puzzle()
	var rc: int = _first_empty(rp)

	# Act
	for i: int in 4:
		r.place(rc, _wrong_digit(rp, rc))

	# Assert
	assert_int(r.hearts).is_equal(1)
	assert_int(restarts[0]).is_equal(0)


func test_place_fifth_wrong_digit_restarts_with_full_hearts() -> void:
	# Arrange
	var r: PracticeSession = _session()
	var restarts: Array[int] = _count(r, r.session_restarted)
	var rp: Dictionary = r.current_puzzle()
	var rc: int = _first_empty(rp)
	for i: int in 4:
		r.place(rc, _wrong_digit(rp, rc))

	# Act
	r.place(rc, _wrong_digit(rp, rc))

	# Assert
	assert_int(restarts[0]).is_equal(1)
	assert_int(r.hearts).is_equal(5)
	assert_int(r.puzzle_index).is_equal(0)


func test_place_all_correct_on_puzzle_one_advances_to_puzzle_two() -> void:
	# Arrange
	var r2: PracticeSession = _session()

	# Act
	_solve_current(r2)

	# Assert
	assert_int(r2.puzzle_index).is_equal(1)
	assert_bool(r2.is_complete).is_false()


func test_place_restart_from_puzzle_two_resets_to_puzzle_one() -> void:
	# Arrange
	var r2: PracticeSession = _session()
	var flag: Array[int] = _count(r2, r2.session_restarted)
	_solve_current(r2)

	# Act
	for i: int in 5:
		var cell: int = _first_empty(r2.current_puzzle())
		r2.place(cell, _wrong_digit(r2.current_puzzle(), cell))

	# Assert
	assert_int(flag[0]).is_equal(1)
	assert_int(r2.hearts).is_equal(5)
	assert_int(r2.puzzle_index).is_equal(0)
	assert_bool(r2.has_entry(_first_empty(r2.current_puzzle()))).is_false()


func test_place_solving_all_puzzles_completes_session_once() -> void:
	# Arrange
	var r2: PracticeSession = _session()
	var done: Array[int] = _count(r2, r2.session_completed)

	# Act
	_solve_current(r2)
	_solve_current(r2)

	# Assert
	assert_bool(r2.is_complete).is_true()
	assert_int(done[0]).is_equal(1)


func test_create_puzzles_per_session_capped_at_library_size() -> void:
	# Arrange
	var available: int = PuzzleLibrary.from_directory().puzzles_for(TECHNIQUE).size()

	# Act
	var capped: PracticeSession = _session({"hearts": 5, "puzzles_per_session": 99})

	# Assert
	assert_int(available).is_less(99)
	assert_int(capped.puzzle_count()).is_equal(available)


func test_create_unknown_technique_returns_null_and_pushes_error() -> void:
	# Arrange
	var out: Array[PracticeSession] = []

	# Act
	await assert_error(func() -> void:
		out.append(PracticeSession.create(PuzzleLibrary.from_directory(), TechniqueDetector.from_file(),
				"no_such_technique", SETTINGS, _rng()))) \
			.is_push_error("Unknown technique or no puzzles for it: no_such_technique")

	# Assert
	assert_object(out[0]).is_null()


func test_clear_and_queries_out_of_range_cell_are_safe_noops() -> void:
	# Arrange
	var s: PracticeSession = _session()
	var p: Dictionary = s.current_puzzle()
	var cell: int = _first_empty(p)
	s.place(cell, str(p["solution"])[cell].to_int())

	# Act
	s.clear(-1)
	s.clear(BoardState.CELLS)

	# Assert
	assert_bool(s.has_entry(-1)).is_false()
	assert_bool(s.has_entry(BoardState.CELLS)).is_false()
	assert_int(s.entry(-1)).is_equal(0)
	assert_int(s.entry(BoardState.CELLS)).is_equal(0)
	assert_bool(s.has_entry(cell)).is_true()
