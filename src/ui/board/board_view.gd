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
## Emitted when a move is added to or taken from the undo history.
signal history_changed

## Most moves kept for undo.
const MAX_HISTORY: int = 300
## With [member show_edit_tools], how far the tool row and the digit pad sit above the
## bottom edge more than on other boards, in pixels.
const EDIT_TOOLS_LIFT: int = 100
## Gap between the board, the tool row and the digit pad, in pixels (the scene's separation).
const LAYOUT_GAP: int = 16
## Width of the undo, pencil and clear buttons, in pixels.
const TOOL_WIDTH: float = 92.0
## Height of those buttons: an icon with its name under it, in pixels.
const TOOL_HEIGHT: float = 66.0
## Font size of the name under a tool icon.
const TOOL_FONT_SIZE: int = 16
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
## Width of a unit outline, in pixels.
const UNIT_OUTLINE: float = 4.0
## Length of one dash of a dashed unit outline, in pixels.
const UNIT_DASH: float = 10.0
## How far a unit outline sits outside its cells, in pixels, so it mostly covers the gaps.
const UNIT_OUTSET: float = 1.0

## Height of digit pad buttons and the pencil toggle (at least [constant MIN_TAP_SIZE]).
@export var pad_button_height: float = 60.0
## Font size of digit pad buttons.
@export var pad_font_size: int = 30
## Shows the Pencil toggle. Off for screens where notes have no use (the solver);
## the board then ignores the [code]board_pencil[/code] action and leaves it to the screen.
@export var show_pencil_toggle: bool = true
## Shows the Undo and Clear buttons next to the pencil. Off for screens where the player
## does not fill the board freely (lessons, drills, the solver).
@export var show_edit_tools: bool = false
## Draws the digit pad faded while [member input_locked] is true, so it does not look
## active when it does nothing. Off by default: other screens keep the normal pad.
@export var dim_pad_when_locked: bool = false:
	set(value):
		dim_pad_when_locked = value
		_update_pad_dim()
## Opacity of the digit pad while it is dimmed.
@export_range(0.0, 1.0) var dimmed_pad_alpha: float = 0.35
## Draws the selected cell and the tint of its row, column and box. Turn off while the
## board only illustrates something; the selection itself is kept.
@export var show_selection: bool = true:
	set(value):
		show_selection = value
		_refresh()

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
		_update_tools()

var _palette: UiPalette = UiPalette.current()
var _board: BoardState
var _pad_buttons: Array[Button] = []
var _pad_cursor_shown: bool = false
var _cells: Array[CellView] = []
var _cell_highlight: PackedByteArray = PackedByteArray()
var _candidate_highlight: PackedInt32Array = PackedInt32Array()
var _cell_marked: PackedByteArray = PackedByteArray()
var _cell_group: PackedByteArray = PackedByteArray()
var _cell_letter: PackedStringArray = PackedStringArray()
var _units: Array[Dictionary] = []
var _unit_overlay: Control
## Moves that can be undone, oldest first: each holds what the cell had before.
var _history: Array[Dictionary] = []
var _undo_button: Button
var _clear_button: Button
var _tool_icons: Dictionary = {}
var _tool_labels: Dictionary = {}

@onready var _margin: MarginContainer = %Margin
@onready var _background: ColorRect = %Background
@onready var _frame: PanelContainer = %BoardFrame
@onready var _box_grid: GridContainer = %BoxGrid
@onready var _pencil_toggle: Button = %PencilToggle
@onready var _tool_row: HBoxContainer = %ToolRow
@onready var _layout: VBoxContainer = %Layout
@onready var _board_area: AspectRatioContainer = %BoardArea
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
	_cell_group.resize(BoardState.CELLS)
	_cell_letter.resize(BoardState.CELLS)
	_pencil_toggle.visible = show_pencil_toggle
	_tool_row.visible = show_pencil_toggle or show_edit_tools
	_palette = UiPalette.current()
	_background.color = _palette.background
	_build_board()
	_build_pad()
	UiPalette.watch(_on_palette_changed)
	_update_pad_dim()
	resized.connect(_update_margins)
	if show_edit_tools:
		_centre_tools_below_board()
	_update_margins()
	_refresh()


