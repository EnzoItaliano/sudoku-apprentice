class_name DrillScreen
extends Control
## Lesson practice as "find the technique" drills (story 040, design/game-brief.md
## MVP feature 5). Shows a [DrillSession] on a [BoardView]: hearts, a prompt naming
## the technique, the drill count, a free hint and a completion report. All rules
## live in the session; this screen only shows its state and forwards input.
##
## Per drill phase ([enum DrillSession.Phase]):
## - MOVE: place the digit the technique gives (digit pad, as in practice).
## - SELECT: tap the pattern's cells to toggle them (drawn marked), then Confirm.
##   Keyboard: arrows move without toggling; a digit key toggles the cell the
##   arrows reached; Enter presses the focused Confirm button.
## - ELIMINATE: the pattern stays highlighted and Pencil is on; tapping a digit
##   removes that candidate from the selected cell.
##
## Same contract as [method PracticeScreen.start_practice]: connect
## [signal practice_completed] to learn when the player taps Finish.
##
## Example:
## [codeblock]
## var screen: DrillScreen = preload("res://src/ui/practice/drill_screen.tscn").instantiate()
## add_child(screen)  # add to the tree first: the board is built in _ready
## screen.practice_completed.connect(func(id: String) -> void: print("done ", id))
## screen.start_practice("x_wing")
## [/codeblock]

## Emitted when the player taps Finish after the last drill.
signal practice_completed(technique_id: String)

## Keyboard / gamepad actions that move the board selection. A cell selected while
## one of them is held was reached by navigation, not tapped.
const NAVIGATION_ACTIONS: Array[StringName] = [&"board_left", &"board_right", &"board_up", &"board_down"]

@export_group("Data")
## Folder with one drill file per technique.
@export_dir var drills_dir: String = DrillSession.DEFAULT_DRILLS_DIR
## Practice tuning file (hearts, drills per session, move-only techniques).
@export_file("*.json") var settings_path: String = DrillSession.DEFAULT_SETTINGS_PATH
## Technique ladder file (names and levels).
@export_file("*.json") var techniques_path: String = TechniqueDetector.DEFAULT_TECHNIQUES_PATH

@export_group("Style")
## Height of the line under the top bar, in pixels.
@export var panel_edge_width: int = 3
## Space around the top bar's content, in pixels.
@export var panel_margin: int = 12
## Edge of a heart icon, in pixels.
@export var heart_size: float = 26.0
## Space between hearts, in pixels.
@export var heart_gap: int = 4
## Prompt ("Find the ...") font size.
@export var prompt_font_size: int = 22
## Message font size.
@export var message_font_size: int = 19
## Progress label font size.
@export var progress_font_size: int = 20
## Button font size.
@export var button_font_size: int = 22
## Height of the message line so the board does not jump, in pixels.
@export var message_min_height: float = 52.0
## Height of buttons; at least [constant BoardView.MIN_TAP_SIZE].
@export var button_height: float = 52.0
## Width of the Hint button, in pixels.
@export var hint_button_width: float = 110.0
## Corner radius of buttons, in pixels.
@export var button_radius: int = 14

## The running session (null before [method start_practice] succeeds).
var session: DrillSession

var _palette: UiPalette = UiPalette.current()
## Palette role of the message's color.
var _message_role: StringName = &"text"
var _detector: TechniqueDetector
var _technique_name: String = ""
var _locked: bool = false
var _restarted: bool = false
var _hint_shown: bool = false
## True while the answer to a failed drill is on screen.
var _failure_shown: bool = false
## Cell reached with the arrows in SELECT (a digit key toggles it); -1 after a tap.
var _nav_cell: int = -1

@onready var _top_panel: PanelContainer = %TopPanel
@onready var _margin: MarginContainer = %Margin
@onready var _hearts_row: HBoxContainer = %HeartsRow
@onready var _progress: Label = %Progress
@onready var _hint_button: Button = %HintButton
@onready var _prompt: Label = %Prompt
@onready var _message: Label = %Message
@onready var _confirm_button: Button = %ConfirmButton
@onready var _action_button: Button = %ActionButton
@onready var _view: BoardView = %BoardView


