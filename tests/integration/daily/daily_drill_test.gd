extends GdUnitTestSuite
## Integration tests for the daily drill (story 048): which techniques it draws from,
## the same drill for the same day, the once-a-day XP with no streak, saving, and the
## second card on the Daily tab. Reads the real ladder and drill files; the day is always
## injected (no system clock, no random seed).

const NAVIGATOR_SCENE: String = "res://src/ui/navigation/main_navigator.tscn"
const SAVE_PATH: String = "user://daily_drill_test.json"
const REWARDS: Dictionary = {"xp_per_lesson": 10, "xp_per_practice": 20, "xp_per_daily": 15,
		"xp_per_daily_drill": 10}
const TODAY: int = 20000
const MIN_LEVEL: int = 5
## Fewest daily drills each eligible technique must have (a technique comes round every 6 days, so 50 is about 300 days).
const MIN_DRILLS_PER_TECHNIQUE: int = 50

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


func _state(day: Array[int]) -> ProgressState:
	return ProgressState.new(_ids(), REWARDS, func() -> int: return day[0])


func _level_of(technique_id: String) -> int:
	for entry: Dictionary in TechniqueDetector.from_file().techniques:
		if entry["id"] == technique_id:
			return int(entry["level"])
	return 0


func _make_screen(progress: ProgressState) -> MainNavigator:
	var navigator: MainNavigator = auto_free((load(NAVIGATOR_SCENE) as PackedScene).instantiate())
	navigator.setup(progress)
	add_child(navigator)
	navigator.show_tab(NavBar.Tab.DAILY)
	return navigator


func _drill_screen(navigator: MainNavigator) -> DrillScreen:
	for child: Node in (navigator.flow_host().get_node("%Content") as Control).get_children():
		if not child.is_queued_for_deletion():
			return child as DrillScreen
	return null


# Plays the open drill to the end through the session: pick the pattern, remove what it rules out.
func _solve(drills: DrillScreen) -> void:
	var s: DrillSession = drills.session
	var instance: Dictionary = TechniqueDetector.from_file().find_all(s.technique_id, s.board)[0]
	for cell: Variant in instance["cells"]:
		s.toggle_cell(int(cell))
	s.confirm_selection()
	for e: Dictionary in s.remaining_eliminations():
		s.eliminate(int(e["cell"]), int(e["digit"]))


func test_every_day_draws_from_the_intermediate_and_advanced_techniques_only() -> void:
	# Arrange
	var day: Array[int] = [TODAY]
	var progress: ProgressState = _state(day)
	var levels: Dictionary = {}

	# Act
	for offset: int in 40:
		day[0] = TODAY + offset
		var daily: DailyDrill = DailyDrill.create(progress)
		levels[_level_of(daily.technique_id)] = true

	# Assert: nothing below the minimum level, and each eligible technique comes up
	for level: Variant in levels:
		assert_int(int(level)).is_greater_equal(MIN_LEVEL)
	assert_int(levels.size()).is_equal(TechniqueDetector.from_file().techniques.size() - MIN_LEVEL + 1)


func test_same_day_gives_the_same_drill_and_a_player_with_nothing_unlocked_gets_one() -> void:
	# Arrange: a fresh player, no lesson done
	var day: Array[int] = [TODAY]

	# Act
	var first: DailyDrill = DailyDrill.create(_state(day))
	var second: DailyDrill = DailyDrill.create(_state(day))

	# Assert
	assert_object(first).is_not_null()
	assert_str(second.technique_id).is_equal(first.technique_id)
	assert_str(second.drill["id"]).is_equal(first.drill["id"])


func test_consecutive_days_use_different_techniques() -> void:
	# Arrange
	var day: Array[int] = [TODAY]
	var progress: ProgressState = _state(day)
	var first: DailyDrill = DailyDrill.create(progress)

	# Act
	day[0] = TODAY + 1
	var next: DailyDrill = DailyDrill.create(progress)

	# Assert
	assert_str(next.technique_id).is_not_equal(first.technique_id)


