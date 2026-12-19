extends GdUnitTestSuite
## Unit tests for DrillSession judging (story 040): move-only drills, pattern
## selection, eliminations, hearts and restart, hints, session completion.
## Uses the real drill files with a fixed rng seed, so every run sees the same drills.

const MOVE_ONLY: String = "hidden_single"
const MANY_SINGLES: String = "naked_single"
const PATTERN: String = "naked_pair"
const SEED: int = 7


func _settings(hearts: int = 5, count: int = 5) -> Dictionary:
	return {"hearts": hearts, "drills_per_session": count,
			"move_only_techniques": PackedStringArray(["naked_single", "hidden_single"])}


func _session(technique: String, settings: Dictionary = _settings()) -> DrillSession:
	var rng := RandomNumberGenerator.new()
	rng.seed = SEED
	return DrillSession.create(DrillSession.load_drills(technique), TechniqueDetector.from_file(),
			technique, settings, rng)


func _instances(s: DrillSession) -> Array[Dictionary]:
	return TechniqueDetector.from_file().find_all(s.technique_id, s.board)


func _solve_move(s: DrillSession) -> DrillSession.Verdict:
	var p: Dictionary = (_instances(s)[0]["placements"] as Array)[0]
	return s.place(int(p["cell"]), int(p["digit"]))


# An empty cell and digit that no instance places.
func _wrong_placement(s: DrillSession) -> Dictionary:
	var right: Dictionary = {}
	for instance: Dictionary in _instances(s):
		for p: Dictionary in instance["placements"]:
			right["%d:%d" % [int(p["cell"]), int(p["digit"])]] = true
	for cell: int in BoardState.CELLS:
		for digit: int in range(1, 10):
			if s.board.values[cell] == 0 and not right.has("%d:%d" % [cell, digit]):
				return {"cell": cell, "digit": digit}
	return {}


func _select(s: DrillSession, cells: Array) -> void:
	for cell: Variant in cells:
		s.toggle_cell(int(cell))


# A candidate on the board that the confirmed pattern does not eliminate.
func _wrong_elimination(s: DrillSession) -> Dictionary:
	var right: Array[Dictionary] = s.remaining_eliminations()
	for cell: int in BoardState.CELLS:
		for digit: int in range(1, 10):
			if s.board.has_candidate(cell, digit) \
					and not right.has({"cell": cell, "digit": digit}):
				return {"cell": cell, "digit": digit}
	return {}


func test_move_only_drill_starts_in_move_phase() -> void:
	# Arrange / Act
	var s: DrillSession = _session(MOVE_ONLY)

	# Assert
	assert_bool(s.is_move_only).is_true()
	assert_int(s.phase).is_equal(DrillSession.Phase.MOVE)
	assert_int(s.drill_count()).is_equal(5)


func test_move_only_correct_placement_completes_drill() -> void:
	# Arrange
	var s: DrillSession = _session(MOVE_ONLY)
	var completed: Array[int] = []
	s.drill_completed.connect(func(i: int) -> void: completed.append(i))

	# Act
	var verdict: DrillSession.Verdict = _solve_move(s)

	# Assert
	assert_int(verdict).is_equal(DrillSession.Verdict.CORRECT)
	assert_array(completed).contains_exactly([0])
	assert_int(s.drill_index).is_equal(1)
	assert_int(s.hearts).is_equal(5)


func test_move_only_any_instance_is_accepted() -> void:
	# Arrange
	var s: DrillSession = _session(MANY_SINGLES)
	var all: Array[Dictionary] = _instances(s)
	var p: Dictionary = (all[all.size() - 1]["placements"] as Array)[0]

	# Act
	var verdict: DrillSession.Verdict = s.place(int(p["cell"]), int(p["digit"]))

	# Assert
	assert_int(all.size()).is_greater(1)
	assert_int(verdict).is_equal(DrillSession.Verdict.CORRECT)
	assert_int(s.drill_index).is_equal(1)


