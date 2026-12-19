extends GdUnitTestSuite
## Undo and Clear on the practice page keep the practice session in step with the board:
## a digit taken back is no longer counted as filled, and costs no heart.

const SCREEN_SCENE: String = "res://src/ui/practice/practice_screen.tscn"


func _make_screen() -> PracticeScreen:
	var screen: PracticeScreen = (load(SCREEN_SCENE) as PackedScene).instantiate()
	add_child(screen)
	auto_free(screen)
	await get_tree().process_frame
	assert_bool(screen.start_practice("naked_single")).is_true()
	await get_tree().process_frame
	return screen


## The first empty cell and the digit that belongs in it.
func _first_open(screen: PracticeScreen) -> Vector2i:
	var puzzle: Dictionary = screen.session.current_puzzle()
	var givens: String = puzzle["givens"]
	for cell: int in 81:
		if givens[cell] == "." or givens[cell] == "0":
			return Vector2i(cell, str(puzzle["solution"])[cell].to_int())
	return Vector2i(-1, 0)


func test_the_page_offers_undo_and_clear() -> void:
	var screen: PracticeScreen = await _make_screen()
	var view: BoardView = screen.get_node("%BoardView")

	assert_bool((view.get("_undo_button") as Button).visible).is_true()
	assert_bool((view.get("_clear_button") as Button).visible).is_true()


func test_undo_removes_the_digit_from_the_session_and_costs_no_heart() -> void:
	var screen: PracticeScreen = await _make_screen()
	var view: BoardView = screen.get_node("%BoardView")
	var open: Vector2i = _first_open(screen)
	var hearts: int = screen.session.hearts
	view.select_cell(open.x)
	view.enter_digit(open.y)
	assert_int(screen.session.entry(open.x)).is_equal(open.y)

	view.undo()

	assert_int(screen.session.entry(open.x)).is_equal(0)
	assert_int(screen.session.hearts).is_equal(hearts)


func test_clear_removes_every_digit_from_the_session() -> void:
	var screen: PracticeScreen = await _make_screen()
	var view: BoardView = screen.get_node("%BoardView")
	var open: Vector2i = _first_open(screen)
	view.select_cell(open.x)
	view.enter_digit(open.y)

	view.clear_all()

	assert_int(screen.session.entry(open.x)).is_equal(0)
	assert_int(view.entries[open.x]).is_equal(0)
