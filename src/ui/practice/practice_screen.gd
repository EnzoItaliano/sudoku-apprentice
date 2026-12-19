class_name PracticeScreen
extends Control
## Practice mode (story 005): a few puzzles that need one technique, with hearts,
## a technique-naming hint and a completion report. Shows a [PracticeSession] on a
## [BoardView]; all rules live in the session.
##
## Connect [signal practice_completed] to learn when the player taps Finish.
## [method start_single] runs one given puzzle instead (the daily challenge, story 024):
## same hearts and hints; running out of hearts restarts that same puzzle.
##
## Example:
## [codeblock]
## var screen: PracticeScreen = preload("res://src/ui/practice/practice_screen.tscn").instantiate()
## add_child(screen)  # add to the tree first: the board is built in _ready
## screen.practice_completed.connect(func(id: String) -> void: print("done ", id))
## screen.start_practice("naked_pair")
## [/codeblock]

## Emitted when the player taps Finish after solving every puzzle.
signal practice_completed(technique_id: String)

@export_group("Data")
## Folder with one puzzle file per technique.
@export_dir var puzzles_dir: String = PuzzleLibrary.DEFAULT_PUZZLES_DIR
## Practice tuning file (hearts, puzzles per session).
@export_file("*.json") var settings_path: String = PracticeSession.DEFAULT_SETTINGS_PATH
## Technique ladder file (names and levels).
@export_file("*.json") var techniques_path: String = TechniqueDetector.DEFAULT_TECHNIQUES_PATH

@export_group("Style")
## Height of the line under the top bar, in pixels.
@export var panel_edge_width: int = 3
## Space around the top bar's content, in pixels.
@export var panel_margin: int = 12
## Edge of a heart icon, in pixels.
@export var heart_size: float = 26.0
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
var session: PracticeSession

var _palette: UiPalette = UiPalette.current()
## Palette role of the message's color.
var _message_role: StringName = &"text"
var _library: PuzzleLibrary
var _detector: TechniqueDetector
var _locked: bool = false
var _restarted: bool = false
var _hint_shown: bool = false
var _single: bool = false
var _shown_position: int = 0
var _shown_total: int = 0

@onready var _top_panel: PanelContainer = %TopPanel
@onready var _margin: MarginContainer = %Margin
@onready var _hearts_row: HBoxContainer = %HeartsRow
@onready var _progress: Label = %Progress
@onready var _hint_button: Button = %HintButton
@onready var _message: Label = %Message
@onready var _action_button: Button = %ActionButton
@onready var _view: BoardView = %BoardView


func _ready() -> void:
	_palette = UiPalette.current()
	_apply_style()
	UiPalette.watch(_on_palette_changed)
	_hint_button.pressed.connect(_on_hint_pressed)
	_action_button.pressed.connect(_on_action_pressed)
	_view.digit_placed.connect(_on_digit_placed)
	_view.digit_cleared.connect(_on_digit_cleared)
	_view.cell_selected.connect(_on_other_input.unbind(1))
	_view.note_toggled.connect(_on_other_input.unbind(2))
	_view.pencil_mode_changed.connect(_on_other_input.unbind(1))


## Starts a practice session for [param technique_id]. Returns false (and pushes
## an error) on a bad settings or data file, or an unknown technique. Call after
## the screen is in the scene tree.
func start_practice(technique_id: String) -> bool:
	_single = false
	_shown_total = 0
	return _start(PuzzleLibrary.from_directory(puzzles_dir), technique_id)


## Starts a one-puzzle session on [param puzzle] ({id, givens, solution, technique}),
## with the practice hearts. Returns false (and pushes an error) on a bad settings or
## technique file. Call after the screen is in the scene tree. With [param total] above 0
## the progress text shows [param pack_position] of [param total] (the place in a pack)
## instead of the session's own count.
func start_single(puzzle: Dictionary, pack_position: int = 0, total: int = 0) -> bool:
	_single = true
	_shown_position = pack_position
	_shown_total = total
	return _start(PuzzleLibrary.from_puzzles([puzzle]), str(puzzle["technique"]))


