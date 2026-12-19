extends GdUnitTestSuite
## Story 046 (TD-048): on the solver screen a touch drag on the board scrolls the page and
## never enters a digit; a tap still selects a cell; keyboard selection stays in view.
## The headless window is tiny, so real finger events cannot be injected: the guard is
## driven through the cell's own input handler, and the real drag is checked on a phone.

const SCREEN_SCENE: String = "res://src/ui/solver/solver_screen.tscn"


func _frames(count: int = 2) -> void:
	Input.flush_buffered_events()
	for _i: int in count:
		await get_tree().process_frame


## A solver screen in a viewport too short for its content, so the page has something to
## scroll.
func _make_screen() -> SolverScreen:
	var viewport: SubViewport = auto_free(SubViewport.new())
	viewport.size = Vector2i(540, 600)
	add_child(viewport)
	var screen: SolverScreen = (load(SCREEN_SCENE) as PackedScene).instantiate()
	viewport.add_child(screen)
	await _frames()
	return screen


func _press(cell: CellView, at: Vector2) -> void:
	var event := InputEventMouseButton.new()
	event.button_index = MOUSE_BUTTON_LEFT
	event.position = at
	event.pressed = true
	cell._gui_input(event)


func _move(cell: CellView, to: Vector2) -> void:
	var event := InputEventMouseMotion.new()
	event.position = to
	event.button_mask = MOUSE_BUTTON_MASK_LEFT
	cell._gui_input(event)


func test_page_can_scroll_and_touch_reaches_it_through_the_board() -> void:
	var screen: SolverScreen = await _make_screen()
	var page: ScrollContainer = screen.get_node("%PageScroll")

	assert_int(page.get_v_scroll_bar().max_value as int).is_greater(page.size.y as int)
	assert_int(page.scroll_deadzone).is_greater(0)
	assert_int(screen.board_view().mouse_filter).is_equal(Control.MOUSE_FILTER_PASS)
	assert_int(screen.get_node("%BoardHolder").mouse_filter).is_equal(Control.MOUSE_FILTER_PASS)
	assert_int(screen.get_node("%TextPanel").mouse_filter).is_equal(Control.MOUSE_FILTER_PASS)
	assert_int(screen.board_view().cell_control(40).mouse_filter).is_equal(Control.MOUSE_FILTER_PASS)


func test_drag_over_a_cell_selects_nothing_and_enters_no_digit() -> void:
	var screen: SolverScreen = await _make_screen()
	var cell: CellView = screen.board_view().cell_control(40) as CellView

	_press(cell, Vector2(10, 10))
	_move(cell, Vector2(10, 60))
	cell.pressed.emit()

	assert_bool(cell.was_dragged()).is_true()
	assert_int(screen.board_view().selected_cell).is_equal(-1)
	assert_int(screen.board_view().entries[40]).is_equal(0)


func test_tap_on_a_cell_still_selects_it() -> void:
	var screen: SolverScreen = await _make_screen()
	var cell: CellView = screen.board_view().cell_control(40) as CellView

	_press(cell, Vector2(10, 10))
	_move(cell, Vector2(12, 11))
	cell.pressed.emit()

	assert_bool(cell.was_dragged()).is_false()
	assert_int(screen.board_view().selected_cell).is_equal(40)


func test_a_new_press_forgets_the_last_drag() -> void:
	var screen: SolverScreen = await _make_screen()
	var cell: CellView = screen.board_view().cell_control(40) as CellView
	_press(cell, Vector2(10, 10))
	_move(cell, Vector2(10, 90))

	_press(cell, Vector2(10, 10))
	cell.pressed.emit()

	assert_int(screen.board_view().selected_cell).is_equal(40)


func test_keyboard_selection_scrolls_the_cell_into_view() -> void:
	var screen: SolverScreen = await _make_screen()
	var page: ScrollContainer = screen.get_node("%PageScroll")
	page.scroll_vertical = 0
	await _frames()

	screen.board_view().select_cell(80)
	await _frames(3)

	var cell_rect: Rect2 = screen.board_view().cell_control(80).get_global_rect()
	assert_bool(page.get_global_rect().encloses(cell_rect)).is_true()
