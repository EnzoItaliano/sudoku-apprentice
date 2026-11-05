extends GdUnitTestSuite
## Unit tests for ProgressState: XP rewards, unlock gating and the streak rules.
## The clock is injected, so no test depends on the real date.

const IDS: Array[String] = ["naked_single", "hidden_single", "naked_pair"]
const REWARDS: Dictionary = {"xp_per_lesson": 10, "xp_per_practice": 20}


func _make_state(day: Array[int]) -> ProgressState:
	return ProgressState.new(IDS, REWARDS, func() -> int: return day[0])


func test_first_lesson_and_practice_award_xp_once() -> void:
	# Arrange
	var day: Array[int] = [100]
	var progress: ProgressState = _make_state(day)

	# Act
	progress.mark_lesson_completed("naked_single")
	progress.mark_practice_completed("naked_single")
	progress.mark_lesson_completed("naked_single")
	progress.mark_practice_completed("naked_single")

	# Assert
	assert_int(progress.xp).is_equal(30)


func test_locked_technique_is_rejected_and_changes_nothing() -> void:
	# Arrange
	var day: Array[int] = [100]
	var progress: ProgressState = _make_state(day)

	# Act
	var accepted: bool = progress.mark_lesson_completed("hidden_single")

	# Assert
	assert_bool(accepted).is_false()
	assert_int(progress.xp).is_equal(0)


func test_streak_reads_zero_after_a_missed_day() -> void:
	# Arrange
	var day: Array[int] = [100]
	var progress: ProgressState = _make_state(day)
	progress.mark_lesson_completed("naked_single")

	# Act
	day[0] = 102

	# Assert
	assert_int(progress.current_streak()).is_equal(0)


func test_replay_on_a_new_day_extends_streak_without_xp() -> void:
	# Arrange
	var day: Array[int] = [100]
	var progress: ProgressState = _make_state(day)
	progress.mark_lesson_completed("naked_single")
	var xp_before: int = progress.xp

	# Act
	day[0] = 101
	progress.mark_lesson_completed("naked_single")

	# Assert
	assert_int(progress.current_streak()).is_equal(2)
	assert_int(progress.xp).is_equal(xp_before)
