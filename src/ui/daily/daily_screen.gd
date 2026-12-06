class_name DailyScreen
extends Control
## The Daily tab (story 043): whether today's daily challenge (story 024) is still to
## be done, the XP it gives, and a button that asks to start it. After it is done the
## button replays it, which gives no further reward.
##
## It only displays the [ProgressState]; the [MainNavigator] answers
## [signal start_requested].
##
## Example:
## [codeblock]
## var screen: DailyScreen = preload("res://src/ui/daily/daily_screen.tscn").instantiate()
## screen.setup(my_progress)  # before add_child
## screen.start_requested.connect(open_daily)
## add_child(screen)
## [/codeblock]

## Emitted when the player presses the start button.
signal start_requested

@export_group("Style")
## Status font size.
@export var status_font_size: int = 22
## Button font size.
@export var button_font_size: int = 22
## Message font size.
@export var message_font_size: int = 18
## Height of the start button; at least [constant BoardView.MIN_TAP_SIZE].
@export var button_height: float = 64.0
## Space around the card, in pixels.
@export var outer_margin: int = 24
## Space inside the card, in pixels.
@export var card_padding: int = 28
## Gap between the card's rows, in pixels.
@export var row_gap: int = 20
## Height of the area the icon is drawn in, in pixels.
@export var icon_height: float = 112.0
## Size of the icon, as a multiple of its 32 pixel design.
@export var icon_scale: float = 3.0
## Corner radius of the card and button, in pixels.
@export var corner_radius: int = 18

var _palette: UiPalette = UiPalette.current()
var _progress: ProgressState

@onready var _header: PageHeader = %Header
@onready var _icon: LineIcon = %Icon
@onready var _status: Label = %Status
@onready var _start_button: Button = %StartButton
@onready var _message: Label = %Message


## Supplies the progress to display. Call before the screen enters the tree.
func setup(progress: ProgressState) -> void:
	_progress = progress


## The button that starts today's challenge.
func start_button() -> Button:
	return _start_button


## The status line shown.
func status_text() -> String:
	return _status.text


## Redraws the status from the progress (a new day makes the challenge available again).
func refresh() -> void:
	if _progress == null or not is_node_ready():
		return
	var done: bool = _progress.is_daily_done()
	var state: String = tr("Done today. You earned %d XP.") if done else tr("Available: %d XP")
	_status.text = state % _progress.reward("xp_per_daily")
	# Done and available differ by icon and button text, besides color.
	_icon.kind = LineIcon.Kind.CHECK if done else LineIcon.Kind.DAILY
	_icon.color = _palette.completed if done else _palette.primary
	_start_button.text = tr("Play again") if done else tr("Start")
	UiStyle.style_button(_start_button, _palette.secondary if done else _palette.primary,
			_palette.on_secondary if done else _palette.on_primary, _palette.focus, corner_radius)


## Shows [param text] (already translated) as the reason the challenge did not open.
func show_message(text: String) -> void:
	_message.text = text
	_message.visible = not text.is_empty()


## Hides the message.
func clear_message() -> void:
	show_message("")


## Puts keyboard focus on the start button.
func restore_focus() -> void:
	_start_button.grab_focus.call_deferred(FocusCue.is_hidden())


func _ready() -> void:
	_palette = UiPalette.current()
	_apply_style()
	UiPalette.watch(_on_palette_changed)
	_start_button.pressed.connect(_on_start_pressed)
	if _progress != null:
		_progress.progress_changed.connect(refresh)
	_apply_texts()
	refresh()


func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSLATION_CHANGED and is_node_ready():
		_apply_texts()
		clear_message()  # a shown message is in the old language
		refresh()


func _on_start_pressed() -> void:
	clear_message()
	start_requested.emit()


func _apply_texts() -> void:
	_header.set_title(tr("Daily challenge"))


func _on_palette_changed(palette: UiPalette) -> void:
	_palette = palette
	_apply_style()
	refresh()


func _apply_style() -> void:
	%Background.color = _palette.background
	for side: StringName in [&"margin_left", &"margin_top", &"margin_right", &"margin_bottom"]:
		%Margin.add_theme_constant_override(side, outer_margin)
	var card := UiStyle.flat_box(_palette.surface, corner_radius)
	card.set_content_margin_all(card_padding)
	%Card.add_theme_stylebox_override(&"panel", card)
	%CardContent.add_theme_constant_override(&"separation", row_gap)
	_icon.custom_minimum_size.y = icon_height
	_icon.icon_scale = icon_scale
	_status.add_theme_font_size_override(&"font_size", status_font_size)
	_status.add_theme_color_override(&"font_color", _palette.text)
	_start_button.custom_minimum_size.y = maxf(button_height, BoardView.MIN_TAP_SIZE)
	_start_button.add_theme_font_size_override(&"font_size", button_font_size)
	_message.add_theme_font_size_override(&"font_size", message_font_size)
	_message.add_theme_color_override(&"font_color", _palette.error_text)
