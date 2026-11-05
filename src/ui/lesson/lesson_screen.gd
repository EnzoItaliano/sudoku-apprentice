class_name LessonScreen
extends Control
## A short guided lesson for one sudoku technique: explanation, highlighted
## pattern, then a guided move on a [BoardView].
##
## Lessons are data: one JSON file per technique id inside [member lessons_dir].
## All fields are flat; text is passed through [method Object.tr] when shown.
## [codeblock]
## {
##   "technique": "naked_pair",          # id from techniques.json, same as the file name
##   "title": "Naked Pair",
##   "explain": ["card 1", "card 2"],    # one or two text cards
##   "pattern_caption": "...",           # shown while the pattern is highlighted
##   "prompt": "...",                    # asks for the guided move
##   "success": "...",                   # shown after a correct move
##   "wrong_cell": "...",                # right idea, wrong cell
##   "wrong_digit": "...",               # right cell, wrong digit or note
##   "wrong_generic": "...",             # any other wrong move
##   "board": "81 chars",                # digits, '.' = empty
##   "candidates": ["1259", "", ...],    # optional: 81 digit strings (the pencil marks);
##                                       # absent = the basic marks implied by "board"
##   "pattern": {"cells": [int], "candidates": [{"cell": int, "digit": int}]},
##   "answer": {"type": "place"|"eliminate", "cell": int, "digit": int}
## }
## [/codeblock]
## "place" lessons ask for a digit in a cell. "eliminate" lessons switch pencil
## mode on and ask the player to erase one note. A wrong move is undone, a
## message names why it is wrong, and the player may retry (no penalty).
##
## The screen only displays and judges the lesson; it holds no skill-path state.
## Connect [signal lesson_completed] to learn when the player finishes.
##
## Example:
## [codeblock]
## var screen: LessonScreen = preload("res://src/ui/lesson/lesson_screen.tscn").instantiate()
## add_child(screen)  # add to the tree first: the board is built in _ready
## screen.lesson_completed.connect(func(id: String) -> void: print("done ", id))
## screen.start_lesson("naked_pair")
## [/codeblock]

## Emitted when the player taps Finish after a correct guided move.
signal lesson_completed(technique_id: String)

## Default folder holding one lesson JSON file per technique.
const DEFAULT_LESSONS_DIR: String = "res://src/data/lessons/"
## Keys every lesson file must have (checked when a file is loaded).
const REQUIRED_KEYS: PackedStringArray = [
	"technique", "title", "explain", "pattern_caption", "prompt", "success",
	"wrong_cell", "wrong_digit", "wrong_generic", "board", "pattern", "answer",
]

enum _Phase { EXPLAIN, PATTERN, PROMPT, DONE }

@export_group("Content")
## Folder the lesson files are read from (inject another folder for tests).
@export_dir var lessons_dir: String = DEFAULT_LESSONS_DIR
## Primary button text while more steps follow.
@export var next_label: String = "Next"
## Primary button text on the last step (disabled until the move is correct).
@export var finish_label: String = "Finish"
## Shown in a placement lesson when a digit tap changed a pencil note because
## Pencil mode is on (the move there is placing a digit, so no digit was placed).
@export var pencil_note_message: String = "Pencil mode is on, so this changed a note. Turn Pencil off to place the digit."

@export_group("Style")
## Background of the text panel.
@export var panel_color: Color = Color("#FFFFFF")
## Colour of the line under the text panel.
@export var panel_edge_color: Color = Color("#DDE3EE")
## Height of the line under the text panel, in pixels.
@export var panel_edge_width: int = 3
## Lesson title colour.
@export var title_color: Color = Color("#2B3A67")
## Body text colour.
@export var body_color: Color = Color("#1F2A44")
## Colour of the "wrong move" message.
@export var error_color: Color = Color("#D93636")
## Colour of the "correct move" message.
@export var success_color: Color = Color("#3C8F00")
## Outline of the primary button while it has keyboard focus.
@export var focus_color: Color = Color("#2B3A67")
## Primary button colour.
@export var button_color: Color = Color("#58CC02")
## Primary button colour while disabled.
@export var button_disabled_color: Color = Color("#DDE3EE")
## Primary button text colour.
@export var button_text_color: Color = Color("#FFFFFF")
## Primary button text colour while disabled.
@export var button_disabled_text_color: Color = Color("#8A93A8")
## Title font size.
@export var title_font_size: int = 26
## Body font size.
@export var body_font_size: int = 19
## Primary button font size.
@export var button_font_size: int = 24
## Space around the text panel's content, in pixels.
@export var panel_margin: int = 14
## Corner radius of the primary button, in pixels.
@export var button_radius: int = 14
## Smallest height of the body text so the board does not jump between steps.
@export var body_min_height: float = 120.0
## Height of the primary button; at least [constant BoardView.MIN_TAP_SIZE].
@export var button_height: float = 52.0

