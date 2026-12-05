extends GdUnitTestSuite
## Integration tests for puzzle packs (story 025): the pack data file, PackLibrary unlock
## and play order, packs_solved in ProgressState / ProgressStore (save version 2), the
## Packs screen and its entry on the path screen. Reads the real pack, puzzle and
## technique data; the day is always injected (no system clock, no random seed).

const NAVIGATOR_SCENE: String = "res://src/ui/navigation/main_navigator.tscn"
const PACKS_SCENE: String = "res://src/ui/packs/packs_screen.tscn"
const SAVE_PATH: String = "user://puzzle_packs_test.json"
const REWARDS: Dictionary = {"xp_per_lesson": 10, "xp_per_practice": 20, "xp_per_daily": 15}
const TODAY: int = 20000

var _old_locale: String = ""


func before_test() -> void:
	_old_locale = TranslationServer.get_locale()
	TranslationServer.set_locale("en")


func after_test() -> void:
	TranslationServer.set_locale(_old_locale)
	ProgressStore.new(SAVE_PATH).delete()


func _ids() -> Array[String]:
	var ids: Array[String] = []
	for entry: Dictionary in TechniqueDetector.from_file().techniques:
		ids.append(entry["id"])
	return ids


func _state() -> ProgressState:
	return ProgressState.new(_ids(), REWARDS, func() -> int: return TODAY)


func _complete(progress: ProgressState, count: int) -> void:
	for id: String in _ids().slice(0, count):
		progress.mark_lesson_completed(id)
		progress.mark_practice_completed(id)


func _library() -> PackLibrary:
	return PackLibrary.from_file(PackLibrary.DEFAULT_PACKS_PATH, PuzzleLibrary.from_directory())


func _puzzle_ids() -> Array[String]:
	var ids: Array[String] = []
	for technique: String in _ids():
		for puzzle: Dictionary in PuzzleLibrary.from_directory().puzzles_for(technique):
			ids.append(puzzle["id"])
	return ids


func _write(data: Dictionary) -> void:
	var file: FileAccess = FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	file.store_string(JSON.stringify(data))
	file.close()


func _load() -> ProgressState:
	return ProgressStore.new(SAVE_PATH).load_progress(_ids(), REWARDS, func() -> int: return TODAY, _puzzle_ids())


func _make_packs(progress: ProgressState) -> PacksScreen:
	var screen: PacksScreen = auto_free((load(PACKS_SCENE) as PackedScene).instantiate())
	screen.setup(progress)
	add_child(screen)
	return screen


## The app's navigation showing the Packs tab.
func _make_navigator(progress: ProgressState) -> MainNavigator:
	var navigator: MainNavigator = auto_free((load(NAVIGATOR_SCENE) as PackedScene).instantiate())
	navigator.setup(progress)
	add_child(navigator)
	return navigator


func _live_child(parent: Node) -> Node:
	for child: Node in parent.get_children():
		if not child.is_queued_for_deletion():
			return child
	return null


func _practice(packs: PacksScreen) -> PracticeScreen:
	return _live_child(packs.get_node("%PlayContent")) as PracticeScreen


func _solve(session: PracticeSession) -> void:
	var p: Dictionary = session.current_puzzle()
	for c: int in BoardState.CELLS:
		if (p["givens"] as String)[c] == ".":
			session.place(c, str(p["solution"])[c].to_int())


## Solves the open pack puzzle and taps Finish, as the player does.
func _solve_and_finish(packs: PacksScreen) -> void:
	var practice: PracticeScreen = _practice(packs)
	_solve(practice.session)
	(practice.get_node("%ActionButton") as Button).pressed.emit()


func _message(packs: PacksScreen) -> String:
	return (packs.get_node("%Message") as Label).text


func _key(code: Key) -> void:
	for pressed: bool in [true, false]:
		var event := InputEventKey.new()
		event.keycode = code
		event.physical_keycode = code
		event.pressed = pressed
		Input.parse_input_event(event)
		await get_tree().process_frame