func test_a_technique_does_not_repeat_its_drill_when_it_comes_round_again() -> void:
	# Arrange
	var day: Array[int] = [TODAY]
	var progress: ProgressState = _state(day)
	var count: int = TechniqueDetector.from_file().techniques.size() - MIN_LEVEL + 1
	var first: DailyDrill = DailyDrill.create(progress)

	# Act: the same technique, one round later
	day[0] = TODAY + count
	var later: DailyDrill = DailyDrill.create(progress)

	# Assert
	assert_str(later.technique_id).is_equal(first.technique_id)
	assert_str(later.drill["id"]).is_not_equal(first.drill["id"])


func test_daily_drills_never_reuse_a_lesson_drill_or_its_puzzle() -> void:
	# Arrange
	var detector: TechniqueDetector = TechniqueDetector.from_file()
	var lesson_puzzles: PuzzleLibrary = PuzzleLibrary.from_directory()
	var daily_puzzles: PuzzleLibrary = PuzzleLibrary.from_directory(DailyDrill.DEFAULT_DRILLS_DIR + "source_puzzles/")
	var shared: Array[String] = []

	# Act
	for entry: Dictionary in DailyDrill.eligible_techniques(detector, MIN_LEVEL):
		var technique: String = entry["id"]
		var lesson_boards: Dictionary = {}
		for drill: Dictionary in DrillSession.load_drills(technique):
			lesson_boards[drill["values"]] = true
		var lesson_givens: Dictionary = {}
		for puzzle: Dictionary in lesson_puzzles.puzzles_for(technique):
			lesson_givens[puzzle["givens"]] = true
		for drill: Dictionary in DrillSession.load_drills(technique, DailyDrill.DEFAULT_DRILLS_DIR):
			if lesson_boards.has(drill["values"]):
				shared.append(drill["id"])
		for puzzle: Dictionary in daily_puzzles.puzzles_for(technique):
			if lesson_givens.has(puzzle["givens"]):
				shared.append(puzzle["id"])

	# Assert
	assert_array(shared).is_empty()


func test_every_eligible_technique_has_enough_daily_drills_with_distinct_ids() -> void:
	# Arrange
	var detector: TechniqueDetector = TechniqueDetector.from_file()
	var short: Array[String] = []

	# Act
	for entry: Dictionary in DailyDrill.eligible_techniques(detector, MIN_LEVEL):
		var drills: Array[Dictionary] = DrillSession.load_drills(entry["id"], DailyDrill.DEFAULT_DRILLS_DIR)
		var ids: Dictionary = {}
		for drill: Dictionary in drills:
			ids[drill["id"]] = true
		if ids.size() < MIN_DRILLS_PER_TECHNIQUE or ids.size() != drills.size():
			short.append(entry["id"])

	# Assert
	assert_array(short).is_empty()


func test_missing_settings_file_gives_no_drill() -> void:
	# Arrange
	var day: Array[int] = [TODAY]

	# Act
	var daily: DailyDrill = DailyDrill.create(_state(day), null, "res://no_such_settings.json")

	# Assert
	assert_object(daily).is_null()


func test_first_completion_awards_xp_and_no_streak() -> void:
	# Arrange
	var day: Array[int] = [TODAY]
	var progress: ProgressState = _state(day)

	# Act
	var rewarded: bool = DailyDrill.create(progress).complete()

	# Assert
	assert_bool(rewarded).is_true()
	assert_int(progress.xp).is_equal(REWARDS["xp_per_daily_drill"])
	assert_int(progress.streak).is_equal(0)
	assert_int(progress.last_played_day).is_equal(-1)
	assert_bool(progress.is_daily_drill_done()).is_true()
	assert_bool(progress.is_daily_done()).is_false()


func test_second_completion_the_same_day_gives_nothing() -> void:
	# Arrange
	var day: Array[int] = [TODAY]
	var progress: ProgressState = _state(day)
	DailyDrill.create(progress).complete()

	# Act
	var again: bool = DailyDrill.create(progress).complete()

	# Assert
	assert_bool(again).is_false()
	assert_int(progress.xp).is_equal(REWARDS["xp_per_daily_drill"])