## Loads [param board] for display. Resets the player's entries, notes,
## selection, highlights, groups, unit outlines and marks. The view keeps a reference and
## only reads it.
func set_board(board: BoardState) -> void:
	_board = board
	entries.fill(0)
	notes.fill(0)
	_history.clear()
	_cell_highlight.fill(0)
	_candidate_highlight.fill(0)
	_cell_marked.fill(0)
	_reset_decorations()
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
		_record({"cell": cell, "notes": notes[cell]})
		notes[cell] ^= 1 << (digit - 1)
		note_toggled.emit(cell, digit)
	elif entries[cell] == digit:
		_record({"cell": cell, "entry": entries[cell]})
		entries[cell] = 0
		digit_cleared.emit(cell)
	else:
		_record({"cell": cell, "entry": entries[cell]})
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
	_record({"cell": cell, "entry": entries[cell]})
	entries[cell] = 0
	digit_cleared.emit(cell)
	_refresh()


## Sets the player's entry of [param cell] to [param digit] (0 clears it) without
## emitting any signal. Used by the owner to restore an entry it rejected. Ignores
## a cell outside 0..80 or one that holds a puzzle value.
func set_entry(cell: int, digit: int) -> void:
	if cell < 0 or cell >= entries.size() or (_board != null and _board.values[cell] > 0):
		return
	# Restoring an entry the owner rejected: that move never happened, so it is no undo step.
	if not _history.is_empty() and _history.back().get("cell", -1) == cell and _history.back().has("entry"):
		_history.pop_back()
		history_changed.emit()
	entries[cell] = digit
	_refresh()


## True when there is a move to take back.
func can_undo() -> bool:
	return not _history.is_empty()


## Takes back the last move: a placed or cleared digit, a note change, or a whole
## [method clear_all]. A digit that comes back or goes away is announced with
## [signal digit_placed] or [signal digit_cleared], as if the player had done it.
## Does nothing when locked or when there is nothing to take back.
func undo() -> void:
	if input_locked or _history.is_empty():
		return
	var move: Dictionary = _history.pop_back()
	if move.has("all"):
		var before_entries: PackedInt32Array = move["entries"]
		notes = move["notes"]
		for cell: int in BoardState.CELLS:
			_restore_entry(cell, before_entries[cell])
	else:
		var cell: int = move["cell"]
		selected_cell = cell
		if move.has("entry"):
			_restore_entry(cell, move["entry"])
		else:
			notes[cell] = move["notes"]
	_refresh()
	history_changed.emit()


## Removes every digit and note the player added, as one move that [method undo] brings
## back. Does nothing when locked or when there is nothing to remove.
func clear_all() -> void:
	if input_locked:
		return
	var anything: bool = false
	for cell: int in BoardState.CELLS:
		anything = anything or entries[cell] != 0 or notes[cell] != 0
	if not anything:
		return
	_record({"all": true, "entries": entries.duplicate(), "notes": notes.duplicate()})
	for cell: int in BoardState.CELLS:
		if entries[cell] != 0:
			entries[cell] = 0
			digit_cleared.emit(cell)
	notes.fill(0)
	_refresh()


## Switches pencil (notes) mode and emits [signal pencil_mode_changed] on change.
func set_pencil_mode(enabled: bool) -> void:
	if enabled == pencil_mode:
		return
	pencil_mode = enabled
	_pencil_toggle.set_pressed_no_signal(enabled)
	_color_tools()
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


