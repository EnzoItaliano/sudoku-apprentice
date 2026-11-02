extends SceneTree
## Throwaway verification of src/data/lessons/*.json against the real detector.
## Run: godot --headless --path . -s res://prototypes/lesson-capture/verify_lessons.gd

const LESSONS_DIR: String = "res://src/data/lessons/"
var _fail: int = 0


func _check(ok: bool, msg: String) -> void:
	if not ok:
		_fail += 1
		print("   FAIL: ", msg)


func _initialize() -> void:
	var detector: TechniqueDetector = TechniqueDetector.from_file()
	var ladder_ids: Array[String] = []
	for t: Dictionary in detector.techniques:
		ladder_ids.append(t["id"])
	var files: Array[String] = []
	for f: String in DirAccess.get_files_at(LESSONS_DIR):
		if f.ends_with(".json"):
			files.append(f.trim_suffix(".json"))
	files.sort()
	var sorted_ids: Array[String] = ladder_ids.duplicate()
	sorted_ids.sort()
	_check(files == sorted_ids, "lesson files %s != ladder %s" % [files, sorted_ids])
	print("ladder ids: ", ladder_ids.size(), " lesson files: ", files.size(), " one-to-one: ", files == sorted_ids)
	for t: Dictionary in detector.techniques:
		_verify(detector, t["id"], int(t["level"]))
	print(("ALL LESSONS OK" if _fail == 0 else "FAILURES: %d" % _fail))
	quit(0 if _fail == 0 else 1)


func _verify(detector: TechniqueDetector, id: String, level: int) -> void:
	var before: int = _fail
	var lesson: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(LESSONS_DIR + id + ".json"))
	_check(lesson["technique"] == id, "technique field")
	var board: BoardState = BoardState.from_string(lesson["board"])
	if lesson.has("candidates"):
		for cell: int in 81:
			var mask: int = 0
			for ch: String in (lesson["candidates"][cell] as String):
				mask |= 1 << (ch.to_int() - 1)
			board.candidates[cell] = mask
	# solution by brute force; count up to 2
	var sols: Array[BoardState] = []
	_solve(BoardState.from_string(lesson["board"]), sols)
	_check(sols.size() >= 1, "board has no solution")
	var unique: bool = sols.size() == 1
	var solution: PackedInt32Array = sols[0].values
	# every empty cell keeps its solution digit as a candidate
	for cell: int in 81:
		if board.values[cell] == 0:
			_check(board.has_candidate(cell, solution[cell]), "cell %d lost its solution digit" % cell)
	var step: Dictionary = detector.next_step(board, level)
	_check(not step["stuck"] and step["technique"] == id, "next_step returned %s" % step.get("technique", "stuck"))
	var ans: Dictionary = lesson["answer"]
	var cell: int = int(ans["cell"])
	var digit: int = int(ans["digit"])
	var in_step: bool = false
	if ans["type"] == "place":
		for p: Dictionary in step["placements"]:
			in_step = in_step or (p["cell"] == cell and p["digit"] == digit)
		_check(solution[cell] == digit, "placement differs from the solution")
	else:
		for e: Dictionary in step["eliminations"]:
			in_step = in_step or (e["cell"] == cell and e["digit"] == digit)
		_check(solution[cell] != digit, "elimination removes the solution digit")
		for e: Dictionary in step["eliminations"]:
			_check(solution[e["cell"]] != e["digit"], "step elimination removes a solution digit")
	_check(in_step, "answer is not one of the step's moves")
	_check((ans["type"] == "place") == (step["placements"].size() > 0), "answer type vs step type")
	# pattern
	var pat_cells: Array = []
	for c: Variant in lesson["pattern"]["cells"]:
		pat_cells.append(int(c))
	var a: Array = pat_cells.duplicate()
	var b: Array = (step["cells"] as Array).duplicate()
	a.sort()
	b.sort()
	_check(a == b, "pattern cells %s != step cells %s" % [a, b])
	for m: Dictionary in lesson["pattern"]["candidates"]:
		_check(pat_cells.has(int(m["cell"])), "pattern candidate outside pattern cells")
		_check(board.has_candidate(int(m["cell"]), int(m["digit"])), "pattern candidate %s is not a real candidate" % [m])
	_check((lesson["pattern"]["candidates"] as Array).size() > 0, "no pattern candidates")
	# other instances: does the same technique still apply after the answer?
	var after: BoardState = board.copy()
	detector.apply_step(after, step)
	var again: Dictionary = detector.next_step(after, level)
	var words: Array[int] = []
	for card: String in lesson["explain"]:
		words.append(card.split(" ", false).size())
	_check(lesson["explain"].size() <= 2, "more than 2 explain cards")
	var empties: int = board.values.count(0)
	print("%s [%s] answer=%s r%dc%d d%d | step cells=%s elims=%d places=%d | empties=%d unique_solution=%s | cards words=%s | next after step: %s | %s" % [
		id, ans["type"], "ok" if in_step else "BAD", cell / 9 + 1, cell % 9 + 1, digit, step["cells"],
		step["eliminations"].size(), step["placements"].size(), empties, unique, words,
		"stuck" if again["stuck"] else again["technique"], "PASS" if _fail == before else "FAIL"])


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
