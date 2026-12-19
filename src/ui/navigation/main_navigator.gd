class_name MainNavigator
extends Control
## The app's navigation (story 043): one page per tab above the [NavBar], and a
## [FlowHost] for lessons, drills and the daily puzzle, all inside the phone's safe area.
##
## It is in one of two states: browsing a tab, or in a flow that returns to the tab it
## was opened from. Pages are created on first visit and then only hidden, so each one
## keeps its state (the lesson path keeps its scroll position). The tab bar is hidden
## during a flow and while a pack puzzle is open.
##
## Back (Esc, gamepad B, Android Back): leaves the flow, the pack puzzle or the picture
## import; else goes to Learn; on Learn only Android Back does something, it asks to
## leave the app through [signal exit_requested].
##
## Example:
## [codeblock]
## var navigator: MainNavigator = preload("res://src/ui/navigation/main_navigator.tscn").instantiate()
## navigator.setup(progress, settings, SettingsStore.load_language_entries(path))  # before add_child
## add_child(navigator)
## navigator.show_tab(NavBar.Tab.PACKS)
## [/codeblock]
##
## Given settings, it also owns the [AppTheme] that applies the theme choice (story 044):
## [method setup] applies it at once, before any page is created.

## Emitted when Android Back is pressed on the Learn tab: the app should close.
signal exit_requested

@export_group("Scenes")
## Scene shown as the Learn tab, unless one is given to [method setup].
@export_file("*.tscn") var path_scene_path: String = "res://src/ui/path/skill_path_screen.tscn"
## Scene shown as the Daily tab.
@export_file("*.tscn") var daily_scene_path: String = "res://src/ui/daily/daily_screen.tscn"
## Scene shown in the Packs tab.
@export_file("*.tscn") var packs_scene_path: String = "res://src/ui/packs/packs_screen.tscn"
## Scene shown as the Solver tab.
@export_file("*.tscn") var solver_scene_path: String = "res://src/ui/solver/solver_screen.tscn"
## Scene shown as the Settings tab.
@export_file("*.tscn") var settings_scene_path: String = "res://src/ui/settings/settings_screen.tscn"

var _palette: UiPalette = UiPalette.current()
var _progress: ProgressState
var _settings: SettingsState
var _language_entries: Array[Dictionary] = []
var _pages: Dictionary = {}
var _tab: NavBar.Tab = NavBar.Tab.LEARN
## Left, top, right, bottom, in canvas units.
var _insets: Vector4 = Vector4.ZERO
var _focus_cue: FocusCue
## True once [method set_safe_insets] replaced the display's own safe area.
var _insets_injected: bool = false
var _app_theme: AppTheme

@onready var _top_fill: ColorRect = %TopFill
@onready var _bottom_fill: ColorRect = %BottomFill
@onready var _safe: Control = %Safe
@onready var _page_host: Control = %Pages
@onready var _flow: FlowHost = %Flow
@onready var _bar: NavBar = %NavBar


## Supplies what the pages show. Call before the navigator enters the tree.
## [param learn_page] is an already created Learn page (not yet in the tree); without
## it one is created from [member path_scene_path]. Without [param settings] the
## Settings tab cannot be opened and the palette in use is left as it is; with them the
## saved theme is applied here and followed from then on.
func setup(progress: ProgressState, settings: SettingsState = null,
		language_entries: Array[Dictionary] = [], learn_page: SkillPathScreen = null) -> void:
	_progress = progress
	_settings = settings
	_language_entries = language_entries
	if settings != null and _app_theme == null:
		_app_theme = AppTheme.new(settings)
		_app_theme.apply()
	if learn_page != null:
		_pages[NavBar.Tab.LEARN] = learn_page


func _ready() -> void:
	_palette = UiPalette.current()
	%Background.color = _palette.background
	UiPalette.watch(_on_palette_changed)
	if _app_theme != null:
		add_child(_app_theme)
	var path: SkillPathScreen = _pages.get(NavBar.Tab.LEARN) as SkillPathScreen
	if path == null:
		path = (load(path_scene_path) as PackedScene).instantiate() as SkillPathScreen
		_pages[NavBar.Tab.LEARN] = path
	if _progress != null:
		path.setup(_progress)
	path.lesson_requested.connect(open_lesson)
	_add_page(path)
	_progress = path.progress  # the page makes a fresh one when none was supplied
	_flow.setup(_progress)
	_flow.finished.connect(_on_flow_finished)
	_bar.tab_pressed.connect(show_tab)
	path.set_exit_focus(_bar.button(NavBar.Tab.LEARN))
	_bar.button(NavBar.Tab.LEARN).focus_entered.connect(_on_learn_button_focused)
	get_viewport().size_changed.connect(_update_safe_area)
	_update_safe_area()
	# Added last, so it sees input before a page or flow can consume it.
	_focus_cue = FocusCue.new()
	add_child(_focus_cue)
	show_tab(NavBar.Tab.LEARN)


