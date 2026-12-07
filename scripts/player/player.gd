class_name Player
extends CharacterBody3D
## A baggage handler. Moves, jumps, grabs, carries and throws bags.
##
## The Player never reads the keyboard. Each tick it reads `input`, which the
## owner fills in (LocalInput for this PC; later, network packets for remote
## players). `peer_id` is which player this is in a multiplayer session.

signal bitten

const SPEED := 5.5
const ACCEL := 24.0
const AIR_ACCEL := 6.0
const STUN_ACCEL := 3.0
const JUMP_VELOCITY := 5.0
const GRAB_RANGE := 1.5
const HOLD_DIST := 1.15
const HOLD_HEIGHT := 1.6
## If a carried bag gets snagged this far from your hands, you drop it.
const SLIP_DIST := 2.2
const THROW_SPEED := 7.5
const PUSH_STRENGTH := 60.0

@export var peer_id := 1
@export var player_color := Color(1.0, 0.5, 0.05)

var input := PlayerInput.new()
var controls_enabled := false
var facing := Vector3(0, 0, -1)
var held: Bag = null
var spawn_point := Vector3.ZERO

var _stun := 0.0
var _gravity: float = ProjectSettings.get_setting("physics/3d/default_gravity")
var _arms: Array[Node3D] = []


func _ready() -> void:
	add_to_group("players")
	floor_snap_length = 0.2
	var shape := CollisionShape3D.new()
	var cap := CapsuleShape3D.new()
	cap.radius = 0.4
	cap.height = 1.7
	shape.shape = cap
	shape.position.y = 0.85
	add_child(shape)
	_build_visual()


func _physics_process(delta: float) -> void:
	if not is_on_floor():
		velocity.y -= _gravity * delta

	var move := Vector3.ZERO
	var can_act := controls_enabled and _stun <= 0.0
	if _stun > 0.0:
		_stun -= delta
	elif controls_enabled:
		move = Vector3(input.move.x, 0.0, input.move.y)
		if move.length() > 1.0:
			move = move.normalized()

	var accel := ACCEL if is_on_floor() else AIR_ACCEL
	if _stun > 0.0:
		accel = STUN_ACCEL
	var target := move * SPEED * _carry_speed_factor()
	var hv := Vector2(velocity.x, velocity.z).move_toward(Vector2(target.x, target.z), accel * delta)
	velocity.x = hv.x
	velocity.z = hv.y

	if move.length() > 0.1:
		facing = facing.lerp(move.normalized(), clampf(12.0 * delta, 0.0, 1.0))
		facing.y = 0.0
		facing = facing.normalized() if facing.length() > 0.01 else move.normalized()
	rotation.y = atan2(-facing.x, -facing.z)

	if can_act:
		if input.jump and is_on_floor():
			velocity.y = JUMP_VELOCITY
		if input.throw and held:
			throw_held()
		elif input.grab:
			if held:
				release()
			else:
				try_grab()
	input.consume_edges()

	move_and_slide()
	_push_bodies()
	_update_held()
	_animate(delta)


func hold_point() -> Vector3:
	return global_position + facing * HOLD_DIST + Vector3.UP * HOLD_HEIGHT


func try_grab() -> void:
	var center := global_position + facing * 0.8 + Vector3.UP * 0.7
	var best: Bag = null
	var best_d := GRAB_RANGE
	for node in get_tree().get_nodes_in_group("bags"):
		var b := node as Bag
		if b == null or b.state != Bag.State.LOOSE or b.holder != null:
			continue
		var d := b.global_position.distance_to(center)
		if d < best_d:
			best_d = d
			best = b
	if best:
		held = best
		best.on_grabbed(self)
		add_collision_exception_with(best)
		best.add_collision_exception_with(self)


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
		b.linear_velocity = Vector3(velocity.x, 0.0, velocity.z) + facing * THROW_SPEED + Vector3.UP * 3.0


## Called by an angry bag (or anything else that wants to bowl you over).
func knock_back(dir: Vector3) -> void:
	release()
	_stun = 1.2
	var flat := Vector3(dir.x, 0.0, dir.z)
	flat = flat.normalized() if flat.length() > 0.01 else -facing
	velocity = flat * 7.0 + Vector3.UP * 4.0
	bitten.emit()


func respawn() -> void:
	release()
	global_position = spawn_point
	velocity = Vector3.ZERO


func _carry_speed_factor() -> float:
	if held == null:
		return 1.0
	return 1.0 - clampf(held.mass / 50.0, 0.1, 0.4)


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
	# A springy, slightly saggy grip: heavy bags lag behind and swing about.
	var stiffness := 55.0 / clampf(held.mass / 8.0, 1.0, 2.5)
	var rel_vel := held.linear_velocity - Vector3(velocity.x, 0.0, velocity.z)
	var force := to * stiffness - rel_vel * 7.0 + Vector3.UP * _gravity * 0.97
	held.apply_central_force(force * held.mass)


