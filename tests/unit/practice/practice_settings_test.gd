extends GdUnitTestSuite
## Unit tests for PracticeSession.parse_settings (pure validation, no files).
## Ported from prototypes/practice-capture/verify_practice.gd (settings validation).

const ERR_OBJECT: String = "Practice settings are not a JSON object"


func _hearts_error() -> String:
	return "Practice setting 'hearts' must be a whole number >= 1"


func _puzzles_error() -> String:
	return "Practice setting 'puzzles_per_session' must be a whole number >= 1"


func test_parse_settings_whole_float_values_converted_to_int() -> void:
	# Arrange
	var data: Dictionary = {"hearts": 3.0, "puzzles_per_session": 1}

	# Act
	var result: Dictionary = PracticeSession.parse_settings(data)

	# Assert
	assert_dict(result).is_equal({"hearts": 3, "puzzles_per_session": 1})


func test_parse_settings_zero_hearts_rejected() -> void:
	# Arrange
	var data: Dictionary = {"hearts": 0, "puzzles_per_session": 2}
	var out: Array[Dictionary] = []

	# Act
	await assert_error(func() -> void: out.append(PracticeSession.parse_settings(data))) \
			.is_push_error(_hearts_error())

	# Assert
	assert_dict(out[0]).is_empty()


func test_parse_settings_fractional_hearts_rejected() -> void:
	# Arrange
	var data: Dictionary = {"hearts": 2.5, "puzzles_per_session": 2}
	var out: Array[Dictionary] = []

	# Act
	await assert_error(func() -> void: out.append(PracticeSession.parse_settings(data))) \
			.is_push_error(_hearts_error())

	# Assert
	assert_dict(out[0]).is_empty()


func test_parse_settings_missing_puzzles_per_session_rejected() -> void:
	# Arrange
	var data: Dictionary = {"hearts": 5}
	var out: Array[Dictionary] = []

	# Act
	await assert_error(func() -> void: out.append(PracticeSession.parse_settings(data))) \
			.is_push_error(_puzzles_error())

	# Assert
	assert_dict(out[0]).is_empty()


func test_parse_settings_string_hearts_rejected() -> void:
	# Arrange
	var data: Dictionary = {"hearts": "5", "puzzles_per_session": 2}
	var out: Array[Dictionary] = []

	# Act
	await assert_error(func() -> void: out.append(PracticeSession.parse_settings(data))) \
			.is_push_error(_hearts_error())

	# Assert
	assert_dict(out[0]).is_empty()


func test_parse_settings_negative_puzzles_per_session_rejected() -> void:
	# Arrange
	var data: Dictionary = {"hearts": 5, "puzzles_per_session": -1}
	var out: Array[Dictionary] = []

	# Act
	await assert_error(func() -> void: out.append(PracticeSession.parse_settings(data))) \
			.is_push_error(_puzzles_error())

	# Assert
	assert_dict(out[0]).is_empty()


func test_parse_settings_non_dictionary_rejected() -> void:
	# Arrange
	var data: Array = [1]
	var out: Array[Dictionary] = []

	# Act
	await assert_error(func() -> void: out.append(PracticeSession.parse_settings(data))) \
			.is_push_error(ERR_OBJECT)

	# Assert
	assert_dict(out[0]).is_empty()