func _notification(what: int) -> void:
	if what == NOTIFICATION_PREDELETE and _app_theme != null and _app_theme.get_parent() == null:
		_app_theme.free()  # set up but never added to the tree: not freed with the navigator
		return
	if not is_node_ready():
		return
	if what == NOTIFICATION_WM_GO_BACK_REQUEST:
		if not handle_back():
			exit_requested.emit()
	elif what == NOTIFICATION_APPLICATION_RESUMED or what == NOTIFICATION_APPLICATION_FOCUS_IN:
		# The day may have changed while the app was away.
		_refresh_page()
		_update_safe_area()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed(&"back") and handle_back():
		get_viewport().set_input_as_handled()


## Switches to [param tab]. Returns false (nothing happens) during a flow or a pack
## puzzle, or when the tab's page cannot be created.
func show_tab(tab: NavBar.Tab) -> bool:
	if _flow.is_open() or _is_playing_pack():
		return false
	var page: Control = _ensure_page(tab)
	if page == null:
		return false
	if tab != _tab:
		_clear_message()
	_tab = tab
	for other: Control in _pages.values():
		other.visible = other == page
	_bar.set_current(tab)
	_update_chrome()
	_refresh_page()
	_restore_focus()
	return true


## The tab being shown (during a flow: the tab it will return to).
func current_tab() -> NavBar.Tab:
	return _tab


## True while a lesson, drill session or daily puzzle covers the tabs.
func is_in_flow() -> bool:
	return _flow.is_open()


## Opens the lesson (then the drills) of [param technique_id] over the current tab.
func open_lesson(technique_id: String) -> void:
	if _flow.is_open():
		return
	_enter_flow()
	_flow.open_lesson(technique_id)
	_update_chrome()


## Opens today's daily challenge puzzle over the current tab.
func open_daily() -> void:
	if _flow.is_open():
		return
	_enter_flow()
	_flow.open_daily()
	_update_chrome()


## Opens today's daily drill over the current tab.
func open_daily_drill() -> void:
	if _flow.is_open():
		return
	_enter_flow()
	_flow.open_daily_drill()
	_update_chrome()


## One step back (see the class description). Returns false when there is nothing to
## go back from: browsing the Learn tab.
func handle_back() -> bool:
	if _flow.is_open():
		_flow.close()
		return true
	if _is_playing_pack():
		return packs_page().screen().close_pack()
	if _tab == NavBar.Tab.SOLVER and solver_screen().close_picture_import():
		return true
	if _tab != NavBar.Tab.LEARN:
		return show_tab(NavBar.Tab.LEARN)
	return false


## Keeps the app [param insets] (left, top, right, bottom, in canvas units) away from
## the window's edges, instead of the display's safe area.
func set_safe_insets(insets: Vector4) -> void:
	_insets_injected = true
	_apply_insets(insets)


## The tab bar.
func nav_bar() -> NavBar:
	return _bar


## The theme applier made by [method setup] (null without settings).
func app_theme() -> AppTheme:
	return _app_theme


## The host of lessons, drills and the daily puzzle.
func flow_host() -> FlowHost:
	return _flow


## The Learn page.
func path_screen() -> SkillPathScreen:
	return _pages.get(NavBar.Tab.LEARN) as SkillPathScreen


## The Daily page (null until first visited).
func daily_screen() -> DailyScreen:
	return _pages.get(NavBar.Tab.DAILY) as DailyScreen


## The Packs page (null until first visited).
func packs_page() -> PacksPage:
	return _pages.get(NavBar.Tab.PACKS) as PacksPage


## The Solver page (null until first visited).
func solver_screen() -> SolverScreen:
	return _pages.get(NavBar.Tab.SOLVER) as SolverScreen


## The Settings page (null until first visited).
func settings_screen() -> SettingsScreen:
	return _pages.get(NavBar.Tab.SETTINGS) as SettingsScreen


