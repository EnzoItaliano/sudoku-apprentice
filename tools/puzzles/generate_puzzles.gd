extends SceneTree
## Offline puzzle generator and grader (story 022). Never shipped in the app.
##
## Run headless, user arguments go after the "--" separator and use the
## "--key=value" style (read with OS.get_cmdline_user_args()):
## [codeblock]
## godot --headless --path . -s res://tools/puzzles/generate_puzzles.gd -- \
##     --technique=x_wing --count=3 --seed=1 --out=/tmp/x_wing.json
## [/codeblock]
## Arguments:
## - --technique=<id>   required, an id from src/data/techniques.json
## - --count=<n>        puzzles to find (default 3)
## - --seed=<n>         RNG seed (default 1); same seed + same library = identical output
## - --out=<file>       output file (required), pool format: {technique, puzzles:[{id,givens,solution,technique}]}
## - --attempts=<n>     attempt limit (default 2000); one attempt = one random grid dug once
## - --library=<dir>    pool directory used for duplicate rejection and numbering
##                      (default res://src/data/puzzles/)
##
## Method: seeded random complete grid, then cells are removed in random order.
## A removal is kept only while the puzzle stays unique (SolutionCounter) and
## stays solvable with techniques up to the target level. The finished puzzle
## is accepted when the levels below the target cannot solve it, so the target
## technique is required. Puzzles whose givens exist in the library (or were
## already found in this run) are skipped. Numbering continues after the
## highest existing id of the technique. When the attempt limit is hit the run
## stops, reports found/attempts per technique and exits with code 1.
##
## Static functions are public so tests can call them:
## [codeblock]
## var tool: GDScript = load("res://tools/puzzles/generate_puzzles.gd")
## var r: Dictionary = tool.generate(detector, "naked_single", 2, 7, 500, {}, 1)
## print(tool.to_json("naked_single", r["puzzles"]))
## [/codeblock]

const DEFAULT_LIBRARY: String = "res://src/data/puzzles/"


func _initialize() -> void:
	var args: Dictionary = parse_args(OS.get_cmdline_user_args())
	var technique: String = args.get("technique", "")
	var out_path: String = args.get("out", "")
	var detector: TechniqueDetector = TechniqueDetector.from_file()
	if detector == null or technique == "" or out_path == "" or level_of(detector, technique) == 0:
		push_error("usage: -- --technique=<id> --out=<file> [--count=3 --seed=1 --attempts=2000 --library=<dir>]")
		quit(2)
		return
	for key: String in ["count", "seed", "attempts"]:
		if args.has(key) and not (args[key] as String).is_valid_int():
			push_error("--%s must be a whole number, got '%s'" % [key, args[key]])
			quit(2)
			return
	for key: String in ["count", "attempts"]:
		if args.has(key) and int(args[key]) < 1:
			push_error("--%s must be at least 1, got '%s'" % [key, args[key]])
			quit(2)
			return
	var out_dir: String = out_path.get_base_dir()
	if out_dir != "" and not DirAccess.dir_exists_absolute(out_dir):
		push_error("output directory does not exist: %s" % out_dir)
		quit(2)
		return
	var library: Dictionary = load_library(args.get("library", DEFAULT_LIBRARY))
	var started: int = Time.get_ticks_msec()
	var result: Dictionary = generate(detector, technique, int(args.get("count", "3")),
			int(args.get("seed", "1")), int(args.get("attempts", "2000")),
			library["givens"], int(library["max_numbers"].get(technique, 0)) + 1)
	var file: FileAccess = FileAccess.open(out_path, FileAccess.WRITE)
	if file == null:
		push_error("cannot write %s" % out_path)
		quit(2)
		return
	var written: bool = file.store_string(to_json(technique, result["puzzles"]))
	file.close()
	if not written:
		push_error("failed writing %s" % out_path)
		quit(2)
		return
	var found: int = (result["puzzles"] as Array).size()
	print("technique=%s found=%d/%s attempts=%d seed=%s time_ms=%d out=%s" % [technique, found,
			args.get("count", "3"), result["attempts"], args.get("seed", "1"),
			Time.get_ticks_msec() - started, out_path])
	quit(0 if found >= int(args.get("count", "3")) else 1)


## Parses "--key=value" arguments into a Dictionary of Strings.
static func parse_args(argv: PackedStringArray) -> Dictionary:
	var out: Dictionary = {}
	for arg: String in argv:
		if arg.begins_with("--") and arg.contains("="):
			var parts: PackedStringArray = arg.substr(2).split("=", true, 1)
			out[parts[0]] = parts[1]
	return out


## Reads every pool file in [param dir]. Returns {"givens": Dictionary (set of
## givens strings), "max_numbers": Dictionary technique id -> highest NNN}.
static func load_library(dir: String) -> Dictionary:
	var givens: Dictionary = {}
	var max_numbers: Dictionary = {}
	var library: PuzzleLibrary = PuzzleLibrary.from_directory(dir)
	if library != null:
		for id: String in TechniqueDetector.KNOWN_IDS:
			for puzzle: Dictionary in library.puzzles_for(id):
				givens[puzzle["givens"]] = true
				var number: int = (puzzle["id"] as String).get_slice("-", 1).to_int()
				max_numbers[id] = maxi(int(max_numbers.get(id, 0)), number)
	return {"givens": givens, "max_numbers": max_numbers}


