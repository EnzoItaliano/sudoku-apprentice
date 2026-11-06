class_name PictureImporter
extends Node
## Gets a picture from the player and reads it off the main thread.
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

## Files larger than this many bytes are refused without decoding.
const MAX_FILE_BYTES: int = 64 * 1024 * 1024
## Extensions offered by the picker (the ones [PictureDecoder] reads).
const FILE_PATTERNS: String = "*.png,*.jpg,*.jpeg,*.webp"
## MIME types offered by the picker, for platforms that filter by type.
const MIME_TYPES: String = "image/png,image/jpeg,image/webp"

var _recognizer: SudokuRecognizer
## Running tasks by generation, so each is reaped and a stale result is dropped.
var _tasks: Dictionary[int, int] = {}
var _generation: int = 0
var _busy: bool = false


## Creates an importer. [param recognizer] defaults to a new [SudokuRecognizer].
func _init(recognizer: SudokuRecognizer = null) -> void:
	_recognizer = recognizer if recognizer != null else SudokuRecognizer.new()


func _exit_tree() -> void:
	for task: int in _tasks.values():
		WorkerThreadPool.wait_for_task_completion(task)
	_tasks.clear()


## True while a file is being read.
func is_busy() -> bool:
	return _busy


## Opens the picker. Ends in [signal read_started] and [signal read_finished],
## [signal pick_cancelled] or [signal picker_failed].
func pick() -> void:
	if DisplayServer.has_feature(DisplayServer.FEATURE_NATIVE_DIALOG_FILE):
		var err: Error = DisplayServer.file_dialog_show(tr("Choose a picture"),
				OS.get_system_dir(OS.SYSTEM_DIR_PICTURES), "", false,
				DisplayServer.FILE_DIALOG_MODE_OPEN_FILE, _filters(), _on_native_dialog)
		if err == OK:
			return
	if OS.has_feature("android"):
		# An in-engine dialog would need storage permission, which this route avoids.
		picker_failed.emit()
		return
	_open_engine_dialog()


## Starts reading the file at [param path] (a path or a content URI from the picker).
func read_file(path: String) -> void:
	_generation += 1
	_busy = true
	var generation: int = _generation
	_tasks[generation] = WorkerThreadPool.add_task(_work.bind(path, generation), false, "picture import")
	read_started.emit()


## Forgets the running read: its result will not be delivered.
func cancel() -> void:
	_generation += 1
	_busy = false


func _filters() -> PackedStringArray:
	return PackedStringArray(["%s;%s;%s" % [FILE_PATTERNS, tr("Pictures"), MIME_TYPES]])


func _on_native_dialog(status: bool, paths: PackedStringArray, _filter_index: int) -> void:
	_on_picked.call_deferred(status and not paths.is_empty(), paths[0] if not paths.is_empty() else "")


func _on_picked(chosen: bool, path: String) -> void:
	if chosen:
		read_file(path)
	else:
		pick_cancelled.emit()


func _open_engine_dialog() -> void:
	var dialog := FileDialog.new()
	dialog.access = FileDialog.ACCESS_FILESYSTEM
	dialog.file_mode = FileDialog.FILE_MODE_OPEN_FILE
	dialog.title = tr("Choose a picture")
	dialog.filters = _filters()
	dialog.current_dir = OS.get_system_dir(OS.SYSTEM_DIR_PICTURES)
	dialog.file_selected.connect(func(path: String) -> void:
		dialog.queue_free()
		read_file(path))
	dialog.canceled.connect(func() -> void:
		dialog.queue_free()
		pick_cancelled.emit())
	add_child(dialog)
	dialog.popup_centered_ratio()


# Runs on a worker thread: touches nothing in the scene tree.
func _work(path: String, generation: int) -> void:
	var result: RecognitionResult = _recognizer.recognize(_read_bytes(path))
	_finish.call_deferred(generation, result)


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
