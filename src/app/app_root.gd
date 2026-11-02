class_name AppRoot
extends Control
## Composition root and main scene: loads saved progress, shows the skill path and
## saves whenever progress changes, the window closes or the app is paused/unfocused.
##
## Example: [code]var root: AppRoot = preload("res://src/app/app_root.tscn").instantiate()[/code]
## (set [member save_path] before add_child to use a test file).

## Where progress is saved.
@export var save_path: String = ProgressStore.DEFAULT_SAVE_PATH
## Technique ladder data file.
@export_file("*.json") var techniques_path: String = "res://src/data/techniques.json"
## XP reward amounts data file.
@export_file("*.json") var rewards_path: String = "res://src/data/progress_rewards.json"
## Scene shown as the skill path.
@export_file("*.tscn") var path_scene_path: String = "res://src/ui/path/skill_path_screen.tscn"
## Testing aid: unlock every technique and save nothing. Also switched on by the
## launch option [code]--unlock-all[/code] (after [code]--[/code]). Leave this off in commits.
@export var unlock_all_for_testing: bool = false

## The live progress (null until ready).
var progress: ProgressState
## The store used for saving (null until ready).
var store: ProgressStore
## The skill path screen (null until ready).
var path_screen: SkillPathScreen

var _testing_unlock: bool = false


func _ready() -> void:
	var detector: TechniqueDetector = TechniqueDetector.from_file(techniques_path)
	if detector == null:
		push_error("Technique list could not be loaded: %s" % techniques_path)
		return
	var ids: Array[String] = []
	for entry: Dictionary in detector.techniques:
		ids.append(entry["id"])
	store = ProgressStore.new(save_path)
	progress = store.load_progress(ids, _load_rewards())
	_testing_unlock = unlock_all_for_testing or OS.get_cmdline_user_args().has("--unlock-all")
	if _testing_unlock:
		progress.unlock_all = true
		push_warning("Testing mode: every technique is unlocked and nothing is saved.")
	path_screen = (load(path_scene_path) as PackedScene).instantiate()
	path_screen.setup(progress)
	path_screen.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(path_screen)
	progress.progress_changed.connect(_save)


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST or what == NOTIFICATION_APPLICATION_PAUSED \
			or what == NOTIFICATION_APPLICATION_FOCUS_OUT:
		_save()


func _save() -> void:
	if progress != null and not _testing_unlock:
		store.save(progress)


# Rewards file: whole numbers >= 0, else that key is ignored (0 XP) with a warning.
func _load_rewards() -> Dictionary:
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(rewards_path))
	var rewards: Dictionary = {}
	if not (parsed is Dictionary):
		push_warning("Rewards file missing or invalid: %s" % rewards_path)
		return rewards
	for key: String in ["xp_per_lesson", "xp_per_practice"]:
		var value: Variant = (parsed as Dictionary).get(key)
		if (value is float or value is int) and float(value) >= 0.0 and float(value) == floorf(float(value)):
			rewards[key] = int(value)
		else:
			push_warning("Reward %s invalid; using 0" % key)
	return rewards
