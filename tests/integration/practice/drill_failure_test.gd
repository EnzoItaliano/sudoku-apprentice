extends GdUnitTestSuite
## Story 049: running out of hearts in a drill explains the drill that was failed. Covers
## the session's record of the failure, the explanation for every real drill, and the
## screen that shows it before the session starts again.

const SCENE: String = "res://src/ui/practice/drill_screen.tscn"
const SEED: int = 7

var _old_locale: String = ""


func before_test() -> void:
	_old_locale = TranslationServer.get_locale()
	TranslationServer.set_locale("en")


func after_test() -> void:
	TranslationServer.set_locale(_old_locale)


func _session(technique: String, hearts: int = 2) -> DrillSession:
	var rng := RandomNumberGenerator.new()
	rng.seed = SEED
	var settings: Dictionary = {"hearts": hearts, "drills_per_session": 3,
			"move_only_techniques": PackedStringArray(["naked_single", "hidden_single"])}
	return DrillSession.create(DrillSession.load_drills(technique), TechniqueDetector.from_file(),
			technique, settings, rng)


# An empty cell that is part of no instance of the drill on screen.
func _cell_outside_every_instance(s: DrillSession) -> int:
	var used: Dictionary = {}
	for instance: Dictionary in TechniqueDetector.from_file().find_all(s.technique_id, s.board):
		for cell: Variant in instance["cells"]:
			used[int(cell)] = true
	for cell: int in BoardState.CELLS:
		if s.board.values[cell] == 0 and not used.has(cell):
			return cell
	return -1


func _fail_selecting(s: DrillSession) -> void:
	while s.failure.is_empty():
		s.clear_selection()
		s.toggle_cell(_cell_outside_every_instance(s))
		s.confirm_selection()


func test_fresh_session_has_no_failure() -> void:
	# Arrange / Act
	var s: DrillSession = _session("naked_pair")

	# Assert
	assert_bool(s.failure.is_empty()).is_true()


func test_one_lost_heart_is_not_yet_a_failure() -> void:
	# Arrange
	var s: DrillSession = _session("naked_pair", 2)
	s.toggle_cell(_cell_outside_every_instance(s))

	# Act
	s.confirm_selection()

	# Assert
	assert_int(s.hearts).is_equal(1)
	assert_bool(s.failure.is_empty()).is_true()


func test_running_out_of_hearts_records_the_drill_as_first_shown_and_an_instance_of_it() -> void:
	# Arrange
	var s: DrillSession = _session("naked_pair")
	var first_values: String = s.current_drill()["values"]

	# Act
	_fail_selecting(s)

	# Assert
	var board: BoardState = s.failure["board"]
	var step: Dictionary = s.failure["step"]
	assert_array(board.values).is_equal(BoardState.from_string(first_values).values)
	assert_str(step["technique"]).is_equal("naked_pair")
	assert_int((step["cells"] as Array).size()).is_equal(2)
	assert_bool(s.hearts == 2 and s.drill_index == 0).is_true()


func test_failing_after_confirming_the_pattern_explains_that_pattern() -> void:
	# Arrange
	var s: DrillSession = _session("naked_pair")
	var instance: Dictionary = TechniqueDetector.from_file().find_all("naked_pair", s.board)[0]
	for cell: Variant in instance["cells"]:
		s.toggle_cell(int(cell))
	s.confirm_selection()
	var wrong: Dictionary = {}
	for cell: int in BoardState.CELLS:
		for digit: int in range(1, 10):
			if wrong.is_empty() and s.board.has_candidate(cell, digit) \
					and not s.remaining_eliminations().has({"cell": cell, "digit": digit}):
				wrong = {"cell": cell, "digit": digit}

	# Act
	while s.failure.is_empty():
		s.eliminate(int(wrong["cell"]), int(wrong["digit"]))

	# Assert
	var shown: Array = s.failure["step"]["cells"]
	var wanted: Array = instance["cells"]
	assert_array(shown).contains_exactly_in_any_order(wanted)


