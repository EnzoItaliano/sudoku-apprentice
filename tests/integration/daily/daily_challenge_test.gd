extends GdUnitTestSuite
## Integration tests for the daily challenge (story 024): DailyChallenge picking, the
## once-a-day reward and streak in ProgressState, save version 2 in ProgressStore, the
## one-puzzle practice screen and the Daily tab. Reads the real puzzle pool and
## technique ladder; the day is always injected (no system clock, no random seed).

const NAVIGATOR_SCENE: String = "res://src/ui/navigation/main_navigator.tscn"
const PRACTICE_SCENE: String = "res://src/ui/practice/practice_screen.tscn"
const SAVE_PATH: String = "user://daily_challenge_test.json"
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


func _state(day: Array[int], rewards: Dictionary = REWARDS) -> ProgressState:
	return ProgressState.new(_ids(), rewards, func() -> int: return day[0])


func _challenge(progress: ProgressState) -> DailyChallenge:
	return DailyChallenge.create(PuzzleLibrary.from_directory(), progress)


func _write(data: Dictionary) -> void:
	var file: FileAccess = FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	file.store_string(JSON.stringify(data))
	file.close()


func _load() -> ProgressState:
	return ProgressStore.new(SAVE_PATH).load_progress(_ids(), REWARDS, func() -> int: return TODAY)


## The app's navigation showing the Daily tab.
func _make_screen(progress: ProgressState) -> MainNavigator:
	var navigator: MainNavigator = auto_free((load(NAVIGATOR_SCENE) as PackedScene).instantiate())
	navigator.setup(progress)
	add_child(navigator)
	navigator.show_tab(NavBar.Tab.DAILY)
	return navigator


func _start(navigator: MainNavigator) -> Button:
	return navigator.daily_screen().start_button()


func _practice(navigator: MainNavigator) -> PracticeScreen:
	for child: Node in (navigator.flow_host().get_node("%Content") as Control).get_children():
		if not child.is_queued_for_deletion():
			return child as PracticeScreen
	return null


func _solve(session: PracticeSession) -> void:
	var p: Dictionary = session.current_puzzle()
	for c: int in BoardState.CELLS:
		if (p["givens"] as String)[c] == ".":
			session.place(c, str(p["solution"])[c].to_int())


## Solves the open daily puzzle and taps Finish, as the player does.
func _solve_and_finish(screen: MainNavigator) -> void:
	var practice: PracticeScreen = _practice(screen)
	_solve(practice.session)
	(practice.get_node("%ActionButton") as Button).pressed.emit()


func _lose_all_hearts(session: PracticeSession) -> void:
	var p: Dictionary = session.current_puzzle()
	var cell: int = (p["givens"] as String).find(".")
	var wrong: int = (str(p["solution"])[cell].to_int() % 9) + 1
	for i: int in session.max_hearts:
		session.place(cell, wrong)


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


# --- AC 1: picking ---

func test_same_day_and_level_give_same_puzzle() -> void:
	# Arrange
	var day: Array[int] = [TODAY]

	# Act
	var first: DailyChallenge = _challenge(_state(day))
	var second: DailyChallenge = _challenge(_state(day))

	# Assert
	assert_str(first.puzzle["id"]).is_equal(second.puzzle["id"])
	assert_int(first.day).is_equal(TODAY)


func test_consecutive_days_give_different_puzzles() -> void:
	# Arrange
	var size: int = PuzzleLibrary.from_directory().puzzles_for("naked_single").size()
	var repeats: Array[String] = []

	# Act
	for level: int in range(1, 11):
		for d: int in range(TODAY, TODAY + 3 * size):
			if DailyChallenge.pick_index(d, level, size) == DailyChallenge.pick_index(d + 1, level, size):
				repeats.append("level %d day %d" % [level, d])

	# Assert
	assert_array(repeats).is_empty()


func test_no_puzzle_repeats_until_pool_is_used_up() -> void:
	# Arrange
	var size: int = PuzzleLibrary.from_directory().puzzles_for("x_wing").size()
	var failures: Array[int] = []

	# Act: every window of pool-size consecutive days holds every puzzle once
	for start: int in range(TODAY, TODAY + 2 * size):
		var seen: Dictionary = {}
		for d: int in range(start, start + size):
			seen[DailyChallenge.pick_index(d, 7, size)] = true
		if seen.size() != size:
			failures.append(start)

	# Assert
	assert_array(failures).is_empty()


