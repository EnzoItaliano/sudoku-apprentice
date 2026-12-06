class_name SkillPathScreen
extends Control
## The Learn tab (stories 006 and 043): XP and streak above a scrollable winding path
## of the techniques from the technique data file, each locked / available / completed.
## Tapping an available or completed node asks for its lesson; tapping a locked one
## shows why in a banner at the bottom.
##
## Progress lives in a [ProgressState]; this screen only displays it. Navigation is the
## [MainNavigator]'s: it answers [signal lesson_requested].
##
## The path opens scrolled to the first technique still to be finished and from then on
## stays where the player left it.
##
## Example:
## [codeblock]
## var screen: SkillPathScreen = preload("res://src/ui/path/skill_path_screen.tscn").instantiate()
## screen.setup(my_progress)  # optional; before add_child
## screen.lesson_requested.connect(open_lesson)
## add_child(screen)
## [/codeblock]

## Emitted when the player taps an unlocked node.
signal lesson_requested(technique_id: String)

@export_group("Data")
## Technique ladder file: path order and names come from here.
@export_file("*.json") var techniques_path: String = TechniqueDetector.DEFAULT_TECHNIQUES_PATH

@export_group("Style")
## XP and streak number font size.
@export var stat_value_font_size: int = 28
## XP and streak caption font size.
@export var stat_caption_font_size: int = 17
## Height of an XP or streak card, in pixels.
@export var stat_card_height: float = 72.0
## Space around the cards, in pixels: sides.
@export var header_side_margin: int = 20
## Space around the cards, in pixels: top and bottom.
@export var header_vertical_margin: int = 16
## Gap between the cards, in pixels.
@export var card_gap: int = 16
## Space inside a card, left of its icon, in pixels.
@export var card_padding: int = 18
## Corner radius of the cards, in pixels.
@export var corner_radius: int = 18
## Width of the path's scrollbar, in pixels.
@export var scrollbar_width: int = 8
## Message banner font size.
@export var message_font_size: int = 18
## Height of the message banner, in pixels.
@export var banner_height: float = 56.0
## Height of the line along the top of the banner, in pixels.
@export var banner_edge_width: int = 3

@export_group("Touch")
## Pixels a touch or mouse drag must move before the list scrolls instead of tapping.
@export var scroll_deadzone: int = 12
## A press that scrolled the list by more than this many pixels is a scroll, not a tap.
@export var tap_scroll_tolerance: int = 4

## The progress being displayed. Null before ready unless set via [method setup].
var progress: ProgressState

var _palette: UiPalette = UiPalette.current()
var _ids: Array[String] = []
var _names: Dictionary = {}
var _last_id: String = ""
## Scroll position when the current press started; negative when there is no press.
var _press_scroll: int = -1
## True until the first scroll to the current node has been done.
var _opening: bool = true
var _exit_focus: Control

@onready var _scroll: ScrollContainer = %Scroll
@onready var _path: LessonPath = %Path
@onready var _banner: PanelContainer = %Banner
@onready var _message: Label = %Message


## Supplies the progress to display (for tests and the save story). Call before
## the screen enters the tree, or any time to swap it and refresh.
func setup(new_progress: ProgressState) -> void:
	if progress != null and progress.progress_changed.is_connected(refresh):
		progress.progress_changed.disconnect(refresh)
	progress = new_progress
	if is_node_ready():
		_connect_progress()
		refresh()


## The path node button for [param technique_id] (null if unknown).
func node_button(technique_id: String) -> PathNode:
	var index: int = _ids.find(technique_id)
	return _path.node_at(index) if index >= 0 else null


