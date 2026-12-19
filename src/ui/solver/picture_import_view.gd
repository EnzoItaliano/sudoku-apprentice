class_name PictureImportView
extends Control
## The picture-import flow shown over the solver screen (story 029, Brief MVP feature
## 11): choose a picture, wait while it is read, then correct the puzzle next to the
## picture. Where there is a camera (Android) a photo can be taken instead (story 039).
## Holds no game state: the accepted puzzle leaves through
## [signal puzzle_accepted] and goes to [method SolverScreen.load_puzzle].
##
## States ([enum State]): [b]CHOOSING[/b] explains and offers the picker. [b]READING[/b]
## waits for the worker thread; the UI stays live and the read can be cancelled.
## [b]CORRECTING[/b] shows the picture and an editable [BoardView] with unsure cells
## highlighted; every cell can be changed, and the text asks the player to compare the
## whole grid, because a digit lost to glare can read as an empty cell with no mark.
## [b]FAILED[/b] offers another picture or typing the puzzle, and shows no puzzle.
## [b]CAPTURING[/b] has a [CameraCaptureView] over the screen; its photo is read like a
## chosen file. The CAMERA permission is asked for only on "Take a photo"; a refusal ends
## in FAILED with its own message. A photo asked for from CORRECTING keeps that grid until
## the new photo gives a puzzle: Back, Cancel and any failure return to it, the failure's
## message above the correction text.
##
## Portrait stacks the picture over the grid in a scrolling page; a wide window puts
## them side by side. Keyboard and gamepad: [code]board_pencil[/code] (P, gamepad Y)
## moves between the grid and the buttons, as on the solver screen; [code]back[/code]
## goes one step back ([method go_back]).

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
	## The capture screen is up.
	CAPTURING,
}

## Why the camera gave no picture.
enum CameraProblem { NONE, REFUSED, BROKEN }

## Width over height above which the picture and grid stand side by side.
const WIDE_RATIO: float = 1.1
## Height the board needs beyond its square grid (digit pad and margins), in pixels.
const BOARD_EXTRA_HEIGHT: float = 72.0

const BOARD_SCENE: PackedScene = preload("res://src/ui/board/board_view.tscn")

@export_group("Style")
## Height of the line under the top panel, in pixels.
@export var panel_edge_width: int = 3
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
## Pixels a touch or mouse drag must move before the page scrolls instead of tapping.
@export var scroll_deadzone: int = 12
## Width of the page scrollbar, in pixels.
@export var scrollbar_width: int = 10

var _palette: UiPalette = UiPalette.current()
var _state: State = State.CHOOSING
var _failure: RecognitionResult.Failure = RecognitionResult.Failure.NONE
var _picker_failed: bool = false
var _camera_problem: CameraProblem = CameraProblem.NONE
var _camera: CameraSource = CameraSource.new()
var _camera_offered: bool = false
## True between asking for the camera and Android's answer.
var _awaiting_access: bool = false
## True when the camera was chosen from the correction step, whose grid is kept.
var _grid_kept: bool = false
## True while the correction step reports a new photo that gave no puzzle.
var _retake_failed: bool = false
## [method Time.get_ticks_msec] at the capture tap while its photo is read, else -1.
var _capture_tapped_msec: int = -1
## Cells still marked unsure; a cell leaves the list when the player changes it.
var _unsure: Array[int] = []
## True while keys and pad drive the grid; false while they move over the buttons.
var _board_active: bool = true

var _importer: PictureImporter
var _background: ColorRect
var _panel: PanelContainer
var _title: Label
var _button_row: HFlowContainer
var _primary: Button
var _camera_button: Button
var _capture_view: CameraCaptureView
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
	_palette = UiPalette.current()
	_build()
	UiPalette.watch(_on_palette_changed)
	_primary.pressed.connect(_on_primary)
	_secondary.pressed.connect(_on_secondary)
	_camera_button.pressed.connect(_on_camera_pressed)
	_camera.access_answered.connect(_on_camera_access)
	_capture_view.captured.connect(_on_captured)
	_capture_view.left.connect(_on_capture_left)
	_capture_view.failed.connect(_show_camera_problem.bind(CameraProblem.BROKEN))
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
	if not is_visible_in_tree() or event is InputEventJoypadMotion:
		return
	if event.is_action_pressed(&"back"):
		go_back()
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
	_camera_problem = CameraProblem.NONE
	_retake_failed = false
	_camera_offered = _camera.is_available()
	show()
	_render()


## Leaves the view, dropping any read in progress and any puzzle being corrected.
func close() -> void:
	_drop_camera()
	_importer.cancel()
	hide()
	_board.set_board(BoardState.new())
	_picture.texture = null
	closed.emit()


## One step back: from the capture screen to the choice, otherwise out of the view.
func go_back() -> void:
	if _capture_view.is_open():
		_capture_view.close()
		_on_capture_left()
	else:
		close()


## Replaces the camera (for tests and the screenshot procedure). Call before
## [method open].
func use_camera(camera: CameraSource) -> void:
	_drop_camera()
	_camera.access_answered.disconnect(_on_camera_access)
	_camera = camera
	_camera.access_answered.connect(_on_camera_access)


