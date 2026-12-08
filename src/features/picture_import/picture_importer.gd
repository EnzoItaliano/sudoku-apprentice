class_name PictureImporter
extends Node
## Gets a picture from the player (a file, or a camera frame through
## [method read_image]) and reads it off the main thread.
##
## [method pick] opens the system's file picker: on Android that is the document picker
## (the player grants access to the one chosen file, so the app needs no storage
## permission); on desktop the native dialog, or an in-engine [FileDialog] where there is
## none. The file is read and recognised on a [WorkerThreadPool] task, so the UI keeps
## running, and the result arrives on the main thread as [signal read_finished].
## Nothing here uses the network.
##
## Example:
## [codeblock]
## var importer := PictureImporter.new()
## add_child(importer)
## importer.read_finished.connect(func(result: RecognitionResult) -> void: print(result.found()))
## importer.pick()
## [/codeblock]

## The player chose a file; reading starts now.
signal read_started
## A file was read. See [member RecognitionResult.failure].
signal read_finished(result: RecognitionResult)
## The player closed the picker without choosing.
signal pick_cancelled
## The picker could not be opened on this device.
signal picker_failed

## JPEG quality a camera frame is encoded with, in memory, for the recognizer.
const FRAME_JPEG_QUALITY: float = 0.95
## Files larger than this many bytes are refused without decoding.
const MAX_FILE_BYTES: int = 64 * 1024 * 1024
## Extensions offered by the picker (the ones [PictureDecoder] reads).
const FILE_PATTERNS: String = "*.png,*.jpg,*.jpeg,*.webp"
## MIME types offered by the picker, for platforms that filter by type.
const MIME_TYPES: String = "image/png,image/jpeg,image/webp"

var _recognizer: SudokuRecognizer
## Running tasks by generation, so each is reaped and a stale result is dropped.
var _tasks: Dictionary[int, int] = {}
## Only the main thread writes this, under [member _generation_lock]; a worker reads it
## under the same lock (see [method _is_stale]).
var _generation: int = 0
var _generation_lock: Mutex = Mutex.new()
var _busy: bool = false


## Creates an importer. [param recognizer] defaults to a new [SudokuRecognizer].
func _init(recognizer: SudokuRecognizer = null) -> void:
	_recognizer = recognizer if recognizer != null else SudokuRecognizer.new()


func _exit_tree() -> void:
	cancel()
	for task: int in _tasks.values():
		WorkerThreadPool.wait_for_task_completion(task)
	_tasks.clear()


## True while a file is being read.
func is_busy() -> bool:
	return _busy


## Opens the picker. Ends in [signal read_started] and [signal read_finished],
## [signal pick_cancelled] or [signal picker_failed]. A picker result that arrives after
## [method cancel] or [method read_file] has run since this call is ignored: no read
## starts and no signal is emitted.
func pick() -> void:
	var generation: int = _generation
	if DisplayServer.has_feature(DisplayServer.FEATURE_NATIVE_DIALOG_FILE):
		var err: Error = DisplayServer.file_dialog_show(tr("Choose a picture"),
				OS.get_system_dir(OS.SYSTEM_DIR_PICTURES), "", false,
				DisplayServer.FILE_DIALOG_MODE_OPEN_FILE, _filters(), _on_native_dialog.bind(generation))
		if err == OK:
			return
	if OS.has_feature("android"):
		# An in-engine dialog would need storage permission, which this route avoids.
		picker_failed.emit()
		return
	_open_engine_dialog(generation)


## Starts reading the file at [param path] (a path or a content URI from the picker).
## A read already running stops at its next stage and its result is not delivered.
func read_file(path: String) -> void:
	var generation: int = _next_generation()
	_start(generation, _work.bind(path, generation))