## Redraws XP, streak and node states from the progress (a new day changes the streak).
func refresh() -> void:
	if progress == null or _ids.is_empty() or not is_node_ready():
		return
	%XpValue.text = str(progress.xp)
	# Streak comes from current_streak() so a missed day reads 0 (the progress clock).
	%StreakValue.text = str(progress.current_streak())
	for i: int in _ids.size():
		var status: ProgressState.Status = progress.status(_ids[i])
		var state: String
		match status:
			ProgressState.Status.COMPLETED:
				state = tr("Completed")
			ProgressState.Status.AVAILABLE:
				state = tr("Available")
			_:
				state = tr("Locked")
		var technique_name: String = _names[_ids[i]]
		_path.node_at(i).show_technique(i + 1, tr(technique_name), state, status)
		_path.set_open(i, status != ProgressState.Status.LOCKED)


## Shows [param text] (already translated) in the banner at the bottom.
func show_message(text: String) -> void:
	_message.text = text
	_banner.visible = not text.is_empty()


## Hides the banner.
func clear_message() -> void:
	show_message("")


## The node keyboard focus belongs on: the one last opened (else the current one) when
## it is on screen, otherwise the first node that is, so focusing never scrolls the path.
## Null when there are no nodes.
func focus_target() -> PathNode:
	if _ids.is_empty():
		return null
	var wanted: int = _ids.find(_last_id if not _last_id.is_empty() else _current_id())
	if _is_on_screen(wanted):
		return _path.node_at(wanted)
	for i: int in _ids.size():
		if _is_on_screen(i):
			return _path.node_at(i)
	return _path.node_at(wanted)


## Gives keyboard focus to [method focus_target] without moving the path. Before the
## first scroll has been done, that scroll takes care of the focus.
func restore_focus() -> void:
	if not _opening:
		_grab_target.call_deferred()


## Sets the control that keyboard Down reaches from the last node.
func set_exit_focus(control: Control) -> void:
	_exit_focus = control
	if is_node_ready():
		_link_focus()


func _ready() -> void:
	_palette = UiPalette.current()
	_apply_style()
	UiPalette.watch(_on_palette_changed)
	var detector: TechniqueDetector = TechniqueDetector.from_file(techniques_path)
	if detector == null:
		push_error("Technique list could not be loaded")
		return
	for entry: Dictionary in detector.techniques:
		_ids.append(entry["id"])
		_names[entry["id"]] = entry["name"]
	if progress == null:
		progress = ProgressState.new(_ids)
	_build_nodes()
	_connect_progress()
	refresh()
	_open_at_current()


func _notification(what: int) -> void:
	# Text set in code is re-applied when the language changes.
	if what == NOTIFICATION_TRANSLATION_CHANGED and is_node_ready():
		_apply_texts()
		clear_message()  # a shown message is in the old language
		refresh()


# Centres the path on the current node once it has a size, then focuses that node.
func _open_at_current() -> void:
	await get_tree().process_frame
	while not is_visible_in_tree():
		await visibility_changed
		await get_tree().process_frame
	var index: int = _ids.find(_current_id())
	_scroll.scroll_vertical = roundi(_path.node_center(index).y - _scroll.size.y / 2.0)
	_opening = false
	_grab_target()


# The first technique still to be finished; the last one when all are completed.
func _current_id() -> String:
	for id: String in _ids:
		if progress.status(id) == ProgressState.Status.AVAILABLE:
			return id
	return _ids.back()


func _is_on_screen(index: int) -> bool:
	var center: float = _path.node_center(index).y - _scroll.scroll_vertical
	return center >= 0.0 and center <= _scroll.size.y


func _grab_target() -> void:
	var target: PathNode = focus_target()
	if target == null or not is_visible_in_tree():
		return
	_scroll.follow_focus = false
	target.grab_focus(FocusCue.is_hidden())
	_scroll.follow_focus = true


func _connect_progress() -> void:
	if not progress.progress_changed.is_connected(refresh):
		progress.progress_changed.connect(refresh)


func _build_nodes() -> void:
	_path.build(_ids.size())
	for i: int in _ids.size():
		var node: PathNode = _path.node_at(i)
		node.button_down.connect(_on_node_down)
		node.pressed.connect(_on_node_pressed.bind(_ids[i]))
	_link_focus()


