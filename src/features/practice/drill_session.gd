class_name DrillSession
extends RefCounted
## State of one drill session for a single technique: hearts, the drill set and
## the player's progress on the current drill. No scene or UI dependency, so it
## can be driven by a test. Implements story 040 (design/game-brief.md, MVP
## feature 5: practice after a lesson is "find the technique" drills).
##
## A drill is a board frozen partway through a puzzle where the technique is the
## next logical step (data in [constant DEFAULT_DRILLS_DIR], made by
## tools/puzzles/extract_drills.gd). Any valid instance of the technique on the
## board counts, found with [method TechniqueDetector.find_all] when the drill starts.
##
## Rules:
## - Move-only techniques (listed in practice.json "move_only_techniques"): the
##   drill is in [constant Phase.MOVE]; [method place] a digit that a placement of
##   any instance allows. Correct completes the drill.
## - Every other technique: [constant Phase.SELECT], the player [method toggle_cell]s
##   cells and calls [method confirm_selection]. The selection is correct when it is
##   exactly the cells of an instance. Then [constant Phase.ELIMINATE]: each
##   [method eliminate] must be one of that pattern's eliminations, and the drill
##   completes once all of them are removed. When several instances share the
##   same cells (e.g. a naked pair seen from its row and from its box), the
##   pattern's eliminations are the union of theirs.
## - A wrong placement, wrong confirm or wrong elimination costs exactly one
##   heart. At zero hearts the session restarts with full hearts and a fresh drill
##   set from drill 1. Removing a candidate that is already gone is ignored.
## - [method hint] costs nothing and never completes anything.
##
## Example:
## [codeblock]
## var settings: Dictionary = DrillSession.load_settings()
## var session := DrillSession.create(DrillSession.load_drills("x_wing"),
##         TechniqueDetector.from_file(), "x_wing", settings)
## session.toggle_cell(10)
## var verdict: DrillSession.Verdict = session.confirm_selection()
## var hint: Dictionary = session.hint()  # {"cell": int, "digit": int}
## [/codeblock]

## Emitted with the new heart count whenever hearts change (also on refill).
signal hearts_changed(hearts: int)
## Emitted when a correct confirm moves the drill from SELECT to ELIMINATE.
signal phase_changed(phase: Phase)
## Emitted with the index of the drill the player just finished. When it is not
## the last one, the next drill is already set up ([member board], [member phase]).
signal drill_completed(index: int)
## Emitted when running out of hearts restarted the session (drill 1 is set up).
signal session_restarted
## Emitted once when every drill of the session is finished.
signal session_completed

## Result of a player action.
enum Verdict {
	## Ignored: wrong phase, filled cell, out-of-range input, empty selection,
	## a candidate that is not there, or a finished session. No heart is lost.
	IGNORED,
	## The action is right and was applied.
	CORRECT,
	## The action is wrong; one heart was lost and nothing was applied.
	WRONG,
}

## What the current drill expects from the player.
enum Phase {
	## Move-only technique: place the digit the technique allows.
	MOVE,
	## Pattern technique, step 1: select the pattern's cells, then confirm.
	SELECT,
	## Pattern technique, step 2: remove every candidate the pattern eliminates.
	ELIMINATE,
}

## Default tuning file (shared with [PracticeSession]).
const DEFAULT_SETTINGS_PATH: String = "res://src/data/practice.json"
## Default directory of drill files, one [code]<technique_id>.json[/code] each.
const DEFAULT_DRILLS_DIR: String = "res://src/data/drills/"

## Technique being drilled (id from the ladder).
var technique_id: String = ""
## True when the technique is move-only (from settings "move_only_techniques").
var is_move_only: bool = false
## Hearts left.
var hearts: int = 0
## Hearts a fresh or restarted session starts with.
var max_hearts: int = 0
## Index of the current drill in [member drills].
var drill_index: int = 0
## True once every drill is finished.
var is_complete: bool = false
## What the current drill expects. See [enum Phase].
var phase: Phase = Phase.MOVE
## The drills of this session ({id, source, values, candidates}); read-only.
var drills: Array[Dictionary] = []
## The current drill's board: values plus candidates, updated by correct
## placements and eliminations. Read-only for callers.
var board: BoardState
## Set when running out of hearts restarted the session: the drill the player failed, to
## explain it. [code]{"board": BoardState (the drill as it was first shown), "step":
## Dictionary (technique, cells, placements, eliminations, as
## [method StepExplainer.explain] reads it)}[/code]. Empty until a restart happens.
var failure: Dictionary = {}

var _pool: Array[Dictionary] = []
var _detector: TechniqueDetector
var _count: int = 0
var _rng: RandomNumberGenerator
var _instances: Array[Dictionary] = []
var _selected: Array[int] = []
var _pattern: Array[int] = []
var _remaining: Array[Dictionary] = []


