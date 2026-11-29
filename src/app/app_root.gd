class_name AppRoot
extends Control
## Composition root and main scene: loads saved progress, shows the skill path and
## saves whenever progress changes, the window closes or the app is paused/unfocused.
##
## Example: [code]var root: AppRoot = preload("res://src/app/app_root.tscn").instantiate()[/code]
## (set [member save_path] before add_child to use a test file).

## Where progress is saved.
@export var save_path: String = ProgressStore.DEFAULT_SAVE_PATH
## Where settings are saved.
@export var settings_path: String = SettingsStore.DEFAULT_SAVE_PATH
## Supported languages data file.
@export_file("*.json") var languages_path: String = "res://src/data/languages.json"
## Technique ladder data file.
@export_file("*.json") var techniques_path: String = "res://src/data/techniques.json"
## Folder with one puzzle file per technique (its ids are the pack puzzles a save may hold).
@export_dir var puzzles_dir: String = PuzzleLibrary.DEFAULT_PUZZLES_DIR
## XP reward amounts data file.
@export_file("*.json") var rewards_path: String = "res://src/data/progress_rewards.json"
## Scene shown as the skill path.
@export_file("*.tscn") var path_scene_path: String = "res://src/ui/path/skill_path_screen.tscn"
## Scene shown as the settings page.
@export_file("*.tscn") var settings_scene_path: String = "res://src/ui/settings/settings_screen.tscn"
## Testing aid: unlock every technique and save nothing. Also switched on by the
## launch option [code]--unlock-all[/code] (after [code]--[/code]). Leave this off in commits.
## (The launch option [code]--settings[/code] opens the settings page at start.)
@export var unlock_all_for_testing: bool = false

## The live progress (null until ready).
var progress: ProgressState
## The store used for saving (null until ready).
var store: ProgressStore
## The live settings (null until ready); the language is applied before the first screen.
var settings: SettingsState
## The store used for saving settings (null until ready).
var settings_store: SettingsStore
## The skill path screen (null until ready).
var path_screen: SkillPathScreen
## The settings page while it is open, else null.
var settings_screen: SettingsScreen

var _testing_unlock: bool = false


func _ready() -> void:
	settings_store = SettingsStore.new(settings_path)
	settings = settings_store.load_settings(SettingsStore.load_languages(languages_path))
	settings.apply()
	var detector: TechniqueDetector = TechniqueDetector.from_file(techniques_path)
	if detector == null:
		_show_error(tr("The lesson list could not be loaded."), "Technique list could not be loaded: %s" % techniques_path)
		return
	var ids: Array[String] = []
	for entry: Dictionary in detector.techniques:
		ids.append(entry["id"])
	# Known pack puzzle ids; left empty (keep every saved id) when the puzzles fail to load.
	var library: PuzzleLibrary = PuzzleLibrary.from_directory(puzzles_dir)
	var puzzle_ids: Array[String] = []
	if library == null:
		push_error("Puzzle library could not be loaded: %s" % puzzles_dir)
	else:
		for id: String in ids:
			for puzzle: Dictionary in library.puzzles_for(id):
				puzzle_ids.append(puzzle["id"])
	store = ProgressStore.new(save_path)
	progress = store.load_progress(ids, _load_rewards(), Callable(), puzzle_ids)
	_testing_unlock = unlock_all_for_testing or OS.get_cmdline_user_args().has("--unlock-all")
	if _testing_unlock:
		progress.unlock_all = true
		push_warning("Testing mode: every technique is unlocked and nothing is saved.")
	var path_scene: PackedScene = load(path_scene_path) as PackedScene
	var screen: SkillPathScreen = path_scene.instantiate() as SkillPathScreen if path_scene != null else null
	if screen == null:
		_show_error(tr("The skill path could not be loaded."), "Path scene could not be loaded: %s" % path_scene_path)
		return
	path_screen = screen
	path_screen.setup(progress)
	path_screen.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	path_screen.settings_requested.connect(_open_settings)
	add_child(path_screen)
	progress.progress_changed.connect(_save)
	if OS.get_cmdline_user_args().has("--settings"):
		_open_settings()


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST or what == NOTIFICATION_APPLICATION_PAUSED \
			or what == NOTIFICATION_APPLICATION_FOCUS_OUT:
		_save()


# Shows the settings page over the path screen. The path screen is only hidden, so its
# scroll position is still there when the page closes.
func _open_settings() -> void:
	if settings_screen != null:
		return
	var screen: SettingsScreen = (load(settings_scene_path) as PackedScene).instantiate() as SettingsScreen
	screen.setup(settings, SettingsStore.load_language_entries(languages_path))
	screen.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	screen.back_requested.connect(_close_settings)
	settings_screen = screen
	path_screen.visible = false
	add_child(screen)


func _close_settings() -> void:
	settings_screen.queue_free()
	settings_screen = null
	path_screen.visible = true
	path_screen.focus_settings_button()


func _save() -> void:
	if progress != null and not _testing_unlock:
		store.save(progress)


# Logs the problem and shows the player a message instead of a blank screen.
func _show_error(message: String, log_text: String) -> void:
	push_error(log_text)
	var label := Label.new()
	label.text = message
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var palette: UiPalette = UiPalette.current()
	label.add_theme_color_override(&"font_color", palette.error_text)
	label.add_theme_stylebox_override(&"normal", UiStyle.flat_box(palette.background, 0))
	add_child(label)


# Rewards file: whole numbers >= 0, else that key is ignored (0 XP) with a warning.
func _load_rewards() -> Dictionary:
	var parsed: Variant = null
	if FileAccess.file_exists(rewards_path):
		var json := JSON.new()
		if json.parse(FileAccess.get_file_as_string(rewards_path)) == OK:
			parsed = json.data
	var rewards: Dictionary = {}
	if not (parsed is Dictionary):
		push_warning("Rewards file missing or invalid: %s" % rewards_path)
		return rewards
	for key: String in ["xp_per_lesson", "xp_per_practice", "xp_per_daily"]:
		var value: Variant = (parsed as Dictionary).get(key)
		if (value is float or value is int) and float(value) >= 0.0 and float(value) == floorf(float(value)):
			rewards[key] = int(value)
		else:
			push_warning("Reward %s invalid; using 0" % key)
	return rewards
