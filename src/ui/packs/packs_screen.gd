class_name PacksScreen
extends Control
## The Packs screen (story 025, design/game-brief.md MVP feature 10): every pack from
## the pack data file with its locked / open / complete state and solved count.
## Tapping a locked pack shows why, like a locked path node; opening an unlocked pack
## plays its puzzles one at a time in the practice screen (one-puzzle sessions, so
## hints and hearts work as in practice and running out of hearts restarts the same
## puzzle). Unsolved puzzles come first; a fully solved pack replays every puzzle.
##
## A puzzle counts as solved the moment its board is complete (recorded in the
## [ProgressState]; no XP, no streak). Finish moves to the next puzzle; after the last
## one the list comes back with a completion message.
##
## Example:
## [codeblock]
## var packs: PacksScreen = preload("res://src/ui/packs/packs_screen.tscn").instantiate()
## packs.setup(my_progress)  # before add_child
## add_child(packs)
## [/codeblock]

## Emitted when a pack's puzzle opens (true) or the list comes back (false).
signal playing_changed(playing: bool)

@export_group("Data")
## Pack list file.
@export_file("*.json") var packs_path: String = PackLibrary.DEFAULT_PACKS_PATH
## Folder with one puzzle file per technique (pack puzzles come from it).
@export_dir var puzzles_dir: String = PuzzleLibrary.DEFAULT_PUZZLES_DIR
## Technique ladder file (names shown in the locked reason).
@export_file("*.json") var techniques_path: String = TechniqueDetector.DEFAULT_TECHNIQUES_PATH
## Scene a pack puzzle is played in.
@export_file("*.tscn") var practice_scene_path: String = "res://src/ui/practice/practice_screen.tscn"

@export_group("Style")
## Pack name and state font size.
@export var pack_font_size: int = 20
## Message font size.
@export var message_font_size: int = 18
## Height of a pack entry; at least [constant BoardView.MIN_TAP_SIZE].
@export var pack_height: float = 72.0
## Width of a pack entry, in pixels.
@export var pack_width: float = 420.0
## Vertical gap between packs, in pixels.
@export var pack_gap: int = 16
## Corner radius of pack entries, in pixels.
@export var corner_radius: int = 18
## Height of the message line so the list does not jump, in pixels.
@export var message_min_height: float = 40.0
## Width of the list's scrollbar, in pixels.
@export var scrollbar_width: int = 8

@export_group("Touch")
## Pixels a touch or mouse drag must move before the list scrolls instead of tapping.
@export var scroll_deadzone: int = 12
## A press that scrolled the list by more than this many pixels is a scroll, not a tap.
@export var tap_scroll_tolerance: int = 4

## The progress shown and updated. Set via [method setup] before ready.
var progress: ProgressState
## The loaded packs (null until ready, or when the data could not be loaded).
var library: PackLibrary

var _palette: UiPalette = UiPalette.current()
var _names: Dictionary = {}
var _buttons: Dictionary = {}
var _press_scroll: int = 0
var _last_id: String = ""
## The puzzles of the open pack still to play in this run, in play order.
var _queue: Array[Dictionary] = []
var _index: int = 0
var _practice: PracticeScreen
## Palette role of the message's color.
var _message_role: StringName = &"error_text"

@onready var _list: VBoxContainer = %List
@onready var _message: Label = %Message
@onready var _scroll: ScrollContainer = %Scroll
@onready var _margin: MarginContainer = %Margin
@onready var _packs: VBoxContainer = %Packs
@onready var _play: VBoxContainer = %Play
@onready var _pack_title: Label = %PackTitle
@onready var _play_content: Control = %PlayContent


## Supplies the progress to show and update. Call before the screen enters the tree.
func setup(new_progress: ProgressState) -> void:
	progress = new_progress


## The list entry for [param pack_id] (null if unknown).
func pack_button(pack_id: String) -> Button:
	return _buttons.get(pack_id) as Button


## True while a pack's puzzle is being played.
func is_playing() -> bool:
	return _play.visible


## Leaves the open pack and shows the list again; solved puzzles stay recorded.
## Returns false (nothing happens) when no pack is open.
func close_pack() -> bool:
	if not _play.visible:
		return false
	_free_practice()
	_play.visible = false
	_list.visible = true
	_refresh()
	_focus_list()
	playing_changed.emit(false)
	return true


## Puts keyboard focus back on the pack last opened (else the first one). Does nothing
## while a puzzle is open or when the packs could not be loaded.
func restore_focus() -> void:
	if library != null and not _play.visible:
		_focus_list()


func _ready() -> void:
	_palette = UiPalette.current()
	_apply_style()
	UiPalette.watch(_on_palette_changed)
	_play.visible = false
	var detector: TechniqueDetector = TechniqueDetector.from_file(techniques_path)
	library = PackLibrary.from_file(packs_path, PuzzleLibrary.from_directory(puzzles_dir))
	if detector == null or library == null:
		_message.text = tr("The puzzle packs could not be loaded.")
		return
	var ids: Array[String] = []
	for entry: Dictionary in detector.techniques:
		ids.append(entry["id"])
		_names[entry["id"]] = entry["name"]
	if progress == null:
		progress = ProgressState.new(ids)
	_build_buttons()
	progress.progress_changed.connect(_refresh)
	_refresh()
	_focus_list()


func _notification(what: int) -> void:
	# Text set in code is re-applied when the language changes.
	if what == NOTIFICATION_TRANSLATION_CHANGED and is_node_ready() and library != null:
		_message.text = ""  # a shown message is in the old language
		_refresh()