func _pad(index: JoyButton) -> void:
	for pressed: bool in [true, false]:
		var event := InputEventJoypadButton.new()
		event.button_index = index
		event.pressed = pressed
		Input.parse_input_event(event)
		await get_tree().process_frame


# --- AC 1: pack data ---

func test_packs_file_defines_one_pack_per_technique_and_three_levels() -> void:
	# Arrange
	var ids: Array[String] = _ids()

	# Act
	var library: PackLibrary = _library()

	# Assert
	assert_object(library).is_not_null()
	assert_int(library.packs.size()).is_equal(13)
	for id: String in ids:
		assert_array(library.pack(id)["techniques"]).is_equal([id])
	assert_array(library.pack("beginner")["techniques"]).is_equal(ids.slice(0, 3))
	assert_array(library.pack("intermediate")["techniques"]).is_equal(ids.slice(3, 7))
	assert_array(library.pack("expert")["techniques"]).is_equal(ids.slice(7, 10))


func test_level_pack_puzzles_are_the_union_of_its_techniques() -> void:
	# Arrange
	var puzzles: PuzzleLibrary = PuzzleLibrary.from_directory()
	var expected: Array[Dictionary] = []
	for id: String in _ids().slice(0, 3):
		expected.append_array(puzzles.puzzles_for(id))

	# Act
	var beginner: Array[Dictionary] = _library().puzzles_for("beginner")

	# Assert
	assert_array(beginner).is_equal(expected)
	assert_array(_library().puzzles_for("x_wing")).is_equal(puzzles.puzzles_for("x_wing"))


func test_pack_naming_a_technique_without_puzzles_is_rejected() -> void:
	# Arrange
	var path: String = "user://puzzle_packs_bad.json"
	var file: FileAccess = FileAccess.open(path, FileAccess.WRITE)
	file.store_string(JSON.stringify({"packs": [{"id": "odd", "name": "Odd", "techniques": ["no_such_technique"]}]}))
	file.close()

	# Act
	var library: PackLibrary = PackLibrary.from_file(path, PuzzleLibrary.from_directory())

	# Assert
	assert_object(library).is_null()
	DirAccess.remove_absolute(path)


# --- AC 2: unlock rule ---

func test_technique_pack_unlocks_after_lesson_and_practice() -> void:
	# Arrange
	var progress: ProgressState = _state()
	var library: PackLibrary = _library()
	progress.mark_lesson_completed("naked_single")
	var after_lesson: bool = library.is_unlocked("naked_single", progress)

	# Act
	progress.mark_practice_completed("naked_single")

	# Assert
	assert_bool(after_lesson).is_false()
	assert_bool(library.is_unlocked("naked_single", progress)).is_true()
	assert_bool(library.is_unlocked("hidden_single", progress)).is_false()


func test_level_pack_unlocks_only_when_all_its_techniques_are_completed() -> void:
	# Arrange
	var progress: ProgressState = _state()
	var library: PackLibrary = _library()
	_complete(progress, 2)
	var before: String = library.locked_by("beginner", progress)

	# Act
	_complete(progress, 3)

	# Assert
	assert_str(before).is_equal("naked_pair")
	assert_bool(library.is_unlocked("beginner", progress)).is_true()
	assert_str(library.locked_by("intermediate", progress)).is_equal("hidden_pair")


# --- AC 3: Packs screen list ---

func test_packs_screen_lists_every_pack_with_state_and_solved_count() -> void:
	# Arrange
	var progress: ProgressState = _state()
	_complete(progress, 1)
	var first: String = _library().puzzles_for("naked_single")[0]["id"]
	progress.mark_pack_puzzle_solved(first)

	# Act
	var packs: PacksScreen = _make_packs(progress)

	# Assert
	assert_int(packs.get_node("%Packs").get_child_count()).is_equal(13)
	assert_str(packs.pack_button("naked_single").text).is_equal("Naked Single\nOpen: 1 of 20 solved")
	assert_str(packs.pack_button("beginner").text).is_equal(
			"Beginner\nLocked: 1 of 60 solved\nFinish \"Hidden Single\" first to unlock.")
	assert_bool(packs.pack_button("expert").get_combined_minimum_size().y >= BoardView.MIN_TAP_SIZE).is_true()