## Validates drill settings read from JSON. Returns
## [code]{"hearts": int, "drills_per_session": int, "move_only_techniques": PackedStringArray}[/code],
## or an empty Dictionary (after push_error) when a count is missing or not a
## whole number >= 1, or the move-only list is not an array of strings.
static func parse_settings(data: Variant) -> Dictionary:
	if not (data is Dictionary):
		push_error("Drill settings are not a JSON object")
		return {}
	var result: Dictionary = {}
	for key: String in ["hearts", "drills_per_session"]:
		var value: Variant = (data as Dictionary).get(key)
		if not (value is float or value is int) or float(value) != floorf(float(value)) or int(value) < 1:
			push_error("Drill setting '%s' must be a whole number >= 1" % key)
			return {}
		result[key] = int(value)
	var list: Variant = (data as Dictionary).get("move_only_techniques")
	if not (list is Array):
		push_error("Drill setting 'move_only_techniques' must be an array of technique ids")
		return {}
	var ids := PackedStringArray()
	for id: Variant in list:
		if not (id is String):
			push_error("Drill setting 'move_only_techniques' must be an array of technique ids")
			return {}
		ids.append(id)
	result["move_only_techniques"] = ids
	return result


## Reads and validates the settings file at [param path]. Empty Dictionary on failure.
static func load_settings(path: String = DEFAULT_SETTINGS_PATH) -> Dictionary:
	var file: FileAccess = FileAccess.open(path, FileAccess.READ)
	if file == null:
		push_error("Drill settings not found: " + path)
		return {}
	return parse_settings(JSON.parse_string(file.get_as_text()))


## Validates a parsed drill file for [param expected_technique]. Returns the
## drills as {id: String, source: String, values: String, candidates:
## PackedInt32Array (81 masks, bit d-1 = digit d)}, or an empty array (after
## push_error) when the file is not in the format of src/data/drills/README.md,
## names another technique, or lists a candidate its row, column or box rules out.
static func parse_drills(data: Variant, expected_technique: String) -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	if not (data is Dictionary) or (data as Dictionary).get("technique") != expected_technique \
			or not ((data as Dictionary).get("drills") is Array):
		push_error("Drill file is not a drill set for " + expected_technique)
		return result
	for entry: Variant in (data as Dictionary)["drills"]:
		var drill: Dictionary = entry if entry is Dictionary else {}
		var values: Variant = drill.get("values")
		var texts: Variant = drill.get("candidates")
		var start: BoardState = BoardState.from_string(values) if values is String else null
		if not (drill.get("id") is String) or not (drill.get("source") is String) or start == null \
				or not (texts is Array) or (texts as Array).size() != BoardState.CELLS:
			push_error("Malformed drill in the %s drill set" % expected_technique)
			return [] as Array[Dictionary]
		var masks := PackedInt32Array()
		masks.resize(BoardState.CELLS)
		for cell: int in BoardState.CELLS:
			var text: Variant = (texts as Array)[cell]
			var mask: int = _mask_of(text) if text is String else -1
			var filled: bool = start.values[cell] != 0
			if mask < 0 or (filled and mask != 0) or (not filled and mask == 0) \
					or (mask & ~start.candidates[cell]) != 0:
				push_error("Drill %s has invalid candidates in cell %d" % [drill["id"], cell])
				return [] as Array[Dictionary]
			masks[cell] = mask
		result.append({"id": drill["id"], "source": drill["source"], "values": values,
				"candidates": masks})
	if result.is_empty():
		push_error("Drill set for %s is empty" % expected_technique)
	return result


## Reads and validates [code]<technique_id>.json[/code] in [param directory].
## Empty array (after push_error) on failure. See [method parse_drills].
static func load_drills(technique: String, directory: String = DEFAULT_DRILLS_DIR) -> Array[Dictionary]:
	var path: String = directory.path_join(technique + ".json")
	var file: FileAccess = FileAccess.open(path, FileAccess.READ)
	if file == null:
		push_error("Drill file not found: " + path)
		return [] as Array[Dictionary]
	return parse_drills(JSON.parse_string(file.get_as_text()), technique)