var _lesson: Dictionary = {}
var _board: BoardState
var _answer: GuidedStep
var _phase: _Phase = _Phase.EXPLAIN
var _card: int = 0

@onready var _text_panel: PanelContainer = %TextPanel
@onready var _margin: MarginContainer = %Margin
@onready var _title: Label = %Title
@onready var _body: Label = %Body
@onready var _button: Button = %PrimaryButton
@onready var _view: BoardView = %BoardView


func _ready() -> void:
	_apply_style()
	_button.pressed.connect(_on_primary_pressed)
	_view.digit_placed.connect(_on_digit_placed)
	_view.note_toggled.connect(_on_note_toggled)


## Loads the lesson for [param technique_id] from [member lessons_dir] and shows
## its first explanation card. Returns false (and pushes an error) when the file
## is missing or malformed. Call after the screen is in the scene tree.
func start_lesson(technique_id: String) -> bool:
	var lesson: Dictionary = _load_lesson(technique_id)
	if lesson.is_empty():
		return false
	_lesson = lesson
	_answer = GuidedStep.from_dict(lesson["answer"])
	_board = BoardState.from_string(lesson["board"])
	if lesson.has("candidates"):
		var marks: Array = lesson["candidates"]
		for cell: int in BoardState.CELLS:
			var mask: int = 0
			for ch: String in (marks[cell] as String):
				mask |= 1 << (ch.to_int() - 1)
			_board.candidates[cell] = mask
	_view.set_board(_board)
	_view.set_pencil_mode(false)
	_title.text = tr(lesson["title"])
	_card = 0
	_enter_phase(_Phase.EXPLAIN)
	return true


func _load_lesson(technique_id: String) -> Dictionary:
	var path: String = lessons_dir.path_join(technique_id + ".json")
	var file: FileAccess = FileAccess.open(path, FileAccess.READ)
	if file == null:
		push_error("Lesson file not found: " + path)
		return {}
	var parsed: Variant = JSON.parse_string(file.get_as_text())
	if not (parsed is Dictionary):
		push_error("Lesson file is not a JSON object: " + path)
		return {}
	var lesson: Dictionary = parsed
	for key: String in REQUIRED_KEYS:
		if not lesson.has(key):
			push_error("Lesson file %s lacks the key '%s'" % [path, key])
			return {}
	if lesson["technique"] != technique_id or (lesson["explain"] as Array).is_empty() \
			or BoardState.from_string(lesson["board"]) == null:
		push_error("Lesson file has a bad technique, explain or board: " + path)
		return {}
	return lesson


func _enter_phase(phase: _Phase) -> void:
	_phase = phase
	match phase:
		_Phase.EXPLAIN:
			_view.clear_highlights()
			_show_text((_lesson["explain"] as Array)[_card], body_color)
			_set_button(next_label, true)
		_Phase.PATTERN:
			_view.show_candidates_from(_board)
			var pattern: Dictionary = _lesson["pattern"]
			var cells: Array[int] = []
			cells.assign((pattern["cells"] as Array).map(func(c: Variant) -> int: return int(c)))
			var marks: Array[Dictionary] = []
			for entry: Dictionary in pattern["candidates"]:
				marks.append({"cell": int(entry["cell"]), "digit": int(entry["digit"])})
			_view.highlight_cells(cells)
			_view.highlight_candidates(marks)
			_show_text(_lesson["pattern_caption"], body_color)
			_set_button(next_label, true)
		_Phase.PROMPT:
			# Elimination lessons need Pencil on. Placement lessons leave the
			# player's own Pencil setting alone instead of silently resetting it.
			if _answer.type == GuidedStep.TYPE_ELIMINATE:
				_view.set_pencil_mode(true)
			_show_text(_lesson["prompt"], body_color)
			_set_button(finish_label, false)
		_Phase.DONE:
			_show_text(_lesson["success"], success_color)
			_set_button(finish_label, true)
	# Keep Enter / Space working: the primary button takes keyboard focus whenever it can be pressed.
	if not _button.disabled:
		_button.grab_focus()