func _start(library: PuzzleLibrary, technique_id: String) -> bool:
	_library = library
	_detector = TechniqueDetector.from_file(techniques_path)
	var settings: Dictionary = PracticeSession.load_settings(settings_path)
	if settings.is_empty() or _library == null or _detector == null:
		push_error("Practice data could not be loaded")
		return false
	if _single:
		settings["puzzles_per_session"] = 1
	var created: PracticeSession = PracticeSession.create(_library, _detector, technique_id, settings)
	if created == null:
		return false
	session = created
	session.hearts_changed.connect(_on_hearts_changed)
	session.puzzle_solved.connect(_on_puzzle_solved)
	session.session_restarted.connect(_on_session_restarted)
	_build_hearts()
	_show_puzzle()
	_show_text(tr("Fill the board. Every digit you place is checked."), &"text")
	return true


func _show_puzzle() -> void:
	_locked = false
	_view.input_locked = false
	_view.set_board(BoardState.from_string(session.current_puzzle()["givens"]))
	_view.set_pencil_mode(false)
	_hint_button.disabled = false
	_hint_button.focus_mode = Control.FOCUS_ALL
	_action_button.visible = false
	_hint_button.grab_focus()
	if _shown_total > 0:
		_progress.text = tr("Puzzle %d of %d") % [_shown_position, _shown_total]
	else:
		_progress.text = tr("Puzzle %d of %d") % [session.puzzle_index + 1, session.puzzle_count()]
	_refresh_hearts()


func _on_digit_placed(cell: int, digit: int) -> void:
	if _locked:
		return
	_clear_hint()
	_restarted = false
	# The view already overwrote the cell; the session still holds the previous correct digit.
	var previous: int = session.entry(cell)
	var verdict: PracticeSession.Verdict = session.place(cell, digit)
	if verdict == PracticeSession.Verdict.WRONG:
		# Restore the previous entry (0 clears). After a restart the board was reset, so leave it.
		if not _restarted:
			_view.set_entry(cell, previous)
			_show_text(tr("%d does not fit in that cell. You lost a heart.") % digit, &"error_text")


func _on_digit_cleared(cell: int) -> void:
	if not _locked:
		session.clear(cell)
		_clear_hint()


func _on_other_input() -> void:
	_clear_hint()


func _clear_hint() -> void:
	if _hint_shown:
		_hint_shown = false
		_view.clear_highlights()


func _on_hint_pressed() -> void:
	if _locked:
		return
	var step: Dictionary = session.hint(_view.notes)
	if step["stuck"]:
		_show_text(tr("No hint is available for this position."), &"text")
		return
	var marks: Array[Dictionary] = []
	for entry: Dictionary in (step["placements"] as Array) + (step["eliminations"] as Array):
		marks.append({"cell": int(entry["cell"]), "digit": int(entry["digit"])})
	var cells: Array[int] = []
	cells.assign(step["cells"])
	_view.highlight_cells(cells)
	_view.highlight_candidates(marks)
	_hint_shown = true
	var technique_name: String = str(step["technique"])
	for entry: Dictionary in _detector.techniques:
		if entry["id"] == step["technique"]:
			technique_name = entry["name"]
	_show_text(tr("Hint: %s. Look at the highlighted cells.") % tr(technique_name), &"info_text")


func _on_hearts_changed(_hearts: int) -> void:
	_refresh_hearts()


func _on_puzzle_solved(_index: int) -> void:
	_locked = true
	_view.input_locked = true
	_clear_hint()
	_hint_button.disabled = true
	_hint_button.focus_mode = Control.FOCUS_NONE
	_hint_button.release_focus()
	_action_button.visible = true
	_action_button.grab_focus()
	if session.is_complete:
		var done: String = tr("Puzzle solved. Well done!") if _single else tr("All puzzles solved. Practice complete!")
		_show_text(done, &"success_text")
		_action_button.text = tr("Finish")
	else:
		_show_text(tr("Puzzle solved!"), &"success_text")
		_action_button.text = tr("Next puzzle")


