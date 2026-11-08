class_name SolverScreen
extends Control
## Offline solver screen (story 027, Brief MVP feature 11): the player types a
## puzzle on a [BoardView] or pastes an 81-character string, presses Solve, and
## steps through the [Solver]'s solution with each step's technique name and
## explanation in a scrolling panel above the board (the lesson screen's layout).
##
## Two modes. [b]Editing[/b]: the board takes digits (touch, keyboard, gamepad);
## Solve validates and shows a message for conflicting digits (cells highlighted),
## no solution or more than one solution. [b]Stepping[/b] ([member session] set):
## the board is display-only, showing the board after the current step with the
## pattern cells and affected candidates highlighted. Previous/Next (buttons,
## left/right on keyboard or d-pad, shoulder buttons) move through the steps. When
## the techniques run out, "Show the rest" fills the remaining cells by trial; those
## cells are drawn in the board's marked look. Edit returns to editing with the
## same puzzle; Clear empties the board; loading another puzzle resets the steps.
## Pasting works in editing only (Edit or Clear first while stepping).
##
## Picture (editing only) opens a [PictureImportView] over the screen: the player chooses
## a picture and corrects what was read, and the result comes back through
## [method load_puzzle], so it is validated like any other puzzle when Solve is pressed.
##
## Keyboard and gamepad: the [code]board_pencil[/code] action (P, gamepad Y; the
## solver has no pencil mode) moves between the board and the buttons. On the
## buttons, the arrows / d-pad move focus and Enter / A presses.
##
## The screen holds no game state; it only drives a [Solver] and a [SolverSession].
##
## Example:
## [codeblock]
## var screen: SolverScreen = preload("res://src/ui/solver/solver_screen.tscn").instantiate()
## add_child(screen)  # the board is built in _ready
## screen.load_puzzle("1....7.9..3..2...8..96..5....53..9...1..8...26....4...3......1..4......7..7...3..")
## screen.solve()
## screen.next_step()
## [/codeblock]

## A pasted puzzle: exactly 81 characters, digits with '.' or '0' for blanks.
const PUZZLE_PATTERN: String = "^[0-9.]{81}\\z"
## [member _error] value when no error is shown.
const NO_ERROR: int = -1

@export_group("Data")
## Technique ladder file the solver uses.
@export_file("*.json") var techniques_path: String = TechniqueDetector.DEFAULT_TECHNIQUES_PATH

@export_group("Style")
## Background of the text panel.
@export var panel_color: Color = Color("#FFFFFF")
## Colour of the line under the text panel.
@export var panel_edge_color: Color = Color("#DDE3EE")
## Height of the line under the text panel, in pixels.
@export var panel_edge_width: int = 3
## Title (technique name) colour.
@export var title_color: Color = Color("#2B3A67")
## Body text colour.
@export var body_color: Color = Color("#1F2A44")
## Colour of error messages.
@export var error_color: Color = Color("#D93636")
## Colour of the "solved" text.
@export var success_color: Color = Color("#3C8F00")
## Outline of a button while it has keyboard focus.
@export var focus_color: Color = Color("#2B3A67")
## Fill of the main buttons (Next, Solve, Show the rest).
@export var button_color: Color = Color("#58CC02")
## Fill of the other buttons (Previous, Edit, Clear, Load).
@export var secondary_button_color: Color = Color("#1CB0F6")
## Fill of a disabled button.
@export var button_disabled_color: Color = Color("#DDE3EE")
## Space left and right of a button's text, in pixels.
@export var button_padding: int = 12
## Fill of the paste field.
@export var field_color: Color = Color("#F4F7FC")
## Border of the paste field.
@export var field_border_color: Color = Color("#C9D2E3")
## Placeholder text colour of the paste field.
@export var placeholder_color: Color = Color("#5E6985")
## Button text colour.
@export var button_text_color: Color = Color("#FFFFFF")
## Button text colour while disabled.
@export var button_disabled_text_color: Color = Color("#8A93A8")
## Title font size.
@export var title_font_size: int = 22
## Body, step counter and paste field font size.
@export var body_font_size: int = 18
## Button font size.
@export var button_font_size: int = 20
## Space around the text panel's content, in pixels.
@export var panel_margin: int = 12
## Gap between the panel's rows and between buttons, in pixels.
@export var row_gap: int = 8
## Corner radius of the buttons, in pixels.
@export var button_radius: int = 14
## Height of the scrolling explanation area; long text scrolls instead of
## shrinking the board.
@export var explanation_height: float = 150.0
## Height of buttons and the paste field; at least [constant BoardView.MIN_TAP_SIZE].
@export var button_height: float = 52.0
## Widest the paste field, buttons and text grow in pixels; extra width in a wide window
## becomes side margin.
@export var max_content_width: float = BoardView.MAX_CONTENT_WIDTH
## Font size of the keyboard hint.
@export var hint_font_size: int = 15
## Track of the scrollbars.
@export var scrollbar_track_color: Color = Color("#EEF2F9")
## Handle of the scrollbars.
@export var scrollbar_grabber_color: Color = Color("#9DAACB")
## Handle of a scrollbar while pressed or hovered.
@export var scrollbar_active_color: Color = Color("#2B3A67")
## Width of the scrollbars, in pixels.
@export var scrollbar_width: int = 10

