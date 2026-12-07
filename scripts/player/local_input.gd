class_name LocalInput
extends RefCounted
## Reads keyboard, mouse and gamepad and writes it into a PlayerInput.
## Input actions are registered in code so project.godot stays readable.


static func ensure_actions() -> void:
	_add("move_left", [KEY_A, KEY_LEFT], [], [[JOY_AXIS_LEFT_X, -1.0]])
	_add("move_right", [KEY_D, KEY_RIGHT], [], [[JOY_AXIS_LEFT_X, 1.0]])
	_add("move_up", [KEY_W, KEY_UP], [], [[JOY_AXIS_LEFT_Y, -1.0]])
	_add("move_down", [KEY_S, KEY_DOWN], [], [[JOY_AXIS_LEFT_Y, 1.0]])
	_add("jump", [KEY_SPACE], [JOY_BUTTON_A], [])
	_add("grab", [KEY_E], [JOY_BUTTON_X], [], [MOUSE_BUTTON_LEFT])
	_add("throw", [KEY_F], [JOY_BUTTON_B], [], [MOUSE_BUTTON_RIGHT])
	_add("start", [KEY_ENTER, KEY_KP_ENTER, KEY_SPACE], [JOY_BUTTON_START, JOY_BUTTON_A], [])
	_add("quit", [KEY_ESCAPE], [JOY_BUTTON_BACK], [])


static func _add(action: StringName, keys: Array, buttons: Array, axes: Array, mouse: Array = []) -> void:
	if InputMap.has_action(action):
		return
	InputMap.add_action(action, 0.3)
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


func poll_into(state: PlayerInput) -> void:
	state.move = Input.get_vector("move_left", "move_right", "move_up", "move_down")
	if Input.is_action_just_pressed("jump"):
		state.jump = true
	if Input.is_action_just_pressed("grab"):
		state.grab = true
	if Input.is_action_just_pressed("throw"):
		state.throw = true
