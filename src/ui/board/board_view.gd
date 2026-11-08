class_name BoardView
extends Control
## Touch-first 9x9 sudoku board with a digit pad and a pencil-mark toggle.
##
## A view over a [BoardState]: it shows the puzzle's values (givens are drawn
## distinct) and keeps the player's own digits ([member entries]) and notes
## ([member notes]) in its own layer. It never writes to the BoardState and
## holds no solving or validation logic.
##
## Example:
## [codeblock]
## var view: BoardView = preload("res://src/ui/board/board_view.tscn").instantiate()
## add_child(view)
## view.set_board(BoardState.from_string(puzzle_81_chars))
## view.digit_placed.connect(func(cell: int, digit: int) -> void: print(cell, digit))
## view.highlight_cells([0, 1, 2])
## [/codeblock]

## Emitted when a cell becomes the selected cell.
signal cell_selected(cell: int)
## Emitted when the player puts [param digit] into [param cell].
signal digit_placed(cell: int, digit: int)
## Emitted when the player clears their digit from [param cell].
signal digit_cleared(cell: int)
## Emitted when the player toggles note [param digit] in [param cell].
signal note_toggled(cell: int, digit: int)
## Emitted when pencil (notes) mode is switched on or off.
signal pencil_mode_changed(enabled: bool)

## Smallest allowed tap target edge in pixels, in the project's base viewport
## units. Every cell and digit-pad button is laid out at least this large.
const MIN_TAP_SIZE: float = 48.0
## Widest the board and pad grow in pixels; extra width in a wide window
## becomes side margin so the pad does not stretch across the screen.
const MAX_CONTENT_WIDTH: float = 600.0
## Screen-edge margin in pixels.
const EDGE_MARGIN: int = 12
## Gap between the 3x3 boxes, in pixels (shows the board line colour).
const BOX_GAP: int = 4
## Gap between cells inside a box, in pixels.
const CELL_GAP: int = 1

## Screen background.
@export var background_color: Color = Color("#F4FAEA")
## Board frame and grid line colour.
@export var board_line_color: Color = Color("#2B3A67")
## Digit pad button colour.
@export var pad_color: Color = Color("#58CC02")
## Digit pad button colour while pressed.
@export var pad_pressed_color: Color = Color("#46A302")
## Ring around the digit a gamepad will place.
@export var pad_cursor_color: Color = Color("#2B3A67")
## Digit pad digit colour.
@export var pad_text_color: Color = Color("#FFFFFF")
## Pencil toggle colour when notes mode is off.
@export var pencil_off_color: Color = Color("#DDE3EE")
## Pencil toggle colour when notes mode is on.
@export var pencil_on_color: Color = Color("#FF9600")
## Pencil toggle text colour.
@export var pencil_text_color: Color = Color("#1F2A44")
## Height of digit pad buttons and the pencil toggle (at least [constant MIN_TAP_SIZE]).
@export var pad_button_height: float = 60.0
## Font size of digit pad buttons.
@export var pad_font_size: int = 30
## Shows the Pencil toggle. Off for screens where notes have no use (the solver);
## the board then ignores the [code]board_pencil[/code] action and leaves it to the screen.
@export var show_pencil_toggle: bool = true
## Draws the digit pad faded while [member input_locked] is true, so it does not look
## active when it does nothing. Off by default: other screens keep the normal pad.
@export var dim_pad_when_locked: bool = false:
	set(value):
		dim_pad_when_locked = value
		_update_pad_dim()
## Opacity of the digit pad while it is dimmed.
@export_range(0.0, 1.0) var dimmed_pad_alpha: float = 0.35

## The player's own digit per cell (0 = none). Separate from the BoardState.
var entries: PackedInt32Array = PackedInt32Array()
## The player's pencil marks per cell as bitmasks (bit d-1 = digit d).
var notes: PackedInt32Array = PackedInt32Array()
## Index of the selected cell, or -1.
var selected_cell: int = -1
## True while digit taps toggle notes instead of placing digits.
var pencil_mode: bool = false
## The digit a gamepad places with its place button (1-9). Choose it with the
## shoulder buttons; the pad shows a ring on it once a gamepad has been used.
var pad_digit: int = 1
## While true, digit-pad taps change nothing (a finished puzzle stays as it is).
## Cell selection still works. [method set_board] does not reset it.
var input_locked: bool = false:
	set(value):
		input_locked = value
		_update_pad_dim()

