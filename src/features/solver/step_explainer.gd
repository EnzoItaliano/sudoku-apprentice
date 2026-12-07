class_name StepExplainer
extends RefCounted
## Builds the player-facing explanation of one solver step (story 026, Brief MVP
## feature 11).
##
## One translatable template per technique and step type, filled through
## [method Object.tr] with the cells (named "R3C5": row 3, column 5), the units, the
## digits and the reason. Every template is a literal string passed to tr(), so
## the translation coverage test (story 021) collects it. Pure logic: no Node.
##
## A step this class cannot explain gets an empty text: an unknown technique, or a
## step whose unit cannot be found on the board. A made-up unit is never printed.
##
## Example:
## [codeblock]
## var text: String = StepExplainer.new().explain(step, board_before_step)
## [/codeblock]


## Returns the explanation of [param step] (a [method TechniqueDetector.next_step]
## result) as found on [param board], the board BEFORE the step is applied. The first
## letter is upper case, because a translated unit phrase ("na linha 3") may open it.
func explain(step: Dictionary, board: BoardState) -> String:
	var text: String = _sentence(step, board)
	return text.left(1).to_upper() + text.substr(1)


func _sentence(step: Dictionary, board: BoardState) -> String:
	var cells: Array = step["cells"]
	var elims: Array = step["eliminations"]
	match str(step["technique"]):
		"naked_single":
			var p: Dictionary = step["placements"][0]
			return tr("%s has only one candidate left, %d, so it goes there.") \
					% [cell_name(p["cell"]), p["digit"]]
		"hidden_single":
			var p: Dictionary = step["placements"][0]
			var unit: int = _hidden_single_unit(board, p["cell"], p["digit"])
			if unit < 0:
				return ""
			return tr("In %s, %d fits in only one cell, %s, so it goes there.") \
					% [unit_name(unit, &"in"), p["digit"], cell_name(p["cell"])]
		"naked_pair":
			var unit: int = _unit_with(cells, _elim_cells(elims))
			if unit < 0:
				return ""
			return tr("%s can only hold %s, so in %s those two digits belong to these two cells. Remove them from the other cells: %s.") \
					% [_cells_text(cells), _digits_text(_union(board, cells)), unit_name(unit, &"in"), _elims_text(elims)]
		"naked_triple":
			var unit: int = _unit_with(cells, _elim_cells(elims))
			if unit < 0:
				return ""
			return tr("%s together can only hold %s, so in %s those three digits belong to these three cells. Remove them from the other cells: %s.") \
					% [_cells_text(cells), _digits_text(_union(board, cells)), unit_name(unit, &"in"), _elims_text(elims)]
		"hidden_pair":
			var keep: int = _union(board, cells) & ~_elim_mask(elims)
			var unit: int = _hidden_subset_unit(board, cells, keep)
			if unit < 0:
				return ""
			return tr("In %s, %s can only go in %s, so those two cells hold no other digit. Remove: %s.") \
					% [unit_name(unit, &"in"), _digits_text(keep), _cells_text(cells), _elims_text(elims)]
		"pointing_pair":
			var digit: int = elims[0]["digit"]
			var target: int = _unit_with(cells, _elim_cells(elims))
			var source: int = -1
			for ui: int in _common_units(cells):
				if ui != target:
					source = ui
			if source < 0 or target < 0:
				return ""
			return tr("In %s, %d can only go in %s, all inside %s. So %d cannot be anywhere else in %s: remove it from %s.") \
					% [unit_name(source, &"in"), digit, _cells_text(cells), unit_name(target, &"of"), digit, unit_name(target, &"of"), _cells_text(_elim_cells(elims))]
		"x_wing":
			var lines: Array[Array] = _fish_lines(cells, elims)
			return tr("In %s, %d can only go in %s, which lie in just %s. Those cells must hold %d for both lines, so remove it from the other cells of %s: %s.") \
					% [_units_text(lines[0], &"in"), elims[0]["digit"], _cells_text(cells), _units_text(lines[1], &"in"),
					elims[0]["digit"], _units_text(lines[1], &"of"), _cells_text(_elim_cells(elims))]
		"swordfish":
			var lines: Array[Array] = _fish_lines(cells, elims)
			return tr("In %s, %d can only go in %s, which lie in just %s. Those cells must hold %d for all three lines, so remove it from the other cells of %s: %s.") \
					% [_units_text(lines[0], &"in"), elims[0]["digit"], _cells_text(cells), _units_text(lines[1], &"in"),
					elims[0]["digit"], _units_text(lines[1], &"of"), _cells_text(_elim_cells(elims))]
		"xy_wing":
			var pivot: int = cells[0]
			var a: int = cells[1]
			var c: int = cells[2]
			return tr("The pivot %s holds %s. Its wings %s (%s) and %s (%s) each share one digit with it and both hold %d. Whatever the pivot is, one wing must be %d, so the cells that see both wings cannot hold it: %s.") \
					% [cell_name(pivot), _digits_text(board.candidates[pivot]), cell_name(a), _digits_text(board.candidates[a]),
					cell_name(c), _digits_text(board.candidates[c]), elims[0]["digit"], elims[0]["digit"], _cells_text(_elim_cells(elims))]
		"simple_chains":
			var digit: int = elims[0]["digit"]
			if cells.has(int(elims[0]["cell"])):
				return tr("Link the cells where %d has only two places in a row, column or box: %s. Colour them in two alternating colours. Two cells of the same colour see each other, so that colour cannot be %d: remove it from %s.") \
						% [digit, _cells_text(cells), digit, _cells_text(_elim_cells(elims))]
			return tr("Link the cells where %d has only two places in a row, column or box: %s. Colour them in two alternating colours; one colour holds %d. Cells that see both colours cannot hold %d: remove it from %s.") \
					% [digit, _cells_text(cells), digit, digit, _cells_text(_elim_cells(elims))]
	return ""


