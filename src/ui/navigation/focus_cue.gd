class_name FocusCue
extends Node
## Remembers whether the player last used a keyboard or gamepad, or touch or mouse, so
## that focus given by script shows its ring only to keyboard and gamepad players.
## The [MainNavigator] adds one to see the input; screens pass [method is_hidden] to
## [method Control.grab_focus]. Hidden focus is still focus: keys act on it, and the
## engine shows the ring on the first navigation.
##
## Example: [code]button.grab_focus.call_deferred(FocusCue.is_hidden())[/code]

## How far a stick must move to count as gamepad use (ignores drift).
const STICK_THRESHOLD: float = 0.5

## False until a key or gamepad input arrives, and again after touch or mouse input.
static var _keys_last: bool = false


## True when script-given focus should not draw its ring.
static func is_hidden() -> bool:
	return not _keys_last


# A new navigator starts as a fresh launch does: nothing pressed yet.
func _enter_tree() -> void:
	_keys_last = false


func _input(event: InputEvent) -> void:
	if event is InputEventKey or event is InputEventJoypadButton \
			or (event is InputEventJoypadMotion and absf(event.axis_value) >= STICK_THRESHOLD):
		_keys_last = true
	elif event is InputEventMouseButton or event is InputEventScreenTouch:
		_keys_last = false
