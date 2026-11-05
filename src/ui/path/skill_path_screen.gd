class_name SkillPathScreen
extends Control
## The start screen (story 006): a scrollable vertical path of the techniques from
## the technique data file, each locked / available / completed. Tapping an
## available or completed node runs lesson then practice; a thin header with a
## Back button lets the player leave without changing progress.
##
## Progress lives in a [ProgressState]; this screen only displays it and reports
## finished lessons/practices to it.
##
## Daily challenge entry (story 024): shows "available" with the XP it gives or "done
## today", and opens the day's [DailyChallenge] puzzle in the practice screen (one
## puzzle). Solving it reports to the challenge, which applies the once-a-day reward.
##
## Puzzle packs entry (story 025): opens the [PacksScreen] in the same flow. While a
## pack is being played, Back returns to the pack list; from the list it returns here.
##
## Solver entry (story 027): opens the [SolverScreen] in the same flow; Back returns here.
##
## Example:
## [codeblock]
## var screen: SkillPathScreen = preload("res://src/ui/path/skill_path_screen.tscn").instantiate()
## screen.setup(my_progress)  # optional; before add_child
## add_child(screen)
## [/codeblock]

@export_group("Data")
## Technique ladder file: path order and names come from here.
@export_file("*.json") var techniques_path: String = TechniqueDetector.DEFAULT_TECHNIQUES_PATH
## Scene opened for a technique's lesson.
@export_file("*.tscn") var lesson_scene_path: String = "res://src/ui/lesson/lesson_screen.tscn"
## Scene opened for a technique's practice.
@export_file("*.tscn") var practice_scene_path: String = "res://src/ui/practice/practice_screen.tscn"
## Scene opened by the Puzzle packs entry.
@export_file("*.tscn") var packs_scene_path: String = "res://src/ui/packs/packs_screen.tscn"
## Scene opened by the Solver entry.
@export_file("*.tscn") var solver_scene_path: String = "res://src/ui/solver/solver_screen.tscn"
## Folder with one puzzle file per technique (the daily challenge picks from it).
@export_dir var puzzles_dir: String = PuzzleLibrary.DEFAULT_PUZZLES_DIR

