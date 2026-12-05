extends GdUnitTestSuite
## Integration tests for SkillPathScreen: XP/streak label (fake clock) and the
## failure / double-completion handling of the lesson flow.

const SCREEN_SCENE: String = "res://src/ui/path/skill_path_screen.tscn"
const NAVIGATOR_SCENE: String = "res://src/ui/navigation/main_navigator.tscn"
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


## A navigator whose lesson scene finds no lesson data, so every lesson start fails.
func _make_navigator_without_lessons() -> MainNavigator:
	var navigator: MainNavigator = _new_navigator()
	add_child(navigator)
	navigator.flow_host().lesson_scene_path = NO_DATA_LESSON
	return navigator


func _new_navigator() -> MainNavigator:
	return auto_free((load(NAVIGATOR_SCENE) as PackedScene).instantiate())


## Opens a technique the way a tap does: through its node button.
func _tap(screen: SkillPathScreen, id: String) -> void:
	screen.node_button(id).pressed.emit()


func _live_content_children(navigator: MainNavigator) -> Array[Node]:
	var live: Array[Node] = []
	for child: Node in (navigator.flow_host().get_node("%Content") as Control).get_children():
		if not child.is_queued_for_deletion():
			live.append(child)
	return live


## The XP and streak cards read as one line: "caption value" for each.
func _stats(screen: SkillPathScreen) -> String:
	return "%s: %s   %s: %s" % [(screen.get_node("%XpCaption") as Label).text,
			(screen.get_node("%XpValue") as Label).text,
			(screen.get_node("%StreakCaption") as Label).text,
			(screen.get_node("%StreakValue") as Label).text]


func _state(day: Array[int]) -> ProgressState:
	return ProgressState.new(_ids(), REWARDS, func() -> int: return day[0])


func test_fresh_progress_shows_zero_xp_and_streak() -> void:
	# Arrange
	var day: Array[int] = [100]
	var screen: SkillPathScreen = _make_screen(_state(day))

	# Act
	await get_tree().process_frame

	# Assert
	assert_str(_stats(screen)).is_equal("XP: 0   Streak: 0")


func test_lesson_completion_updates_stats_label() -> void:
	# Arrange
	var day: Array[int] = [100]
	var progress: ProgressState = _state(day)
	var screen: SkillPathScreen = _make_screen(progress)
	await get_tree().process_frame

	# Act
	progress.mark_lesson_completed(_ids()[0])

	# Assert
	assert_str(_stats(screen)).is_equal("XP: 10   Streak: 1")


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
	assert_str(_stats(screen)).is_equal("XP: 30   Streak: 1")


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
	assert_str(_stats(screen)).is_equal("XP: 30   Streak: 0")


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
	assert_str(_stats(screen)).is_equal("XP: 30   Streak: 1")


func test_failed_lesson_start_returns_to_path() -> void:
	# Arrange
	var navigator: MainNavigator = _make_navigator_without_lessons()
	await get_tree().process_frame

	# Act
	_tap(navigator.path_screen(), _ids()[0])
	await get_tree().process_frame

	# Assert
	assert_bool(navigator.path_screen().is_visible_in_tree()).is_true()
	assert_bool(navigator.flow_host().visible).is_false()
	assert_bool(navigator.is_in_flow()).is_false()
	assert_bool(navigator.nav_bar().visible).is_true()


func test_failed_lesson_start_shows_message() -> void:
	# Arrange
	var navigator: MainNavigator = _make_navigator_without_lessons()
	await get_tree().process_frame

	# Act
	_tap(navigator.path_screen(), _ids()[0])
	await get_tree().process_frame

	# Assert
	var message: Label = navigator.path_screen().get_node("%Message")
	assert_str(message.text).is_equal("The lesson could not be started.")
	assert_bool(message.is_visible_in_tree()).is_true()


func test_double_lesson_completed_in_one_frame_leaves_single_drill_screen() -> void:
	# Arrange
	var navigator: MainNavigator = _new_navigator()
	add_child(navigator)
	await get_tree().process_frame
	var id: String = _ids()[0]
	_tap(navigator.path_screen(), id)
	var lesson: LessonScreen = _live_content_children(navigator)[0] as LessonScreen

	# Act
	lesson.lesson_completed.emit(id)
	lesson.lesson_completed.emit(id)
	await get_tree().process_frame

	# Assert: the lesson may still be waiting to be freed; only live children count
	var live: Array[Node] = _live_content_children(navigator)
	assert_int(live.size()).is_equal(1)
	assert_object(live[0]).is_instanceof(DrillScreen)


func test_tap_on_locked_node_shows_banner_naming_the_blocker() -> void:
	# Arrange
	var screen: SkillPathScreen = _make_screen()
	await get_tree().process_frame

	# Act
	_tap(screen, _ids()[1])

	# Assert
	assert_str((screen.get_node("%Message") as Label).text).is_equal("Locked. Finish \"Naked Single\" first.")
	assert_bool((screen.get_node("%Banner") as Control).visible).is_true()


func test_nodes_show_number_name_state_and_fit_without_overlap() -> void:
	# Arrange
	var day: Array[int] = [100]
	var progress: ProgressState = _state(day)
	progress.mark_lesson_completed(_ids()[0])
	progress.mark_practice_completed(_ids()[0])
	var screen: SkillPathScreen = auto_free((load(SCREEN_SCENE) as PackedScene).instantiate())
	screen.setup(progress)
	add_child(screen)
	screen.set_anchors_and_offsets_preset(Control.PRESET_TOP_LEFT)
	screen.size = Vector2(540, 872)
	await get_tree().process_frame
	await get_tree().process_frame

	# Assert
	assert_str(screen.node_button(_ids()[0]).state_text()).is_equal("Completed")
	assert_str(screen.node_button(_ids()[1]).state_text()).is_equal("Available")
	assert_str(screen.node_button(_ids()[2]).state_text()).is_equal("Locked")
	assert_str(screen.node_button(_ids()[1]).accessibility_name).is_equal("2. Hidden Single, Available")
	var path: Control = screen.get_node("%Path")
	var previous := Rect2()
	for id: String in _ids():
		var rect: Rect2 = screen.node_button(id).get_rect()
		assert_bool(rect.size.x >= BoardView.MIN_TAP_SIZE and rect.size.y >= BoardView.MIN_TAP_SIZE).is_true()
		assert_bool(rect.position.x >= 0.0 and rect.end.x <= path.size.x).is_true()
		assert_bool(rect.intersects(previous)).is_false()
		previous = rect
		# The name and state sit inside the node, centred on its disc.
		var texts: Control = screen.node_button(id).get_child(0)
		assert_float(texts.size.y).is_equal(rect.size.y)
		for label: Control in texts.get_children():
			assert_bool(screen.node_button(id).get_global_rect().encloses(label.get_global_rect())).is_true()