func test_create_on_consecutive_days_gives_different_puzzles() -> void:
	# Arrange
	var day: Array[int] = [TODAY]
	var progress: ProgressState = _state(day)
	var today_id: String = _challenge(progress).puzzle["id"]

	# Act
	day[0] = TODAY + 1
	var tomorrow_id: String = _challenge(progress).puzzle["id"]

	# Assert
	assert_str(tomorrow_id).is_not_equal(today_id)


@warning_ignore("unused_parameter")
func test_pick_index_matches_golden_values(on_day: int, level: int, size: int, expected: int, test_parameters := [
	[0, 1, 20, 5], [20397, 1, 20, 7], [20397, 10, 20, 8], [12345, 7, 20, 3], [5, 3, 7, 0],
]) -> void:
	# Arrange / Act: values recorded from the story 024 implementation; a change to the
	# hash or the order rule would reshuffle every player's daily puzzles
	var index: int = DailyChallenge.pick_index(on_day, level, size)

	# Assert
	assert_int(index).is_equal(expected)


# --- AC 2: level ---

func test_first_technique_only_gives_puzzle_needing_only_it() -> void:
	# Arrange
	var progress: ProgressState = _state([TODAY])

	# Act
	var challenge: DailyChallenge = _challenge(progress)
	var result: Dictionary = TechniqueDetector.from_file().solve_with(
			BoardState.from_string(challenge.puzzle["givens"]), 1)

	# Assert
	assert_str(challenge.technique_id).is_equal("naked_single")
	assert_str(challenge.puzzle["technique"]).is_equal("naked_single")
	assert_bool(result["solved"]).is_true()


func test_everything_unlocked_gives_hardest_technique_puzzle() -> void:
	# Arrange
	var progress: ProgressState = _state([TODAY])
	progress.unlock_all = true
	var ids: Array[String] = _ids()

	# Act
	var challenge: DailyChallenge = _challenge(progress)
	var result: Dictionary = TechniqueDetector.from_file().solve_with(
			BoardState.from_string(challenge.puzzle["givens"]), ids.size())

	# Assert
	assert_str(challenge.technique_id).is_equal(ids[-1])
	assert_bool(result["solved"]).is_true()
	assert_str(result["hardest_technique"]).is_equal(ids[-1])


func test_level_follows_the_hardest_unlocked_technique() -> void:
	# Arrange
	var progress: ProgressState = _state([TODAY])
	var ids: Array[String] = _ids()
	progress.mark_lesson_completed(ids[0])
	progress.mark_practice_completed(ids[0])

	# Act
	var challenge: DailyChallenge = _challenge(progress)

	# Assert
	assert_str(challenge.technique_id).is_equal(ids[1])


# --- AC 3: save version 2 ---

func test_save_writes_version_two_with_daily_day() -> void:
	# Arrange
	var progress: ProgressState = _state([TODAY])
	progress.mark_daily_completed(TODAY)

	# Act
	ProgressStore.new(SAVE_PATH).save(progress)
	var raw: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(SAVE_PATH))

	# Assert
	assert_float(raw["version"]).is_equal(2.0)
	assert_float(raw["daily_completed_day"]).is_equal(float(TODAY))
	assert_int(_load().daily_completed_day).is_equal(TODAY)


func test_load_version_one_file_means_daily_not_done() -> void:
	# Arrange
	_write({"version": 1, "lessons_completed": ["naked_single"], "practices_completed": [], "xp": 10, "streak": 1, "last_played_day": TODAY})

	# Act
	var loaded: ProgressState = _load()

	# Assert
	assert_int(loaded.xp).is_equal(10)
	assert_int(loaded.daily_completed_day).is_equal(-1)
	assert_bool(loaded.is_daily_done_on(TODAY)).is_false()


func test_load_future_daily_day_is_treated_as_absent() -> void:
	# Arrange
	_write({"version": 2, "lessons_completed": [], "practices_completed": [], "xp": 25, "streak": 1, "last_played_day": TODAY, "daily_completed_day": TODAY + 2})

	# Act
	var loaded: ProgressState = _load()

	# Assert: same bound as last_played_day (at most tomorrow); the rest of the save is kept
	assert_int(loaded.daily_completed_day).is_equal(-1)
	assert_int(loaded.xp).is_equal(25)


func test_load_daily_day_tomorrow_is_kept_like_last_played_day() -> void:
	# Arrange
	_write({"version": 2, "lessons_completed": [], "practices_completed": [], "xp": 0, "streak": 0, "last_played_day": -1, "daily_completed_day": TODAY + 1})

	# Act
	var loaded: ProgressState = _load()

	# Assert
	assert_int(loaded.daily_completed_day).is_equal(TODAY + 1)