func _on_session_restarted() -> void:
	_restarted = true
	_show_puzzle()
	var text: String = tr("Out of hearts. The same puzzle starts again.") if _single \
			else tr("Out of hearts. Practice restarts with fresh puzzles.")
	_show_text(text, &"error_text")


func _on_action_pressed() -> void:
	if session.is_complete:
		practice_completed.emit(session.technique_id)
		return
	_show_puzzle()
	_show_text(tr("Fill the board. Every digit you place is checked."), &"text")


func _build_hearts() -> void:
	for child: Node in _hearts_row.get_children():
		child.queue_free()
	for i: int in session.max_hearts:
		var heart := Panel.new()
		heart.custom_minimum_size = Vector2(heart_size, heart_size)
		_hearts_row.add_child(heart)


func _refresh_hearts() -> void:
	var i: int = 0
	for heart: Node in _hearts_row.get_children():
		var box := UiStyle.flat_box(_palette.heart_full if i < session.hearts else _palette.heart_empty, int(heart_size / 2.0))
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
	# The page scrolls when a big text size leaves no room; a touch drag on the panel or the
	# board scrolls it too (a drag never enters a digit: see CellView.was_dragged).
	var page: ScrollContainer = %PageScroll
	page.scroll_deadzone = 12
	page.follow_focus = true
	(page.get_child(0).get_child(0) as Control).mouse_filter = Control.MOUSE_FILTER_PASS
	UiStyle.style_scrollbar(page.get_v_scroll_bar(), _palette.scrollbar_track,
			_palette.scrollbar_grabber, _palette.primary_pressed, 10)
	_apply_colors()
	for side: StringName in [&"margin_left", &"margin_top", &"margin_right", &"margin_bottom"]:
		_margin.add_theme_constant_override(side, panel_margin)
	_hearts_row.add_theme_constant_override(&"separation", 4)
	_progress.add_theme_font_size_override(&"font_size", progress_font_size)
	_message.add_theme_font_size_override(&"font_size", message_font_size)
	_message.custom_minimum_size.y = message_min_height
	_hint_button.custom_minimum_size.x = hint_button_width
	_hint_button.text = tr("Hint")
	_action_button.visible = false


# Every palette color of the screen; the board colors itself.
func _apply_colors() -> void:
	var panel := UiStyle.flat_box(_palette.surface, 0)
	panel.border_width_bottom = panel_edge_width
	panel.border_color = _palette.surface_edge
	_top_panel.add_theme_stylebox_override(&"panel", panel)
	_progress.add_theme_color_override(&"font_color", _palette.text)
	_style_button(_hint_button, _palette.secondary, _palette.on_secondary)
	_style_button(_action_button, _palette.primary, _palette.on_primary)
	_message.add_theme_color_override(&"font_color", _palette.get(_message_role))
	if session != null:
		_refresh_hearts()


func _style_button(button: Button, color: Color, text_color: Color) -> void:
	button.custom_minimum_size.y = maxf(button_height, BoardView.MIN_TAP_SIZE)
	button.add_theme_font_size_override(&"font_size", button_font_size)
	var normal := UiStyle.flat_box(color, button_radius)
	var disabled := UiStyle.flat_box(_palette.disabled, button_radius)
	for state: StringName in [&"normal", &"hover", &"pressed", &"hover_pressed"]:
		button.add_theme_stylebox_override(state, normal)
	button.add_theme_stylebox_override(&"disabled", disabled)
	var focus := UiStyle.flat_box(_palette.focus, button_radius)
	focus.draw_center = false
	focus.set_border_width_all(4)
	focus.border_color = _palette.focus
	button.add_theme_stylebox_override(&"focus", focus)
	for color_name: StringName in [&"font_color", &"font_hover_color", &"font_pressed_color", &"font_hover_pressed_color"]:
		button.add_theme_color_override(color_name, text_color)
	# A focused button would otherwise fall back to the theme's own focus text color.
	button.add_theme_color_override(&"font_focus_color", text_color)
	button.add_theme_color_override(&"font_disabled_color", _palette.on_disabled)

