class_name PathNode
extends Button
## One technique on the [LessonPath]: a numbered disc with the technique's name and
## state beside it. The whole of it is the tap target. Done, available and locked
## differ by size, outline, badge, text and weight, besides color.
##
## Example:
## [codeblock]
## node.show_technique(4, tr("Hidden Pair"), tr("Available"), ProgressState.Status.AVAILABLE)
## node.place(Vector2(348, 456), false, 262.0)
## [/codeblock]

@export_group("Discs")
## Radius of a completed node's disc, in pixels.
@export var completed_radius: float = 38.0
## Radius of an available node's disc, inside its ring.
@export var available_radius: float = 40.0
## Radius of the ring only an available node has (its outer edge adds half the width).
@export var ring_radius: float = 49.0
## Width of that ring, in pixels.
@export var ring_width: float = 5.0
## Radius of a locked node's dashed outline.
@export var locked_radius: float = 34.0
## Dashes in a locked node's outline.
@export var dash_count: int = 18
## Radius of the check or padlock badge.
@export var badge_radius: float = 15.0

@export_group("Layout")
## Height of the tap target; at least [constant BoardView.MIN_TAP_SIZE]. It must not
## exceed the path's node spacing.
@export var node_height: float = 116.0
## Space the tap target keeps around the disc's centre, in pixels.
@export var disc_reach: float = 58.0
## Distance from the disc's centre to its label, in pixels.
@export var label_offset: float = 66.0
## Space between the label and the outer edge of the tap target, in pixels.
@export var label_padding: float = 8.0
## Name font size.
@export var name_font_size: int = 21
## State font size.
@export var state_font_size: int = 17
## Number font size.
@export var number_font_size: int = 30
## Corner radius of the focus ring, in pixels.
@export var corner_radius: int = 18

var _palette: UiPalette = UiPalette.current()
var _texts := VBoxContainer.new()
var _name := Label.new()
var _state := Label.new()
var _bold: Font
var _number: int = 0
var _status: ProgressState.Status = ProgressState.Status.LOCKED
## The size the label column is held at.
var _texts_size: Vector2
## The disc's centre, in this button's coordinates.
var _center: Vector2


# Built here so the node can be filled in before it enters the tree.
func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_PASS
	_texts.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_texts.alignment = BoxContainer.ALIGNMENT_CENTER
	_texts.add_theme_constant_override(&"separation", 0)
	add_child(_texts)
	for label: Label in [_name, _state]:
		label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		_texts.add_child(label)
	_texts.minimum_size_changed.connect(_fit_texts, CONNECT_DEFERRED)


func _ready() -> void:
	_bold = UiStyle.bold_font(get_theme_default_font())
	var empty := StyleBoxEmpty.new()
	for style: StringName in [&"normal", &"hover", &"pressed", &"hover_pressed", &"disabled"]:
		add_theme_stylebox_override(style, empty)
	_palette = UiPalette.current()
	add_theme_stylebox_override(&"focus", UiStyle.focus_box(_palette.focus, corner_radius))
	UiPalette.watch(_on_palette_changed)
	_name.add_theme_font_size_override(&"font_size", name_font_size)
	_state.add_theme_font_size_override(&"font_size", state_font_size)
	button_down.connect(queue_redraw)
	button_up.connect(queue_redraw)
	_apply_status()


## Shows the technique: its [param number] on the path and the already translated
## [param technique_name] and [param state_text].
func show_technique(number: int, technique_name: String, state_text: String,
		status: ProgressState.Status) -> void:
	_number = number
	_status = status
	_name.text = technique_name
	_state.text = state_text
	accessibility_name = "%d. %s, %s" % [number, technique_name, state_text]
	if is_node_ready():
		_apply_status()


## The technique name shown.
func technique_text() -> String:
	return _name.text


## The state text shown.
func state_text() -> String:
	return _state.text


## Puts the disc's centre at [param center] (parent coordinates), with a label
## [param label_width] wide on its right or left.
func place(center: Vector2, label_on_right: bool, label_width: float) -> void:
	var height: float = maxf(node_height, BoardView.MIN_TAP_SIZE)
	var width: float = disc_reach + label_offset + label_width + label_padding
	var left: float = center.x - disc_reach if label_on_right else center.x + disc_reach - width
	position = Vector2(left, center.y - height / 2.0)
	size = Vector2(width, height)
	_center = center - position
	_texts.position = Vector2(_center.x + label_offset if label_on_right else label_padding, 0)
	_texts_size = Vector2(label_width, height)
	_fit_texts()
	var alignment: HorizontalAlignment = HORIZONTAL_ALIGNMENT_LEFT if label_on_right else HORIZONTAL_ALIGNMENT_RIGHT
	_name.horizontal_alignment = alignment
	_state.horizontal_alignment = alignment
	queue_redraw()


