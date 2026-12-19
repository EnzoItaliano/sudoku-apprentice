class_name CellView
extends Button
## View of one sudoku cell: a big digit, or up to nine small note digits laid
## out in a 3x3 sub-grid, plus given / selected / related / highlighted looks.
##
## A Button so mouse clicks and emulated touch share the single [signal pressed]
## path. It owns no puzzle state: [BoardView] pushes everything through
## [method show_state].
##
## A cell can belong to a [enum Group], told apart by border style and not only by color,
## and can show a letter in a note slot it does not use.
##
## Example:
## [codeblock]
## cell.show_state(0, false, 0b101, false, false, false, 0)  # notes 1 and 3
## [/codeblock]

## Cell group looks: A has a solid thick border on the highlight fill, B a dashed thick
## border on a second fill, X a double border with no fill of its own.
enum Group { NONE, A, B, X }

## Font size of the large digit.
@export var digit_font_size: int = 34
## Font size of a note digit; legible at a ~54 px cell. A smaller cell gets a
## smaller size so the three rows of notes still fit (see [constant MIN_NOTE_FONT_SIZE]).
@export var note_font_size: int = 16

## Pixels a press may move and still count as a tap. Further, it is a drag (a scroll of
## the page behind the board) and [method was_dragged] says so.
const DRAG_DEADZONE: float = 12.0

## Smallest note font size used when a cell is too short for [member note_font_size].
const MIN_NOTE_FONT_SIZE: int = 8
## Width of the solid (A) and dashed (B) group borders, in pixels.
const GROUP_BORDER: int = 4
## Length of one dash of the B border, in pixels.
const GROUP_DASH: float = 7.0
## Width of each of the two lines of the X border, in pixels.
const DOUBLE_LINE: float = 1.5
## Width of the ring that shows the selection on a grouped cell, in pixels.
const RING_WIDTH: float = 2.0
## How far the notes of a grouped cell move in from each edge, away from its border.
const GROUP_NOTE_INSET: int = 2
## Note slots (0..8, reading order) tried in turn for a letter: middle first, then corners.
const LETTER_SLOTS: Array[int] = [4, 8, 2, 6, 0, 7, 1, 5, 3]

static var _bold_font: FontVariation = _make_font(0.8, 0)
## Note fonts trim line height so three rows fit a ~54 px cell.
static var _note_font: FontVariation = _make_font(0.0, -2)
static var _note_bold_font: FontVariation = _make_font(0.8, -2)

var _palette: UiPalette = UiPalette.current()
var _digit_label: Label = Label.new()
var _note_labels: Array[Label] = []
var _box: StyleBoxFlat = StyleBoxFlat.new()
var _note_box: StyleBoxFlat = StyleBoxFlat.new()
var _fitted_height: float = -1.0
var _group: Group = Group.NONE
var _letter: String = ""
var _ringed: bool = false
var _press_position: Vector2 = Vector2.ZERO
var _dragged: bool = false
var _notes_grid: GridContainer = GridContainer.new()
var _note_inset: int = 0
## Group border and selection ring; the last child, so it is drawn above the notes.
var _border_overlay: Control = Control.new()


## True when the press that is ending (or just ended) moved further than
## [constant DRAG_DEADZONE]: a scroll, not a tap on this cell.
func was_dragged() -> bool:
	return _dragged


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
		_press_position = event.position
		_dragged = false
	elif event is InputEventMouseMotion and (event.button_mask & MOUSE_BUTTON_MASK_LEFT) != 0 \
			and event.position.distance_to(_press_position) > DRAG_DEADZONE:
		_dragged = true