func test_pressing_a_locked_pack_shows_the_message_and_stays_on_the_list() -> void:
	# Arrange
	var packs: PacksScreen = _make_packs(_state())

	# Act
	packs.pack_button("intermediate").pressed.emit()

	# Assert
	assert_str(_message(packs)).is_equal("Locked. Finish \"Hidden Pair\" first.")
	assert_bool(packs.is_playing()).is_false()


func test_path_packs_entry_opens_the_packs_screen_and_back_returns() -> void:
	# Arrange
	var navigator: MainNavigator = _make_navigator(_state())
	await get_tree().process_frame
	var tab: NavButton = navigator.nav_bar().button(NavBar.Tab.PACKS)

	# Act
	tab.pressed.emit()
	var page: PacksPage = navigator.packs_page()
	var opened: bool = page.screen().is_visible_in_tree()
	var title: String = page.header().title()
	navigator.handle_back()

	# Assert
	assert_bool(opened).is_true()
	assert_str(title).is_equal("Puzzle packs")
	assert_bool(navigator.path_screen().is_visible_in_tree()).is_true()
	assert_bool(page.visible).is_false()
	assert_bool(tab.get_combined_minimum_size().x >= BoardView.MIN_TAP_SIZE).is_true()
	assert_bool(tab.size.y >= BoardView.MIN_TAP_SIZE).is_true()


# --- AC 4: play ---

func test_opening_a_pack_plays_unsolved_puzzles_first() -> void:
	# Arrange
	var progress: ProgressState = _state()
	_complete(progress, 1)
	var all: Array[Dictionary] = _library().puzzles_for("naked_single")
	progress.mark_pack_puzzle_solved(all[0]["id"])
	var packs: PacksScreen = _make_packs(progress)

	# Act
	packs.pack_button("naked_single").pressed.emit()

	# Assert
	assert_bool(packs.is_playing()).is_true()
	assert_str(_practice(packs).session.current_puzzle()["id"]).is_equal(all[1]["id"])
	assert_str((packs.get_node("%PackTitle") as Label).text).is_equal("Naked Single: 1 of 20 solved")


func test_finish_moves_to_the_next_unsolved_puzzle() -> void:
	# Arrange
	var progress: ProgressState = _state()
	_complete(progress, 1)
	var all: Array[Dictionary] = _library().puzzles_for("naked_single")
	var packs: PacksScreen = _make_packs(progress)
	packs.pack_button("naked_single").pressed.emit()

	# Act
	_solve_and_finish(packs)

	# Assert
	assert_bool(progress.is_pack_puzzle_solved(all[0]["id"])).is_true()
	assert_str(_practice(packs).session.current_puzzle()["id"]).is_equal(all[1]["id"])


func test_out_of_hearts_restarts_the_same_pack_puzzle() -> void:
	# Arrange
	var progress: ProgressState = _state()
	_complete(progress, 1)
	var packs: PacksScreen = _make_packs(progress)
	packs.pack_button("naked_single").pressed.emit()
	var session: PracticeSession = _practice(packs).session
	var puzzle: Dictionary = session.current_puzzle()
	var cell: int = (puzzle["givens"] as String).find(".")
	var wrong: int = (str(puzzle["solution"])[cell].to_int() % 9) + 1

	# Act
	for i: int in session.max_hearts:
		session.place(cell, wrong)

	# Assert
	assert_str(session.current_puzzle()["id"]).is_equal(puzzle["id"])
	assert_int(session.hearts).is_equal(session.max_hearts)
	assert_array(progress.packs_solved).is_empty()


