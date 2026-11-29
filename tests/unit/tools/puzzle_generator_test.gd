extends GdUnitTestSuite
## Unit tests for SolutionCounter and the offline puzzle generator (story 022).
## Fixtures are small: naked_single generation takes a few attempts, and the
## graded puzzles are naked_single-001 and x_wing-001 of the shipped pool.

const Tool: GDScript = preload("res://tools/puzzles/generate_puzzles.gd")

const EMPTY_GRID: String = "................................................................................."
const SOLVED_GRID: String = "453768129962431785871952346145389672329647851786215493538124967217896534694573218"
const NAKED_SINGLE_PUZZLE: String = "..587.6..84..9........531...7.13.....61..2.452..7.69....3.6...74.......2..9.2.4.."
const X_WING_PUZZLE: String = "..3....2....4.1.....195.....4...9...3..6....17......93...12..67......5..6.4.7.2.."
## No direct conflict, but the top-right cell has no legal digit left.
const DEAD_END_PUZZLE: String = "12345678.........9..............................................................."


func _detector() -> TechniqueDetector:
	return TechniqueDetector.from_file()


# ---- SolutionCounter ----

func test_counter_conflicting_givens_returns_zero() -> void:
	var puzzle: String = "11" + EMPTY_GRID.substr(2)
	assert_int(SolutionCounter.count(puzzle)).is_equal(0)


func test_counter_cell_without_options_returns_zero() -> void:
	assert_int(SolutionCounter.count(DEAD_END_PUZZLE)).is_equal(0)


func test_counter_solved_grid_returns_one() -> void:
	assert_int(SolutionCounter.count(SOLVED_GRID)).is_equal(1)


func test_counter_unique_puzzle_returns_one() -> void:
	assert_int(SolutionCounter.count(NAKED_SINGLE_PUZZLE)).is_equal(1)


func test_counter_two_solutions_after_blanking_a_band_returns_two() -> void:
	# Blanking the middle band of a solved grid leaves many completions.
	var puzzle: String = SOLVED_GRID.substr(0, 27) + EMPTY_GRID.substr(0, 27) + SOLVED_GRID.substr(54)
	assert_int(SolutionCounter.count(puzzle, 2)).is_equal(2)


func test_counter_stops_at_the_limit() -> void:
	assert_int(SolutionCounter.count(EMPTY_GRID, 5)).is_equal(5)
	assert_int(SolutionCounter.count(EMPTY_GRID, 1)).is_equal(1)


func test_counter_malformed_string_returns_zero() -> void:
	assert_int(SolutionCounter.count("123")).is_equal(0)


# ---- Grading rule on known pool puzzles ----

func test_grading_naked_single_pool_puzzle_accepted_only_for_naked_single() -> void:
	var detector: TechniqueDetector = _detector()
	assert_bool(Tool.grade_accepts(detector, NAKED_SINGLE_PUZZLE, "naked_single")).is_true()
	# Solvable at the higher level too, but the lower level already solves it.
	assert_bool(Tool.grade_accepts(detector, NAKED_SINGLE_PUZZLE, "x_wing")).is_false()


func test_grading_x_wing_pool_puzzle_accepted_for_x_wing_only() -> void:
	var detector: TechniqueDetector = _detector()
	assert_bool(Tool.grade_accepts(detector, X_WING_PUZZLE, "x_wing")).is_true()
	# Below its level the puzzle is not solvable, so a lower target must reject it.
	assert_bool(Tool.grade_accepts(detector, X_WING_PUZZLE, "naked_triple")).is_false()
	# And a higher target is rejected because x_wing (a lower level) already solves it.
	assert_bool(Tool.grade_accepts(detector, X_WING_PUZZLE, "swordfish")).is_false()


func test_grading_unknown_technique_or_bad_givens_rejected() -> void:
	var detector: TechniqueDetector = _detector()
	assert_bool(Tool.grade_accepts(detector, NAKED_SINGLE_PUZZLE, "nope")).is_false()
	assert_bool(Tool.grade_accepts(detector, "123", "naked_single")).is_false()


# ---- Generation ----

func test_generate_same_seed_gives_byte_identical_output() -> void:
	var detector: TechniqueDetector = _detector()
	var a: Dictionary = Tool.generate(detector, "naked_single", 2, 5, 50, {}, 1)
	var b: Dictionary = Tool.generate(detector, "naked_single", 2, 5, 50, {}, 1)
	var json_a: String = Tool.to_json("naked_single", a["puzzles"])
	var json_b: String = Tool.to_json("naked_single", b["puzzles"])
	assert_int((a["puzzles"] as Array).size()).is_equal(2)
	assert_str(json_a).is_equal(json_b)
	assert_int(a["attempts"]).is_equal(b["attempts"])


func test_generate_different_seed_gives_different_puzzles() -> void:
	var detector: TechniqueDetector = _detector()
	var a: Dictionary = Tool.generate(detector, "naked_single", 1, 5, 50, {}, 1)
	var b: Dictionary = Tool.generate(detector, "naked_single", 1, 6, 50, {}, 1)
	assert_str(a["puzzles"][0]["givens"]).is_not_equal(b["puzzles"][0]["givens"])


func test_generate_puzzles_are_unique_graded_and_in_pool_format() -> void:
	var detector: TechniqueDetector = _detector()
	var r: Dictionary = Tool.generate(detector, "naked_single", 2, 9, 50, {}, 21)
	var puzzles: Array = r["puzzles"]
	assert_int(puzzles.size()).is_equal(2)
	assert_str(puzzles[0]["id"]).is_equal("naked_single-021")
	assert_str(puzzles[1]["id"]).is_equal("naked_single-022")
	for p: Dictionary in puzzles:
		assert_array(p.keys()).contains_exactly(["id", "givens", "solution", "technique"])
		assert_str(p["technique"]).is_equal("naked_single")
		assert_int(SolutionCounter.count(p["givens"])).is_equal(1)
		assert_int(SolutionCounter.count(p["solution"])).is_equal(1)
		assert_bool(Tool.grade_accepts(detector, p["givens"], "naked_single")).is_true()


func test_generate_never_returns_a_known_puzzle() -> void:
	var detector: TechniqueDetector = _detector()
	var first: Dictionary = Tool.generate(detector, "naked_single", 2, 5, 50, {}, 1)
	var known: Dictionary = {}
	for p: Dictionary in first["puzzles"]:
		known[p["givens"]] = true
	var second: Dictionary = Tool.generate(detector, "naked_single", 2, 5, 50, known, 3)
	assert_int((second["puzzles"] as Array).size()).is_equal(2)
	for p: Dictionary in second["puzzles"]:
		assert_bool(known.has(p["givens"])).is_false()
	assert_str(second["puzzles"][0]["id"]).is_equal("naked_single-003")


func test_generate_stops_at_the_attempt_limit() -> void:
	var detector: TechniqueDetector = _detector()
	var r: Dictionary = Tool.generate(detector, "naked_single", 5, 5, 2, {}, 1)
	assert_int(r["attempts"]).is_equal(2)
	assert_int((r["puzzles"] as Array).size()).is_less_equal(2)


func test_parse_args_reads_key_value_pairs() -> void:
	var args: Dictionary = Tool.parse_args(PackedStringArray(["--technique=x_wing", "--out=/a=b.json", "junk"]))
	assert_str(args["technique"]).is_equal("x_wing")
	assert_str(args["out"]).is_equal("/a=b.json")
	assert_bool(args.has("junk")).is_false()
