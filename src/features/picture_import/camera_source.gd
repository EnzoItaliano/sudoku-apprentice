class_name CameraSource
extends RefCounted
## Access to the phone's camera for picture import (story 039): availability, the
## CAMERA permission, a live luminance (gray) texture and one still frame. Everything
## stays in memory; nothing is written or sent. Only Android is supported.
##
## The UI takes an instance, so tests and screenshot scripts can pass a subclass that
## overrides the instance methods and touches no camera.
##
## Frames arrive as the sensor sees them; [method quarter_turns] says how to stand them
## up. [b]App pause:[/b] the engine itself closes the camera when the app is paused and
## opens it again on resume, so call [method stop] on resume, not on pause: stopping
## during the pause leaves the engine to reopen a camera that nothing will close
## (Godot 4.7.2, [code]camera_android.cpp[/code]).
##
## Example:
## [codeblock]
## var camera := CameraSource.new()
## if camera.is_available():
##     camera.access_answered.connect(func(granted: bool) -> void: if granted: camera.start())
##     camera.request_access()
## [/codeblock]

## The answer to [method request_access].
signal access_answered(granted: bool)

## Android's name for the permission.
const PERMISSION: String = "android.permission.CAMERA"
## Longest frame side asked for. The recognizer shrinks every picture to
## [constant GridLocator.DETAIL_SIDE] (1400), so this keeps full detail with some to
## spare, while a larger frame would only cost time to copy, rotate and encode.
const MAX_FRAME_SIDE: int = 2048

var _feed: CameraFeed
var _texture: CameraTexture


## True on an Android device with at least one camera. Needs no permission.
func is_available() -> bool:
	if not OS.has_feature("android"):
		return false
	CameraServer.monitoring_feeds = true
	return CameraServer.get_feed_count() > 0


## Asks for the CAMERA permission. [signal access_answered] follows, at once when it is
## already granted. Android answers "refused" without asking after repeated refusals.
func request_access() -> void:
	var tree := Engine.get_main_loop() as SceneTree
	if not tree.on_request_permissions_result.is_connected(_on_permission_result):
		tree.on_request_permissions_result.connect(_on_permission_result)
	if OS.request_permission(PERMISSION):
		access_answered.emit(true)


## Turns the back camera on (the first camera when none says it faces back). Returns
## false when it could not be started. Call only after access was granted.
func start() -> bool:
	stop()
	_feed = _back_feed()
	if _feed == null:
		return false
	var index: int = choose_format(_feed.get_formats())
	if index < 0 or not _feed.set_format(index, {}):
		return false
	_feed.feed_is_active = true
	if not _feed.feed_is_active:
		return false
	_texture = CameraTexture.new()
	_texture.camera_feed_id = _feed.get_id()
	_texture.which_feed = CameraServer.FEED_Y_IMAGE
	return true


## Turns the camera off. Safe to call at any time.
func stop() -> void:
	if _feed != null:
		_feed.feed_is_active = false
	_feed = null
	_texture = null


## True while the camera is on after [method start]: false after [method stop], and when
## the feed turned itself off (disconnect or error).
func is_running() -> bool:
	return _feed != null and _feed.feed_is_active


## True once a frame can be shown and captured.
func has_frame() -> bool:
	return _texture != null and _feed.get_datatype() == CameraFeed.FEED_YCBCR_SEP \
			and _texture.get_width() > 0


## The live luminance plane (gray in the red channel), in sensor orientation.
func frame_texture() -> Texture2D:
	return _texture


## Size of a frame, in sensor orientation.
func frame_size() -> Vector2i:
	return Vector2i(_texture.get_width(), _texture.get_height()) if _texture != null else Vector2i.ZERO


## Clockwise quarter turns (0 to 3) that make a frame upright.
func quarter_turns() -> int:
	return quarter_turns_of(_feed.feed_transform) if _feed != null else 0


## The current frame as a gray [constant Image.FORMAT_L8] picture in sensor
## orientation, or null when there is none.
func capture() -> Image:
	if not has_frame():
		return null
	return gray_from_plane(_texture.get_image())


## Index in [param formats] ([method CameraFeed.get_formats]) of the frame size to use,
## or -1. Only YUV formats count. 4:3 is preferred; of those, the largest up to
## [constant MAX_FRAME_SIDE], else the smallest above it.
static func choose_format(formats: Array) -> int:
	var best: int = -1
	var best_rank: Array = []
	for i: int in formats.size():
		var format: Dictionary = formats[i]
		var width: int = format.get("width", 0)
		var height: int = format.get("height", 0)
		if width <= 0 or height <= 0 or not str(format.get("format", "YUV")).contains("YUV"):
			continue
		var longest: int = maxi(width, height)
		var fits: bool = longest <= MAX_FRAME_SIDE
		# Compared element by element: 4:3, then within the limit, then size.
		var rank: Array = [int(longest * 3 == mini(width, height) * 4), int(fits),
				width * height if fits else -width * height]
		if best < 0 or rank > best_rank:
			best = i
			best_rank = rank
	return best


## Clockwise quarter turns (0 to 3) of a feed's [member CameraFeed.feed_transform].
static func quarter_turns_of(transform: Transform2D) -> int:
	return wrapi(roundi(transform.get_rotation() / (PI / 2.0)), 0, 4)


## The bytes of a one-channel [constant Image.FORMAT_R8] plane as a gray
## [constant Image.FORMAT_L8] picture (same layout, so nothing is converted). Null when
## [param plane] is not such an image.
static func gray_from_plane(plane: Image) -> Image:
	if plane == null or plane.is_empty() or plane.get_format() != Image.FORMAT_R8:
		return null
	return Image.create_from_data(plane.get_width(), plane.get_height(), false,
			Image.FORMAT_L8, plane.get_data())


## Turns [param picture] clockwise by [param turns] quarter turns, in place.
static func turn_upright(picture: Image, turns: int) -> void:
	match wrapi(turns, 0, 4):
		1:
			picture.rotate_90(CLOCKWISE)
		2:
			picture.rotate_180()
		3:
			picture.rotate_90(COUNTERCLOCKWISE)


func _back_feed() -> CameraFeed:
	var feeds: Array[CameraFeed] = CameraServer.feeds()
	for feed: CameraFeed in feeds:
		if feed.get_position() == CameraFeed.FEED_BACK:
			return feed
	return feeds[0] if not feeds.is_empty() else null


func _on_permission_result(permission: String, granted: bool) -> void:
	if permission == PERMISSION:
		access_answered.emit(granted)