func _push_bodies() -> void:
	for i in get_slide_collision_count():
		var c := get_slide_collision(i)
		var body := c.get_collider() as RigidBody3D
		if body == null or body == held:
			continue
		var n := -c.get_normal()
		n.y = 0.0
		if n.length() > 0.01:
			body.apply_central_impulse(n.normalized() * PUSH_STRENGTH * get_physics_process_delta_time())


func _build_visual() -> void:
	var vest := _mat(player_color)
	vest.emission_enabled = true
	vest.emission = player_color
	vest.emission_energy_multiplier = 0.15
	var skin := _mat(Color(0.85, 0.68, 0.55))
	var dark := _mat(Color(0.12, 0.13, 0.17))
	var white := _mat(Color(0.95, 0.95, 0.95))
	var stripe := _mat(Color(0.85, 0.85, 0.8))
	stripe.emission_enabled = true
	stripe.emission = Color(0.9, 0.9, 0.85)
	stripe.emission_energy_multiplier = 0.4

	var body := MeshInstance3D.new()
	var cap := CapsuleMesh.new()
	cap.radius = 0.4
	cap.height = 1.25
	body.mesh = cap
	body.material_override = vest
	body.position.y = 0.65
	add_child(body)
	var band := MeshInstance3D.new()
	var cyl := CylinderMesh.new()
	cyl.top_radius = 0.41
	cyl.bottom_radius = 0.41
	cyl.height = 0.08
	band.mesh = cyl
	band.material_override = stripe
	band.position.y = 0.75
	add_child(band)

	var head := MeshInstance3D.new()
	var sphere := SphereMesh.new()
	sphere.radius = 0.3
	sphere.height = 0.6
	head.mesh = sphere
	head.material_override = skin
	head.position.y = 1.45
	add_child(head)
	for x in [-0.11, 0.11]:
		var eye := MeshInstance3D.new()
		var em := SphereMesh.new()
		em.radius = 0.07
		em.height = 0.14
		eye.mesh = em
		eye.material_override = white
		eye.position = Vector3(x, 1.5, -0.25)
		add_child(eye)
		var pupil := MeshInstance3D.new()
		var pm := SphereMesh.new()
		pm.radius = 0.035
		pm.height = 0.07
		pupil.mesh = pm
		pupil.material_override = dark
		pupil.position = Vector3(x, 1.5, -0.31)
		add_child(pupil)
	# Cap with a visor so you can tell which way you face.
	var hat := MeshInstance3D.new()
	var hm := CylinderMesh.new()
	hm.top_radius = 0.27
	hm.bottom_radius = 0.31
	hm.height = 0.14
	hat.mesh = hm
	hat.material_override = dark
	hat.position.y = 1.7
	add_child(hat)
	var visor := MeshInstance3D.new()
	var vm := BoxMesh.new()
	vm.size = Vector3(0.4, 0.04, 0.25)
	visor.mesh = vm
	visor.material_override = dark
	visor.position = Vector3(0, 1.65, -0.35)
	add_child(visor)
	# Arms: pivot at the shoulder, swing forward when carrying.
	for x in [-0.45, 0.45]:
		var pivot := Node3D.new()
		pivot.position = Vector3(x, 1.05, 0)
		add_child(pivot)
		var arm := MeshInstance3D.new()
		var am := CapsuleMesh.new()
		am.radius = 0.09
		am.height = 0.6
		arm.mesh = am
		arm.material_override = vest
		arm.position.y = -0.25
		pivot.add_child(arm)
		_arms.append(pivot)

	var tag := Label3D.new()
	tag.text = "P%d" % peer_id
	tag.position.y = 2.15
	tag.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	tag.font_size = 40
	tag.outline_size = 10
	tag.pixel_size = 0.006
	tag.modulate = player_color.lightened(0.3)
	add_child(tag)


func _animate(delta: float) -> void:
	var target_pitch := deg_to_rad(80.0) if held else 0.0
	if _stun > 0.0:
		target_pitch = deg_to_rad(160.0)
	var walk := Vector2(velocity.x, velocity.z).length()
	var swing := sin(Time.get_ticks_msec() * 0.012) * clampf(walk / SPEED, 0.0, 1.0) * 0.6
	for i in _arms.size():
		var side := 1.0 if i == 0 else -1.0
		var want := target_pitch + (0.0 if held else swing * side)
		_arms[i].rotation.x = lerp_angle(_arms[i].rotation.x, want, clampf(14.0 * delta, 0.0, 1.0))
	# Wobble while stunned.
	rotation.z = sin(Time.get_ticks_msec() * 0.03) * 0.25 if _stun > 0.0 else 0.0


static func _mat(c: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.roughness = 0.6
	return m
