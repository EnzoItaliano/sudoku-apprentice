extends GdUnitTestSuite
## Integration tests for ProgressStore: real user:// file I/O on a throwaway save file.
## Never touches the real user://progress.json. Every test creates its own file
## content and after_test deletes the file and its temp sibling.

const SAVE_PATH: String = "user://progress_store_test.json"
const IDS: Array[String] = ["naked_single", "hidden_single", "naked_pair"]
const REWARDS: Dictionary = {"xp_per_lesson": 10, "xp_per_practice": 20}
const TODAY: int = 100


func after_test() -> void:
	ProgressStore.new(SAVE_PATH).delete()
	if FileAccess.file_exists(SAVE_PATH + ".tmp"):
		DirAccess.remove_absolute(SAVE_PATH + ".tmp")


func _clock() -> Callable:
	return func() -> int: return TODAY


func _new_state() -> ProgressState:
	return ProgressState.new(IDS, REWARDS, _clock())


func _write(text: String) -> void:
	var file: FileAccess = FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	file.store_string(text)
	file.close()


func _good(over: Dictionary) -> String:
	var data: Dictionary = {"version": 1, "lessons_completed": [], "practices_completed": [], "xp": 0, "streak": 0, "last_played_day": -1}
	data.merge(over, true)
	return JSON.stringify(data)


func _load() -> ProgressState:
	return ProgressStore.new(SAVE_PATH).load_progress(IDS, REWARDS, _clock())


## A played state: two lessons, a practice, a streak of 2 ending on TODAY.
func _played_state() -> ProgressState:
	var day: Array[int] = [TODAY - 1]
	var state: ProgressState = ProgressState.new(IDS, REWARDS, func() -> int: return day[0])
	state.mark_lesson_completed("naked_single")
	state.mark_practice_completed("naked_single")
	day[0] = TODAY
	state.mark_lesson_completed("hidden_single")
	return state


func test_save_valid_progress_returns_true() -> void:
	# Arrange
	var store: ProgressStore = ProgressStore.new(SAVE_PATH)

	# Act
	var saved: bool = store.save(_played_state())

	# Assert
	assert_bool(saved).is_true()


func test_save_then_load_round_trips_identical_state() -> void:
	# Arrange
	var store: ProgressStore = ProgressStore.new(SAVE_PATH)
	var original: ProgressState = _played_state()
	store.save(original)

	# Act
	var loaded: ProgressState = _load()

	# Assert
	assert_dict(loaded.to_dict()).is_equal(original.to_dict())


func test_save_leaves_no_temp_file() -> void:
	# Arrange
	var store: ProgressStore = ProgressStore.new(SAVE_PATH)

	# Act
	store.save(_played_state())

	# Assert
	assert_bool(FileAccess.file_exists(SAVE_PATH + ".tmp")).is_false()


func test_save_writes_format_version() -> void:
	# Arrange
	var store: ProgressStore = ProgressStore.new(SAVE_PATH)

	# Act
	store.save(_played_state())
	var raw: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(SAVE_PATH))

	# Assert
	assert_float(raw.get("version")).is_equal(2.0)
	assert_int(ProgressStore.SAVE_VERSION).is_equal(2)


func test_default_save_path_is_in_user_storage() -> void:
	# Arrange / Act / Assert
	assert_bool(ProgressStore.DEFAULT_SAVE_PATH.begins_with("user://")).is_true()


## Days since 1970-01-01 of a calendar date (Hinnant's civil-days algorithm), worked out
## without the engine's Unix-time helpers so it checks default_clock independently.
func _days_from_civil(year: int, month: int, day: int) -> int:
	var y: int = year - (1 if month <= 2 else 0)
	var era: int = floori(y / 400.0)
	var yoe: int = y - era * 400
	var mp: int = (month + 9) % 12
	var doy: int = (153 * mp + 2) / 5 + day - 1
	var doe: int = yoe * 365 + yoe / 4 - yoe / 100 + doy
	return era * 146097 + doe - 719468


func test_default_clock_is_the_local_calendar_day() -> void:
	# Arrange: sample the local date before and after, so a midnight rollover cannot fail the test
	var before: Dictionary = Time.get_date_dict_from_system(false)

	# Act
	var day: int = ProgressState.default_clock()
	var after: Dictionary = Time.get_date_dict_from_system(false)

	# Assert
	var allowed: Array[int] = [
		_days_from_civil(before["year"], before["month"], before["day"]),
		_days_from_civil(after["year"], after["month"], after["day"]),
	]
	assert_array(allowed).contains([day])


func test_load_missing_file_returns_fresh_state() -> void:
	# Arrange
	var store: ProgressStore = ProgressStore.new(SAVE_PATH)
	store.delete()

	# Act
	var loaded: ProgressState = store.load_progress(IDS, REWARDS)

	# Assert
	assert_dict(loaded.to_dict()).is_equal(_new_state().to_dict())