## Gives cells a group look and an optional letter. [param groups] is an array of
## [code]{"cells": Array[int], "group": CellView.Group, "letter": String}[/code], the
## letter already translated. Replaces any earlier groups; highlights are unaffected.
func show_groups(groups: Array[Dictionary]) -> void:
	_cell_group.fill(CellView.Group.NONE)
	_cell_letter.fill("")
	for entry: Dictionary in groups:
		for cell: int in entry["cells"]:
			_cell_group[cell] = entry["group"]
			_cell_letter[cell] = entry["letter"]
	_refresh()


## Outlines whole units. [param units] is an array of
## [code]{"cells": Array[int], "dashed": bool}[/code] with the cells of a row, column or
## box in reading order. A solid (not dashed) outline also tints the unit's cells.
## Replaces any earlier outlines.
func outline_units(units: Array[Dictionary]) -> void:
	_units = units.duplicate()
	_refresh()


## The units outlined now, as given to [method outline_units].
func outlined_units() -> Array[Dictionary]:
	return _units.duplicate()


## Removes all cell and candidate highlights, cell groups and unit outlines.
func clear_highlights() -> void:
	_cell_highlight.fill(0)
	_candidate_highlight.fill(0)
	_reset_decorations()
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


func _reset_decorations() -> void:
	_cell_group.fill(CellView.Group.NONE)
	_cell_letter.fill("")
	_units.clear()


# Draws the unit outlines on the overlay above the cells.
func _draw_units() -> void:
	var to_overlay: Transform2D = _unit_overlay.get_global_transform().affine_inverse()
	for unit: Dictionary in _units:
		var cells: Array = unit["cells"]
		var first: Control = _cells[cells.front()]
		var last: Control = _cells[cells.back()]
		var area: Rect2 = (to_overlay * first.get_global_rect()).merge(
				to_overlay * last.get_global_rect()).grow(UNIT_OUTSET)
		if not unit["dashed"]:
			_unit_overlay.draw_rect(area, _palette.unit_outline, false, UNIT_OUTLINE)
			continue
		var corners: Array[Vector2] = [area.position, Vector2(area.end.x, area.position.y),
				area.end, Vector2(area.position.x, area.end.y)]
		for i: int in 4:
			_unit_overlay.draw_dashed_line(corners[i], corners[(i + 1) % 4],
					_palette.unit_outline, UNIT_OUTLINE, UNIT_DASH)


# Fades the pad when it is locked and the screen asked for it.
func _update_pad_dim() -> void:
	if _digit_pad == null:
		return
	_digit_pad.modulate.a = dimmed_pad_alpha if dim_pad_when_locked and input_locked else 1.0


func _update_margins() -> void:
	var side: int = maxi(EDGE_MARGIN, int((size.x - MAX_CONTENT_WIDTH) / 2.0))
	_margin.add_theme_constant_override(&"margin_left", side)
	_margin.add_theme_constant_override(&"margin_right", side)
	if show_edit_tools:
		_margin.add_theme_constant_override(&"margin_bottom", EDGE_MARGIN + EDIT_TOOLS_LIFT)


# With the edit tools the board takes the room its width allows and the tool row is
# centred in what is left between the board and the digit pad, so the gaps above and below
# it are equal. (Left alone, the board centres itself in its area and the row is not.)
func _centre_tools_below_board() -> void:
	var slot := CenterContainer.new()
	slot.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var index: int = _tool_row.get_index()
	_layout.add_child(slot)
	_layout.move_child(slot, index)
	_tool_row.reparent(slot, false)
	_board_area.size_flags_vertical = Control.SIZE_FILL
	_board_area.alignment_vertical = AspectRatioContainer.ALIGNMENT_BEGIN
	_layout.resized.connect(_fit_board_area)
	_fit_board_area.call_deferred()


# The board is as tall as it is wide, unless the screen is too short for that.
func _fit_board_area() -> void:
	var others: float = _tool_row.get_combined_minimum_size().y + _digit_pad.get_combined_minimum_size().y \
			+ 2.0 * LAYOUT_GAP
	var room: float = _layout.size.y - others
	_board_area.custom_minimum_size.y = maxf(minf(_board_area.size.x, room), 0.0)


