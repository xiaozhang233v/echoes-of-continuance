extends RefCounted

const KEYS := {&"ui_up": KEY_W, &"ui_down": KEY_S}
var _bindings: Dictionary[StringName, InputEventKey] = {}


func enable() -> void:
	for action: StringName in KEYS:
		var binding := InputEventKey.new()
		binding.physical_keycode = KEYS[action]
		if not InputMap.action_has_event(action, binding):
			InputMap.action_add_event(action, binding)
			_bindings[action] = binding


func disable() -> void:
	for action: StringName in _bindings:
		InputMap.action_erase_event(action, _bindings[action])
	_bindings.clear()
