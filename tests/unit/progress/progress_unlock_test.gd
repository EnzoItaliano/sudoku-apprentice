extends GdUnitTestSuite
## Unit tests for ProgressState unlock rules and progress_changed signalling, using
## the real technique ladder in techniques.json. The clock is injected.

const DAY: int = 100


func _file_ids() -> Array[String]:
	var file: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://src/data/techniques.json"))
	var ids: Array[String] = []
	for entry: Dictionary in file["techniques"]:
		ids.append(entry["id"])
	return ids


func _detector_ids() -> Array[String]:
	var detector: TechniqueDetector = TechniqueDetector.from_file(TechniqueDetector.DEFAULT_TECHNIQUES_PATH)
	var ids: Array[String] = []
	for entry: Dictionary in detector.techniques:
		ids.append(entry["id"])
	return ids


func _make_state(ids: Array[String]) -> ProgressState:
	return ProgressState.new(ids, {}, func() -> int: return DAY)


func _count_changes(state: ProgressState) -> Array[int]:
	var changes: Array[int] = [0]
	state.progress_changed.connect(func() -> void: changes[0] += 1)
	return changes


func test_ladder_order_and_count_come_from_techniques_json() -> void:
	# Arrange / Act
	var from_detector: Array[String] = _detector_ids()

	# Assert
	assert_array(from_detector).is_equal(_file_ids())
	assert_int(from_detector.size()).is_equal(10)


func test_fresh_state_only_first_technique_is_available() -> void:
	# Arrange
	var ids: Array[String] = _detector_ids()
	var progress: ProgressState = _make_state(ids)

	# Act
	var statuses: Array = ids.map(func(id: String) -> ProgressState.Status: return progress.status(id))

	# Assert
	assert_int(statuses[0]).is_equal(ProgressState.Status.AVAILABLE)
	for i: int in range(1, ids.size()):
		assert_int(statuses[i]).is_equal(ProgressState.Status.LOCKED)


func test_lesson_only_does_not_complete_the_technique() -> void:
	# Arrange
	var ids: Array[String] = _detector_ids()
	var progress: ProgressState = _make_state(ids)

	# Act
	progress.mark_lesson_completed(ids[0])

	# Assert
	assert_bool(progress.is_completed(ids[0])).is_false()
	assert_int(progress.status(ids[0])).is_equal(ProgressState.Status.AVAILABLE)


func test_lesson_only_keeps_next_technique_locked() -> void:
	# Arrange
	var ids: Array[String] = _detector_ids()
	var progress: ProgressState = _make_state(ids)

	# Act
	progress.mark_lesson_completed(ids[0])

	# Assert
	assert_int(progress.status(ids[1])).is_equal(ProgressState.Status.LOCKED)


func test_lesson_and_practice_complete_the_technique() -> void:
	# Arrange
	var ids: Array[String] = _detector_ids()
	var progress: ProgressState = _make_state(ids)

	# Act
	progress.mark_lesson_completed(ids[0])
	progress.mark_practice_completed(ids[0])

	# Assert
	assert_int(progress.status(ids[0])).is_equal(ProgressState.Status.COMPLETED)


func test_lesson_and_practice_unlock_the_next_technique() -> void:
	# Arrange
	var ids: Array[String] = _detector_ids()
	var progress: ProgressState = _make_state(ids)

	# Act
	progress.mark_lesson_completed(ids[0])
	progress.mark_practice_completed(ids[0])

	# Assert
	assert_int(progress.status(ids[1])).is_equal(ProgressState.Status.AVAILABLE)


func test_lesson_and_practice_emit_progress_changed_twice() -> void:
	# Arrange
	var ids: Array[String] = _detector_ids()
	var progress: ProgressState = _make_state(ids)
	var changes: Array[int] = _count_changes(progress)

	# Act
	progress.mark_lesson_completed(ids[0])
	progress.mark_practice_completed(ids[0])

	# Assert
	assert_int(changes[0]).is_equal(2)


func test_out_of_order_marks_are_rejected_and_stay_locked() -> void:
	# Arrange
	var ids: Array[String] = _detector_ids()
	var progress: ProgressState = _make_state(ids)

	# Act
	var lesson_ok: bool = progress.mark_lesson_completed(ids[3])
	var practice_ok: bool = progress.mark_practice_completed(ids[3])

	# Assert
	assert_bool(lesson_ok).is_false()
	assert_bool(practice_ok).is_false()
	assert_int(progress.status(ids[3])).is_equal(ProgressState.Status.LOCKED)


func test_technique_two_ahead_stays_locked_until_the_one_before_completes() -> void:
	# Arrange
	var ids: Array[String] = _detector_ids()
	var progress: ProgressState = _make_state(ids)

	# Act
	progress.mark_lesson_completed(ids[0])
	progress.mark_practice_completed(ids[0])

	# Assert
	assert_int(progress.status(ids[2])).is_equal(ProgressState.Status.LOCKED)


func test_rejected_marks_emit_no_signal() -> void:
	# Arrange
	var ids: Array[String] = _detector_ids()
	var progress: ProgressState = _make_state(ids)
	var changes: Array[int] = _count_changes(progress)

	# Act
	progress.mark_lesson_completed(ids[3])
	progress.mark_practice_completed(ids[3])

	# Assert
	assert_int(changes[0]).is_equal(0)


func test_unknown_id_is_rejected_and_locked() -> void:
	# Arrange
	var progress: ProgressState = _make_state(_detector_ids())

	# Act
	var accepted: bool = progress.mark_lesson_completed("nope")

	# Assert
	assert_bool(accepted).is_false()
	assert_int(progress.status("nope")).is_equal(ProgressState.Status.LOCKED)


func test_repeat_mark_is_a_no_op_without_signal() -> void:
	# Arrange
	var ids: Array[String] = _detector_ids()
	var progress: ProgressState = _make_state(ids)
	progress.mark_lesson_completed(ids[0])
	var changes: Array[int] = _count_changes(progress)

	# Act
	progress.mark_lesson_completed(ids[0])

	# Assert
	assert_int(changes[0]).is_equal(0)


func test_all_techniques_including_the_last_can_complete() -> void:
	# Arrange
	var ids: Array[String] = _detector_ids()
	var progress: ProgressState = _make_state(ids)

	# Act
	for id: String in ids:
		progress.mark_lesson_completed(id)
		progress.mark_practice_completed(id)

	# Assert
	var last: String = ids[ids.size() - 1]
	assert_bool(progress.is_completed(last)).is_true()
	assert_int(progress.status(last)).is_equal(ProgressState.Status.COMPLETED)