# A wrapping label asks for a great height until it has its width, which stretches
# the column; shrink it back once the label settles, so the text stays centred.
func _fit_texts() -> void:
	_texts.size = _texts_size


func _on_palette_changed(palette: UiPalette) -> void:
	_palette = palette
	add_theme_stylebox_override(&"focus", UiStyle.focus_box(_palette.focus, corner_radius))
	_apply_status()


func _apply_status() -> void:
	var name_color: Color = _palette.text
	var state_color: Color = _palette.muted_text
	match _status:
		ProgressState.Status.COMPLETED:
			state_color = _palette.success_text
		ProgressState.Status.AVAILABLE:
			state_color = _palette.info_text
		_:
			name_color = _palette.muted_text
	if _status == ProgressState.Status.AVAILABLE:
		_name.add_theme_font_override(&"font", _bold)
	else:
		_name.remove_theme_font_override(&"font")
	_name.add_theme_color_override(&"font_color", name_color)
	_state.add_theme_color_override(&"font_color", state_color)
	queue_redraw()


func _draw() -> void:
	var number_color: Color
	match _status:
		ProgressState.Status.COMPLETED:
			draw_circle(_center, completed_radius, _palette.completed, true, -1.0, true)
			number_color = _palette.on_completed
		ProgressState.Status.AVAILABLE:
			# The background disc hides the path line inside the ring.
			draw_circle(_center, ring_radius, _palette.background, true, -1.0, true)
			draw_circle(_center, ring_radius, _palette.primary, false, ring_width, true)
			var fill: Color = _palette.primary_pressed if get_draw_mode() == DRAW_PRESSED else _palette.primary
			draw_circle(_center, available_radius, fill, true, -1.0, true)
			number_color = _palette.on_primary
		_:
			draw_circle(_center, locked_radius + 2.0, _palette.disabled, true, -1.0, true)
			for i: int in dash_count:
				var from: float = i * TAU / dash_count
				draw_arc(_center, locked_radius, from, from + TAU / dash_count * 0.6, 6, _palette.on_disabled, 3.0, true)
			number_color = _palette.on_disabled
	var text: String = str(_number)
	var text_width: float = _bold.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, number_font_size).x
	var baseline: float = (_bold.get_ascent(number_font_size) - _bold.get_descent(number_font_size)) / 2.0
	draw_string(_bold, Vector2(roundf(_center.x - text_width / 2.0), roundf(_center.y + baseline)), text,
			HORIZONTAL_ALIGNMENT_LEFT, -1, number_font_size, number_color)
	if _status == ProgressState.Status.COMPLETED:
		_draw_check_badge(_center + Vector2.ONE * completed_radius * 0.71)
	elif _status == ProgressState.Status.LOCKED:
		_draw_lock_badge(_center + Vector2.ONE * locked_radius * 0.72)


func _draw_check_badge(at: Vector2) -> void:
	draw_circle(at, badge_radius, _palette.surface, true, -1.0, true)
	draw_circle(at, badge_radius, _palette.completed, false, 3.0, true)
	draw_polyline(PackedVector2Array([at + Vector2(-7, 0), at + Vector2(-2, 5), at + Vector2(7, -5)]),
			_palette.completed, 3.5, true)


func _draw_lock_badge(at: Vector2) -> void:
	var color: Color = _palette.on_disabled
	draw_circle(at, badge_radius, _palette.surface, true, -1.0, true)
	draw_circle(at, badge_radius, color, false, 2.0, true)
	draw_arc(at + Vector2(0, -3), 4.5, PI, TAU, 16, color, 2.5, true)
	draw_line(at + Vector2(-4.5, -3), at + Vector2(-4.5, 0), color, 2.5)
	draw_line(at + Vector2(4.5, -3), at + Vector2(4.5, 0), color, 2.5)
	draw_style_box(UiStyle.flat_box(color, 2), Rect2(at + Vector2(-7, -1), Vector2(14, 10)))