func test_load_non_whole_daily_day_rejects_the_file() -> void:
	# Arrange
	_write({"version": 2, "lessons_completed": [], "practices_completed": [], "xp": 30, "streak": 0, "last_played_day": -1, "daily_completed_day": "today"})

	# Act
	var loaded: ProgressState = _load()

	# Assert
	assert_int(loaded.xp).is_equal(0)


# --- AC 4: reward and streak ---

func test_first_daily_solve_awards_xp_per_daily_and_starts_streak() -> void:
	# Arrange
	var progress: ProgressState = _state([TODAY])
	var challenge: DailyChallenge = _challenge(progress)

	# Act
	var rewarded: bool = challenge.complete()

	# Assert
	assert_bool(rewarded).is_true()
	assert_int(progress.xp).is_equal(REWARDS["xp_per_daily"])
	assert_int(progress.streak).is_equal(1)
	assert_int(progress.last_played_day).is_equal(TODAY)
	assert_bool(progress.is_daily_done()).is_true()


func test_daily_the_day_after_a_lesson_extends_streak() -> void:
	# Arrange
	var day: Array[int] = [TODAY]
	var progress: ProgressState = _state(day)
	progress.mark_lesson_completed("naked_single")
	day[0] = TODAY + 1

	# Act
	_challenge(progress).complete()

	# Assert
	assert_int(progress.streak).is_equal(2)
	assert_int(progress.xp).is_equal(REWARDS["xp_per_lesson"] + REWARDS["xp_per_daily"])


func test_daily_on_same_day_as_lesson_keeps_streak() -> void:
	# Arrange
	var progress: ProgressState = _state([TODAY])
	progress.mark_lesson_completed("naked_single")

	# Act
	_challenge(progress).complete()

	# Assert
	assert_int(progress.streak).is_equal(1)


func test_missing_xp_per_daily_awards_zero() -> void:
	# Arrange
	var progress: ProgressState = _state([TODAY], {"xp_per_lesson": 10})

	# Act
	var rewarded: bool = _challenge(progress).complete()

	# Assert
	assert_bool(rewarded).is_true()
	assert_int(progress.xp).is_equal(0)
	assert_int(progress.streak).is_equal(1)


func test_rewards_file_defines_xp_per_daily() -> void:
	# Arrange / Act
	var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://src/data/progress_rewards.json"))

	# Assert
	assert_bool(data.has("xp_per_daily")).is_true()
	assert_bool(float(data["xp_per_daily"]) >= 0.0).is_true()


# --- AC 5: hearts ---

func test_out_of_hearts_restarts_same_puzzle_with_full_hearts() -> void:
	# Arrange
	var practice: PracticeScreen = auto_free((load(PRACTICE_SCENE) as PackedScene).instantiate())
	add_child(practice)
	var challenge: DailyChallenge = _challenge(_state([TODAY]))
	practice.start_single(challenge.puzzle)
	var session: PracticeSession = practice.session

	# Act
	_lose_all_hearts(session)

	# Assert
	assert_int(session.puzzle_count()).is_equal(1)
	assert_str(session.current_puzzle()["id"]).is_equal(challenge.puzzle["id"])
	assert_int(session.hearts).is_equal(session.max_hearts)
	assert_int(session.max_hearts).is_equal(int(PracticeSession.load_settings()["hearts"]))


func test_out_of_hearts_in_daily_flow_changes_no_progress() -> void:
	# Arrange
	var progress: ProgressState = _state([TODAY])
	var screen: MainNavigator = _make_screen(progress)
	await get_tree().process_frame
	_start(screen).pressed.emit()
	var before: Dictionary = progress.to_dict()

	# Act
	_lose_all_hearts(_practice(screen).session)

	# Assert
	assert_dict(progress.to_dict()).is_equal(before)
	assert_bool(screen.flow_host().visible).is_true()


# --- AC 6: replay ---

func test_same_day_replay_awards_nothing_and_keeps_streak() -> void:
	# Arrange
	var progress: ProgressState = _state([TODAY])
	_challenge(progress).complete()
	var changes: Array[int] = [0]
	progress.progress_changed.connect(func() -> void: changes[0] += 1)

	# Act
	var rewarded: bool = _challenge(progress).complete()

	# Assert
	assert_bool(rewarded).is_false()
	assert_int(progress.xp).is_equal(REWARDS["xp_per_daily"])
	assert_int(progress.streak).is_equal(1)
	assert_int(changes[0]).is_equal(0)


