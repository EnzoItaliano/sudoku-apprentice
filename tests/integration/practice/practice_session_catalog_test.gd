extends GdUnitTestSuite
## Integration tests sweeping every technique and every puzzle of the real
## library: no repeated puzzles per session, and a free, in-ladder hint at the
## start of every puzzle. Ported from prototypes/practice-capture/verify_practice.gd.

const SETTINGS: Dictionary = {"hearts": 5, "puzzles_per_session": 2}


func _rng() -> RandomNumberGenerator:
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	return rng


func test_create_oversized_session_never_repeats_a_puzzle_for_any_technique() -> void:
	# Arrange
	var lib: PuzzleLibrary = PuzzleLibrary.from_directory()
	var det: TechniqueDetector = TechniqueDetector.from_file()
	var rng: RandomNumberGenerator = _rng()
	var big: Dictionary = {"hearts": 5, "puzzles_per_session": 99}
	var repeats: Array[String] = []

	# Act
	for t: Dictionary in det.techniques:
		var tid: String = t["id"]
		for n: int in 10:
			var ss: PracticeSession = PracticeSession.create(lib, det, tid, big, rng)
			var uniq: Dictionary = {}
			for q: Dictionary in ss.puzzles:
				uniq[q["id"]] = true
			if uniq.size() != ss.puzzles.size() or ss.puzzle_count() != lib.puzzles_for(tid).size():
				repeats.append(tid)

	# Assert
	assert_array(repeats).is_empty()


func test_hint_at_start_of_every_puzzle_is_free_in_ladder_and_has_cells(tid: String, test_parameters := [
		["naked_single"], ["hidden_single"], ["naked_pair"], ["hidden_pair"], ["pointing_pair"],
		["naked_triple"], ["x_wing"], ["xy_wing"], ["swordfish"], ["simple_chains"]]) -> void:
	# Arrange
	var lib: PuzzleLibrary = PuzzleLibrary.from_directory()
	var det: TechniqueDetector = TechniqueDetector.from_file()
	var rng: RandomNumberGenerator = _rng()
	var level: int = 0
	for t: Dictionary in det.techniques:
		if t["id"] == tid:
			level = int(t["level"])
	var failures: Array[String] = []
	var checked: int = 0

	# Act
	for q: Dictionary in lib.puzzles_for(tid):
		var one: PracticeSession = PracticeSession.create(lib, det, tid, SETTINGS, rng)
		one.puzzles[0] = q
		one._reset_entries()
		var h: Dictionary = one.hint()
		var lvl_ok: bool = false
		for e: Dictionary in det.techniques:
			if e["id"] == h.get("technique", ""):
				lvl_ok = int(e["level"]) <= level
		var ok: bool = not h["stuck"] and lvl_ok and not (h["cells"] as Array).is_empty() and one.hearts == 5
		checked += 1
		if not ok:
			failures.append("%s (technique %s)" % [q["id"], h.get("technique")])

	# Assert
	assert_int(level).is_greater(0)
	assert_int(checked).is_greater(0)
	assert_array(failures).is_empty()
