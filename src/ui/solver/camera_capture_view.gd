class_name CameraCaptureView
extends Control
## The capture screen of picture import (story 039): a live gray preview with a square
## guide, a capture button and a back button. Shown over [PictureImportView]; it hands
## the frame on through [signal captured] and keeps nothing.
##
## The camera runs only while this screen is up: it stops after a capture, on
## [method close], when the screen is hidden or leaves the tree, and when the app comes
## back from a pause it saw (the engine has it off during the pause, see [CameraSource]).
## A camera that turns off by itself (disconnect or error) ends in [signal failed].
## Keyboard and gamepad: the capture button takes focus once the preview runs.

## A frame was taken, in sensor orientation. [param quarter_turns] stands it upright and
## [param tapped_msec] is [method Time.get_ticks_msec] at the tap.
signal captured(picture: Image, quarter_turns: int, tapped_msec: int)
## The screen closed itself or the player pressed Back; no picture.
signal left
## The camera could not be started or gave no picture.
signal failed

# Shows the one-channel luminance plane as gray, turned clockwise by quarter turns.
const PREVIEW_SHADER: String = """
shader_type canvas_item;
uniform sampler2D plane : filter_linear;
uniform int turns = 0;

void fragment() {
	vec2 uv = UV;
	if (turns == 1) {
		uv = vec2(UV.y, 1.0 - UV.x);
	} else if (turns == 2) {
		uv = vec2(1.0) - UV;
	} else if (turns == 3) {
		uv = vec2(1.0 - UV.y, UV.x);
	}
	COLOR = vec4(texture(plane, uv).rrr, 1.0);
}
"""

@export_group("Style")
## Height of the line under the top panel, in pixels.
@export var panel_edge_width: int = 3
## Title font size.
@export var title_font_size: int = 22
## Body font size.
@export var body_font_size: int = 18
## Button font size.
@export var button_font_size: int = 20
## Space around the content, in pixels.
@export var panel_margin: int = 12
## Gap between rows and between buttons, in pixels.
@export var row_gap: int = 8
## Corner radius of the buttons, in pixels.
@export var button_radius: int = 14
## Height of the buttons; at least [constant BoardView.MIN_TAP_SIZE].
@export var button_height: float = 52.0
## Side of the square guide, as a share of the preview's shorter side.
@export var guide_share: float = 0.9
## Line width of the guide's outline, in pixels.
@export var guide_width: float = 4.0

var _camera: CameraSource
var _turns: int = 0
## True once the app was paused while this screen was open. Android answers a first
## permission request before it resumes the app, so a resume alone must not close it.
var _paused: bool = false
var _background: ColorRect
var _panel: PanelContainer
var _title: Label
var _capture_button: Button
var _back_button: Button
var _hint: Label
var _area: Control
var _preview: ColorRect
var _guide: Control


func _ready() -> void:
	_build()
	UiPalette.watch(_apply_colors.unbind(1))
	_capture_button.pressed.connect(_on_capture_pressed)
	_back_button.pressed.connect(_leave)
	_area.resized.connect(_fit_preview)
	_guide.draw.connect(_draw_guide)
	set_process(false)
	hide()
	_render()


func _notification(what: int) -> void:
	match what:
		NOTIFICATION_TRANSLATION_CHANGED:
			if is_node_ready():
				_render()
		NOTIFICATION_VISIBILITY_CHANGED:
			if is_open() and not is_visible_in_tree():
				_leave()
		NOTIFICATION_APPLICATION_PAUSED:
			if is_open():
				_paused = true
		NOTIFICATION_APPLICATION_RESUMED:
			# Not on pause: the engine restarts on resume whatever was stopped during it.
			if is_open() and _paused:
				_leave()
		NOTIFICATION_EXIT_TREE:
			close()


func _process(_delta: float) -> void:
	if not _camera.is_running():
		close()
		failed.emit()
		return
	if not _capture_button.disabled or not _camera.has_frame():
		return
	_turns = _camera.quarter_turns()
	var material_of_preview := _preview.material as ShaderMaterial
	material_of_preview.set_shader_parameter(&"plane", _camera.frame_texture())
	material_of_preview.set_shader_parameter(&"turns", _turns)
	_preview.show()
	_guide.show()
	_capture_button.disabled = false
	_capture_button.grab_focus()
	_fit_preview()
	_render()


## Starts [param camera] and shows the screen. Emits [signal failed] (and stays hidden)
## when it cannot be started.
func open(camera: CameraSource) -> void:
	_camera = camera
	if not _camera.start():
		_camera.stop()
		failed.emit()
		return
	_paused = false
	_preview.hide()
	_guide.hide()
	_capture_button.disabled = true
	show()
	_render()
	_back_button.grab_focus()
	set_process(true)


## Stops the camera and hides the screen, without emitting anything.
func close() -> void:
	if _camera == null:
		return
	set_process(false)
	_camera.stop()
	_camera = null
	(_preview.material as ShaderMaterial).set_shader_parameter(&"plane", null)
	hide()


## True while the camera is in use by this screen.
func is_open() -> bool:
	return _camera != null