## The steps being shown; null while editing.
var session: SolverSession

var _solver: Solver
var _puzzle_regex: RegEx = RegEx.create_from_string(PUZZLE_PATTERN)
## A [enum Solver.Status] whose message is shown, or [constant NO_ERROR].
var _error: int = NO_ERROR
var _conflicts: Array[int] = []
## Locale the shown steps were explained in (TD-034: re-solve when it changes).
var _solved_locale: String = ""
## True while keys and pad drive the board (and step keys); false while they move
## focus over the buttons. Toggled by [code]board_pencil[/code].
var _board_active: bool = true
## The picture-import flow; visible only while the player is in it.
var _import_view: PictureImportView

@onready var _page_scroll: ScrollContainer = %PageScroll
@onready var _hint: Label = %Hint
@onready var _text_panel: PanelContainer = %TextPanel
@onready var _margin: MarginContainer = %Margin
@onready var _panel_content: VBoxContainer = %PanelContent
@onready var _title: Label = %Title
@onready var _counter: Label = %Counter
@onready var _scroll: ScrollContainer = %Scroll
@onready var _body: Label = %Body
@onready var _paste_edit: LineEdit = %PasteEdit
@onready var _load_button: Button = %LoadButton
@onready var _button_row: HFlowContainer = %ButtonRow
@onready var _previous_button: Button = %PreviousButton
@onready var _next_button: Button = %NextButton
@onready var _show_rest_button: Button = %ShowRestButton
@onready var _picture_button: Button = %PictureButton
@onready var _solve_button: Button = %SolveButton
@onready var _clear_button: Button = %ClearButton
@onready var _board_holder: Control = %BoardHolder
@onready var _view: BoardView = %BoardView


func _ready() -> void:
	_solver = Solver.new(TechniqueDetector.from_file(techniques_path))
	_apply_style()
	_text_panel.resized.connect(_update_column)
	_view.set_anchors_preset(Control.PRESET_TOP_LEFT)
	_board_holder.resized.connect(_fit_board)
	_fit_board()
	_previous_button.pressed.connect(previous_step)
	_next_button.pressed.connect(next_step)
	_show_rest_button.pressed.connect(show_rest)
	_solve_button.pressed.connect(_on_solve_pressed)
	_clear_button.pressed.connect(clear)
	_load_button.pressed.connect(_on_load)
	_paste_edit.text_submitted.connect(_on_load.unbind(1))
	_paste_edit.focus_entered.connect(_update_board_input)
	_paste_edit.focus_exited.connect(_update_board_input)
	_view.digit_placed.connect(_on_puzzle_edited.unbind(2))
	_view.digit_cleared.connect(_on_puzzle_edited.unbind(1))
	# Cells and pad buttons take no focus, so a tap on them must end typing in the
	# paste field, or the digit keys would keep going into it.
	_view.cell_selected.connect(_on_board_used.unbind(1))
	_view.digit_placed.connect(_on_board_used.unbind(2))
	_view.digit_cleared.connect(_on_board_used.unbind(1))
	_view.set_board(BoardState.new())
	_build_import_view()
	_picture_button.pressed.connect(open_picture_import)
	_render()
	_focus_main_button.call_deferred()


