class_name Controls
extends RefCounted
## Which keys and gamepad buttons do what, and their names on screen.

## action -> [key, key name, pad button or -1, pad name]
const BUTTONS := {
	"jump": [KEY_SPACE, "Space", JOY_BUTTON_A, "A"],
	"use": [KEY_E, "E", JOY_BUTTON_X, "X"],
	"down": [KEY_CTRL, "Ctrl", JOY_BUTTON_B, "B"],
	"inventory": [KEY_TAB, "Tab", JOY_BUTTON_Y, "Y"],
	"build": [KEY_B, "B", JOY_BUTTON_DPAD_DOWN, "D-pad down"],
	"study": [KEY_T, "T", JOY_BUTTON_DPAD_RIGHT, "D-pad right"],
	"sprint": [KEY_SHIFT, "Shift", JOY_BUTTON_LEFT_STICK, "press left stick"],
	"pause": [KEY_ESCAPE, "Esc", JOY_BUTTON_START, "Start"],
	# Build mode only.
	"turn": [KEY_R, "R", JOY_BUTTON_Y, "Y"],
	"remove": [KEY_X, "X", JOY_BUTTON_DPAD_LEFT, "D-pad left"],
	"piece_back": [KEY_BRACKETLEFT, "[", JOY_BUTTON_LEFT_SHOULDER, "LB"],
	"piece_next": [KEY_BRACKETRIGHT, "]", JOY_BUTTON_RIGHT_SHOULDER, "RB"],
	"level_cycle": [KEY_NONE, "D-pad up", JOY_BUTTON_DPAD_UP, "D-pad up"],
	# Extras that the screen does not list.
	"camera": [KEY_V, "V", JOY_BUTTON_RIGHT_STICK, "press right stick"],
	"help": [KEY_H, "H", JOY_BUTTON_BACK, "Back"],
	"sound": [KEY_M, "M", -1, ""],
	"save": [KEY_F5, "F5", -1, ""],
	"return": [KEY_BACKSPACE, "Backspace", -1, ""],
	"debug_repair": [KEY_F9, "F9", -1, ""],
}
const KEYS_ONLY := {"level_up": KEY_PAGEUP, "level_down": KEY_PAGEDOWN}
## action -> [key, stick axis, stick direction]
const MOVES := {
	"left": [KEY_A, JOY_AXIS_LEFT_X, -1.0],
	"right": [KEY_D, JOY_AXIS_LEFT_X, 1.0],
	"forward": [KEY_W, JOY_AXIS_LEFT_Y, -1.0],
	"back": [KEY_S, JOY_AXIS_LEFT_Y, 1.0],
	"look_left": [KEY_NONE, JOY_AXIS_RIGHT_X, -1.0],
	"look_right": [KEY_NONE, JOY_AXIS_RIGHT_X, 1.0],
	"look_up": [KEY_NONE, JOY_AXIS_RIGHT_Y, -1.0],
	"look_down": [KEY_NONE, JOY_AXIS_RIGHT_Y, 1.0],
}
const STICK_DEADZONE := 0.2


static func setup() -> void:
	# The engine gives menus no gamepad button to press or to go back.
	for pair: Array in [["ui_accept", JOY_BUTTON_A], ["ui_cancel", JOY_BUTTON_B]]:
		var press := InputEventJoypadButton.new()
		press.button_index = pair[1]
		press.device = -1
		if not InputMap.action_has_event(pair[0], press):
			InputMap.action_add_event(pair[0], press)
	for action: String in BUTTONS:
		var spec: Array = BUTTONS[action]
		if not _add(action):
			continue
		if spec[0] != KEY_NONE:
			_add_key(action, spec[0])
		if action == "inventory":
			_add_key(action, KEY_I)
		if spec[2] >= 0:
			var button := InputEventJoypadButton.new()
			button.button_index = spec[2]
			button.device = -1
			InputMap.action_add_event(action, button)
	for action: String in KEYS_ONLY:
		if _add(action):
			_add_key(action, KEYS_ONLY[action])
	for action: String in MOVES:
		var spec: Array = MOVES[action]
		if not _add(action):
			continue
		InputMap.action_set_deadzone(action, STICK_DEADZONE)
		if spec[0] != KEY_NONE:
			_add_key(action, spec[0])
		var motion := InputEventJoypadMotion.new()
		motion.axis = spec[1]
		motion.axis_value = spec[2]
		motion.device = -1
		InputMap.action_add_event(action, motion)


## The name of the key or button for an action.
static func label(action: String, pad: bool) -> String:
	var spec: Array = BUTTONS[action]
	return spec[3] if pad and spec[2] >= 0 else spec[1]


## Put the names of the keys or buttons into a text with "{use}" and so on.
static func fill(text: String, pad: bool) -> String:
	var names := {}
	for action: String in BUTTONS:
		names[action] = label(action, pad)
	return text.format(names)


static func help_text(pad: bool) -> String:
	if pad:
		return "Left stick move, right stick look, press left stick sprint\n" \
			+ "A jump (hold to glide), B dive, X interact\n" \
			+ "Y inventory, D-pad down build, D-pad right scan\n" \
			+ "Start menu. Back hides this text."
	return "WASD move, mouse look, Shift sprint\n" \
		+ "Space jump (hold to glide), Ctrl dive, E interact\n" \
		+ "Tab inventory, B build, T scan\n" \
		+ "Esc menu. H hides this text."


static func _add(action: String) -> bool:
	if InputMap.has_action(action):
		return false
	InputMap.add_action(action)
	return true


static func _add_key(action: String, key: Key) -> void:
	var event := InputEventKey.new()
	event.physical_keycode = key
	InputMap.action_add_event(action, event)
