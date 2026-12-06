class_name UiPalette
extends Resource
## The app's colors, named by role. The values live in a [code].tres[/code] file
## ([constant DEFAULT_PATH]); screens and the board read them from [method current]
## and hardcode none of their own.
##
## [method use] swaps in another set of values at runtime (story 044: light and dark).
## Screens that are alive at the time hear of it through [method watch] and re-apply
## their colors in place, keeping their state.
##
## Example:
## [codeblock]
## label.add_theme_color_override(&"font_color", UiPalette.current().text)
## UiPalette.watch(_on_palette_changed)  # a method of the node: unwatched when it is freed
##
## func _on_palette_changed(palette: UiPalette) -> void:
##     label.add_theme_color_override(&"font_color", palette.text)
## [/codeblock]
## A lambda given to [method watch] stays connected until [method unwatch] is called with it.

## The light palette file.
const LIGHT_PATH: String = "res://src/data/palette_light.tres"
## The dark palette file.
const DARK_PATH: String = "res://src/data/palette_dark.tres"
## The palette file used until [method use] is called.
const DEFAULT_PATH: String = LIGHT_PATH

@export_group("Surfaces")
## Screen background.
@export var background: Color = Color.TRANSPARENT
## Panel background (a screen's top bar).
@export var surface: Color = Color.TRANSPARENT
## Line under a panel.
@export var surface_edge: Color = Color.TRANSPARENT
## Header bar fill.
@export var header: Color = Color.TRANSPARENT
## Text on [member header].
@export var on_header: Color = Color.TRANSPARENT
@export_group("Text")
## Body text on [member background] and [member surface].
@export var text: Color = Color.TRANSPARENT
## Screen title text on [member background].
@export var title_text: Color = Color.TRANSPARENT
## Error and wrong-move messages.
@export var error_text: Color = Color.TRANSPARENT
## Success messages.
@export var success_text: Color = Color.TRANSPARENT
## Hint messages.
@export var info_text: Color = Color.TRANSPARENT
## Quieter text: placeholders and the keyboard hint.
@export var muted_text: Color = Color.TRANSPARENT
@export_group("Buttons and path nodes")
## Fill of main actions: available lesson nodes, daily challenge, Confirm, Next, digit pad.
@export var primary: Color = Color.TRANSPARENT
## Fill of a pressed or toggled-on main button.
@export var primary_pressed: Color = Color.TRANSPARENT
## Text on [member primary] and [member primary_pressed].
@export var on_primary: Color = Color.TRANSPARENT
## Fill of navigation and helper buttons, and of the pencil toggle while off.
@export var secondary: Color = Color.TRANSPARENT
## Text on [member secondary].
@export var on_secondary: Color = Color.TRANSPARENT
## Fill of a completed lesson node or daily challenge.
@export var completed: Color = Color.TRANSPARENT
## Text on [member completed].
@export var on_completed: Color = Color.TRANSPARENT
## Fill of a disabled button or locked lesson node.
@export var disabled: Color = Color.TRANSPARENT
## Text on [member disabled].
@export var on_disabled: Color = Color.TRANSPARENT
## Keyboard focus ring and digit pad cursor ring.
@export var focus: Color = Color.TRANSPARENT
@export_group("Lesson path")
## Line joining path nodes up to the furthest unlocked one (solid).
@export var path_line: Color = Color.TRANSPARENT
## Line leading to a locked node (dotted).
@export var path_line_locked: Color = Color.TRANSPARENT
@export_group("Text field")
## Border of a text field (its fill is [member background]).
@export var field_border: Color = Color.TRANSPARENT
@export_group("Scrollbar")
## Scrollbar track.
@export var scrollbar_track: Color = Color.TRANSPARENT
## Scrollbar grabber (hovered or dragged: [member primary_pressed]).
@export var scrollbar_grabber: Color = Color.TRANSPARENT
@export_group("Hearts")
## A heart that is left.
@export var heart_full: Color = Color.TRANSPARENT
## A heart that was lost.
@export var heart_empty: Color = Color.TRANSPARENT
@export_group("Board")
## Board frame and grid lines.
@export var grid_line: Color = Color.TRANSPARENT
## Ordinary empty or player-filled cell.
@export var cell: Color = Color.TRANSPARENT
## Given (puzzle-supplied) cell.
@export var cell_given: Color = Color.TRANSPARENT
## Cell sharing a row, column or box with the selected cell.
@export var cell_related: Color = Color.TRANSPARENT
## Selected cell.
@export var cell_selected: Color = Color.TRANSPARENT
## Border of the selected cell.
@export var cell_selected_border: Color = Color.TRANSPARENT
## Pattern highlight (yellow).
@export var cell_highlight: Color = Color.TRANSPARENT
## Border of a highlighted cell.
@export var cell_highlight_border: Color = Color.TRANSPARENT
## Marked cell (drill selection, solver trial).
@export var cell_marked: Color = Color.TRANSPARENT
@export_group("Lesson marks")
## Cell of a framed unit (light tint).
@export var cell_unit: Color = Color.TRANSPARENT
## Fill of a second-group (B) cell.
@export var cell_group_b: Color = Color.TRANSPARENT
## Dashed border of a second-group (B) cell.
@export var cell_group_b_border: Color = Color.TRANSPARENT
## Double border of an examined (X) cell.
@export var cell_group_x_border: Color = Color.TRANSPARENT
## Group letter written in a note slot.
@export var cell_letter: Color = Color.TRANSPARENT
## Solid or dashed outline around a row, column or box.
@export var unit_outline: Color = Color.TRANSPARENT
@export_group("Board digits")
## Given digit (drawn bold).
@export var digit_given: Color = Color.TRANSPARENT
## The player's own digit.
@export var digit_entry: Color = Color.TRANSPARENT
## Digit of a marked cell that is not a given.
@export var digit_marked: Color = Color.TRANSPARENT
## Pencil-mark digit.
@export var note: Color = Color.TRANSPARENT
## Pill behind a highlighted pencil mark (red).
@export var candidate_mark: Color = Color.TRANSPARENT
## Pencil-mark digit on [member candidate_mark].
@export var on_candidate_mark: Color = Color.TRANSPARENT