func _ready() -> void:
	_palette = UiPalette.current()
	_apply_style()
	UiPalette.watch(_on_palette_changed)
	_hint_button.pressed.connect(_on_hint_pressed)
	_confirm_button.pressed.connect(_on_confirm_pressed)
	_action_button.pressed.connect(_on_action_pressed)
	_view.cell_selected.connect(_on_cell_selected)
	_view.digit_placed.connect(_on_digit_placed)
	_view.note_toggled.connect(_on_note_toggled)
	_view.digit_cleared.connect(_on_other_input.unbind(1))
	_view.pencil_mode_changed.connect(_on_other_input.unbind(1))


## Starts a drill session for [param technique_id]. Returns false (and pushes an
## error) on a bad settings, technique or drill file, or an unknown technique.
## Call after the screen is in the scene tree.
func start_practice(technique_id: String) -> bool:
	return _start(technique_id, [])


## Starts a session of exactly one drill, [param drill] of [param technique_id] (the
## daily drill, story 048). Hearts work as in [method start_practice]; at zero hearts
## the same drill starts again. Returns false on bad data or an unknown technique.
func start_single(technique_id: String, drill: Dictionary) -> bool:
	return _start(technique_id, [drill])


# Shared start: an empty [param only] means the technique's whole drill set.
func _start(technique_id: String, only: Array[Dictionary]) -> bool:
	_detector = TechniqueDetector.from_file(techniques_path)
	var settings: Dictionary = DrillSession.load_settings(settings_path)
	if settings.is_empty() or _detector == null:
		push_error("Drill data could not be loaded")
		return false
	var pool: Array[Dictionary] = only if not only.is_empty() else DrillSession.load_drills(technique_id, drills_dir)
	var created: DrillSession = DrillSession.create(pool, _detector, technique_id, settings)
	if created == null:
		return false
	session = created
	_technique_name = technique_id
	for entry: Dictionary in _detector.techniques:
		if entry["id"] == technique_id:
			_technique_name = entry["name"]
	session.hearts_changed.connect(_on_hearts_changed)
	session.phase_changed.connect(_on_phase_changed)
	session.drill_completed.connect(_on_drill_completed)
	session.session_restarted.connect(_on_session_restarted)
	session.session_completed.connect(_on_session_completed)
	_prompt.text = tr("Find the %s") % tr(_technique_name)
	_build_hearts()
	_show_drill()
	return true


func _show_drill() -> void:
	_failure_shown = false
	_locked = false
	_hint_shown = false
	_nav_cell = -1
	_view.input_locked = false
	_view.set_board(session.board)
	_view.show_candidates_from(session.board)
	_view.set_pencil_mode(session.phase == DrillSession.Phase.ELIMINATE)
	_set_hint_enabled(true)
	_action_button.visible = false
	_progress.text = tr("Drill %d of %d") % [session.drill_index + 1, session.drill_count()]
	_refresh_hearts()
	_refresh_marks()
	_refresh_confirm()
	_hint_button.grab_focus()
	_show_instruction()


func _show_instruction() -> void:
	match session.phase:
		DrillSession.Phase.MOVE:
			_show_text(tr("Place the digit it lets you fill in."), &"text")
		DrillSession.Phase.SELECT:
			_show_text(tr("Tap the cells of the pattern, then tap Confirm."), &"text")
		DrillSession.Phase.ELIMINATE:
			_show_text(tr("Remove every candidate the pattern rules out (%d left).")
					% session.remaining_eliminations().size(), &"text")


func _on_cell_selected(cell: int) -> void:
	_clear_hint()
	if _locked or session.phase != DrillSession.Phase.SELECT:
		return
	for action: StringName in NAVIGATION_ACTIONS:
		if Input.is_action_pressed(action):
			_nav_cell = cell
			return
	_nav_cell = -1
	_toggle(cell)


