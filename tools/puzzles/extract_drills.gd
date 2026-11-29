extends SceneTree
## Offline drill-state extractor (story 040). Never shipped in the app.
##
## A drill is a board frozen partway through a puzzle, at a point where the
## drill's technique is the next logical step: [method TechniqueDetector.next_step]
## limited to the technique's level returns that technique, so nothing simpler
## applies. Each puzzle of the technique's pool is walked step by step from its
## givens; every board where the target technique is next is a candidate state.
## No randomness: the same pool gives the same output.
##
## Run headless, user arguments go after the "--" separator:
## [codeblock]
## godot --headless --path . -s res://tools/puzzles/extract_drills.gd -- --per-puzzle=3
## [/codeblock]
## Arguments:
## - --technique=<id>    only this technique (default: every technique in the ladder)
## - --per-puzzle=<n>    most states kept per source puzzle (default 3)
## - --library=<dir>     puzzle pool to walk (default res://src/data/puzzles/)
## - --out-dir=<dir>     where <technique_id>.json is written (default res://src/data/drills/)
##
## Selection: the states of one walk are spread out, keeping the hits at
## positions floor(i * hits / per_puzzle) for i in 0..per_puzzle-1, so a puzzle
## contributes an early, a middle and a later state rather than three
## neighbours. States identical to one already kept (same values and
## candidates) are dropped.
##
## Output format (one drill per line):
## [codeblock]
## {"technique": "x_wing", "drills": [
##     {"id": "x_wing-001-s12", "source": "x_wing-001", "values": "..3.4...",
##      "candidates": ["", "15", "157", ...]}]}
## [/codeblock]
## [code]values[/code] is 81 characters ('.' = empty). [code]candidates[/code]
## holds 81 strings, the candidate digits of each cell in ascending order after
## the earlier steps' eliminations; filled cells have "". The id's sNN is the
## number of steps applied before the state. Exits 1 when a technique yields
## fewer than [constant MIN_DRILLS] states (the file is still written).
##
## Static functions are public so tests can call them:
## [codeblock]
## var tool: GDScript = load("res://tools/puzzles/extract_drills.gd")
## var drills: Array[Dictionary] = tool.extract(detector, "x_wing", library.puzzles_for("x_wing"), 3)
## [/codeblock]

const DEFAULT_LIBRARY: String = "res://src/data/puzzles/"
const DEFAULT_OUT_DIR: String = "res://src/data/drills/"
## A session needs this many distinct states (practice.json drills_per_session).
const MIN_DRILLS: int = 5


func _initialize() -> void:
	var args: Dictionary = parse_args(OS.get_cmdline_user_args())
	var detector: TechniqueDetector = TechniqueDetector.from_file()
	var library: PuzzleLibrary = PuzzleLibrary.from_directory(args.get("library", DEFAULT_LIBRARY))
	var per_puzzle_text: String = args.get("per-puzzle", "3")
	if detector == null or library == null or not per_puzzle_text.is_valid_int() or int(per_puzzle_text) < 1:
		push_error("usage: -- [--technique=<id> --per-puzzle=3 --library=<dir> --out-dir=<dir>]")
		quit(2)
		return
	var ids: Array[String] = []
	for t: Dictionary in detector.techniques:
		if not args.has("technique") or t["id"] == args["technique"]:
			ids.append(t["id"])
	if ids.is_empty():
		push_error("unknown technique: %s" % args["technique"])
		quit(2)
		return
	var out_dir: String = args.get("out-dir", DEFAULT_OUT_DIR)
	if not DirAccess.dir_exists_absolute(out_dir):
		push_error("output directory does not exist: %s" % out_dir)
		quit(2)
		return
	var short: bool = false
	for id: String in ids:
		var drills: Array[Dictionary] = extract(detector, id, library.puzzles_for(id), int(per_puzzle_text))
		var path: String = out_dir.path_join(id + ".json")
		var file: FileAccess = FileAccess.open(path, FileAccess.WRITE)
		if file == null or not file.store_string(to_json(id, drills)):
			push_error("cannot write %s" % path)
			quit(2)
			return
		file.close()
		var sources: Dictionary = {}
		for d: Dictionary in drills:
			sources[d["source"]] = true
		print("technique=%s drills=%d sources=%d out=%s" % [id, drills.size(), sources.size(), path])
		short = short or drills.size() < MIN_DRILLS
	quit(1 if short else 0)


