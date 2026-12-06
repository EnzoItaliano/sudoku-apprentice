extends GdUnitTestSuite
## Integration tests for tap versus drag on the skill path, using synthetic mouse and
## touch events through the Input singleton (ported from
## prototypes/path-capture/verify_touch.gd, story 009). A drag that starts on a node
## must scroll the list without opening the node or showing the locked message.
##
## Mouse and touch reach Controls only in a real window, so these tests skip under
## a headless run. CI runs them in a window on a virtual display (see
## .github/workflows/tests.yml). Locally, start GdUnit windowed:
## godot --path . -s res://addons/gdUnit4/bin/GdUnitCmdTool.gd -a res://tests/integration/path/skill_path_touch_test.gd

const NAVIGATOR_SCENE: String = "res://src/ui/navigation/main_navigator.tscn"

var _old_emulate: bool = false
var _old_scale_size: Vector2i
var _old_locale: String = ""


func before_test() -> void:
	_old_locale = TranslationServer.get_locale()
	TranslationServer.set_locale("en")
	# A ScrollContainer drags only on a touchscreen; this makes the desktop count as one.
	# The project setting of the same name is read at startup only.
	_old_emulate = Input.emulate_touch_from_mouse
	Input.emulate_touch_from_mouse = true
	_old_scale_size = get_tree().root.content_scale_size
	get_tree().root.content_scale_size = Vector2i(540, 960)


func after_test() -> void:
	TranslationServer.set_locale(_old_locale)
	Input.emulate_touch_from_mouse = _old_emulate
	get_tree().root.content_scale_size = _old_scale_size


func _ids() -> Array[String]:
	var ids: Array[String] = []
	for entry: Dictionary in TechniqueDetector.from_file(TechniqueDetector.DEFAULT_TECHNIQUES_PATH).techniques:
		ids.append(entry["id"])
	return ids


func _frames() -> void:
	await get_tree().process_frame
	await get_tree().process_frame


func _make_navigator(progress: ProgressState = null) -> MainNavigator:
	var navigator: MainNavigator = auto_free((load(NAVIGATOR_SCENE) as PackedScene).instantiate())
	if progress != null:
		navigator.setup(progress)
	add_child(navigator)
	await _frames()
	return navigator


func _make_screen() -> SkillPathScreen:
	return (await _make_navigator()).path_screen()


## Delivers [param events] in one go, then waits. A tap must be sent this way: the
## desktop's own events (the real cursor over the window, the window losing focus)
## arrive between frames, and either one cancels a button that is still held (TD-038).
func _send(events: Array[InputEvent]) -> void:
	for event: InputEvent in events:
		Input.parse_input_event(event)
	Input.flush_buffered_events()
	await _frames()


func _motion_event(pos: Vector2) -> InputEventMouseMotion:
	var motion := InputEventMouseMotion.new()
	motion.position = pos
	motion.global_position = pos
	return motion


func _button_event(pos: Vector2, pressed: bool) -> InputEventMouseButton:
	var event := InputEventMouseButton.new()
	event.button_index = MOUSE_BUTTON_LEFT
	event.pressed = pressed
	event.position = pos
	event.global_position = pos
	event.button_mask = MOUSE_BUTTON_MASK_LEFT if pressed else 0
	return event


func _mouse_tap(pos: Vector2) -> void:
	await _send([_motion_event(pos), _button_event(pos, true), _button_event(pos, false)])


func _mouse_drag_up(pos: Vector2) -> void:
	await _send([_motion_event(pos)])
	await _send([_button_event(pos, true)])
	var current: Vector2 = pos
	for i: int in 12:
		current += Vector2(0, -20)
		var motion: InputEventMouseMotion = _motion_event(current)
		motion.relative = Vector2(0, -20)
		motion.button_mask = MOUSE_BUTTON_MASK_LEFT
		await _send([motion])
	await _send([_button_event(current, false)])


func _touch_event(pos: Vector2, pressed: bool) -> InputEventScreenTouch:
	var event := InputEventScreenTouch.new()
	event.index = 0
	event.position = pos
	event.pressed = pressed
	return event


func _touch_tap(pos: Vector2) -> void:
	await _send([_touch_event(pos, true), _touch_event(pos, false)])


func _touch_drag_up(pos: Vector2) -> void:
	await _send([_touch_event(pos, true)])
	var current: Vector2 = pos
	for i: int in 12:
		current += Vector2(0, -20)
		var drag := InputEventScreenDrag.new()
		drag.index = 0
		drag.position = current
		drag.relative = Vector2(0, -20)
		await _send([drag])
	await _send([_touch_event(current, false)])


func test_mouse_tap_on_locked_node_shows_message(_do_skip := DisplayServer.get_name() == "headless", _skip_reason := "mouse and touch need a real window; run GdUnit without --headless") -> void:
	# Arrange
	var screen: SkillPathScreen = await _make_screen()
	var center: Vector2 = screen.node_button(_ids()[1]).get_global_rect().get_center()

	# Act
	await _mouse_tap(center)

	# Assert
	assert_str((screen.get_node("%Message") as Label).text).is_not_empty()


func test_mouse_drag_starting_on_a_node_does_not_open_or_show_message(_do_skip := DisplayServer.get_name() == "headless", _skip_reason := "mouse and touch need a real window; run GdUnit without --headless") -> void:
	# Arrange
	var screen: SkillPathScreen = await _make_screen()
	var center: Vector2 = screen.node_button(_ids()[1]).get_global_rect().get_center()
	var scroll: ScrollContainer = screen.get_node("%Scroll")
	var scroll_before: int = scroll.scroll_vertical

	# Act
	await _mouse_drag_up(center)

	# Assert
	assert_int(scroll.scroll_vertical).is_greater(scroll_before)
	assert_str((screen.get_node("%Message") as Label).text).is_empty()
	assert_bool(screen.is_visible_in_tree()).is_true()


