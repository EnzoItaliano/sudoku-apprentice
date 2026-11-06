extends GdUnitTestSuite
## Integration tests for the Solver screen (story 027): the path entry, puzzle entry
## by keyboard, gamepad and paste, the invalid-puzzle messages, stepping with buttons,
## keys and pad, the stuck state with "Show the rest", Clear, and re-solving when the
## language changes (TD-034). Key and pad events go through the Input singleton, so
## they pass the project's InputMap. Reads only the shipped res:// data.

const SCREEN_SCENE: String = "res://src/ui/solver/solver_screen.tscn"
const PATH_SCENE: String = "res://src/ui/path/skill_path_screen.tscn"
## A solved grid with its first three cells blank: three naked singles.
const SOLVED_PUZZLE: String = "...678912672195348198342567859761423426853791713924856961537284287419635345286179"
## "AI Escargot" (Arto Inkala, 2006), as in tests/unit/solver/solver_engine_test.gd: the
## techniques run out on it.
const STUCK_PUZZLE: String = "1....7.9..3..2...8..96..5....53..9...1..8...26....4...3......1..4......7..7...3.."
## Two 5s in row 1 (cells 0 and 4).
const CONFLICT_PUZZLE: String = "5...5............................................................................"
const NO_SOLUTION_PUZZLE: String = "12345678.........9..............................................................."
const EMPTY_PUZZLE: String = "................................................................................."

var _old_locale: String = ""


func before_test() -> void:
	_old_locale = TranslationServer.get_locale()
	TranslationServer.set_locale("en")


func after_test() -> void:
	TranslationServer.set_locale(_old_locale)


func _frames() -> void:
	Input.flush_buffered_events()
	await get_tree().process_frame
	await get_tree().process_frame


func _make_screen() -> SolverScreen:
	var screen: SolverScreen = auto_free((load(SCREEN_SCENE) as PackedScene).instantiate())
	add_child(screen)
	await _frames()
	return screen


func _body(screen: SolverScreen) -> String:
	return (screen.get_node("%Body") as Label).text


func _counter(screen: SolverScreen) -> String:
	return (screen.get_node("%Counter") as Label).text


func _key(physical: Key) -> void:
	for pressed: bool in [true, false]:
		var event := InputEventKey.new()
		event.physical_keycode = physical
		event.keycode = physical  # the built-in ui_* focus actions match keycodes
		event.pressed = pressed
		Input.parse_input_event(event)


func _button(index: JoyButton) -> void:
	for pressed: bool in [true, false]:
		var event := InputEventJoypadButton.new()
		event.button_index = index
		event.pressed = pressed
		Input.parse_input_event(event)


func _paste(screen: SolverScreen, text: String) -> void:
	(screen.get_node("%PasteEdit") as LineEdit).text = text
	(screen.get_node("%LoadButton") as Button).pressed.emit()


func test_path_solver_entry_opens_screen_and_back_returns() -> void:
	# Arrange
	var path: SkillPathScreen = auto_free((load(PATH_SCENE) as PackedScene).instantiate())
	add_child(path)
	await _frames()

	# Act
	path.solver_button().pressed.emit()
	await _frames()
	var opened: bool = (path.get_node("%Flow") as Control).visible
	# Checked before Back, which frees the solver screen.
	var is_solver: bool = path.get_node("%Content").get_child(0) is SolverScreen
	var title: String = (path.get_node("%FlowTitle") as Label).text
	(path.get_node("%BackButton") as Button).pressed.emit()
	await _frames()

	# Assert
	assert_bool(path.solver_button().custom_minimum_size.y >= BoardView.MIN_TAP_SIZE).is_true()
	assert_bool(opened).is_true()
	assert_bool(is_solver).is_true()
	assert_str(title).is_equal("Solver")
	assert_bool((path.get_node("%Flow") as Control).visible).is_false()
	assert_bool((path.get_node("%Page") as Control).visible).is_true()


func test_keyboard_digit_on_selected_cell_enters_puzzle_digit() -> void:
	# Arrange
	var screen: SolverScreen = await _make_screen()
	screen.board_view().select_cell(10)

	# Act
	_key(KEY_7)
	await _frames()

	# Assert
	assert_str(screen.puzzle_text()[10]).is_equal("7")


func test_gamepad_place_on_selected_cell_enters_pad_digit() -> void:
	# Arrange
	var screen: SolverScreen = await _make_screen()
	screen.board_view().select_cell(20)

	# Act: R1 moves the pad digit from 1 to 2, X places it
	_button(JOY_BUTTON_RIGHT_SHOULDER)
	await _frames()
	_button(JOY_BUTTON_X)
	await _frames()

	# Assert
	assert_str(screen.puzzle_text()[20]).is_equal("2")