@export_group("Style")
## Screen background.
@export var background_color: Color = Color("#F4F7FC")
## Neutral text colour.
@export var body_color: Color = Color("#1F2A44")
## Fill of a locked node.
@export var locked_color: Color = Color("#E3E8F1")
## Text colour of a locked node.
@export var locked_text_color: Color = Color("#5E6985")
## Fill of an available node.
@export var available_color: Color = Color("#58CC02")
## Text colour of an available node.
@export var available_text_color: Color = Color("#FFFFFF")
## Fill of a completed node.
@export var completed_color: Color = Color("#FFC800")
## Text colour of a completed node.
@export var completed_text_color: Color = Color("#1F2A44")
## Fill of the daily challenge entry while it is available today.
@export var daily_color: Color = Color("#FF9600")
## Text colour of the daily challenge entry while it is available today.
@export var daily_text_color: Color = Color("#FFFFFF")
## Fill of the daily challenge entry once it is done today.
@export var daily_done_color: Color = Color("#FFC800")
## Text colour of the daily challenge entry once it is done today.
@export var daily_done_text_color: Color = Color("#1F2A44")
## Height of the daily challenge entry; at least [constant BoardView.MIN_TAP_SIZE].
@export var daily_height: float = 72.0
## Fill of the Puzzle packs entry.
@export var packs_color: Color = Color("#CE82FF")
## Text colour of the Puzzle packs entry.
@export var packs_text_color: Color = Color("#FFFFFF")
## Height of the Puzzle packs entry; at least [constant BoardView.MIN_TAP_SIZE].
@export var packs_height: float = 56.0
## Fill of the Solver entry.
@export var solver_color: Color = Color("#1CB0F6")
## Text colour of the Solver entry.
@export var solver_text_color: Color = Color("#FFFFFF")
## Height of the Solver entry; at least [constant BoardView.MIN_TAP_SIZE].
@export var solver_height: float = 56.0
## Colour of the "locked" message.
@export var message_color: Color = Color("#D93636")
## Background of the lesson/practice header bar.
@export var header_color: Color = Color("#FFFFFF")
## Outline of a button while it has keyboard focus.
@export var focus_color: Color = Color("#2B3A67")
## Back button fill.
@export var back_button_color: Color = Color("#1CB0F6")
## Title font size.
@export var title_font_size: int = 28
## Message font size.
@export var message_font_size: int = 18
## XP and streak line font size.
@export var stats_font_size: int = 22
## Height of the XP and streak line, in pixels.
@export var stats_min_height: float = 36.0
## Node name font size.
@export var node_font_size: int = 20
## Back button font size.
@export var back_font_size: int = 20
## Height of a path node; at least [constant BoardView.MIN_TAP_SIZE].
@export var node_height: float = 72.0
## Width of a path node, in pixels.
@export var node_width: float = 420.0
## Vertical gap between nodes, in pixels.
@export var node_gap: int = 16
## Horizontal zigzag: nodes alternate this many pixels left and right of centre
## (so neighbours differ by twice this). 0 = a straight column. The node width plus
## twice this must fit the screen width.
@export var zigzag_offset: int = 24
## Corner radius of nodes and buttons, in pixels.
@export var corner_radius: int = 18
## Height of the header bar's buttons; at least [constant BoardView.MIN_TAP_SIZE].
@export var back_button_height: float = 52.0
## Width of the Back button, in pixels.
@export var back_button_width: float = 110.0
## Width of the Settings button, in pixels.
@export var settings_button_width: float = 200.0
## Height of the message line so the list does not jump, in pixels.
@export var message_min_height: float = 40.0
## Height of the title label, in pixels.
@export var title_height: float = 48.0
## Gap between the Back button and the technique name in the flow header, in pixels.
@export var header_gap: int = 14

@export_group("Touch")
## Pixels a touch or mouse drag must move before the list scrolls instead of tapping.
@export var scroll_deadzone: int = 12
## A press that scrolled the list by more than this many pixels is a scroll, not a tap.
@export var tap_scroll_tolerance: int = 4

## Emitted when the player presses the Settings button.
signal settings_requested

## The progress being displayed. Null before ready unless set via [method setup].
var progress: ProgressState

var _ids: Array[String] = []
var _names: Dictionary = {}
var _buttons: Dictionary = {}
var _child: Node
var _last_id: String = ""
var _press_scroll: int = 0
## The daily challenge while its puzzle is open, else null.
var _daily: DailyChallenge
## True when the last flow opened was the daily challenge (focus returns to its entry).
var _last_was_daily: bool = false
## True when the last flow opened was the Packs screen (focus returns to its entry).
var _last_was_packs: bool = false
## True when the last flow opened was the Solver (focus returns to its entry).
var _last_was_solver: bool = false
## Which flow step is live: ignores completions that arrive twice or after Back.
var _stage: Stage = Stage.NONE

enum Stage { NONE, LESSON, PRACTICE, DAILY, PACKS, SOLVER }

@onready var _page: VBoxContainer = %Page
@onready var _title: Label = %Title
@onready var _stats: Label = %Stats
@onready var _message: Label = %Message
@onready var _scroll: ScrollContainer = %Scroll
@onready var _margin: MarginContainer = %Margin
@onready var _nodes: VBoxContainer = %Nodes
@onready var _flow: VBoxContainer = %Flow
@onready var _header: PanelContainer = %Header
@onready var _back_button: Button = %BackButton
@onready var _settings_button: Button = %SettingsButton
@onready var _daily_button: Button = %DailyButton
@onready var _packs_button: Button = %PacksButton
@onready var _solver_button: Button = %SolverButton
@onready var _flow_title: Label = %FlowTitle
@onready var _content: Control = %Content


