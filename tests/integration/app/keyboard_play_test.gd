extends GdUnitTestSuite
## Integration tests for keyboard-only play through the whole app (ported from
## prototypes/keyboard-capture/verify_keyboard.gd, story 011): path focus, opening
## and leaving a lesson, a placement lesson, a practice puzzle and an elimination
## lesson. Synthetic key events go through the Input singleton and the real GUI focus.

const APP_SCENE: String = "res://src/app/app_root.tscn"
const SAVE: String = "user://keyboard_play_test_save.json"
## Own settings file, so the test neither reads nor overwrites the player's language.
const SETTINGS: String = "user://keyboard_play_test_settings.json"

var _app: AppRoot
var _old_scale_size: Vector2i
var _old_locale: String = ""


func before_test() -> void:
	_old_locale = TranslationServer.get_locale()
	TranslationServer.set_locale("en")
	_old_scale_size = get_tree().root.content_scale_size
	get_tree().root.content_scale_size = Vector2i(540, 960)
	DirAccess.remove_absolute(SAVE)
	var settings: SettingsState = SettingsStore.new(SETTINGS).load_settings(["en", "pt_BR"])
	settings.set_language("en")  # the app applies the saved language at start-up
	_app = (load(APP_SCENE) as PackedScene).instantiate()
	_app.save_path = SAVE
	_app.settings_path = SETTINGS
	_app.unlock_all_for_testing = false
	auto_free(_app)
	add_child(_app)
	await _frames()


func after_test() -> void:
	RenderingServer.set_default_clear_color(ProjectSettings.get_setting("rendering/environment/defaults/default_clear_color"))  # AppTheme.apply sets it
	TranslationServer.set_locale(_old_locale)
	DirAccess.remove_absolute(SETTINGS)
	get_tree().root.content_scale_size = _old_scale_size
	DirAccess.remove_absolute(SAVE)


func _frames() -> void:
	await get_tree().process_frame
	await get_tree().process_frame


func _key(code: Key, shift: bool = false) -> void:
	for pressed: bool in [true, false]:
		var event := InputEventKey.new()
		event.keycode = code
		event.physical_keycode = code
		event.shift_pressed = shift
		event.pressed = pressed
		Input.parse_input_event(event)
		await _frames()


func _focus() -> Control:
	return get_tree().root.gui_get_focus_owner()


func _ids() -> Array[String]:
	var ids: Array[String] = []
	for entry: Dictionary in TechniqueDetector.from_file(TechniqueDetector.DEFAULT_TECHNIQUES_PATH).techniques:
		ids.append(entry["id"])
	return ids


func _lesson_data(id: String) -> Dictionary:
	return JSON.parse_string(FileAccess.get_file_as_string("res://src/data/lessons/%s.json" % id))


## The screen currently shown inside the navigator's flow (lesson or practice).
func _flow_child() -> Node:
	for child: Node in (_app.navigator.flow_host().get_node("%Content") as Control).get_children():
		if not child.is_queued_for_deletion():
			return child
	return null


func _goto(view: BoardView, cell: int) -> void:
	if view.selected_cell < 0:
		await _key(KEY_LEFT)
	while view.selected_cell / 9 < cell / 9:
		await _key(KEY_DOWN)
	while view.selected_cell / 9 > cell / 9:
		await _key(KEY_UP)
	while view.selected_cell % 9 < cell % 9:
		await _key(KEY_RIGHT)
	while view.selected_cell % 9 > cell % 9:
		await _key(KEY_LEFT)


## Presses Enter on the primary button until its text is no longer "Next".
func _advance_to_prompt(button: Button) -> void:
	var guard: int = 0
	while button.text == tr("Next") and guard < 6:
		await _key(KEY_ENTER)
		guard += 1


func _digit_key(digit: int) -> Key:
	return (KEY_1 + digit - 1) as Key


func test_path_focus_starts_on_first_node_and_down_moves_it() -> void:
	# Arrange
	var path: SkillPathScreen = _app.path_screen
	var ids: Array[String] = _ids()

	# Assert
	assert_object(_focus()).is_same(path.node_button(ids[0]))

	# Act
	await _key(KEY_DOWN)

	# Assert
	assert_object(_focus()).is_same(path.node_button(ids[1]))


func test_enter_on_locked_node_shows_message_without_opening_flow() -> void:
	# Arrange
	var path: SkillPathScreen = _app.path_screen
	await _key(KEY_DOWN)

	# Act
	await _key(KEY_ENTER)

	# Assert
	assert_str((path.get_node("%Message") as Label).text).is_not_empty()
	assert_bool(_app.navigator.is_in_flow()).is_false()


