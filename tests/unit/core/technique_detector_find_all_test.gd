extends GdUnitTestSuite
## Unit tests for TechniqueDetector.find_all (story 040): every instance of one
## technique, and agreement with next_step. Boards come from the puzzle pool.

const MAX_LEVEL: int = 10


func _detector() -> TechniqueDetector:
	return TechniqueDetector.from_file()


# Every board met while walking the first pool puzzle of each technique with
# the full ladder, paired with the step next_step returns on it.
func _walk_states() -> Array[Dictionary]:
	var detector: TechniqueDetector = _detector()
	var library: PuzzleLibrary = PuzzleLibrary.from_directory()
	var states: Array[Dictionary] = []
	for id: String in TechniqueDetector.KNOWN_IDS:
		var board: BoardState = BoardState.from_string(library.puzzles_for(id)[0]["givens"])
		while not board.is_solved():
			var step: Dictionary = detector.next_step(board, MAX_LEVEL)
			if step["stuck"]:
				break
			states.append({"board": board.copy(), "step": step})
			detector.apply_step(board, step)
	return states


# A solved pool grid with [param blanks] emptied, so each blank is a naked single.
func _board_with_blanks(blanks: Array[int]) -> BoardState:
	var solution: String = PuzzleLibrary.from_directory().puzzles_for("naked_single")[0]["solution"]
	for cell: int in blanks:
		solution = solution.substr(0, cell) + "." + solution.substr(cell + 1)
	return BoardState.from_string(solution)


# Order-independent identity of an instance.
func _key(instance: Dictionary) -> String:
	var parts: Array[String] = []
	for field: String in ["cells", "placements", "eliminations"]:
		var items: Array[String] = []
		for item: Variant in instance[field]:
			items.append(str(item))
		items.sort()
		parts.append(",".join(items))
	return "|".join(parts)


func test_find_all_contains_the_next_step_instance_on_every_walked_board() -> void:
	# Arrange
	var detector: TechniqueDetector = _detector()
	var states: Array[Dictionary] = _walk_states()
	var missing: Array[String] = []

	# Act
	for state: Dictionary in states:
		var step: Dictionary = state["step"]
		var expected: Dictionary = {"cells": step["cells"], "placements": step["placements"],
				"eliminations": step["eliminations"]}
		var all: Array[Dictionary] = detector.find_all(step["technique"], state["board"])
		if not all.has(expected):
			missing.append("%s at %s" % [step["technique"], (state["board"] as BoardState).to_string_81()])

	# Assert
	assert_int(states.size()).is_greater(100)
	assert_array(missing).is_empty()


func test_find_all_first_instance_is_the_next_step_instance() -> void:
	# Arrange
	var detector: TechniqueDetector = _detector()
	var mismatched: int = 0

	# Act
	for state: Dictionary in _walk_states():
		var step: Dictionary = state["step"]
		var first: Dictionary = detector.find_all(step["technique"], state["board"])[0]
		if first["cells"] != step["cells"] or first["eliminations"] != step["eliminations"] \
				or first["placements"] != step["placements"]:
			mismatched += 1

	# Assert
	assert_int(mismatched).is_equal(0)


func test_find_all_returns_no_duplicate_instances() -> void:
	# Arrange
	var detector: TechniqueDetector = _detector()
	var duplicated: Array[String] = []

	var states: Array[Dictionary] = _walk_states()

	# Act: every 10th walked board keeps the run short; all ids on each.
	for i: int in range(0, states.size(), 10):
		var state: Dictionary = states[i]
		for id: String in TechniqueDetector.KNOWN_IDS:
			var keys: Dictionary = {}
			for instance: Dictionary in detector.find_all(id, state["board"]):
				var key: String = _key(instance)
				if keys.has(key):
					duplicated.append(id)
				keys[key] = true

	# Assert
	assert_array(duplicated).is_empty()


func test_find_all_naked_single_returns_every_single() -> void:
	# Arrange
	var blanks: Array[int] = [0, 40, 80]
	var board: BoardState = _board_with_blanks(blanks)

	# Act
	var all: Array[Dictionary] = _detector().find_all("naked_single", board)

	# Assert
	var cells: Array[int] = []
	for instance: Dictionary in all:
		cells.append(int((instance["placements"] as Array)[0]["cell"]))
	assert_array(cells).contains_exactly(blanks)


func test_find_all_hidden_single_seen_from_several_units_is_returned_once() -> void:
	# Arrange: a lone blank is a hidden single in its row, column and box.
	var board: BoardState = _board_with_blanks([40] as Array[int])

	# Act
	var all: Array[Dictionary] = _detector().find_all("hidden_single", board)

	# Assert
	assert_int(all.size()).is_equal(1)


func test_find_all_unknown_technique_returns_empty() -> void:
	# Arrange
	var board: BoardState = _board_with_blanks([0] as Array[int])

	# Act
	var all: Array[Dictionary] = _detector().find_all("not_a_technique", board)

	# Assert
	assert_array(all).is_empty()
