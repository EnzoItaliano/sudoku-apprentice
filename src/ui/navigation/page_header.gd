class_name PageHeader
extends PanelContainer
## The header band of a page or of a lesson/puzzle flow: a title, with an optional
## Back button before it.
##
## Example:
## [codeblock]
## var header := PageHeader.new()
## add_child(header)
## header.set_title(tr("Puzzle packs"))
## header.show_back(true)
## header.back_pressed.connect(close_it)
## [/codeblock]

## Emitted when the player presses Back.
signal back_pressed

## Title font size.
@export var title_font_size: int = 22
## Back button font size.
@export var back_font_size: int = 20
## Height of the Back button and of the header; at least [constant BoardView.MIN_TAP_SIZE].
@export var header_height: float = 52.0
## Width of the Back button, in pixels.
@export var back_button_width: float = 110.0
## Gap between the Back button and the title, in pixels.
@export var header_gap: int = 14
## Space left of the title when there is no Back button, in pixels.
@export var side_margin: int = 24
## Corner radius of the Back button, in pixels.
@export var corner_radius: int = 18

var _back := Button.new()
var _title := Label.new()


# Built here, not in _ready, so the setters work before the header enters the tree.
func _init() -> void:
	var row := HBoxContainer.new()
	add_child(row)
	_back.visible = false
	_back.pressed.connect(back_pressed.emit)
	row.add_child(_back)
	_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_title.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_title.clip_text = true
	row.add_child(_title)


func _ready() -> void:
	var height: float = maxf(header_height, BoardView.MIN_TAP_SIZE)
	_title.get_parent().add_theme_constant_override(&"separation", header_gap)
	_title.custom_minimum_size.y = height
	_title.add_theme_font_size_override(&"font_size", title_font_size)
	_back.custom_minimum_size = Vector2(back_button_width, height)
	_back.add_theme_font_size_override(&"font_size", back_font_size)
	_apply_colors(UiPalette.current())
	UiPalette.watch(_apply_colors)
	_back.text = tr("Back")
	show_back(_back.visible)


# Also called when the palette in use changes (story 044).
func _apply_colors(palette: UiPalette) -> void:
	add_theme_stylebox_override(&"panel", UiStyle.flat_box(palette.header, 0))
	_title.add_theme_color_override(&"font_color", palette.on_header)
	UiStyle.style_button(_back, palette.secondary, palette.on_secondary, palette.focus, corner_radius)


func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSLATION_CHANGED and is_node_ready():
		_back.text = tr("Back")


## Sets the (already translated) title.
func set_title(title: String) -> void:
	_title.text = title


## The title shown.
func title() -> String:
	return _title.text


## Shows or hides the Back button.
func show_back(shown: bool) -> void:
	_back.visible = shown
	var margin := StyleBoxEmpty.new()
	margin.content_margin_left = 0 if shown else side_margin
	_title.add_theme_stylebox_override(&"normal", margin)


## The Back button.
func back_button() -> Button:
	return _back
