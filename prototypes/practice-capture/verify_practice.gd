extends SceneTree
## PROTOTYPE - NOT FOR PRODUCTION
## Throwaway headless verification of PracticeSession.
## Run: godot --headless --path . -s res://prototypes/practice-capture/verify_practice.gd

var _fail: int = 0


func _check(ok: bool, msg: String) -> void:
	print(("PASS: " if ok else "FAIL: ") + msg)
	if not ok:
		_fail += 1


func _wrong_digit(puzzle: Dictionary, cell: int) -> int:
	return (str(puzzle["solution"])[cell].to_int() % 9) + 1


func _first_empty(puzzle: Dictionary) -> int:
	return (puzzle["givens"] as String).find(".")


func _solve_current(s: PracticeSession) -> void:
	var p: Dictionary = s.current_puzzle()
	for c: int in BoardState.CELLS:
		if (p["givens"] as String)[c] == ".":
			s.place(c, str(p["solution"])[c].to_int())


func _initialize() -> void:
	var lib: PuzzleLibrary = PuzzleLibrary.from_directory()
	var det: TechniqueDetector = TechniqueDetector.from_file()
	var settings: Dictionary = PracticeSession.load_settings()
	_check(settings == {"hearts": 5, "puzzles_per_session": 2}, "settings read from practice.json: %s" % [settings])
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	var s: PracticeSession = PracticeSession.create(lib, det, "naked_pair", settings, rng)
	var p: Dictionary = s.current_puzzle()
	var cell: int = _first_empty(p)
	var sol: int = str(p["solution"])[cell].to_int()
	var restarts: Array[int] = [0]
	s.session_restarted.connect(func() -> void: restarts[0] += 1)
	var v: PracticeSession.Verdict = s.place(cell, _wrong_digit(p, cell))
	_check(v == PracticeSession.Verdict.WRONG and s.hearts == 4 and s.puzzle_index == 0 and not s.has_entry(cell),
			"wrong digit costs exactly one heart, nothing else")
	v = s.place(cell, sol)
	_check(v == PracticeSession.Verdict.CORRECT and s.hearts == 4 and s.has_entry(cell), "correct digit costs no heart")
	var given: int = (p["givens"] as String).find("1") if (p["givens"] as String).find("1") >= 0 else 0
	while (p["givens"] as String)[given] == ".":
		given += 1
	_check(s.place(given, 1) == PracticeSession.Verdict.IGNORED and s.hearts == 4, "placing on a given is ignored")
	s.clear(cell)
	_check(not s.has_entry(cell), "clear(cell) un-records an entry")
	# Harder-technique acceptance: find an empty cell whose solution is not a naked single.
	var board: BoardState = BoardState.from_string(p["givens"])
	var hard_cell: int = -1
	for c: int in BoardState.CELLS:
		if board.values[c] == 0 and board.candidates[c] != (1 << (str(p["solution"])[c].to_int() - 1)):
			hard_cell = c
			break
	_check(hard_cell >= 0 and s.place(hard_cell, str(p["solution"])[hard_cell].to_int()) == PracticeSession.Verdict.CORRECT,
			"correct digit not findable as a naked single is accepted (cell %d)" % hard_cell)
	# Hint costs nothing.
	var before: int = s.hearts
	var step: Dictionary = s.hint()
	_check(s.hearts == before and not step["stuck"], "hint costs no heart")
	# Giving ground at zero hearts restarts.
	var r: PracticeSession = PracticeSession.create(lib, det, "naked_pair", settings, rng)
	var rcount: Array[int] = [0]
	r.session_restarted.connect(func() -> void: rcount[0] += 1)
	var rp: Dictionary = r.current_puzzle()
	var rc: int = _first_empty(rp)
	for i: int in 4:
		r.place(rc, _wrong_digit(rp, rc))
	_check(r.hearts == 1 and rcount[0] == 0, "4 wrong digits from 5 hearts: 1 heart left, no restart")
	r.place(rc, _wrong_digit(rp, rc))
	_check(rcount[0] == 1 and r.hearts == 5 and r.puzzle_index == 0, "5th wrong digit restarts: hearts refilled, puzzle 1")
	var r2: PracticeSession = PracticeSession.create(lib, det, "naked_pair", settings, rng)
	var flag: Array[int] = [0]
	r2.session_restarted.connect(func() -> void: flag[0] += 1)
	_solve_current(r2)
	_check(r2.puzzle_index == 1 and not r2.is_complete, "solving puzzle 1 advances to puzzle 2")
	r2.place(_first_empty(r2.current_puzzle()), _wrong_digit(r2.current_puzzle(), _first_empty(r2.current_puzzle())))
	for i: int in 4:
		r2.place(_first_empty(r2.current_puzzle()), _wrong_digit(r2.current_puzzle(), _first_empty(r2.current_puzzle())))
	_check(flag[0] == 1 and r2.hearts == 5 and r2.puzzle_index == 0 and not r2.has_entry(_first_empty(r2.current_puzzle())),
			"restart from puzzle 2: restart signal once, hearts 5, back to puzzle 1, progress cleared")
	var done: Array[int] = [0]
	r2.session_completed.connect(func() -> void: done[0] += 1)
	_solve_current(r2)
	_solve_current(r2)
	_check(r2.is_complete and done[0] == 1, "solving all puzzles completes the session")
	# No repeats and hints for every puzzle of every technique.
	var repeats: bool = false
	for t: Dictionary in det.techniques:
		var tid: String = t["id"]
		var big: Dictionary = {"hearts": 5, "puzzles_per_session": 99}
		for n: int in 10:
			var ss: PracticeSession = PracticeSession.create(lib, det, tid, big, rng)
			var ids: Array = ss.puzzles.map(func(q: Dictionary) -> String: return q["id"])
			var uniq: Dictionary = {}
			for i: String in ids:
				uniq[i] = true
			if uniq.size() != ids.size() or ss.puzzle_count() != lib.puzzles_for(tid).size():
				repeats = true
		for q: Dictionary in lib.puzzles_for(tid):
			var one := PracticeSession.create(lib, det, tid, settings, rng)
			one.puzzles[0] = q
			one._reset_entries()
			var h: Dictionary = one.hint()
			var lvl_ok: bool = false
			for e: Dictionary in det.techniques:
				if e["id"] == h.get("technique", ""):
					lvl_ok = int(e["level"]) <= int(t["level"])
			var ok: bool = not h["stuck"] and lvl_ok and not (h["cells"] as Array).is_empty() and one.hearts == 5
			_check(ok, "hint at start of %s: technique %s level<=%d, has cells, free" % [q["id"], h.get("technique"), int(t["level"])])
	_check(not repeats, "puzzle set never repeats a puzzle in a session (cap = library size)")
	var capped: PracticeSession = PracticeSession.create(lib, det, "naked_pair", {"hearts": 5, "puzzles_per_session": 99}, rng)
	_check(capped.puzzle_count() == 5, "puzzles_per_session capped at library size (5)")
	# Settings validation.
	for bad: Variant in [{"hearts": 0, "puzzles_per_session": 2}, {"hearts": 2.5, "puzzles_per_session": 2},
			{"hearts": 5}, {"hearts": "5", "puzzles_per_session": 2}, {"hearts": 5, "puzzles_per_session": -1}, [1]]:
		_check(PracticeSession.parse_settings(bad).is_empty(), "bad settings rejected: %s" % [bad])
	_check(PracticeSession.parse_settings({"hearts": 3.0, "puzzles_per_session": 1}) == {"hearts": 3, "puzzles_per_session": 1},
			"good settings accepted (floats from JSON converted)")
	print("RESULT: ", "ALL PASS" if _fail == 0 else "%d FAIL" % _fail)
	quit(1 if _fail > 0 else 0)


func _first_empty_unfilled(s: PracticeSession) -> int:
	var p: Dictionary = s.current_puzzle()
	for c: int in BoardState.CELLS:
		if (p["givens"] as String)[c] == "." and not s.has_entry(c):
			return c
	return 0
