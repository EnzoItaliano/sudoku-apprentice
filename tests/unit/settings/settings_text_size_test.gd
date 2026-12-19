extends GdUnitTestSuite
## Text size choice in the settings (story 046): default, scales, saving, loading old and bad files.
## Uses its own file in user storage, never the player's settings.

const PATH: String = "user://settings_text_size_test.json"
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


func test_text_size_default_is_normal_at_original_scale() -> void:
	var settings: SettingsState = _store().load_settings(LANGUAGES)

	assert_int(settings.text_size).is_equal(SettingsState.TextSize.NORMAL)
	assert_float(settings.text_scale()).is_equal(1.0)


func test_text_size_scales_are_the_four_agreed_sizes() -> void:
	var settings := SettingsState.new(LANGUAGES)
	var seen: Array[float] = []

	for size: int in SettingsState.TextSize.values():
		settings.set_text_size(size as SettingsState.TextSize)
		seen.append(settings.text_scale())

	assert_array(seen).is_equal([1.0, 1.15, 1.3, 1.5])


func test_text_size_is_saved_and_loaded() -> void:
	var settings: SettingsState = _store().load_settings(LANGUAGES)

	settings.set_text_size(SettingsState.TextSize.LARGEST)
	var loaded: SettingsState = _store().load_settings(LANGUAGES)

	assert_int(loaded.text_size).is_equal(SettingsState.TextSize.LARGEST)
	assert_str(FileAccess.get_file_as_string(PATH)).contains("\"text_size\":\"largest\"")


func test_text_size_changed_emits_once_per_change() -> void:
	var settings := SettingsState.new(LANGUAGES)
	var seen: Array[int] = []
	settings.text_size_changed.connect(func(size: SettingsState.TextSize) -> void: seen.append(size))

	settings.set_text_size(SettingsState.TextSize.LARGE)
	settings.set_text_size(SettingsState.TextSize.LARGE)
	settings.set_text_size(SettingsState.TextSize.NORMAL)

	assert_array(seen).is_equal([SettingsState.TextSize.LARGE, SettingsState.TextSize.NORMAL])


func test_file_without_text_size_loads_as_normal() -> void:
	_write('{"version":1,"language":"pt_BR","theme":"dark"}')

	var settings: SettingsState = _store().load_settings(LANGUAGES)

	assert_int(settings.text_size).is_equal(SettingsState.TextSize.NORMAL)
	assert_str(settings.language).is_equal("pt_BR")


func test_unknown_text_size_loads_as_normal_and_keeps_language() -> void:
	_write('{"version":1,"language":"pt_BR","text_size":"huge"}')

	var settings: SettingsState = _store().load_settings(LANGUAGES)

	assert_int(settings.text_size).is_equal(SettingsState.TextSize.NORMAL)
	assert_str(settings.language).is_equal("pt_BR")
	assert_array(settings.to_dict().keys()).contains(["text_size"])
