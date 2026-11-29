extends GdUnitTestSuite
## Integration test (reads src/data/lessons/*.json from disk): verifies every lesson
## against the real TechniqueDetector. Ported from prototypes/lesson-capture/verify_lessons.gd.
## Each lesson is its own parameterized case, so a failure names the lesson id.
## It also checks the pattern steps (story 041): every claim of every step against the
## lesson's board, and that every outlined unit is named by a claim of its step.

const LESSONS_DIR: String = "res://src/data/lessons/"
## The guided answer of every lesson as [type, cell, digit]; story 041 keeps them all.
const ANSWERS: Dictionary = {
	"naked_single": ["place", 73, 5], "hidden_single": ["place", 50, 7],
	"naked_pair": ["eliminate", 20, 8], "hidden_pair": ["eliminate", 19, 6],
	"pointing_pair": ["eliminate", 2, 3], "naked_triple": ["eliminate", 1, 3],
	"x_wing": ["eliminate", 9, 3], "xy_wing": ["eliminate", 38, 8],
	"swordfish": ["eliminate", 18, 7], "simple_chains": ["eliminate", 46, 1],
}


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


func test_guided_answer_is_unchanged(id: String, test_parameters := [["hidden_pair"], ["hidden_single"], ["naked_pair"], ["naked_single"], ["naked_triple"], ["pointing_pair"], ["simple_chains"], ["swordfish"], ["x_wing"], ["xy_wing"]]) -> void:
	# Arrange
	var answer: Dictionary = _load_lesson(id)["answer"]
	# Act
	var actual: Array = [answer["type"], int(answer["cell"]), int(answer["digit"])]
	# Assert
	assert_array(actual).is_equal(ANSWERS[id])


func test_steps_and_turn_view_are_well_formed(id: String, test_parameters := [["hidden_pair"], ["hidden_single"], ["naked_pair"], ["naked_single"], ["naked_triple"], ["pointing_pair"], ["simple_chains"], ["swordfish"], ["x_wing"], ["xy_wing"]]) -> void:
	# Arrange
	var lesson: Dictionary = _load_lesson(id)
	var board: BoardState = _lesson_board(lesson)
	# Act
	var problems: Array[String] = []
	var views: Array = _views(lesson)
	for index: int in views.size():
		var view: LessonScreen.View = LessonScreen.View.from_dict(views[index])
		if view == null:
			problems.append("view %d does not parse" % index)
			continue
		if index < (lesson["steps"] as Array).size() and view.text.is_empty():
			problems.append("view %d has no text" % index)
		var grouped: Array[int] = []
		for group: Dictionary in view.groups:
			for cell: int in group["cells"]:
				if grouped.has(cell):
					problems.append("view %d: cell %d is in two groups" % [index, cell])
				grouped.append(cell)
		for mark: Dictionary in view.candidates:
			if not board.has_candidate(mark["cell"], mark["digit"]):
				problems.append("view %d: pill %s is not a note of the board" % [index, mark])
	# Assert
	assert_array(lesson["steps"]).is_not_empty()
	assert_array(problems).is_empty()


func test_every_step_claim_is_true_on_the_board(id: String, test_parameters := [["hidden_pair"], ["hidden_single"], ["naked_pair"], ["naked_single"], ["naked_triple"], ["pointing_pair"], ["simple_chains"], ["swordfish"], ["x_wing"], ["xy_wing"]]) -> void:
	# Arrange
	var lesson: Dictionary = _load_lesson(id)
	var board: BoardState = _lesson_board(lesson)
	# Act
	var false_claims: Array[String] = []
	var steps: Array = lesson["steps"]
	for index: int in steps.size():
		var claims: Array = steps[index].get("claims", [])
		if claims.is_empty():
			false_claims.append("step %d makes no claim" % (index + 1))
		for claim: Dictionary in claims:
			if not _claim_holds(claim, board):
				false_claims.append("step %d: %s" % [index + 1, claim])
	# Assert
	assert_array(false_claims).is_empty()


func test_every_outlined_unit_is_backed_by_a_claim_of_its_step(id: String, test_parameters := [["hidden_pair"], ["hidden_single"], ["naked_pair"], ["naked_single"], ["naked_triple"], ["pointing_pair"], ["simple_chains"], ["swordfish"], ["x_wing"], ["xy_wing"]]) -> void:
	# Arrange
	var lesson: Dictionary = _load_lesson(id)
	# Act
	var unbacked: Array[String] = []
	var steps: Array = lesson["steps"]
	for index: int in steps.size():
		var named: Array = []
		for claim: Dictionary in steps[index].get("claims", []):
			if claim.has("unit"):
				named.append(claim["unit"])
			named.append_array(claim.get("units", []))
		for entry: Dictionary in steps[index].get("units", []):
			if not named.has(entry["unit"]):
				unbacked.append("step %d: %s" % [index + 1, entry["unit"]])
	# Assert
	assert_array(unbacked).is_empty()