func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSLATION_CHANGED and is_node_ready():
		# TD-034: explanations are translated when solved, so solve again in the new
		# language and stay on the same step.
		if session != null and TranslationServer.get_locale() != _solved_locale:
			_resolve()
		_render()


func _input(event: InputEvent) -> void:
	# While stepping the board takes no input, so its left/right and the digit
	# shoulder buttons move through the steps and up/down scroll the explanation.
	# Read before the GUI, which would use
	# the arrows to move focus. A stick push is left to the d-pad.
	if not is_visible_in_tree() or event is InputEventJoypadMotion or _import_view.visible \
			or (_paste_edit.has_focus() and event is InputEventKey):
		return
	if event.is_action_pressed(&"board_pencil"):
		_toggle_board_active()
	elif session == null or not _board_active:
		return
	elif event.is_action_pressed(&"board_up", true):
		_scroll.scroll_vertical -= _body.get_line_height()
	elif event.is_action_pressed(&"board_down", true):
		_scroll.scroll_vertical += _body.get_line_height()
	elif event.is_action_pressed(&"board_left", true) or event.is_action_pressed(&"board_digit_prev", true):
		previous_step()
	elif event.is_action_pressed(&"board_right", true) or event.is_action_pressed(&"board_digit_next", true):
		next_step()
	else:
		return
	get_viewport().set_input_as_handled()


## The board view (for tests and the screenshot procedure).
func board_view() -> BoardView:
	return _view


## The picture-import view (for tests and the screenshot procedure).
func picture_import_view() -> PictureImportView:
	return _import_view


## Opens the picture-import flow over the screen. Does nothing while stepping.
func open_picture_import() -> void:
	if session != null:
		return
	_import_view.open()
	_update_board_input()


## The puzzle being edited as 81 characters ('.' for blanks), or the givens of
## the puzzle being stepped through.
func puzzle_text() -> String:
	if session != null:
		return session.result["givens"]
	var text: String = ""
	for digit: int in _view.entries:
		text += str(digit) if digit > 0 else "."
	return text


## Loads [param text] (81 characters: digits, '.' or '0' for blanks) onto the board
## for editing, as a paste does; any steps shown are dropped. An invalid string
## shows an error, changes nothing and returns false. Returns false and does
## nothing while stepping (the paste field is disabled then).
func load_puzzle(text: String) -> bool:
	if session != null:
		return false
	if _puzzle_regex.search(text) == null:
		_error = Solver.Status.MALFORMED
		_render()
		return false
	_edit_puzzle(text)
	_focus_main_button()
	return true


## Validates and solves the board's puzzle (the Solve button). A valid puzzle
## starts stepping at position 0; an invalid one shows its message (conflicting
## cells highlighted) and stays in editing.
func solve() -> void:
	var result: Dictionary = _solver.solve(puzzle_text())
	var status: int = result["status"]
	_conflicts.assign(result["conflicts"])
	if status == Solver.Status.SOLVED or status == Solver.Status.STUCK:
		session = SolverSession.new(_solver, result)
		_solved_locale = TranslationServer.get_locale()
		_error = NO_ERROR
	else:
		_error = status
	_render()
	if session != null:
		_focus_main_button()


## Moves one step forward. Returns false at the end or while editing.
func next_step() -> bool:
	return _move(1)


## Moves one step back. Returns false at the start or while editing.
func previous_step() -> bool:
	return _move(-1)


