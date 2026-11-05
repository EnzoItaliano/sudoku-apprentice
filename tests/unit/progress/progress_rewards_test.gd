extends GdUnitTestSuite
## Unit tests for ProgressState XP rewards and streak rules (ported from the story 007
## check). Complements progress_state_test.gd without repeating its cases. Clock injected.

const IDS: Array[String] = ["naked_single", "hidden_single", "naked_pair", "a", "b", "c"]
const REWARDS: Dictionary = {"xp_per_lesson": 10, "xp_per_practice": 20}


func _make_state(day: Array[int]) -> ProgressState:
	return ProgressState.new(IDS, REWARDS, func() -> int: return day[0])


func test_first_lesson_awards_lesson_xp() -> void:
	# Arrange
	var progress: ProgressState = _make_state([100])

	# Act
	progress.mark_lesson_completed("naked_single")

	# Assert
	assert_int(progress.xp).is_equal(10)


func test_lesson_replay_awards_no_xp() -> void:
	# Arrange
	var progress: ProgressState = _make_state([100])
	progress.mark_lesson_completed("naked_single")

	# Act
	progress.mark_lesson_completed("naked_single")

	# Assert
	assert_int(progress.xp).is_equal(10)


func test_first_practice_awards_practice_xp() -> void:
	# Arrange
	var progress: ProgressState = _make_state([100])
	progress.mark_lesson_completed("naked_single")

	# Act
	progress.mark_practice_completed("naked_single")

	# Assert
	assert_int(progress.xp).is_equal(30)


func test_practice_replay_awards_no_xp() -> void:
	# Arrange
	var progress: ProgressState = _make_state([100])
	progress.mark_lesson_completed("naked_single")
	progress.mark_practice_completed("naked_single")

	# Act
	progress.mark_practice_completed("naked_single")

	# Assert
	assert_int(progress.xp).is_equal(30)


func test_rejected_locked_mark_awards_no_xp_and_keeps_streak() -> void:
	# Arrange
	var progress: ProgressState = _make_state([100])
	progress.mark_lesson_completed("naked_single")
	progress.mark_practice_completed("naked_single")

	# Act
	var accepted: bool = progress.mark_lesson_completed("a")

	# Assert
	assert_bool(accepted).is_false()
	assert_int(progress.xp).is_equal(30)
	assert_int(progress.streak).is_equal(1)


func test_state_without_rewards_accepts_mark_and_keeps_xp_zero() -> void:
	# Arrange
	var progress: ProgressState = ProgressState.new(IDS)

	# Act
	var accepted: bool = progress.mark_lesson_completed("naked_single")

	# Assert
	assert_bool(accepted).is_true()
	assert_int(progress.xp).is_equal(0)


func test_first_lesson_ever_starts_streak_at_one() -> void:
	# Arrange
	var progress: ProgressState = _make_state([100])

	# Act
	progress.mark_lesson_completed("naked_single")

	# Assert
	assert_int(progress.streak).is_equal(1)
	assert_int(progress.last_played_day).is_equal(100)


func test_second_lesson_same_day_leaves_streak_unchanged() -> void:
	# Arrange
	var progress: ProgressState = _make_state([100])
	progress.mark_lesson_completed("naked_single")
	progress.mark_practice_completed("naked_single")

	# Act
	progress.mark_lesson_completed("hidden_single")

	# Assert
	assert_int(progress.streak).is_equal(1)


func test_lesson_next_day_extends_streak_to_two() -> void:
	# Arrange
	var day: Array[int] = [100]
	var progress: ProgressState = _make_state(day)
	progress.mark_lesson_completed("naked_single")

	# Act
	day[0] = 101
	progress.mark_lesson_completed("naked_single")

	# Assert
	assert_int(progress.streak).is_equal(2)
	assert_int(progress.current_streak(101)).is_equal(2)


func test_practice_alone_does_not_touch_streak() -> void:
	# Arrange
	var day: Array[int] = [100]
	var progress: ProgressState = _make_state(day)
	progress.mark_lesson_completed("naked_single")
	day[0] = 101

	# Act
	progress.mark_practice_completed("naked_single")

	# Assert
	assert_int(progress.streak).is_equal(1)
	assert_int(progress.last_played_day).is_equal(100)


func test_clock_moving_backwards_changes_nothing_and_emits_no_signal() -> void:
	# Arrange
	var day: Array[int] = [100]
	var progress: ProgressState = _make_state(day)
	progress.mark_lesson_completed("naked_single")
	day[0] = 101
	progress.mark_lesson_completed("naked_single")
	var changes: Array[int] = [0]
	progress.progress_changed.connect(func() -> void: changes[0] += 1)

	# Act
	day[0] = 99
	progress.mark_lesson_completed("naked_single")

	# Assert
	assert_int(progress.streak).is_equal(2)
	assert_int(progress.last_played_day).is_equal(101)
	assert_int(changes[0]).is_equal(0)


func test_skipped_day_makes_current_streak_zero() -> void:
	# Arrange
	var day: Array[int] = [100]
	var progress: ProgressState = _make_state(day)
	progress.mark_lesson_completed("naked_single")
	day[0] = 101
	progress.mark_lesson_completed("naked_single")

	# Act
	var shown: int = progress.current_streak(103)

	# Assert
	assert_int(shown).is_equal(0)


func test_lesson_after_a_gap_restarts_streak_at_one() -> void:
	# Arrange
	var day: Array[int] = [100]
	var progress: ProgressState = _make_state(day)
	progress.mark_lesson_completed("naked_single")
	day[0] = 101
	progress.mark_lesson_completed("naked_single")

	# Act
	day[0] = 103
	progress.mark_lesson_completed("naked_single")

	# Assert
	assert_int(progress.streak).is_equal(1)
	assert_int(progress.last_played_day).is_equal(103)
