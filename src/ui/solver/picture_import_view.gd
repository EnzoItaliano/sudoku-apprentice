class_name PictureImportView
extends Control
## The picture-import flow shown over the solver screen (story 029, Brief MVP feature
## 11): choose a picture, wait while it is read, then correct the puzzle next to the
## picture. Holds no game state: the accepted puzzle leaves through
## [signal puzzle_accepted] and goes to [method SolverScreen.load_puzzle].
##
## States ([enum State]): [b]CHOOSING[/b] explains and offers the picker. [b]READING[/b]
## waits for the worker thread; the UI stays live and the read can be cancelled.
## [b]CORRECTING[/b] shows the picture and an editable [BoardView] with unsure cells
## highlighted; every cell can be changed, and the text asks the player to compare the
## whole grid, because a digit lost to glare can read as an empty cell with no mark.
## [b]FAILED[/b] offers another picture or typing the puzzle, and shows no puzzle.
##
## Portrait stacks the picture over the grid in a scrolling page; a wide window puts
## them side by side. Keyboard and gamepad: [code]board_pencil[/code] (P, gamepad Y)
## moves between the grid and the buttons, as on the solver screen; [code]back[/code]
## closes the view.

## The player accepted the corrected puzzle: 81 characters, '.' for blanks.
signal puzzle_accepted(text: String)
## The player left without a puzzle (to type one, or by cancelling).
signal closed

## Screen states.
enum State {
	## Before a picture is chosen.
	CHOOSING,
	## A chosen file is being read.
	READING,
	## A puzzle was read and can be corrected.
	CORRECTING,
	## No puzzle came out; two ways forward are offered.
	FAILED,
}

## Width over height above which the picture and grid stand side by side.
const WIDE_RATIO: float = 1.1
## Height the board needs beyond its square grid (digit pad and margins), in pixels.
const BOARD_EXTRA_HEIGHT: float = 72.0

const BOARD_SCENE: PackedScene = preload("res://src/ui/board/board_view.tscn")

@export_group("Style")
## Page background.
@export var background_color: Color = Color("#F4FAEA")
## Background of the top panel.
@export var panel_color: Color = Color("#FFFFFF")
## Line under the top panel.
@export var panel_edge_color: Color = Color("#DDE3EE")
## Height of the line under the top panel, in pixels.
@export var panel_edge_width: int = 3
## Title colour.
@export var title_color: Color = Color("#2B3A67")
## Body text colour.
@export var body_color: Color = Color("#1F2A44")
## Colour of the failure message.
@export var error_color: Color = Color("#D93636")
## Outline of a button while it has keyboard focus.
@export var focus_color: Color = Color("#2B3A67")
## Fill of the main button.
@export var button_color: Color = Color("#58CC02")
## Fill of the other buttons.
@export var secondary_button_color: Color = Color("#1CB0F6")
## Button text colour.
@export var button_text_color: Color = Color("#FFFFFF")
## Title font size.
@export var title_font_size: int = 22
## Body font size.
@export var body_font_size: int = 18
## Button font size.
@export var button_font_size: int = 20
## Space around the panels' content, in pixels.
@export var panel_margin: int = 12
## Gap between rows and between buttons, in pixels.
@export var row_gap: int = 8
## Corner radius of the buttons, in pixels.
@export var button_radius: int = 14
## Space left and right of a button's text, in pixels.
@export var button_padding: int = 12
## Height of the buttons; at least [constant BoardView.MIN_TAP_SIZE].
@export var button_height: float = 52.0
## Height of the picture when stacked over the grid, in pixels.
@export var picture_height: float = 210.0
## Track of the page scrollbar.
@export var scrollbar_track_color: Color = Color("#EEF2F9")
## Handle of the page scrollbar.
@export var scrollbar_grabber_color: Color = Color("#9DAACB")
## Handle of the page scrollbar while pressed or hovered.
@export var scrollbar_active_color: Color = Color("#2B3A67")
## Width of the page scrollbar, in pixels.
@export var scrollbar_width: int = 10

var _state: State = State.CHOOSING
var _failure: RecognitionResult.Failure = RecognitionResult.Failure.NONE
var _picker_failed: bool = false
## Cells still marked unsure; a cell leaves the list when the player changes it.
var _unsure: Array[int] = []
## True while keys and pad drive the grid; false while they move over the buttons.
var _board_active: bool = true