var _board: BoardState
var _pad_buttons: Array[Button] = []
var _pad_cursor_shown: bool = false
var _cells: Array[CellView] = []
var _cell_highlight: PackedByteArray = PackedByteArray()
var _candidate_highlight: PackedInt32Array = PackedInt32Array()
var _cell_marked: PackedByteArray = PackedByteArray()

@onready var _margin: MarginContainer = %Margin
@onready var _background: ColorRect = %Background
@onready var _frame: PanelContainer = %BoardFrame
@onready var _box_grid: GridContainer = %BoxGrid
@onready var _pencil_toggle: Button = %PencilToggle
@onready var _digit_pad: HBoxContainer = %DigitPad


func _input(event: InputEvent) -> void:
	var is_pad: bool = event is InputEventJoypadButton or event is InputEventJoypadMotion
	if not is_visible_in_tree() or not (event is InputEventKey or is_pad):
		return
	var handled: bool = true
	if _started(event, &"board_left"):
		_move_selection(0, -1)
	elif _started(event, &"board_right"):
		_move_selection(0, 1)
	elif _started(event, &"board_up"):
		_move_selection(-1, 0)
	elif _started(event, &"board_down"):
		_move_selection(1, 0)
	elif _started(event, &"board_clear"):
		clear_selected_entry()
	elif show_pencil_toggle and _started(event, &"board_pencil"):
		set_pencil_mode(not pencil_mode)
	elif _started(event, &"board_digit_prev"):
		_step_pad_digit(-1)
	elif _started(event, &"board_digit_next"):
		_step_pad_digit(1)
	elif _started(event, &"board_place"):
		enter_digit(pad_digit)
	else:
		handled = false
		for digit: int in range(1, 10):
			if event.is_action_pressed(StringName("digit_%d" % digit)):
				enter_digit(digit)
				handled = true
				break
	if handled:
		if is_pad:
			_show_pad_cursor()
		get_viewport().set_input_as_handled()


# True when [param event] starts [param action]. Keys and buttons repeat while held;
# a stick fires once per push (not on every motion event), so it steps one cell.
func _started(event: InputEvent, action: StringName) -> bool:
	if event is InputEventJoypadMotion:
		return event.is_action(action) and Input.is_action_just_pressed(action)
	return event.is_action_pressed(action, true)


func _ready() -> void:
	entries.resize(BoardState.CELLS)
	notes.resize(BoardState.CELLS)
	_cell_highlight.resize(BoardState.CELLS)
	_candidate_highlight.resize(BoardState.CELLS)
	_cell_marked.resize(BoardState.CELLS)
	_pencil_toggle.visible = show_pencil_toggle
	_background.color = background_color
	_build_board()
	_build_pad()
	_update_pad_dim()
	resized.connect(_update_margins)
	_update_margins()
	_refresh()


## Loads [param board] for display. Resets the player's entries, notes,
## selection, highlights and marks. The view keeps a reference and only reads it.
func set_board(board: BoardState) -> void:
	_board = board
	entries.fill(0)
	notes.fill(0)
	_cell_highlight.fill(0)
	_candidate_highlight.fill(0)
	_cell_marked.fill(0)
	selected_cell = -1
	_refresh()


## Selects [param cell] (0..80) and emits [signal cell_selected].
func select_cell(cell: int) -> void:
	selected_cell = cell
	cell_selected.emit(cell)
	_refresh()


## Applies a digit-pad tap to the selected cell. In pencil mode it toggles the
## note; otherwise it places [param digit], or clears the cell when the player's
## own entry already is that digit. Does nothing without a selection or on a
## cell that holds a puzzle value.
func enter_digit(digit: int) -> void:
	var cell: int = selected_cell
	if input_locked or cell < 0 or (_board != null and _board.values[cell] > 0):
		return
	if pencil_mode:
		if entries[cell] != 0:
			return
		notes[cell] ^= 1 << (digit - 1)
		note_toggled.emit(cell, digit)
	elif entries[cell] == digit:
		entries[cell] = 0
		digit_cleared.emit(cell)
	else:
		entries[cell] = digit
		digit_placed.emit(cell, digit)
	_refresh()


