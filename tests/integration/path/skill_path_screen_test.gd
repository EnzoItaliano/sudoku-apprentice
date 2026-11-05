extends GdUnitTestSuite
## Integration tests for SkillPathScreen: XP/streak label (fake clock) and the
## failure / double-completion handling of the lesson flow.

const SCREEN_SCENE: String = "res://src/ui/path/skill_path_screen.tscn"
const REWARDS: Dictionary = {"xp_per_lesson": 10, "xp_per_practice": 20}

var _old_locale: String = ""


func before_test() -> void:
	_old_locale = TranslationServer.get_locale()
	TranslationServer.set_locale("en")


func after_test() -> void:
	TranslationServer.set_locale(_old_locale)


func _ids() -> Array[String]:
	var ids: Array[String] = []
	for entry: Dictionary in TechniqueDetector.from_file(TechniqueDetector.DEFAULT_TECHNIQUES_PATH).techniques:
		ids.append(entry["id"])
	return ids


func _make_screen(progress: ProgressState = null) -> SkillPathScreen:
	var screen: SkillPathScreen = auto_free((load(SCREEN_SCENE) as PackedScene).instantiate())
	if progress != null:
		screen.setup(progress)
	add_child(screen)
	return screen


const NO_DATA_LESSON: String = "res://tests/fixtures/lesson_screen_no_data.tscn"


## A path screen whose lesson scene finds no lesson data, so every lesson start fails.
func _make_screen_without_lessons() -> SkillPathScreen:
	var screen: SkillPathScreen = auto_free((load(SCREEN_SCENE) as PackedScene).instantiate())
	screen.lesson_scene_path = NO_DATA_LESSON
	add_child(screen)
	return screen


## Opens a technique the way a tap does: through its node button.
func _tap(screen: SkillPathScreen, id: String) -> void:
	screen.node_button(id).pressed.emit()


func _live_content_children(screen: SkillPathScreen) -> Array[Node]:
	var live: Array[Node] = []
	for child: Node in (screen.get_node("%Content") as Control).get_children():
		if not child.is_queued_for_deletion():
			live.append(child)
	return live


func _stats(screen: SkillPathScreen) -> Label:
	return screen.get_node("%Stats")


func _state(day: Array[int]) -> ProgressState:
	return ProgressState.new(_ids(), REWARDS, func() -> int: return day[0])


func test_fresh_progress_shows_zero_xp_and_streak() -> void:
	# Arrange
	var day: Array[int] = [100]
	var screen: SkillPathScreen = _make_screen(_state(day))

	# Act
	await get_tree().process_frame

	# Assert
	assert_str(_stats(screen).text).is_equal("XP: 0   Streak: 0")


func test_lesson_completion_updates_stats_label() -> void:
	# Arrange
	var day: Array[int] = [100]
	var progress: ProgressState = _state(day)
	var screen: SkillPathScreen = _make_screen(progress)
	await get_tree().process_frame

	# Act
	progress.mark_lesson_completed(_ids()[0])

	# Assert
	assert_str(_stats(screen).text).is_equal("XP: 10   Streak: 1")


func test_practice_completion_updates_stats_label() -> void:
	# Arrange
	var day: Array[int] = [100]
	var progress: ProgressState = _state(day)
	var screen: SkillPathScreen = _make_screen(progress)
	await get_tree().process_frame
	progress.mark_lesson_completed(_ids()[0])

	# Act
	progress.mark_practice_completed(_ids()[0])

	# Assert
	assert_str(_stats(screen).text).is_equal("XP: 30   Streak: 1")


func test_missed_day_shows_streak_zero_after_refresh() -> void:
	# Arrange
	var day: Array[int] = [100]
	var progress: ProgressState = _state(day)
	var screen: SkillPathScreen = _make_screen(progress)
	await get_tree().process_frame
	progress.mark_lesson_completed(_ids()[0])
	progress.mark_practice_completed(_ids()[0])

	# Act
	day[0] = 102
	screen.setup(progress)

	# Assert
	assert_str(_stats(screen).text).is_equal("XP: 30   Streak: 0")


func test_next_day_still_shows_streak_one_after_refresh() -> void:
	# Arrange
	var day: Array[int] = [100]
	var progress: ProgressState = _state(day)
	var screen: SkillPathScreen = _make_screen(progress)
	await get_tree().process_frame
	progress.mark_lesson_completed(_ids()[0])
	progress.mark_practice_completed(_ids()[0])

	# Act
	day[0] = 101
	screen.setup(progress)

	# Assert
	assert_str(_stats(screen).text).is_equal("XP: 30   Streak: 1")


func test_failed_lesson_start_returns_to_path() -> void:
	# Arrange
	var screen: SkillPathScreen = _make_screen_without_lessons()
	await get_tree().process_frame

	# Act
	_tap(screen, _ids()[0])
	await get_tree().process_frame

	# Assert
	assert_bool((screen.get_node("%Page") as Control).visible).is_true()
	assert_bool((screen.get_node("%Flow") as Control).visible).is_false()


func test_failed_lesson_start_shows_message() -> void:
	# Arrange
	var screen: SkillPathScreen = _make_screen_without_lessons()
	await get_tree().process_frame

	# Act
	_tap(screen, _ids()[0])
	await get_tree().process_frame

	# Assert
	assert_str((screen.get_node("%Message") as Label).text).is_equal("The lesson could not be started.")


func test_double_lesson_completed_in_one_frame_leaves_single_practice_screen() -> void:
	# Arrange
	var screen: SkillPathScreen = _make_screen()
	await get_tree().process_frame
	var id: String = _ids()[0]
	_tap(screen, id)
	var lesson: LessonScreen = _live_content_children(screen)[0] as LessonScreen

	# Act
	lesson.lesson_completed.emit(id)
	lesson.lesson_completed.emit(id)
	await get_tree().process_frame

	# Assert: the lesson may still be waiting to be freed; only live children count
	var live: Array[Node] = _live_content_children(screen)
	assert_int(live.size()).is_equal(1)
	assert_object(live[0]).is_instanceof(PracticeScreen)
