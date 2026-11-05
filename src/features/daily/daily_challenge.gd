class_name DailyChallenge
extends RefCounted
## The daily challenge (story 024, design/game-brief.md MVP feature 9): one puzzle per
## day at the player's level. Pure logic: no scene or UI; the day comes from the
## [ProgressState]'s injected clock.
##
## Level rule: the hardest technique the player has unlocked (the last ladder entry
## that is not locked). Pick rule: each technique's pool is put in a fixed order by a
## stable integer hash of the ladder level (never [code]randi()[/code], so it survives
## restarts and works offline), and day D gets entry D mod pool size of that order. So
## the same day and level always give the same puzzle, consecutive days differ, and no
## puzzle repeats within any run of pool-size days.
##
## The day is captured when the challenge is created: one opened before midnight and
## solved after counts for the day it was opened.
##
## Example:
## [codeblock]
## var challenge := DailyChallenge.create(PuzzleLibrary.from_directory(), progress)
## practice_screen.start_single(challenge.puzzle)
## # ...when the puzzle is solved:
## challenge.complete()  # XP and streak once per day
## [/codeblock]

const _HASH_MULTIPLIER: int = 0x45d9f3b
const _HASH_MASK: int = 0xFFFFFFFF

## Calendar day the challenge was opened on (days since 1970-01-01, local date).
var day: int = -1
## Technique id of the player's level when the challenge was opened.
var technique_id: String = ""
## The day's puzzle ({id, givens, solution, technique}).
var puzzle: Dictionary = {}

var _progress: ProgressState


## Builds today's challenge for [param progress] (its clock gives the day) from
## [param library]. Returns null (after push_error) when the library has no puzzle
## for the player's level.
static func create(library: PuzzleLibrary, progress: ProgressState) -> DailyChallenge:
	var order: Array[String] = progress.order()
	var level: int = 1
	for i: int in order.size():
		if progress.status(order[i]) != ProgressState.Status.LOCKED:
			level = i + 1
	var technique: String = order[level - 1]
	var pool: Array[Dictionary] = library.puzzles_for(technique)
	if pool.is_empty():
		push_error("No puzzles for the daily challenge technique: " + technique)
		return null
	var challenge := DailyChallenge.new()
	challenge._progress = progress
	challenge.day = progress.today()
	challenge.technique_id = technique
	challenge.puzzle = pool[pick_index(challenge.day, level, pool.size())]
	return challenge


## Index into a pool of [param pool_size] puzzles for [param on_day] at ladder level
## [param level] (1 = first technique). Deterministic; see the pick rule above.
static func pick_index(on_day: int, level: int, pool_size: int) -> int:
	var salt: int = _mix(level)
	var keys: Array[int] = []
	var order: Array[int] = []
	for i: int in pool_size:
		keys.append(_mix(salt ^ i))
		order.append(i)
	order.sort_custom(func(a: int, b: int) -> bool:
		return keys[a] < keys[b] or (keys[a] == keys[b] and a < b))
	return order[posmod(on_day, pool_size)]


## Records the solved challenge on the progress for [member day]. Returns true when it
## was rewarded (first solve of that day); a replay returns false and changes nothing.
func complete() -> bool:
	return _progress.mark_daily_completed(day)


# 32-bit integer mix (stable on every platform: no engine hash, no overflow).
static func _mix(value: int) -> int:
	var x: int = value & _HASH_MASK
	x = (((x >> 16) ^ x) * _HASH_MULTIPLIER) & _HASH_MASK
	x = (((x >> 16) ^ x) * _HASH_MULTIPLIER) & _HASH_MASK
	return (x >> 16) ^ x