func _on_primary_pressed() -> void:
	match _phase:
		_Phase.EXPLAIN:
			if _card < (_lesson["explain"] as Array).size() - 1:
				_card += 1
				_enter_phase(_Phase.EXPLAIN)
			else:
				_enter_phase(_Phase.PATTERN)
		_Phase.PATTERN:
			_enter_phase(_Phase.PROMPT)
		_Phase.DONE:
			lesson_completed.emit(_lesson["technique"])


func _on_digit_placed(cell: int, digit: int) -> void:
	if _phase != _Phase.PROMPT:
		return
	var verdict: GuidedStep.Verdict = _answer.judge_placement(cell, digit)
	if verdict == GuidedStep.Verdict.CORRECT:
		_enter_phase(_Phase.DONE)
		return
	# Undo: tapping the same digit again clears the player's own entry.
	_view.enter_digit(digit)
	_reject(verdict)


func _on_note_toggled(cell: int, digit: int) -> void:
	if _phase != _Phase.PROMPT:
		return
	if _answer.type != GuidedStep.TYPE_ELIMINATE:
		# Placement lesson with Pencil on: the tap changed a note, not a digit.
		# Say so, otherwise nothing visible happens (the highlight hides the note).
		_show_text(pencil_note_message, body_color)
		return
	# The answer note is always lit before the move, so toggling it erases it;
	# toggling any other note is wrong whether it lights or erases it.
	var verdict: GuidedStep.Verdict = _answer.judge_elimination(cell, digit)
	if verdict == GuidedStep.Verdict.CORRECT:
		_enter_phase(_Phase.DONE)
		return
	_view.set_notes(cell, _view.notes[cell] ^ (1 << (digit - 1)))
	_reject(verdict)


func _reject(verdict: GuidedStep.Verdict) -> void:
	var key: String = "wrong_generic"
	if verdict == GuidedStep.Verdict.WRONG_CELL:
		key = "wrong_cell"
	elif verdict == GuidedStep.Verdict.WRONG_DIGIT:
		key = "wrong_digit"
	_show_text(_lesson[key], error_color)
	if _answer.type == GuidedStep.TYPE_ELIMINATE:
		_view.set_pencil_mode(true)


func _show_text(text: String, color: Color) -> void:
	_body.text = tr(text)
	_body.add_theme_color_override(&"font_color", color)


func _set_button(label: String, enabled: bool) -> void:
	_button.text = tr(label)
	_button.disabled = not enabled
	# A disabled button must not keep (or take) a focus ring.
	_button.focus_mode = Control.FOCUS_ALL if enabled else Control.FOCUS_NONE
	if not enabled and _button.has_focus():
		_button.release_focus()


func _apply_style() -> void:
	var panel := _flat_box(panel_color, 0)
	panel.border_width_bottom = panel_edge_width
	panel.border_color = panel_edge_color
	_text_panel.add_theme_stylebox_override(&"panel", panel)
	for side: StringName in [&"margin_left", &"margin_top", &"margin_right", &"margin_bottom"]:
		_margin.add_theme_constant_override(side, panel_margin)
	_title.add_theme_font_size_override(&"font_size", title_font_size)
	_title.add_theme_color_override(&"font_color", title_color)
	_body.add_theme_font_size_override(&"font_size", body_font_size)
	_body.custom_minimum_size.y = body_min_height
	_button.custom_minimum_size.y = maxf(button_height, BoardView.MIN_TAP_SIZE)
	_button.add_theme_font_size_override(&"font_size", button_font_size)
	var normal := _flat_box(button_color, button_radius)
	var disabled := _flat_box(button_disabled_color, button_radius)
	for state: StringName in [&"normal", &"hover", &"pressed", &"hover_pressed"]:
		_button.add_theme_stylebox_override(state, normal)
	_button.add_theme_stylebox_override(&"disabled", disabled)
	var focus := _flat_box(focus_color, button_radius)
	focus.draw_center = false
	focus.set_border_width_all(4)
	focus.border_color = focus_color
	_button.add_theme_stylebox_override(&"focus", focus)
	for color_name: StringName in [&"font_color", &"font_hover_color", &"font_pressed_color", &"font_hover_pressed_color"]:
		_button.add_theme_color_override(color_name, button_text_color)
	_button.add_theme_color_override(&"font_disabled_color", button_disabled_text_color)


func _flat_box(color: Color, radius: int) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = color
	box.set_corner_radius_all(radius)
	return box