## The capture screen (for tests and the screenshot procedure).
func capture_view() -> CameraCaptureView:
	return _capture_view


## The current state.
func state() -> State:
	return _state


## The board of the correction step (for the screenshot procedure).
func board_view() -> BoardView:
	return _board


## Reads the file at [param path] as if the player had chosen it in the picker.
func read_file(path: String) -> void:
	_capture_tapped_msec = -1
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
	_camera_problem = CameraProblem.NONE
	_retake_failed = false
	if not result.found():
		_failure = result.failure
		if _grid_kept and _capture_tapped_msec >= 0:
			_retake_failed = true
			_return_to_correction()
			_log_capture_time("failure message")
			return
		_state = State.FAILED
		_picture.texture = null
		_board.set_board(BoardState.new())
		_render()
		_log_capture_time("failure message")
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
	_log_capture_time("correction step")


# One line per photo, for the time target of story 039 (read it with logcat).
func _log_capture_time(reached: String) -> void:
	if _capture_tapped_msec < 0:
		return
	print("Picture import: capture tap to %s: %d ms" % [reached, Time.get_ticks_msec() - _capture_tapped_msec])
	_capture_tapped_msec = -1


func _on_camera_pressed() -> void:
	_grid_kept = _state == State.CORRECTING
	_awaiting_access = true
	_camera.request_access()


func _on_camera_access(granted: bool) -> void:
	# An answer that arrives after the player has left is dropped: no camera starts.
	if not _awaiting_access:
		return
	_awaiting_access = false
	if not is_visible_in_tree():
		return
	if not granted:
		_show_camera_problem(CameraProblem.REFUSED)
		return
	_importer.cancel()
	_state = State.CAPTURING
	_render()
	_capture_view.open(_camera)


func _on_captured(picture: Image, quarter_turns: int, tapped_msec: int) -> void:
	_capture_tapped_msec = tapped_msec
	_importer.read_image(picture, quarter_turns)


func _on_capture_left() -> void:
	if _grid_kept:
		_camera_problem = CameraProblem.NONE
		_retake_failed = false
		_return_to_correction()
		return
	_state = State.CHOOSING
	_board.set_board(BoardState.new())
	_picture.texture = null
	_render()


func _show_camera_problem(problem: CameraProblem) -> void:
	_camera_problem = problem
	_picker_failed = false
	if _grid_kept:
		_retake_failed = false
		_return_to_correction()
		return
	_state = State.FAILED
	_board.set_board(BoardState.new())
	_picture.texture = null
	_render()


# Shows the correction step again with the grid, marks and picture as they were left.
func _return_to_correction() -> void:
	_state = State.CORRECTING
	_render()
	_scroll.scroll_vertical = 0


# Forgets a pending permission answer and turns the camera off.
func _drop_camera() -> void:
	_awaiting_access = false
	_capture_view.close()


func _pick() -> void:
	_awaiting_access = false
	_capture_tapped_msec = -1
	_importer.pick()


func _on_primary() -> void:
	match _state:
		State.CHOOSING, State.FAILED:
			_pick()
		State.CORRECTING:
			puzzle_accepted.emit(corrected_puzzle())


func _on_secondary() -> void:
	match _state:
		State.CORRECTING:
			_pick()
		State.READING:
			var retake: bool = _grid_kept and _capture_tapped_msec >= 0
			_capture_tapped_msec = -1
			_importer.cancel()
			if retake:
				_return_to_correction()
				return
			_state = State.CHOOSING
			_render()
		_:
			close()


func _on_read_started() -> void:
	_camera_problem = CameraProblem.NONE
	_retake_failed = false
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
	_camera_problem = CameraProblem.NONE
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
	_camera_button.visible = _camera_offered and _state != State.READING
	_camera_button.text = tr("Take a photo")
	_body.remove_theme_color_override(&"font_color")
	_body.add_theme_color_override(&"font_color", _palette.error_text if _state == State.FAILED else _palette.text)
	match _state:
		State.CHOOSING:
			_title.text = tr("Read a puzzle from a picture")
			if _camera_offered:
				_body.text = tr("Choose a picture of a printed sudoku, or take a photo of one. Straight-on pictures work best. The picture stays on this device.")
			else:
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
			if _camera_problem != CameraProblem.NONE:
				_title.text = tr("No photo from the camera")
				_primary.text = tr("Choose picture")
	_share_button_row()
	_update_layout()
	_apply_input_focus()


func _correction_text() -> String:
	var parts: Array[String] = []
	if _camera_problem != CameraProblem.NONE or _retake_failed:
		parts.append(_failure_text())
	parts.append_array([
		tr("Compare the whole grid with the picture, not only the marked cells: a digit that was hard to see can be missing with no mark. Tap any cell to change it. To empty a cell, tap it, then tap its digit again."),
		tr("Cells marked to check: %d") % _unsure.size(),
		tr("Straight-on pictures work best."),
	])
	return "\n\n".join(parts)