## Clears the player's own digit from the selected cell and emits
## [signal digit_cleared]. Does nothing when locked, without a selection, or when
## the cell holds no player entry (notes are left alone).
func clear_selected_entry() -> void:
	var cell: int = selected_cell
	if input_locked or cell < 0 or entries[cell] == 0:
		return
	entries[cell] = 0
	digit_cleared.emit(cell)
	_refresh()


## Sets the player's entry of [param cell] to [param digit] (0 clears it) without
## emitting any signal. Used by the owner to restore an entry it rejected. Ignores
## a cell outside 0..80 or one that holds a puzzle value.
func set_entry(cell: int, digit: int) -> void:
	if cell < 0 or cell >= entries.size() or (_board != null and _board.values[cell] > 0):
		return
	entries[cell] = digit
	_refresh()


## Switches pencil (notes) mode and emits [signal pencil_mode_changed] on change.
func set_pencil_mode(enabled: bool) -> void:
	if enabled == pencil_mode:
		return
	pencil_mode = enabled
	_pencil_toggle.set_pressed_no_signal(enabled)
	pencil_mode_changed.emit(enabled)


## Sets the player's notes for [param cell] to [param mask] (bit d-1 = digit d).
func set_notes(cell: int, mask: int) -> void:
	notes[cell] = mask
	_refresh()


## Fills notes from [param board]'s candidates for every cell that has neither a
## puzzle value nor a player entry.
func show_candidates_from(board: BoardState) -> void:
	for cell: int in BoardState.CELLS:
		if board.values[cell] == 0 and entries[cell] == 0:
			notes[cell] = board.candidates[cell]
	_refresh()


## Highlights [param cells] boldly. Replaces any earlier cell highlight;
## candidate highlights are unaffected.
func highlight_cells(cells: Array[int]) -> void:
	_cell_highlight.fill(0)
	for cell: int in cells:
		_cell_highlight[cell] = 1
	_refresh()


## Highlights candidate digits. [param cell_digits] is an array of
## [code]{"cell": int, "digit": int}[/code]. A highlighted digit is drawn as a
## red pill even if the player has not noted it. Replaces any earlier candidate
## highlight; cell highlights are unaffected.
func highlight_candidates(cell_digits: Array[Dictionary]) -> void:
	_candidate_highlight.fill(0)
	for entry: Dictionary in cell_digits:
		var cell: int = entry["cell"]
		var digit: int = entry["digit"]
		_candidate_highlight[cell] |= 1 << (digit - 1)
	_refresh()


## Draws [param cells] in the marked look (e.g. cells found by trial). Replaces any
## earlier marking; highlights are unaffected. [method set_board] clears it.
func mark_cells(cells: Array[int]) -> void:
	_cell_marked.fill(0)
	for cell: int in cells:
		_cell_marked[cell] = 1
	_refresh()


## Removes all cell and candidate highlights.
func clear_highlights() -> void:
	_cell_highlight.fill(0)
	_candidate_highlight.fill(0)
	_refresh()


## Keyboard move of the selected cell by whole rows and columns, stopping at the
## board edge. With no selection the first move selects the top-left cell.
func _move_selection(row_step: int, col_step: int) -> void:
	if selected_cell < 0:
		select_cell(0)
		return
	var row: int = clampi(selected_cell / BoardState.SIZE + row_step, 0, BoardState.SIZE - 1)
	var col: int = clampi(selected_cell % BoardState.SIZE + col_step, 0, BoardState.SIZE - 1)
	var cell: int = row * BoardState.SIZE + col
	if cell != selected_cell:
		select_cell(cell)


# Fades the pad when it is locked and the screen asked for it.
func _update_pad_dim() -> void:
	if _digit_pad == null:
		return
	_digit_pad.modulate.a = dimmed_pad_alpha if dim_pad_when_locked and input_locked else 1.0


func _update_margins() -> void:
	var side: int = maxi(EDGE_MARGIN, int((size.x - MAX_CONTENT_WIDTH) / 2.0))
	_margin.add_theme_constant_override(&"margin_left", side)
	_margin.add_theme_constant_override(&"margin_right", side)