func test_move_only_wrong_placement_costs_a_heart() -> void:
	# Arrange
	var s: DrillSession = _session(MOVE_ONLY)
	var wrong: Dictionary = _wrong_placement(s)
	var hearts_seen: Array[int] = []
	s.hearts_changed.connect(func(h: int) -> void: hearts_seen.append(h))

	# Act
	var verdict: DrillSession.Verdict = s.place(int(wrong["cell"]), int(wrong["digit"]))

	# Assert
	assert_int(verdict).is_equal(DrillSession.Verdict.WRONG)
	assert_int(s.hearts).is_equal(4)
	assert_array(hearts_seen).contains_exactly([4])
	assert_int(s.drill_index).is_equal(0)
	assert_int(s.board.values[int(wrong["cell"])]).is_equal(0)


func test_move_only_placement_on_filled_cell_is_ignored() -> void:
	# Arrange
	var s: DrillSession = _session(MOVE_ONLY)
	var filled: int = -1
	for cell: int in BoardState.CELLS:
		if s.board.values[cell] != 0:
			filled = cell
			break

	# Act
	var verdict: DrillSession.Verdict = s.place(filled, 1)

	# Assert
	assert_int(verdict).is_equal(DrillSession.Verdict.IGNORED)
	assert_int(s.hearts).is_equal(5)


func test_pattern_drill_starts_in_select_phase_and_ignores_moves() -> void:
	# Arrange
	var s: DrillSession = _session(PATTERN)
	var target: Dictionary = (_instances(s)[0]["eliminations"] as Array)[0]

	# Act
	var place_verdict: DrillSession.Verdict = s.place(int(target["cell"]), 1)
	var elim_verdict: DrillSession.Verdict = s.eliminate(int(target["cell"]), int(target["digit"]))

	# Assert
	assert_int(s.phase).is_equal(DrillSession.Phase.SELECT)
	assert_int(place_verdict).is_equal(DrillSession.Verdict.IGNORED)
	assert_int(elim_verdict).is_equal(DrillSession.Verdict.IGNORED)
	assert_int(s.hearts).is_equal(5)


func test_pattern_wrong_selection_costs_a_heart_and_stays_in_select() -> void:
	# Arrange: one cell is never a whole naked pair.
	var s: DrillSession = _session(PATTERN)
	s.toggle_cell(int((_instances(s)[0]["cells"] as Array)[0]))

	# Act
	var verdict: DrillSession.Verdict = s.confirm_selection()

	# Assert
	assert_int(verdict).is_equal(DrillSession.Verdict.WRONG)
	assert_int(s.hearts).is_equal(4)
	assert_int(s.phase).is_equal(DrillSession.Phase.SELECT)
	assert_int(s.selected_cells().size()).is_equal(1)


func test_pattern_empty_selection_confirm_is_ignored() -> void:
	# Arrange
	var s: DrillSession = _session(PATTERN)

	# Act
	var verdict: DrillSession.Verdict = s.confirm_selection()

	# Assert
	assert_int(verdict).is_equal(DrillSession.Verdict.IGNORED)
	assert_int(s.hearts).is_equal(5)


func test_pattern_toggle_twice_deselects() -> void:
	# Arrange
	var s: DrillSession = _session(PATTERN)
	var cell: int = int((_instances(s)[0]["cells"] as Array)[0])

	# Act
	var first: bool = s.toggle_cell(cell)
	var second: bool = s.toggle_cell(cell)

	# Assert
	assert_bool(first).is_true()
	assert_bool(second).is_false()
	assert_array(s.selected_cells()).is_empty()


func test_pattern_any_instance_selection_enters_eliminate_phase() -> void:
	# Arrange
	var s: DrillSession = _session(PATTERN)
	var all: Array[Dictionary] = _instances(s)
	var chosen: Dictionary = all[all.size() - 1]
	var phases: Array[int] = []
	s.phase_changed.connect(func(p: DrillSession.Phase) -> void: phases.append(p))
	_select(s, chosen["cells"])

	# Act
	var verdict: DrillSession.Verdict = s.confirm_selection()

	# Assert
	var expected_cells: Array[int] = []
	expected_cells.assign(chosen["cells"])
	expected_cells.sort()
	assert_int(verdict).is_equal(DrillSession.Verdict.CORRECT)
	assert_int(s.phase).is_equal(DrillSession.Phase.ELIMINATE)
	assert_array(phases).contains_exactly([DrillSession.Phase.ELIMINATE])
	assert_array(s.pattern_cells()).is_equal(expected_cells)
	for e: Dictionary in chosen["eliminations"]:
		assert_array(s.remaining_eliminations()).contains([{"cell": int(e["cell"]), "digit": int(e["digit"])}])