var _importer: PictureImporter
var _background: ColorRect
var _title: Label
var _button_row: HFlowContainer
var _primary: Button
var _secondary: Button
var _tertiary: Button
var _scroll: ScrollContainer
var _content: BoxContainer
var _info: VBoxContainer
var _body: Label
var _picture: TextureRect
var _board_holder: Control
var _board: BoardView


func _ready() -> void:
	_importer = PictureImporter.new()
	add_child(_importer)
	_importer.read_started.connect(_on_read_started)
	_importer.read_finished.connect(show_result)
	_importer.pick_cancelled.connect(_on_pick_cancelled)
	_importer.picker_failed.connect(_on_picker_failed)
	_build()
	_primary.pressed.connect(_on_primary)
	_secondary.pressed.connect(_on_secondary)
	_tertiary.pressed.connect(close)
	_board.set_board(BoardState.new())
	_board.digit_placed.connect(_on_cell_changed.unbind(1))
	_board.digit_cleared.connect(_on_cell_changed)
	resized.connect(_update_layout)
	hide()
	_render()


func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSLATION_CHANGED and is_node_ready():
		_render()


func _input(event: InputEvent) -> void:
	if not visible or event is InputEventJoypadMotion:
		return
	if event.is_action_pressed(&"back"):
		close()
	elif _state == State.CORRECTING and event.is_action_pressed(&"board_pencil"):
		_board_active = not _board_active
		_apply_input_focus()
	else:
		return
	get_viewport().set_input_as_handled()


## Shows the view in its first state, ready to choose a picture.
func open() -> void:
	_state = State.CHOOSING
	_picker_failed = false
	show()
	_render()


## Leaves the view, dropping any read in progress and any puzzle being corrected.
func close() -> void:
	_importer.cancel()
	hide()
	_board.set_board(BoardState.new())
	_picture.texture = null
	closed.emit()


## The current state.
func state() -> State:
	return _state


## The board of the correction step (for the screenshot procedure).
func board_view() -> BoardView:
	return _board


## Reads the file at [param path] as if the player had chosen it in the picker.
func read_file(path: String) -> void:
	_importer.read_file(path)


## The grid being corrected as 81 characters, '.' for blanks.
func corrected_puzzle() -> String:
	var text: String = ""
	for digit: int in _board.entries:
		text += str(digit) if digit > 0 else "."
	return text


## Moves on from a finished read: to the correction step, or to the failure message.
func show_result(result: RecognitionResult) -> void:
	_picker_failed = false
	if not result.found():
		_failure = result.failure
		_state = State.FAILED
		_picture.texture = null
		_board.set_board(BoardState.new())
		_render()
		return
	_state = State.CORRECTING
	_board_active = true
	_picture.texture = ImageTexture.create_from_image(result.preview)
	_board.set_board(BoardState.new())
	# Assigned whole: set_entry would redraw the board once per cell. highlight_cells redraws.
	_board.entries = result.digits.duplicate()
	_unsure = result.unsure_cells()
	_board.highlight_cells(_unsure)
	_render()
	_scroll.scroll_vertical = 0


func _on_primary() -> void:
	match _state:
		State.CHOOSING, State.FAILED:
			_importer.pick()
		State.CORRECTING:
			puzzle_accepted.emit(corrected_puzzle())


func _on_secondary() -> void:
	match _state:
		State.CORRECTING:
			_importer.pick()
		State.READING:
			_importer.cancel()
			_state = State.CHOOSING
			_render()
		_:
			close()


func _on_read_started() -> void:
	_state = State.READING
	_render()


# A closed picker leaves the screen as it was.
func _on_pick_cancelled() -> void:
	_apply_input_focus()


func _on_picker_failed() -> void:
	_state = State.FAILED
	_board.set_board(BoardState.new())
	_picture.texture = null
	_picker_failed = true
	_render()


func _on_cell_changed(cell: int) -> void:
	_unsure.erase(cell)
	_board.highlight_cells(_unsure)
	_body.text = _correction_text()