func test_every_real_drill_can_be_explained_in_words() -> void:
	# Arrange
	var detector: TechniqueDetector = TechniqueDetector.from_file()
	var explainer := StepExplainer.new()
	var unexplained: Array[String] = []

	# Act
	for entry: Dictionary in detector.techniques:
		var technique: String = entry["id"]
		var dirs: Array[String] = [DrillSession.DEFAULT_DRILLS_DIR]
		if int(entry["level"]) >= DailyDrill.min_level_from(DrillSession.DEFAULT_SETTINGS_PATH):
			dirs.append(DailyDrill.DEFAULT_DRILLS_DIR)
		for dir: String in dirs:
			for drill: Dictionary in DrillSession.load_drills(technique, dir):
				var board: BoardState = BoardState.from_string(drill["values"])
				board.candidates = (drill["candidates"] as PackedInt32Array).duplicate()
				for instance: Dictionary in detector.find_all(technique, board):
					var step: Dictionary = instance.duplicate()
					step["technique"] = technique
					if explainer.explain(step, board).is_empty():
						unexplained.append(drill["id"])

	# Assert
	assert_array(unexplained).is_empty()


func test_screen_shows_the_answer_locks_the_board_and_offers_try_again() -> void:
	# Arrange
	var screen: DrillScreen = auto_free((load(SCENE) as PackedScene).instantiate())
	add_child(screen)
	await get_tree().process_frame
	assert_bool(screen.start_practice("naked_pair")).is_true()

	# Act
	for i: int in screen.session.max_hearts:
		screen.session.clear_selection()
		screen.session.toggle_cell(_cell_outside_every_instance(screen.session))
		(screen.get_node("%ConfirmButton") as Button).pressed.emit()
	await get_tree().process_frame

	# Assert
	var action: Button = screen.get_node("%ActionButton")
	assert_bool(action.visible).is_true()
	assert_str(action.text).is_equal("Try again")
	assert_str((screen.get_node("%Message") as Label).text).contains("The answer: ")
	assert_bool((screen.get_node("%BoardView") as BoardView).input_locked).is_true()
	assert_bool((screen.get_node("%HintButton") as Button).disabled).is_true()
	for heart: Node in (screen.get_node("%HeartsRow") as HBoxContainer).get_children():
		var box: StyleBoxFlat = (heart as Panel).get_theme_stylebox(&"panel") as StyleBoxFlat
		assert_object(box.bg_color).is_equal(UiPalette.current().heart_empty)


func test_try_again_starts_the_session_from_the_first_drill_with_full_hearts() -> void:
	# Arrange
	var screen: DrillScreen = auto_free((load(SCENE) as PackedScene).instantiate())
	add_child(screen)
	await get_tree().process_frame
	screen.start_practice("naked_pair")
	for i: int in screen.session.max_hearts:
		screen.session.clear_selection()
		screen.session.toggle_cell(_cell_outside_every_instance(screen.session))
		(screen.get_node("%ConfirmButton") as Button).pressed.emit()
	await get_tree().process_frame

	# Act
	(screen.get_node("%ActionButton") as Button).pressed.emit()
	await get_tree().process_frame

	# Assert
	assert_bool((screen.get_node("%BoardView") as BoardView).input_locked).is_false()
	assert_bool((screen.get_node("%ActionButton") as Button).visible).is_false()
	assert_bool((screen.get_node("%HintButton") as Button).disabled).is_false()
	assert_int(screen.session.hearts).is_equal(screen.session.max_hearts)
	assert_int(screen.session.drill_index).is_equal(0)
	var first: Panel = (screen.get_node("%HeartsRow") as HBoxContainer).get_child(0) as Panel
	assert_object((first.get_theme_stylebox(&"panel") as StyleBoxFlat).bg_color).is_equal(UiPalette.current().heart_full)