## Supplies the progress to display (for tests and the save story). Call before
## the screen enters the tree, or any time to swap it and refresh.
func setup(new_progress: ProgressState) -> void:
	if progress != null and progress.progress_changed.is_connected(_refresh):
		progress.progress_changed.disconnect(_refresh)
	progress = new_progress
	if is_node_ready():
		_connect_progress()
		_refresh()


## Gives keyboard focus to the Settings button (used when returning from settings;
## it sits outside the scroll list, so the scroll position is left alone).
func focus_settings_button() -> void:
	_settings_button.grab_focus()


## The daily challenge entry button.
func daily_button() -> Button:
	return _daily_button


## The Puzzle packs entry button.
func packs_button() -> Button:
	return _packs_button


## The Solver entry button.
func solver_button() -> Button:
	return _solver_button


## The path node button for [param technique_id] (null if unknown).
func node_button(technique_id: String) -> Button:
	return _buttons.get(technique_id) as Button


func _ready() -> void:
	_back_button.pressed.connect(_on_back)
	_settings_button.pressed.connect(settings_requested.emit)
	_daily_button.pressed.connect(_open_daily)
	_packs_button.pressed.connect(_open_packs)
	_solver_button.pressed.connect(_open_solver)
	var detector: TechniqueDetector = TechniqueDetector.from_file(techniques_path)
	if detector == null:
		push_error("Technique list could not be loaded")
		return
	for entry: Dictionary in detector.techniques:
		_ids.append(entry["id"])
		_names[entry["id"]] = entry["name"]
	if progress == null:
		progress = ProgressState.new(_ids)
	_apply_style()
	_build_nodes()
	_connect_progress()
	_refresh()
	_focus_path()


func _notification(what: int) -> void:
	# Text set once in code is re-applied when the language changes.
	if what == NOTIFICATION_TRANSLATION_CHANGED and is_node_ready():
		_apply_texts()
		_message.text = ""  # a shown message is in the old language
		if _flow.visible and _last_was_daily:
			_flow_title.text = tr("Daily challenge")
		elif _flow.visible and _last_was_packs:
			_flow_title.text = tr("Puzzle packs")
		elif _flow.visible and _last_was_solver:
			_flow_title.text = tr("Solver")
		elif _flow.visible and _names.has(_last_id):
			_flow_title.text = tr(_names[_last_id])
		_refresh()


func _unhandled_input(event: InputEvent) -> void:
	if _flow.visible and event.is_action_pressed(&"back"):
		_on_back()
		get_viewport().set_input_as_handled()


# Back from a pack being played returns to the pack list; otherwise to the path.
func _on_back() -> void:
	if _stage == Stage.PACKS and (_child as PacksScreen).close_pack():
		return
	_close_flow()


## Gives keyboard focus to the node or entry last opened, else the first available node.
func _focus_path() -> void:
	if _last_was_daily:
		_daily_button.grab_focus.call_deferred()
		return
	if _last_was_packs:
		_packs_button.grab_focus.call_deferred()
		return
	if _last_was_solver:
		_solver_button.grab_focus.call_deferred()
		return
	var target: String = _last_id
	if target.is_empty():
		for id: String in _ids:
			if progress.status(id) == ProgressState.Status.AVAILABLE:
				target = id
				break
	if _buttons.has(target):
		(_buttons[target] as Button).grab_focus.call_deferred()


func _connect_progress() -> void:
	if not progress.progress_changed.is_connected(_refresh):
		progress.progress_changed.connect(_refresh)


func _build_nodes() -> void:
	var i: int = 0
	for id: String in _ids:
		var row := HBoxContainer.new()
		row.alignment = BoxContainer.ALIGNMENT_CENTER
		var button := Button.new()
		button.custom_minimum_size = Vector2(node_width, maxf(node_height, BoardView.MIN_TAP_SIZE))
		button.add_theme_font_size_override(&"font_size", node_font_size)
		button.clip_text = true
		button.mouse_filter = Control.MOUSE_FILTER_PASS
		button.button_down.connect(_on_node_down)
		button.pressed.connect(_on_node_pressed.bind(id))
		var focus := _flat_box(focus_color, corner_radius)
		focus.draw_center = false
		focus.set_border_width_all(4)
		focus.border_color = focus_color
		button.add_theme_stylebox_override(&"focus", focus)
		# Zigzag: an empty spacer of twice the offset on one side moves the centred
		# node by the offset to the other side.
		var spacer := Control.new()
		spacer.custom_minimum_size.x = zigzag_offset * 2
		spacer.mouse_filter = Control.MOUSE_FILTER_IGNORE
		row.add_child(button)
		row.add_child(spacer)
		if i % 2 == 1:
			row.move_child(spacer, 0)
		_nodes.add_child(row)
		_buttons[id] = button
		i += 1


