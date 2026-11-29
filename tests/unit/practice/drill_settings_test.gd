extends GdUnitTestSuite
## Unit tests for DrillSession.parse_settings (story 040) and the shipped
## practice.json, which PracticeSession and DrillSession both read.

const ERR_COUNT: String = "Drill setting 'drills_per_session' must be a whole number >= 1"
const ERR_LIST: String = "Drill setting 'move_only_techniques' must be an array of technique ids"


func _data() -> Dictionary:
	return {"hearts": 5.0, "puzzles_per_session": 2, "drills_per_session": 5.0,
			"move_only_techniques": ["naked_single", "hidden_single"]}


func test_parse_settings_valid_data_converted() -> void:
	# Arrange
	var data: Dictionary = _data()

	# Act
	var result: Dictionary = DrillSession.parse_settings(data)

	# Assert
	assert_int(result["hearts"]).is_equal(5)
	assert_int(result["drills_per_session"]).is_equal(5)
	assert_array(result["move_only_techniques"]).contains_exactly(["naked_single", "hidden_single"])


func test_parse_settings_missing_drills_per_session_rejected() -> void:
	# Arrange
	var data: Dictionary = _data()
	data.erase("drills_per_session")
	var out: Array[Dictionary] = []

	# Act
	await assert_error(func() -> void: out.append(DrillSession.parse_settings(data))) \
			.is_push_error(ERR_COUNT)

	# Assert
	assert_dict(out[0]).is_empty()


func test_parse_settings_move_only_not_strings_rejected() -> void:
	# Arrange
	var data: Dictionary = _data()
	data["move_only_techniques"] = ["naked_single", 2]
	var out: Array[Dictionary] = []

	# Act
	await assert_error(func() -> void: out.append(DrillSession.parse_settings(data))) \
			.is_push_error(ERR_LIST)

	# Assert
	assert_dict(out[0]).is_empty()


func test_shipped_practice_file_valid_for_both_sessions() -> void:
	# Arrange / Act
	var drill: Dictionary = DrillSession.load_settings()
	var practice: Dictionary = PracticeSession.load_settings()

	# Assert
	assert_int(drill["drills_per_session"]).is_equal(5)
	assert_array(drill["move_only_techniques"]).contains_exactly(["naked_single", "hidden_single"])
	assert_dict(practice).contains_keys(["hearts", "puzzles_per_session"])