func _toggle(cell: int) -> void:
	session.toggle_cell(cell)
	_refresh_marks()
	_refresh_confirm()


# SELECT: a digit or note on the cell the arrows reached toggles it (keyboard play);
# on a tapped cell it is a mistake of mode, so the instruction is repeated.
func _select_by_key(cell: int) -> void:
	if cell == _nav_cell:
		_toggle(cell)
	else:
		_show_instruction()


func _on_digit_placed(cell: int, digit: int) -> void:
	_clear_hint()
	if _locked:
		return
	match session.phase:
		DrillSession.Phase.MOVE:
			_restarted = false
			var verdict: DrillSession.Verdict = session.place(cell, digit)
			# After a restart the board was reset, so leave it.
			if verdict == DrillSession.Verdict.WRONG and not _restarted:
				_view.set_entry(cell, 0)
				_show_text(tr("%d is not the move this technique gives. You lost a heart.") % digit, &"error_text")
		DrillSession.Phase.SELECT:
			_view.set_entry(cell, 0)
			_select_by_key(cell)
		DrillSession.Phase.ELIMINATE:
			_view.set_entry(cell, 0)
			_view.set_pencil_mode(true)
			_show_text(tr("In this step you remove candidates. Pencil is on again."), &"text")


func _on_note_toggled(cell: int, digit: int) -> void:
	_clear_hint()
	if _locked:
		return
	match session.phase:
		DrillSession.Phase.SELECT:
			_view.set_notes(cell, _view.notes[cell] ^ (1 << (digit - 1)))
			_select_by_key(cell)
		DrillSession.Phase.ELIMINATE:
			_restarted = false
			var verdict: DrillSession.Verdict = session.eliminate(cell, digit)
			if _locked or _restarted:
				return
			# Undo a rejected or ignored toggle: the notes always mirror the drill's candidates.
			_view.show_candidates_from(session.board)
			if verdict == DrillSession.Verdict.WRONG:
				_show_text(tr("The pattern does not rule out that candidate. You lost a heart."), &"error_text")
			elif verdict == DrillSession.Verdict.CORRECT:
				_show_instruction()
		# MOVE: notes are the player's own scratch marks.


func _on_other_input() -> void:
	_clear_hint()


func _on_confirm_pressed() -> void:
	if _locked:
		return
	_clear_hint()
	_restarted = false
	var verdict: DrillSession.Verdict = session.confirm_selection()
	if verdict == DrillSession.Verdict.WRONG and not _restarted:
		session.clear_selection()
		_refresh_marks()
		_refresh_confirm()
		_show_text(tr("Those cells do not form the %s pattern. You lost a heart.") % tr(_technique_name), &"error_text")


func _on_hint_pressed() -> void:
	if _locked:
		return
	_clear_hint()
	var step: Dictionary = session.hint()
	if step.is_empty():
		if session.phase == DrillSession.Phase.SELECT and not session.is_complete:
			_show_text(tr("Every cell of the pattern is selected. Tap Confirm."), &"info_text")
		return
	var cell: int = int(step["cell"])
	var digit: int = int(step["digit"])
	var cells: Array[int] = [cell]
	var marks: Array[Dictionary] = [{"cell": cell, "digit": digit}]
	match session.phase:
		DrillSession.Phase.MOVE:
			_view.highlight_cells(cells)
			_show_text(tr("Hint: the move is in the highlighted cell."), &"info_text")
		DrillSession.Phase.SELECT:
			_view.highlight_cells(cells)
			_show_text(tr("Hint: the highlighted cell is part of the pattern."), &"info_text")
		DrillSession.Phase.ELIMINATE:
			# The pattern stays highlighted; the hint adds one candidate.
			_view.highlight_candidates(marks)
			_show_text(tr("Hint: the pattern rules out the highlighted candidate."), &"info_text")
	_hint_shown = true


