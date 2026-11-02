class_name TechniqueDetector
extends RefCounted
## Finds the next logical sudoku step using a data-driven technique ladder.
##
## The ladder (ids, display names, levels) is loaded from a JSON file, default
## [constant DEFAULT_TECHNIQUES_PATH]. Lower level = easier; steps are always
## searched lowest level first. Pure data/logic: no Node, scene or autoload.
##
## A step is a Dictionary:
## [codeblock]
## {
##   "stuck": false,
##   "technique": "x_wing",        # id from techniques.json
##   "level": 7,
##   "cells": [int],               # cells forming the pattern
##   "placements": [{"cell": int, "digit": int}],
##   "eliminations": [{"cell": int, "digit": int}],
## }
## [/codeblock]
## When nothing applies, [code]{"stuck": true}[/code] is returned.
##
## Technique notes:
## - "pointing_pair" covers both pointing pairs/triples (box -> line) and
##   box-line reduction (line -> box) under one id.
## - "simple_chains" is single-digit simple coloring (color wrap and color trap).
##
## Example:
## [codeblock]
## var detector := TechniqueDetector.from_file()
## var board := BoardState.from_string(puzzle)
## var step: Dictionary = detector.next_step(board, 10)
## if not step["stuck"]:
##     detector.apply_step(board, step)
## var result: Dictionary = detector.solve_with(board, 3)
## [/codeblock]

const DEFAULT_TECHNIQUES_PATH: String = "res://src/data/techniques.json"
const KNOWN_IDS: PackedStringArray = [
	"naked_single", "hidden_single", "naked_pair", "hidden_pair", "pointing_pair",
	"naked_triple", "x_wing", "xy_wing", "swordfish", "simple_chains",
]

## Ladder entries ({id, name, level}), sorted by level ascending.
var techniques: Array[Dictionary] = []


## Creates a detector from an already-parsed ladder (array of {id, name, level}).
func _init(ladder: Array[Dictionary] = []) -> void:
	techniques = ladder.duplicate()
	techniques.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return int(a["level"]) < int(b["level"]))


## Loads the ladder from a JSON file. Returns null if the file is missing,
## malformed, or names a technique this detector does not implement.
static func from_file(path: String = DEFAULT_TECHNIQUES_PATH) -> TechniqueDetector:
	var file: FileAccess = FileAccess.open(path, FileAccess.READ)
	if file == null:
		return null
	var parsed: Variant = JSON.parse_string(file.get_as_text())
	if not (parsed is Dictionary) or not (parsed as Dictionary).get("techniques") is Array:
		return null
	var ladder: Array[Dictionary] = []
	for entry: Variant in (parsed as Dictionary)["techniques"]:
		if not (entry is Dictionary):
			return null
		var d: Dictionary = entry
		if not (d.get("id") is String) or not (d.get("level") is float or d.get("level") is int):
			return null
		if not KNOWN_IDS.has(d["id"] as String):
			return null
		ladder.append(d)
	return TechniqueDetector.new(ladder)


## Returns the easiest applicable step with level <= [param max_level], or
## [code]{"stuck": true}[/code].
func next_step(board: BoardState, max_level: int) -> Dictionary:
	for t: Dictionary in techniques:
		var level: int = int(t["level"])
		if level > max_level:
			break
		var step: Dictionary = _find(t["id"] as String, board)
		if not step.is_empty():
			step["stuck"] = false
			step["technique"] = t["id"]
			step["level"] = level
			return step
	return {"stuck": true}


## Applies a step returned by [method next_step] to [param board].
func apply_step(board: BoardState, step: Dictionary) -> void:
	for p: Dictionary in step["placements"]:
		board.place(p["cell"], p["digit"])
	for e: Dictionary in step["eliminations"]:
		board.eliminate(e["cell"], e["digit"])


