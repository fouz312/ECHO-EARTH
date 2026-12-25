extends Node
## Loaded automatically. Holds options and key bindings, and saves them.

const PATH := "user://settings.cfg"
const ACTIONS := {
	"move_forward": ["Forward", KEY_W],
	"move_back": ["Back", KEY_S],
	"move_left": ["Left", KEY_A],
	"move_right": ["Right", KEY_D],
	"jump": ["Jump", KEY_SPACE],
	"sprint": ["Sprint", KEY_SHIFT],
}

var sensitivity := 1.0
var invert_y := false
var keys := {}


func _ready() -> void:
	var file := ConfigFile.new()
	file.load(PATH) # A missing file just leaves the defaults.
	sensitivity = file.get_value("camera", "sensitivity", 1.0)
	invert_y = file.get_value("camera", "invert_y", false)
	for action: String in ACTIONS:
		keys[action] = file.get_value("keys", action, ACTIONS[action][1])
		_apply(action)

	InputMap.add_action("pause")
	_add_key("pause", KEY_ESCAPE)
	_add_button("pause", JOY_BUTTON_START)


func set_key(action: String, code: Key) -> void:
	keys[action] = code
	_apply(action)
	save_settings()


func save_settings() -> void:
	var file := ConfigFile.new()
	file.set_value("camera", "sensitivity", sensitivity)
	file.set_value("camera", "invert_y", invert_y)
	for action: String in keys:
		file.set_value("keys", action, keys[action])
	file.save(PATH)


func _apply(action: String) -> void:
	if not InputMap.has_action(action):
		InputMap.add_action(action, 0.2)
	InputMap.action_erase_events(action)
	_add_key(action, keys[action])
	# Game controller: left stick moves, A jumps, left shoulder sprints.
	match action:
		"move_forward": _add_stick(action, JOY_AXIS_LEFT_Y, -1.0)
		"move_back": _add_stick(action, JOY_AXIS_LEFT_Y, 1.0)
		"move_left": _add_stick(action, JOY_AXIS_LEFT_X, -1.0)
		"move_right": _add_stick(action, JOY_AXIS_LEFT_X, 1.0)
		"jump": _add_button(action, JOY_BUTTON_A)
		"sprint": _add_button(action, JOY_BUTTON_LEFT_SHOULDER)


func _add_key(action: String, code: Key) -> void:
	var event := InputEventKey.new()
	event.physical_keycode = code
	InputMap.action_add_event(action, event)


func _add_button(action: String, button: JoyButton) -> void:
	var event := InputEventJoypadButton.new()
	event.button_index = button
	InputMap.action_add_event(action, event)


func _add_stick(action: String, axis: JoyAxis, direction: float) -> void:
	var event := InputEventJoypadMotion.new()
	event.axis = axis
	event.axis_value = direction
	InputMap.action_add_event(action, event)