func _leave() -> void:
	close()
	left.emit()


func _on_capture_pressed() -> void:
	if _camera == null or not _camera.has_frame():
		return
	var tapped: int = Time.get_ticks_msec()
	var picture: Image = _camera.capture()
	var turns: int = _camera.quarter_turns()
	close()
	if picture == null:
		failed.emit()
	else:
		captured.emit(picture, turns, tapped)


func _render() -> void:
	_title.text = tr("Take a photo")
	_capture_button.text = tr("Capture")
	_back_button.text = tr("Back")
	if _capture_button.disabled:
		_hint.text = tr("Starting the camera...")
	else:
		_hint.text = tr("Hold the phone straight over the puzzle and fit the whole grid inside the square.")


# The largest box with the upright frame's shape that fits the preview area, centred.
func _fit_preview() -> void:
	if _camera == null or not _preview.visible:
		return
	var frame := Vector2(_camera.frame_size())
	if _turns % 2 == 1:
		frame = Vector2(frame.y, frame.x)
	if frame.x <= 0.0 or frame.y <= 0.0:
		return
	var shown: Vector2 = frame * minf(_area.size.x / frame.x, _area.size.y / frame.y)
	for node: Control in [_preview, _guide]:
		node.position = ((_area.size - shown) / 2.0).floor()
		node.size = shown.floor()
	_guide.queue_redraw()


# A square outline with the two box lines each way, to line the grid up with.
func _draw_guide() -> void:
	var side: float = minf(_guide.size.x, _guide.size.y) * guide_share
	var square := Rect2((_guide.size - Vector2.ONE * side) / 2.0, Vector2.ONE * side)
	var color: Color = UiPalette.current().focus
	for third: int in [1, 2]:
		var offset: float = side * third / 3.0
		_guide.draw_line(square.position + Vector2(offset, 0), square.position + Vector2(offset, side), color, 1.0)
		_guide.draw_line(square.position + Vector2(0, offset), square.position + Vector2(side, offset), color, 1.0)
	_guide.draw_rect(square, color, false, guide_width)


func _build() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_background = ColorRect.new()
	add_child(_background)
	_background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var layout := VBoxContainer.new()
	layout.add_theme_constant_override(&"separation", 0)
	add_child(layout)
	layout.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	_panel = PanelContainer.new()
	layout.add_child(_panel)
	var panel_content := VBoxContainer.new()
	panel_content.add_theme_constant_override(&"separation", row_gap)
	_panel.add_child(_with_margin(panel_content))
	_title = Label.new()
	_title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_title.add_theme_font_size_override(&"font_size", title_font_size)
	panel_content.add_child(_title)
	var row := HFlowContainer.new()
	row.add_theme_constant_override(&"h_separation", row_gap)
	row.add_theme_constant_override(&"v_separation", row_gap)
	panel_content.add_child(row)
	_capture_button = _make_button(row)
	_back_button = _make_button(row)

	_hint = Label.new()
	_hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_hint.add_theme_font_size_override(&"font_size", body_font_size)
	layout.add_child(_with_margin(_hint))
	_area = Control.new()
	_area.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_area.clip_contents = true
	layout.add_child(_area)
	_preview = ColorRect.new()
	var shader := Shader.new()
	shader.code = PREVIEW_SHADER
	var shader_material := ShaderMaterial.new()
	shader_material.shader = shader
	_preview.material = shader_material
	_area.add_child(_preview)
	_guide = Control.new()
	_guide.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_area.add_child(_guide)
	_apply_colors()


func _apply_colors() -> void:
	var palette: UiPalette = UiPalette.current()
	_background.color = palette.background
	var panel_box := UiStyle.flat_box(palette.surface, 0)
	panel_box.border_width_bottom = panel_edge_width
	panel_box.border_color = palette.surface_edge
	_panel.add_theme_stylebox_override(&"panel", panel_box)
	_title.add_theme_color_override(&"font_color", palette.title_text)
	_hint.add_theme_color_override(&"font_color", palette.text)
	UiStyle.style_button(_capture_button, palette.primary, palette.on_primary, palette.focus, button_radius)
	_capture_button.add_theme_stylebox_override(&"disabled", UiStyle.flat_box(palette.disabled, button_radius))
	_capture_button.add_theme_color_override(&"font_disabled_color", palette.on_disabled)
	UiStyle.style_button(_back_button, palette.secondary, palette.on_secondary, palette.focus, button_radius)
	_guide.queue_redraw()


func _with_margin(child: Control) -> MarginContainer:
	var margin := MarginContainer.new()
	for side: StringName in [&"margin_left", &"margin_top", &"margin_right", &"margin_bottom"]:
		margin.add_theme_constant_override(side, panel_margin)
	margin.add_child(child)
	return margin


func _make_button(row: Container) -> Button:
	var button := Button.new()
	button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	button.custom_minimum_size.y = maxf(button_height, BoardView.MIN_TAP_SIZE)
	button.add_theme_font_size_override(&"font_size", button_font_size)
	row.add_child(button)
	return button
