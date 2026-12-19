class_name FlowHost
extends VBoxContainer
## Runs a full-screen flow under a header with Back: a technique's lesson followed by
## its drills, or the daily challenge puzzle. It reports finished lessons, practices and
## challenges to the progress and says when it is over; [MainNavigator] shows and hides it.
##
## Back leaves without further progress.
##
## Example:
## [codeblock]
## flow.finished.connect(func(message: String) -> void: show_pages(message))
## flow.open_lesson("naked_pair")
## [/codeblock]

## Emitted when the flow ends. [param message] is empty, or the translated reason why
## the lesson, practice or challenge did not open.
signal finished(message: String)

## Which flow step is live: ignores completions that arrive twice or after Back.
enum Stage { NONE, LESSON, PRACTICE, DAILY, DAILY_DRILL }

@export_group("Data")
## Technique ladder file: the header's technique names come from here.
@export_file("*.json") var techniques_path: String = TechniqueDetector.DEFAULT_TECHNIQUES_PATH
## Scene opened for a technique's lesson.
@export_file("*.tscn") var lesson_scene_path: String = "res://src/ui/lesson/lesson_screen.tscn"
## Scene opened for a technique's practice after its lesson: drills (story 040).
@export_file("*.tscn") var drill_scene_path: String = "res://src/ui/practice/drill_screen.tscn"
## Scene that plays one puzzle with hearts (the daily challenge).
@export_file("*.tscn") var practice_scene_path: String = "res://src/ui/practice/practice_screen.tscn"
## Folder with one puzzle file per technique (the daily challenge picks from it).
@export_dir var puzzles_dir: String = PuzzleLibrary.DEFAULT_PUZZLES_DIR

var _progress: ProgressState
var _names: Dictionary = {}
var _child: Node
var _id: String = ""
## The daily challenge while its puzzle is open, else null.
var _daily: DailyChallenge
## The daily drill while it is open, else null.
var _daily_drill: DailyDrill
var _stage: Stage = Stage.NONE

@onready var _header: PageHeader = %Header
@onready var _content: Control = %Content


## Supplies the progress that finished flows are reported to.
func setup(progress: ProgressState) -> void:
	_progress = progress


func _ready() -> void:
	var detector: TechniqueDetector = TechniqueDetector.from_file(techniques_path)
	if detector != null:
		for entry: Dictionary in detector.techniques:
			_names[entry["id"]] = entry["name"]
	_header.show_back(true)
	_header.back_pressed.connect(close)


func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSLATION_CHANGED and is_node_ready() and is_open():
		_apply_title()


## True while a lesson, drill session or daily puzzle is open.
func is_open() -> bool:
	return _stage != Stage.NONE


## Opens the lesson of [param technique_id]; finishing it opens the drills.
## On failure the flow ends at once through [signal finished].
func open_lesson(technique_id: String) -> void:
	_id = technique_id
	_stage = Stage.LESSON
	_apply_title()
	_show_child(lesson_scene_path)
	var lesson: LessonScreen = _child as LessonScreen
	lesson.lesson_completed.connect(_on_lesson_completed)
	if not lesson.start_lesson(technique_id):
		close(tr("The lesson could not be started."))


## Opens today's daily challenge puzzle in the practice screen. The challenge keeps the
## day it was opened on, so solving it after midnight still counts for that day.
## On failure the flow ends at once through [signal finished].
func open_daily() -> void:
	var library: PuzzleLibrary = PuzzleLibrary.from_directory(puzzles_dir)
	var challenge: DailyChallenge = DailyChallenge.create(library, _progress) if library != null else null
	if challenge == null:
		close(tr("The daily challenge could not be started."))
		return
	_daily = challenge
	_stage = Stage.DAILY
	_apply_title()
	_show_child(practice_scene_path)
	var practice: PracticeScreen = _child as PracticeScreen
	practice.practice_completed.connect(_on_daily_completed.unbind(1))
	if not practice.start_single(challenge.puzzle):
		close(tr("The daily challenge could not be started."))


## Opens today's daily drill (story 048): one drill of an intermediate or advanced
## technique, open to every player. It keeps the day it was opened on, like the daily
## puzzle. On failure the flow ends at once through [signal finished].
func open_daily_drill() -> void:
	var challenge: DailyDrill = DailyDrill.create(_progress)
	if challenge == null:
		close(tr("The daily drill could not be started."))
		return
	_daily_drill = challenge
	_stage = Stage.DAILY_DRILL
	_apply_title()
	_show_child(drill_scene_path)
	var drills: DrillScreen = _child as DrillScreen
	drills.practice_completed.connect(_on_daily_drill_completed.unbind(1))
	if not drills.start_single(challenge.technique_id, challenge.drill):
		close(tr("The daily drill could not be started."))


## Frees the open screen and ends the flow; progress is left as it is.
func close(message: String = "") -> void:
	_stage = Stage.NONE
	_daily = null
	_daily_drill = null
	if _child != null:
		_child.queue_free()
		_child = null
	finished.emit(message)


func _apply_title() -> void:
	if _stage == Stage.DAILY:
		_header.set_title(tr("Daily challenge"))
	elif _stage == Stage.DAILY_DRILL:
		_header.set_title(tr("Daily drill"))
	elif _names.has(_id):
		var technique_name: String = _names[_id]
		_header.set_title(tr(technique_name))


func _on_daily_completed() -> void:
	if _stage != Stage.DAILY:
		return
	_daily.complete()
	close()


func _on_daily_drill_completed() -> void:
	if _stage != Stage.DAILY_DRILL:
		return
	_daily_drill.complete()
	close()


func _on_lesson_completed(technique_id: String) -> void:
	if _stage != Stage.LESSON:
		return
	_stage = Stage.PRACTICE
	_progress.mark_lesson_completed(technique_id)
	_show_child(drill_scene_path)
	var drills: DrillScreen = _child as DrillScreen
	drills.practice_completed.connect(_on_practice_completed)
	if not drills.start_practice(technique_id):
		close(tr("The practice could not be started."))


func _on_practice_completed(technique_id: String) -> void:
	if _stage != Stage.PRACTICE:
		return
	_progress.mark_practice_completed(technique_id)
	close()


func _show_child(scene_path: String) -> void:
	if _child != null:
		_child.queue_free()
	_child = (load(scene_path) as PackedScene).instantiate()
	_content.add_child(_child)
