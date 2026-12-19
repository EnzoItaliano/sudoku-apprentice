class_name LessonScreen
extends Control
## A short guided lesson for one sudoku technique: explanation, the pattern shown
## step by step, then a guided move on a [BoardView].
##
## Lessons are data: one JSON file per technique id inside [member lessons_dir].
## All fields are flat; text is passed through [method Object.tr] when shown.
## [codeblock]
## {
##   "technique": "naked_pair",          # id from techniques.json, same as the file name
##   "title": "Naked Pair",
##   "explain": ["card 1", "card 2"],    # one or two text cards
##   "steps": [{...}],                   # pattern steps in order, see [LessonScreen.View]
##   "turn_view": {...},                 # optional: marks during the guided move;
##                                       # absent = those of the last step
##   "prompt": "...",                    # asks for the guided move
##   "success": "...",                   # shown after a correct move
##   "wrong_cell": "...",                # right idea, wrong cell
##   "wrong_digit": "...",               # right cell, wrong digit or note
##   "wrong_generic": "...",             # any other wrong move
##   "board": "81 chars",                # digits, '.' = empty
##   "candidates": ["1259", "", ...],    # optional: 81 digit strings (the pencil marks);
##                                       # absent = the basic marks implied by "board"
##   "pattern": {"cells": [int], "candidates": [{"cell": int, "digit": int}]},  # tests only
##   "answer": {"type": "place"|"eliminate", "cell": int, "digit": int}
## }
## [/codeblock]
## Pencil marks are shown from the first card. While the cards and steps are shown the
## board takes no digits and draws no selection.
##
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
	"technique", "title", "explain", "steps", "prompt", "success",
	"wrong_cell", "wrong_digit", "wrong_generic", "board", "answer",
]

## Board look of each group style a lesson file names.
const GROUP_LOOKS: Dictionary = {"a": CellView.Group.A, "b": CellView.Group.B, "x": CellView.Group.X}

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
## Height of the line under the text panel, in pixels.
@export var panel_edge_width: int = 3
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

var _palette: UiPalette = UiPalette.current()
## Palette role of the body text's color.
var _body_role: StringName = &"text"
var _lesson: Dictionary = {}
var _board: BoardState
var _answer: GuidedStep
var _phase: _Phase = _Phase.EXPLAIN
var _card: int = 0
var _steps: Array[View] = []
var _turn_view: View
var _step: int = 0

@onready var _text_panel: PanelContainer = %TextPanel
@onready var _margin: MarginContainer = %Margin
@onready var _title: Label = %Title
@onready var _body: Label = %Body
@onready var _button: Button = %PrimaryButton
@onready var _view: BoardView = %BoardView


func _ready() -> void:
	_palette = UiPalette.current()
	_apply_style()
	UiPalette.watch(_on_palette_changed)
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
	_view.show_candidates_from(_board)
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
	if not _load_views(lesson):
		push_error("Lesson file has a bad step or turn_view: " + path)
		return {}
	return lesson


# Parses the steps and the turn view; keeps them only when all are well formed.
func _load_views(lesson: Dictionary) -> bool:
	if not (lesson["steps"] is Array) or (lesson["steps"] as Array).is_empty():
		return false
	var steps: Array[View] = []
	for data: Variant in lesson["steps"]:
		var step: View = View.from_dict(data)
		if step == null or step.text.is_empty():
			return false
		steps.append(step)
	var turn: View = steps.back()
	if lesson.has("turn_view"):
		turn = View.from_dict(lesson["turn_view"])
		if turn == null:
			return false
	_steps = steps
	_turn_view = turn
	return true


func _enter_phase(phase: _Phase) -> void:
	_phase = phase
	var illustrating: bool = phase == _Phase.EXPLAIN or phase == _Phase.PATTERN
	_view.input_locked = illustrating
	_view.show_selection = not illustrating
	match phase:
		_Phase.EXPLAIN:
			_view.clear_highlights()
			_show_text((_lesson["explain"] as Array)[_card], &"text")
			_set_button(next_label, true)
		_Phase.PATTERN:
			_show_view(_steps[_step])
			_show_text(_steps[_step].text, &"text")
			_set_button(next_label, true)
		_Phase.PROMPT:
			_show_view(_turn_view)
			# Elimination lessons need Pencil on. Placement lessons leave the
			# player's own Pencil setting alone instead of silently resetting it.
			if _answer.type == GuidedStep.TYPE_ELIMINATE:
				_view.set_pencil_mode(true)
			_show_text(_lesson["prompt"], &"text")
			_set_button(finish_label, false)
		_Phase.DONE:
			_show_text(_lesson["success"], &"success_text")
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
				_step = 0
				_enter_phase(_Phase.PATTERN)
		_Phase.PATTERN:
			if _step < _steps.size() - 1:
				_step += 1
				_enter_phase(_Phase.PATTERN)
			else:
				_enter_phase(_Phase.PROMPT)
		_Phase.DONE:
			lesson_completed.emit(_lesson["technique"])


