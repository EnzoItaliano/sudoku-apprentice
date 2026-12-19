class_name ProgressState
extends RefCounted
## Plain learning progress (stories 006 and 007): which techniques have a finished
## lesson and practice, plus XP, the daily streak and the last-played day. Holds no
## nodes and no engine state; [method to_dict] / [method restore] make it saveable.
##
## Rewards (story 007): a FIRST completion of a lesson awards [code]xp_per_lesson[/code],
## of a practice [code]xp_per_practice[/code] (both from the injected rewards
## dictionary; absent means 0). Replays and rejected marks award nothing.
## Streak: an accepted lesson mark on a new day D extends the streak when the last
## played day was D-1, otherwise restarts it at 1; the same day changes nothing, and
## a clock that moves backwards changes nothing. Replay rule (decided in story 013):
## a replayed lesson on a new day still counts toward the streak (the player did
## practise that day) but earns no XP.
##
## Daily challenge (story 024): [method mark_daily_completed] for a day not yet done
## awards [code]xp_per_daily[/code] once and runs the same streak rule as a lesson for
## that day. A day already done, or earlier than the last done daily or the last played
## day (clock moved backwards), changes nothing.
##
## Puzzle packs (story 025): [method mark_pack_puzzle_solved] remembers a solved pack
## puzzle id in [member packs_solved]. Packs award no XP and never change the streak.
##
## Unlock rule: technique i is available when i is 0 or technique i-1 is completed
## (lesson AND practice done). The ordered ids are injected, normally read from
## the technique data file by the caller.
##
## Example:
## [codeblock]
## var progress := ProgressState.new(["naked_single", "hidden_single"])
## progress.mark_lesson_completed("naked_single")
## progress.mark_practice_completed("naked_single")
## print(progress.status("hidden_single") == ProgressState.Status.AVAILABLE)
## [/codeblock]

## Emitted after a mark changed the stored progress.
signal progress_changed

## What the path shows for one technique.
enum Status {
	## Cannot be opened yet.
	LOCKED,
	## Can be opened; the lesson and/or practice are not both done.
	AVAILABLE,
	## Lesson and practice are both done.
	COMPLETED,
}

## Largest XP a saved file may hold; a bigger value is treated as corrupt.
const MAX_XP: int = 1000000
## Longest streak (days) a saved file may hold (about 100 years).
const MAX_STREAK: int = 36500
## Largest day number (days since 1970-01-01) a saved file may hold (year ~4700).
const MAX_DAY: int = 1000000

## Ids of techniques whose lesson was completed (serializable).
var lessons_completed: Array[String] = []
## Ids of techniques whose practice was completed (serializable).
var practices_completed: Array[String] = []
## Total experience points earned.
var xp: int = 0
## Stored streak length in days. Use [method current_streak] for display.
var streak: int = 0
## Integer calendar day of the last completed lesson; -1 means never.
var last_played_day: int = -1
## Integer calendar day of the last rewarded daily challenge; -1 means never.
var daily_completed_day: int = -1
## Integer calendar day of the last rewarded daily drill (story 048); -1 means never.
var daily_drill_completed_day: int = -1
## Ids of pack puzzles the player has solved (serializable; story 025).
var packs_solved: Array[String] = []
## Testing aid, never saved: when true every known technique is available (completed
## ones stay completed). The normal unlock rule is untouched when this is false.
var unlock_all: bool = false

var _order: Array[String] = []
var _rewards: Dictionary = {}
var _clock: Callable


## Creates a state for the ordered ladder [param order] (basic to advanced).
## [param rewards] holds [code]xp_per_lesson[/code] / [code]xp_per_practice[/code];
## [param clock] returns the current integer calendar day (default: local day).
##
## Example: [code]ProgressState.new(ids, {"xp_per_lesson": 10}, func() -> int: return 5)[/code]
func _init(order: Array[String] = [], rewards: Dictionary = {}, clock: Callable = Callable()) -> void:
	_order = order.duplicate()
	_rewards = rewards.duplicate()
	_clock = clock if clock.is_valid() else default_clock


## The device's local calendar day as an integer (days since 1970-01-01, local date).
## Built from the local calendar date only (no time-zone bias API), so it does not
## depend on platform time-zone support.
static func default_clock() -> int:
	var date: Dictionary = Time.get_date_dict_from_system(false)
	var midnight: int = Time.get_unix_time_from_datetime_dict({
		"year": date["year"], "month": date["month"], "day": date["day"],
		"hour": 0, "minute": 0, "second": 0,
	})
	return floori(midnight / 86400.0)


## The current integer calendar day from the injected clock.
func today() -> int:
	return _clock.call()


## The XP amount for [param key] in the injected rewards (0 when absent).
func reward(key: String) -> int:
	return int(_rewards.get(key, 0))


## The ordered technique ids this state was built for.
func order() -> Array[String]:
	return _order.duplicate()


## True when both the lesson and the practice of [param id] are done.
func is_completed(id: String) -> bool:
	return lessons_completed.has(id) and practices_completed.has(id)