func test_back_while_playing_returns_to_the_pack_list() -> void:
	# Arrange
	var progress: ProgressState = _state()
	_complete(progress, 1)
	var navigator: MainNavigator = _make_navigator(progress)
	await get_tree().process_frame
	navigator.show_tab(NavBar.Tab.PACKS)
	var packs: PacksScreen = navigator.packs_page().screen()
	packs.pack_button("naked_single").pressed.emit()

	# Act
	navigator.packs_page().header().back_button().pressed.emit()

	# Assert
	assert_bool(packs.is_playing()).is_false()
	assert_bool(packs.is_visible_in_tree()).is_true()
	assert_int(navigator.current_tab()).is_equal(NavBar.Tab.PACKS)


# --- AC 5: save ---

func test_solved_pack_puzzle_is_saved_in_version_two_and_loads_back() -> void:
	# Arrange
	var progress: ProgressState = _state()
	var id: String = _puzzle_ids()[0]
	progress.mark_pack_puzzle_solved(id)

	# Act
	ProgressStore.new(SAVE_PATH).save(progress)
	var raw: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(SAVE_PATH))

	# Assert
	assert_float(raw["version"]).is_equal(2.0)
	assert_array(raw["packs_solved"]).is_equal([id])
	assert_array(_load().packs_solved).is_equal([id])


func test_load_drops_unknown_and_repeated_pack_puzzle_ids() -> void:
	# Arrange
	var id: String = _puzzle_ids()[0]
	_write({"version": 2, "lessons_completed": [], "practices_completed": [], "xp": 5, "streak": 0, "last_played_day": -1, "packs_solved": [id, "gone-001", id]})

	# Act
	var loaded: ProgressState = _load()

	# Assert
	assert_array(loaded.packs_solved).is_equal([id])
	assert_int(loaded.xp).is_equal(5)


func test_load_without_a_known_id_set_keeps_packs_solved() -> void:
	# Arrange: regression - an unknown id set (puzzle library failed to load, or a
	# caller that passes none) must not wipe the saved packs progress
	var id: String = _puzzle_ids()[0]
	_write({"version": 2, "lessons_completed": [], "practices_completed": [], "xp": 5, "streak": 0, "last_played_day": -1, "packs_solved": [id, "gone-001"]})

	# Act
	var loaded: ProgressState = ProgressStore.new(SAVE_PATH).load_progress(_ids(), REWARDS, func() -> int: return TODAY)

	# Assert
	assert_array(loaded.packs_solved).is_equal([id, "gone-001"])


func test_load_version_one_file_means_no_pack_puzzles_solved() -> void:
	# Arrange
	_write({"version": 1, "lessons_completed": ["naked_single"], "practices_completed": [], "xp": 10, "streak": 1, "last_played_day": TODAY})

	# Act
	var loaded: ProgressState = _load()

	# Assert
	assert_int(loaded.xp).is_equal(10)
	assert_array(loaded.packs_solved).is_empty()


func test_load_packs_solved_that_is_not_a_list_rejects_the_file() -> void:
	# Arrange
	_write({"version": 2, "lessons_completed": [], "practices_completed": [], "xp": 30, "streak": 0, "last_played_day": -1, "packs_solved": "all"})

	# Act
	var loaded: ProgressState = _load()

	# Assert
	assert_int(loaded.xp).is_equal(0)


# --- AC 6: completion and replay ---

func test_finishing_the_last_unsolved_puzzle_shows_completion_message() -> void:
	# Arrange
	var progress: ProgressState = _state()
	_complete(progress, 1)
	var all: Array[Dictionary] = _library().puzzles_for("naked_single")
	for puzzle: Dictionary in all.slice(0, all.size() - 1):
		progress.mark_pack_puzzle_solved(puzzle["id"])
	var packs: PacksScreen = _make_packs(progress)
	packs.pack_button("naked_single").pressed.emit()

	# Act
	_solve_and_finish(packs)

	# Assert
	assert_bool(packs.is_playing()).is_false()
	assert_str(_message(packs)).is_equal("Pack complete! You solved all 20 puzzles.")
	assert_str(packs.pack_button("naked_single").text).is_equal("Naked Single\nComplete: 20 of 20 solved")