# Up and Down walk the path in order, whatever the zigzag puts nearest.
func _link_focus() -> void:
	for i: int in _ids.size():
		var node: PathNode = _path.node_at(i)
		var previous: Control = _path.node_at(maxi(i - 1, 0))
		var next: Control = _path.node_at(i + 1) if i + 1 < _ids.size() else _exit_focus
		node.focus_neighbor_top = node.get_path_to(previous)
		node.focus_neighbor_bottom = node.get_path_to(next if next != null else node)
		node.focus_neighbor_left = node.get_path_to(node)
		node.focus_neighbor_right = node.get_path_to(node)


func _on_node_down() -> void:
	_press_scroll = _scroll.scroll_vertical


func _on_node_pressed(id: String) -> void:
	var scrolled: bool = _press_scroll >= 0 and absi(_scroll.scroll_vertical - _press_scroll) > tap_scroll_tolerance
	_press_scroll = -1
	if scrolled:
		return
	if progress.status(id) == ProgressState.Status.LOCKED:
		var index: int = _ids.find(id)
		var blocker: String = _names[_ids[maxi(index - 1, 0)]]
		show_message(tr("Locked. Finish \"%s\" first.") % tr(blocker))
		return
	clear_message()
	_last_id = id
	lesson_requested.emit(id)


# Re-colors the page in place: the scroll position and the shown message stay.
func _on_palette_changed(palette: UiPalette) -> void:
	_palette = palette
	_apply_style()


func _apply_style() -> void:
	%Background.color = _palette.background
	_apply_texts()
	%Header.add_theme_stylebox_override(&"panel", UiStyle.flat_box(_palette.header, 0))
	for side: StringName in [&"margin_left", &"margin_right"]:
		%HeaderMargin.add_theme_constant_override(side, header_side_margin)
	for side: StringName in [&"margin_top", &"margin_bottom"]:
		%HeaderMargin.add_theme_constant_override(side, header_vertical_margin)
	%Cards.add_theme_constant_override(&"separation", card_gap)
	var card := UiStyle.flat_box(_palette.surface, corner_radius)
	card.content_margin_left = card_padding
	for panel: PanelContainer in [%XpCard, %StreakCard]:
		panel.custom_minimum_size.y = stat_card_height
		panel.add_theme_stylebox_override(&"panel", card)
	for icon: LineIcon in [%XpIcon, %StreakIcon]:
		icon.color = _palette.primary
	var bold: Font = UiStyle.bold_font(get_theme_default_font())
	for value: Label in [%XpValue, %StreakValue]:
		value.add_theme_font_override(&"font", bold)
		value.add_theme_font_size_override(&"font_size", stat_value_font_size)
		value.add_theme_color_override(&"font_color", _palette.text)
	for caption: Label in [%XpCaption, %StreakCaption]:
		caption.add_theme_font_size_override(&"font_size", stat_caption_font_size)
		caption.add_theme_color_override(&"font_color", _palette.muted_text)
	var banner := UiStyle.flat_box(_palette.surface, 0)
	banner.border_width_top = banner_edge_width
	banner.border_color = _palette.surface_edge
	_banner.add_theme_stylebox_override(&"panel", banner)
	_banner.custom_minimum_size.y = banner_height
	_message.add_theme_font_size_override(&"font_size", message_font_size)
	_message.add_theme_color_override(&"font_color", _palette.error_text)
	_scroll.scroll_deadzone = scroll_deadzone
	_scroll.follow_focus = true
	UiStyle.style_scrollbar(_scroll.get_v_scroll_bar(), _palette.scrollbar_track,
			_palette.scrollbar_grabber, _palette.primary_pressed, scrollbar_width)


# Texts that do not change with progress; called again on a language change.
func _apply_texts() -> void:
	%XpCaption.text = tr("XP")
	%StreakCaption.text = tr("Streak")