@warning_ignore("unused_parameter")
func test_load_invalid_file_returns_fresh_state(name: String, text: String, test_parameters := [
	["empty file", ""],
	["garbage text", "not json {{{"],
	["JSON array", "[1,2]"],
	["xp as string", JSON.stringify({"version": 1, "lessons_completed": [], "practices_completed": [], "xp": "5", "streak": 0, "last_played_day": -1})],
	["lessons as string", JSON.stringify({"version": 1, "lessons_completed": "naked_single", "practices_completed": [], "xp": 0, "streak": 0, "last_played_day": -1})],
	["non-string list item", JSON.stringify({"version": 1, "lessons_completed": [1], "practices_completed": [], "xp": 0, "streak": 0, "last_played_day": -1})],
	["fractional xp", JSON.stringify({"version": 1, "lessons_completed": [], "practices_completed": [], "xp": 1.5, "streak": 0, "last_played_day": -1})],
	["negative xp", JSON.stringify({"version": 1, "lessons_completed": [], "practices_completed": [], "xp": -5, "streak": 0, "last_played_day": -1})],
	["negative streak", JSON.stringify({"version": 1, "lessons_completed": [], "practices_completed": [], "xp": 0, "streak": -1, "last_played_day": -1})],
	["last_played_day below -1", JSON.stringify({"version": 1, "lessons_completed": [], "practices_completed": [], "xp": 0, "streak": 0, "last_played_day": -2})],
	["unknown version", JSON.stringify({"version": 3, "lessons_completed": [], "practices_completed": [], "xp": 0, "streak": 0, "last_played_day": -1})],
	["xp above bound", JSON.stringify({"version": 1, "lessons_completed": [], "practices_completed": [], "xp": ProgressState.MAX_XP + 1, "streak": 0, "last_played_day": -1})],
	["streak above bound", JSON.stringify({"version": 1, "lessons_completed": [], "practices_completed": [], "xp": 0, "streak": ProgressState.MAX_STREAK + 1, "last_played_day": -1})],
	["day above bound", JSON.stringify({"version": 1, "lessons_completed": [], "practices_completed": [], "xp": 0, "streak": 0, "last_played_day": ProgressState.MAX_DAY + 1})],
	["last_played_day 2 days ahead", JSON.stringify({"version": 1, "lessons_completed": [], "practices_completed": [], "xp": 0, "streak": 0, "last_played_day": TODAY + 2})],
]) -> void:
	# Arrange
	_write(text)

	# Act
	var loaded: ProgressState = _load()

	# Assert
	assert_dict(loaded.to_dict()).override_failure_message("'%s' was not rejected" % name).is_equal(_new_state().to_dict())


func test_load_unknown_technique_ids_are_dropped_and_valid_kept() -> void:
	# Arrange
	_write(_good({"lessons_completed": ["naked_single", "bogus_tech"], "practices_completed": ["nope"], "xp": 7}))

	# Act
	var data: Dictionary = _load().to_dict()

	# Assert
	assert_array(data["lessons_completed"]).is_equal(["naked_single"])
	assert_array(data["practices_completed"]).is_empty()
	assert_int(data["xp"]).is_equal(7)


func test_load_xp_at_bound_is_accepted() -> void:
	# Arrange
	_write(_good({"xp": ProgressState.MAX_XP}))

	# Act
	var loaded: ProgressState = _load()

	# Assert
	assert_int(loaded.xp).is_equal(ProgressState.MAX_XP)


func test_load_last_played_day_tomorrow_is_accepted() -> void:
	# Arrange
	_write(_good({"last_played_day": TODAY + 1}))

	# Act
	var loaded: ProgressState = _load()

	# Assert
	assert_int(loaded.last_played_day).is_equal(TODAY + 1)


func test_save_with_failing_temp_write_returns_false() -> void:
	# Arrange
	var failing: FailingTempStore = FailingTempStore.new(SAVE_PATH)

	# Act
	var saved: bool = failing.save(_new_state())

	# Assert
	assert_bool(saved).is_false()


func test_save_with_failing_temp_write_keeps_old_save() -> void:
	# Arrange
	_write(_good({"xp": 42}))
	var failing: FailingTempStore = FailingTempStore.new(SAVE_PATH)
	var attempt: ProgressState = _new_state()
	attempt.xp = 7

	# Act
	failing.save(attempt)

	# Assert
	assert_int(_load().xp).is_equal(42)


func test_delete_removes_the_save_file() -> void:
	# Arrange
	var store: ProgressStore = ProgressStore.new(SAVE_PATH)
	store.save(_played_state())

	# Act
	store.delete()

	# Assert
	assert_bool(store.exists()).is_false()


func test_progress_and_app_sources_use_no_network_api() -> void:
	# Arrange
	var banned: Array[String] = ["HTTPRequest", "HTTPClient", "WebSocket", "PacketPeer", "ENet", "JavaScriptBridge"]
	var hits: Array[String] = []

	# Act
	for dir: String in ["res://src/features/progress/", "res://src/app/"]:
		for file_name: String in DirAccess.get_files_at(dir):
			if file_name.ends_with(".gd"):
				var text: String = FileAccess.get_file_as_string(dir + file_name)
				for word: String in banned:
					if text.contains(word):
						hits.append(dir + file_name + ":" + word)

	# Assert
	assert_array(hits).is_empty()


## Store whose temporary file cannot be created (folder does not exist).
class FailingTempStore extends ProgressStore:
	func _temp_path() -> String:
		return "user://no_such_folder_012/progress.tmp"