## For a stuck puzzle, fills the remaining cells by trial and jumps to the last
## step. Returns the number of trial steps added (0 when not stuck or already shown).
func show_rest() -> int:
	if session == null:
		return 0
	var added: int = session.show_rest()
	if added > 0:
		session.go_to(session.step_count())
		_error = NO_ERROR
		_render()
		_focus_main_button()
	return added


## Empties the board and drops any steps, ready for a new puzzle.
func clear() -> void:
	_paste_edit.text = ""
	_edit_puzzle("")
	_focus_main_button()


# Back to editing with [param text] on the board as the player's digits ("" = empty).
func _edit_puzzle(text: String) -> void:
	session = null
	_error = NO_ERROR
	_conflicts.clear()
	_view.set_board(BoardState.new())
	# Assigned whole: set_entry would redraw the board once per cell. _render redraws it.
	var digits: PackedInt32Array = _view.entries.duplicate()
	for cell: int in text.length():
		digits[cell] = text[cell].to_int()
	_view.entries = digits
	_render()


func _build_import_view() -> void:
	_import_view = PictureImportView.new()
	_import_view.panel_color = panel_color
	_import_view.panel_edge_color = panel_edge_color
	_import_view.panel_edge_width = panel_edge_width
	_import_view.title_color = title_color
	_import_view.body_color = body_color
	_import_view.error_color = error_color
	_import_view.focus_color = focus_color
	_import_view.button_color = button_color
	_import_view.secondary_button_color = secondary_button_color
	_import_view.button_text_color = button_text_color
	_import_view.title_font_size = title_font_size
	_import_view.body_font_size = body_font_size
	_import_view.button_font_size = button_font_size
	_import_view.panel_margin = panel_margin
	_import_view.row_gap = row_gap
	_import_view.button_radius = button_radius
	_import_view.button_padding = button_padding
	_import_view.button_height = button_height
	add_child(_import_view)
	_import_view.closed.connect(_on_import_closed)
	_import_view.puzzle_accepted.connect(_on_puzzle_imported)


func _on_import_closed() -> void:
	_update_board_input()
	_focus_main_button()


# The grid always gives 81 valid characters; a refusal would still show this screen's
# own error, because the view closes either way.
func _on_puzzle_imported(text: String) -> void:
	_import_view.close()
	load_puzzle(text)


func _on_solve_pressed() -> void:
	if session == null:
		solve()
	else:
		_edit_puzzle(puzzle_text())
		_focus_main_button()


func _on_load() -> void:
	load_puzzle(_paste_edit.text.strip_edges())


func _on_puzzle_edited() -> void:
	if _error == NO_ERROR:
		return
	_error = NO_ERROR
	_conflicts.clear()
	_render()


func _move(delta: int) -> bool:
	if session == null or not session.go_to(session.position + delta):
		return false
	_error = NO_ERROR
	_render()
	_focus_main_button()
	return true


# TD-034: rebuilds the session in the current language at the same position.
func _resolve() -> void:
	var pos: int = session.position
	var had_trial: bool = session.has_trial_steps()
	session = SolverSession.new(_solver, _solver.solve(session.result["givens"]))
	if had_trial:
		session.show_rest()
	session.go_to(pos)
	_solved_locale = TranslationServer.get_locale()


func _on_board_used() -> void:
	_board_active = true
	if _paste_edit.has_focus():
		_paste_edit.release_focus()
	_update_board_input()


func _toggle_board_active() -> void:
	_board_active = not _board_active
	if _board_active:
		var owner_control: Control = get_viewport().gui_get_focus_owner()
		if owner_control != null:
			owner_control.release_focus()
	else:
		_focus_main_button()
	_update_board_input()


# Keyboard focus goes to the main button that can be pressed, only while keys and
# pad drive the buttons, so the focus ring and [member _board_active] agree.
func _focus_main_button() -> void:
	if _board_active:
		return
	for button: Button in [_next_button, _show_rest_button, _solve_button, _previous_button]:
		if button.visible and not button.disabled:
			button.grab_focus()
			return


