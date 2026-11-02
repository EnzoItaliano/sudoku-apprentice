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
## Colour of the "locked" message.
@export var message_color: Color = Color("#D93636")
## Background of the lesson/practice header bar.
@export var header_color: Color = Color("#FFFFFF")
## Back button fill.
@export var back_button_color: Color = Color("#1CB0F6")
## Title font size.
@export var title_font_size: int = 28
## Message font size.
@export var message_font_size: int = 18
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
## Horizontal zigzag offset of every other node, in pixels.
@export var zigzag_offset: int = 24
## Corner radius of nodes and buttons, in pixels.
@export var corner_radius: int = 18
## Height of the header bar's buttons; at least [constant BoardView.MIN_TAP_SIZE].
@export var back_button_height: float = 52.0
## Width of the Back button, in pixels.
@export var back_button_width: float = 110.0
## Height of the message line so the list does not jump, in pixels.
@export var message_min_height: float = 52.0

## The progress being displayed. Null before ready unless set via [method setup].
var progress: ProgressState

var _ids: Array[String] = []
var _names: Dictionary = {}
var _buttons: Dictionary = {}
var _child: Node

@onready var _page: VBoxContainer = %Page
@onready var _title: Label = %Title
@onready var _message: Label = %Message
@onready var _margin: MarginContainer = %Margin
@onready var _nodes: VBoxContainer = %Nodes
@onready var _flow: VBoxContainer = %Flow
@onready var _header: PanelContainer = %Header
@onready var _back_button: Button = %BackButton
@onready var _flow_title: Label = %FlowTitle
@onready var _content: Control = %Content


## Supplies the progress to display (for tests and the save story). Call before
## the screen enters the tree, or any time to swap it and refresh.
func setup(new_progress: ProgressState) -> void:
	progress = new_progress
	if is_node_ready():
		_connect_progress()
		_refresh()


## The path node button for [param technique_id] (null if unknown).
func node_button(technique_id: String) -> Button:
	return _buttons.get(technique_id) as Button


func _ready() -> void:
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
	_back_button.pressed.connect(_close_flow)


func _connect_progress() -> void:
	if not progress.progress_changed.is_connected(_refresh):
		progress.progress_changed.connect(_refresh)


func _build_nodes() -> void:
	var i: int = 0
	for id: String in _ids:
		var row := HBoxContainer.new()
		row.alignment = BoxContainer.ALIGNMENT_CENTER
		var button := Button.new()
		button.focus_mode = Control.FOCUS_NONE
		button.custom_minimum_size = Vector2(node_width, maxf(node_height, BoardView.MIN_TAP_SIZE))
		button.add_theme_font_size_override(&"font_size", node_font_size)
		button.clip_text = true
		button.pressed.connect(_on_node_pressed.bind(id))
		row.add_child(button)
		# Zigzag: shift every other node sideways with an invisible spacer.
		var spacer := Control.new()
		spacer.custom_minimum_size.x = zigzag_offset * 2
		spacer.mouse_filter = Control.MOUSE_FILTER_IGNORE
		if i % 2 == 0:
			row.add_child(spacer)
			row.move_child(spacer, 0)
			spacer.custom_minimum_size.x = 0
		else:
			row.add_child(spacer)
			spacer.custom_minimum_size.x = 0
			button.custom_minimum_size.x = node_width - zigzag_offset
		_nodes.add_child(row)
		_buttons[id] = button
		i += 1


func _refresh() -> void:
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
		for color_name: StringName in [&"font_color", &"font_hover_color", &"font_pressed_color", &"font_hover_pressed_color", &"font_disabled_color"]:
			button.add_theme_color_override(color_name, text_color)
		i += 1


func _on_node_pressed(id: String) -> void:
	if progress.status(id) == ProgressState.Status.LOCKED:
		var index: int = _ids.find(id)
		_message.text = tr("Locked. Finish \"%s\" first.") % tr(_names[_ids[maxi(index - 1, 0)]])
		return
	_message.text = ""
	_open_flow(id)


func _open_flow(id: String) -> void:
	_page.visible = false
	_flow.visible = true
	_flow_title.text = tr(_names[id])
	_show_child(lesson_scene_path)
	var lesson: LessonScreen = _child as LessonScreen
	lesson.lesson_completed.connect(_on_lesson_completed)
	lesson.start_lesson(id)


func _show_child(scene_path: String) -> void:
	if _child != null:
		_child.queue_free()
	_child = (load(scene_path) as PackedScene).instantiate()
	_content.add_child(_child)


func _on_lesson_completed(id: String) -> void:
	progress.mark_lesson_completed(id)
	_show_child(practice_scene_path)
	var practice: PracticeScreen = _child as PracticeScreen
	practice.practice_completed.connect(_on_practice_completed)
	practice.start_practice(id)


func _on_practice_completed(id: String) -> void:
	progress.mark_practice_completed(id)
	_close_flow()


## Frees the lesson/practice and returns to the path; progress is left as it is.
func _close_flow() -> void:
	if _child != null:
		_child.queue_free()
		_child = null
	_flow.visible = false
	_page.visible = true
	_refresh()


func _apply_style() -> void:
	%Background.color = background_color
	_title.text = tr("Sudoku Apprentice")
	_title.add_theme_font_size_override(&"font_size", title_font_size)
	_title.add_theme_color_override(&"font_color", body_color)
	_title.custom_minimum_size.y = 64
	_message.add_theme_font_size_override(&"font_size", message_font_size)
	_message.add_theme_color_override(&"font_color", message_color)
	_message.custom_minimum_size.y = message_min_height
	for side: StringName in [&"margin_top", &"margin_bottom"]:
		_margin.add_theme_constant_override(side, node_gap)
	_nodes.add_theme_constant_override(&"separation", node_gap)
	var header := _flat_box(header_color, 0)
	_header.add_theme_stylebox_override(&"panel", header)
	_back_button.text = tr("Back")
	_back_button.custom_minimum_size = Vector2(back_button_width, maxf(back_button_height, BoardView.MIN_TAP_SIZE))
	_back_button.add_theme_font_size_override(&"font_size", back_font_size)
	var back := _flat_box(back_button_color, corner_radius)
	for state: StringName in [&"normal", &"hover", &"pressed", &"hover_pressed"]:
		_back_button.add_theme_stylebox_override(state, back)
	for color_name: StringName in [&"font_color", &"font_hover_color", &"font_pressed_color", &"font_hover_pressed_color"]:
		_back_button.add_theme_color_override(color_name, Color("#FFFFFF"))
	%HeaderRow.add_theme_constant_override(&"separation", 14)
	_flow_title.add_theme_font_size_override(&"font_size", back_font_size)
	_flow_title.add_theme_color_override(&"font_color", body_color)


func _flat_box(color: Color, radius: int) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = color
	box.set_corner_radius_all(radius)
	return box
