class_name NavButton
extends Button
## One tab of the [NavBar]: an icon above a label. The current tab is marked by a bar
## on top, a pill behind the icon and a bold label, besides its color.

## Width of the bar above the current tab, in pixels.
@export var marker_width: float = 68.0
## Height of the bar above the current tab, in pixels.
@export var marker_height: float = 6.0
## Size of the pill behind the current tab's icon, in pixels.
@export var pill_size: Vector2 = Vector2(64, 40)
## Top of the pill, in pixels from the top of the tab.
@export var pill_top: float = 12.0
## Top of the label, in pixels from the top of the tab.
@export var label_top: float = 56.0
## Label font size.
@export var label_font_size: int = 16
## Least space left free beside the label, in pixels (both sides together).
@export var label_padding: float = 8.0
## Corner radius of the focus ring, in pixels.
@export var focus_radius: int = 14

var _palette: UiPalette = UiPalette.current()
var _icon := LineIcon.new()
var _label := Label.new()
var _bold: Font
var _current: bool = false


func _init(kind: LineIcon.Kind = LineIcon.Kind.LEARN) -> void:
	_icon.kind = kind


func _ready() -> void:
	_bold = UiStyle.bold_font(get_theme_default_font())
	var empty := StyleBoxEmpty.new()
	for state: StringName in [&"normal", &"hover", &"pressed", &"hover_pressed"]:
		add_theme_stylebox_override(state, empty)
	_palette = UiPalette.current()
	add_theme_stylebox_override(&"focus", UiStyle.focus_box(_palette.focus, focus_radius))
	UiPalette.watch(_on_palette_changed)
	_icon.size = pill_size
	add_child(_icon)
	_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_label.add_theme_font_size_override(&"font_size", label_font_size)
	add_child(_label)
	resized.connect(_layout)
	_apply_current()


## Sets the (already translated) label.
func set_label(label_text: String) -> void:
	_label.text = label_text
	accessibility_name = label_text
	_update_minimum_width()


## The label shown under the icon.
func label_text() -> String:
	return _label.text


## Marks or unmarks this tab as the current one.
func set_current(current: bool) -> void:
	_current = current
	if is_node_ready():
		_apply_current()


## True when this tab is marked as the current one.
func is_current() -> bool:
	return _current


func _draw() -> void:
	if not _current:
		return
	var center: float = roundf(size.x / 2.0)
	var bar := Rect2(center - marker_width / 2.0, 0, marker_width, marker_height)
	draw_style_box(UiStyle.flat_box(_palette.primary, int(marker_height / 2.0)), bar)
	var pill := Rect2(Vector2(center - pill_size.x / 2.0, pill_top), pill_size)
	draw_style_box(UiStyle.flat_box(_palette.secondary, int(pill_size.y / 2.0)), pill)


func _on_palette_changed(palette: UiPalette) -> void:
	_palette = palette
	add_theme_stylebox_override(&"focus", UiStyle.focus_box(_palette.focus, focus_radius))
	_apply_current()  # re-colors the icon and label
	queue_redraw()  # the marker and pill are drawn with the palette


func _apply_current() -> void:
	var color: Color = _palette.on_secondary if _current else _palette.muted_text
	_icon.color = color
	_label.add_theme_color_override(&"font_color", color)
	if _current:
		_label.add_theme_font_override(&"font", _bold)
	else:
		_label.remove_theme_font_override(&"font")
	_update_minimum_width()
	_layout()
	queue_redraw()


# A long label widens its tab; the other tabs share the rest. Measured in the bold
# face, so the widths do not move when the current tab changes.
func _update_minimum_width() -> void:
	if _bold == null:
		return
	var text_width: float = _bold.get_string_size(_label.text, HORIZONTAL_ALIGNMENT_LEFT, -1, label_font_size).x
	custom_minimum_size.x = maxf(ceilf(text_width) + label_padding, BoardView.MIN_TAP_SIZE)


func _layout() -> void:
	_icon.position = Vector2(roundf((size.x - pill_size.x) / 2.0), pill_top)
	_label.position = Vector2(0, label_top)
	_label.size = Vector2(size.x, size.y - label_top)
	queue_redraw()