func test_paste_valid_string_loads_board_with_zeros_as_blanks() -> void:
	# Arrange
	var screen: SolverScreen = await _make_screen()

	# Act
	_paste(screen, STUCK_PUZZLE.replace(".", "0"))
	await _frames()

	# Assert
	assert_str(screen.puzzle_text()).is_equal(STUCK_PUZZLE)
	assert_object(screen.session).is_null()


func test_paste_invalid_string_shows_error_and_leaves_board_unchanged() -> void:
	# Arrange
	var screen: SolverScreen = await _make_screen()
	_paste(screen, SOLVED_PUZZLE)

	# Act
	_paste(screen, "12x" + SOLVED_PUZZLE.substr(3))
	await _frames()

	# Assert
	assert_str(screen.puzzle_text()).is_equal(SOLVED_PUZZLE)
	assert_str(_body(screen)).is_equal("Paste exactly 81 characters: digits 1 to 9, with . or 0 for blanks. The board was not changed.")


func test_solve_conflicting_digits_shows_message_and_highlights_cells() -> void:
	# Arrange
	var screen: SolverScreen = await _make_screen()
	screen.load_puzzle(CONFLICT_PUZZLE)

	# Act
	screen.solve()

	# Assert
	assert_object(screen.session).is_null()
	assert_str(_body(screen)).is_equal("Some digits repeat in a row, column or box. The clashing cells are highlighted.")
	var cells: Array[Node] = screen.board_view().find_children("*", "CellView", true, false)
	var cell_zero: CellView = cells[0]
	# CellViews are built box by box: cell 4 (row 1, column 5) is box 1's second cell.
	var cell_four: CellView = cells[10]
	assert_str((screen.get_node("%Title") as Label).text).is_equal("Solver")
	# The conflict highlight is the board's cell highlight (bold border).
	assert_int((cell_zero.get_theme_stylebox(&"normal") as StyleBoxFlat).border_width_top).is_greater(0)
	assert_int((cell_four.get_theme_stylebox(&"normal") as StyleBoxFlat).border_width_top).is_greater(0)


func test_solve_no_solution_shows_message() -> void:
	# Arrange
	var screen: SolverScreen = await _make_screen()
	screen.load_puzzle(NO_SOLUTION_PUZZLE)

	# Act
	screen.solve()

	# Assert
	assert_object(screen.session).is_null()
	assert_str(_body(screen)).is_equal("This puzzle has no solution. Check the digits you entered.")


func test_solve_empty_board_shows_more_than_one_solution() -> void:
	# Arrange
	var screen: SolverScreen = await _make_screen()

	# Act
	screen.solve()

	# Assert
	assert_object(screen.session).is_null()
	assert_str(_body(screen)).is_equal("This puzzle has more than one solution. Add more digits.")


func test_edit_after_error_clears_message() -> void:
	# Arrange
	var screen: SolverScreen = await _make_screen()
	screen.load_puzzle(CONFLICT_PUZZLE)
	screen.solve()
	screen.board_view().select_cell(4)

	# Act
	screen.board_view().clear_selected_entry()

	# Assert
	assert_str(_body(screen)).is_equal("Type a puzzle on the board or paste it below, then press Solve.")


func test_next_and_previous_buttons_move_steps_with_counter() -> void:
	# Arrange
	var screen: SolverScreen = await _make_screen()
	screen.load_puzzle(SOLVED_PUZZLE)
	screen.solve()
	var count: int = screen.session.step_count()
	var first: Dictionary = screen.session.step(0)

	# Act
	(screen.get_node("%NextButton") as Button).pressed.emit()
	var after_next: String = _counter(screen)
	var title: String = (screen.get_node("%Title") as Label).text
	var body: String = _body(screen)
	(screen.get_node("%PreviousButton") as Button).pressed.emit()

	# Assert
	assert_int(count).is_greater(1)
	assert_str(after_next).is_equal("Step 1 of %d" % count)
	assert_str(title).is_equal(first["name"])
	assert_str(body).starts_with(first["explanation"])
	assert_str(_counter(screen)).is_equal("Step 0 of %d" % count)
	assert_bool((screen.get_node("%PreviousButton") as Button).disabled).is_true()


func test_keyboard_and_gamepad_move_steps() -> void:
	# Arrange
	var screen: SolverScreen = await _make_screen()
	screen.load_puzzle(SOLVED_PUZZLE)
	screen.solve()
	await _frames()

	# Act
	_key(KEY_RIGHT)
	await _frames()
	_button(JOY_BUTTON_DPAD_RIGHT)
	await _frames()
	var after_forward: int = screen.session.position
	_button(JOY_BUTTON_LEFT_SHOULDER)
	await _frames()
	var after_shoulder: int = screen.session.position
	_key(KEY_LEFT)
	await _frames()

	# Assert
	assert_int(after_forward).is_equal(2)
	assert_int(after_shoulder).is_equal(1)
	assert_int(screen.session.position).is_equal(0)


