extends GdUnitTestSuite
## Translation coverage (story 021). Collects every player-facing English string
## (tr() literals and exported label/message defaults in src/*.gd, technique names
## lesson texts and pack names in the JSON data) and checks the pt_BR catalogue has a
## non-empty entry with the same %d/%s placeholders. Read-only file access.
## New screens add their entries to pt_BR.po and must keep this suite green.

const SRC_DIR: String = "res://src"
const PT_BR_PATH: String = "res://src/translations/pt_BR.po"
const TECHNIQUES_PATH: String = "res://src/data/techniques.json"
const LESSONS_DIR: String = "res://src/data/lessons"
const PACKS_PATH: String = "res://src/data/packs.json"
const LESSON_KEYS: Array[String] = ["title", "prompt", "success", "wrong_cell", "wrong_digit", "wrong_generic"]
## Finds tr("literal") and tr("literal", context) calls; a literal may hold \" escapes.
## The context-free entry is checked here; the contextual unit phrases are checked by
## the solver engine tests.
const TR_PATTERN: String = "\\btr\\(\"((?:[^\"\\\\]|\\\\.)*)\"(?:\\)|, \\w+\\))"
## Finds exported String defaults named *_label or *_message (shown through tr() later).
const EXPORT_PATTERN: String = "@export var \\w+_(?:label|message): String = \"((?:[^\"\\\\]|\\\\.)*)\""
const PLACEHOLDER_PATTERN: String = "%[ds]"


func test_catalogue_every_source_string_has_pt_br_entry() -> void:
	# Arrange
	var translation: Translation = load(PT_BR_PATH)
	var sources: Array[String] = _collect_strings()

	# Act
	var missing: Array[String] = sources.filter(
			func(text: String) -> bool: return translation.get_message(text) == "")

	# Assert
	assert_array(sources).is_not_empty()
	assert_array(missing).is_empty()


func test_catalogue_placeholders_match_english() -> void:
	# Arrange
	var translation: Translation = load(PT_BR_PATH)
	var sources: Array[String] = _collect_strings()

	# Act
	var mismatched: Array[String] = sources.filter(
			func(text: String) -> bool:
				return _placeholders(text) != _placeholders(translation.get_message(text)))

	# Assert
	assert_array(mismatched).is_empty()


func test_collector_finds_tr_calls_lessons_and_techniques() -> void:
	# Arrange / Act
	var sources: Array[String] = _collect_strings()

	# Assert: one sample per source kind, so a broken collector cannot pass vacuously
	assert_array(sources).contains(["Hint", "Naked Single", "Locked. Finish \"%s\" first.", "Next", "Beginner"])
	assert_bool(sources.size() >= 100).is_true()


func test_placeholders_detects_a_difference() -> void:
	# Arrange / Act / Assert
	assert_array(_placeholders("Puzzle %d of %d")).is_not_equal(_placeholders("Quebra-cabeça %d"))
	assert_array(_placeholders("Hint: %s.")).is_equal(["%s"])


# Every English string that must be translated, without duplicates.
func _collect_strings() -> Array[String]:
	var found: Array[String] = []
	for path: String in _gd_files(SRC_DIR):
		var code: String = FileAccess.get_file_as_string(path)
		for pattern: String in [TR_PATTERN, EXPORT_PATTERN]:
			var regex := RegEx.create_from_string(pattern)
			for hit: RegExMatch in regex.search_all(code):
				_add(found, hit.get_string(1).replace("\\\"", "\""))
	var techniques: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(TECHNIQUES_PATH))
	for entry: Dictionary in techniques["techniques"]:
		_add(found, entry["name"])
	var packs: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(PACKS_PATH))
	for entry: Dictionary in packs["packs"]:
		_add(found, entry["name"])
	for file_name: String in DirAccess.get_files_at(LESSONS_DIR):
		if file_name.ends_with(".json"):
			var lesson: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(LESSONS_DIR.path_join(file_name)))
			for key: String in LESSON_KEYS:
				_add(found, lesson[key])
			for card: String in lesson["explain"]:
				_add(found, card)
			for step: Dictionary in lesson["steps"]:
				_add(found, step["text"])
			for view: Dictionary in lesson["steps"] + ([lesson["turn_view"]] if lesson.has("turn_view") else []):
				for group: Dictionary in view.get("groups", []):
					if group.has("label"):
						_add(found, group["label"])
	return found


func _add(list: Array[String], text: String) -> void:
	if not list.has(text):
		list.append(text)


func _gd_files(dir_path: String) -> Array[String]:
	var files: Array[String] = []
	for file_name: String in DirAccess.get_files_at(dir_path):
		if file_name.ends_with(".gd"):
			files.append(dir_path.path_join(file_name))
	for sub: String in DirAccess.get_directories_at(dir_path):
		files.append_array(_gd_files(dir_path.path_join(sub)))
	return files


# The %d / %s placeholders of a text, in order.
func _placeholders(text: String) -> Array[String]:
	var found: Array[String] = []
	for hit: RegExMatch in RegEx.create_from_string(PLACEHOLDER_PATTERN).search_all(text):
		found.append(hit.get_string())
	return found
