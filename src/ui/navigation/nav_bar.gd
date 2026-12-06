class_name NavBar
extends Control
## The bottom tab bar (story 043): Learn, Daily, Packs, Solver, Settings. It only shows
## which tab is current and reports presses; [MainNavigator] does the switching.
##
## Example:
## [codeblock]
## bar.tab_pressed.connect(func(tab: NavBar.Tab) -> void: show_tab(tab))
## bar.set_current(NavBar.Tab.LEARN)
## [/codeblock]

## Emitted when the player presses a tab.
signal tab_pressed(tab: Tab)

## The tabs, left to right.
enum Tab { LEARN, DAILY, PACKS, SOLVER, SETTINGS }

## Height of the bar; at least [constant BoardView.MIN_TAP_SIZE].
@export var bar_height: float = 88.0
## Height of the line along the top of the bar, in pixels.
@export var edge_height: float = 2.0

var _palette: UiPalette = UiPalette.current()
var _buttons: Array[NavButton] = []


func _ready() -> void:
	custom_minimum_size.y = maxf(bar_height, BoardView.MIN_TAP_SIZE)
	offset_top = offset_bottom - custom_minimum_size.y
	var row := HBoxContainer.new()
	row.add_theme_constant_override(&"separation", 0)
	row.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(row)
	var icons: Array[LineIcon.Kind] = [LineIcon.Kind.LEARN, LineIcon.Kind.DAILY,
			LineIcon.Kind.PACKS, LineIcon.Kind.SOLVER, LineIcon.Kind.SETTINGS]
	for tab: int in Tab.values():
		var button := NavButton.new(icons[tab])
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		button.pressed.connect(tab_pressed.emit.bind(tab))
		row.add_child(button)
		_buttons.append(button)
	# Left and right stay inside the bar.
	for i: int in _buttons.size():
		var button: NavButton = _buttons[i]
		button.focus_neighbor_left = button.get_path_to(_buttons[maxi(i - 1, 0)])
		button.focus_neighbor_right = button.get_path_to(_buttons[mini(i + 1, _buttons.size() - 1)])
		button.focus_neighbor_bottom = button.get_path_to(button)
	_apply_texts()
	_palette = UiPalette.current()
	UiPalette.watch(_on_palette_changed)


func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSLATION_CHANGED and is_node_ready():
		_apply_texts()


func _on_palette_changed(palette: UiPalette) -> void:
	_palette = palette
	queue_redraw()


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), _palette.surface)
	draw_rect(Rect2(0, 0, size.x, edge_height), _palette.surface_edge)


## The button of [param tab].
func button(tab: Tab) -> NavButton:
	return _buttons[tab]


## Marks [param tab] as the current one.
func set_current(tab: Tab) -> void:
	for i: int in _buttons.size():
		_buttons[i].set_current(i == tab)


func _apply_texts() -> void:
	var labels: Array[String] = [tr("Learn"), tr("Daily"), tr("Packs"), tr("Solver"), tr("Settings")]
	for i: int in _buttons.size():
		_buttons[i].set_label(labels[i])