# Re-colors the board, its cells and the pad in place (story 044); entries, notes,
# selection and highlights stay as they are.
func _on_palette_changed(palette: UiPalette) -> void:
	_palette = palette
	_background.color = _palette.background
	_style_frame()
	_style_pad()
	if _pad_cursor_shown:
		_show_pad_cursor()
	for view: CellView in _cells:
		view.set_palette(palette)
	_refresh()


func _style_frame() -> void:
	var frame_box := UiStyle.flat_box(_palette.grid_line, 12)
	frame_box.set_content_margin_all(BOX_GAP)
	_frame.add_theme_stylebox_override(&"panel", frame_box)


func _record(move: Dictionary) -> void:
	_history.append(move)
	if _history.size() > MAX_HISTORY:
		_history.pop_front()
	history_changed.emit()


# Puts [param digit] (0 = none) back in [param cell] and tells the owner when it changed.
func _restore_entry(cell: int, digit: int) -> void:
	if entries[cell] == digit:
		return
	entries[cell] = digit
	if digit == 0:
		digit_cleared.emit(cell)
	else:
		digit_placed.emit(cell, digit)


func _build_board() -> void:
	_style_frame()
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
	# Added after the grid so the unit outlines are drawn over the cells.
	_unit_overlay = Control.new()
	_unit_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_unit_overlay.draw.connect(_draw_units)
	_frame.add_child(_unit_overlay)
	for view: CellView in _cells:
		view.item_rect_changed.connect(_unit_overlay.queue_redraw)


func _build_pad() -> void:
	_digit_pad.add_theme_constant_override(&"separation", 6)
	for digit: int in range(1, 10):
		var button := Button.new()
		button.text = str(digit)
		button.custom_minimum_size = Vector2(MIN_TAP_SIZE, maxf(pad_button_height, MIN_TAP_SIZE))
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		button.focus_mode = Control.FOCUS_NONE
		button.add_theme_font_size_override(&"font_size", pad_font_size)
		button.pressed.connect(enter_digit.bind(digit))
		_digit_pad.add_child(button)
		_pad_buttons.append(button)

	_pencil_toggle.tooltip_text = tr("Pencil")
	_pencil_toggle.accessibility_name = tr("Pencil")
	_setup_tool(_pencil_toggle, LineIcon.Kind.PENCIL, tr("Pencil"))
	_undo_button = _make_tool(LineIcon.Kind.UNDO, tr("Undo"), tr("Undo"))
	_tool_row.move_child(_undo_button, 0)
	_undo_button.pressed.connect(undo)
	_clear_button = _make_tool(LineIcon.Kind.CLEAR, tr("Clear all"), tr("Clear"))
	_clear_button.pressed.connect(clear_all)
	_undo_button.visible = show_edit_tools
	_clear_button.visible = show_edit_tools
	_style_pad()
	_pencil_toggle.toggled.connect(set_pencil_mode)
	history_changed.connect(_update_tools)
	_update_tools()


func _make_tool(kind: LineIcon.Kind, tip: String, name_below: String) -> Button:
	var button := Button.new()
	button.tooltip_text = tip
	button.accessibility_name = tip
	_tool_row.add_child(button)
	_setup_tool(button, kind, name_below)
	return button


# A button with a picture and its name under it, a full tap target.
func _setup_tool(button: Button, kind: LineIcon.Kind, name_below: String) -> void:
	button.custom_minimum_size = Vector2(TOOL_WIDTH, maxf(TOOL_HEIGHT, MIN_TAP_SIZE))
	button.focus_mode = Control.FOCUS_NONE
	var stack := VBoxContainer.new()
	stack.set_anchors_preset(Control.PRESET_FULL_RECT)
	stack.mouse_filter = Control.MOUSE_FILTER_IGNORE
	stack.alignment = BoxContainer.ALIGNMENT_CENTER
	stack.add_theme_constant_override(&"separation", 0)
	button.add_child(stack)
	var icon := LineIcon.new()
	icon.kind = kind
	icon.custom_minimum_size.y = 34.0
	stack.add_child(icon)
	var label := Label.new()
	label.text = name_below
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.add_theme_font_size_override(&"font_size", TOOL_FONT_SIZE)
	stack.add_child(label)
	_tool_icons[button] = icon
	_tool_labels[button] = label


