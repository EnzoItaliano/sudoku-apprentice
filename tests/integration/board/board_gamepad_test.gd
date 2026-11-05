extends GdUnitTestSuite
## Integration tests for gamepad input on BoardView (story 015). Events are sent
## through the engine's Input singleton, so they pass the same InputMap as a real pad.
## No real controller was used; these are simulated joypad events.

const VIEW_SCENE: String = "res://src/ui/board/board_view.tscn"
## Row 0 has an empty cell at index 0; the rest are givens of one valid grid.
const PUZZLE: String = ".95281637768435129312967548453916782627394851189752364926178453541623978873549216"


func _make_view() -> BoardView:
	var view: BoardView = auto_free((load(VIEW_SCENE) as PackedScene).instantiate())
	add_child(view)
	view.set_board(BoardState.from_string(PUZZLE))
	return view


func _button(index: JoyButton) -> void:
	var down := InputEventJoypadButton.new()
	down.button_index = index
	down.pressed = true
	Input.parse_input_event(down)
	var up := InputEventJoypadButton.new()
	up.button_index = index
	up.pressed = false
	Input.parse_input_event(up)


func _axis(axis: JoyAxis, value: float) -> void:
	var motion := InputEventJoypadMotion.new()
	motion.axis = axis
	motion.axis_value = value
	Input.parse_input_event(motion)


func _frame() -> void:
	Input.flush_buffered_events()
	await get_tree().process_frame


func test_dpad_moves_the_selected_cell() -> void:
	# Arrange
	var view: BoardView = _make_view()
	view.select_cell(0)

	# Act
	_button(JOY_BUTTON_DPAD_RIGHT)
	await _frame()
	_button(JOY_BUTTON_DPAD_DOWN)
	await _frame()

	# Assert
	assert_int(view.selected_cell).is_equal(10)


func test_left_stick_push_moves_exactly_one_cell() -> void:
	# Arrange
	var view: BoardView = _make_view()
	view.select_cell(0)

	# Act: one push held across several motion events, then released
	_axis(JOY_AXIS_LEFT_X, 1.0)
	await _frame()
	_axis(JOY_AXIS_LEFT_X, 1.0)
	await _frame()
	_axis(JOY_AXIS_LEFT_X, 0.0)
	await _frame()

	# Assert
	assert_int(view.selected_cell).is_equal(1)


func test_shoulder_buttons_choose_the_digit_and_wrap() -> void:
	# Arrange
	var view: BoardView = _make_view()

	# Act
	_button(JOY_BUTTON_RIGHT_SHOULDER)
	await _frame()
	_button(JOY_BUTTON_RIGHT_SHOULDER)
	await _frame()

	# Assert
	assert_int(view.pad_digit).is_equal(3)

	# Act
	_button(JOY_BUTTON_LEFT_SHOULDER)
	await _frame()
	_button(JOY_BUTTON_LEFT_SHOULDER)
	await _frame()
	_button(JOY_BUTTON_LEFT_SHOULDER)
	await _frame()

	# Assert: 3 -> 2 -> 1 -> 9
	assert_int(view.pad_digit).is_equal(9)


func test_place_button_puts_the_chosen_digit_in_the_selected_cell() -> void:
	# Arrange
	var view: BoardView = _make_view()
	view.select_cell(0)
	_button(JOY_BUTTON_RIGHT_SHOULDER)
	await _frame()

	# Act
	_button(JOY_BUTTON_X)
	await _frame()

	# Assert
	assert_int(view.entries[0]).is_equal(2)


func test_pencil_and_clear_buttons() -> void:
	# Arrange
	var view: BoardView = _make_view()
	view.select_cell(0)
	_button(JOY_BUTTON_X)
	await _frame()

	# Act
	_button(JOY_BUTTON_BACK)
	await _frame()

	# Assert
	assert_int(view.entries[0]).is_equal(0)

	# Act
	_button(JOY_BUTTON_Y)
	await _frame()

	# Assert
	assert_bool(view.pencil_mode).is_true()


func test_gamepad_input_is_ignored_while_the_view_is_hidden() -> void:
	# Arrange
	var view: BoardView = _make_view()
	view.select_cell(0)
	view.hide()

	# Act
	_button(JOY_BUTTON_DPAD_RIGHT)
	await _frame()

	# Assert
	assert_int(view.selected_cell).is_equal(0)