## Parses "--key=value" arguments into a Dictionary of Strings.
static func parse_args(argv: PackedStringArray) -> Dictionary:
	var out: Dictionary = {}
	for arg: String in argv:
		if arg.begins_with("--") and arg.contains("="):
			var parts: PackedStringArray = arg.substr(2).split("=", true, 1)
			out[parts[0]] = parts[1]
	return out


## Walks [param givens] with the detector limited to the level of
## [param technique_id] and returns every state where that technique is the
## next step, in walk order: {"step": int (steps applied so far), "board": BoardState}.
static func walk_hits(detector: TechniqueDetector, givens: String, technique_id: String) -> Array[Dictionary]:
	var level: int = 0
	for t: Dictionary in detector.techniques:
		if t["id"] == technique_id:
			level = int(t["level"])
	var hits: Array[Dictionary] = []
	var board: BoardState = BoardState.from_string(givens)
	if level == 0 or board == null:
		return hits
	var steps: int = 0
	while not board.is_solved():
		var step: Dictionary = detector.next_step(board, level)
		if step["stuck"]:
			break
		if step["technique"] == technique_id:
			hits.append({"step": steps, "board": board.copy()})
		detector.apply_step(board, step)
		steps += 1
	return hits


## Drill states for [param technique_id] from [param puzzles] (pool format),
## at most [param per_puzzle] per puzzle, spread over the walk, deduplicated.
static func extract(detector: TechniqueDetector, technique_id: String, puzzles: Array[Dictionary],
		per_puzzle: int) -> Array[Dictionary]:
	var drills: Array[Dictionary] = []
	var seen: Dictionary = {}
	for puzzle: Dictionary in puzzles:
		var hits: Array[Dictionary] = walk_hits(detector, puzzle["givens"], technique_id)
		var picked: Array[int] = []
		for i: int in per_puzzle:
			var at: int = (i * hits.size()) / per_puzzle
			if at < hits.size() and not picked.has(at):
				picked.append(at)
		for at: int in picked:
			var board: BoardState = hits[at]["board"]
			var drill: Dictionary = {
				"id": "%s-s%02d" % [puzzle["id"], int(hits[at]["step"])],
				"source": puzzle["id"],
				"values": board.to_string_81(),
				"candidates": candidate_strings(board),
			}
			var key: String = drill["values"] + str(drill["candidates"])
			if not seen.has(key):
				seen[key] = true
				drills.append(drill)
	return drills


## The 81 candidate strings of [param board] (ascending digits, "" for filled cells).
static func candidate_strings(board: BoardState) -> Array[String]:
	var out: Array[String] = []
	for cell: int in BoardState.CELLS:
		var text: String = ""
		for digit: int in range(1, 10):
			if board.values[cell] == 0 and board.has_candidate(cell, digit):
				text += str(digit)
		out.append(text)
	return out


## Serialises drills in the drill file format: tab indented, one drill per
## line, trailing newline.
static func to_json(technique_id: String, drills: Array[Dictionary]) -> String:
	var lines: PackedStringArray = []
	for d: Dictionary in drills:
		lines.append("\t\t" + JSON.stringify(d, "", false))
	var body: String = ",\n".join(lines)
	return "{\n\t\"technique\": %s,\n\t\"drills\": [\n%s\n\t]\n}\n" % [JSON.stringify(technique_id), body]