# Draws one step's (or the turn's) marks on the board, replacing the earlier ones.
func _show_view(view: View) -> void:
	var groups: Array[Dictionary] = []
	for group: Dictionary in view.groups:
		var label: String = group["label"]
		groups.append({"cells": group["cells"], "group": GROUP_LOOKS[group["style"]],
				"letter": "" if label.is_empty() else tr(label)})
	_view.show_groups(groups)
	_view.outline_units(view.units)
	_view.highlight_candidates(view.candidates)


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
		_show_text(pencil_note_message, &"text")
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
	_show_text(_lesson[key], &"error_text")
	if _answer.type == GuidedStep.TYPE_ELIMINATE:
		_view.set_pencil_mode(true)


# Shows [param text] (translated here) in the color of the palette [param role].
func _show_text(text: String, role: StringName) -> void:
	_body_role = role
	_body.text = tr(text)
	_body.add_theme_color_override(&"font_color", _palette.get(role))


func _set_button(label: String, enabled: bool) -> void:
	_button.text = tr(label)
	_button.disabled = not enabled
	# A disabled button must not keep (or take) a focus ring.
	_button.focus_mode = Control.FOCUS_ALL if enabled else Control.FOCUS_NONE
	if not enabled and _button.has_focus():
		_button.release_focus()


# Re-colors the screen in place (story 044): the lesson step and the board stay.
func _on_palette_changed(palette: UiPalette) -> void:
	_palette = palette
	_apply_style()
	_body.add_theme_color_override(&"font_color", _palette.get(_body_role))


func _apply_style() -> void:
	# The page scrolls when a big text size leaves no room; a touch drag on the panel or the
	# board scrolls it too (a drag never enters a digit: see CellView.was_dragged).
	var page: ScrollContainer = %PageScroll
	page.scroll_deadzone = 12
	page.follow_focus = true
	(page.get_child(0).get_child(0) as Control).mouse_filter = Control.MOUSE_FILTER_PASS
	UiStyle.style_scrollbar(page.get_v_scroll_bar(), _palette.scrollbar_track,
			_palette.scrollbar_grabber, _palette.primary_pressed, 10)
	var panel := UiStyle.flat_box(_palette.surface, 0)
	panel.border_width_bottom = panel_edge_width
	panel.border_color = _palette.surface_edge
	_text_panel.add_theme_stylebox_override(&"panel", panel)
	for side: StringName in [&"margin_left", &"margin_top", &"margin_right", &"margin_bottom"]:
		_margin.add_theme_constant_override(side, panel_margin)
	_title.add_theme_font_size_override(&"font_size", title_font_size)
	_title.add_theme_color_override(&"font_color", _palette.title_text)
	_body.add_theme_font_size_override(&"font_size", body_font_size)
	_body.custom_minimum_size.y = body_min_height
	_button.custom_minimum_size.y = maxf(button_height, BoardView.MIN_TAP_SIZE)
	_button.add_theme_font_size_override(&"font_size", button_font_size)
	var normal := UiStyle.flat_box(_palette.primary, button_radius)
	var disabled := UiStyle.flat_box(_palette.disabled, button_radius)
	for state: StringName in [&"normal", &"hover", &"pressed", &"hover_pressed"]:
		_button.add_theme_stylebox_override(state, normal)
	_button.add_theme_stylebox_override(&"disabled", disabled)
	var focus := UiStyle.flat_box(_palette.focus, button_radius)
	focus.draw_center = false
	focus.set_border_width_all(4)
	focus.border_color = _palette.focus
	_button.add_theme_stylebox_override(&"focus", focus)
	for color_name: StringName in [&"font_color", &"font_hover_color", &"font_pressed_color", &"font_hover_pressed_color"]:
		_button.add_theme_color_override(color_name, _palette.on_primary)
	# A focused button would otherwise fall back to the theme's own focus text color.
	_button.add_theme_color_override(&"font_focus_color", _palette.on_primary)
	_button.add_theme_color_override(&"font_disabled_color", _palette.on_disabled)