func test_drill_opened_before_midnight_counts_for_the_day_it_was_opened() -> void:
	# Arrange
	var day: Array[int] = [TODAY]
	var progress: ProgressState = _state(day)
	var opened: DailyDrill = DailyDrill.create(progress)

	# Act: done after midnight
	day[0] = TODAY + 1
	opened.complete()

	# Assert
	assert_int(progress.daily_drill_completed_day).is_equal(TODAY)
	assert_bool(progress.is_daily_drill_done()).is_false()


func test_daily_drill_day_survives_save_and_load() -> void:
	# Arrange
	var day: Array[int] = [TODAY]
	var progress: ProgressState = _state(day)
	DailyDrill.create(progress).complete()
	var store := ProgressStore.new(SAVE_PATH)

	# Act
	store.save(progress)
	var loaded: ProgressState = store.load_progress(_ids(), REWARDS, func() -> int: return TODAY)

	# Assert
	assert_int(loaded.daily_drill_completed_day).is_equal(TODAY)


func test_save_without_the_drill_field_loads_as_not_done() -> void:
	# Arrange: a save made before story 048
	var file: FileAccess = FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	file.store_string(JSON.stringify({"version": 2, "lessons_completed": [], "practices_completed": [],
			"xp": 5, "streak": 0, "last_played_day": -1, "daily_completed_day": -1}))
	file.close()

	# Act
	var loaded: ProgressState = ProgressStore.new(SAVE_PATH).load_progress(_ids(), REWARDS,
			func() -> int: return TODAY)

	# Assert
	assert_int(loaded.xp).is_equal(5)
	assert_int(loaded.daily_drill_completed_day).is_equal(-1)


func test_daily_tab_shows_two_cards_and_the_drill_button_opens_one_drill() -> void:
	# Arrange
	var day: Array[int] = [TODAY]
	var navigator: MainNavigator = _make_screen(_state(day))
	await get_tree().process_frame

	# Act
	navigator.daily_screen().drill_button().pressed.emit()
	await get_tree().process_frame

	# Assert
	assert_str(navigator.daily_screen().drill_status_text()).is_equal("Available: 10 XP")
	assert_bool(navigator.is_in_flow()).is_true()
	var drills: DrillScreen = _drill_screen(navigator)
	assert_object(drills).is_not_null()
	assert_int(drills.session.drill_count()).is_equal(1)
	assert_bool(drills.session.is_move_only).is_false()


func test_finishing_the_drill_rewards_it_and_returns_to_the_daily_tab() -> void:
	# Arrange
	var day: Array[int] = [TODAY]
	var progress: ProgressState = _state(day)
	var navigator: MainNavigator = _make_screen(progress)
	await get_tree().process_frame
	navigator.daily_screen().drill_button().pressed.emit()
	await get_tree().process_frame
	var drills: DrillScreen = _drill_screen(navigator)

	# Act
	_solve(drills)
	(drills.get_node("%ActionButton") as Button).pressed.emit()
	await get_tree().process_frame

	# Assert
	assert_int(progress.xp).is_equal(REWARDS["xp_per_daily_drill"])
	assert_bool(navigator.is_in_flow()).is_false()
	assert_str(navigator.daily_screen().drill_status_text()).is_equal("Done today. You earned 10 XP.")
	assert_str(navigator.daily_screen().status_text()).is_equal("Available: 15 XP")


func test_leaving_the_drill_with_back_gives_no_reward() -> void:
	# Arrange
	var day: Array[int] = [TODAY]
	var progress: ProgressState = _state(day)
	var navigator: MainNavigator = _make_screen(progress)
	await get_tree().process_frame
	navigator.daily_screen().drill_button().pressed.emit()
	await get_tree().process_frame

	# Act
	navigator.handle_back()
	await get_tree().process_frame

	# Assert
	assert_int(progress.xp).is_equal(0)
	assert_bool(progress.is_daily_drill_done()).is_false()