## Solves a copy of [param board] using only techniques up to [param max_level].
## Returns {"solved": bool, "hardest_level": int (0 if no step was needed),
## "hardest_technique": String, "steps": int}. The input board is not modified.
func solve_with(board: BoardState, max_level: int) -> Dictionary:
	var work: BoardState = board.copy()
	var hardest_level: int = 0
	var hardest: String = ""
	var count: int = 0
	while not work.is_solved():
		var step: Dictionary = next_step(work, max_level)
		if step["stuck"]:
			break
		if int(step["level"]) > hardest_level:
			hardest_level = step["level"]
			hardest = step["technique"]
		apply_step(work, step)
		count += 1
	return {"solved": work.is_solved(), "hardest_level": hardest_level,
			"hardest_technique": hardest, "steps": count}


func _find(id: String, b: BoardState) -> Dictionary:
	match id:
		"naked_single": return _naked_single(b)
		"hidden_single": return _hidden_single(b)
		"naked_pair": return _naked_subset(b, 2)
		"hidden_pair": return _hidden_subset(b, 2)
		"pointing_pair": return _intersection(b)
		"naked_triple": return _naked_subset(b, 3)
		"x_wing": return _fish(b, 2)
		"xy_wing": return _xy_wing(b)
		"swordfish": return _fish(b, 3)
		"simple_chains": return _simple_coloring(b)
	return {}


# ---- helpers ----

static func _popcount(mask: int) -> int:
	var n: int = 0
	while mask:
		mask &= mask - 1
		n += 1
	return n


static func _digit_of(mask: int) -> int:
	return int(log(mask) / log(2.0) + 0.5) + 1


static func _sees(a: int, c: int) -> bool:
	if a == c:
		return false
	return a / 9 == c / 9 or a % 9 == c % 9 or (a / 27 == c / 27 and (a % 9) / 3 == (c % 9) / 3)


static func _result(cells: Array[int], placements: Array[Dictionary], eliminations: Array[Dictionary]) -> Dictionary:
	return {"cells": cells, "placements": placements, "eliminations": eliminations}


static func _elim_result(cells: Array[int], eliminations: Array[Dictionary]) -> Dictionary:
	if eliminations.is_empty():
		return {}
	return _result(cells, [] as Array[Dictionary], eliminations)


# ---- singles ----

func _naked_single(b: BoardState) -> Dictionary:
	for cell: int in BoardState.CELLS:
		if b.values[cell] == 0 and _popcount(b.candidates[cell]) == 1:
			var p: Array[Dictionary] = [{"cell": cell, "digit": _digit_of(b.candidates[cell])}]
			return _result([cell] as Array[int], p, [] as Array[Dictionary])
	return {}


func _hidden_single(b: BoardState) -> Dictionary:
	for unit: PackedInt32Array in BoardState.UNITS:
		for digit: int in range(1, 10):
			var found: int = -1
			var n: int = 0
			for cell: int in unit:
				if b.values[cell] == 0 and b.has_candidate(cell, digit):
					found = cell
					n += 1
			if n == 1:
				var p: Array[Dictionary] = [{"cell": found, "digit": digit}]
				return _result([found] as Array[int], p, [] as Array[Dictionary])
	return {}


# ---- subsets ----

func _naked_subset(b: BoardState, n: int) -> Dictionary:
	for unit: PackedInt32Array in BoardState.UNITS:
		for sel: int in range(1, 512):
			if _popcount(sel) != n:
				continue
			var union: int = 0
			var ok: bool = true
			var cells: Array[int] = []
			for i: int in 9:
				if not (sel & (1 << i)):
					continue
				var cell: int = unit[i]
				var pc: int = _popcount(b.candidates[cell])
				if b.values[cell] != 0 or pc < 2 or pc > n:
					ok = false
					break
				union |= b.candidates[cell]
				cells.append(cell)
			if not ok or _popcount(union) != n:
				continue
			var elims: Array[Dictionary] = []
			for cell: int in unit:
				if cells.has(cell) or b.values[cell] != 0:
					continue
				for digit: int in range(1, 10):
					if (union & (1 << (digit - 1))) and b.has_candidate(cell, digit):
						elims.append({"cell": cell, "digit": digit})
			var r: Dictionary = _elim_result(cells, elims)
			if not r.is_empty():
				return r
	return {}