func test_turn_view_does_not_point_at_an_elimination(id: String, test_parameters := [["hidden_pair"], ["hidden_single"], ["naked_pair"], ["naked_single"], ["naked_triple"], ["pointing_pair"], ["simple_chains"], ["swordfish"], ["x_wing"], ["xy_wing"]]) -> void:
	# Arrange: the turn view is the lesson's own, else the last step
	var lesson: Dictionary = _load_lesson(id)
	var turn: Dictionary = lesson.get("turn_view", (lesson["steps"] as Array).back())
	var answer: Dictionary = lesson["answer"]
	# Act: no examined (X) cell, and no pill on the note the player has to erase
	var examined: Array = (turn.get("groups", []) as Array).filter(
			func(group: Dictionary) -> bool: return group["style"] == "x")
	var pills: Array = (turn.get("candidates", []) as Array).filter(
			func(mark: Dictionary) -> bool:
				return answer["type"] == "eliminate" and mark["cell"] == answer["cell"] and mark["digit"] == answer["digit"])
	# Assert
	assert_array(examined).is_empty()
	assert_array(pills).is_empty()


func test_simple_chains_turn_view_shows_only_the_two_chain_groups() -> void:
	# Arrange
	var turn: Dictionary = _load_lesson("simple_chains")["turn_view"]
	# Act
	var shown_cells: Array = []
	for group: Dictionary in turn["groups"]:
		shown_cells.append_array(group["cells"])
	# Assert: the answer cell is in no group, and nothing else is marked
	assert_bool(shown_cells.has(float(ANSWERS["simple_chains"][1]))).is_false()
	assert_bool(turn.has("units")).is_false()
	assert_bool(turn.has("candidates")).is_false()


func test_claim_check_rejects_false_and_unknown_claims() -> void:
	# Arrange: the chain lesson's row 6 has four places for 1, not two
	var board: BoardState = _lesson_board(_load_lesson("simple_chains"))
	# Act
	var true_claim: bool = _claim_holds({"type": "places", "unit": "C9", "digit": 1.0, "cells": [53.0, 62.0]}, board)
	var false_claim: bool = _claim_holds({"type": "places", "unit": "R6", "digit": 1.0, "cells": [46.0, 53.0]}, board)
	var false_link: bool = _claim_holds({"type": "alternates", "units": ["R6"], "digit": 1.0, "first": [53.0], "second": [46.0]}, board)
	var unknown: bool = _claim_holds({"type": "guess"}, board)
	# Assert
	assert_bool(true_claim).is_true()
	assert_bool(false_claim).is_false()
	assert_bool(false_link).is_false()
	assert_bool(unknown).is_false()


func test_unit_cells_cover_rows_columns_and_boxes_only_for_valid_ids() -> void:
	# Arrange / Act / Assert
	assert_array(LessonScreen.View.unit_cells("R2")).is_equal([9, 10, 11, 12, 13, 14, 15, 16, 17])
	assert_array(LessonScreen.View.unit_cells("C9")).is_equal([8, 17, 26, 35, 44, 53, 62, 71, 80])
	assert_array(LessonScreen.View.unit_cells("B4")).is_equal([27, 28, 29, 36, 37, 38, 45, 46, 47])
	for bad: String in ["", "R0", "R10", "X1", "9C"]:
		assert_array(LessonScreen.View.unit_cells(bad)).is_empty()


func test_view_with_bad_data_does_not_parse() -> void:
	# Arrange
	var bad: Array = [
		"text",
		{"text": 3.0},
		{"units": [{"unit": "R0", "style": "frame"}]},
		{"units": [{"unit": "R1", "style": "wavy"}]},
		{"groups": [{"style": "c", "cells": [1.0]}]},
		{"groups": [{"style": "a", "cells": [81.0]}]},
		{"groups": [{"style": "a", "cells": []}]},
		{"candidates": [{"cell": 1.0, "digit": 0.0}]},
		{"candidates": [{"cell": 1.5, "digit": 1.0}]},
		{"candidates": {}},
	]
	# Act
	var parsed: Array = bad.filter(func(data: Variant) -> bool: return LessonScreen.View.from_dict(data) != null)
	# Assert
	assert_array(parsed).is_empty()


# The steps of a lesson followed by its turn view, when it has one.
func _views(lesson: Dictionary) -> Array:
	var views: Array = (lesson["steps"] as Array).duplicate()
	if lesson.has("turn_view"):
		views.append(lesson["turn_view"])
	return views


