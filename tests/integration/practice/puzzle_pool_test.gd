extends GdUnitTestSuite
## Data check over the whole shipped puzzle pool (story 023): every puzzle is
## unique, its stored solution is that solution, ids and givens are unique, and
## the file's technique is the hardest technique the puzzle requires.

const TOOL_PATH: String = "res://tools/puzzles/generate_puzzles.gd"
## Puzzles per technique file after story 023 (no shortfall was recorded).
const EXPECTED_PER_TECHNIQUE: int = 20


func _all_puzzles(lib: PuzzleLibrary) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for tid: String in TechniqueDetector.KNOWN_IDS:
		out.append_array(lib.puzzles_for(tid))
	return out


func _is_valid_grid(solution: String) -> bool:
	if solution.length() != 81:
		return false
	for i: int in 9:
		var row: Dictionary = {}
		var col: Dictionary = {}
		var box: Dictionary = {}
		for j: int in 9:
			row[solution[i * 9 + j]] = true
			col[solution[j * 9 + i]] = true
			box[solution[(i / 3) * 27 + (i % 3) * 3 + (j / 3) * 9 + j % 3]] = true
		if row.size() != 9 or col.size() != 9 or box.size() != 9 or row.has("0") or row.has("."):
			return false
	return true


func test_pool_has_expected_count_per_technique(tid: String, test_parameters := [
		["naked_single"], ["hidden_single"], ["naked_pair"], ["hidden_pair"], ["pointing_pair"],
		["naked_triple"], ["x_wing"], ["xy_wing"], ["swordfish"], ["simple_chains"]]) -> void:
	# Arrange
	var lib: PuzzleLibrary = PuzzleLibrary.from_directory()

	# Act
	var puzzles: Array[Dictionary] = lib.puzzles_for(tid)

	# Assert
	assert_int(puzzles.size()).is_equal(EXPECTED_PER_TECHNIQUE)
	for p: Dictionary in puzzles:
		assert_str(p["technique"]).is_equal(tid)


func test_every_puzzle_has_exactly_one_solution_matching_the_stored_one() -> void:
	# Arrange
	var lib: PuzzleLibrary = PuzzleLibrary.from_directory()
	var failures: Array[String] = []

	# Act
	for p: Dictionary in _all_puzzles(lib):
		var givens: String = p["givens"]
		var solution: String = p["solution"]
		var consistent: bool = _is_valid_grid(solution) and givens.length() == 81
		for i: int in mini(givens.length(), 81):
			if givens[i] != "." and givens[i] != "0" and givens[i] != solution[i]:
				consistent = false
		# A valid grid that agrees with the givens is a solution; uniqueness makes it THE one.
		if not consistent or SolutionCounter.count(givens, 2) != 1:
			failures.append(p["id"])

	# Assert
	assert_array(failures).is_empty()


func test_ids_and_givens_are_unique_across_the_pool() -> void:
	# Arrange
	var lib: PuzzleLibrary = PuzzleLibrary.from_directory()
	var ids: Dictionary = {}
	var givens: Dictionary = {}
	var duplicates: Array[String] = []

	# Act
	for p: Dictionary in _all_puzzles(lib):
		if ids.has(p["id"]) or givens.has(p["givens"]):
			duplicates.append(p["id"])
		ids[p["id"]] = true
		givens[p["givens"]] = true

	# Assert
	assert_array(duplicates).is_empty()


func test_file_technique_is_the_hardest_technique_required(tid: String, test_parameters := [
		["naked_single"], ["hidden_single"], ["naked_pair"], ["hidden_pair"], ["pointing_pair"],
		["naked_triple"], ["x_wing"], ["xy_wing"], ["swordfish"], ["simple_chains"]]) -> void:
	# Arrange
	var lib: PuzzleLibrary = PuzzleLibrary.from_directory()
	var det: TechniqueDetector = TechniqueDetector.from_file()
	var tool: GDScript = load(TOOL_PATH)
	var failures: Array[String] = []

	# Act
	for p: Dictionary in lib.puzzles_for(tid):
		if not tool.grade_accepts(det, p["givens"], tid):
			failures.append(p["id"])

	# Assert
	assert_array(failures).is_empty()