func _init() -> void:
	focus_mode = Control.FOCUS_NONE
	# Pass presses on, so a touch drag over a cell can scroll the page behind the board.
	mouse_filter = Control.MOUSE_FILTER_PASS
	for state: StringName in [&"normal", &"hover", &"pressed", &"hover_pressed", &"disabled"]:
		add_theme_stylebox_override(state, _box)
	add_theme_stylebox_override(&"focus", StyleBoxEmpty.new())
	_box.set_corner_radius_all(3)
	_note_box.set_corner_radius_all(5)

	_digit_label.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_digit_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_digit_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_digit_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_digit_label.add_theme_font_size_override(&"font_size", digit_font_size)
	add_child(_digit_label)

	_notes_grid.columns = 3
	_notes_grid.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_notes_grid.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_notes_grid.add_theme_constant_override(&"h_separation", 0)
	_notes_grid.add_theme_constant_override(&"v_separation", 0)
	add_child(_notes_grid)
	for i: int in 9:
		var label := Label.new()
		# Digits need no translation and the letters arrive already translated.
		label.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
		label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		label.size_flags_vertical = Control.SIZE_EXPAND_FILL
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		label.mouse_filter = Control.MOUSE_FILTER_IGNORE
		label.add_theme_font_size_override(&"font_size", note_font_size)
		label.add_theme_font_override(&"font", _note_font)
		_notes_grid.add_child(label)
		_note_labels.append(label)
	_border_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_border_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_border_overlay.draw.connect(_draw_group_border)
	add_child(_border_overlay)
	resized.connect(_fit_notes)


## Redraws the cell. [param digit] is the placed digit (0 = empty);
## [param notes_mask] and [param candidate_mask] are bitmasks (bit d-1 = digit d)
## of shown notes and of notes drawn as highlighted pills. Notes are hidden
## while a digit is placed. [param is_marked] draws the cell in the marked look
## ([member UiPalette.cell_marked], [member UiPalette.digit_marked]) below highlight and selection.
## [param cell_group] gives the cell a group look (a selected grouped cell keeps its group
## border and adds an inner ring). [param cell_letter] is written in a free note slot of an
## empty cell. [param in_unit] tints a cell that belongs to a framed unit.
func show_state(digit: int, is_given: bool, notes_mask: int, is_selected: bool,
		is_related: bool, is_highlighted: bool, candidate_mask: int, is_marked: bool = false,
		cell_group: Group = Group.NONE, cell_letter: String = "", in_unit: bool = false) -> void:
	_group = cell_group
	_letter = ""
	_ringed = is_selected and cell_group != Group.NONE
	_box.border_width_left = 0
	_box.border_width_top = 0
	_box.border_width_right = 0
	_box.border_width_bottom = 0
	if is_highlighted:
		_box.bg_color = _palette.cell_highlight
		_box.set_border_width_all(3)
		_box.border_color = _palette.cell_highlight_border
		if is_selected:
			# Keep the keyboard cursor visible on a highlighted cell.
			_box.set_border_width_all(5)
			_box.border_color = _palette.cell_selected_border
	elif cell_group == Group.A:
		_box.bg_color = _palette.cell_highlight
	elif cell_group == Group.B:
		_box.bg_color = _palette.cell_group_b
	elif is_selected:
		_box.bg_color = _palette.cell_selected
		if cell_group == Group.NONE:
			_box.set_border_width_all(3)
			_box.border_color = _palette.cell_selected_border
	elif in_unit:
		_box.bg_color = _palette.cell_unit
	elif is_marked:
		_box.bg_color = _palette.cell_marked
	elif is_related:
		_box.bg_color = _palette.cell_related
	elif is_given:
		_box.bg_color = _palette.cell_given
	else:
		_box.bg_color = _palette.cell

	_digit_label.text = str(digit) if digit > 0 else ""
	_digit_label.add_theme_color_override(&"font_color", _palette.digit_given if is_given \
			else (_palette.digit_marked if is_marked else _palette.digit_entry))
	if is_given:
		_digit_label.add_theme_font_override(&"font", _bold_font)
	else:
		_digit_label.remove_theme_font_override(&"font")

	_note_box.bg_color = _palette.candidate_mark
	for i: int in 9:
		var bit: int = 1 << i
		var label: Label = _note_labels[i]
		var highlighted: bool = digit == 0 and (candidate_mask & bit) != 0
		var shown: bool = digit == 0 and ((notes_mask | candidate_mask) & bit) != 0
		label.text = str(i + 1) if shown else ""
		if highlighted:
			label.add_theme_stylebox_override(&"normal", _note_box)
			label.add_theme_color_override(&"font_color", _palette.on_candidate_mark)
			label.add_theme_font_override(&"font", _note_bold_font)
		else:
			label.remove_theme_stylebox_override(&"normal")
			label.add_theme_color_override(&"font_color", _palette.note)
			label.add_theme_font_override(&"font", _note_font)

	if digit == 0 and not cell_letter.is_empty():
		_show_letter(cell_letter, notes_mask | candidate_mask)
	_inset_notes(0 if cell_group == Group.NONE else GROUP_NOTE_INSET)
	_border_overlay.queue_redraw()