func _ensure_page(tab: NavBar.Tab) -> Control:
	if _pages.has(tab):
		return _pages[tab]
	var page: Control
	match tab:
		NavBar.Tab.DAILY:
			var daily: DailyScreen = (load(daily_scene_path) as PackedScene).instantiate() as DailyScreen
			daily.setup(_progress)
			daily.start_requested.connect(open_daily)
			daily.drill_requested.connect(open_daily_drill)
			page = daily
		NavBar.Tab.PACKS:
			var packs := PacksPage.new()
			packs.setup(_progress, load(packs_scene_path) as PackedScene)
			packs.playing_changed.connect(_update_chrome.unbind(1))
			page = packs
		NavBar.Tab.SOLVER:
			page = (load(solver_scene_path) as PackedScene).instantiate() as SolverScreen
		NavBar.Tab.SETTINGS:
			if _settings == null:
				push_error("The navigator was given no settings to show")
				return null
			var screen: SettingsScreen = (load(settings_scene_path) as PackedScene).instantiate() as SettingsScreen
			screen.setup(_settings, _language_entries)
			screen.show_back_button = false
			screen.back_requested.connect(show_tab.bind(NavBar.Tab.LEARN))
			page = screen
	_pages[tab] = page
	_add_page(page)
	return page


# Pages end above the tab bar. Each is sized on its own, so hiding the bar for one
# page never resizes another (a taller lesson path would lose its scroll position).
func _add_page(page: Control) -> void:
	page.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	page.offset_bottom = -_bar.custom_minimum_size.y
	_page_host.add_child(page)


func _enter_flow() -> void:
	_clear_message()
	_page_host.visible = false
	_flow.visible = true


func _on_flow_finished(message: String) -> void:
	_flow.visible = false
	_page_host.visible = true
	_update_chrome()
	_refresh_page()
	if not message.is_empty():
		var page: Control = _pages[_tab]
		if page is SkillPathScreen:
			(page as SkillPathScreen).show_message(message)
		elif page is DailyScreen:
			(page as DailyScreen).show_message(message)
	_restore_focus()


func _is_playing_pack() -> bool:
	return _tab == NavBar.Tab.PACKS and packs_page() != null and packs_page().screen().is_playing()


# Shows or hides the tab bar and colors the bands outside the safe area like what
# they touch.
func _update_chrome() -> void:
	_bar.visible = not (_flow.is_open() or _is_playing_pack())
	var packs: PacksPage = packs_page()
	if packs != null:
		packs.offset_bottom = 0.0 if packs.screen().is_playing() else -_bar.custom_minimum_size.y
	_top_fill.color = _palette.surface if _tab == NavBar.Tab.SOLVER and not _flow.is_open() \
			else _palette.header
	_bottom_fill.color = _palette.surface if _bar.visible else _palette.background


# Pages, the bar and the flow re-color themselves; this colors the shell around them.
func _on_palette_changed(palette: UiPalette) -> void:
	_palette = palette
	%Background.color = _palette.background
	_update_chrome()


func _refresh_page() -> void:
	var page: Control = _pages.get(_tab) as Control
	if page is SkillPathScreen:
		(page as SkillPathScreen).refresh()
	elif page is DailyScreen:
		(page as DailyScreen).refresh()


func _restore_focus() -> void:
	# Each page type has its own idea of where focus belongs.
	_pages[_tab].restore_focus()


func _clear_message() -> void:
	var page: Control = _pages.get(_tab) as Control
	if page is SkillPathScreen:
		(page as SkillPathScreen).clear_message()
	elif page is DailyScreen:
		(page as DailyScreen).clear_message()


# Up from the Learn tab goes to a node that is on screen, so the path does not jump.
# On other tabs the nodes are hidden and Up is left to the engine.
func _on_learn_button_focused() -> void:
	var button: NavButton = _bar.button(NavBar.Tab.LEARN)
	var target: Control = path_screen().focus_target() if _tab == NavBar.Tab.LEARN else null
	button.focus_neighbor_top = button.get_path_to(target) if target != null else NodePath()


func _update_safe_area() -> void:
	if not _insets_injected:
		_apply_insets(SafeArea.current(get_window()))


func _apply_insets(insets: Vector4) -> void:
	_insets = insets
	_safe.offset_left = insets.x
	_safe.offset_top = insets.y
	_safe.offset_right = -insets.z
	_safe.offset_bottom = -insets.w
	_top_fill.offset_left = insets.x
	_top_fill.offset_right = -insets.z
	_top_fill.offset_bottom = insets.y
	_bottom_fill.offset_left = insets.x
	_bottom_fill.offset_right = -insets.z
	_bottom_fill.offset_top = -insets.w
