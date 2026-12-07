class_name Player
extends CharacterBody3D
## First-person baggage handler: walk, look, pick up, carry and throw bags,
## and use things you look at (the office computer).
##
## Reads only `input` (a PlayerInput); never the keyboard directly.

signal looked_at_changed(text: String)

const EYE_HEIGHT := 1.65
const WALK_SPEED := 3.6
const SPRINT_MULT := 1.5
const ACCEL := 14.0
const JUMP_VELOCITY := 4.2
const REACH := 2.6
const SCAN_REACH := 12.0
const HOLD_DIST := 1.25
## If a carried bag gets snagged this far from your hands, you drop it.
const SLIP_DIST := 1.8
const THROW_SPEED := 6.0

var input := PlayerInput.new()
var controls_enabled := true
var held: Bag = null
var camera: Camera3D
var hands: Node3D
var spawn_point := Vector3.ZERO
## Upgrade effects, set by the game from BusinessState.
var speed_mult := 1.0
var grip_mult := 1.0
var scan_range := 3.0

var _gravity: float = ProjectSettings.get_setting("physics/3d/default_gravity")
var _pitch := 0.0
var _look_text := ""
var _bob := 0.0


func _ready() -> void:
	add_to_group("players")
	collision_layer = Layers.PLAYER
	collision_mask = Layers.WORLD | Layers.BAGS
	var shape := CollisionShape3D.new()
	var cap := CapsuleShape3D.new()
	cap.radius = 0.32
	cap.height = 1.75
	shape.shape = cap
	shape.position.y = 0.875
	add_child(shape)
	camera = Camera3D.new()
	camera.fov = 72.0
	camera.near = 0.05
	camera.position.y = EYE_HEIGHT
	camera.current = true
	add_child(camera)
	_build_hands()


func _physics_process(delta: float) -> void:
	if controls_enabled:
		rotate_y(-input.look.x)
		_pitch = clampf(_pitch - input.look.y, deg_to_rad(-85), deg_to_rad(85))
		camera.rotation.x = _pitch

	if not is_on_floor():
		velocity.y -= _gravity * delta
	var wish := Vector3.ZERO
	if controls_enabled:
		wish = (global_basis * Vector3(input.move.x, 0, input.move.y))
		wish.y = 0
		wish = wish.limit_length(1.0)
		if input.jump and is_on_floor():
			velocity.y = JUMP_VELOCITY
	var speed := WALK_SPEED * speed_mult * (SPRINT_MULT if input.sprint else 1.0) * _carry_factor()
	var hv := Vector2(velocity.x, velocity.z).move_toward(Vector2(wish.x, wish.z) * speed, ACCEL * delta)
	velocity.x = hv.x
	velocity.z = hv.y
	move_and_slide()
	_push_bodies()

	if controls_enabled:
		if input.throw and held:
			throw_held()
		elif input.interact:
			if held:
				release()
			else:
				_interact()
	input.consume_edges()
	_update_held()
	_update_look_text()
	_animate_hands(delta, hv.length())


func hold_point() -> Vector3:
	return camera.global_position - camera.global_basis.z * HOLD_DIST + Vector3.DOWN * 0.15


## What the crosshair is on, within `reach`.
func aim(reach: float, exclude_held := true) -> Dictionary:
	var from := camera.global_position
	var to := from - camera.global_basis.z * reach
	var q := PhysicsRayQueryParameters3D.create(from, to)
	var ex: Array[RID] = [get_rid()]
	if exclude_held and held:
		ex.append(held.get_rid())
	q.exclude = ex
	return get_world_3d().direct_space_state.intersect_ray(q)


func _interact() -> void:
	var hit := aim(REACH)
	if hit.is_empty():
		return
	var c: Object = hit["collider"]
	if c is Bag:
		grab(c)
	elif c is Node and (c as Node).has_method("interact"):
		c.interact(self)


func grab(b: Bag) -> void:
	if b.state != Bag.State.LOOSE or b.holder != null:
		return
	held = b
	b.on_grabbed(self)
	add_collision_exception_with(b)
	b.add_collision_exception_with(self)


func release() -> void:
	if held == null:
		return
	var b := held
	held = null
	if is_instance_valid(b):
		b.on_released()
		remove_collision_exception_with(b)
		b.remove_collision_exception_with(self)


func throw_held() -> void:
	var b := held
	release()
	if is_instance_valid(b):
		var fwd := -camera.global_basis.z
		b.linear_velocity = Vector3(velocity.x, 0, velocity.z) + fwd * THROW_SPEED * grip_mult + Vector3.UP * 1.5


func respawn() -> void:
	release()
	global_position = spawn_point
	velocity = Vector3.ZERO


func _carry_factor() -> float:
	return 1.0 if held == null else 1.0 - clampf(held.mass / 60.0, 0.05, 0.3)