## Colors the cell from [param palette] from the next [method show_state] on
## ([BoardView] calls both when the palette in use changes).
func set_palette(palette: UiPalette) -> void:
	_palette = palette
	_border_overlay.queue_redraw()


## The group look the cell shows now.
func shown_group() -> Group:
	return _group


## The letter the cell shows now, or an empty string.
func shown_letter() -> String:
	return _letter


# The group border and, on a selected grouped cell, a ring just inside it.
func _draw_group_border() -> void:
	var area := Rect2(Vector2.ZERO, size)
	var border_depth: float = GROUP_BORDER
	match _group:
		Group.NONE:
			return
		Group.A:
			_border_overlay.draw_rect(area.grow(-GROUP_BORDER / 2.0),
					_palette.cell_highlight_border, false, GROUP_BORDER)
		Group.B:
			var edge: Rect2 = area.grow(-GROUP_BORDER / 2.0)
			var corners: Array[Vector2] = [edge.position, Vector2(edge.end.x, edge.position.y),
					edge.end, Vector2(edge.position.x, edge.end.y)]
			for i: int in 4:
				_border_overlay.draw_dashed_line(corners[i], corners[(i + 1) % 4],
						_palette.cell_group_b_border, GROUP_BORDER, GROUP_DASH)
		Group.X:
			# Two lines with a gap of one line width between them.
			border_depth = DOUBLE_LINE * 3.0
			for inset: float in [DOUBLE_LINE * 0.5, DOUBLE_LINE * 2.5]:
				_border_overlay.draw_rect(area.grow(-inset), _palette.cell_group_x_border,
						false, DOUBLE_LINE)
	if _ringed:
		_border_overlay.draw_rect(area.grow(-(border_depth + RING_WIDTH / 2.0)),
				_palette.cell_selected_border, false, RING_WIDTH)


# Moves the notes in by [param inset] pixels. The rows close up by the same amount in
# total, so three rows still fit the cell at the same font size.
func _inset_notes(inset: int) -> void:
	if inset == _note_inset:
		return
	_note_inset = inset
	_notes_grid.add_theme_constant_override(&"v_separation", -inset)
	_notes_grid.offset_left = inset
	_notes_grid.offset_top = inset
	_notes_grid.offset_right = -inset
	_notes_grid.offset_bottom = -inset


# Writes [param text] in the first note slot that [param used_mask] leaves free.
func _show_letter(text: String, used_mask: int) -> void:
	for slot: int in LETTER_SLOTS:
		if used_mask & (1 << slot):
			continue
		var label: Label = _note_labels[slot]
		label.text = text
		label.add_theme_color_override(&"font_color", _palette.cell_letter)
		label.add_theme_font_override(&"font", _note_bold_font)
		_letter = text
		return


# Largest note size up to [member note_font_size] whose three rows fit the cell
# height. Runs only when the height changes (window drags resize every frame).
func _fit_notes() -> void:
	if size.y == _fitted_height:
		return
	_fitted_height = size.y
	var font_size: int = note_font_size
	while font_size > MIN_NOTE_FONT_SIZE and _note_font.get_height(font_size) * 3.0 > size.y:
		font_size -= 1
	for label: Label in _note_labels:
		label.add_theme_font_size_override(&"font_size", font_size)


static func _make_font(embolden: float, line_trim: int) -> FontVariation:
	var font := FontVariation.new()
	font.base_font = ThemeDB.fallback_font
	font.variation_embolden = embolden
	font.spacing_top = line_trim
	font.spacing_bottom = line_trim
	return font