func _refresh() -> void:
	# Streak comes from current_streak() so a missed day reads 0 (the progress clock).
	_stats.text = tr("XP: %d   Streak: %d") % [progress.xp, progress.current_streak()]
	_refresh_daily()
	var i: int = 1
	for id: String in _ids:
		var button: Button = _buttons[id]
		var status: ProgressState.Status = progress.status(id)
		var fill: Color
		var text_color: Color
		var label: String
		match status:
			ProgressState.Status.COMPLETED:
				fill = completed_color
				text_color = completed_text_color
				label = tr("Completed")
			ProgressState.Status.AVAILABLE:
				fill = available_color
				text_color = available_text_color
				label = tr("Available")
			_:
				fill = locked_color
				text_color = locked_text_color
				label = tr("Locked")
		button.text = "%d. %s\n%s" % [i, tr(_names[id]), label]
		var box := _flat_box(fill, corner_radius)
		for state: StringName in [&"normal", &"hover", &"pressed", &"hover_pressed", &"disabled"]:
			button.add_theme_stylebox_override(state, box)
		for color_name: StringName in [&"font_color", &"font_hover_color", &"font_pressed_color", &"font_hover_pressed_color", &"font_disabled_color", &"font_focus_color"]:
			button.add_theme_color_override(color_name, text_color)
		i += 1


func _refresh_daily() -> void:
	var done: bool = progress.is_daily_done()
	var state: String = tr("Done today. You earned %d XP.") if done else tr("Available: %d XP")
	_daily_button.text = "%s\n%s" % [tr("Daily challenge"), state % progress.reward("xp_per_daily")]
	var box := _flat_box(daily_done_color if done else daily_color, corner_radius)
	for style: StringName in [&"normal", &"hover", &"pressed", &"hover_pressed"]:
		_daily_button.add_theme_stylebox_override(style, box)
	for color_name: StringName in [&"font_color", &"font_hover_color", &"font_pressed_color", &"font_hover_pressed_color", &"font_focus_color"]:
		_daily_button.add_theme_color_override(color_name, daily_done_text_color if done else daily_text_color)


func _on_node_down() -> void:
	_press_scroll = _scroll.scroll_vertical


func _on_node_pressed(id: String) -> void:
	if absi(_scroll.scroll_vertical - _press_scroll) > tap_scroll_tolerance:
		return
	if progress.status(id) == ProgressState.Status.LOCKED:
		var index: int = _ids.find(id)
		_message.text = tr("Locked. Finish \"%s\" first.") % tr(_names[_ids[maxi(index - 1, 0)]])
		return
	_message.text = ""
	_open_flow(id)


func _open_flow(id: String) -> void:
	_last_id = id
	_last_was_daily = false
	_last_was_packs = false
	_last_was_solver = false
	_page.visible = false
	_flow.visible = true
	_flow_title.text = tr(_names[id])
	_show_child(lesson_scene_path)
	_stage = Stage.LESSON
	var lesson: LessonScreen = _child as LessonScreen
	lesson.lesson_completed.connect(_on_lesson_completed)
	if not lesson.start_lesson(id):
		_fail_flow(tr("The lesson could not be started."))


