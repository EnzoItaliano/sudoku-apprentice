class_name DailyDrill
extends RefCounted
## The daily drill (story 048): one "spot the technique" drill a day, from the
## intermediate and advanced techniques only. Pure logic: no scene or UI; the day comes
## from the [ProgressState]'s injected clock.
##
## Which techniques: every ladder entry whose level is at least
## [code]daily_drill_min_level[/code] in practice.json. It is open to every player, so
## it does not depend on what the player has unlocked.
##
## Pick rule (no [code]randi()[/code], so it survives restarts and works offline): day D
## takes the technique D mod N of the eligible list, so consecutive days differ. Each time
## a technique comes round again it gets the next drill of that technique's pool, in the
## stable order of [method DailyChallenge.pick_index], so no drill repeats until the whole
## pool has been used.
##
## The drills are their own set, in [constant DEFAULT_DRILLS_DIR], made from puzzles that
## no lesson drill uses, so a player never meets a lesson drill as the daily one.
##
## The day is captured when the drill is created, as in [DailyChallenge].
##
## Example:
## [codeblock]
## var daily := DailyDrill.create(progress)
## drill_screen.start_single(daily.technique_id, daily.drill)
## # ...when the drill is done:
## daily.complete()  # XP once per day, no streak
## [/codeblock]

## Folder with one drill file per technique, apart from the lesson drills.
const DEFAULT_DRILLS_DIR: String = "res://src/data/daily_drills/"

## Calendar day the drill was opened on (days since 1970-01-01, local date).
var day: int = -1
## Technique id of the day's drill.
var technique_id: String = ""
## The day's drill (see [method DrillSession.parse_drills]).
var drill: Dictionary = {}

var _progress: ProgressState


## Builds today's drill for [param progress]. Returns null (after push_error) when the
## settings, the ladder or the drill files cannot be loaded, or no technique qualifies.
static func create(progress: ProgressState, detector: TechniqueDetector = null,
		settings_path: String = DrillSession.DEFAULT_SETTINGS_PATH,
		drills_dir: String = DEFAULT_DRILLS_DIR) -> DailyDrill:
	if detector == null:
		detector = TechniqueDetector.from_file()
	var min_level: int = min_level_from(settings_path)
	if detector == null or min_level < 1:
		push_error("Daily drill data could not be loaded")
		return null
	var eligible: Array[Dictionary] = eligible_techniques(detector, min_level)
	if eligible.is_empty():
		push_error("No technique qualifies for the daily drill")
		return null
	var today: int = progress.today()
	@warning_ignore("integer_division")
	var round_no: int = today / eligible.size()
	var entry: Dictionary = eligible[posmod(today, eligible.size())]
	var pool: Array[Dictionary] = DrillSession.load_drills(entry["id"], drills_dir)
	if pool.is_empty():
		return null
	var result := DailyDrill.new()
	result._progress = progress
	result.day = today
	result.technique_id = entry["id"]
	result.drill = pool[DailyChallenge.pick_index(round_no, int(entry["level"]), pool.size())]
	return result


## The ladder entries with level at least [param min_level], easiest first.
static func eligible_techniques(detector: TechniqueDetector, min_level: int) -> Array[Dictionary]:
	var list: Array[Dictionary] = []
	for entry: Dictionary in detector.techniques:
		if int(entry["level"]) >= min_level:
			list.append(entry)
	return list


## The [code]daily_drill_min_level[/code] of the settings file at [param path]; 0 when
## it is missing or is not a whole number >= 1.
static func min_level_from(path: String) -> int:
	var file: FileAccess = FileAccess.open(path, FileAccess.READ)
	if file == null:
		return 0
	var data: Variant = JSON.parse_string(file.get_as_text())
	if not (data is Dictionary):
		return 0
	var value: Variant = (data as Dictionary).get("daily_drill_min_level")
	if not (value is float or value is int) or float(value) != floorf(float(value)) or int(value) < 1:
		return 0
	return int(value)


## Records the done drill on the progress for [member day]. Returns true when it was
## rewarded (first one of that day); a replay returns false and changes nothing.
func complete() -> bool:
	return _progress.mark_daily_drill_completed(day)