# Enables each tool only when it can do something, and colours its icon to match.
func _update_tools() -> void:
	if _undo_button == null:
		return
	_undo_button.disabled = input_locked or _history.is_empty()
	var can_clear: bool = false
	for cell: int in entries.size():
		can_clear = can_clear or entries[cell] != 0 or notes[cell] != 0
	_clear_button.disabled = input_locked or not can_clear
	_color_tools()


func _color_tools() -> void:
	for button: Button in _tool_icons:
		var icon: LineIcon = _tool_icons[button]
		if button.disabled:
			icon.color = _palette.muted_text
		elif button == _pencil_toggle and pencil_mode:
			icon.color = _palette.on_primary
		else:
			icon.color = _palette.on_secondary
		(_tool_labels[button] as Label).add_theme_color_override(&"font_color", icon.color)


func _style_pad() -> void:
	for button: Button in _pad_buttons:
		_style_button(button, _palette.primary, _palette.primary_pressed,
				_palette.on_primary, _palette.on_primary)
	for button: Button in _tool_icons:
		_style_button(button, _palette.secondary, _palette.primary_pressed,
				_palette.on_secondary, _palette.on_primary)
		button.add_theme_stylebox_override(&"disabled", UiStyle.flat_box(_palette.disabled, 14))
	_color_tools()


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
		var ring := UiStyle.flat_box(_palette.primary, 14)
		if i == pad_digit - 1:
			ring.set_border_width_all(5)
			ring.border_color = _palette.focus
		button.add_theme_stylebox_override(&"normal", ring)
		button.add_theme_stylebox_override(&"hover", ring)


## Same look for normal and hover (nothing depends on hover); the pressed colors
## also serve toggled-on buttons.
func _style_button(button: Button, color: Color, pressed_color: Color, text_color: Color,
		pressed_text_color: Color) -> void:
	var normal := UiStyle.flat_box(color, 14)
	var pressed := UiStyle.flat_box(pressed_color, 14)
	for state: StringName in [&"normal", &"hover", &"disabled"]:
		button.add_theme_stylebox_override(state, normal)
	for state: StringName in [&"pressed", &"hover_pressed"]:
		button.add_theme_stylebox_override(state, pressed)
	for color_name: StringName in [&"font_color", &"font_hover_color"]:
		button.add_theme_color_override(color_name, text_color)
	for color_name: StringName in [&"font_pressed_color", &"font_hover_pressed_color"]:
		button.add_theme_color_override(color_name, pressed_text_color)



func _refresh() -> void:
	if _cells.is_empty():
		return
	_update_tools()
	var tinted: Dictionary = {}
	for unit: Dictionary in _units:
		if not unit["dashed"]:
			for cell: int in unit["cells"]:
				tinted[cell] = true
	_unit_overlay.queue_redraw()
	for cell: int in BoardState.CELLS:
		var fixed: bool = _board != null and _board.values[cell] > 0
		var digit: int = _board.values[cell] if fixed else entries[cell]
		var is_given: bool = fixed and _board.givens[cell] == 1
		var cursor: int = selected_cell if show_selection else -1
		var related: bool = cursor >= 0 and BoardState.PEERS[cursor].has(cell)
		_cells[cell].show_state(digit, is_given, notes[cell], cell == cursor,
				related, _cell_highlight[cell] == 1, _candidate_highlight[cell], _cell_marked[cell] == 1,
				_cell_group[cell] as CellView.Group, _cell_letter[cell], tinted.has(cell))
