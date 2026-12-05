class_name UiStyle
extends RefCounted
## Shared style-box builders for the screens. Static helpers only: no state, no scene node.

## Width of the focus ring border, in pixels.
const FOCUS_BORDER: int = 4


## Returns a filled box of [param color] with all four corners rounded by [param radius].
static func flat_box(color: Color, radius: int) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = color
	box.set_corner_radius_all(radius)
	return box


## Returns an unfilled focus ring (4 px border) of [param color] with corner [param radius].
static func focus_box(color: Color, radius: int) -> StyleBoxFlat:
	var focus := flat_box(color, radius)
	focus.draw_center = false
	focus.set_border_width_all(FOCUS_BORDER)
	focus.border_color = color
	return focus


## Fills [param button] with [param fill] in every enabled state, colors its text with
## [param text_color] and gives it a focus ring of [param focus_color].
static func style_button(button: Button, fill: Color, text_color: Color, focus_color: Color, radius: int) -> void:
	var box := flat_box(fill, radius)
	for state: StringName in [&"normal", &"hover", &"pressed", &"hover_pressed"]:
		button.add_theme_stylebox_override(state, box)
	button.add_theme_stylebox_override(&"focus", focus_box(focus_color, radius))
	for color_name: StringName in [&"font_color", &"font_hover_color", &"font_pressed_color", &"font_hover_pressed_color", &"font_focus_color"]:
		button.add_theme_color_override(color_name, text_color)


## Returns a heavier version of [param base]; [param strength] is the embolden amount.
static func bold_font(base: Font, strength: float = 0.7) -> FontVariation:
	var bold := FontVariation.new()
	bold.base_font = base
	bold.variation_embolden = strength
	return bold


## Styles [param bar] with a rounded track, grabber and highlighted grabber, [param width] wide.
static func style_scrollbar(bar: VScrollBar, track_color: Color, grabber_color: Color, active_color: Color, width: int) -> void:
	var track := flat_box(track_color, width / 2)
	track.content_margin_left = width / 2.0
	track.content_margin_right = width / 2.0
	bar.add_theme_stylebox_override(&"scroll", track)
	bar.add_theme_stylebox_override(&"scroll_focus", track)
	bar.add_theme_stylebox_override(&"grabber", flat_box(grabber_color, width / 2))
	var active := flat_box(active_color, width / 2)
	bar.add_theme_stylebox_override(&"grabber_highlight", active)
	bar.add_theme_stylebox_override(&"grabber_pressed", active)