## What the board shows during one step of a lesson: a caption, outlined units, groups
## of cells and highlighted pencil marks.
##
## Pure data. A lesson file stores one dictionary per entry of its [code]steps[/code]
## list, and optionally one as [code]turn_view[/code] (without text). Cells are 0..80,
## row-major. A unit id is R, C or B followed by 1..9: rows from the top, columns from
## the left, boxes in reading order.
## [codeblock]
## {
##   "text": "...",
##   "units": [{"unit": "C9", "style": "frame"}],                # or "dashed"
##   "groups": [{"style": "a", "label": "A", "cells": [53]}],    # "a", "b" or "x"; label optional
##   "candidates": [{"cell": 53, "digit": 1}],
##   "claims": [...]                                             # for the tests only
## }
## [/codeblock]
class View:
	extends RefCounted

	## Unit styles a lesson file may use.
	const UNIT_STYLES: PackedStringArray = ["frame", "dashed"]
	## Cell group styles a lesson file may use.
	const GROUP_STYLES: PackedStringArray = ["a", "b", "x"]

	## The step's caption (English translation key); empty for a turn view.
	var text: String = ""
	## Outlined units, each [code]{"cells": Array[int], "dashed": bool}[/code].
	var units: Array[Dictionary] = []
	## Cell groups, each [code]{"cells": Array[int], "style": String, "label": String}[/code];
	## the label is an English translation key, empty when the group shows no letter.
	var groups: Array[Dictionary] = []
	## Highlighted pencil marks, each [code]{"cell": int, "digit": int}[/code].
	var candidates: Array[Dictionary] = []


	## Builds a view from a lesson file's dictionary. Returns null when [param data] is not
	## a dictionary or holds a wrong type, unit id, style, cell or digit.
	static func from_dict(data: Variant) -> View:
		if not (data is Dictionary):
			return null
		var source: Dictionary = data
		var view := View.new()
		var caption: Variant = source.get("text", "")
		if not (caption is String):
			return null
		view.text = caption
		for key: String in ["units", "groups", "candidates"]:
			if not (source.get(key, []) is Array):
				return null
		for entry: Variant in source.get("units", []):
			if not (entry is Dictionary and entry.get("unit") is String and entry.get("style") is String
					and UNIT_STYLES.has(entry["style"])):
				return null
			var cells: Array[int] = unit_cells(entry["unit"])
			if cells.is_empty():
				return null
			view.units.append({"cells": cells, "dashed": entry["style"] == "dashed"})
		for entry: Variant in source.get("groups", []):
			if not (entry is Dictionary and entry.get("style") is String and GROUP_STYLES.has(entry["style"])
					and entry.get("label", "") is String and entry.get("cells") is Array
					and not (entry["cells"] as Array).is_empty()):
				return null
			var cells: Array[int] = []
			for value: Variant in entry["cells"]:
				if not _is_whole(value, 0, BoardState.CELLS - 1):
					return null
				cells.append(int(value))
			view.groups.append({"cells": cells, "style": entry["style"], "label": entry.get("label", "")})
		for entry: Variant in source.get("candidates", []):
			if not (entry is Dictionary and _is_whole(entry.get("cell"), 0, BoardState.CELLS - 1)
					and _is_whole(entry.get("digit"), 1, BoardState.SIZE)):
				return null
			view.candidates.append({"cell": int(entry["cell"]), "digit": int(entry["digit"])})
		return view


	## The nine cells of the unit [param id] ("R1".."R9", "C1".."C9", "B1".."B9") in
	## reading order, or an empty array for any other text.
	static func unit_cells(id: String) -> Array[int]:
		var cells: Array[int] = []
		if id.length() != 2 or id[1] < "1" or id[1] > "9" or not ["R", "C", "B"].has(id[0]):
			return cells
		var n: int = id[1].to_int() - 1
		for i: int in BoardState.SIZE:
			match id[0]:
				"R":
					cells.append(n * BoardState.SIZE + i)
				"C":
					cells.append(i * BoardState.SIZE + n)
				"B":
					cells.append(((n / 3) * 3 + i / 3) * BoardState.SIZE + (n % 3) * 3 + i % 3)
		return cells


	# JSON numbers arrive as floats; accept only whole ones inside the range.
	static func _is_whole(value: Variant, low: int, high: int) -> bool:
		if not (value is float or value is int):
			return false
		return value == floorf(value) and value >= low and value <= high