## Locked / available / completed for [param id]. Unknown ids are locked.
func status(id: String) -> Status:
	var index: int = _order.find(id)
	if index < 0:
		return Status.LOCKED
	if not unlock_all and index > 0 and not is_completed(_order[index - 1]):
		return Status.LOCKED
	return Status.COMPLETED if is_completed(id) else Status.AVAILABLE


## The streak to show on [param today] (-1 = ask the clock): 0 when a day was missed.
func current_streak(today: int = -1) -> int:
	if today < 0:
		today = _clock.call()
	if last_played_day < 0 or last_played_day < today - 1:
		return 0
	return streak


## Records a finished lesson: first completion awards XP, and the streak rule runs.
## Returns false (nothing changes) for an unknown or locked technique.
func mark_lesson_completed(id: String) -> bool:
	if status(id) == Status.LOCKED:
		return false
	var changed: bool = _add_first(lessons_completed, id, "xp_per_lesson")
	if _count_streak_day(_clock.call()):
		changed = true
	if changed:
		progress_changed.emit()
	return true


## Records a finished practice: first completion awards XP.
## Returns false (nothing changes) for an unknown or locked technique.
func mark_practice_completed(id: String) -> bool:
	if status(id) == Status.LOCKED:
		return false
	if _add_first(practices_completed, id, "xp_per_practice"):
		progress_changed.emit()
	return true


## True when today's daily challenge (day from the clock) is done.
func is_daily_done() -> bool:
	return is_daily_done_on(_clock.call())


## True when the daily challenge of [param day] is done, i.e. a daily was rewarded on
## that day or later.
func is_daily_done_on(day: int) -> bool:
	return daily_completed_day >= day


## Records a solved daily challenge for [param day] (the day it was opened, so one
## opened before midnight and solved after still counts for its own day). Awards
## [code]xp_per_daily[/code] and runs the lesson streak rule for [param day]. Returns
## false (nothing changes) when that day's daily is already done (a same-day replay is
## practice only) or [param day] is before the last played day (the clock moved back).
func mark_daily_completed(day: int) -> bool:
	if is_daily_done_on(day) or day < last_played_day:
		return false
	daily_completed_day = day
	xp += reward("xp_per_daily")
	_count_streak_day(day)
	progress_changed.emit()
	return true


## True when today's daily drill (day from the clock) is done.
func is_daily_drill_done() -> bool:
	return is_daily_drill_done_on(_clock.call())


## True when the daily drill of [param day] is done, i.e. one was rewarded on that day
## or later.
func is_daily_drill_done_on(day: int) -> bool:
	return daily_drill_completed_day >= day


## Records a solved daily drill for [param day] (the day it was opened). Awards
## [code]xp_per_daily_drill[/code] once per day and never touches the streak (the streak
## belongs to lessons and the daily puzzle). Returns false (nothing changes) when that
## day's drill is already done.
func mark_daily_drill_completed(day: int) -> bool:
	if is_daily_drill_done_on(day):
		return false
	daily_drill_completed_day = day
	xp += reward("xp_per_daily_drill")
	progress_changed.emit()
	return true


## True when the pack puzzle [param puzzle_id] was solved before.
func is_pack_puzzle_solved(puzzle_id: String) -> bool:
	return packs_solved.has(puzzle_id)


## Records a solved pack puzzle. Returns true when [param puzzle_id] is new (and emits
## [signal progress_changed]); a replayed puzzle returns false and changes nothing.
## Awards no XP and leaves the streak alone.
func mark_pack_puzzle_solved(puzzle_id: String) -> bool:
	if packs_solved.has(puzzle_id):
		return false
	packs_solved.append(puzzle_id)
	progress_changed.emit()
	return true


## Plain JSON-safe snapshot: lessons_completed, practices_completed, xp, streak,
## last_played_day, daily_completed_day, daily_drill_completed_day, packs_solved.
func to_dict() -> Dictionary:
	return {
		"lessons_completed": lessons_completed.duplicate(),
		"practices_completed": practices_completed.duplicate(),
		"xp": xp,
		"streak": streak,
		"last_played_day": last_played_day,
		"daily_completed_day": daily_completed_day,
		"daily_drill_completed_day": daily_drill_completed_day,
		"packs_solved": packs_solved.duplicate(),
	}


## Restores a snapshot already validated by the caller (see ProgressStore). Lists are
## copied with Array.assign because an untyped Array cannot be assigned to Array[String].
func restore(data: Dictionary) -> void:
	lessons_completed.assign(data["lessons_completed"])
	practices_completed.assign(data["practices_completed"])
	xp = int(data["xp"])
	streak = int(data["streak"])
	last_played_day = int(data["last_played_day"])
	daily_completed_day = int(data.get("daily_completed_day", -1))
	daily_drill_completed_day = int(data.get("daily_drill_completed_day", -1))
	packs_solved.assign(data.get("packs_solved", []))


# Streak rule: a new day D extends the streak when the last played day was D-1, else
# restarts it at 1; the same or an earlier day changes nothing. True when it changed.
func _count_streak_day(day: int) -> bool:
	if day <= last_played_day:
		return false
	streak = streak + 1 if last_played_day == day - 1 else 1
	last_played_day = day
	return true


func _add_first(list: Array[String], id: String, reward_key: String) -> bool:
	if list.has(id):
		return false
	list.append(id)
	xp += reward(reward_key)
	return true
