class_name Porter
extends CharacterBody3D
## A hired porter. Walks to an incoming belt, takes the bag nearest its end,
## carries it to the outgoing belt for its flight and puts it on. Now and then
## reads a tag wrong. Walks through the aisle so it doesn't trip over belts.

enum Task { IDLE, TO_BELT, TO_CONTAINER }

const SPEED := 2.6
const PICK_RANGE := 1.6
const MISTAKE_CHANCE := 0.07

var task: Task = Task.IDLE
var carrying: Bag = null
var working := false
## Set by the game: where the aisle runs, the incoming belts and the
## outgoing belts (anything with destination, load_stand() and drop_point()).
var aisle_z := -0.4
var belts: Array[Conveyor] = []
var targets: Array = []

var _target: Bag = null
var _target_out: Node3D = null
var _path: Array[Vector3] = []
var _wait := 0.0
var _gravity: float = ProjectSettings.get_setting("physics/3d/default_gravity")
var _rng := RandomNumberGenerator.new()
var _body: Node3D
var _walk_phase := 0.0


func _ready() -> void:
	add_to_group("porters")
	collision_layer = Layers.STAFF
	collision_mask = Layers.WORLD
	_rng.randomize()
	var shape := CollisionShape3D.new()
	var cap := CapsuleShape3D.new()
	cap.radius = 0.3
	cap.height = 1.75
	shape.shape = cap
	shape.position.y = 0.875
	add_child(shape)
	_build_visual()


func carry_transform() -> Transform3D:
	var t := global_transform
	t.origin = global_position + global_basis.z * -0.55 + Vector3.UP * 0.95
	return t


func release() -> void:
	if carrying and is_instance_valid(carrying):
		carrying.detach()
	carrying = null


func _physics_process(delta: float) -> void:
	if not is_on_floor():
		velocity.y -= _gravity * delta
	velocity.x = 0
	velocity.z = 0
	if _wait > 0.0:
		_wait -= delta
	elif working or carrying:
		_think()
		_walk()
	move_and_slide()


func _think() -> void:
	match task:
		Task.IDLE:
			_target = _pick_bag()
			if _target:
				var belt := _belt_of(_target)
				_set_path(_intercept(belt, _target))
				task = Task.TO_BELT
			else:
				_wait = 0.5
		Task.TO_BELT:
			if not _valid(_target):
				_reset()
				return
			# Chase the bag along the belt.
			var belt := _belt_of(_target)
			if belt and _path.size() <= 1:
				_path = [_intercept(belt, _target)]
			if _flat_dist(_target.global_position) < PICK_RANGE:
				carrying = _target
				_target.attach_to(self)
				_target = null
				_target_out = _choose_target(carrying)
				_set_path(_target_out.load_stand())
				HumanArt.set_carry(_body, true)
				task = Task.TO_CONTAINER
				_wait = 0.35
		Task.TO_CONTAINER:
			if not _valid(carrying, true):
				_reset()
				return
			if _path.is_empty():
				var bag := carrying
				carrying = null
				bag.detach()
				bag.global_position = _target_out.drop_point()
				bag.linear_velocity = Vector3.ZERO
				HumanArt.set_carry(_body, false)
				bag.set_meta("by_staff", true)
				_wait = 0.4
				task = Task.IDLE


func _walk() -> void:
	if _path.is_empty():
		return
	var to := _path[0] - global_position
	to.y = 0
	if to.length() < 0.25:
		_path.pop_front()
		return
	var dir := to.normalized()
	velocity.x = dir.x * SPEED
	velocity.z = dir.z * SPEED
	var target_yaw := atan2(-dir.x, -dir.z)
	rotation.y = lerp_angle(rotation.y, target_yaw, 0.2)


## Route through the aisle: step into it, walk along it, then step out.
func _set_path(goal: Vector3) -> void:
	_path.clear()
	var here := global_position
	if absf(here.z - aisle_z) > 0.3:
		_path.append(Vector3(here.x, 0, aisle_z))
	if absf(goal.z - aisle_z) > 0.3:
		_path.append(Vector3(goal.x, 0, aisle_z))
	_path.append(Vector3(goal.x, 0, goal.z))


func _pick_bag() -> Bag:
	var best: Bag = null
	var best_score := -INF
	for node in get_tree().get_nodes_in_group("bags"):
		var b := node as Bag
		if b == null or b.state != Bag.State.LOOSE or b.holder != null or b.has_meta("claimed"):
			continue
		var belt := _belt_of(b)
		if belt == null:
			continue
		# Nearest bag we can still reach before it rides off the end.
		var travel := global_position.distance_to(b.global_position) / SPEED + 1.0
		var left := (belt.length / 2 - belt.to_local(b.global_position).x) / maxf(belt.speed, 0.1)
		if left < travel:
			continue
		var score := -travel + 0.2 * (belt.to_local(b.global_position).x)
		if score > best_score:
			best_score = score
			best = b
	if best:
		best.set_meta("claimed", true)
	return best


## Where to stand to meet a moving bag on the belt.
func _intercept(belt: Conveyor, b: Bag) -> Vector3:
	var t := _flat_dist(b.global_position) / SPEED
	var ahead := b.global_position + belt.global_basis.x * (belt.speed * t if belt.running else 0.0)
	return belt.pickup_stand(ahead)


func _belt_of(b: Bag) -> Conveyor:
	for belt in belts:
		var local := belt.to_local(b.global_position)
		if absf(local.x) < belt.length / 2 + 0.2 and absf(local.z) < Conveyor.WIDTH and local.y > 0.2 and local.y < 1.2:
			return belt
	return null


func _choose_target(b: Bag) -> Node3D:
	var wanted: Node3D = null
	for t in targets:
		if t.destination == b.destination:
			wanted = t
	if wanted == null or _rng.randf() < MISTAKE_CHANCE:
		return targets[_rng.randi() % targets.size()]
	return wanted


func _valid(b: Bag, carried := false) -> bool:
	if b == null or not is_instance_valid(b) or b.state != Bag.State.LOOSE:
		return false
	return carried or (b.holder == null and _belt_of(b) != null)


func _reset() -> void:
	if _target and is_instance_valid(_target):
		_target.remove_meta("claimed")
	_target = null
	release()
	HumanArt.set_carry(_body, false)
	_path.clear()
	task = Task.IDLE


func _flat_dist(p: Vector3) -> float:
	return Vector2(p.x - global_position.x, p.z - global_position.z).length()


func _build_visual() -> void:
	var o := HumanArt.random_options(_rng, "worker")
	_body = HumanArt.build(self, o)


func _process(delta: float) -> void:
	var speed := Vector2(velocity.x, velocity.z).length()
	_walk_phase += speed * delta * 4.2
	if _body:
		HumanArt.animate_walk(_body, _walk_phase, clampf(speed / SPEED, 0.0, 1.0), carrying == null)
