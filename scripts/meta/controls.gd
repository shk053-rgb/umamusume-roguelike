extends Node
## Autoload "Controls": the input actions (keyboard, gamepad), what they are called on the
## controls page, and whether to show on-screen touch buttons.
## Actions: stride, lane_up, lane_down, spurt, advance, backlog, pause.

## [action, label, keyboard text, gamepad text]
const TABLE := [
	["stride", "Stride / advance text", "Space, F, Enter, click, tap the notes", "A or X"],
	["lane_up", "Lane up", "W, Up", "D-pad up or LB"],
	["lane_down", "Lane down", "S, Down", "D-pad down or RB"],
	["spurt", "Spurt (hold)", "J, Shift", "RT or B"],
	["backlog", "Story backlog", "L, mouse wheel up", "Y"],
	["pause", "Pause", "Esc, P", "Start"],
]

var force_touch: bool = false ## tests and the "On" setting


func _ready() -> void:
	get_tree().root.theme = MangaTheme.build() ## ink-and-paper look for every screen
	_key("stride", [KEY_SPACE, KEY_F, KEY_ENTER])
	_key("lane_up", [KEY_W, KEY_UP])
	_key("lane_down", [KEY_S, KEY_DOWN])
	_key("spurt", [KEY_J, KEY_SHIFT])
	_key("advance", [KEY_SPACE, KEY_ENTER])
	_key("backlog", [KEY_L])
	_key("pause", [KEY_ESCAPE, KEY_P])
	_pad("stride", JOY_BUTTON_A)
	_pad("stride", JOY_BUTTON_X)
	_pad("advance", JOY_BUTTON_A)
	_pad("lane_up", JOY_BUTTON_DPAD_UP)
	_pad("lane_down", JOY_BUTTON_DPAD_DOWN)
	_pad("lane_up", JOY_BUTTON_LEFT_SHOULDER)
	_pad("lane_down", JOY_BUTTON_RIGHT_SHOULDER)
	_pad("spurt", JOY_BUTTON_B)
	_pad("backlog", JOY_BUTTON_Y)
	_pad("pause", JOY_BUTTON_START)
	var rt := InputEventJoypadMotion.new()
	rt.axis = JOY_AXIS_TRIGGER_RIGHT
	rt.axis_value = 1.0
	InputMap.action_add_event("spurt", rt)


func _add(action: String) -> void:
	if not InputMap.has_action(action):
		InputMap.add_action(action, 0.5)


func _key(action: String, keys: Array) -> void:
	_add(action)
	for k: int in keys:
		var e := InputEventKey.new()
		e.physical_keycode = k as Key
		InputMap.action_add_event(action, e)


func _pad(action: String, button: int) -> void:
	_add(action)
	var e := InputEventJoypadButton.new()
	e.button_index = button as JoyButton
	InputMap.action_add_event(action, e)


## Touch buttons show on touch devices (setting "auto"), or always ("on") or never ("off").
func touch_enabled() -> bool:
	var mode: String = Audio.settings.get("touch", "auto")
	if mode == "on" or force_touch:
		return true
	return mode == "auto" and DisplayServer.is_touchscreen_available()


func gamepad_connected() -> bool:
	return not Input.get_connected_joypads().is_empty()