## Starts reading [param frame], a camera frame that [param quarter_turns] clockwise
## quarter turns make upright. As [method read_file] otherwise. The importer takes the
## image over and changes it; it is never written to disk.
func read_image(frame: Image, quarter_turns: int) -> void:
	var generation: int = _next_generation()
	_start(generation, _work_frame.bind(frame, quarter_turns, generation))


# Makes any earlier read stale and returns the number of the new one.
func _next_generation() -> int:
	_generation_lock.lock()
	_generation += 1
	_generation_lock.unlock()
	return _generation


func _start(generation: int, work: Callable) -> void:
	_busy = true
	_tasks[generation] = WorkerThreadPool.add_task(work, false, "picture import")
	read_started.emit()


## Forgets the running read and any open picker: the read stops at its next stage, its
## result is not delivered, and a later picker result is ignored.
func cancel() -> void:
	_generation_lock.lock()
	_generation += 1
	_generation_lock.unlock()
	_busy = false


func _filters() -> PackedStringArray:
	return PackedStringArray(["%s;%s;%s" % [FILE_PATTERNS, tr("Pictures"), MIME_TYPES]])


func _on_native_dialog(status: bool, paths: PackedStringArray, _filter_index: int, generation: int) -> void:
	_on_picked.call_deferred(generation, status and not paths.is_empty(), paths[0] if not paths.is_empty() else "")


func _on_picked(generation: int, chosen: bool, path: String) -> void:
	if generation != _generation:
		return
	if chosen:
		read_file(path)
	else:
		pick_cancelled.emit()


func _open_engine_dialog(generation: int) -> void:
	var dialog := FileDialog.new()
	dialog.access = FileDialog.ACCESS_FILESYSTEM
	dialog.file_mode = FileDialog.FILE_MODE_OPEN_FILE
	dialog.title = tr("Choose a picture")
	dialog.filters = _filters()
	dialog.current_dir = OS.get_system_dir(OS.SYSTEM_DIR_PICTURES)
	dialog.file_selected.connect(func(path: String) -> void:
		dialog.queue_free()
		_on_picked(generation, true, path))
	dialog.canceled.connect(func() -> void:
		dialog.queue_free()
		_on_picked(generation, false, ""))
	add_child(dialog)
	dialog.popup_centered_ratio()


# Runs on a worker thread: touches nothing in the scene tree.
func _work(path: String, generation: int) -> void:
	var result: RecognitionResult = _recognizer.recognize(_read_bytes(path), _is_stale.bind(generation))
	_finish.call_deferred(generation, result)


# Runs on a worker thread. The recognizer takes file content, so the frame is encoded
# in memory.
func _work_frame(frame: Image, quarter_turns: int, generation: int) -> void:
	var bytes := PackedByteArray()
	if not _is_stale(generation):
		CameraSource.turn_upright(frame, quarter_turns)
		bytes = frame.save_jpg_to_buffer(FRAME_JPEG_QUALITY)
	var result: RecognitionResult = _recognizer.recognize(bytes, _is_stale.bind(generation))
	_finish.call_deferred(generation, result)


# Called from a worker thread while the main thread may be advancing the generation.
func _is_stale(generation: int) -> bool:
	_generation_lock.lock()
	var stale: bool = generation != _generation
	_generation_lock.unlock()
	return stale


func _read_bytes(path: String) -> PackedByteArray:
	var file: FileAccess = FileAccess.open(path, FileAccess.READ)
	if file == null:
		return PackedByteArray()
	var length: int = file.get_length()
	if length > MAX_FILE_BYTES:
		return PackedByteArray()
	# Some document providers report no length; the buffer then stops at the file's end.
	var bytes: PackedByteArray = file.get_buffer(length if length > 0 else MAX_FILE_BYTES)
	return bytes


func _finish(generation: int, result: RecognitionResult) -> void:
	if _tasks.has(generation):
		WorkerThreadPool.wait_for_task_completion(_tasks[generation])
		_tasks.erase(generation)
	if generation != _generation or not _busy:
		return
	_busy = false
	read_finished.emit(result)
