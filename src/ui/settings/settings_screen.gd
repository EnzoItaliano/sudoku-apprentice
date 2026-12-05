class_name SettingsScreen
extends Control
## The settings page (story 020): one button per language from the languages data file,
## each shown by its own name (never translated), the active one marked. Choosing one
## asks [SettingsState] to switch; this screen holds no settings of its own.
##
## Example:
## [codeblock]
## var screen: SettingsScreen = preload("res://src/ui/settings/settings_screen.tscn").instantiate()
## screen.setup(settings, SettingsStore.load_language_entries(path))  # before add_child
## screen.back_requested.connect(close_it)
## add_child(screen)
## [/codeblock]

## Emitted when the player presses Back (button, Esc or gamepad B).
signal back_requested

## Whether the header offers Back. Off when the page is a tab (the tab bar leaves it);
## the back action still emits [signal back_requested].
@export var show_back_button: bool = true

@export_group("Style")
## Page title font size.
@export var title_font_size: int = 24
## Heading and button font size.
@export var font_size: int = 20
## Height of a language button; at least [constant BoardView.MIN_TAP_SIZE].
@export var option_height: float = 64.0
## Vertical gap between language buttons, in pixels.
@export var option_gap: int = 12
## Side margin of the language list, in pixels.
@export var side_margin: int = 24
## Height of the Back button; at least [constant BoardView.MIN_TAP_SIZE].
@export var back_button_height: float = 52.0
## Width of the Back button, in pixels.
@export var back_button_width: float = 110.0
## Height of the heading line, in pixels.
@export var heading_height: float = 48.0
## Gap between the Back button and the title, in pixels.
@export var header_gap: int = 14
## Corner radius of buttons, in pixels.
@export var corner_radius: int = 18
## Width of the list's scrollbar, in pixels.
@export var scrollbar_width: int = 8

var _palette: UiPalette = UiPalette.current()
var _settings: SettingsState
var _entries: Array[Dictionary] = []
var _buttons: Dictionary = {}

@onready var _back_button: Button = %BackButton
@onready var _title: Label = %Title
@onready var _heading: Label = %Heading
@onready var _languages: VBoxContainer = %Languages


## Supplies the settings to show and the language entries ([code]{"code", "name"}[/code])
## to list. Call before the screen enters the tree.
func setup(settings: SettingsState, entries: Array[Dictionary]) -> void:
	_settings = settings
	_entries = entries


func _ready() -> void:
	_apply_style()
	_build_options()
	_back_button.pressed.connect(back_requested.emit)
	_settings.language_changed.connect(_on_language_changed)
	_apply_texts()
	_refresh()
	restore_focus()


## Puts keyboard focus on the current language's button.
func restore_focus() -> void:
	var current: Button = _buttons.get(_settings.language) as Button
	if current != null:
		current.grab_focus.call_deferred(FocusCue.is_hidden())


func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSLATION_CHANGED and is_node_ready():
		_apply_texts()
		_refresh()


func _unhandled_input(event: InputEvent) -> void:
	if is_visible_in_tree() and event.is_action_pressed(&"back"):
		get_viewport().set_input_as_handled()
		back_requested.emit()


func _on_language_changed(_code: String) -> void:
	_apply_texts()
	_refresh()


func _on_option_pressed(code: String) -> void:
	# Choosing the active language is a no-op in SettingsState: nothing emitted, nothing saved.
	_settings.set_language(code)


func _build_options() -> void:
	for entry: Dictionary in _entries:
		var button := Button.new()
		button.custom_minimum_size.y = maxf(option_height, BoardView.MIN_TAP_SIZE)
		button.add_theme_font_size_override(&"font_size", font_size)
		button.clip_text = true
		button.add_theme_stylebox_override(&"focus", UiStyle.focus_box(_palette.focus, corner_radius))
		button.pressed.connect(_on_option_pressed.bind(entry["code"]))
		_languages.add_child(button)
		_buttons[entry["code"]] = button


# Language names are shown as written in the data file and never go through tr().
# The active one is marked by a second line and a different fill, not by colour alone.
func _refresh() -> void:
	for entry: Dictionary in _entries:
		var button: Button = _buttons[entry["code"]]
		var active: bool = entry["code"] == _settings.language
		button.text = "%s\n%s" % [entry["name"], tr("Current language")] if active else entry["name"]
		var box := UiStyle.flat_box(_palette.primary if active else _palette.secondary, corner_radius)
		for state: StringName in [&"normal", &"hover", &"pressed", &"hover_pressed"]:
			button.add_theme_stylebox_override(state, box)
		var text_color: Color = _palette.on_primary if active else _palette.on_secondary
		for color_name: StringName in [&"font_color", &"font_hover_color", &"font_pressed_color", &"font_hover_pressed_color", &"font_focus_color"]:
			button.add_theme_color_override(color_name, text_color)


func _apply_texts() -> void:
	_title.text = tr("Settings")
	_back_button.text = tr("Back")
	_heading.text = tr("Language")


func _apply_style() -> void:
	%Background.color = _palette.background
	_title.add_theme_font_size_override(&"font_size", title_font_size)
	_title.add_theme_color_override(&"font_color", _palette.on_header)
	_heading.add_theme_font_size_override(&"font_size", font_size)
	_heading.add_theme_color_override(&"font_color", _palette.text)
	_heading.custom_minimum_size.y = heading_height
	var heading_box := StyleBoxEmpty.new()
	heading_box.content_margin_left = side_margin
	_heading.add_theme_stylebox_override(&"normal", heading_box)
	%Header.add_theme_stylebox_override(&"panel", UiStyle.flat_box(_palette.header, 0))
	%HeaderRow.add_theme_constant_override(&"separation", header_gap)
	_back_button.custom_minimum_size = Vector2(back_button_width, maxf(back_button_height, BoardView.MIN_TAP_SIZE))
	_back_button.add_theme_font_size_override(&"font_size", font_size)
	_back_button.add_theme_stylebox_override(&"focus", UiStyle.focus_box(_palette.focus, corner_radius))
	var back := UiStyle.flat_box(_palette.secondary, corner_radius)
	for state: StringName in [&"normal", &"hover", &"pressed", &"hover_pressed"]:
		_back_button.add_theme_stylebox_override(state, back)
	for color_name: StringName in [&"font_color", &"font_hover_color", &"font_pressed_color", &"font_hover_pressed_color", &"font_focus_color"]:
		_back_button.add_theme_color_override(color_name, _palette.on_secondary)
	_back_button.visible = show_back_button
	if not show_back_button:
		_title.custom_minimum_size.y = _back_button.custom_minimum_size.y
		var title_box := StyleBoxEmpty.new()
		title_box.content_margin_left = side_margin
		_title.add_theme_stylebox_override(&"normal", title_box)
	var margin: MarginContainer = %Margin
	for side: StringName in [&"margin_left", &"margin_right", &"margin_bottom"]:
		margin.add_theme_constant_override(side, side_margin if side != &"margin_bottom" else option_gap)
	_languages.add_theme_constant_override(&"separation", option_gap)
	var scroll: ScrollContainer = %Scroll
	scroll.follow_focus = true
	UiStyle.style_scrollbar(scroll.get_v_scroll_bar(), _palette.scrollbar_track,
			_palette.scrollbar_grabber, _palette.primary_pressed, scrollbar_width)