## Opens today's daily challenge puzzle in the practice screen. The challenge keeps the
## day it was opened on, so solving it after midnight still counts for that day.
func _open_daily() -> void:
	var library: PuzzleLibrary = PuzzleLibrary.from_directory(puzzles_dir)
	var challenge: DailyChallenge = DailyChallenge.create(library, progress) if library != null else null
	if challenge == null:
		_message.text = tr("The daily challenge could not be started.")
		return
	_message.text = ""
	_daily = challenge
	_last_was_daily = true
	_last_was_packs = false
	_last_was_solver = false
	_page.visible = false
	_flow.visible = true
	_flow_title.text = tr("Daily challenge")
	_show_child(practice_scene_path)
	_stage = Stage.DAILY
	var practice: PracticeScreen = _child as PracticeScreen
	practice.practice_completed.connect(_on_daily_completed.unbind(1))
	if not practice.start_single(challenge.puzzle):
		_fail_flow(tr("The daily challenge could not be started."))


## Opens the Packs screen in the flow; it records solved pack puzzles on [member progress].
func _open_packs() -> void:
	_message.text = ""
	_last_was_daily = false
	_last_was_packs = true
	_last_was_solver = false
	_page.visible = false
	_flow.visible = true
	_flow_title.text = tr("Puzzle packs")
	if _child != null:
		_child.queue_free()
	var packs: PacksScreen = (load(packs_scene_path) as PackedScene).instantiate() as PacksScreen
	packs.setup(progress)
	_child = packs
	_content.add_child(packs)
	_stage = Stage.PACKS


## Opens the Solver screen in the flow; it keeps no progress.
func _open_solver() -> void:
	_message.text = ""
	_last_was_daily = false
	_last_was_packs = false
	_last_was_solver = true
	_page.visible = false
	_flow.visible = true
	_flow_title.text = tr("Solver")
	_show_child(solver_scene_path)
	_stage = Stage.SOLVER


func _on_daily_completed() -> void:
	if _stage != Stage.DAILY:
		return
	_daily.complete()
	_close_flow()


func _show_child(scene_path: String) -> void:
	if _child != null:
		_child.queue_free()
	_child = (load(scene_path) as PackedScene).instantiate()
	_content.add_child(_child)


func _on_lesson_completed(id: String) -> void:
	if _stage != Stage.LESSON:
		return
	_stage = Stage.PRACTICE
	progress.mark_lesson_completed(id)
	_show_child(practice_scene_path)
	var practice: PracticeScreen = _child as PracticeScreen
	practice.practice_completed.connect(_on_practice_completed)
	if not practice.start_practice(id):
		_fail_flow(tr("The practice could not be started."))


func _on_practice_completed(id: String) -> void:
	if _stage != Stage.PRACTICE:
		return
	progress.mark_practice_completed(id)
	_close_flow()


## Returns to the path and shows [param text] (already translated) as the reason the lesson or practice did not open.
func _fail_flow(text: String) -> void:
	_close_flow()
	_message.text = text


## Frees the lesson/practice and returns to the path; progress is left as it is.
func _close_flow() -> void:
	_stage = Stage.NONE
	_daily = null
	if _child != null:
		_child.queue_free()
		_child = null
	_flow.visible = false
	_page.visible = true
	_refresh()
	_focus_path()


