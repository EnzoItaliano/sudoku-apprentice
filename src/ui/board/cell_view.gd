class_name CellView
extends Button
## View of one sudoku cell: a big digit, or up to nine small note digits laid
## out in a 3x3 sub-grid, plus given / selected / related / highlighted looks.
##
## A Button so mouse clicks and emulated touch share the single [signal pressed]
## path. It owns no puzzle state: [BoardView] pushes everything through
## [method show_state].
##
## Example:
## [codeblock]
## cell.show_state(0, false, 0b101, false, false, false, 0)  # notes 1 and 3
## [/codeblock]

## Background of an ordinary empty or player-filled cell.
@export var empty_color: Color = Color("#FFFFFF")
## Background of a given (puzzle-supplied) cell.
@export var given_color: Color = Color("#E4E9F2")
## Background of the selected cell.
@export var selected_color: Color = Color("#BFE6FF")
## Border of the selected cell.
@export var selected_border_color: Color = Color("#1CB0F6")
## Background of cells sharing a row, column or box with the selected cell.
@export var related_color: Color = Color("#EEF7FF")
## Background of a cell marked by [method BoardView.highlight_cells].
@export var highlight_color: Color = Color("#FFD23F")
## Border of a highlighted cell.
@export var highlight_border_color: Color = Color("#FF9600")
## Digit colour for given cells (drawn bold).
@export var given_text_color: Color = Color("#1F2A44")
## Digit colour for the player's own entries.
@export var entry_text_color: Color = Color("#0F7FD0")
## Colour of ordinary note digits.
@export var note_text_color: Color = Color("#4A5878")
## Background of a cell marked by [method BoardView.mark_cells] (e.g. found by trial).
@export var marked_color: Color = Color("#EADCFF")
## Digit colour of a marked cell that is not a given.
@export var marked_text_color: Color = Color("#7A3FC0")
## Pill behind a note digit marked by [method BoardView.highlight_candidates].
@export var candidate_highlight_color: Color = Color("#FF4B4B")
## Text colour of a highlighted note digit.
@export var candidate_highlight_text_color: Color = Color("#FFFFFF")
## Font size of the large digit.
@export var digit_font_size: int = 34
## Font size of a note digit; legible at a ~54 px cell. A smaller cell gets a
## smaller size so the three rows of notes still fit (see [constant MIN_NOTE_FONT_SIZE]).
@export var note_font_size: int = 16

## Smallest note font size used when a cell is too short for [member note_font_size].
const MIN_NOTE_FONT_SIZE: int = 8

static var _bold_font: FontVariation = _make_font(0.8, 0)
## Note fonts trim line height so three rows fit a ~54 px cell.
static var _note_font: FontVariation = _make_font(0.0, -2)
static var _note_bold_font: FontVariation = _make_font(0.8, -2)

var _digit_label: Label = Label.new()
var _note_labels: Array[Label] = []
var _box: StyleBoxFlat = StyleBoxFlat.new()
var _note_box: StyleBoxFlat = StyleBoxFlat.new()
var _fitted_height: float = -1.0


func _init() -> void:
	focus_mode = Control.FOCUS_NONE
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

	var notes_grid := GridContainer.new()
	notes_grid.columns = 3
	notes_grid.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	notes_grid.mouse_filter = Control.MOUSE_FILTER_IGNORE
	notes_grid.add_theme_constant_override(&"h_separation", 0)
	notes_grid.add_theme_constant_override(&"v_separation", 0)
	add_child(notes_grid)
	for i: int in 9:
		var label := Label.new()
		label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		label.size_flags_vertical = Control.SIZE_EXPAND_FILL
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		label.mouse_filter = Control.MOUSE_FILTER_IGNORE
		label.add_theme_font_size_override(&"font_size", note_font_size)
		label.add_theme_font_override(&"font", _note_font)
		notes_grid.add_child(label)
		_note_labels.append(label)
	resized.connect(_fit_notes)


## Redraws the cell. [param digit] is the placed digit (0 = empty);
## [param notes_mask] and [param candidate_mask] are bitmasks (bit d-1 = digit d)
## of shown notes and of notes drawn as highlighted pills. Notes are hidden
## while a digit is placed. [param is_marked] draws the cell in the marked look
## ([member marked_color], [member marked_text_color]) below highlight and selection.
func show_state(digit: int, is_given: bool, notes_mask: int, is_selected: bool,
		is_related: bool, is_highlighted: bool, candidate_mask: int, is_marked: bool = false) -> void:
	_box.border_width_left = 0
	_box.border_width_top = 0
	_box.border_width_right = 0
	_box.border_width_bottom = 0
	if is_highlighted:
		_box.bg_color = highlight_color
		_box.set_border_width_all(3)
		_box.border_color = highlight_border_color
		if is_selected:
			# Keep the keyboard cursor visible on a highlighted cell.
			_box.set_border_width_all(5)
			_box.border_color = selected_border_color
	elif is_selected:
		_box.bg_color = selected_color
		_box.set_border_width_all(3)
		_box.border_color = selected_border_color
	elif is_marked:
		_box.bg_color = marked_color
	elif is_related:
		_box.bg_color = related_color
	elif is_given:
		_box.bg_color = given_color
	else:
		_box.bg_color = empty_color

	_digit_label.text = str(digit) if digit > 0 else ""
	_digit_label.add_theme_color_override(&"font_color", given_text_color if is_given \
			else (marked_text_color if is_marked else entry_text_color))
	if is_given:
		_digit_label.add_theme_font_override(&"font", _bold_font)
	else:
		_digit_label.remove_theme_font_override(&"font")

	_note_box.bg_color = candidate_highlight_color
	for i: int in 9:
		var bit: int = 1 << i
		var label: Label = _note_labels[i]
		var highlighted: bool = digit == 0 and (candidate_mask & bit) != 0
		var shown: bool = digit == 0 and ((notes_mask | candidate_mask) & bit) != 0
		label.text = str(i + 1) if shown else ""
		if highlighted:
			label.add_theme_stylebox_override(&"normal", _note_box)
			label.add_theme_color_override(&"font_color", candidate_highlight_text_color)
			label.add_theme_font_override(&"font", _note_bold_font)
		else:
			label.remove_theme_stylebox_override(&"normal")
			label.add_theme_color_override(&"font_color", note_text_color)
			label.add_theme_font_override(&"font", _note_font)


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