func _build_buttons() -> void:
	for entry: Dictionary in library.packs:
		var button := Button.new()
		button.custom_minimum_size = Vector2(pack_width, maxf(pack_height, BoardView.MIN_TAP_SIZE))
		button.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		button.add_theme_font_size_override(&"font_size", pack_font_size)
		button.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		button.mouse_filter = Control.MOUSE_FILTER_PASS
		button.button_down.connect(_on_pack_down)
		button.pressed.connect(_on_pack_pressed.bind(entry["id"]))
		_packs.add_child(button)
		_buttons[entry["id"]] = button


func _refresh() -> void:
	for entry: Dictionary in library.packs:
		var id: String = entry["id"]
		var button: Button = _buttons[id]
		var solved: int = library.solved_count(id, progress)
		var total: int = library.puzzles_for(id).size()
		var blocker: String = library.locked_by(id, progress)
		var fill: Color = _palette.primary
		var text_color: Color = _palette.on_primary
		var state: String = tr("Open: %d of %d solved") % [solved, total]
		if not blocker.is_empty():
			var blocker_name: String = _names[blocker]
			fill = _palette.disabled
			text_color = _palette.on_disabled
			state = "%s\n%s" % [tr("Locked: %d of %d solved") % [solved, total],
					tr("Finish \"%s\" first to unlock.") % tr(blocker_name)]
		elif solved == total:
			fill = _palette.completed
			text_color = _palette.on_completed
			state = tr("Complete: %d of %d solved") % [solved, total]
		var pack_name: String = entry["name"]
		button.text = "%s\n%s" % [tr(pack_name), state]
		button.add_theme_stylebox_override(&"focus", UiStyle.focus_box(_palette.focus, corner_radius))
		var box := UiStyle.flat_box(fill, corner_radius)
		for style: StringName in [&"normal", &"hover", &"pressed", &"hover_pressed", &"disabled"]:
			button.add_theme_stylebox_override(style, box)
		for color_name: StringName in [&"font_color", &"font_hover_color", &"font_pressed_color", &"font_hover_pressed_color", &"font_disabled_color", &"font_focus_color"]:
			button.add_theme_color_override(color_name, text_color)
	if _play.visible:
		_refresh_title()


func _focus_list() -> void:
	var target: String = _last_id
	if target.is_empty() and not library.packs.is_empty():
		target = library.packs[0]["id"]
	if _buttons.has(target):
		(_buttons[target] as Button).grab_focus.call_deferred(FocusCue.is_hidden())


func _on_pack_down() -> void:
	_press_scroll = _scroll.scroll_vertical


func _on_pack_pressed(pack_id: String) -> void:
	if absi(_scroll.scroll_vertical - _press_scroll) > tap_scroll_tolerance:
		return
	var blocker: String = library.locked_by(pack_id, progress)
	if not blocker.is_empty():
		var blocker_name: String = _names[blocker]
		_show_message(tr("Locked. Finish \"%s\" first.") % tr(blocker_name), &"error_text")
		return
	_message.text = ""
	_last_id = pack_id
	_queue = library.play_order(pack_id, progress)
	_index = 0
	_list.visible = false
	_play.visible = true
	playing_changed.emit(true)
	_start_puzzle()


func _start_puzzle() -> void:
	_free_practice()
	_practice = (load(practice_scene_path) as PackedScene).instantiate() as PracticeScreen
	_play_content.add_child(_practice)
	_practice.practice_completed.connect(_on_finish_pressed.unbind(1))
	if not _practice.start_single(_queue[_index], _index + 1, _queue.size()):
		close_pack()
		_show_message(tr("The puzzle could not be started."), &"error_text")
		return
	_practice.session.session_completed.connect(_on_puzzle_solved.bind(str(_queue[_index]["id"])))
	_refresh_title()


func _refresh_title() -> void:
	var pack_name: String = library.pack(_last_id)["name"]
	_pack_title.text = tr("%s: %d of %d solved") % [tr(pack_name),
			library.solved_count(_last_id, progress), library.puzzles_for(_last_id).size()]


func _on_puzzle_solved(puzzle_id: String) -> void:
	progress.mark_pack_puzzle_solved(puzzle_id)
	_refresh_title()


func _on_finish_pressed() -> void:
	_index += 1
	if _index < _queue.size():
		_start_puzzle()
		return
	close_pack()
	_show_message(tr("Pack complete! You solved all %d puzzles.") % library.puzzles_for(_last_id).size(), &"success_text")


# Shows [param text] in the color of the palette [param role].
func _show_message(text: String, role: StringName) -> void:
	_message_role = role
	_message.add_theme_color_override(&"font_color", _palette.get(role))
	_message.text = text


func _free_practice() -> void:
	if _practice != null:
		_practice.queue_free()
		_practice = null


# Re-colors the list and the open puzzle's frame in place (the puzzle re-colors itself).
func _on_palette_changed(palette: UiPalette) -> void:
	_palette = palette
	_apply_style()
	if library != null:
		_refresh()


func _apply_style() -> void:
	%Background.color = _palette.background
	_message.add_theme_font_size_override(&"font_size", message_font_size)
	_message.add_theme_color_override(&"font_color", _palette.get(_message_role))
	_message.custom_minimum_size.y = message_min_height
	_pack_title.add_theme_font_size_override(&"font_size", message_font_size)
	_pack_title.add_theme_color_override(&"font_color", _palette.text)
	_scroll.scroll_deadzone = scroll_deadzone
	_scroll.follow_focus = true
	UiStyle.style_scrollbar(_scroll.get_v_scroll_bar(), _palette.scrollbar_track,
			_palette.scrollbar_grabber, _palette.primary_pressed, scrollbar_width)
	_margin.add_theme_constant_override(&"margin_bottom", pack_gap)
	_packs.add_theme_constant_override(&"separation", pack_gap)