func test_a_solved_pack_can_be_replayed_from_its_first_puzzle() -> void:
	# Arrange
	var progress: ProgressState = _state()
	_complete(progress, 1)
	var all: Array[Dictionary] = _library().puzzles_for("naked_single")
	for puzzle: Dictionary in all:
		progress.mark_pack_puzzle_solved(puzzle["id"])
	var packs: PacksScreen = _make_packs(progress)

	# Act
	packs.pack_button("naked_single").pressed.emit()
	_solve_and_finish(packs)

	# Assert
	assert_bool(packs.is_playing()).is_true()
	assert_str(_practice(packs).session.current_puzzle()["id"]).is_equal(all[1]["id"])
	assert_int(progress.packs_solved.size()).is_equal(all.size())


# --- AC 7: no XP, no streak ---

func test_solving_pack_puzzles_awards_no_xp_and_keeps_the_streak() -> void:
	# Arrange
	var progress: ProgressState = _state()
	_complete(progress, 1)
	var before_xp: int = progress.xp
	var before_streak: int = progress.streak
	var before_day: int = progress.last_played_day
	var packs: PacksScreen = _make_packs(progress)
	packs.pack_button("naked_single").pressed.emit()

	# Act
	_solve_and_finish(packs)

	# Assert
	assert_int(progress.packs_solved.size()).is_equal(1)
	assert_int(progress.xp).is_equal(before_xp)
	assert_int(progress.streak).is_equal(before_streak)
	assert_int(progress.last_played_day).is_equal(before_day)


func test_marking_the_same_pack_puzzle_twice_changes_nothing() -> void:
	# Arrange
	var progress: ProgressState = _state()
	var id: String = _puzzle_ids()[0]
	progress.mark_pack_puzzle_solved(id)
	var changes: Array[int] = [0]
	progress.progress_changed.connect(func() -> void: changes[0] += 1)

	# Act
	var added: bool = progress.mark_pack_puzzle_solved(id)

	# Assert
	assert_bool(added).is_false()
	assert_int(changes[0]).is_equal(0)


# --- AC 8 (logic part): keyboard and gamepad ---

func test_keyboard_enter_on_an_unlocked_pack_opens_it() -> void:
	# Arrange
	var progress: ProgressState = _state()
	_complete(progress, 1)
	var packs: PacksScreen = _make_packs(progress)
	await get_tree().process_frame
	packs.pack_button("naked_single").grab_focus()

	# Act
	await _key(KEY_ENTER)

	# Assert
	assert_bool(packs.is_playing()).is_true()
	assert_object(_practice(packs)).is_not_null()


func test_gamepad_a_on_an_unlocked_pack_opens_it() -> void:
	# Arrange
	var progress: ProgressState = _state()
	_complete(progress, 1)
	var packs: PacksScreen = _make_packs(progress)
	await get_tree().process_frame
	packs.pack_button("naked_single").grab_focus()

	# Act
	await _pad(JOY_BUTTON_A)

	# Assert
	assert_bool(packs.is_playing()).is_true()


func test_keyboard_enter_on_path_packs_entry_opens_the_packs_screen() -> void:
	# Arrange
	var navigator: MainNavigator = _make_navigator(_state())
	await get_tree().process_frame
	await get_tree().process_frame
	navigator.nav_bar().button(NavBar.Tab.PACKS).grab_focus()

	# Act
	await _key(KEY_ENTER)

	# Assert
	assert_int(navigator.current_tab()).is_equal(NavBar.Tab.PACKS)
	assert_bool(navigator.packs_page().screen().is_visible_in_tree()).is_true()