# Redraws every text, button and the board from the current state.
func _render() -> void:
	var editing: bool = session == null
	_load_button.text = tr("Load")
	_paste_edit.placeholder_text = tr("Paste 81 digits")
	_previous_button.text = tr("Previous")
	_next_button.text = tr("Next")
	_show_rest_button.text = tr("Show the rest")
	_solve_button.text = tr("Solve") if editing else tr("Edit")
	_clear_button.text = tr("Clear")
	_picture_button.text = tr("Picture")
	_hint.text = tr("Press P to switch between the board and the buttons.")
	# Only where a keyboard is likely (desktop); a phone keeps the room.
	_hint.visible = OS.has_feature("pc")
	_picture_button.visible = editing
	_previous_button.visible = not editing
	_next_button.visible = not editing
	_show_rest_button.visible = false
	_share_button_row()
	_view.input_locked = not editing
	_paste_edit.editable = editing
	_paste_edit.focus_mode = Control.FOCUS_ALL if editing else Control.FOCUS_NONE
	_set_enabled(_load_button, editing)
	_update_board_input()
	if editing:
		_render_editing()
	else:
		_render_step()
	if _error != NO_ERROR:
		_show_text(_error_text(), error_color)
	_scroll.scroll_vertical = 0


func _render_editing() -> void:
	_title.text = tr("Solver")
	_counter.text = ""
	_view.highlight_cells(_conflicts)
	_view.highlight_candidates([] as Array[Dictionary])
	_show_text(tr("Type a puzzle on the board or paste it below, then press Solve."), body_color)


func _render_step() -> void:
	var count: int = session.step_count()
	var pos: int = session.position
	var at_end: bool = pos == count
	var stuck_here: bool = at_end and session.is_stuck() and not session.has_trial_steps()
	_counter.text = tr("Step %d of %d") % [pos, count]
	_view.set_board(session.board())
	_view.show_candidates_from(session.board())
	var trial_cells: Array[int] = []
	for i: int in pos:
		if session.step(i)["trial"]:
			trial_cells.append_array(session.step(i)["cells"])
	_view.mark_cells(trial_cells)

	var parts: Array[String] = []
	var step: Dictionary = session.current_step()
	if step.is_empty():
		_title.text = tr("Solver")
		if count > 0:
			parts.append(tr("Steps found: %d. Press Next to see the first one.") % count)
	else:
		_title.text = tr("Found by trial") if step["trial"] else tr(step["name"])
		parts.append(step["explanation"])
		if not step["trial"]:
			var marks: Array[Dictionary] = []
			for entry: Dictionary in (step["placements"] as Array) + (step["eliminations"] as Array):
				marks.append({"cell": int(entry["cell"]), "digit": int(entry["digit"])})
			var cells: Array[int] = []
			cells.assign(step["cells"])
			_view.highlight_cells(cells)
			_view.highlight_candidates(marks)
	var color: Color = body_color
	if stuck_here:
		parts.append(tr("The techniques in this app run out here. Show the rest fills the remaining cells by trial, with no explanation."))
	elif at_end:
		parts.append(tr("The puzzle is solved."))
		if session.has_trial_steps():
			parts.append(tr("The marked cells were found by trial, with no explanation."))
		color = success_color if count > 0 and not step.get("trial", false) else body_color
	_show_text("\n\n".join(parts), color)

	_set_enabled(_previous_button, pos > 0)
	_set_enabled(_next_button, not at_end)
	_next_button.visible = not stuck_here
	_show_rest_button.visible = stuck_here