## Level of [param technique_id] in the detector's ladder, 0 if unknown.
static func level_of(detector: TechniqueDetector, technique_id: String) -> int:
	for t: Dictionary in detector.techniques:
		if t["id"] == technique_id:
			return int(t["level"])
	return 0


## Grading rule: true when [param givens] is solvable with techniques up to the
## level of [param technique_id] and not solvable with the levels below it.
static func grade_accepts(detector: TechniqueDetector, givens: String, technique_id: String) -> bool:
	var level: int = level_of(detector, technique_id)
	var board: BoardState = BoardState.from_string(givens)
	if level == 0 or board == null:
		return false
	return bool(detector.solve_with(board, level)["solved"]) \
			and not bool(detector.solve_with(board, level - 1)["solved"])


## Builds a random complete valid grid (81 digits 1-9) from [param rng].
static func random_grid(rng: RandomNumberGenerator) -> PackedInt32Array:
	var grid: PackedInt32Array = PackedInt32Array()
	grid.resize(81)
	var used: PackedInt32Array = PackedInt32Array()
	used.resize(27)
	_fill(grid, used, 0, rng)
	return grid


static func _fill(grid: PackedInt32Array, used: PackedInt32Array, cell: int, rng: RandomNumberGenerator) -> bool:
	if cell == 81:
		return true
	var units: Array[int] = [cell / 9, 9 + cell % 9, 18 + (cell / 27) * 3 + (cell % 9) / 3]
	var digits: Array[int] = [0, 1, 2, 3, 4, 5, 6, 7, 8]
	_shuffle(digits, rng)
	for d: int in digits:
		var bit: int = 1 << d
		if (used[units[0]] | used[units[1]] | used[units[2]]) & bit:
			continue
		grid[cell] = d + 1
		for u: int in units:
			used[u] |= bit
		if _fill(grid, used, cell + 1, rng):
			return true
		for u: int in units:
			used[u] &= ~bit
		grid[cell] = 0
	return false


## Fisher-Yates using only [param rng] (Array.shuffle would use the global RNG).
static func _shuffle(items: Array, rng: RandomNumberGenerator) -> void:
	for i: int in range(items.size() - 1, 0, -1):
		var j: int = rng.randi_range(0, i)
		var tmp: Variant = items[i]
		items[i] = items[j]
		items[j] = tmp


static func _to_text(values: PackedInt32Array) -> String:
	var s: String = ""
	for v: int in values:
		s += str(v) if v > 0 else "."
	return s


## Removes cells from [param solution] in random order while the puzzle stays
## unique and solvable with techniques up to [param level]. Returns the givens.
static func dig(detector: TechniqueDetector, solution: PackedInt32Array, level: int,
		rng: RandomNumberGenerator) -> String:
	var puzzle: PackedInt32Array = solution.duplicate()
	var order: Array[int] = []
	for i: int in 81:
		order.append(i)
	_shuffle(order, rng)
	for cell: int in order:
		var saved: int = puzzle[cell]
		puzzle[cell] = 0
		var text: String = _to_text(puzzle)
		var keep_removed: bool = SolutionCounter.count(text, 2) == 1 \
				and bool(detector.solve_with(BoardState.from_string(text), level)["solved"])
		if not keep_removed:
			puzzle[cell] = saved
	return _to_text(puzzle)


## Searches for [param count] puzzles graded exactly [param technique_id].
## [param known_givens] is a set (Dictionary givens -> true) to reject;
## [param first_number] is the number of the first new id. Returns
## {"puzzles": Array[Dictionary] in pool format, "attempts": int}. Stops after
## [param attempt_limit] attempts (one attempt = one random grid, dug once).
static func generate(detector: TechniqueDetector, technique_id: String, count: int, seed_value: int,
		attempt_limit: int, known_givens: Dictionary, first_number: int) -> Dictionary:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	var level: int = level_of(detector, technique_id)
	var seen: Dictionary = known_givens.duplicate()
	var puzzles: Array[Dictionary] = []
	var attempts: int = 0
	while puzzles.size() < count and attempts < attempt_limit and level > 0:
		attempts += 1
		var solution: PackedInt32Array = random_grid(rng)
		var givens: String = dig(detector, solution, level, rng)
		if seen.has(givens) or not grade_accepts(detector, givens, technique_id):
			continue
		seen[givens] = true
		puzzles.append({
			"id": "%s-%03d" % [technique_id, first_number + puzzles.size()],
			"givens": givens,
			"solution": _to_text(solution),
			"technique": technique_id,
		})
	return {"puzzles": puzzles, "attempts": attempts}


## Serialises puzzles in the pool file format (tab indented, trailing newline).
static func to_json(technique_id: String, puzzles: Array) -> String:
	return JSON.stringify({"technique": technique_id, "puzzles": puzzles}, "\t", false) + "\n"
