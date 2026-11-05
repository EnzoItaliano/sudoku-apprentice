class_name PracticeSession
extends RefCounted
## State of one practice session for a single technique: hearts, the puzzle set
## and the player's correct entries. No scene or UI dependency, so it can be
## driven by a test. Implements story 005 (design/game-brief.md, MVP feature 5).
##
## Rules: a placement is judged against the puzzle's unique solution, not against
## the technique ladder, so a correct digit found with a harder technique is
## accepted. A wrong digit costs exactly one heart. At zero hearts the session
## restarts with full hearts and a fresh puzzle set from puzzle 1.
##
## Example:
## [codeblock]
## var settings: Dictionary = PracticeSession.load_settings()
## var session := PracticeSession.create(PuzzleLibrary.from_directory(),
##         TechniqueDetector.from_file(), "naked_pair", settings)
## var verdict: PracticeSession.Verdict = session.place(12, 5)
## var step: Dictionary = session.hint()  # costs nothing
## [/codeblock]

## Emitted with the new heart count whenever hearts change (also on refill).
signal hearts_changed(hearts: int)
## Emitted with the index of the puzzle the player just solved.
signal puzzle_solved(index: int)
## Emitted when running out of hearts restarted the session.
signal session_restarted
## Emitted once when every puzzle of the session is solved.
signal session_completed

## Result of [method place].
enum Verdict {
	## Ignored: given cell, out-of-range input or a finished session.
	IGNORED,
	## The digit equals the solution and is recorded.
	CORRECT,
	## The digit is wrong; one heart was lost.
	WRONG,
}

## Default tuning file.
const DEFAULT_SETTINGS_PATH: String = "res://src/data/practice.json"

## Technique being practised (id from the ladder).
var technique_id: String = ""
## Hearts left.
var hearts: int = 0
## Hearts a fresh or restarted session starts with.
var max_hearts: int = 0
## Index of the current puzzle in [member puzzles].
var puzzle_index: int = 0
## True once every puzzle is solved.
var is_complete: bool = false
## The puzzles of this session ({id, givens, solution, technique}); read-only.
var puzzles: Array[Dictionary] = []

var _library: PuzzleLibrary
var _detector: TechniqueDetector
var _level: int = 0
var _count: int = 0
var _rng: RandomNumberGenerator
var _entries: PackedInt32Array = PackedInt32Array()
var _filled: int = 0
var _empty_total: int = 0


## Validates practice settings read from JSON. Returns
## [code]{"hearts": int, "puzzles_per_session": int}[/code], or an empty
## Dictionary (after push_error) when a value is missing or not a whole number >= 1.
static func parse_settings(data: Variant) -> Dictionary:
	if not (data is Dictionary):
		push_error("Practice settings are not a JSON object")
		return {}
	var result: Dictionary = {}
	for key: String in ["hearts", "puzzles_per_session"]:
		var value: Variant = (data as Dictionary).get(key)
		if not (value is float or value is int) or float(value) != floorf(float(value)) or int(value) < 1:
			push_error("Practice setting '%s' must be a whole number >= 1" % key)
			return {}
		result[key] = int(value)
	return result


## Reads and validates the settings file at [param path]. Empty Dictionary on failure.
static func load_settings(path: String = DEFAULT_SETTINGS_PATH) -> Dictionary:
	var file: FileAccess = FileAccess.open(path, FileAccess.READ)
	if file == null:
		push_error("Practice settings not found: " + path)
		return {}
	return parse_settings(JSON.parse_string(file.get_as_text()))


## Builds a session for [param technique_id] from validated [param settings]
## (see [method parse_settings]). The puzzle count is capped at what the library
## holds. Returns null (after push_error) for an unknown technique or no puzzles.
static func create(library: PuzzleLibrary, detector: TechniqueDetector, technique_id: String,
		settings: Dictionary, rng: RandomNumberGenerator = null) -> PracticeSession:
	var level: int = 0
	for entry: Dictionary in detector.techniques:
		if entry["id"] == technique_id:
			level = int(entry["level"])
	var available: int = library.puzzles_for(technique_id).size()
	if level == 0 or available == 0:
		push_error("Unknown technique or no puzzles for it: " + technique_id)
		return null
	var session := PracticeSession.new()
	session.technique_id = technique_id
	session.max_hearts = int(settings["hearts"])
	session._library = library
	session._detector = detector
	session._level = level
	session._count = mini(int(settings["puzzles_per_session"]), available)
	session._rng = rng
	session._start_set()
	return session


