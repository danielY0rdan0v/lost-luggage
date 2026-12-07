class_name LocalInput
extends Node
## Reads keyboard, mouse and gamepad into a PlayerInput.
## Input actions are registered in code so project.godot stays readable.

const MOUSE_SENSITIVITY := 0.0025
const STICK_SENSITIVITY := 2.6

var enabled := true
var _look := Vector2.ZERO


static func ensure_actions() -> void:
	_add("move_left", [KEY_A, KEY_LEFT], [], [[JOY_AXIS_LEFT_X, -1.0]])
	_add("move_right", [KEY_D, KEY_RIGHT], [], [[JOY_AXIS_LEFT_X, 1.0]])
	_add("move_forward", [KEY_W, KEY_UP], [], [[JOY_AXIS_LEFT_Y, -1.0]])
	_add("move_back", [KEY_S, KEY_DOWN], [], [[JOY_AXIS_LEFT_Y, 1.0]])
	_add("look_left", [], [], [[JOY_AXIS_RIGHT_X, -1.0]])
	_add("look_right", [], [], [[JOY_AXIS_RIGHT_X, 1.0]])
	_add("look_up", [], [], [[JOY_AXIS_RIGHT_Y, -1.0]])
	_add("look_down", [], [], [[JOY_AXIS_RIGHT_Y, 1.0]])
	_add("sprint", [KEY_SHIFT], [JOY_BUTTON_LEFT_STICK], [])
	_add("jump", [KEY_SPACE], [JOY_BUTTON_A], [])
	_add("interact", [KEY_E], [JOY_BUTTON_X], [], [MOUSE_BUTTON_LEFT])
	_add("throw", [KEY_F], [JOY_BUTTON_B], [], [MOUSE_BUTTON_RIGHT])
	_add("start_day", [KEY_ENTER, KEY_KP_ENTER], [JOY_BUTTON_START], [])
	_add("pause", [KEY_ESCAPE, KEY_TAB], [JOY_BUTTON_BACK], [])
	_add("toggle_fps", [KEY_F3], [], [])


static func _add(action: StringName, keys: Array, buttons: Array, axes: Array, mouse: Array = []) -> void:
	if InputMap.has_action(action):
		return
	InputMap.add_action(action, 0.2)
	for k: Key in keys:
		var ev := InputEventKey.new()
		ev.physical_keycode = k
		InputMap.action_add_event(action, ev)
	for b: JoyButton in buttons:
		var ev := InputEventJoypadButton.new()
		ev.button_index = b
		InputMap.action_add_event(action, ev)
	for a: Array in axes:
		var ev := InputEventJoypadMotion.new()
		ev.axis = a[0]
		ev.axis_value = a[1]
		InputMap.action_add_event(action, ev)
	for m: MouseButton in mouse:
		var ev := InputEventMouseButton.new()
		ev.button_index = m
		InputMap.action_add_event(action, ev)


func _unhandled_input(event: InputEvent) -> void:
	if enabled and event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		_look += (event as InputEventMouseMotion).screen_relative * MOUSE_SENSITIVITY


func poll_into(state: PlayerInput, delta: float) -> void:
	if not enabled:
		state.move = Vector2.ZERO
		_look = Vector2.ZERO
		return
	state.move = Input.get_vector("move_left", "move_right", "move_forward", "move_back")
	state.sprint = Input.is_action_pressed("sprint")
	var stick := Input.get_vector("look_left", "look_right", "look_up", "look_down")
	state.look += _look + stick * STICK_SENSITIVITY * delta
	_look = Vector2.ZERO
	if Input.is_action_just_pressed("jump"):
		state.jump = true
	if Input.is_action_just_pressed("interact"):
		state.interact = true
	if Input.is_action_just_pressed("throw"):
		state.throw = true