func _update_held() -> void:
	if held == null:
		return
	if not is_instance_valid(held) or held.state != Bag.State.LOOSE:
		held = null
		return
	var to := hold_point() - held.global_position
	if to.length() > SLIP_DIST:
		release()
		return
	var stiffness := 60.0 * grip_mult / clampf(held.mass / 10.0, 1.0, 2.0)
	var rel := held.linear_velocity - Vector3(velocity.x, 0, velocity.z)
	var force := to * stiffness - rel * 9.0 + Vector3.UP * _gravity * 0.98
	held.apply_central_force(force * held.mass)
	# Keep it roughly facing the same way as you so it doesn't spin wildly.
	var yaw_err := wrapf(global_rotation.y - held.global_rotation.y, -PI, PI)
	held.apply_torque(Vector3(-held.angular_velocity.x * 2.0, yaw_err * 6.0 - held.angular_velocity.y * 2.0, -held.angular_velocity.z * 2.0) * held.mass * 0.2)


func _push_bodies() -> void:
	for i in get_slide_collision_count():
		var c := get_slide_collision(i)
		var body := c.get_collider() as RigidBody3D
		if body == null or body == held or body.freeze:
			continue
		var n := -c.get_normal()
		n.y = 0
		if n.length() > 0.01:
			body.apply_central_impulse(n.normalized() * 40.0 * get_physics_process_delta_time())


func _update_look_text() -> void:
	var text := ""
	if held:
		text = held.describe(true) + "\n[E] Drop    [F] Throw"
	else:
		var hit := aim(maxf(REACH, scan_range))
		if not hit.is_empty():
			var dist := camera.global_position.distance_to(hit["position"])
			var c: Object = hit["collider"]
			if c is Bag:
				var b := c as Bag
				if b.state == Bag.State.LOOSE:
					text = b.describe(dist <= scan_range)
					if dist <= REACH and b.holder == null:
						text += "\n[E] Pick up"
			elif c is UldContainer and dist <= 6.0:
				text = "Lost bags: anything that rides off the end of the belt"
			elif c is Conveyor and (c as Conveyor).has_meta("outgoing") and dist <= 6.0:
				text = ((c as Conveyor).get_meta("outgoing") as OutgoingBelt).describe()
			elif c is Node and (c as Node).has_method("interact_text") and dist <= REACH:
				text = c.interact_text()
	if text != _look_text:
		_look_text = text
		looked_at_changed.emit(text)


func _build_hands() -> void:
	hands = Node3D.new()
	camera.add_child(hands)
	var vest := MatKit.pbr(Color(0.75, 0.9, 0.1), 0.7, 0.0, 0.4, 0.4, 6.0)
	var reflect := MatKit.pbr(Color(0.75, 0.75, 0.75), 0.25, 0.6)
	var glove := MatKit.pbr(Color(0.07, 0.07, 0.08), 0.75, 0.0, 0.5, 0.5, 8.0)
	for side in [-1.0, 1.0]:
		var arm := Node3D.new()
		arm.name = "Arm%s" % ("L" if side < 0 else "R")
		hands.add_child(arm)
		arm.position = Vector3(side * 0.36, -0.68, -0.3)
		arm.rotation_degrees = Vector3(-70, 0, side * 10)
		var sleeve := CapsuleMesh.new()
		sleeve.radius = 0.055
		sleeve.height = 0.55
		var s := MeshKit.add(arm, sleeve, vest, Vector3(0, 0.08, 0))
		s.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		MeshKit.add(arm, MeshKit.cylinder(0.058, 0.045, 20), reflect, Vector3(0, 0.12, 0)).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		MeshKit.add(arm, MeshKit.rounded_box(Vector3(0.1, 0.14, 0.08), 0.035, 3), glove, Vector3(0, 0.4, 0)).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		MeshKit.add(arm, MeshKit.rounded_box(Vector3(0.03, 0.075, 0.03), 0.014, 2), glove, Vector3(side * -0.05, 0.41, -0.035)).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func _animate_hands(delta: float, speed: float) -> void:
	_bob += delta * speed * 2.2
	var bob := Vector3(sin(_bob) * 0.012, absf(cos(_bob)) * 0.015, 0)
	for arm: Node3D in hands.get_children():
		var side := -1.0 if arm.name == "ArmL" else 1.0
		var target_pos := Vector3(side * 0.36, -0.68, -0.3)
		var target_rot := Vector3(-70, 0, side * 10)
		if held:
			target_pos = Vector3(side * 0.38, -0.62, -0.42)
			target_rot = Vector3(-48, side * -22, side * -4)
		arm.position = arm.position.lerp(target_pos + bob, clampf(10 * delta, 0, 1))
		arm.rotation_degrees = arm.rotation_degrees.lerp(target_rot, clampf(10 * delta, 0, 1))