## The text of a cell filled by search when the techniques ran out.
func trial_text() -> String:
	return tr("Found by trial, no explanation.")


## Names [param cell] (0..80) as players read it, e.g. "R3C5" for row 3, column 5.
func cell_name(cell: int) -> String:
	return tr("R%dC%d") % [cell / 9 + 1, cell % 9 + 1]


## Names unit [param index] of [member BoardState.UNITS]: rows 0..8, columns
## 9..17, boxes 18..26 (boxes numbered 1..9 left to right, top to bottom).
## [param context] picks the translated form for the phrase around it: [code]&"in"[/code]
## (pt_BR "na linha 3"), [code]&"of"[/code] ("da linha 3") or empty ("linha 3").
## English is the same for all three.
func unit_name(index: int, context: StringName = &"") -> String:
	if index < 9:
		return tr("row %d", context) % (index + 1)
	if index < 18:
		return tr("column %d", context) % (index - 8)
	return tr("box %d", context) % (index - 17)


func _cells_text(cells: Array) -> String:
	var names: PackedStringArray = []
	for cell: int in cells:
		names.append(cell_name(cell))
	return ", ".join(names)


func _units_text(units: Array, context: StringName) -> String:
	var names: PackedStringArray = []
	for unit: int in units:
		names.append(unit_name(unit, context))
	return ", ".join(names)


func _digits_text(mask: int) -> String:
	var digits: PackedStringArray = []
	for d: int in range(1, 10):
		if mask & (1 << (d - 1)):
			digits.append(str(d))
	return ", ".join(digits)


# Eliminations grouped by cell, in first-seen order: "R1C2 (3, 5), R1C7 (3)".
func _elims_text(elims: Array) -> String:
	var parts: PackedStringArray = []
	for cell: int in _elim_cells(elims):
		var mask: int = 0
		for e: Dictionary in elims:
			if int(e["cell"]) == cell:
				mask |= 1 << (int(e["digit"]) - 1)
		parts.append("%s (%s)" % [cell_name(cell), _digits_text(mask)])
	return ", ".join(parts)


func _elim_cells(elims: Array) -> Array[int]:
	var out: Array[int] = []
	for e: Dictionary in elims:
		if not out.has(int(e["cell"])):
			out.append(int(e["cell"]))
	return out


func _elim_mask(elims: Array) -> int:
	var mask: int = 0
	for e: Dictionary in elims:
		mask |= 1 << (int(e["digit"]) - 1)
	return mask


func _union(board: BoardState, cells: Array) -> int:
	var mask: int = 0
	for cell: int in cells:
		mask |= board.candidates[cell]
	return mask


# Indices of the units holding every cell of [param cells].
func _common_units(cells: Array) -> Array[int]:
	var out: Array[int] = []
	for ui: int in BoardState.UNITS.size():
		var unit: PackedInt32Array = BoardState.UNITS[ui]
		if cells.all(func(cell: int) -> bool: return unit.has(cell)):
			out.append(ui)
	return out


# The first unit holding every pattern cell and every cell in [param others].
func _unit_with(cells: Array, others: Array[int]) -> int:
	for ui: int in _common_units(cells + others):
		return ui
	return -1


# The first unit (detector order) where [param digit] fits only in [param cell].
func _hidden_single_unit(board: BoardState, cell: int, digit: int) -> int:
	for ui: int in _common_units([cell]):
		var n: int = 0
		for other: int in BoardState.UNITS[ui]:
			if board.values[other] == 0 and board.has_candidate(other, digit):
				n += 1
		if n == 1:
			return ui
	return -1


# The first common unit where every digit of [param keep] fits only in [param cells].
func _hidden_subset_unit(board: BoardState, cells: Array, keep: int) -> int:
	for ui: int in _common_units(cells):
		var outside: int = 0
		for other: int in BoardState.UNITS[ui]:
			if not cells.has(other) and board.values[other] == 0:
				outside |= board.candidates[other]
		if outside & keep == 0:
			return ui
	return -1


# [base lines, cover lines] of a fish: the eliminations lie in the cover lines.
func _fish_lines(cells: Array, elims: Array) -> Array[Array]:
	var rows: Array[int] = []
	var cols: Array[int] = []
	for cell: int in cells:
		if not rows.has(cell / 9):
			rows.append(cell / 9)
		if not cols.has(9 + cell % 9):
			cols.append(9 + cell % 9)
	rows.sort()
	cols.sort()
	var by_row: bool = cols.has(9 + int(elims[0]["cell"]) % 9) and not rows.has(int(elims[0]["cell"]) / 9)
	if by_row:
		return [rows, cols]
	return [cols, rows]