func _render() -> void:
	var correcting: bool = _state == State.CORRECTING
	_picture.visible = correcting
	_board_holder.visible = correcting
	_tertiary.visible = correcting
	_primary.visible = _state != State.READING
	_body.remove_theme_color_override(&"font_color")
	_body.add_theme_color_override(&"font_color", error_color if _state == State.FAILED else body_color)
	match _state:
		State.CHOOSING:
			_title.text = tr("Read a puzzle from a picture")
			_body.text = tr("Choose a picture of a printed sudoku. Straight-on pictures work best. The picture stays on this device.")
			_primary.text = tr("Choose picture")
			_secondary.text = tr("Cancel")
		State.READING:
			_title.text = tr("Read a puzzle from a picture")
			_body.text = tr("Reading the picture...")
			_secondary.text = tr("Cancel")
		State.CORRECTING:
			_title.text = tr("Check the puzzle")
			_body.text = _correction_text()
			_primary.text = tr("Use this puzzle")
			_secondary.text = tr("Other picture")
			_tertiary.text = tr("Cancel")
		State.FAILED:
			_title.text = tr("No puzzle from this picture")
			_body.text = _failure_text()
			_primary.text = tr("Try another picture")
			_secondary.text = tr("Type the puzzle")
	_share_button_row()
	_update_layout()
	_apply_input_focus()


func _correction_text() -> String:
	return "\n\n".join([
		tr("Compare the whole grid with the picture, not only the marked cells: a digit that was hard to see can be missing with no mark. Tap any cell to change it. To empty a cell, tap it, then tap its digit again."),
		tr("Cells marked to check: %d") % _unsure.size(),
		tr("Straight-on pictures work best."),
	])


func _failure_text() -> String:
	if _picker_failed:
		return tr("The picture chooser could not be opened. Try again, or type the puzzle on the board.")
	if _failure == RecognitionResult.Failure.UNREADABLE:
		return tr("That file could not be read as a picture. Try another picture (PNG, JPEG or WebP), or type the puzzle on the board.")
	return tr("No sudoku grid was found in that picture. Try another picture, taken straight on, or type the puzzle on the board.")


# The grid takes keys and pad only while correcting and not on the buttons; otherwise
# the first button holds focus, so a keyboard or gamepad can always go on.
func _apply_input_focus() -> void:
	if not visible:
		return
	var on_board: bool = _state == State.CORRECTING and _board_active
	_board.set_process_input(on_board)
	if on_board:
		var owner_control: Control = get_viewport().gui_get_focus_owner()
		if owner_control != null:
			owner_control.release_focus()
	else:
		(_primary if _primary.visible else _secondary).grab_focus()


# Row buttons share the row by the width their text needs and wrap when they do not
# fit (as on the solver screen).
func _share_button_row() -> void:
	var font: Font = _primary.get_theme_font(&"font")
	for button: Button in [_primary, _secondary, _tertiary]:
		var need: float = ceilf(font.get_string_size(
				button.text, HORIZONTAL_ALIGNMENT_LEFT, -1, button_font_size).x) + 2.0 * button_padding
		button.custom_minimum_size.x = need
		button.size_flags_stretch_ratio = need


func _update_layout() -> void:
	var wide: bool = size.x > size.y * WIDE_RATIO
	_content.vertical = not wide
	_picture.custom_minimum_size.y = 0.0 if wide else picture_height
	_picture.size_flags_vertical = Control.SIZE_EXPAND_FILL if wide else Control.SIZE_SHRINK_BEGIN
	_fit_board()


# As on the solver screen: past nine tap targets the board is drawn smaller to fit the
# width; the window scale cancels this out, so each cell stays a full tap target.
func _fit_board() -> void:
	var need: Vector2 = _board.get_node(^"Margin/Layout").get_combined_minimum_size() \
			+ Vector2.ONE * 2.0 * BoardView.EDGE_MARGIN
	var fit: float = minf(1.0, _board_holder.size.x / need.x) if _board_holder.size.x > 0.0 else 1.0
	var height: float = need.y * fit
	if fit == 1.0 and _content.vertical:
		height = maxf(height, minf(size.x, BoardView.MAX_CONTENT_WIDTH) + BOARD_EXTRA_HEIGHT)
	_board_holder.custom_minimum_size.y = height
	_board.scale = Vector2.ONE * fit
	_board.size = _board_holder.size / fit