func _clear_hint() -> void:
	if _hint_shown:
		_hint_shown = false
		_refresh_marks()


func _on_hearts_changed(_hearts: int) -> void:
	_refresh_hearts()


func _on_phase_changed(_phase: DrillSession.Phase) -> void:
	_nav_cell = -1
	_view.set_pencil_mode(true)
	_refresh_marks()
	_refresh_confirm()
	_hint_button.grab_focus()
	_show_text(tr("That is the pattern! Now remove every candidate it rules out (%d left).")
			% session.remaining_eliminations().size(), &"success_text")


func _on_drill_completed(_index: int) -> void:
	_locked = true
	_view.input_locked = true
	_clear_hint()
	_set_hint_enabled(false)
	_confirm_button.visible = false
	_action_button.visible = true
	_action_button.text = tr("Next drill")
	_action_button.grab_focus()
	_show_text(tr("Drill done!"), &"success_text")


func _on_session_completed() -> void:
	_action_button.text = tr("Finish")
	_show_text(tr("All drills done. Practice complete!"), &"success_text")


func _on_session_restarted() -> void:
	_restarted = true
	if _show_failure():
		return
	_show_drill()
	_show_text(tr("Out of hearts. The drills start again from the first one."), &"error_text")


# Out of hearts: shows the drill that was failed with its pattern marked and the written
# answer; the action button then starts the session again. False (nothing changed) when
# there is nothing to explain, and the caller restarts at once.
func _show_failure() -> bool:
	var failure: Dictionary = session.failure
	if failure.is_empty():
		return false
	var board: BoardState = failure["board"]
	var step: Dictionary = failure["step"]
	var explanation: String = StepExplainer.new().explain(step, board)
	if explanation.is_empty():
		return false
	_locked = true
	_hint_shown = false
	_clear_hint()
	_view.input_locked = true
	_view.set_board(board)
	_view.show_candidates_from(board)
	_view.set_pencil_mode(false)
	_view.clear_highlights()
	_view.mark_cells([] as Array[int])
	var pattern: Array[int] = []
	pattern.assign(step["cells"])
	for placement: Dictionary in step["placements"]:
		pattern.append(int(placement["cell"]))
	_view.highlight_cells(pattern)
	var removable: Array[Dictionary] = []
	removable.assign(step["eliminations"])
	_view.highlight_candidates(removable)
	_failure_shown = true
	_refresh_hearts()
	_set_hint_enabled(false)
	_confirm_button.visible = false
	_action_button.visible = true
	_action_button.text = tr("Try again")
	_action_button.grab_focus()
	_show_text(tr("Out of hearts. The drills start again from the first one.") + "\n"
			+ tr("The answer: %s") % explanation, &"error_text")
	return true


func _on_action_pressed() -> void:
	if session.is_complete:
		practice_completed.emit(session.technique_id)
		return
	_show_drill()


# Draws the phase's own marks: the selection (SELECT) or the confirmed pattern
# (ELIMINATE). Clears any hint highlight.
func _refresh_marks() -> void:
	_view.clear_highlights()
	var marked: Array[int] = []
	if session.phase == DrillSession.Phase.SELECT:
		marked.assign(session.selected_cells())
	_view.mark_cells(marked)
	var pattern: Array[int] = []
	pattern.assign(session.pattern_cells())
	_view.highlight_cells(pattern)


func _refresh_confirm() -> void:
	var selecting: bool = session.phase == DrillSession.Phase.SELECT and not _locked
	_confirm_button.visible = selecting
	var was_disabled: bool = _confirm_button.disabled
	_confirm_button.disabled = session.selected_cells().is_empty()
	_confirm_button.focus_mode = Control.FOCUS_NONE if _confirm_button.disabled else Control.FOCUS_ALL
	if _confirm_button.disabled:
		_confirm_button.release_focus()
	elif selecting and was_disabled:
		_confirm_button.grab_focus()