func test_path_daily_solved_twice_same_day_rewards_once() -> void:
	# Arrange
	var progress: ProgressState = _state([TODAY])
	var screen: MainNavigator = _make_screen(progress)
	await get_tree().process_frame
	_start(screen).pressed.emit()
	_solve_and_finish(screen)
	await get_tree().process_frame

	# Act
	_start(screen).pressed.emit()
	_solve_and_finish(screen)
	await get_tree().process_frame

	# Assert
	assert_int(progress.xp).is_equal(REWARDS["xp_per_daily"])
	assert_int(progress.streak).is_equal(1)
	assert_bool(screen.daily_screen().is_visible_in_tree()).is_true()
	assert_bool(screen.flow_host().visible).is_false()


# --- AC 7: midnight and clock changes ---

func test_challenge_opened_before_midnight_counts_for_opened_day() -> void:
	# Arrange
	var day: Array[int] = [TODAY]
	var progress: ProgressState = _state(day)
	var challenge: DailyChallenge = _challenge(progress)

	# Act: solved after midnight
	day[0] = TODAY + 1
	challenge.complete()

	# Assert
	assert_int(progress.daily_completed_day).is_equal(TODAY)
	assert_int(progress.last_played_day).is_equal(TODAY)
	assert_bool(progress.is_daily_done_on(TODAY + 1)).is_false()


func test_new_day_challenge_after_midnight_solve_is_still_rewarded() -> void:
	# Arrange
	var day: Array[int] = [TODAY]
	var progress: ProgressState = _state(day)
	var opened: DailyChallenge = _challenge(progress)
	day[0] = TODAY + 1
	opened.complete()

	# Act
	_challenge(progress).complete()

	# Assert
	assert_int(progress.xp).is_equal(2 * int(REWARDS["xp_per_daily"]))
	assert_int(progress.streak).is_equal(2)


func test_clock_moving_backwards_changes_nothing() -> void:
	# Arrange
	var day: Array[int] = [TODAY]
	var progress: ProgressState = _state(day)
	_challenge(progress).complete()
	var before: Dictionary = progress.to_dict()

	# Act
	day[0] = TODAY - 1
	var rewarded: bool = _challenge(progress).complete()

	# Assert
	assert_bool(rewarded).is_false()
	assert_dict(progress.to_dict()).is_equal(before)


func test_daily_on_day_before_last_played_day_changes_nothing() -> void:
	# Arrange: a lesson on TODAY, then the clock is set back a day
	var day: Array[int] = [TODAY]
	var progress: ProgressState = _state(day)
	progress.mark_lesson_completed("naked_single")
	day[0] = TODAY - 1
	var before: Dictionary = progress.to_dict()

	# Act
	var rewarded: bool = _challenge(progress).complete()

	# Assert
	assert_bool(rewarded).is_false()
	assert_dict(progress.to_dict()).is_equal(before)


# --- AC 8 (logic part): path entry states and input ---

func test_path_entry_shows_available_then_done_today() -> void:
	# Arrange
	var progress: ProgressState = _state([TODAY])
	var screen: MainNavigator = _make_screen(progress)
	await get_tree().process_frame
	var daily: DailyScreen = screen.daily_screen()
	var available: String = daily.status_text()
	var available_button: String = _start(screen).text

	# Act
	progress.mark_daily_completed(TODAY)

	# Assert
	assert_str((daily.get_node("%Header") as PageHeader).title()).is_equal("Daily challenge")
	assert_str(available).is_equal("Available: 15 XP")
	assert_str(available_button).is_equal("Start")
	assert_str(daily.status_text()).is_equal("Done today. You earned 15 XP.")
	assert_str(_start(screen).text).is_equal("Play again")
	assert_bool(_start(screen).get_combined_minimum_size().y >= BoardView.MIN_TAP_SIZE).is_true()


func test_keyboard_enter_on_daily_entry_opens_challenge() -> void:
	# Arrange
	var screen: MainNavigator = _make_screen(_state([TODAY]))
	await get_tree().process_frame
	_start(screen).grab_focus()

	# Act
	await _key(KEY_ENTER)

	# Assert
	assert_bool(screen.flow_host().visible).is_true()
	assert_object(_practice(screen)).is_not_null()


func test_gamepad_a_on_daily_entry_opens_challenge() -> void:
	# Arrange
	var screen: MainNavigator = _make_screen(_state([TODAY]))
	await get_tree().process_frame
	_start(screen).grab_focus()

	# Act
	await _pad(JOY_BUTTON_A)

	# Assert
	assert_bool(screen.flow_host().visible).is_true()