# True when [param claim] is a known claim type and holds on [param board].
func _claim_holds(claim: Dictionary, board: BoardState) -> bool:
	var unit: Array[int] = LessonScreen.View.unit_cells(claim.get("unit", ""))
	var cells: Array[int] = _ints(claim.get("cells", []))
	var digits: Array[int] = _ints(claim.get("digits", []))
	var digit: int = int(claim.get("digit", 0))
	match claim["type"]:
		"notes":
			return _notes(board, [int(claim["cell"])]) == _sorted(digits)
		"union":
			return _notes(board, cells) == _sorted(digits)
		"in_unit", "sees":
			return not cells.is_empty() and cells.all(func(c: int) -> bool: return unit.has(c))
		"values":
			return _placed(board, unit) == _sorted(digits)
		"value":
			return unit.has(int(claim["cell"])) and board.values[int(claim["cell"])] == digit
		"adds_nothing":
			var elsewhere: Array[int] = []
			for other: String in claim["others"]:
				elsewhere.append_array(_placed(board, LessonScreen.View.unit_cells(other)))
			return not unit.is_empty() and _placed(board, unit).all(func(d: int) -> bool: return elsewhere.has(d))
		"places":
			return not unit.is_empty() and _places(board, unit, digit) == _sorted(cells)
		"empty_cells":
			return not unit.is_empty() and _sorted(cells) == _sorted(unit.filter(
					func(c: int) -> bool: return board.values[c] == 0))
		"trimmed":
			# Some cell notes less than its row, column and box alone would give.
			var basic: BoardState = BoardState.from_string(board.to_string_81())
			var fewer: int = 0
			for cell: int in BoardState.CELLS:
				if board.candidates[cell] & ~basic.candidates[cell]:
					return false
				fewer += int(board.candidates[cell] != basic.candidates[cell])
			return fewer > 0
		"arrangements":
			# The only ways to give each unit the digit with no row or column used twice.
			var found: Array = [[]]
			for id: String in claim["units"]:
				var extended: Array = []
				for chosen: Array in found:
					for cell: int in _places(board, LessonScreen.View.unit_cells(id), digit):
						if chosen.all(func(o: int) -> bool: return o / 9 != cell / 9 and o % 9 != cell % 9):
							extended.append(chosen + [cell])
				found = extended
			var expected: Array = (claim["sets"] as Array).map(func(entry: Array) -> String: return str(_sorted(_ints(entry))))
			var actual: Array = found.map(func(entry: Array) -> String: return str(_sorted(_ints(entry))))
			expected.sort()
			actual.sort()
			return actual == expected
		"alternates":
			# Every named unit links one cell of each group: exactly two places for the digit.
			var first: Array[int] = _ints(claim["first"])
			var second: Array[int] = _ints(claim["second"])
			return (claim["units"] as Array).all(func(id: String) -> bool:
					var ends: Array[int] = _places(board, LessonScreen.View.unit_cells(id), digit)
					return ends.size() == 2 and ((first.has(ends[0]) and second.has(ends[1]))
							or (second.has(ends[0]) and first.has(ends[1]))))
		"only_seeing_all":
			var targets: Array[int] = _ints(claim["targets"])
			var seeing: Array[int] = []
			for cell: int in BoardState.CELLS:
				if board.has_candidate(cell, digit) and targets.all(
						func(t: int) -> bool: return BoardState.PEERS[t].has(cell)):
					seeing.append(cell)
			return targets.all(func(t: int) -> bool: return board.has_candidate(t, digit)) \
					and seeing == _sorted(cells)
		"sees_both":
			var first: Array[int] = _ints(claim["first"])
			var second: Array[int] = _ints(claim["second"])
			var seeing: Array[int] = []
			for cell: int in BoardState.CELLS:
				var sees: Callable = func(t: int) -> bool: return BoardState.PEERS[t].has(cell)
				if board.has_candidate(cell, digit) and not first.has(cell) and not second.has(cell) \
						and first.any(sees) and second.any(sees):
					seeing.append(cell)
			return seeing == _sorted(cells)
	return false


func _ints(values: Array) -> Array[int]:
	var out: Array[int] = []
	for value: Variant in values:
		out.append(int(value))
	return out


func _sorted(values: Array) -> Array[int]:
	var out: Array[int] = _ints(values)
	out.sort()
	return out


# The cells of [param unit] that note [param digit], in order.
func _places(board: BoardState, unit: Array[int], digit: int) -> Array[int]:
	return _sorted(unit.filter(func(c: int) -> bool: return board.has_candidate(c, digit)))


# The digits placed in [param unit], in order.
func _placed(board: BoardState, unit: Array[int]) -> Array[int]:
	return _sorted(unit.map(func(c: int) -> int: return board.values[c]).filter(func(d: int) -> bool: return d > 0))


# Every digit noted in any of [param cells], in order.
func _notes(board: BoardState, cells: Array) -> Array[int]:
	var out: Array[int] = []
	for digit: int in range(1, 10):
		if cells.any(func(c: int) -> bool: return board.has_candidate(c, digit)):
			out.append(digit)
	return out