## Holds the signal behind [method watch] (a static function cannot own a signal).
class _Notifier:
	extends RefCounted
	## Emitted after [method UiPalette.use] changed the palette in use.
	signal palette_changed(palette: UiPalette)


static var _current: UiPalette
static var _notifier: _Notifier = _Notifier.new()


## The palette in use: the one given to [method use], else the one in [constant DEFAULT_PATH].
static func current() -> UiPalette:
	if _current == null:
		_current = load_from(DEFAULT_PATH)
	return _current


## Makes [param palette] the one [method current] returns. Null goes back to the default file.
## When that changes the palette in use, every [method watch] callback is called with it.
static func use(palette: UiPalette) -> void:
	var before: UiPalette = current()
	_current = palette
	var after: UiPalette = current()
	if after != before:
		_notifier.palette_changed.emit(after)


## Calls [param callback] (taking the new [UiPalette]) each time [method use] changes the
## palette in use. Connect a method of a node: the link goes away when the node is freed.
## Watching twice with the same callback does nothing more.
static func watch(callback: Callable) -> void:
	if not _notifier.palette_changed.is_connected(callback):
		_notifier.palette_changed.connect(callback)


## Stops calling [param callback] (see [method watch]).
static func unwatch(callback: Callable) -> void:
	if _notifier.palette_changed.is_connected(callback):
		_notifier.palette_changed.disconnect(callback)


## Loads the palette file at [param path]. Returns null (after push_error) when the
## file is not a palette or leaves a role unset or fully transparent.
static func load_from(path: String) -> UiPalette:
	var palette: UiPalette = load(path) as UiPalette
	if palette == null:
		push_error("Not a palette file: %s" % path)
		return null
	for property: Dictionary in palette.get_property_list():
		if property["type"] == TYPE_COLOR and (palette.get(property["name"]) as Color).a == 0.0:
			push_error("Palette %s does not set the role %s" % [path, property["name"]])
			return null
	return palette