## Number of puzzles in this session.
func puzzle_count() -> int:
	return puzzles.size()


## The puzzle the player is on (the last one once the session is complete).
func current_puzzle() -> Dictionary:
	return puzzles[puzzle_index]


## Judges [param digit] for [param cell] against the unique solution. See [enum Verdict].
func place(cell: int, digit: int) -> Verdict:
	var puzzle: Dictionary = current_puzzle()
	if is_complete or cell < 0 or cell >= BoardState.CELLS or digit < 1 or digit > 9 \
			or (puzzle["givens"] as String)[cell] != ".":
		return Verdict.IGNORED
	if digit != str(puzzle["solution"])[cell].to_int():
		hearts -= 1
		hearts_changed.emit(hearts)
		if hearts <= 0:
			_start_set()
			hearts_changed.emit(hearts)
			session_restarted.emit()
		return Verdict.WRONG
	if _entries[cell] == 0:
		_filled += 1
	_entries[cell] = digit
	if _filled == _empty_total:
		_finish_puzzle()
	return Verdict.CORRECT


## Removes the recorded entry of [param cell] (the player cleared their digit).
func clear(cell: int) -> void:
	if is_complete or cell < 0 or cell >= BoardState.CELLS or _entries[cell] == 0:
		return
	_entries[cell] = 0
	_filled -= 1


## True if [param cell] holds a recorded correct entry.
func has_entry(cell: int) -> bool:
	return cell >= 0 and cell < BoardState.CELLS and _entries[cell] != 0


## The recorded correct digit of [param cell], or 0 if none (or cell outside 0..80).
func entry(cell: int) -> int:
	if cell < 0 or cell >= BoardState.CELLS:
		return 0
	return _entries[cell]


## The next step the detector finds on the current puzzle plus the player's
## correct entries, limited to this technique's ladder level. Same shape as
## [method TechniqueDetector.next_step]. Costs nothing.
##
## Technique rule (story 014): the hint names the EASIEST technique that applies
## now, not the puzzle's hardest one, so every hint is a step that makes progress.
##
## [param notes] is the player's pencil notes (81 masks, bit d-1 = digit d noted;
## 0 = no notes in that cell). An elimination step is skipped once the player has
## already removed every candidate it targets from their notes, so the hint moves
## on to the next step instead of repeating. Only eliminations the detector itself
## found are ever skipped: a wrong note changes nothing about what is true. With no
## notes (the default) the result is the plain detector step.
func hint(notes: PackedInt32Array = PackedInt32Array()) -> Dictionary:
	var board: BoardState = BoardState.from_string(current_puzzle()["givens"])
	for cell: int in BoardState.CELLS:
		if _entries[cell] != 0:
			board.place(cell, _entries[cell])
	var use_notes: bool = notes.size() == BoardState.CELLS
	# Each pass either returns or removes at least one candidate, so it is bounded.
	for _pass: int in BoardState.CELLS * BoardState.SIZE:
		var step: Dictionary = _detector.next_step(board, _level)
		if step["stuck"] or not use_notes or not (step["placements"] as Array).is_empty():
			return step
		var pending: Array[Dictionary] = []
		for e: Dictionary in step["eliminations"]:
			var mask: int = notes[int(e["cell"])]
			if mask == 0 or (mask & (1 << (int(e["digit"]) - 1))) != 0:
				pending.append(e)
		if not pending.is_empty():
			step["eliminations"] = pending
			return step
		var changed: bool = false
		for e: Dictionary in step["eliminations"]:
			changed = board.eliminate(int(e["cell"]), int(e["digit"])) or changed
		if not changed:
			return step
	return {"stuck": true}


func _finish_puzzle() -> void:
	var solved: int = puzzle_index
	if puzzle_index == puzzles.size() - 1:
		is_complete = true
		puzzle_solved.emit(solved)
		session_completed.emit()
		return
	puzzle_index += 1
	_reset_entries()
	puzzle_solved.emit(solved)


func _start_set() -> void:
	hearts = max_hearts
	puzzle_index = 0
	is_complete = false
	puzzles.clear()
	var used: Array[String] = []
	for i: int in _count:
		var puzzle: Dictionary = _library.pick(technique_id, used, _rng)
		used.append(puzzle["id"])
		puzzles.append(puzzle)
	_reset_entries()


func _reset_entries() -> void:
	_entries.resize(BoardState.CELLS)
	_entries.fill(0)
	_filled = 0
	_empty_total = (current_puzzle()["givens"] as String).count(".")
