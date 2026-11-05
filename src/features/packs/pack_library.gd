class_name PackLibrary
extends RefCounted
## Puzzle packs (story 025, design/game-brief.md MVP feature 10): themed sets of puzzles,
## playable any time once unlocked by progress. Pure data/logic: no scene or UI.
##
## Data: [constant DEFAULT_PACKS_PATH] lists packs as {id, name, techniques}. A pack's
## puzzles are the union of its techniques' puzzles from a [PuzzleLibrary], in the
## listed technique order, so no puzzle data is duplicated:
## [codeblock]
## {"packs": [{"id": "beginner", "name": "Beginner", "techniques": ["naked_single", "hidden_single"]}]}
## [/codeblock]
##
## Unlock rule: a pack is unlocked when every one of its techniques is completed
## (lesson and practice done, [method ProgressState.is_completed]), or when the
## progress testing aid [member ProgressState.unlock_all] is on. Packs award no XP and
## never touch the streak; solved puzzles are kept in [member ProgressState.packs_solved].
##
## Example:
## [codeblock]
## var packs := PackLibrary.from_file(PackLibrary.DEFAULT_PACKS_PATH, PuzzleLibrary.from_directory())
## if packs.is_unlocked("beginner", progress):
##     var next: Dictionary = packs.play_order("beginner", progress)[0]
## [/codeblock]

## Default pack data file.
const DEFAULT_PACKS_PATH: String = "res://src/data/packs.json"

## The packs in file order: {id: String, name: String, techniques: Array[String]}.
var packs: Array[Dictionary] = []

var _puzzles: PuzzleLibrary


## Loads the packs at [param path] over [param puzzles]. Returns null (after
## push_error) when the file is missing or not a JSON object with a "packs" array, a
## pack lacks a string "id"/"name" or a non-empty "techniques" list of strings, an id
## repeats, or a technique has no puzzles in [param puzzles].
static func from_file(path: String, puzzles: PuzzleLibrary) -> PackLibrary:
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(path)) if FileAccess.file_exists(path) else null
	if not (parsed is Dictionary) or not ((parsed as Dictionary).get("packs") is Array) or puzzles == null:
		push_error("Pack data missing or malformed: " + path)
		return null
	var library := PackLibrary.new()
	library._puzzles = puzzles
	var seen: Array[String] = []
	for entry: Variant in (parsed as Dictionary)["packs"]:
		if not (entry is Dictionary):
			push_error("Pack entry is not an object: " + path)
			return null
		var data: Dictionary = entry
		if not (data.get("id") is String) or not (data.get("name") is String) \
				or not (data.get("techniques") is Array) or (data["techniques"] as Array).is_empty() \
				or seen.has(data["id"]):
			push_error("Pack entry malformed or repeated: %s" % str(data.get("id")))
			return null
		var techniques: Array[String] = []
		for technique: Variant in data["techniques"]:
			if not (technique is String) or puzzles.puzzles_for(technique).is_empty():
				push_error("Pack %s names a technique without puzzles: %s" % [data["id"], str(technique)])
				return null
			techniques.append(technique)
		seen.append(data["id"])
		library.packs.append({"id": data["id"], "name": data["name"], "techniques": techniques})
	return library


## The pack with [param pack_id] (empty Dictionary when unknown).
func pack(pack_id: String) -> Dictionary:
	for entry: Dictionary in packs:
		if entry["id"] == pack_id:
			return entry
	return {}


## Every puzzle of [param pack_id] ({id, givens, solution, technique}), technique by
## technique in the pack's order. Empty for an unknown pack.
func puzzles_for(pack_id: String) -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	for technique: String in pack(pack_id).get("techniques", []):
		result.append_array(_puzzles.puzzles_for(technique))
	return result


## The first technique of [param pack_id] that [param progress] has not completed, or
## "" when the pack is unlocked (see the unlock rule above).
func locked_by(pack_id: String, progress: ProgressState) -> String:
	if progress.unlock_all:
		return ""
	for technique: String in pack(pack_id).get("techniques", []):
		if not progress.is_completed(technique):
			return technique
	return ""


## True when [param pack_id] is a known pack and [param progress] unlocks it.
func is_unlocked(pack_id: String, progress: ProgressState) -> bool:
	return not pack(pack_id).is_empty() and locked_by(pack_id, progress).is_empty()


## How many puzzles of [param pack_id] are in [member ProgressState.packs_solved].
func solved_count(pack_id: String, progress: ProgressState) -> int:
	return puzzles_for(pack_id).filter(
			func(p: Dictionary) -> bool: return progress.is_pack_puzzle_solved(p["id"])).size()


## The puzzles to play when [param pack_id] is opened: the unsolved ones in pack order,
## or, when every puzzle is already solved (a replay), all of them in pack order.
func play_order(pack_id: String, progress: ProgressState) -> Array[Dictionary]:
	var all: Array[Dictionary] = puzzles_for(pack_id)
	var unsolved: Array[Dictionary] = all.filter(
			func(p: Dictionary) -> bool: return not progress.is_pack_puzzle_solved(p["id"]))
	return unsolved if not unsolved.is_empty() else all
