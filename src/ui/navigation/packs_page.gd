class_name PacksPage
extends VBoxContainer
## The Packs tab: a header over the [PacksScreen]. While a pack puzzle is open the
## header offers Back (the tab bar is hidden then), which returns to the pack list.
##
## Example:
## [codeblock]
## var page := PacksPage.new()
## page.setup(my_progress, packs_scene)  # before add_child
## add_child(page)
## [/codeblock]

## Emitted when a pack puzzle opens (true) or the pack list comes back (false).
signal playing_changed(playing: bool)

var _header := PageHeader.new()
var _packs: PacksScreen


## Creates the Packs screen from [param packs_scene], showing [param progress]. Call
## once, before the page enters the tree.
func setup(progress: ProgressState, packs_scene: PackedScene) -> void:
	_packs = packs_scene.instantiate() as PacksScreen
	_packs.setup(progress)


func _ready() -> void:
	add_theme_constant_override(&"separation", 0)
	add_child(_header)
	_packs.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_packs.playing_changed.connect(_on_playing_changed)
	_header.back_pressed.connect(_packs.close_pack)
	add_child(_packs)
	_header.set_title(tr("Puzzle packs"))


func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSLATION_CHANGED and is_node_ready():
		_header.set_title(tr("Puzzle packs"))


## The Packs screen.
func screen() -> PacksScreen:
	return _packs


## The header above the Packs screen.
func header() -> PageHeader:
	return _header


## Puts keyboard focus back on the pack last opened (else the first one).
func restore_focus() -> void:
	_packs.restore_focus()


func _on_playing_changed(playing: bool) -> void:
	_header.show_back(playing)
	playing_changed.emit(playing)
