class_name BoardState
extends RefCounted
## Plain-data 9x9 sudoku board with per-cell candidate bitmasks.
##
## Cells are indexed 0..80 (row-major). Digit d (1..9) is bit (d - 1) of a
## candidate mask. A placed cell has value > 0 and an empty candidate mask.
##
## Example:
## [codeblock]
## var board := BoardState.from_string("53..7....6..195....98....6.8...6...34..8.3..17...2...6.6....28....419..5....8..79")
## board.place(2, 4)
## [/codeblock]

const SIZE: int = 9
const CELLS: int = 81
const ALL_CANDIDATES: int = 0x1FF

## 27 units (9 rows, 9 columns, 9 boxes), each a list of 9 cell indices.
static var UNITS: Array[PackedInt32Array] = _build_units()
## For each cell, the 20 cells sharing a row, column or box with it.
static var PEERS: Array[PackedInt32Array] = _build_peers()

## Placed digit per cell, 0 when empty.
var values: PackedInt32Array = PackedInt32Array()
## Candidate bitmask per cell; 0 for placed cells.
var candidates: PackedInt32Array = PackedInt32Array()
## True for cells that were given in the original puzzle.
var givens: PackedByteArray = PackedByteArray()


func _init() -> void:
	values.resize(CELLS)
	candidates.resize(CELLS)
	givens.resize(CELLS)
	for i: int in CELLS:
		candidates[i] = ALL_CANDIDATES


## Parses an 81-character string ('.' or '0' = empty) and computes candidates
## from the givens. Returns null if the string is malformed or the givens
## conflict.
static func from_string(text: String) -> BoardState:
	if text.length() != CELLS:
		return null
	var board := BoardState.new()
	for i: int in CELLS:
		var ch: String = text[i]
		if ch == "." or ch == "0":
			continue
		if ch < "1" or ch > "9":
			return null
		var digit: int = ch.to_int()
		if not (board.candidates[i] & (1 << (digit - 1))):
			return null
		board.place(i, digit)
		board.givens[i] = 1
	return board


## Returns the board as an 81-character string ('.' for empty cells).
func to_string_81() -> String:
	var out: String = ""
	for i: int in CELLS:
		out += str(values[i]) if values[i] > 0 else "."
	return out


## Places [param digit] in [param cell], clears the cell's candidates and
## removes the digit from every peer's candidates.
func place(cell: int, digit: int) -> void:
	values[cell] = digit
	candidates[cell] = 0
	var bit: int = 1 << (digit - 1)
	for peer: int in PEERS[cell]:
		candidates[peer] &= ~bit


## Removes [param digit] from the candidates of [param cell].
## Returns true if the candidate was present.
func eliminate(cell: int, digit: int) -> bool:
	var bit: int = 1 << (digit - 1)
	if not (candidates[cell] & bit):
		return false
	candidates[cell] &= ~bit
	return true


## True when [param cell] still lists [param digit] as a candidate.
func has_candidate(cell: int, digit: int) -> bool:
	return (candidates[cell] & (1 << (digit - 1))) != 0


## Returns an independent copy.
func copy() -> BoardState:
	var other := BoardState.new()
	other.values = values.duplicate()
	other.candidates = candidates.duplicate()
	other.givens = givens.duplicate()
	return other


## True when every cell has a digit and no unit repeats a digit.
func is_solved() -> bool:
	return is_valid() and not values.has(0)


## True when no unit holds a duplicate digit and no empty cell has zero
## candidates.
func is_valid() -> bool:
	for i: int in CELLS:
		if values[i] == 0 and candidates[i] == 0:
			return false
	for unit: PackedInt32Array in UNITS:
		var seen: int = 0
		for cell: int in unit:
			var digit: int = values[cell]
			if digit == 0:
				continue
			var bit: int = 1 << (digit - 1)
			if seen & bit:
				return false
			seen |= bit
	return true


static func _build_units() -> Array[PackedInt32Array]:
	var units: Array[PackedInt32Array] = []
	for r: int in SIZE:
		var unit := PackedInt32Array()
		for c: int in SIZE:
			unit.append(r * SIZE + c)
		units.append(unit)
	for c: int in SIZE:
		var unit := PackedInt32Array()
		for r: int in SIZE:
			unit.append(r * SIZE + c)
		units.append(unit)
	for b: int in SIZE:
		var unit := PackedInt32Array()
		var r0: int = (b / 3) * 3
		var c0: int = (b % 3) * 3
		for r: int in 3:
			for c: int in 3:
				unit.append((r0 + r) * SIZE + c0 + c)
		units.append(unit)
	return units


static func _build_peers() -> Array[PackedInt32Array]:
	var peers: Array[PackedInt32Array] = []
	for cell: int in CELLS:
		var list := PackedInt32Array()
		for other: int in CELLS:
			if other == cell:
				continue
			var same_row: bool = cell / SIZE == other / SIZE
			var same_col: bool = cell % SIZE == other % SIZE
			var same_box: bool = (cell / 27 == other / 27) and ((cell % SIZE) / 3 == (other % SIZE) / 3)
			if same_row or same_col or same_box:
				list.append(other)
		peers.append(list)
	return peers
