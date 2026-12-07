class_name Passenger
extends Node3D
## A passenger in the arrivals hall: walks in from the gates, waits at their
## flight's carousel, grabs their own bag when it comes round and leaves.

signal left(p: Passenger)

enum Step { ENTER, WAIT, GRAB, LEAVE }

const SPEED := 1.25
const AISLE_Z := 24.2

var carousel: Carousel
var step: Step = Step.ENTER
var bag_entry: Dictionary = {}
var exit_point := Vector3.ZERO

var _path: Array[Vector3] = []
var _person: Node3D
var _phase := 0.0
var _rng := RandomNumberGenerator.new()


func setup(c: Carousel, entrance: Vector3, p_exit: Vector3, rng_seed: int) -> void:
	carousel = c
	exit_point = p_exit
	_rng.seed = rng_seed
	add_to_group("passengers")
	var o := HumanArt.random_options(_rng, "jacket" if _rng.randf() < 0.4 else "casual")
	o["pose"] = ["wait", "phone", "stand", "stand"][_rng.randi() % 4]
	_person = HumanArt.build(self, o)
	position = entrance
	var spot := c.wait_spot()
	_path = [Vector3(entrance.x, 0, AISLE_Z), Vector3(spot.x, 0, AISLE_Z), spot]


func has_bag() -> bool:
	return not bag_entry.is_empty()


func _process(delta: float) -> void:
	if not is_instance_valid(carousel):
		queue_free()
		return
	var moving := false
	match step:
		Step.ENTER:
			moving = _walk(delta)
			if _path.is_empty():
				step = Step.WAIT
				_face(carousel.global_position)
		Step.WAIT:
			if bag_entry.is_empty():
				var b := carousel.unowned_bag()
				if not b.is_empty():
					b["owner"] = self
					bag_entry = b
			elif float(bag_entry["feed"]) < 0.0:
				var spot := carousel.grab_spot(bag_entry)
				if _flat(spot) < 2.4:
					step = Step.GRAB
		Step.GRAB:
			if not carousel.bags.has(bag_entry):
				_leave()
				return
			var spot := carousel.grab_spot(bag_entry)
			if _flat(spot) > 3.2:
				step = Step.WAIT
			elif _flat(spot) < 0.35:
				_pick_up()
			else:
				_path = [spot]
				moving = _walk(delta, 1.8)
		Step.LEAVE:
			moving = _walk(delta)
			if _path.is_empty():
				left.emit(self)
				queue_free()
				return
	if moving:
		HumanArt.animate_walk(_person, _phase, 1.0, not has_bag())
	else:
		HumanArt.animate_walk(_person, 0.0, 0.0)


func _pick_up() -> void:
	var size: Vector3 = bag_entry["size"]
	var node := carousel.take(bag_entry)
	add_child(node)
	# Pulled along upright like a roller bag, at the right hand.
	node.position = Vector3(0.36, size.x / 2 + 0.03, 0.28)
	node.rotation = Vector3(0, 0, PI / 2)
	_leave()


func _leave() -> void:
	step = Step.LEAVE
	_path = [Vector3(global_position.x, 0, AISLE_Z), exit_point]


func _walk(delta: float, speed_mult := 1.0) -> bool:
	if _path.is_empty():
		return false
	var to := _path[0] - global_position
	to.y = 0
	if to.length() < 0.08:
		_path.pop_front()
		return not _path.is_empty()
	var stepv := minf(to.length(), SPEED * speed_mult * delta)
	global_position += to.normalized() * stepv
	_phase += stepv * 4.2
	rotation.y = lerp_angle(rotation.y, atan2(-to.x, -to.z), clampf(8.0 * delta, 0, 1))
	return true


func _face(p: Vector3) -> void:
	var to := p - global_position
	rotation.y = atan2(-to.x, -to.z)


func _flat(p: Vector3) -> float:
	return Vector2(p.x - global_position.x, p.z - global_position.z).length()