func _set_hint_enabled(enabled: bool) -> void:
	_hint_button.disabled = not enabled
	_hint_button.focus_mode = Control.FOCUS_ALL if enabled else Control.FOCUS_NONE
	if not enabled:
		_hint_button.release_focus()


func _build_hearts() -> void:
	for child: Node in _hearts_row.get_children():
		child.queue_free()
	for i: int in session.max_hearts:
		var heart := Panel.new()
		heart.custom_minimum_size = Vector2(heart_size, heart_size)
		_hearts_row.add_child(heart)


# Draws the hearts. The failure screen shows none filled, though the session has already
# refilled them for the restart.
func _refresh_hearts() -> void:
	var filled: int = 0 if _failure_shown else session.hearts
	var i: int = 0
	for heart: Node in _hearts_row.get_children():
		var box := UiStyle.flat_box(_palette.heart_full if i < filled else _palette.heart_empty, int(heart_size / 2.0))
		(heart as Panel).add_theme_stylebox_override(&"panel", box)
		i += 1


# Shows [param text] in the color of the palette [param role].
func _show_text(text: String, role: StringName) -> void:
	_message_role = role
	_message.text = text
	_message.add_theme_color_override(&"font_color", _palette.get(role))


# Re-colors the screen in place (story 044): the session, board and message stay.
func _on_palette_changed(palette: UiPalette) -> void:
	_palette = palette
	_apply_colors()


func _apply_style() -> void:
	_apply_colors()
	for side: StringName in [&"margin_left", &"margin_top", &"margin_right", &"margin_bottom"]:
		_margin.add_theme_constant_override(side, panel_margin)
	_hearts_row.add_theme_constant_override(&"separation", heart_gap)
	_progress.add_theme_font_size_override(&"font_size", progress_font_size)
	_prompt.add_theme_font_size_override(&"font_size", prompt_font_size)
	_message.add_theme_font_size_override(&"font_size", message_font_size)
	_message.custom_minimum_size.y = message_min_height
	_hint_button.custom_minimum_size.x = hint_button_width
	_hint_button.text = tr("Hint")
	_confirm_button.text = tr("Confirm")
	_confirm_button.visible = false
	_action_button.visible = false


# Every palette color of the screen; the board colors itself.
func _apply_colors() -> void:
	var panel := UiStyle.flat_box(_palette.surface, 0)
	panel.border_width_bottom = panel_edge_width
	panel.border_color = _palette.surface_edge
	_top_panel.add_theme_stylebox_override(&"panel", panel)
	_progress.add_theme_color_override(&"font_color", _palette.text)
	_prompt.add_theme_color_override(&"font_color", _palette.text)
	_style_button(_hint_button, _palette.secondary, _palette.on_secondary)
	_style_button(_confirm_button, _palette.primary, _palette.on_primary)
	_style_button(_action_button, _palette.primary, _palette.on_primary)
	_message.add_theme_color_override(&"font_color", _palette.get(_message_role))
	if session != null:
		_refresh_hearts()


func _style_button(button: Button, color: Color, text_color: Color) -> void:
	button.custom_minimum_size.y = maxf(button_height, BoardView.MIN_TAP_SIZE)
	button.add_theme_font_size_override(&"font_size", button_font_size)
	var normal := UiStyle.flat_box(color, button_radius)
	for state: StringName in [&"normal", &"hover", &"pressed", &"hover_pressed"]:
		button.add_theme_stylebox_override(state, normal)
	button.add_theme_stylebox_override(&"disabled", UiStyle.flat_box(_palette.disabled, button_radius))
	button.add_theme_stylebox_override(&"focus", UiStyle.focus_box(_palette.focus, button_radius))
	for color_name: StringName in [&"font_color", &"font_hover_color", &"font_pressed_color", &"font_hover_pressed_color"]:
		button.add_theme_color_override(color_name, text_color)
	# A focused button would otherwise fall back to the theme's own focus text color.
	button.add_theme_color_override(&"font_focus_color", text_color)
	button.add_theme_color_override(&"font_disabled_color", _palette.on_disabled)