## Builds a session for [param technique] from validated [param pool] (see
## [method parse_drills]) and [param settings] (see [method parse_settings]).
## The drill count is capped at the pool size; drills are picked with
## [param rng] (randomized when null), preferring distinct source puzzles.
## Returns null (after push_error) for a technique not in the ladder or an empty pool.
static func create(pool: Array[Dictionary], detector: TechniqueDetector, technique: String,
		settings: Dictionary, rng: RandomNumberGenerator = null) -> DrillSession:
	var known: bool = false
	for entry: Dictionary in detector.techniques:
		known = known or entry["id"] == technique
	if not known or pool.is_empty():
		push_error("Unknown technique or no drills for it: " + technique)
		return null
	var session := DrillSession.new()
	session.technique_id = technique
	session.is_move_only = (settings["move_only_techniques"] as PackedStringArray).has(technique)
	session.max_hearts = int(settings["hearts"])
	session._pool = pool
	session._detector = detector
	session._count = mini(int(settings["drills_per_session"]), pool.size())
	if rng == null:
		rng = RandomNumberGenerator.new()
		rng.randomize()
	session._rng = rng
	session._start_set()
	return session


## Number of drills in this session.
func drill_count() -> int:
	return drills.size()


## The drill the player is on (the last one once the session is complete).
func current_drill() -> Dictionary:
	return drills[drill_index]


## [constant Phase.MOVE] only: judges putting [param digit] in [param cell].
## Correct when it is a placement of any instance; the digit is placed and the
## drill completes. See [enum Verdict].
func place(cell: int, digit: int) -> Verdict:
	if is_complete or phase != Phase.MOVE or not _is_open_cell(cell) or digit < 1 or digit > 9:
		return Verdict.IGNORED
	for instance: Dictionary in _instances:
		for p: Dictionary in instance["placements"]:
			if int(p["cell"]) == cell and int(p["digit"]) == digit:
				board.place(cell, digit)
				_finish_drill()
				return Verdict.CORRECT
	_lose_heart()
	return Verdict.WRONG


## [constant Phase.SELECT] only: adds [param cell] to the selection or removes
## it. Returns true when the cell is selected afterwards; false when it was
## deselected or the call was ignored (wrong phase, filled cell, out of range).
func toggle_cell(cell: int) -> bool:
	if is_complete or phase != Phase.SELECT or not _is_open_cell(cell):
		return false
	if _selected.has(cell):
		_selected.erase(cell)
		return false
	_selected.append(cell)
	return true


## True when [param cell] is in the current selection.
func is_selected(cell: int) -> bool:
	return _selected.has(cell)


## The selected cells, ascending.
func selected_cells() -> Array[int]:
	var cells: Array[int] = _selected.duplicate()
	cells.sort()
	return cells


## Empties the selection (no cost).
func clear_selection() -> void:
	_selected.clear()


## [constant Phase.SELECT] only: judges the selection. Correct when it equals the
## cells of any instance: the phase becomes [constant Phase.ELIMINATE] and
## [signal phase_changed] fires. Wrong costs a heart and keeps the selection.
## An empty selection is ignored.
func confirm_selection() -> Verdict:
	if is_complete or phase != Phase.SELECT or _selected.is_empty():
		return Verdict.IGNORED
	var chosen: Array[int] = selected_cells()
	var union: Array[Dictionary] = []
	for instance: Dictionary in _instances:
		if _sorted_cells(instance) != chosen:
			continue
		for e: Dictionary in instance["eliminations"]:
			if not _has_move(union, int(e["cell"]), int(e["digit"])):
				union.append({"cell": int(e["cell"]), "digit": int(e["digit"])})
	if union.is_empty():
		_lose_heart()
		return Verdict.WRONG
	_pattern = chosen
	_remaining = union
	phase = Phase.ELIMINATE
	phase_changed.emit(phase)
	return Verdict.CORRECT


## [constant Phase.ELIMINATE] only: judges removing candidate [param digit] from
## [param cell]. Correct when the confirmed pattern eliminates it: the candidate
## is removed from [member board], and the drill completes when none are left.
## A candidate that is not on the board (already removed) is ignored.
func eliminate(cell: int, digit: int) -> Verdict:
	if is_complete or phase != Phase.ELIMINATE or not _is_open_cell(cell) or digit < 1 or digit > 9 \
			or not board.has_candidate(cell, digit):
		return Verdict.IGNORED
	for i: int in _remaining.size():
		if int(_remaining[i]["cell"]) == cell and int(_remaining[i]["digit"]) == digit:
			board.eliminate(cell, digit)
			_remaining.remove_at(i)
			if _remaining.is_empty():
				_finish_drill()
			return Verdict.CORRECT
	_lose_heart()
	return Verdict.WRONG


## The confirmed pattern's cells (ascending) in [constant Phase.ELIMINATE];
## empty in the other phases.
func pattern_cells() -> Array[int]:
	return _pattern.duplicate() if phase == Phase.ELIMINATE else [] as Array[int]


## The pattern's eliminations not yet removed ({cell, digit}) in
## [constant Phase.ELIMINATE]; empty in the other phases.
func remaining_eliminations() -> Array[Dictionary]:
	return _remaining.duplicate(true) if phase == Phase.ELIMINATE else [] as Array[Dictionary]