func _hidden_subset(b: BoardState, n: int) -> Dictionary:
	for unit: PackedInt32Array in BoardState.UNITS:
		# Per digit: mask of unit positions holding it.
		var pos: Array[int] = []
		for digit: int in range(1, 10):
			var m: int = 0
			for i: int in 9:
				if b.values[unit[i]] == 0 and b.has_candidate(unit[i], digit):
					m |= 1 << i
			pos.append(m)
		for sel: int in range(1, 512):
			if _popcount(sel) != n:
				continue
			var union: int = 0
			var ok: bool = true
			for d: int in 9:
				if not (sel & (1 << d)):
					continue
				var pc: int = _popcount(pos[d])
				if pc < 2 or pc > n:
					ok = false
					break
				union |= pos[d]
			if not ok or _popcount(union) != n:
				continue
			var cells: Array[int] = []
			var elims: Array[Dictionary] = []
			for i: int in 9:
				if not (union & (1 << i)):
					continue
				cells.append(unit[i])
				for digit: int in range(1, 10):
					if not (sel & (1 << (digit - 1))) and b.has_candidate(unit[i], digit):
						elims.append({"cell": unit[i], "digit": digit})
			var r: Dictionary = _elim_result(cells, elims)
			if not r.is_empty():
				return r
	return {}


# ---- intersections ----

func _intersection(b: BoardState) -> Dictionary:
	# Boxes are units 18..26, rows 0..8, columns 9..17.
	for box_i: int in range(18, 27):
		for digit: int in range(1, 10):
			var res: Dictionary = _confine(b, BoardState.UNITS[box_i], digit, 0, 9)
			if res.is_empty():
				res = _confine(b, BoardState.UNITS[box_i], digit, 9, 18)
			if not res.is_empty():
				return res
	for line_i: int in 18:
		for digit: int in range(1, 10):
			var res: Dictionary = _confine(b, BoardState.UNITS[line_i], digit, 18, 27)
			if not res.is_empty():
				return res
	return {}


## If every candidate of [param digit] in [param src] lies inside a single
## unit from UNITS[lo..hi), eliminate it from the rest of that unit.
func _confine(b: BoardState, src: PackedInt32Array, digit: int, lo: int, hi: int) -> Dictionary:
	var cells: Array[int] = []
	for cell: int in src:
		if b.values[cell] == 0 and b.has_candidate(cell, digit):
			cells.append(cell)
	if cells.size() < 2:
		return {}
	for ui: int in range(lo, hi):
		var target: PackedInt32Array = BoardState.UNITS[ui]
		var all_in: bool = true
		for cell: int in cells:
			if not target.has(cell):
				all_in = false
				break
		if not all_in or target == src:
			continue
		var elims: Array[Dictionary] = []
		for cell: int in target:
			if not src.has(cell) and b.values[cell] == 0 and b.has_candidate(cell, digit):
				elims.append({"cell": cell, "digit": digit})
		var r: Dictionary = _elim_result(cells, elims)
		if not r.is_empty():
			return r
	return {}


# ---- fish ----

func _fish(b: BoardState, n: int) -> Dictionary:
	for digit: int in range(1, 10):
		for by_row: bool in [true, false]:
			var pos: Array[int] = []
			for i: int in 9:
				var m: int = 0
				for j: int in 9:
					var cell: int = i * 9 + j if by_row else j * 9 + i
					if b.values[cell] == 0 and b.has_candidate(cell, digit):
						m |= 1 << j
				pos.append(m)
			for sel: int in range(1, 512):
				if _popcount(sel) != n:
					continue
				var union: int = 0
				var ok: bool = true
				for i: int in 9:
					if (sel & (1 << i)):
						var pc: int = _popcount(pos[i])
						if pc < 2 or pc > n:
							ok = false
							break
						union |= pos[i]
				if not ok or _popcount(union) != n:
					continue
				var cells: Array[int] = []
				var elims: Array[Dictionary] = []
				for i: int in 9:
					for j: int in 9:
						if not (union & (1 << j)):
							continue
						var cell: int = i * 9 + j if by_row else j * 9 + i
						if sel & (1 << i):
							if b.has_candidate(cell, digit):
								cells.append(cell)
						elif b.values[cell] == 0 and b.has_candidate(cell, digit):
							elims.append({"cell": cell, "digit": digit})
				var r: Dictionary = _elim_result(cells, elims)
				if not r.is_empty():
					return r
	return {}