# Each button is at least as wide as its text and paddings, and takes a share of the
# spare room in proportion to that. HFlowContainer moves what does not fit to a new row
# (narrow or scaled-up windows), so no text is trimmed.
func _share_button_row() -> void:
	var font: Font = _next_button.get_theme_font(&"font")
	for button: Button in [_previous_button, _next_button, _show_rest_button, _picture_button, _solve_button, _clear_button]:
		var need: float = ceilf(font.get_string_size(
				button.text, HORIZONTAL_ALIGNMENT_LEFT, -1, button_font_size).x) + 2.0 * button_padding
		button.custom_minimum_size.x = need
		button.size_flags_stretch_ratio = need
	# The paste field wraps above Load rather than cut its placeholder.
	_paste_edit.custom_minimum_size.x = ceilf(font.get_string_size(
			_paste_edit.placeholder_text, HORIZONTAL_ALIGNMENT_LEFT, -1, body_font_size).x) + 2.0 * button_padding


# Keeps the panel content in a centred column of at most [member max_content_width].
func _update_column() -> void:
	var side: int = maxi(panel_margin, int((_text_panel.size.x - max_content_width) / 2.0))
	_margin.add_theme_constant_override(&"margin_left", side)
	_margin.add_theme_constant_override(&"margin_right", side)


# The board cannot be narrower than nine tap targets. On a window scaled up past that it
# is drawn smaller to fit the width: each cell stays a full tap target on the real screen,
# because the window scale cancels this one out. No minimum width on the holder, so
# the window can still shrink. The page scrolls when the height does not fit.
func _fit_board() -> void:
	var need: Vector2 = _view.get_node(^"Margin/Layout").get_combined_minimum_size() \
			+ Vector2.ONE * 2.0 * BoardView.EDGE_MARGIN
	var fit: float = minf(1.0, _board_holder.size.x / need.x) if _board_holder.size.x > 0.0 else 1.0
	_board_holder.custom_minimum_size.y = need.y * fit
	_view.scale = Vector2.ONE * fit
	_view.size = _board_holder.size / fit


func _error_text() -> String:
	match _error:
		Solver.Status.MALFORMED:
			return tr("Paste exactly 81 characters: digits 1 to 9, with . or 0 for blanks. The board was not changed.")
		Solver.Status.CONFLICT:
			return tr("Some digits repeat in a row, column or box. The clashing cells are highlighted.")
		Solver.Status.NO_SOLUTION:
			return tr("This puzzle has no solution. Check the digits you entered.")
		_:
			return tr("This puzzle has more than one solution. Add more digits.")


# The board reads keys and pad buttons only while editing and the paste field is
# not being typed in (its digit keys would otherwise land on the board).
func _update_board_input() -> void:
	_view.set_process_input(session == null and _board_active and not _paste_edit.has_focus() \
			and not _import_view.visible)


func _show_text(text: String, color: Color) -> void:
	_body.text = text
	_body.add_theme_color_override(&"font_color", color)


func _set_enabled(button: Button, enabled: bool) -> void:
	button.disabled = not enabled
	# A disabled button must not keep (or take) a focus ring.
	button.focus_mode = Control.FOCUS_ALL if enabled else Control.FOCUS_NONE
	if not enabled and button.has_focus():
		button.release_focus()


