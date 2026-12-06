extends GdUnitTestSuite
## Theme choice in the settings (story 044): default, saving, loading old and bad files.
## Uses its own file in user storage, never the player's settings.

const PATH: String = "user://settings_theme_test.json"
const LANGUAGES: Array[String] = ["en", "pt_BR"]


func after_test() -> void:
	DirAccess.remove_absolute(PATH)
	DirAccess.remove_absolute(PATH + ".tmp")


func _store() -> SettingsStore:
	return SettingsStore.new(PATH, func() -> String: return "en_US")


func _write(text: String) -> void:
	var file: FileAccess = FileAccess.open(PATH, FileAccess.WRITE)
	file.store_string(text)
	file.close()


func test_theme_default_is_system_on_first_run() -> void:
	# Arrange / Act
	var settings: SettingsState = _store().load_settings(LANGUAGES)

	# Assert
	assert_int(settings.theme).is_equal(SettingsState.ThemeChoice.SYSTEM)


func test_theme_choice_is_saved_and_loaded() -> void:
	# Arrange
	var settings: SettingsState = _store().load_settings(LANGUAGES)

	# Act
	settings.set_theme(SettingsState.ThemeChoice.DARK)
	var loaded: SettingsState = _store().load_settings(LANGUAGES)

	# Assert
	assert_int(loaded.theme).is_equal(SettingsState.ThemeChoice.DARK)
	assert_str(FileAccess.get_file_as_string(PATH)).contains("\"theme\":\"dark\"")


func test_theme_changed_emits_once_per_change() -> void:
	# Arrange
	var settings := SettingsState.new(LANGUAGES)
	var seen: Array[int] = []
	settings.theme_changed.connect(func(choice: SettingsState.ThemeChoice) -> void: seen.append(choice))

	# Act
	settings.set_theme(SettingsState.ThemeChoice.LIGHT)
	settings.set_theme(SettingsState.ThemeChoice.LIGHT)
	settings.set_theme(SettingsState.ThemeChoice.SYSTEM)

	# Assert
	assert_array(seen).is_equal([SettingsState.ThemeChoice.LIGHT, SettingsState.ThemeChoice.SYSTEM])


func test_file_without_theme_loads_as_system() -> void:
	# Arrange: a settings file saved before story 044
	_write("{\"version\": 1, \"language\": \"pt_BR\"}")

	# Act
	var settings: SettingsState = _store().load_settings(LANGUAGES)

	# Assert
	assert_str(settings.language).is_equal("pt_BR")
	assert_int(settings.theme).is_equal(SettingsState.ThemeChoice.SYSTEM)


func test_unknown_theme_loads_as_system_and_keeps_language(saved: String, test_parameters := [["\"purple\""], ["3"], ["null"]]) -> void:
	# Arrange
	_write("{\"version\": 1, \"language\": \"pt_BR\", \"theme\": %s}" % saved)

	# Act
	var settings: SettingsState = _store().load_settings(LANGUAGES)

	# Assert
	assert_str(settings.language).is_equal("pt_BR")
	assert_int(settings.theme).is_equal(SettingsState.ThemeChoice.SYSTEM)


func test_light_choice_loads_as_light() -> void:
	# Arrange
	_write("{\"version\": 1, \"language\": \"en\", \"theme\": \"light\"}")

	# Act / Assert
	assert_int(_store().load_settings(LANGUAGES).theme).is_equal(SettingsState.ThemeChoice.LIGHT)
