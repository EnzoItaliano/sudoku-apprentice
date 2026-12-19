extends GdUnitTestSuite
## Story 045: a sideways or upside-down picture of a printed puzzle never reads as a wrong
## puzzle. The pictures are the shipped clean samples, turned in pixels and saved as PNG,
## which carries no orientation tag (the same as a phone photo that writes orientation 0).

const SAMPLES: String = "res://prototypes/picture-import/samples/"
const SAMPLE_FILES: Array[String] = ["clean-01.png", "clean-03.png", "clean-05.png"]


func _answers() -> Dictionary:
	var manifest: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(SAMPLES + "manifest.json"))
	var answers: Dictionary = {}
	for sample: Dictionary in manifest["samples"]:
		answers[sample["file"]] = sample["answer"]
	return answers


## The sample turned clockwise by [param quarters] quarter turns, as tag-free PNG bytes.
func _turned(file: String, quarters: int) -> PackedByteArray:
	var image: Image = Image.load_from_file(SAMPLES + file)
	for _i: int in quarters:
		image.rotate_90(CLOCKWISE)
	return image.save_png_to_buffer()


func _read_all(quarters: int) -> void:
	var answers: Dictionary = _answers()
	for file: String in SAMPLE_FILES:
		var result: RecognitionResult = SudokuRecognizer.new().recognize(_turned(file, quarters))
		assert_bool(result.found()).override_failure_message("%s turned %d: no puzzle" % [file, quarters]).is_true()
		assert_str(result.puzzle_text()).override_failure_message("%s turned %d" % [file, quarters]).is_equal(answers[file])
		assert_int(result.unsure_cells().size()).is_equal(0)


func test_upright_picture_reads_as_before() -> void:
	_read_all(0)


func test_picture_turned_a_quarter_clockwise_reads_upright() -> void:
	_read_all(1)


func test_picture_turned_upside_down_reads_upright() -> void:
	_read_all(2)


func test_picture_turned_a_quarter_anticlockwise_reads_upright() -> void:
	_read_all(3)


func test_turned_picture_preview_is_upright() -> void:
	var upright: RecognitionResult = SudokuRecognizer.new().recognize(_turned(SAMPLE_FILES[0], 0))
	var turned: RecognitionResult = SudokuRecognizer.new().recognize(_turned(SAMPLE_FILES[0], 1))
	assert_vector(Vector2(turned.preview.get_size())).is_equal_approx(Vector2(upright.preview.get_size()), Vector2(3, 3))


## A rough picture (shrunk, blurred by the resize, saved as a poor JPEG) turned each way: a
## puzzle is read the right way up, and every cell that differs from the answer is flagged.
func test_rough_picture_turned_every_way_reads_upright_or_flags_its_mistakes() -> void:
	var answers: Dictionary = _answers()
	for quarters: int in 4:
		var image: Image = Image.load_from_file(SAMPLES + SAMPLE_FILES[0])
		image.resize(image.get_width() * 2 / 5, image.get_height() * 2 / 5, Image.INTERPOLATE_BILINEAR)
		for _i: int in quarters:
			image.rotate_90(CLOCKWISE)
		var result: RecognitionResult = SudokuRecognizer.new().recognize(image.save_jpg_to_buffer(0.5))
		assert_bool(result.found()).override_failure_message("turned %d: no puzzle" % quarters).is_true()
		var expected: String = answers[SAMPLE_FILES[0]]
		var read: String = result.puzzle_text()
		for cell: int in 81:
			if read[cell] != expected[cell]:
				assert_int(result.unsure[cell]).override_failure_message(
						"turned %d: cell %d read %s, expected %s, not flagged" % [quarters, cell, read[cell], expected[cell]]).is_equal(1)
