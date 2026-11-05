class_name SolutionCounter
extends RefCounted
## Counts the solutions of a sudoku puzzle, stopping early at a limit.
##
## Pure logic, static, no state: safe to call from any single thread. Uniqueness
## checks pass [code]limit = 2[/code] so the search stops as soon as a second
## solution is found.
##
## Example:
## [codeblock]
## var n: int = SolutionCounter.count(givens)   # 0, 1 or 2 (2 means "2 or more")
## var is_unique: bool = n == 1
## [/codeblock]

const _ALL: int = 0x1FF


## Returns the number of solutions of [param puzzle] (81 characters, '.' or '0'
## for empty cells), counting at most [param limit]. Returns 0 for a malformed
## string or givens that conflict with each other.
static func count(puzzle: String, limit: int = 2) -> int:
	if puzzle.length() != 81 or limit < 1:
		return 0
	var values: PackedInt32Array = PackedInt32Array()
	values.resize(81)
	var used: PackedInt32Array = PackedInt32Array()  # rows 0-8, cols 9-17, boxes 18-26
	used.resize(27)
	for cell: int in 81:
		var ch: String = puzzle[cell]
		if ch == "." or ch == "0":
			continue
		if ch < "1" or ch > "9":
			return 0
		var bit: int = 1 << (ch.to_int() - 1)
		var units: Array[int] = _units_of(cell)
		if (used[units[0]] | used[units[1]] | used[units[2]]) & bit:
			return 0
		for u: int in units:
			used[u] |= bit
		values[cell] = ch.to_int()
	return _search(values, used, limit)


static func _units_of(cell: int) -> Array[int]:
	return [cell / 9, 9 + cell % 9, 18 + (cell / 27) * 3 + (cell % 9) / 3]


static func _search(values: PackedInt32Array, used: PackedInt32Array, limit: int) -> int:
	# Pick the empty cell with the fewest options (fail fast on dead ends).
	var best: int = -1
	var best_mask: int = 0
	var best_n: int = 10
	for cell: int in 81:
		if values[cell] != 0:
			continue
		var units: Array[int] = _units_of(cell)
		var free: int = _ALL & ~(used[units[0]] | used[units[1]] | used[units[2]])
		var n: int = _popcount(free)
		if n < best_n:
			best = cell
			best_mask = free
			best_n = n
			if n == 0:
				return 0
			if n == 1:
				break
	if best == -1:
		return 1
	var found: int = 0
	var units: Array[int] = _units_of(best)
	for d: int in 9:
		var bit: int = 1 << d
		if not (best_mask & bit):
			continue
		values[best] = d + 1
		for u: int in units:
			used[u] |= bit
		found += _search(values, used, limit - found)
		for u: int in units:
			used[u] &= ~bit
		values[best] = 0
		if found >= limit:
			return found
	return found


static func _popcount(mask: int) -> int:
	var n: int = 0
	while mask:
		mask &= mask - 1
		n += 1
	return n