func test_up_and_down_scroll_the_explanation_while_stepping() -> void:
	# Arrange: a short panel so the stuck text overflows it
	var screen: SolverScreen = auto_free((load(SCREEN_SCENE) as PackedScene).instantiate())
	screen.explanation_height = 40.0
	add_child(screen)
	await _frames()
	screen.load_puzzle(STUCK_PUZZLE)
	screen.solve()
	while screen.next_step():
		pass
	await _frames()
	var scroll: ScrollContainer = screen.get_node("%Scroll")
	var position: int = screen.session.position

	# Act
	_button(JOY_BUTTON_DPAD_DOWN)
	await _frames()
	_key(KEY_DOWN)
	await _frames()
	var scrolled: int = scroll.scroll_vertical
	_key(KEY_UP)
	await _frames()
	_button(JOY_BUTTON_DPAD_UP)
	await _frames()

	# Assert
	assert_int(scrolled).is_greater(0)
	assert_int(scroll.scroll_vertical).is_equal(0)
	assert_int(screen.session.position).is_equal(position)


func test_code_focus_only_while_buttons_are_active() -> void:
	# Arrange
	var screen: SolverScreen = await _make_screen()
	screen.load_puzzle(SOLVED_PUZZLE)

	# Act: Solve with the board active moves no focus; Y then shows the ring on Next
	screen.solve()
	await _frames()
	var while_board: Control = get_viewport().gui_get_focus_owner()
	_button(JOY_BUTTON_Y)
	await _frames()

	# Assert
	assert_object(while_board).is_null()
	assert_object(get_viewport().gui_get_focus_owner()).is_same(screen.get_node("%NextButton"))


func test_last_step_of_solved_puzzle_says_solved() -> void:
	# Arrange
	var screen: SolverScreen = await _make_screen()
	screen.load_puzzle(SOLVED_PUZZLE)
	screen.solve()

	# Act
	while screen.next_step():
		pass

	# Assert
	assert_str(_body(screen)).ends_with("The puzzle is solved.")
	assert_bool((screen.get_node("%NextButton") as Button).disabled).is_true()
	assert_bool((screen.get_node("%ShowRestButton") as Button).visible).is_false()


func test_stuck_puzzle_says_so_and_show_rest_fills_trial_cells() -> void:
	# Arrange
	var screen: SolverScreen = await _make_screen()
	screen.load_puzzle(STUCK_PUZZLE)
	screen.solve()
	while screen.next_step():
		pass
	var found: int = screen.session.step_count()
	var stuck_body: String = _body(screen)
	var rest_shown: bool = (screen.get_node("%ShowRestButton") as Button).visible

	# Act
	(screen.get_node("%ShowRestButton") as Button).pressed.emit()

	# Assert
	assert_bool(rest_shown).is_true()
	assert_str(stuck_body).contains("The techniques in this app run out here.")
	var total: int = screen.session.step_count()
	assert_int(total).is_greater(found)
	assert_bool(screen.session.step(total - 1)["trial"]).is_true()
	assert_bool(screen.session.board().is_solved()).is_true()
	assert_str(_counter(screen)).is_equal("Step %d of %d" % [total, total])
	assert_str((screen.get_node("%Title") as Label).text).is_equal("Found by trial")
	assert_str(_body(screen)).contains("Found by trial, no explanation.")
	assert_str(_body(screen)).contains("The marked cells were found by trial, with no explanation.")
	assert_bool((screen.get_node("%ShowRestButton") as Button).visible).is_false()


func test_clear_empties_board_and_drops_steps() -> void:
	# Arrange
	var screen: SolverScreen = await _make_screen()
	screen.load_puzzle(SOLVED_PUZZLE)
	screen.solve()
	screen.next_step()

	# Act
	(screen.get_node("%ClearButton") as Button).pressed.emit()

	# Assert
	assert_object(screen.session).is_null()
	assert_str(screen.puzzle_text()).is_equal(EMPTY_PUZZLE)
	assert_str(_counter(screen)).is_empty()


func test_loading_another_puzzle_after_edit_resets_steps() -> void:
	# Arrange
	var screen: SolverScreen = await _make_screen()
	screen.load_puzzle(SOLVED_PUZZLE)
	screen.solve()
	screen.next_step()
	(screen.get_node("%SolveButton") as Button).pressed.emit()

	# Act
	_paste(screen, STUCK_PUZZLE)
	screen.solve()

	# Assert
	assert_str(screen.session.result["givens"]).is_equal(STUCK_PUZZLE)
	assert_int(screen.session.position).is_equal(0)