func _build() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_background = ColorRect.new()
	_background.color = background_color
	add_child(_background)
	_background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var layout := VBoxContainer.new()
	layout.add_theme_constant_override(&"separation", 0)
	add_child(layout)
	layout.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	var panel := PanelContainer.new()
	var panel_box := _flat_box(panel_color, 0)
	panel_box.border_width_bottom = panel_edge_width
	panel_box.border_color = panel_edge_color
	panel.add_theme_stylebox_override(&"panel", panel_box)
	layout.add_child(panel)
	var panel_content := VBoxContainer.new()
	panel_content.add_theme_constant_override(&"separation", row_gap)
	panel.add_child(_with_margin(panel_content))
	_title = Label.new()
	_title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_title.add_theme_font_size_override(&"font_size", title_font_size)
	_title.add_theme_color_override(&"font_color", title_color)
	panel_content.add_child(_title)
	_button_row = HFlowContainer.new()
	_button_row.add_theme_constant_override(&"h_separation", row_gap)
	_button_row.add_theme_constant_override(&"v_separation", row_gap)
	panel_content.add_child(_button_row)
	_primary = _make_button(button_color)
	_secondary = _make_button(secondary_button_color)
	_tertiary = _make_button(secondary_button_color)

	_scroll = ScrollContainer.new()
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var bar: VScrollBar = _scroll.get_v_scroll_bar()
	var track := _flat_box(scrollbar_track_color, scrollbar_width / 2)
	track.content_margin_left = scrollbar_width / 2.0
	track.content_margin_right = scrollbar_width / 2.0
	bar.add_theme_stylebox_override(&"scroll", track)
	bar.add_theme_stylebox_override(&"scroll_focus", track)
	bar.add_theme_stylebox_override(&"grabber", _flat_box(scrollbar_grabber_color, scrollbar_width / 2))
	var active := _flat_box(scrollbar_active_color, scrollbar_width / 2)
	bar.add_theme_stylebox_override(&"grabber_highlight", active)
	bar.add_theme_stylebox_override(&"grabber_pressed", active)
	layout.add_child(_scroll)
	_content = BoxContainer.new()
	_content.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_content.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_content.add_theme_constant_override(&"separation", 0)
	_scroll.add_child(_content)
	_info = VBoxContainer.new()
	_info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_info.add_theme_constant_override(&"separation", row_gap)
	var info_margin: MarginContainer = _with_margin(_info)
	info_margin.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_content.add_child(info_margin)
	_body = Label.new()
	_body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_body.add_theme_font_size_override(&"font_size", body_font_size)
	_info.add_child(_body)
	_picture = TextureRect.new()
	_picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_picture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_info.add_child(_picture)
	_board = BOARD_SCENE.instantiate()
	_board.show_pencil_toggle = false
	_board.pad_button_height = button_height
	_board_holder = Control.new()
	_board_holder.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_board_holder.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_content.add_child(_board_holder)
	_board_holder.add_child(_board)
	_board.set_anchors_preset(Control.PRESET_TOP_LEFT)
	_board_holder.resized.connect(_fit_board)


func _with_margin(child: Control) -> MarginContainer:
	var margin := MarginContainer.new()
	for side: StringName in [&"margin_left", &"margin_top", &"margin_right", &"margin_bottom"]:
		margin.add_theme_constant_override(side, panel_margin)
	margin.add_child(child)
	return margin


func _make_button(color: Color) -> Button:
	var button := Button.new()
	button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	button.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	button.custom_minimum_size.y = maxf(button_height, BoardView.MIN_TAP_SIZE)
	button.add_theme_font_size_override(&"font_size", button_font_size)
	var normal := _flat_box(color, button_radius)
	normal.content_margin_left = button_padding
	normal.content_margin_right = button_padding
	for state_name: StringName in [&"normal", &"hover", &"pressed", &"hover_pressed"]:
		button.add_theme_stylebox_override(state_name, normal)
	var focus := _flat_box(focus_color, button_radius)
	focus.draw_center = false
	focus.set_border_width_all(4)
	focus.border_color = focus_color
	button.add_theme_stylebox_override(&"focus", focus)
	for color_name: StringName in [&"font_color", &"font_hover_color", &"font_pressed_color", &"font_hover_pressed_color", &"font_focus_color"]:
		button.add_theme_color_override(color_name, button_text_color)
	_button_row.add_child(button)
	return button


func _flat_box(color: Color, radius: int) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = color
	box.set_corner_radius_all(radius)
	return box