func _apply_style() -> void:
	%Background.color = background_color
	_apply_texts()
	_title.add_theme_font_size_override(&"font_size", title_font_size)
	_title.add_theme_color_override(&"font_color", body_color)
	_title.custom_minimum_size.y = title_height
	_stats.add_theme_font_size_override(&"font_size", stats_font_size)
	_stats.add_theme_color_override(&"font_color", body_color)
	_stats.custom_minimum_size.y = stats_min_height
	_message.add_theme_font_size_override(&"font_size", message_font_size)
	_message.add_theme_color_override(&"font_color", message_color)
	_message.custom_minimum_size.y = message_min_height
	_scroll.scroll_deadzone = scroll_deadzone
	_scroll.follow_focus = true
	_margin.add_theme_constant_override(&"margin_bottom", node_gap)
	_nodes.add_theme_constant_override(&"separation", node_gap)
	var header := _flat_box(header_color, 0)
	_header.add_theme_stylebox_override(&"panel", header)
	_back_button.custom_minimum_size = Vector2(back_button_width, maxf(back_button_height, BoardView.MIN_TAP_SIZE))
	_back_button.add_theme_font_size_override(&"font_size", back_font_size)
	var back_focus := _flat_box(focus_color, corner_radius)
	back_focus.draw_center = false
	back_focus.set_border_width_all(4)
	back_focus.border_color = focus_color
	_back_button.add_theme_stylebox_override(&"focus", back_focus)
	var back := _flat_box(back_button_color, corner_radius)
	for state: StringName in [&"normal", &"hover", &"pressed", &"hover_pressed"]:
		_back_button.add_theme_stylebox_override(state, back)
	for color_name: StringName in [&"font_color", &"font_hover_color", &"font_pressed_color", &"font_hover_pressed_color", &"font_focus_color"]:
		_back_button.add_theme_color_override(color_name, Color("#FFFFFF"))
	_settings_button.custom_minimum_size = Vector2(settings_button_width, maxf(back_button_height, BoardView.MIN_TAP_SIZE))
	_settings_button.add_theme_font_size_override(&"font_size", back_font_size)
	_settings_button.add_theme_stylebox_override(&"focus", back_focus)
	for state: StringName in [&"normal", &"hover", &"pressed", &"hover_pressed"]:
		_settings_button.add_theme_stylebox_override(state, back)
	for color_name: StringName in [&"font_color", &"font_hover_color", &"font_pressed_color", &"font_hover_pressed_color", &"font_focus_color"]:
		_settings_button.add_theme_color_override(color_name, Color("#FFFFFF"))
	_daily_button.custom_minimum_size = Vector2(node_width, maxf(daily_height, BoardView.MIN_TAP_SIZE))
	_daily_button.add_theme_font_size_override(&"font_size", node_font_size)
	_daily_button.clip_text = true
	_daily_button.add_theme_stylebox_override(&"focus", back_focus)
	_packs_button.custom_minimum_size = Vector2(node_width, maxf(packs_height, BoardView.MIN_TAP_SIZE))
	_packs_button.add_theme_font_size_override(&"font_size", node_font_size)
	_packs_button.clip_text = true
	_packs_button.add_theme_stylebox_override(&"focus", back_focus)
	var packs_box := _flat_box(packs_color, corner_radius)
	for state: StringName in [&"normal", &"hover", &"pressed", &"hover_pressed"]:
		_packs_button.add_theme_stylebox_override(state, packs_box)
	for color_name: StringName in [&"font_color", &"font_hover_color", &"font_pressed_color", &"font_hover_pressed_color", &"font_focus_color"]:
		_packs_button.add_theme_color_override(color_name, packs_text_color)
	_solver_button.custom_minimum_size = Vector2(node_width, maxf(solver_height, BoardView.MIN_TAP_SIZE))
	_solver_button.add_theme_font_size_override(&"font_size", node_font_size)
	_solver_button.clip_text = true
	_solver_button.add_theme_stylebox_override(&"focus", back_focus)
	var solver_box := _flat_box(solver_color, corner_radius)
	for state: StringName in [&"normal", &"hover", &"pressed", &"hover_pressed"]:
		_solver_button.add_theme_stylebox_override(state, solver_box)
	for color_name: StringName in [&"font_color", &"font_hover_color", &"font_pressed_color", &"font_hover_pressed_color", &"font_focus_color"]:
		_solver_button.add_theme_color_override(color_name, solver_text_color)
	%HeaderRow.add_theme_constant_override(&"separation", header_gap)
	_flow_title.add_theme_font_size_override(&"font_size", back_font_size)
	_flow_title.add_theme_color_override(&"font_color", body_color)


# Texts that do not change with progress; called again on a language change.
func _apply_texts() -> void:
	_title.text = tr("Sudoku Apprentice")
	_back_button.text = tr("Back")
	_settings_button.text = tr("Settings")
	_packs_button.text = tr("Puzzle packs")
	_solver_button.text = tr("Solver")


func _flat_box(color: Color, radius: int) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = color
	box.set_corner_radius_all(radius)
	return box
