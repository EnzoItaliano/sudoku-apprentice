extends GdUnitTestSuite
## Tests for PracticeSession.hint() with the player's pencil notes (story 014).
## Uses the real puzzle library with a fixed seed, so every run sees the same puzzle.

const TECHNIQUE: String = "naked_pair"
## With seed 7 the first elimination step of this puzzle set has 4 targets.
const MULTI_TARGET_TECHNIQUE: String = "hidden_pair"
const SETTINGS: Dictionary = {"hearts": 5, "puzzles_per_session": 2}
const FULL: int = BoardState.ALL_CANDIDATES


func _session(technique: String = TECHNIQUE) -> PracticeSession:
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	return PracticeSession.create(PuzzleLibrary.from_directory(), TechniqueDetector.from_file(),
			technique, SETTINGS, rng)


# Plays the placement hints (they cost no heart) until the next hint is an elimination step.
func _session_at_elimination_step(technique: String = TECHNIQUE) -> PracticeSession:
	var s: PracticeSession = _session(technique)
	for _i: int in BoardState.CELLS:
		var step: Dictionary = s.hint()
		if step["stuck"] or not (step["eliminations"] as Array).is_empty():
			break
		for p: Dictionary in step["placements"]:
			s.place(int(p["cell"]), int(p["digit"]))
	return s


func _full_notes() -> PackedInt32Array:
	var notes := PackedInt32Array()
	notes.resize(BoardState.CELLS)
	notes.fill(FULL)
	return notes


func _bit(digit: int) -> int:
	return 1 << (digit - 1)


func _same_target(a: Dictionary, b: Dictionary) -> bool:
	return int(a["cell"]) == int(b["cell"]) and int(a["digit"]) == int(b["digit"])


func test_hint_without_notes_is_the_plain_elimination_step() -> void:
	# Arrange
	var s: PracticeSession = _session_at_elimination_step()

	# Act
	var plain: Dictionary = s.hint()
	var with_full_notes: Dictionary = s.hint(_full_notes())

	# Assert
	assert_bool(plain["stuck"]).is_false()
	assert_array(plain["eliminations"]).is_not_empty()
	assert_dict(with_full_notes).is_equal(plain)


func test_hint_with_wrong_size_notes_ignores_them() -> void:
	# Arrange
	var s: PracticeSession = _session_at_elimination_step()

	# Act
	var step: Dictionary = s.hint(PackedInt32Array([1, 2, 3]))

	# Assert
	assert_dict(step).is_equal(s.hint())


func test_hint_moves_on_when_notes_already_removed_every_target() -> void:
	# Arrange
	var s: PracticeSession = _session_at_elimination_step()
	var first: Dictionary = s.hint()
	var notes: PackedInt32Array = _full_notes()
	for e: Dictionary in first["eliminations"]:
		notes[int(e["cell"])] &= ~_bit(int(e["digit"]))

	# Act
	var next: Dictionary = s.hint(notes)

	# Assert
	for e: Dictionary in next["eliminations"]:
		for done: Dictionary in first["eliminations"]:
			assert_bool(_same_target(e, done)).is_false()
	assert_bool(next == first).is_false()


func test_hint_keeps_only_the_targets_not_yet_removed() -> void:
	# Arrange
	var s: PracticeSession = _session_at_elimination_step(MULTI_TARGET_TECHNIQUE)
	var first: Dictionary = s.hint()
	var targets: Array = first["eliminations"]
	assert_int(targets.size()).is_greater(1)
	var notes: PackedInt32Array = _full_notes()
	notes[int(targets[0]["cell"])] &= ~_bit(int(targets[0]["digit"]))

	# Act
	var next: Dictionary = s.hint(notes)

	# Assert
	assert_str(next["technique"]).is_equal(first["technique"])
	assert_int((next["eliminations"] as Array).size()).is_equal(targets.size() - 1)
	for e: Dictionary in next["eliminations"]:
		assert_bool(_same_target(e, targets[0])).is_false()


func test_hint_ignores_a_note_that_wrongly_removed_the_solution_digit() -> void:
	# Arrange
	var s: PracticeSession = _session_at_elimination_step()
	var baseline: Dictionary = s.hint()
	var solution: String = str(s.current_puzzle()["solution"])
	var givens: String = s.current_puzzle()["givens"]
	var notes: PackedInt32Array = _full_notes()
	for cell: int in BoardState.CELLS:
		if givens[cell] == "." and not s.has_entry(cell):
			notes[cell] &= ~_bit(solution[cell].to_int())

	# Act
	var step: Dictionary = s.hint(notes)

	# Assert: wrong notes never remove a real candidate, so the detector's own step stands
	assert_dict(step).is_equal(baseline)


func test_hint_never_returns_an_elimination_only_step_when_notes_hold_only_solution_digits() -> void:
	# Arrange
	var s: PracticeSession = _session_at_elimination_step()
	var solution: String = str(s.current_puzzle()["solution"])
	var notes := PackedInt32Array()
	notes.resize(BoardState.CELLS)
	for cell: int in BoardState.CELLS:
		notes[cell] = _bit(solution[cell].to_int())

	# Act
	var step: Dictionary = s.hint(notes)

	# Assert: every elimination is already done, so it is a placement or stuck
	if not step["stuck"]:
		assert_array(step["placements"]).is_not_empty()
