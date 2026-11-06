class_name SudokuRecognizer
extends RefCounted
## Reads a sudoku from a picture, fully offline, with plain GDScript and [Image]: decode,
## find the grid ([GridLocator]), read the 81 cells ([DigitReader]).
##
## Meant for straight-on pictures of a printed puzzle. Handwriting and pencil marks are
## not read, and a tilted picture may give no grid. The result marks unsure cells but a
## digit lost to glare can read as an empty cell without a mark, so a person must check
## the whole grid against the picture.
##
## [method recognize] takes no scene or node and can run on a worker thread.
##
## Example:
## [codeblock]
## var result: RecognitionResult = SudokuRecognizer.new().recognize(bytes)
## if result.found():
##     print(result.puzzle_text(), " check: ", result.unsure_cells())
## [/codeblock]

## Longest side of the picture kept for display next to the correction grid.
const PREVIEW_SIDE: int = 900
## Paper kept around the grid in the preview, as a share of the grid's size.
const PREVIEW_MARGIN: float = 0.04

var _templates: GlyphTemplates


## Creates a recognizer. [param templates] defaults to [method GlyphTemplates.shared].
func _init(templates: GlyphTemplates = null) -> void:
	_templates = templates


## Reads the puzzle in [param bytes] (a PNG, JPEG or WebP file's content).
## [br][br]
## [param should_stop], when valid, takes no arguments, returns a [bool] and is called on
## this thread before the decode, the grid search and the digit read. Once it returns
## [code]true[/code], the result is a new [RecognitionResult] with its default failure
## ([constant RecognitionResult.Failure.UNREADABLE]): it says nothing about the picture and
## is not for showing to the player.
func recognize(bytes: PackedByteArray, should_stop: Callable = Callable()) -> RecognitionResult:
	if _stop_requested(should_stop):
		return RecognitionResult.new()
	var started: int = Time.get_ticks_usec()
	var result := RecognitionResult.new()
	var picture: Image = PictureDecoder.decode(bytes)
	if picture == null:
		result.usec = {"total": Time.get_ticks_usec() - started}
		return result
	result.failure = RecognitionResult.Failure.NO_GRID

	# Grayscale first (a third of the data), then one shrink to detail size serves the
	# grid search, the warp and the preview.
	picture.convert(Image.FORMAT_L8)
	var detail: Image = GridLocator.limited(picture, GridLocator.DETAIL_SIDE)
	var detect: Image = GridLocator.limited(detail.duplicate(), GridLocator.DETECT_SIDE)
	var decoded: int = Time.get_ticks_usec()
	if _stop_requested(should_stop):
		return RecognitionResult.new()

	var found: Dictionary = GridLocator.locate(detail, detect)
	var located: int = Time.get_ticks_usec()
	if found.is_empty():
		result.usec = {"decode": decoded - started, "grid": located - decoded, "total": located - started}
		return result
	if _stop_requested(should_stop):
		return RecognitionResult.new()

	var templates: GlyphTemplates = _templates if _templates != null else GlyphTemplates.shared()
	var cells: Dictionary = DigitReader.new(templates).read_grid(found["warped"])
	result.digits = cells["digits"]
	result.unsure = cells["unsure"]
	result.preview = _preview_of(detail, found["quad"])
	result.failure = RecognitionResult.Failure.NONE
	var finished: int = Time.get_ticks_usec()
	result.usec = {"decode": decoded - started, "grid": located - decoded,
			"cells": finished - located, "total": finished - started}
	return result


func _stop_requested(should_stop: Callable) -> bool:
	return should_stop.is_valid() and should_stop.call()


# The picture cropped around the grid, so its digits are large enough to compare.
func _preview_of(detail: Image, quad: Array) -> Image:
	var box := Rect2(quad[0], Vector2.ZERO)
	for corner: Vector2 in quad:
		box = box.expand(corner)
	box = box.grow(maxf(box.size.x, box.size.y) * PREVIEW_MARGIN)
	var region := Rect2i(box).intersection(Rect2i(Vector2i.ZERO, detail.get_size()))
	return GridLocator.limited(detail.get_region(region), PREVIEW_SIDE)
