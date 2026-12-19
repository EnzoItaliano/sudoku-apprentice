class_name ProgressStore
extends RefCounted
## Saves and loads [ProgressState] as versioned JSON in the engine's user storage
## (works on desktop, web and mobile). No network, no account. Not thread-safe.
##
## Example:
## [codeblock]
## var store := ProgressStore.new()
## var progress := store.load_progress(ids, rewards)
## progress.progress_changed.connect(func() -> void: store.save(progress))
## [/codeblock]

## Default save location (engine user storage).
const DEFAULT_SAVE_PATH: String = "user://progress.json"
## Save format version written by [method save]. Version 2 (story 024) adds
## daily_completed_day; packs_solved (story 025) is an optional version-2 field.
const SAVE_VERSION: int = 2
## Oldest version still loaded; a file with a version outside
## [constant OLDEST_LOADABLE_VERSION]..[constant SAVE_VERSION] is ignored (fresh progress).
const OLDEST_LOADABLE_VERSION: int = 1

var _path: String


## Creates a store writing to [param save_path].
func _init(save_path: String = DEFAULT_SAVE_PATH) -> void:
	_path = save_path


## The save file path in use.
func path() -> String:
	return _path


## True when a save file exists.
func exists() -> bool:
	return FileAccess.file_exists(_path)


## Deletes the save file (no-op when missing).
func delete() -> void:
	if exists():
		DirAccess.remove_absolute(_path)


## Writes [param progress] atomically (temp file, then rename). Returns true on success.
## On any failure it returns false and the previous save file is left untouched.
## An orphan [code].tmp[/code] file is never read back (recovery is deliberately not done).
func save(progress: ProgressState) -> bool:
	var data: Dictionary = progress.to_dict()
	data["version"] = SAVE_VERSION
	var temp_path: String = _temp_path()
	var file: FileAccess = FileAccess.open(temp_path, FileAccess.WRITE)
	if file == null:
		push_warning("Progress save failed to open %s (error %d)" % [temp_path, FileAccess.get_open_error()])
		return false
	var stored: bool = file.store_string(JSON.stringify(data))
	file.close()
	if not stored:
		push_warning("Progress save failed to write %s" % temp_path)
		DirAccess.remove_absolute(temp_path)
		return false
	var err: Error = DirAccess.rename_absolute(temp_path, _path)
	if err != OK:
		push_warning("Progress save failed to rename (error %d)" % err)
		DirAccess.remove_absolute(temp_path)
		return false
	return true


## Loads saved progress. Never returns null: a missing, unreadable, corrupt or
## unknown-version file gives a fresh state. Corrupt includes xp, streak or day above
## the [ProgressState] MAX_* constants and a last_played_day more than one day after today. Unknown technique ids are dropped.
## A version-1 file has no daily_completed_day (not done); a daily_completed_day more
## than one day after today (the last_played_day rule) is treated as absent.
## An absent packs_solved means none solved, and one that is not a list of strings makes
## the file corrupt. Puzzle ids not in [param puzzle_ids] (the known pack puzzles) are
## dropped; an empty [param puzzle_ids] means the set is unknown, so every saved id is
## kept (a puzzle library that failed to load must not wipe the packs progress).
## [param order] technique ids, [param rewards] and [param clock] go to the new state.
func load_progress(order: Array[String], rewards: Dictionary = {}, clock: Callable = Callable(),
		puzzle_ids: Array[String] = []) -> ProgressState:
	var progress := ProgressState.new(order, rewards, clock)
	if not exists():
		return progress
	var json := JSON.new()  # JSON.parse returns an error code instead of logging an engine error
	var parsed: Variant = json.data if json.parse(FileAccess.get_file_as_string(_path)) == OK else null
	var now: int = clock.call() if clock.is_valid() else ProgressState.default_clock()
	var data: Variant = _validate(parsed, order, now, puzzle_ids)
	if data == null:
		push_warning("Progress save ignored (corrupt or unsupported): starting fresh")
		return progress
	progress.restore(data as Dictionary)
	return progress


## Where the temporary file goes. Overridable so a test can make the write fail
## (e.g. return a path in a missing folder) without touching real I/O.
func _temp_path() -> String:
	return _path + ".tmp"


# Returns a clean dictionary for ProgressState.restore, or null when invalid.
# [param today] is the current day number; last_played_day may be at most today + 1.
# [param puzzle_ids] are the known pack puzzles kept in packs_solved.
func _validate(parsed: Variant, order: Array[String], today: int, puzzle_ids: Array[String]) -> Variant:
	if not (parsed is Dictionary):
		return null
	var d: Dictionary = parsed
	if not _is_whole(d.get("version"), 0) \
			or int(d["version"]) < OLDEST_LOADABLE_VERSION or int(d["version"]) > SAVE_VERSION:
		return null
	if not _is_whole(d.get("xp"), 0) or not _is_whole(d.get("streak"), 0):
		return null
	if not _is_whole(d.get("last_played_day"), -1):
		return null
	if int(d["xp"]) > ProgressState.MAX_XP or int(d["streak"]) > ProgressState.MAX_STREAK:
		return null
	if int(d["last_played_day"]) > mini(ProgressState.MAX_DAY, today + 1):
		return null
	var daily: Variant = d.get("daily_completed_day", -1)
	if not _is_whole(daily, -1):
		return null
	var daily_day: int = int(daily) if int(daily) <= mini(ProgressState.MAX_DAY, today + 1) else -1
	var drill_day_raw: Variant = d.get("daily_drill_completed_day", -1)
	if not _is_whole(drill_day_raw, -1):
		return null
	var drill_day: int = int(drill_day_raw) if int(drill_day_raw) <= mini(ProgressState.MAX_DAY, today + 1) else -1
	var lists: Dictionary = {}
	var known: Dictionary = {"lessons_completed": order, "practices_completed": order, "packs_solved": puzzle_ids}
	for key: String in known:
		var value: Variant = d.get(key, [] if key == "packs_solved" else null)
		if not (value is Array):
			return null
		var kept: Array[String] = []
		for item: Variant in value:
			if not (item is String):
				return null
			var filter: Array[String] = known[key]
			var is_known: bool = filter.has(item) or (key == "packs_solved" and filter.is_empty())
			if is_known and not kept.has(item):
				kept.append(item)
		lists[key] = kept
	return {
		"lessons_completed": lists["lessons_completed"],
		"practices_completed": lists["practices_completed"],
		"xp": int(d["xp"]),
		"streak": int(d["streak"]),
		"last_played_day": int(d["last_played_day"]),
		"daily_completed_day": daily_day,
		"daily_drill_completed_day": drill_day,
		"packs_solved": lists["packs_solved"],
	}


# True for a JSON number with no fraction that is >= minimum.
static func _is_whole(value: Variant, minimum: int) -> bool:
	if not (value is float or value is int):
		return false
	var number: float = value
	return number == floorf(number) and number >= minimum