func _apply_style() -> void:
	var panel := _flat_box(panel_color, 0)
	panel.border_width_bottom = panel_edge_width
	panel.border_color = panel_edge_color
	_text_panel.add_theme_stylebox_override(&"panel", panel)
	for side: StringName in [&"margin_left", &"margin_top", &"margin_right", &"margin_bottom"]:
		_margin.add_theme_constant_override(side, panel_margin)
	_panel_content.add_theme_constant_override(&"separation", row_gap)
	_button_row.add_theme_constant_override(&"h_separation", row_gap)
	_button_row.add_theme_constant_override(&"v_separation", row_gap)
	%PasteRow.add_theme_constant_override(&"h_separation", row_gap)
	%PasteRow.add_theme_constant_override(&"v_separation", row_gap)
	_title.add_theme_font_size_override(&"font_size", title_font_size)
	_title.add_theme_color_override(&"font_color", title_color)
	_counter.add_theme_font_size_override(&"font_size", body_font_size)
	_counter.add_theme_color_override(&"font_color", body_color)
	_body.add_theme_font_size_override(&"font_size", body_font_size)
	_hint.add_theme_font_size_override(&"font_size", hint_font_size)
	_hint.add_theme_color_override(&"font_color", placeholder_color)
	for scroll: ScrollContainer in [_scroll, _page_scroll]:
		_style_scrollbar(scroll.get_v_scroll_bar())
	_update_column()
	_scroll.custom_minimum_size.y = explanation_height
	var height: float = maxf(button_height, BoardView.MIN_TAP_SIZE)
	_paste_edit.custom_minimum_size.y = height
	_paste_edit.add_theme_font_size_override(&"font_size", body_font_size)
	var field := _flat_box(field_color, button_radius)
	field.set_border_width_all(2)
	field.border_color = field_border_color
	field.content_margin_left = button_padding
	field.content_margin_right = button_padding
	var field_focus: StyleBoxFlat = field.duplicate()
	field_focus.border_color = focus_color
	field_focus.draw_center = false
	field_focus.set_border_width_all(4)
	_paste_edit.add_theme_stylebox_override(&"normal", field)
	_paste_edit.add_theme_stylebox_override(&"read_only", field)
	_paste_edit.add_theme_stylebox_override(&"focus", field_focus)
	for color_name: StringName in [&"font_color", &"caret_color"]:
		_paste_edit.add_theme_color_override(color_name, body_color)
	_paste_edit.add_theme_color_override(&"font_uneditable_color", button_disabled_text_color)
	_paste_edit.add_theme_color_override(&"font_placeholder_color", placeholder_color)
	for button: Button in [_next_button, _show_rest_button, _solve_button]:
		_style_button(button, button_color, height)
	for button: Button in [_previous_button, _next_button, _show_rest_button, _picture_button, _solve_button, _clear_button]:
		button.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	for button: Button in [_previous_button, _picture_button, _clear_button, _load_button]:
		_style_button(button, secondary_button_color, height)


func _style_scrollbar(bar: VScrollBar) -> void:
	var track := _flat_box(scrollbar_track_color, scrollbar_width / 2)
	track.content_margin_left = scrollbar_width / 2.0
	track.content_margin_right = scrollbar_width / 2.0
	bar.add_theme_stylebox_override(&"scroll", track)
	bar.add_theme_stylebox_override(&"scroll_focus", track)
	bar.add_theme_stylebox_override(&"grabber", _flat_box(scrollbar_grabber_color, scrollbar_width / 2))
	var active := _flat_box(scrollbar_active_color, scrollbar_width / 2)
	bar.add_theme_stylebox_override(&"grabber_highlight", active)
	bar.add_theme_stylebox_override(&"grabber_pressed", active)


func _style_button(button: Button, color: Color, height: float) -> void:
	button.custom_minimum_size.y = height
	button.add_theme_font_size_override(&"font_size", button_font_size)
	var normal := _flat_box(color, button_radius)
	var disabled := _flat_box(button_disabled_color, button_radius)
	for box: StyleBoxFlat in [normal, disabled]:
		box.content_margin_left = button_padding
		box.content_margin_right = button_padding
	for state: StringName in [&"normal", &"hover", &"pressed", &"hover_pressed"]:
		button.add_theme_stylebox_override(state, normal)
	button.add_theme_stylebox_override(&"disabled", disabled)
	var focus := _flat_box(focus_color, button_radius)
	focus.draw_center = false
	focus.set_border_width_all(4)
	focus.border_color = focus_color
	button.add_theme_stylebox_override(&"focus", focus)
	for color_name: StringName in [&"font_color", &"font_hover_color", &"font_pressed_color", &"font_hover_pressed_color", &"font_focus_color"]:
		button.add_theme_color_override(color_name, button_text_color)
	button.add_theme_color_override(&"font_disabled_color", button_disabled_text_color)


func _flat_box(color: Color, radius: int) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = color
	box.set_corner_radius_all(radius)
	return box
