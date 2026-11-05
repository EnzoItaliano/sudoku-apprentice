class_name Solver
extends RefCounted
## Offline solver: validates a typed or pasted puzzle and solves it step by step
## with the app's technique ladder, explaining every step (story 026, Brief MVP
## feature 11).
##
## Candidates always come from the givens (as in lessons); the player is never asked
## for them. Each step is the EASIEST technique that applies (the detector's order),
## so explanations stay as simple as possible. Pure logic: no Node, scene or autoload.
##
## [method solve] returns a result Dictionary:
## [codeblock]
## {
##   "status": Solver.Status,
##   "givens": String,          # 81 chars, '.' for empty ("" when MALFORMED)
##   "conflicts": Array[int],   # cells of clashing givens (CONFLICT only)
##   "steps": Array[Dictionary],# empty unless SOLVED or STUCK
##   "grid": String,            # board after the last step, '.' for empty
## }
## [/codeblock]
## A step is a [method TechniqueDetector.next_step] dictionary (technique, level,
## cells, placements, eliminations) plus [code]"name"[/code] (English technique name,
## shown through tr()), [code]"explanation"[/code] (already translated) and
## [code]"trial": false[/code].
##
## When the techniques run out, status is STUCK and the steps found so far are kept.
## The rest is filled only on request, by [method fill_rest], whose steps carry
## [code]"trial": true[/code] and the "found by trial, no explanation" text.
##
## Example:
## [codeblock]
## var solver := Solver.new(TechniqueDetector.from_file())
## var result: Dictionary = solver.solve(text)
## if result["status"] == Solver.Status.STUCK:
##     var rest: Array[Dictionary] = solver.fill_rest(result)
## [/codeblock]

## Outcome of [method solve].
enum Status {
	## The techniques solved the whole puzzle.
	SOLVED,
	## Valid and unique, but the techniques ran out; steps so far are kept.
	STUCK,
	## Not 81 characters of digits, '.' or '0'.
	MALFORMED,
	## Two givens repeat a digit in a row, column or box.
	CONFLICT,
	## The givens allow no solution.
	NO_SOLUTION,
	## The givens allow more than one solution.
	MULTIPLE_SOLUTIONS,
}

var _detector: TechniqueDetector
var _explainer := StepExplainer.new()
var _max_level: int = 0
var _names: Dictionary = {}


## Creates a solver that uses every technique of [param detector]'s ladder.
func _init(detector: TechniqueDetector) -> void:
	_detector = detector
	for t: Dictionary in detector.techniques:
		_max_level = maxi(_max_level, int(t["level"]))
		_names[t["id"]] = t.get("name", t["id"])


## Validates and solves [param puzzle] (81 characters, '.' or '0' for empty, as
## typed or pasted). Invalid puzzles get their status and no steps.
func solve(puzzle: String) -> Dictionary:
	var result: Dictionary = {"status": Status.MALFORMED, "givens": "", "conflicts": [] as Array[int],
			"steps": [] as Array[Dictionary], "grid": ""}
	if puzzle.length() != BoardState.CELLS:
		return result
	var givens: String = ""
	for ch: String in puzzle:
		if ch == "0" or ch == ".":
			givens += "."
		elif ch >= "1" and ch <= "9":
			givens += ch
		else:
			return result
	result["givens"] = givens
	result["grid"] = givens
	var conflicts: Array[int] = _conflicts(givens)
	if not conflicts.is_empty():
		result["status"] = Status.CONFLICT
		result["conflicts"] = conflicts
		return result
	match SolutionCounter.count(givens, 2):
		0:
			result["status"] = Status.NO_SOLUTION
			return result
		2:
			result["status"] = Status.MULTIPLE_SOLUTIONS
			return result
	var board: BoardState = BoardState.from_string(givens)
	var steps: Array[Dictionary] = []
	while not board.is_solved():
		var step: Dictionary = _detector.next_step(board, _max_level)
		if step["stuck"]:
			break
		step["name"] = _names[step["technique"]]
		step["explanation"] = _explainer.explain(step, board)
		step["trial"] = false
		_detector.apply_step(board, step)
		steps.append(step)
	result["steps"] = steps
	result["grid"] = board.to_string_81()
	result["status"] = Status.SOLVED if board.is_solved() else Status.STUCK
	return result


## For a STUCK [param result], returns one trial step per empty cell of its grid,
## in cell order, holding the unique solution's digit. Each is
## [code]{"stuck": false, "trial": true, "technique": "", "name": "", "level": 0,
## "cells": [cell], "placements": [{cell, digit}], "eliminations": [],
## "explanation": "Found by trial, no explanation."}[/code]. Found by search
## ([SolutionCounter]); [param result] is not modified. Empty for any other status.
func fill_rest(result: Dictionary) -> Array[Dictionary]:
	var steps: Array[Dictionary] = []
	if result["status"] != Status.STUCK:
		return steps
	var grid: String = result["grid"]
	for cell: int in BoardState.CELLS:
		if grid[cell] != ".":
			continue
		for digit: int in range(1, 10):
			var trial: String = grid.substr(0, cell) + str(digit) + grid.substr(cell + 1)
			if SolutionCounter.count(trial, 1) == 1:
				grid = trial
				steps.append({"stuck": false, "trial": true, "technique": "", "name": "", "level": 0,
						"cells": [cell] as Array[int],
						"placements": [{"cell": cell, "digit": digit}] as Array[Dictionary],
						"eliminations": [] as Array[Dictionary],
						"explanation": _explainer.trial_text()})
				break
	return steps


# Sorted cells whose given digit repeats in one of their units.
func _conflicts(givens: String) -> Array[int]:
	var out: Array[int] = []
	for unit: PackedInt32Array in BoardState.UNITS:
		for a: int in unit:
			for b: int in unit:
				if a != b and givens[a] != "." and givens[a] == givens[b] and not out.has(a):
					out.append(a)
	out.sort()
	return out