func test_tab_and_shift_tab_move_focus_between_nodes() -> void:
	# Arrange
	var path: SkillPathScreen = _app.path_screen
	var ids: Array[String] = _ids()

	# Act
	await _key(KEY_TAB)

	# Assert
	assert_object(_focus()).is_same(path.node_button(ids[1]))

	# Act
	await _key(KEY_TAB, true)

	# Assert
	assert_object(_focus()).is_same(path.node_button(ids[0]))


func test_space_opens_lesson_and_escape_returns_focus_to_the_node() -> void:
	# Arrange
	var path: SkillPathScreen = _app.path_screen
	var flow: FlowHost = _app.navigator.flow_host()

	# Act
	await _key(KEY_SPACE)

	# Assert
	assert_bool(flow.visible).is_true()

	# Act
	await _key(KEY_ESCAPE)

	# Assert
	assert_bool(flow.visible).is_false()
	assert_object(_focus()).is_same(path.node_button(_ids()[0]))


func test_placement_lesson_and_first_drill_can_be_finished_by_keyboard() -> void:
	# Arrange
	var path: SkillPathScreen = _app.path_screen
	var ids: Array[String] = _ids()
	await _key(KEY_ENTER)
	var lesson: LessonScreen = _flow_child() as LessonScreen
	var view: BoardView = lesson.get_node("%BoardView")
	var button: Button = lesson.get_node("%PrimaryButton")
	var answer: Dictionary = _lesson_data(ids[0])["answer"]
	assert_object(_focus()).is_same(button)

	# Act: read the cards, then try the disabled Finish, a wrong digit and the right one
	await _advance_to_prompt(button)
	await _key(KEY_ENTER)
	var still_lesson: bool = _flow_child() == lesson
	await _goto(view, int(answer["cell"]))
	await _key(_digit_key((int(answer["digit"]) % 9) + 1))
	var wrong_rejected: bool = button.disabled and view.entries[int(answer["cell"])] == 0
	await _key(_digit_key(int(answer["digit"])))

	# Assert
	assert_bool(still_lesson).is_true()
	assert_bool(wrong_rejected).is_true()
	assert_bool(button.disabled).is_false()
	assert_object(_focus()).is_same(button)

	# Act: Finish opens the drills; make the first drill's move with keys
	await _key(KEY_ENTER)
	var practice: DrillScreen = _flow_child() as DrillScreen
	assert_object(practice).is_not_null()
	var pview: BoardView = practice.get_node("%BoardView")
	var action: Button = practice.get_node("%ActionButton")
	assert_object(_focus()).is_same(practice.get_node("%HintButton"))
	await _key(KEY_ENTER)
	assert_bool((practice.get_node("%Message") as Label).text.begins_with("Hint")).is_true()
	# A naked single: the hinted cell has exactly one candidate, the digit to place.
	var cell: int = int(practice.session.hint()["cell"])
	var mask: int = practice.session.board.candidates[cell]
	var digit: int = 0
	for d: int in range(1, 10):
		if mask == 1 << (d - 1):
			digit = d
	await _goto(pview, cell)
	await _key(_digit_key(digit))

	# Assert
	assert_int(practice.session.drill_index).is_equal(1)
	assert_bool(action.visible).is_true()
	assert_object(_focus()).is_same(action)
	assert_int(practice.session.hearts).is_equal(practice.session.max_hearts)


func test_elimination_lesson_pencil_toggle_and_escape_by_keyboard() -> void:
	# Arrange
	var path: SkillPathScreen = _app.path_screen
	path.progress.unlock_all = true
	path.progress.progress_changed.emit()
	await _frames()
	path.node_button("naked_pair").grab_focus()
	await _key(KEY_ENTER)
	var lesson: LessonScreen = _flow_child() as LessonScreen
	var view: BoardView = lesson.get_node("%BoardView")
	var button: Button = lesson.get_node("%PrimaryButton")
	await _advance_to_prompt(button)
	var answer: Dictionary = _lesson_data("naked_pair")["answer"]

	# Assert: an elimination lesson starts with Pencil on
	assert_bool(button.disabled).is_true()
	assert_bool(view.pencil_mode).is_true()

	# Act
	await _goto(view, int(answer["cell"]))
	await _key(KEY_P)

	# Assert
	assert_bool(view.pencil_mode).is_false()

	# Act
	await _key(KEY_P)

	# Assert
	assert_bool(view.pencil_mode).is_true()

	# Act: the answer digit as a note completes the elimination
	await _key(_digit_key(int(answer["digit"])))

	# Assert
	assert_bool(button.disabled).is_false()

	# Act
	await _key(KEY_ENTER)
	await _key(KEY_ESCAPE)

	# Assert
	assert_bool(_app.navigator.is_in_flow()).is_false()
