extends GdUnitTestSuite
## Integration test (reads src/data/lessons/*.json from disk): the lesson screen draws
## each step's data on the board (story 041).

const SCREEN_SCENE: String = "res://src/ui/lesson/lesson_screen.tscn"
const LESSONS_DIR: String = "res://src/data/lessons/"


func _load_lesson(id: String) -> Dictionary:
	return JSON.parse_string(FileAccess.get_file_as_string(LESSONS_DIR + id + ".json"))


func _open(id: String) -> LessonScreen:
	var screen: LessonScreen = auto_free((load(SCREEN_SCENE) as PackedScene).instantiate())
	add_child(screen)
	assert_bool(screen.start_lesson(id)).is_true()
	return screen


func _cell_views(view: BoardView) -> Array[CellView]:
	# CellViews are built box by box; return them in cell order.
	var found: Array[Node] = view.find_children("*", "CellView", true, false)
	var cells: Array[CellView] = []
	cells.resize(81)
	for i: int in found.size():
		var box: int = i / 9
		cells[((box / 3) * 3 + (i % 9) / 3) * 9 + (box % 3) * 3 + i % 3] = found[i]
	return cells


# Differences between what the board shows and what [param data] asks for.
func _differences(screen: LessonScreen, data: Dictionary) -> Array[String]:
	var view: BoardView = screen.get_node("%BoardView")
	var expected: LessonScreen.View = LessonScreen.View.from_dict(data)
	var problems: Array[String] = []
	if view.outlined_units() != expected.units:
		problems.append("units %s" % [view.outlined_units()])
	var groups: Dictionary = {}
	var letters: Dictionary = {}
	for group: Dictionary in expected.groups:
		for cell: int in group["cells"]:
			groups[cell] = LessonScreen.GROUP_LOOKS[group["style"]]
			letters[cell] = "" if group["label"] == "" else screen.tr(group["label"])
	var cells: Array[CellView] = _cell_views(view)
	for cell: int in 81:
		if cells[cell].shown_group() != groups.get(cell, CellView.Group.NONE):
			problems.append("group of cell %d" % cell)
		if cells[cell].shown_letter() != letters.get(cell, ""):
			problems.append("letter of cell %d" % cell)
	return problems


func test_lesson_draws_every_step_then_the_turn_view(id: String, test_parameters := [["hidden_pair"], ["hidden_single"], ["naked_pair"], ["naked_single"], ["naked_triple"], ["pointing_pair"], ["simple_chains"], ["swordfish"], ["x_wing"], ["xy_wing"]]) -> void:
	# Arrange
	var lesson: Dictionary = _load_lesson(id)
	var screen: LessonScreen = _open(id)
	var view: BoardView = screen.get_node("%BoardView")
	var body: Label = screen.get_node("%Body")
	var button: Button = screen.get_node("%PrimaryButton")
	var answer: Dictionary = lesson["answer"]
	var cell: int = int(answer["cell"])

	# Assert: the explain cards show notes, without marks, selection or input
	for card: String in lesson["explain"]:
		assert_str(body.text).is_equal(screen.tr(card))
		assert_int(view.notes[cell]).is_not_equal(0)
		assert_array(view.outlined_units()).is_empty()
		assert_bool(view.show_selection).is_false()
		assert_bool(view.input_locked).is_true()
		button.pressed.emit()

	# Assert: one screen per step, in file order
	for step: Dictionary in lesson["steps"]:
		assert_str(body.text).is_equal(screen.tr(step["text"]))
		assert_array(_differences(screen, step)).is_empty()
		assert_bool(view.show_selection).is_false()
		assert_bool(view.input_locked).is_true()
		button.pressed.emit()

	# Assert: the turn view, with the board taking input again
	assert_str(body.text).is_equal(screen.tr(lesson["prompt"]))
	assert_array(_differences(screen, lesson.get("turn_view", (lesson["steps"] as Array).back()))).is_empty()
	assert_bool(view.show_selection).is_true()
	assert_bool(view.input_locked).is_false()
	assert_bool(button.disabled).is_true()

	# Act: the guided answer is accepted
	view.select_cell(cell)
	view.enter_digit(int(answer["digit"]))

	# Assert
	assert_str(body.text).is_equal(screen.tr(lesson["success"]))
	assert_bool(button.disabled).is_false()


func test_restarted_lesson_clears_the_marks_of_the_previous_one() -> void:
	# Arrange: stop on a step with units, groups and letters
	var screen: LessonScreen = _open("x_wing")
	var view: BoardView = screen.get_node("%BoardView")
	var button: Button = screen.get_node("%PrimaryButton")
	for i: int in 6:
		button.pressed.emit()
	assert_array(view.outlined_units()).is_not_empty()

	# Act
	screen.start_lesson("naked_single")

	# Assert
	assert_array(_differences(screen, {})).is_empty()


func test_letter_takes_a_note_slot_the_cell_does_not_use() -> void:
	# Arrange: notes in the middle slot (5) and the bottom-right slot (9)
	var cell: CellView = auto_free(CellView.new())
	add_child(cell)
	var mask: int = (1 << 4) | (1 << 8)

	# Act
	cell.show_state(0, false, mask, false, false, false, 0, false, CellView.Group.A, "A")
	var texts: Array = cell.find_children("*", "Label", true, false).slice(1).map(
			func(label: Label) -> String: return label.text)

	# Assert: both notes stay, the letter takes the next free slot
	assert_array(texts).is_equal(["", "", "A", "", "5", "", "", "", "9"])