## A nudge that solves nothing. Costs nothing. Returns
## [code]{"cell": int, "digit": int}[/code]:
## - MOVE: the cell of an instance's placement, digit 0.
## - SELECT: one cell of an instance that is not selected yet (an instance
##   containing the whole current selection is preferred), digit 0.
## - ELIMINATE: one remaining elimination, with its digit.
## Empty Dictionary once the session is complete.
func hint() -> Dictionary:
	if is_complete:
		return {}
	match phase:
		Phase.MOVE:
			var p: Dictionary = (_instances[0]["placements"] as Array)[0]
			return {"cell": int(p["cell"]), "digit": 0}
		Phase.SELECT:
			var target: Dictionary = _instances[0]
			for instance: Dictionary in _instances:
				var cells: Array = instance["cells"]
				if not _selected.is_empty() and _selected.all(func(c: int) -> bool: return cells.has(c)):
					target = instance
					break
			for cell: int in target["cells"]:
				if not _selected.has(int(cell)):
					return {"cell": int(cell), "digit": 0}
			# Every cell of the pattern is selected: nothing left to point at.
			return {}
	return {"cell": int(_remaining[0]["cell"]), "digit": int(_remaining[0]["digit"])}


func _is_open_cell(cell: int) -> bool:
	return cell >= 0 and cell < BoardState.CELLS and board.values[cell] == 0


func _lose_heart() -> void:
	hearts -= 1
	hearts_changed.emit(hearts)
	if hearts <= 0:
		failure = _describe_failure()
		_start_set()
		hearts_changed.emit(hearts)
		session_restarted.emit()


# The failed drill and the instance of the technique to show: the confirmed pattern when
# the player got that far, else the instance sharing most cells with the selection.
func _describe_failure() -> Dictionary:
	var drill: Dictionary = current_drill()
	var first_board: BoardState = BoardState.from_string(drill["values"])
	first_board.candidates = (drill["candidates"] as PackedInt32Array).duplicate()
	var chosen: Dictionary = {}
	var best: int = -1
	for instance: Dictionary in _instances:
		var shared: int = 0
		if phase == Phase.ELIMINATE:
			shared = 1000 if _sorted_cells(instance) == _pattern else 0
		else:
			for cell: int in _selected:
				shared += 1 if (instance["cells"] as Array).has(cell) else 0
		if shared > best:
			best = shared
			chosen = instance
	if chosen.is_empty():
		return {}
	var step: Dictionary = chosen.duplicate()
	step["technique"] = technique_id
	return {"board": first_board, "step": step}


func _finish_drill() -> void:
	var finished: int = drill_index
	if drill_index == drills.size() - 1:
		is_complete = true
		drill_completed.emit(finished)
		session_completed.emit()
		return
	drill_index += 1
	_start_drill()
	drill_completed.emit(finished)


func _start_set() -> void:
	hearts = max_hearts
	drill_index = 0
	is_complete = false
	var order: Array[int] = []
	for i: int in _pool.size():
		order.append(i)
	for i: int in range(order.size() - 1, 0, -1):
		var j: int = _rng.randi_range(0, i)
		var tmp: int = order[i]
		order[i] = order[j]
		order[j] = tmp
	# Distinct source puzzles first, then fill with the rest in shuffled order.
	var chosen: Array[int] = []
	var sources: Dictionary = {}
	for i: int in order:
		if chosen.size() < _count and not sources.has(_pool[i]["source"]):
			sources[_pool[i]["source"]] = true
			chosen.append(i)
	for i: int in order:
		if chosen.size() < _count and not chosen.has(i):
			chosen.append(i)
	drills.clear()
	for i: int in chosen:
		drills.append(_pool[i])
	_start_drill()


func _start_drill() -> void:
	var drill: Dictionary = current_drill()
	board = BoardState.from_string(drill["values"])
	board.candidates = (drill["candidates"] as PackedInt32Array).duplicate()
	_instances = _detector.find_all(technique_id, board)
	phase = Phase.MOVE if is_move_only else Phase.SELECT
	_selected.clear()
	_pattern.clear()
	_remaining.clear()


static func _mask_of(text: String) -> int:
	var mask: int = 0
	for ch: String in text:
		if ch < "1" or ch > "9":
			return -1
		mask |= 1 << (ch.to_int() - 1)
	return mask


static func _sorted_cells(instance: Dictionary) -> Array[int]:
	var cells: Array[int] = []
	for cell: Variant in instance["cells"]:
		cells.append(int(cell))
	cells.sort()
	return cells


static func _has_move(list: Array[Dictionary], cell: int, digit: int) -> bool:
	for m: Dictionary in list:
		if int(m["cell"]) == cell and int(m["digit"]) == digit:
			return true
	return false