func _failure_text() -> String:
	if _camera_problem == CameraProblem.REFUSED:
		return tr("The app is not allowed to use the camera. Android stops asking after repeated refusals: to take a photo, allow the camera for this app in the system settings. You can still choose a picture, or type the puzzle on the board.")
	if _camera_problem == CameraProblem.BROKEN:
		return tr("The camera could not be used. Try again, choose a picture, or type the puzzle on the board.")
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
	for button: Button in [_primary, _camera_button, _secondary, _tertiary]:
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
func _keep_cell_visible(cell: int) -> void:
	_scroll.ensure_control_visible.call_deferred(_board.cell_control(cell))


func _fit_board() -> void:
	var need: Vector2 = _board.natural_size()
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
	add_child(_background)
	_background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var layout := VBoxContainer.new()
	layout.add_theme_constant_override(&"separation", 0)
	add_child(layout)
	layout.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	var panel := PanelContainer.new()
	_panel = panel
	layout.add_child(panel)
	var panel_content := VBoxContainer.new()
	panel_content.add_theme_constant_override(&"separation", row_gap)
	panel.add_child(_with_margin(panel_content))
	_title = Label.new()
	_title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_title.add_theme_font_size_override(&"font_size", title_font_size)
	panel_content.add_child(_title)
	_button_row = HFlowContainer.new()
	_button_row.add_theme_constant_override(&"h_separation", row_gap)
	_button_row.add_theme_constant_override(&"v_separation", row_gap)
	panel_content.add_child(_button_row)
	_primary = _make_button()
	_camera_button = _make_button()
	_secondary = _make_button()
	_tertiary = _make_button()

	_scroll = ScrollContainer.new()
	_scroll.scroll_deadzone = scroll_deadzone
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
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
	_board_holder.mouse_filter = Control.MOUSE_FILTER_PASS
	_board.cell_selected.connect(_keep_cell_visible)
	_board_holder.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_board_holder.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_content.add_child(_board_holder)
	_board_holder.add_child(_board)
	_board.set_anchors_preset(Control.PRESET_TOP_LEFT)
	_board_holder.resized.connect(_fit_board)
	_build_capture_view()
	_apply_colors()


func _build_capture_view() -> void:
	_capture_view = CameraCaptureView.new()
	_capture_view.panel_edge_width = panel_edge_width
	_capture_view.title_font_size = title_font_size
	_capture_view.body_font_size = body_font_size
	_capture_view.button_font_size = button_font_size
	_capture_view.panel_margin = panel_margin
	_capture_view.row_gap = row_gap
	_capture_view.button_radius = button_radius
	_capture_view.button_height = button_height
	add_child(_capture_view)


# Re-colors the view in place (story 044): the picture, the read grid and the state stay.
func _on_palette_changed(palette: UiPalette) -> void:
	_palette = palette
	_apply_colors()


# Every palette color of the view; the grid colors itself.
func _apply_colors() -> void:
	_background.color = _palette.background
	var panel_box := UiStyle.flat_box(_palette.surface, 0)
	panel_box.border_width_bottom = panel_edge_width
	panel_box.border_color = _palette.surface_edge
	_panel.add_theme_stylebox_override(&"panel", panel_box)
	_title.add_theme_color_override(&"font_color", _palette.title_text)
	_color_button(_primary, _palette.primary, _palette.on_primary)
	_color_button(_camera_button, _palette.secondary, _palette.on_secondary)
	_color_button(_secondary, _palette.secondary, _palette.on_secondary)
	_color_button(_tertiary, _palette.secondary, _palette.on_secondary)
	UiStyle.style_scrollbar(_scroll.get_v_scroll_bar(), _palette.scrollbar_track, _palette.scrollbar_grabber,
			_palette.primary_pressed, scrollbar_width)
	_body.add_theme_color_override(&"font_color", _palette.error_text if _state == State.FAILED else _palette.text)


func _with_margin(child: Control) -> MarginContainer:
	var margin := MarginContainer.new()
	for side: StringName in [&"margin_left", &"margin_top", &"margin_right", &"margin_bottom"]:
		margin.add_theme_constant_override(side, panel_margin)
	margin.add_child(child)
	return margin


func _make_button() -> Button:
	var button := Button.new()
	button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	button.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	button.custom_minimum_size.y = maxf(button_height, BoardView.MIN_TAP_SIZE)
	button.add_theme_font_size_override(&"font_size", button_font_size)
	_button_row.add_child(button)
	return button


func _color_button(button: Button, color: Color, text_color: Color) -> void:
	var normal := UiStyle.flat_box(color, button_radius)
	normal.content_margin_left = button_padding
	normal.content_margin_right = button_padding
	for state_name: StringName in [&"normal", &"hover", &"pressed", &"hover_pressed"]:
		button.add_theme_stylebox_override(state_name, normal)
	var focus := UiStyle.flat_box(_palette.focus, button_radius)
	focus.draw_center = false
	focus.set_border_width_all(4)
	focus.border_color = _palette.focus
	button.add_theme_stylebox_override(&"focus", focus)
	for color_name: StringName in [&"font_color", &"font_hover_color", &"font_pressed_color", &"font_hover_pressed_color", &"font_focus_color"]:
		button.add_theme_color_override(color_name, text_color)

