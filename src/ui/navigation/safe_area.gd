class_name SafeArea
extends RefCounted
## How far the app must stay from the window's edges to avoid a phone's notch, status
## bar and gesture area. Static helpers only.
##
## Insets are a [Vector4]: x = left, y = top, z = right, w = bottom, in canvas units.


## The insets of [param window] (screen pixels) outside [param safe] (screen pixels),
## where one canvas unit covers [param pixels_per_unit] screen pixels. Zero for an
## empty safe area or a scale that is not positive.
static func insets(safe: Rect2i, window: Rect2i, pixels_per_unit: Vector2) -> Vector4:
	if safe.size.x <= 0 or safe.size.y <= 0 or pixels_per_unit.x <= 0.0 or pixels_per_unit.y <= 0.0:
		return Vector4.ZERO
	return Vector4(
			maxi(safe.position.x - window.position.x, 0) / pixels_per_unit.x,
			maxi(safe.position.y - window.position.y, 0) / pixels_per_unit.y,
			maxi(window.end.x - safe.end.x, 0) / pixels_per_unit.x,
			maxi(window.end.y - safe.end.y, 0) / pixels_per_unit.y)


## The insets of the running app. Zero on desktop, where the display's safe area
## describes the screen around the window and not a cutout in it.
static func current(window: Window) -> Vector4:
	if not OS.has_feature("mobile"):
		return Vector4.ZERO
	return insets(DisplayServer.get_display_safe_area(),
			Rect2i(DisplayServer.window_get_position(), DisplayServer.window_get_size()),
			window.get_final_transform().get_scale())
