extends GdUnitTestSuite
## Integration tests for AppRoot start-up failures and the replay rule (story 013).

const ROOT_SCENE: String = "res://src/app/app_root.tscn"
const SAVE: String = "user://app_root_test_save.json"

var _old_locale: String = ""


func _make_root(techniques: String, rewards: String, path_scene: String) -> AppRoot:
	var root: AppRoot = (load(ROOT_SCENE) as PackedScene).instantiate()
	root.save_path = SAVE
	root.unlock_all_for_testing = false
	if techniques != "":
		root.techniques_path = techniques
	if rewards != "":
		root.rewards_path = rewards
	if path_scene != "":
		root.path_scene_path = path_scene
	auto_free(root)
	return root


func _has_label(root: Node) -> bool:
	for child: Node in root.get_children():
		if child is Label and (child as Label).text != "":
			return true
	return false


func before_test() -> void:
	_old_locale = TranslationServer.get_locale()
	TranslationServer.set_locale("en")


func after_test() -> void:
	RenderingServer.set_default_clear_color(ProjectSettings.get_setting("rendering/environment/defaults/default_clear_color"))  # AppTheme.apply sets it
	TranslationServer.set_locale(_old_locale)
	DirAccess.remove_absolute(SAVE)


func test_missing_technique_file_shows_message() -> void:
	# Arrange
	var root: AppRoot = _make_root("res://does_not_exist.json", "", "")

	# Act
	add_child(root)

	# Assert
	assert_object(root.path_screen).is_null()
	assert_bool(_has_label(root)).is_true()


func test_missing_path_scene_shows_message_without_crash() -> void:
	# Arrange
	var root: AppRoot = _make_root("", "", "res://does_not_exist.tscn")

	# Act
	add_child(root)

	# Assert
	assert_object(root.path_screen).is_null()
	assert_bool(_has_label(root)).is_true()


func test_missing_rewards_file_falls_back_to_zero_xp() -> void:
	# Arrange
	var root: AppRoot = _make_root("", "res://does_not_exist.json", "")

	# Act
	add_child(root)

	# Assert
	assert_object(root.path_screen).is_not_null()
	assert_int(root.progress.xp).is_equal(0)


func test_replayed_lesson_on_new_day_extends_streak_without_xp() -> void:
	# Arrange
	var day: Array[int] = [100]
	var ids: Array[String] = ["naked_single"]
	var progress := ProgressState.new(ids, {"xp_per_lesson": 10}, func() -> int: return day[0])
	progress.mark_lesson_completed("naked_single")
	day[0] = 101

	# Act
	progress.mark_lesson_completed("naked_single")

	# Assert
	assert_int(progress.xp).is_equal(10)
	assert_int(progress.streak).is_equal(2)