func test_paste_while_stepping_is_disabled_and_keeps_step() -> void:
	# Arrange
	var screen: SolverScreen = await _make_screen()
	screen.load_puzzle(SOLVED_PUZZLE)
	screen.solve()
	screen.next_step()
	var body: String = _body(screen)

	# Act
	var loaded: bool = screen.load_puzzle("abc")

	# Assert
	assert_bool(loaded).is_false()
	assert_bool((screen.get_node("%PasteEdit") as LineEdit).editable).is_false()
	assert_bool((screen.get_node("%LoadButton") as Button).disabled).is_true()
	assert_str(_body(screen)).is_equal(body)
	assert_int(screen.session.position).is_equal(1)


func test_paste_with_trailing_newline_is_rejected() -> void:
	# Arrange
	var screen: SolverScreen = await _make_screen()

	# Act
	var loaded: bool = screen.load_puzzle(SOLVED_PUZZLE + "\n")

	# Assert
	assert_bool(loaded).is_false()
	assert_str(screen.puzzle_text()).is_equal(EMPTY_PUZZLE)


func test_gamepad_reaches_edit_and_clear_buttons() -> void:
	# Arrange
	var screen: SolverScreen = await _make_screen()
	screen.load_puzzle(SOLVED_PUZZLE)
	screen.solve()
	await _frames()

	# Act: Y leaves the board for the buttons (focus on Next), d-pad right twice
	_button(JOY_BUTTON_Y)
	await _frames()
	_button(JOY_BUTTON_DPAD_RIGHT)
	await _frames()
	var after_one: Control = get_viewport().gui_get_focus_owner()
	var after_one_text: String = (after_one as Button).text if after_one is Button else ""
	_button(JOY_BUTTON_DPAD_RIGHT)
	await _frames()
	var after_two: Control = get_viewport().gui_get_focus_owner()
	_button(JOY_BUTTON_A)
	await _frames()

	# Assert
	assert_object(after_one).is_same(screen.get_node("%SolveButton"))
	assert_str(after_one_text).is_equal("Edit")
	assert_object(after_two).is_same(screen.get_node("%ClearButton"))
	assert_object(screen.session).is_null()


func test_keyboard_reaches_clear_and_returns_to_board() -> void:
	# Arrange
	var screen: SolverScreen = await _make_screen()
	screen.board_view().select_cell(0)

	# Act: P leaves the board (focus on Solve), Right reaches Clear, P returns
	_key(KEY_P)
	await _frames()
	_key(KEY_RIGHT)
	await _frames()
	var on_buttons: Control = get_viewport().gui_get_focus_owner()
	_key(KEY_P)
	await _frames()
	_key(KEY_6)
	await _frames()

	# Assert
	assert_object(on_buttons).is_same(screen.get_node("%ClearButton"))
	assert_str(screen.puzzle_text()[0]).is_equal("6")
	assert_bool(screen.board_view().pencil_mode).is_false()


func test_selecting_a_cell_ends_typing_in_paste_field() -> void:
	# Arrange
	var screen: SolverScreen = await _make_screen()
	var paste: LineEdit = screen.get_node("%PasteEdit")
	paste.grab_focus()
	await _frames()

	# Act
	screen.board_view().select_cell(5)
	_key(KEY_4)
	await _frames()

	# Assert
	assert_bool(paste.has_focus()).is_false()
	assert_str(paste.text).is_empty()
	assert_str(screen.puzzle_text()[5]).is_equal("4")


func test_edit_returns_to_editing_with_same_puzzle() -> void:
	# Arrange
	var screen: SolverScreen = await _make_screen()
	screen.load_puzzle(SOLVED_PUZZLE)
	screen.solve()

	# Act
	(screen.get_node("%SolveButton") as Button).pressed.emit()

	# Assert
	assert_object(screen.session).is_null()
	assert_str(screen.puzzle_text()).is_equal(SOLVED_PUZZLE)


func test_locale_change_resolves_and_keeps_step_position() -> void:
	# Arrange
	var screen: SolverScreen = await _make_screen()
	screen.load_puzzle(SOLVED_PUZZLE)
	screen.solve()
	screen.next_step()
	screen.next_step()
	var english: String = screen.session.current_step()["explanation"]

	# Act
	TranslationServer.set_locale("pt_BR")
	await _frames()

	# Assert
	var translated: String = screen.session.current_step()["explanation"]
	assert_int(screen.session.position).is_equal(2)
	assert_str(translated).is_not_equal(english)
	assert_str(_body(screen)).starts_with(translated)
	assert_str(_counter(screen)).starts_with("Passo 2 de")
