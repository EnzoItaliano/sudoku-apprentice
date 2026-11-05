class_name PuzzleLibrary
extends RefCounted
## Serves curated sudoku puzzles grouped by the hardest technique they require.
##
## Data lives in one JSON file per technique inside a directory (default
## [constant DEFAULT_PUZZLES_DIR]):
## [codeblock]
## {"technique": "x_wing", "puzzles": [
##     {"id": "x_wing-001", "givens": "53..7....", "solution": "5346789..", "technique": "x_wing"}]}
## [/codeblock]
## Pure data/logic: no Node, scene or autoload. Not thread-safe.
##
## Example:
## [codeblock]
## var library := PuzzleLibrary.from_directory()
## var seen: Array[String] = []
## var puzzle: Dictionary = library.pick("x_wing", seen)
## seen.append(puzzle["id"])
## [/codeblock]

const DEFAULT_PUZZLES_DIR: String = "res://src/data/puzzles/"

var _by_technique: Dictionary = {}


## Loads every [code]*.json[/code] file in [param directory]. Returns null if the
## directory is missing or empty of puzzle files, or if any file is malformed
## (not a JSON object, no "technique" string, or a puzzle lacking string
## "id"/"givens"/"solution"/"technique").
static func from_directory(directory: String = DEFAULT_PUZZLES_DIR) -> PuzzleLibrary:
	if not DirAccess.dir_exists_absolute(directory):
		return null
	var files: PackedStringArray = DirAccess.get_files_at(directory)
	var library := PuzzleLibrary.new()
	for file_name: String in files:
		if not file_name.ends_with(".json"):
			continue
		var file: FileAccess = FileAccess.open(directory.path_join(file_name), FileAccess.READ)
		if file == null:
			return null
		var parsed: Variant = JSON.parse_string(file.get_as_text())
		if not (parsed is Dictionary):
			return null
		var data: Dictionary = parsed
		if not (data.get("technique") is String) or not (data.get("puzzles") is Array):
			return null
		var list: Array[Dictionary] = []
		for entry: Variant in data["puzzles"]:
			if not (entry is Dictionary):
				return null
			var puzzle: Dictionary = entry
			for key: String in ["id", "givens", "solution", "technique"]:
				if not (puzzle.get(key) is String):
					return null
			list.append(puzzle)
		library._by_technique[data["technique"]] = list
	if library._by_technique.is_empty():
		return null
	return library


## Builds a library from already loaded [param puzzles] ({id, givens, solution,
## technique}), grouped by their "technique". Used for a fixed set such as the one
## puzzle of the daily challenge (story 024).
##
## Example: [code]var one := PuzzleLibrary.from_puzzles([library.puzzles_for("x_wing")[0]])[/code]
static func from_puzzles(puzzles: Array[Dictionary]) -> PuzzleLibrary:
	var library := PuzzleLibrary.new()
	for puzzle: Dictionary in puzzles:
		if not library._by_technique.has(puzzle["technique"]):
			library._by_technique[puzzle["technique"]] = [] as Array[Dictionary]
		(library._by_technique[puzzle["technique"]] as Array[Dictionary]).append(puzzle)
	return library


## Returns all puzzles for [param technique_id] (empty if the technique is
## unknown). Each puzzle is {id, givens, solution, technique}.
func puzzles_for(technique_id: String) -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	result.assign(_by_technique.get(technique_id, []))
	return result


## Returns one puzzle for [param technique_id], preferring one whose id is not in
## [param exclude_ids]. If every puzzle is excluded (or only one exists) a
## puzzle is still returned. Returns an empty Dictionary for an unknown
## technique. Pass a seeded [param rng] for deterministic picks.
func pick(technique_id: String, exclude_ids: Array[String] = [],
		rng: RandomNumberGenerator = null) -> Dictionary:
	var all: Array[Dictionary] = puzzles_for(technique_id)
	if all.is_empty():
		return {}
	var fresh: Array[Dictionary] = all.filter(
			func(p: Dictionary) -> bool: return not exclude_ids.has(p["id"]))
	var pool: Array[Dictionary] = fresh if not fresh.is_empty() else all
	if rng == null:
		rng = RandomNumberGenerator.new()
		rng.randomize()
	return pool[rng.randi_range(0, pool.size() - 1)]