func _build_board() -> void:
	var frame_box := _flat_box(board_line_color, 12)
	frame_box.set_content_margin_all(BOX_GAP)
	_frame.add_theme_stylebox_override(&"panel", frame_box)
	_box_grid.add_theme_constant_override(&"h_separation", BOX_GAP)
	_box_grid.add_theme_constant_override(&"v_separation", BOX_GAP)
	_cells.resize(BoardState.CELLS)
	for box: int in 9:
		var box_node := GridContainer.new()
		box_node.columns = 3
		box_node.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		box_node.size_flags_vertical = Control.SIZE_EXPAND_FILL
		box_node.add_theme_constant_override(&"h_separation", CELL_GAP)
		box_node.add_theme_constant_override(&"v_separation", CELL_GAP)
		_box_grid.add_child(box_node)
		for i: int in 9:
			var row: int = (box / 3) * 3 + i / 3
			var col: int = (box % 3) * 3 + i % 3
			var cell: int = row * BoardState.SIZE + col
			var view := CellView.new()
			view.custom_minimum_size = Vector2(MIN_TAP_SIZE, MIN_TAP_SIZE)
			view.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			view.size_flags_vertical = Control.SIZE_EXPAND_FILL
			view.pressed.connect(select_cell.bind(cell))
			box_node.add_child(view)
			_cells[cell] = view


func _build_pad() -> void:
	_digit_pad.add_theme_constant_override(&"separation", 6)
	for digit: int in range(1, 10):
		var button := Button.new()
		button.text = str(digit)
		button.custom_minimum_size = Vector2(MIN_TAP_SIZE, maxf(pad_button_height, MIN_TAP_SIZE))
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		button.focus_mode = Control.FOCUS_NONE
		button.add_theme_font_size_override(&"font_size", pad_font_size)
		_style_button(button, pad_color, pad_pressed_color, pad_text_color)
		button.pressed.connect(enter_digit.bind(digit))
		_digit_pad.add_child(button)
		_pad_buttons.append(button)

	_pencil_toggle.text = tr("Pencil")
	_pencil_toggle.custom_minimum_size = Vector2(180.0, maxf(pad_button_height, MIN_TAP_SIZE))
	_pencil_toggle.focus_mode = Control.FOCUS_NONE
	_pencil_toggle.add_theme_font_size_override(&"font_size", 24)
	_style_button(_pencil_toggle, pencil_off_color, pencil_on_color, pencil_text_color)
	_pencil_toggle.toggled.connect(set_pencil_mode)


# Moves the gamepad digit by [param step] (wraps 1..9) and shows the pad ring.
func _step_pad_digit(step: int) -> void:
	pad_digit = (pad_digit - 1 + step + 9) % 9 + 1
	_show_pad_cursor()


# Rings the gamepad digit on the pad. Hidden until a gamepad is used, so touch
# and keyboard players see no change.
func _show_pad_cursor() -> void:
	_pad_cursor_shown = true
	for i: int in _pad_buttons.size():
		var button: Button = _pad_buttons[i]
		var ring := _flat_box(pad_color, 14)
		if i == pad_digit - 1:
			ring.set_border_width_all(5)
			ring.border_color = pad_cursor_color
		button.add_theme_stylebox_override(&"normal", ring)
		button.add_theme_stylebox_override(&"hover", ring)


## Same look for normal and hover (nothing depends on hover); [param pressed_color]
## also serves toggled-on buttons.
func _style_button(button: Button, color: Color, pressed_color: Color, text_color: Color) -> void:
	var normal := _flat_box(color, 14)
	var pressed := _flat_box(pressed_color, 14)
	for state: StringName in [&"normal", &"hover", &"disabled"]:
		button.add_theme_stylebox_override(state, normal)
	for state: StringName in [&"pressed", &"hover_pressed"]:
		button.add_theme_stylebox_override(state, pressed)
	for color_name: StringName in [&"font_color", &"font_hover_color", &"font_pressed_color", &"font_hover_pressed_color"]:
		button.add_theme_color_override(color_name, text_color)


func _flat_box(color: Color, radius: int) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = color
	box.set_corner_radius_all(radius)
	return box


func _refresh() -> void:
	if _cells.is_empty():
		return
	for cell: int in BoardState.CELLS:
		var fixed: bool = _board != null and _board.values[cell] > 0
		var digit: int = _board.values[cell] if fixed else entries[cell]
		var is_given: bool = fixed and _board.givens[cell] == 1
		var related: bool = selected_cell >= 0 and BoardState.PEERS[selected_cell].has(cell)
		_cells[cell].show_state(digit, is_given, notes[cell], cell == selected_cell,
				related, _cell_highlight[cell] == 1, _candidate_highlight[cell], _cell_marked[cell] == 1)
