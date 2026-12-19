class_name SettingsStore
extends RefCounted
## Saves and loads [SettingsState] as versioned JSON in user storage, separate from the
## progress save. Same temp-file approach as [ProgressStore]. Not thread-safe.
##
## Example:
## [codeblock]
## var store := SettingsStore.new()
## var settings := store.load_settings(SettingsStore.load_languages("res://src/data/languages.json"))
## settings.apply()  # saves automatically whenever the language or theme changes
## [/codeblock]

## Default save location (engine user storage).
const DEFAULT_SAVE_PATH: String = "user://settings.json"
## Save format version; a file with another version is ignored (defaults).
const SAVE_VERSION: int = 1

var _path: String
var _system_locale: Callable


## Creates a store writing to [param save_path]. [param system_locale] returns the
## system locale string (default [method OS.get_locale]); inject it to test first run.
func _init(save_path: String = DEFAULT_SAVE_PATH, system_locale: Callable = Callable()) -> void:
	_path = save_path
	_system_locale = system_locale if system_locale.is_valid() else OS.get_locale


## The save file path in use.
func path() -> String:
	return _path


## True when a save file exists.
func exists() -> bool:
	return FileAccess.file_exists(_path)


## Reads the language codes from the languages data file at [param file_path]
## (entries with [code]code[/code] and [code]name[/code]). A missing or invalid file
## gives only the default language, with a warning. Own-language names are for the
## settings page; use [method load_language_entries] for them.
static func load_languages(file_path: String) -> Array[String]:
	var codes: Array[String] = []
	for entry: Dictionary in load_language_entries(file_path):
		codes.append(entry["code"])
	return codes


## Like [method load_languages] but returns the entries ([code]{"code", "name"}[/code])
## in file order, for building a language list.
static func load_language_entries(file_path: String) -> Array[Dictionary]:
	var entries: Array[Dictionary] = []
	var parsed: Variant = null
	if FileAccess.file_exists(file_path):
		var json := JSON.new()
		if json.parse(FileAccess.get_file_as_string(file_path)) == OK:
			parsed = json.data
	if parsed is Dictionary and (parsed as Dictionary).get("languages") is Array:
		for item: Variant in (parsed as Dictionary)["languages"]:
			if item is Dictionary and (item as Dictionary).get("code") is String and (item as Dictionary).get("name") is String:
				entries.append({"code": item["code"], "name": item["name"]})
	if entries.is_empty():
		push_warning("Languages file missing or invalid: %s" % file_path)
		entries.append({"code": SettingsState.DEFAULT_LANGUAGE, "name": "English"})
	return entries


## Writes [param settings] atomically (temp file, then rename). Returns true on success.
## On any failure it returns false and the previous file is left untouched.
func save(settings: SettingsState) -> bool:
	var data: Dictionary = settings.to_dict()
	data["version"] = SAVE_VERSION
	var temp_path: String = _temp_path()
	var file: FileAccess = FileAccess.open(temp_path, FileAccess.WRITE)
	if file == null:
		push_warning("Settings save failed to open %s (error %d)" % [temp_path, FileAccess.get_open_error()])
		return false
	var stored: bool = file.store_string(JSON.stringify(data))
	file.close()
	if not stored:
		push_warning("Settings save failed to write %s" % temp_path)
		DirAccess.remove_absolute(temp_path)
		return false
	var err: Error = DirAccess.rename_absolute(temp_path, _path)
	if err != OK:
		push_warning("Settings save failed to rename (error %d)" % err)
		DirAccess.remove_absolute(temp_path)
		return false
	return true


## Loads settings for the [param supported] language codes. Never returns null.
## A missing file uses the system language when supported (a Portuguese system locale
## maps to pt_BR, matching on the part before "_" or "-"), else English. A corrupt,
## unknown-version or unsupported-language file gives English with a warning.
## The theme is read from the same file: a missing key (files saved before story 044)
## means [constant SettingsState.ThemeChoice.SYSTEM]; an unknown value also gives SYSTEM, with a
## warning, and keeps the saved language.
## The interface size follows the same rule (missing or unknown means NORMAL).
## The returned state saves itself to this store whenever its language, theme or size changes.
## Nothing is applied to [TranslationServer] here; call [method SettingsState.apply].
func load_settings(supported: Array[String]) -> SettingsState:
	var settings := SettingsState.new(supported)
	if not exists():
		settings.language = _language_for_locale(String(_system_locale.call()), supported)
	else:
		var json := JSON.new()  # JSON.parse returns an error code instead of logging an engine error
		var parsed: Variant = json.data if json.parse(FileAccess.get_file_as_string(_path)) == OK else null
		if parsed is Dictionary and _is_version((parsed as Dictionary).get("version")) \
				and (parsed as Dictionary).get("language") is String \
				and settings.is_supported((parsed as Dictionary)["language"]):
			settings.language = (parsed as Dictionary)["language"]
			settings.theme = _theme_from(parsed as Dictionary)
			settings.text_size = _text_size_from(parsed as Dictionary)
		else:
			push_warning("Settings file ignored (corrupt or unsupported): using defaults")
	# The state keeps the store alive through these callbacks; the store holds the state
	# only weakly, so the two do not keep each other alive (a reference cycle would leak).
	var settings_ref: WeakRef = weakref(settings)
	settings.language_changed.connect(func(_code: String) -> void: _save_ref(settings_ref))
	settings.theme_changed.connect(func(_choice: SettingsState.ThemeChoice) -> void: _save_ref(settings_ref))
	settings.text_size_changed.connect(func(_size: SettingsState.TextSize) -> void: _save_ref(settings_ref))
	return settings


# Saves the state behind [param settings_ref] while it still exists.
func _save_ref(settings_ref: WeakRef) -> void:
	var settings: SettingsState = settings_ref.get_ref() as SettingsState
	if settings != null:
		save(settings)


## Where the temporary file goes. Overridable so a test can make the write fail.
func _temp_path() -> String:
	return _path + ".tmp"


# The supported code matching a system locale such as "pt_PT" or "en-US", else English.
static func _language_for_locale(locale: String, supported: Array[String]) -> String:
	if supported.has(locale):
		return locale
	var base: String = locale.replace("-", "_").get_slice("_", 0).to_lower()
	for code: String in supported:
		if code.get_slice("_", 0).to_lower() == base:
			return code
	return SettingsState.DEFAULT_LANGUAGE


# The saved theme of [param data]; SYSTEM when missing or unknown.
static func _theme_from(data: Dictionary) -> SettingsState.ThemeChoice:
	if not data.has("theme"):
		return SettingsState.ThemeChoice.SYSTEM
	var value: Variant = data["theme"]
	var index: int = SettingsState.theme_from_name(value) if value is String else -1
	if index < 0:
		push_warning("Saved theme %s is unknown: following the system" % str(value))
		return SettingsState.ThemeChoice.SYSTEM
	return index as SettingsState.ThemeChoice


# The saved interface size of [param data]; NORMAL when missing or unknown.
static func _text_size_from(data: Dictionary) -> SettingsState.TextSize:
	if not data.has("text_size"):
		return SettingsState.TextSize.NORMAL
	var value: Variant = data["text_size"]
	var index: int = SettingsState.text_size_from_name(value) if value is String else -1
	if index < 0:
		push_warning("Saved text size %s is unknown: using normal" % str(value))
		return SettingsState.TextSize.NORMAL
	return index as SettingsState.TextSize


static func _is_version(value: Variant) -> bool:
	return (value is float or value is int) and float(value) == float(SAVE_VERSION)
