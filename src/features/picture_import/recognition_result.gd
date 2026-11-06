class_name RecognitionResult
extends RefCounted
## What [SudokuRecognizer] found in one picture. Holds no puzzle at all when the grid
## was not found: the player never sees a partial puzzle from a failed read.

## Why a picture gave no puzzle.
enum Failure {
	## A puzzle was read.
	NONE,
	## The file is missing, empty, too large, or not a readable PNG, JPEG or WebP.
	UNREADABLE,
	## The picture is readable but no sudoku grid was found in it.
	NO_GRID,
}

## [constant Failure.NONE] when [member digits] is a puzzle.
var failure: Failure = Failure.UNREADABLE
## The 81 cells in reading order: 1-9, or 0 for an empty cell. Empty on failure.
var digits: PackedInt32Array = PackedInt32Array()
## One flag per cell (81 entries, 1 = unsure and worth checking). Empty on failure.
var unsure: PackedByteArray = PackedByteArray()
## The picture upright, in grayscale, cropped around the grid and shrunk for display.
## Null on failure.
var preview: Image
## Microseconds spent per phase ("decode", "grid", "cells", "total"), for diagnostics.
var usec: Dictionary = {}


## True when a puzzle was read.
func found() -> bool:
	return failure == Failure.NONE


## The puzzle as 81 characters, '.' for an empty cell (the form
## [method SolverScreen.load_puzzle] takes). Empty string on failure.
func puzzle_text() -> String:
	if not found():
		return ""
	var text: String = ""
	for digit: int in digits:
		text += str(digit) if digit > 0 else "."
	return text


## The cells flagged unsure, as indexes 0..80.
func unsure_cells() -> Array[int]:
	var cells: Array[int] = []
	for i: int in unsure.size():
		if unsure[i] != 0:
			cells.append(i)
	return cells