# ---- XY-Wing ----

func _xy_wing(b: BoardState) -> Dictionary:
	for pivot: int in BoardState.CELLS:
		var pm: int = b.candidates[pivot]
		if b.values[pivot] != 0 or _popcount(pm) != 2:
			continue
		for a: int in BoardState.PEERS[pivot]:
			var am: int = b.candidates[a]
			if b.values[a] != 0 or _popcount(am) != 2 or _popcount(am & pm) != 1:
				continue
			var x: int = am & pm
			var z: int = am & ~pm
			var want: int = (pm & ~x) | z
			for c: int in BoardState.PEERS[pivot]:
				if c == a or b.values[c] != 0 or b.candidates[c] != want:
					continue
				var zd: int = _digit_of(z)
				var elims: Array[Dictionary] = []
				for cell: int in BoardState.CELLS:
					if cell != pivot and _sees(cell, a) and _sees(cell, c) \
							and b.values[cell] == 0 and b.has_candidate(cell, zd):
						elims.append({"cell": cell, "digit": zd})
				var r: Dictionary = _elim_result([pivot, a, c] as Array[int], elims)
				if not r.is_empty():
					return r
	return {}


# ---- Simple chains (single-digit coloring) ----

func _simple_coloring(b: BoardState) -> Dictionary:
	for digit: int in range(1, 10):
		var adj: Dictionary = {}
		for unit: PackedInt32Array in BoardState.UNITS:
			var holders: Array[int] = []
			for cell: int in unit:
				if b.values[cell] == 0 and b.has_candidate(cell, digit):
					holders.append(cell)
			if holders.size() == 2:
				for k: int in 2:
					if not adj.has(holders[k]):
						adj[holders[k]] = [] as Array[int]
					(adj[holders[k]] as Array[int]).append(holders[1 - k])
		var color: Dictionary = {}
		var starts: Array = adj.keys()
		starts.sort()
		for start: int in starts:
			if color.has(start):
				continue
			var groups: Array[Array] = [[], []]
			color[start] = 0
			var queue: Array[int] = [start]
			while not queue.is_empty():
				var cur: int = queue.pop_front()
				groups[color[cur]].append(cur)
				for nb: int in adj[cur]:
					if not color.has(nb):
						color[nb] = 1 - int(color[cur])
						queue.append(nb)
			# Color wrap: two same-colored cells see each other -> that color is false.
			for k: int in 2:
				var g: Array = groups[k]
				var wrapped: bool = false
				for i: int in g.size():
					for j: int in range(i + 1, g.size()):
						if _sees(g[i], g[j]):
							wrapped = true
				if wrapped:
					var elims: Array[Dictionary] = []
					var involved: Array[int] = []
					for cell: int in g:
						elims.append({"cell": cell, "digit": digit})
					for cell: int in groups[0] + groups[1]:
						involved.append(cell)
					return _result(involved, [] as Array[Dictionary], elims)
			# Color trap: outside cell sees both colors -> digit cannot be there.
			var elims2: Array[Dictionary] = []
			for cell: int in BoardState.CELLS:
				if groups[0].has(cell) or groups[1].has(cell):
					continue
				if b.values[cell] != 0 or not b.has_candidate(cell, digit):
					continue
				var sees0: bool = false
				var sees1: bool = false
				for o: int in groups[0]:
					sees0 = sees0 or _sees(cell, o)
				for o: int in groups[1]:
					sees1 = sees1 or _sees(cell, o)
				if sees0 and sees1:
					elims2.append({"cell": cell, "digit": digit})
			if not elims2.is_empty():
				var involved2: Array[int] = []
				for cell: int in groups[0] + groups[1]:
					involved2.append(cell)
				return _result(involved2, [] as Array[Dictionary], elims2)
	return {}
