extends GdUnitTestSuite
## Undo and Clear on BoardView (the edit tools of the practice page): each digit or note
## move can be taken back, Clear removes everything as one move that Undo restores, the
## owner hears about every digit that comes or goes, and a rejected move is no undo step.

const VIEW_SCENE: String = "res://src/ui/board/board_view.tscn"
## Cells 0 and 1 are empty; the rest are givens of one valid grid.
const PUZZLE: String = "..5281637768435129312967548453916782627394851189752364926178453541623978873549216"


func _make_view(edit_tools: bool = true) -> BoardView:
	var view: BoardView = (load(VIEW_SCENE) as PackedScene).instantiate()
	view.show_edit_tools = edit_tools
	add_child(view)
	auto_free(view)
	view.set_board(BoardState.from_string(PUZZLE))
	await get_tree().process_frame
	return view


func _place(view: BoardView, cell: int, digit: int) -> void:
	view.select_cell(cell)
	view.enter_digit(digit)


## How many cells show a big digit (givens and the player's own).
func _digits_shown(view: BoardView) -> int:
	var shown: int = 0
	for cell: CellView in view.find_children("*", "CellView", true, false):
		shown += 1 if (cell.get("_digit_label") as Label).text != "" else 0
	return shown


func test_undo_takes_back_a_placed_digit() -> void:
	var view: BoardView = await _make_view()
	_place(view, 0, 9)

	view.undo()

	assert_int(view.entries[0]).is_equal(0)
	assert_bool(view.can_undo()).is_false()


func test_undo_restores_the_digit_that_was_overwritten() -> void:
	var view: BoardView = await _make_view()
	_place(view, 0, 9)
	_place(view, 0, 4)

	view.undo()

	assert_int(view.entries[0]).is_equal(9)


func test_undo_takes_back_a_cleared_digit() -> void:
	var view: BoardView = await _make_view()
	_place(view, 0, 9)
	view.clear_selected_entry()

	view.undo()

	assert_int(view.entries[0]).is_equal(9)


func test_undo_takes_back_a_note() -> void:
	var view: BoardView = await _make_view()
	view.set_pencil_mode(true)
	_place(view, 0, 3)
	_place(view, 0, 7)

	view.undo()

	assert_int(view.notes[0]).is_equal(1 << 2)


func test_undo_goes_back_one_move_at_a_time() -> void:
	var view: BoardView = await _make_view()
	_place(view, 0, 9)
	_place(view, 1, 4)

	view.undo()

	assert_int(view.entries[1]).is_equal(0)
	assert_int(view.entries[0]).is_equal(9)


func test_undo_tells_the_owner_about_a_digit_that_goes_or_comes_back() -> void:
	var view: BoardView = await _make_view()
	var seen: Array[String] = []
	view.digit_placed.connect(func(cell: int, digit: int) -> void: seen.append("placed %d %d" % [cell, digit]))
	view.digit_cleared.connect(func(cell: int) -> void: seen.append("cleared %d" % cell))
	_place(view, 0, 9)
	_place(view, 0, 4)
	seen.clear()

	view.undo()
	view.undo()

	assert_array(seen).is_equal(["placed 0 9", "cleared 0"])


func test_clear_all_removes_digits_and_notes_but_not_givens() -> void:
	var view: BoardView = await _make_view()
	_place(view, 0, 9)
	view.set_pencil_mode(true)
	_place(view, 1, 3)

	var shown_before: int = _digits_shown(view)

	view.clear_all()

	assert_int(view.entries[0]).is_equal(0)
	assert_int(view.notes[1]).is_equal(0)
	assert_int(_digits_shown(view)).is_equal(shown_before - 1)


func test_clear_all_is_one_move_that_undo_brings_back() -> void:
	var view: BoardView = await _make_view()
	_place(view, 0, 9)
	view.set_pencil_mode(true)
	_place(view, 1, 3)

	view.clear_all()
	view.undo()

	assert_int(view.entries[0]).is_equal(9)
	assert_int(view.notes[1]).is_equal(1 << 2)


func test_clear_all_tells_the_owner_about_each_cleared_digit() -> void:
	var view: BoardView = await _make_view()
	_place(view, 0, 9)
	_place(view, 1, 4)
	var cleared: Array[int] = []
	view.digit_cleared.connect(func(cell: int) -> void: cleared.append(cell))

	view.clear_all()

	assert_array(cleared).is_equal([0, 1])


func test_nothing_changes_while_the_board_is_locked() -> void:
	var view: BoardView = await _make_view()
	_place(view, 0, 9)
	view.input_locked = true

	view.undo()
	view.clear_all()

	assert_int(view.entries[0]).is_equal(9)


func test_a_move_the_owner_rejected_is_not_an_undo_step() -> void:
	var view: BoardView = await _make_view()
	_place(view, 0, 9)
	_place(view, 1, 2)
	view.set_entry(1, 0)

	view.undo()

	assert_int(view.entries[0]).is_equal(0)


func test_buttons_follow_what_can_be_done() -> void:
	var view: BoardView = await _make_view()
	var undo_button: Button = view.get("_undo_button")
	var clear_button: Button = view.get("_clear_button")
	assert_bool(undo_button.disabled).is_true()
	assert_bool(clear_button.disabled).is_true()

	_place(view, 0, 9)

	assert_bool(undo_button.disabled).is_false()
	assert_bool(clear_button.disabled).is_false()


func test_edit_tools_are_hidden_unless_asked_for() -> void:
	var plain: BoardView = await _make_view(false)
	var tools: BoardView = await _make_view(true)

	assert_bool((plain.get("_undo_button") as Button).visible).is_false()
	assert_bool((plain.get("_clear_button") as Button).visible).is_false()
	assert_bool((tools.get("_undo_button") as Button).visible).is_true()
	assert_bool((tools.get("_clear_button") as Button).visible).is_true()