func test_pattern_wrong_elimination_costs_a_heart_and_keeps_candidate() -> void:
	# Arrange
	var s: DrillSession = _session(PATTERN)
	_select(s, _instances(s)[0]["cells"])
	s.confirm_selection()
	var wrong: Dictionary = _wrong_elimination(s)

	# Act
	var verdict: DrillSession.Verdict = s.eliminate(int(wrong["cell"]), int(wrong["digit"]))

	# Assert
	assert_int(verdict).is_equal(DrillSession.Verdict.WRONG)
	assert_int(s.hearts).is_equal(4)
	assert_bool(s.board.has_candidate(int(wrong["cell"]), int(wrong["digit"]))).is_true()


func test_pattern_drill_completes_only_after_every_elimination() -> void:
	# Arrange: pick the instance with the most eliminations.
	var s: DrillSession = _session(PATTERN)
	var best: Dictionary = {}
	for instance: Dictionary in _instances(s):
		if best.is_empty() or (instance["eliminations"] as Array).size() > (best["eliminations"] as Array).size():
			best = instance
	_select(s, best["cells"])
	s.confirm_selection()
	var required: Array[Dictionary] = s.remaining_eliminations()
	var completed: Array[int] = []
	s.drill_completed.connect(func(i: int) -> void: completed.append(i))

	# Act / Assert: every removal but the last leaves the drill open.
	assert_int(required.size()).is_greater(1)
	for i: int in required.size():
		var verdict: DrillSession.Verdict = s.eliminate(int(required[i]["cell"]), int(required[i]["digit"]))
		assert_int(verdict).is_equal(DrillSession.Verdict.CORRECT)
		if i < required.size() - 1:
			assert_array(completed).is_empty()
			assert_int(s.phase).is_equal(DrillSession.Phase.ELIMINATE)
	assert_array(completed).contains_exactly([0])
	assert_int(s.drill_index).is_equal(1)
	assert_int(s.phase).is_equal(DrillSession.Phase.SELECT)
	assert_int(s.hearts).is_equal(5)


func test_pattern_repeated_elimination_is_ignored() -> void:
	# Arrange
	var s: DrillSession = _session(PATTERN)
	var best: Dictionary = {}
	for instance: Dictionary in _instances(s):
		if best.is_empty() or (instance["eliminations"] as Array).size() > (best["eliminations"] as Array).size():
			best = instance
	_select(s, best["cells"])
	s.confirm_selection()
	var e: Dictionary = s.remaining_eliminations()[0]
	s.eliminate(int(e["cell"]), int(e["digit"]))

	# Act
	var verdict: DrillSession.Verdict = s.eliminate(int(e["cell"]), int(e["digit"]))

	# Assert
	assert_int(verdict).is_equal(DrillSession.Verdict.IGNORED)
	assert_int(s.hearts).is_equal(5)


func test_hint_in_select_phase_points_to_a_pattern_cell_without_progress() -> void:
	# Arrange
	var s: DrillSession = _session(PATTERN)
	var pattern_cells: Dictionary = {}
	for instance: Dictionary in _instances(s):
		for cell: Variant in instance["cells"]:
			pattern_cells[int(cell)] = true

	# Act
	var hint: Dictionary = s.hint()

	# Assert
	assert_bool(pattern_cells.has(int(hint["cell"]))).is_true()
	assert_int(hint["digit"]).is_equal(0)
	assert_int(s.phase).is_equal(DrillSession.Phase.SELECT)
	assert_array(s.selected_cells()).is_empty()
	assert_int(s.hearts).is_equal(5)


func test_hint_in_select_phase_skips_already_selected_cells() -> void:
	# Arrange
	var s: DrillSession = _session(PATTERN)
	var cells: Array = _instances(s)[0]["cells"]
	s.toggle_cell(int(cells[0]))

	# Act
	var hint: Dictionary = s.hint()

	# Assert
	assert_int(hint["cell"]).is_not_equal(int(cells[0]))
	assert_bool(cells.has(int(hint["cell"]))).is_true()