func test_touch_drag_starting_on_a_node_does_not_open_or_show_message(_do_skip := DisplayServer.get_name() == "headless", _skip_reason := "mouse and touch need a real window; run GdUnit without --headless") -> void:
	# Arrange
	var screen: SkillPathScreen = await _make_screen()
	var center: Vector2 = screen.node_button(_ids()[1]).get_global_rect().get_center()
	var scroll: ScrollContainer = screen.get_node("%Scroll")
	var scroll_before: int = scroll.scroll_vertical

	# Act
	await _touch_drag_up(center)

	# Assert
	assert_int(scroll.scroll_vertical).is_greater(scroll_before)
	assert_str((screen.get_node("%Message") as Label).text).is_empty()
	assert_bool(screen.is_visible_in_tree()).is_true()


func test_touch_tap_on_locked_node_shows_message(_do_skip := DisplayServer.get_name() == "headless", _skip_reason := "mouse and touch need a real window; run GdUnit without --headless") -> void:
	# Arrange
	var screen: SkillPathScreen = await _make_screen()
	var center: Vector2 = screen.node_button(_ids()[1]).get_global_rect().get_center()

	# Act
	await _touch_tap(center)

	# Assert
	assert_str((screen.get_node("%Message") as Label).text).is_not_empty()


func test_touch_tap_on_daily_tab_and_start_opens_the_daily_challenge(_do_skip := DisplayServer.get_name() == "headless", _skip_reason := "mouse and touch need a real window; run GdUnit without --headless") -> void:
	# Arrange
	var navigator: MainNavigator = await _make_navigator()
	await _touch_tap(_window_center(navigator.nav_bar().button(NavBar.Tab.DAILY)))

	# Act
	await _touch_tap(_window_center(navigator.daily_screen().start_button()))

	# Assert
	assert_bool(navigator.is_in_flow()).is_true()
	assert_str((navigator.flow_host().get_node("%Header") as PageHeader).title()).is_equal("Daily challenge")
	assert_object(navigator.flow_host().get_node("%Content").get_child(0)).is_instanceof(PracticeScreen)


func test_mouse_tap_on_available_node_opens_the_flow(_do_skip := DisplayServer.get_name() == "headless", _skip_reason := "mouse and touch need a real window; run GdUnit without --headless") -> void:
	# Arrange
	var navigator: MainNavigator = await _make_navigator()
	var center: Vector2 = navigator.path_screen().node_button(_ids()[0]).get_global_rect().get_center()

	# Act
	await _mouse_tap(center)

	# Assert
	assert_bool(navigator.is_in_flow()).is_true()


func _window_center(control: Control) -> Vector2:
	return get_tree().root.get_final_transform() * control.get_global_rect().get_center()


## Opens the Packs tab (story 025) with the first technique completed, so the Naked
## Single pack is unlocked and the Beginner pack is still locked.
func _open_packs() -> PacksScreen:
	var progress := ProgressState.new(_ids())
	progress.mark_lesson_completed(_ids()[0])
	progress.mark_practice_completed(_ids()[0])
	var navigator: MainNavigator = await _make_navigator(progress)
	await _touch_tap(_window_center(navigator.nav_bar().button(NavBar.Tab.PACKS)))
	await _frames()
	return navigator.packs_page().screen()


func test_touch_tap_on_unlocked_pack_opens_it(_do_skip := DisplayServer.get_name() == "headless", _skip_reason := "mouse and touch need a real window; run GdUnit without --headless") -> void:
	# Arrange
	var packs: PacksScreen = await _open_packs()
	var center: Vector2 = packs.pack_button(_ids()[0]).get_global_rect().get_center()

	# Act
	await _touch_tap(center)

	# Assert
	assert_bool(packs.is_playing()).is_true()


func test_touch_tap_on_locked_pack_shows_message(_do_skip := DisplayServer.get_name() == "headless", _skip_reason := "mouse and touch need a real window; run GdUnit without --headless") -> void:
	# Arrange
	var packs: PacksScreen = await _open_packs()
	var center: Vector2 = packs.pack_button(_ids()[1]).get_global_rect().get_center()

	# Act
	await _touch_tap(center)

	# Assert
	assert_str((packs.get_node("%Message") as Label).text).is_equal("Locked. Finish \"Hidden Single\" first.")
	assert_bool(packs.is_playing()).is_false()


func test_touch_tap_on_solver_tab_then_cell_and_digit_enters_digit(_do_skip := DisplayServer.get_name() == "headless", _skip_reason := "mouse and touch need a real window; run GdUnit without --headless") -> void:
	# Arrange: open the Solver from its tab
	var navigator: MainNavigator = await _make_navigator()
	await _touch_tap(_window_center(navigator.nav_bar().button(NavBar.Tab.SOLVER)))
	var solver: SolverScreen = navigator.solver_screen()
	# Wrapped panel text settles over a few frames and moves the board down.
	for i: int in 3:
		await _frames()
	var view: BoardView = solver.board_view()
	var first_cell: Control = view.find_children("*", "CellView", true, false)[0]
	var pad_three: Control = view.get_node("%DigitPad").get_child(2)

	# Cells are small, so map canvas positions to window positions (the window may
	# be scaled from 540x960 to fit the display).
	# Act
	await _touch_tap(_window_center(first_cell))
	await _touch_tap(_window_center(pad_three))

	# Assert
	assert_int(navigator.current_tab()).is_equal(NavBar.Tab.SOLVER)
	assert_int(view.selected_cell).is_equal(0)
	assert_str(solver.puzzle_text()[0]).is_equal("3")