func test_hint_in_select_phase_is_empty_once_every_pattern_cell_is_selected() -> void:
	# Arrange
	var s: DrillSession = _session(PATTERN)
	_select(s, _instances(s)[0]["cells"])

	# Act
	var hint: Dictionary = s.hint()

	# Assert: no cell is pointed at, so the player is not led to deselect one
	assert_bool(hint.is_empty()).is_true()
	assert_int(s.selected_cells().size()).is_equal((_instances(s)[0]["cells"] as Array).size())


func test_hint_in_eliminate_phase_is_a_remaining_elimination() -> void:
	# Arrange
	var s: DrillSession = _session(PATTERN)
	_select(s, _instances(s)[0]["cells"])
	s.confirm_selection()
	var before: int = s.remaining_eliminations().size()

	# Act
	var hint: Dictionary = s.hint()

	# Assert
	assert_array(s.remaining_eliminations()).contains([hint])
	assert_int(s.remaining_eliminations().size()).is_equal(before)


func test_hint_in_move_phase_names_a_cell_but_no_digit() -> void:
	# Arrange
	var s: DrillSession = _session(MOVE_ONLY)
	var cells: Array[int] = []
	for instance: Dictionary in _instances(s):
		cells.append(int((instance["placements"] as Array)[0]["cell"]))

	# Act
	var hint: Dictionary = s.hint()

	# Assert
	assert_bool(cells.has(int(hint["cell"]))).is_true()
	assert_int(hint["digit"]).is_equal(0)
	assert_int(s.drill_index).is_equal(0)


func test_zero_hearts_restarts_session_with_full_hearts() -> void:
	# Arrange
	var s: DrillSession = _session(MOVE_ONLY, _settings(2, 5))
	_solve_move(s)
	var restarted: Array[bool] = []
	var hearts_seen: Array[int] = []
	s.session_restarted.connect(func() -> void: restarted.append(true))
	s.hearts_changed.connect(func(h: int) -> void: hearts_seen.append(h))

	# Act
	for _i: int in 2:
		var wrong: Dictionary = _wrong_placement(s)
		s.place(int(wrong["cell"]), int(wrong["digit"]))

	# Assert
	assert_array(restarted).has_size(1)
	assert_array(hearts_seen).contains_exactly([1, 0, 2])
	assert_int(s.hearts).is_equal(2)
	assert_int(s.drill_index).is_equal(0)
	assert_bool(s.is_complete).is_false()


func test_finishing_every_drill_completes_session() -> void:
	# Arrange
	var s: DrillSession = _session(MOVE_ONLY, _settings(5, 3))
	var completed: Array[bool] = []
	s.session_completed.connect(func() -> void: completed.append(true))

	# Act
	for _i: int in 3:
		_solve_move(s)

	# Assert
	assert_bool(s.is_complete).is_true()
	assert_array(completed).has_size(1)
	assert_int(s.drill_index).is_equal(2)
	assert_dict(s.hint()).is_empty()


func test_finished_session_ignores_further_moves() -> void:
	# Arrange
	var s: DrillSession = _session(MOVE_ONLY, _settings(5, 1))
	_solve_move(s)
	var wrong: Dictionary = _wrong_placement(s)

	# Act
	var verdict: DrillSession.Verdict = s.place(int(wrong["cell"]), int(wrong["digit"]))

	# Assert
	assert_int(verdict).is_equal(DrillSession.Verdict.IGNORED)
	assert_int(s.hearts).is_equal(5)


func test_session_drills_come_from_distinct_source_puzzles() -> void:
	# Arrange / Act
	var s: DrillSession = _session(PATTERN)

	# Assert
	var sources: Dictionary = {}
	for drill: Dictionary in s.drills:
		sources[drill["source"]] = true
	assert_int(sources.size()).is_equal(s.drill_count())


func test_create_with_unknown_technique_returns_null() -> void:
	# Arrange
	var pool: Array[Dictionary] = DrillSession.load_drills(PATTERN)
	var out: Array = []

	# Act
	await assert_error(func() -> void: out.append(DrillSession.create(pool,
			TechniqueDetector.from_file(), "not_a_technique", _settings()))) \
			.is_push_error("Unknown technique or no drills for it: not_a_technique")

	# Assert
	assert_object(out[0]).is_null()
