class_name Bag
extends RigidBody3D
## A piece of luggage: physics body, destination tag and kind.
## Kinds: "suitcase", "duffel", "carton" (fragile: don't throw it).

signal damaged(bag: Bag)

enum State { LOOSE, SORTED, LOST }

const KINDS := ["suitcase", "suitcase", "suitcase", "duffel", "duffel", "carton"]
const BREAK_SPEED := 5.0

var destination := 0
var kind := "suitcase"
var state: State = State.LOOSE
var holder: Node3D = null
var size := Vector3.ONE
var is_damaged := false
## True while the bag is sliding through a wall portal.
var leaving := false

var _visual: Node3D
var _judge_cooldown := 0.0
var _prev_speed := 0.0
var _sorted_age := 0.0


func setup(dest: int, p_kind: String, rng: RandomNumberGenerator) -> void:
	destination = dest
	kind = p_kind
	add_to_group("bags")
	collision_layer = Layers.BAGS
	collision_mask = Layers.WORLD | Layers.BAGS | Layers.PLAYER
	contact_monitor = true
	max_contacts_reported = 4
	continuous_cd = true
	angular_damp = 1.0
	var pm := PhysicsMaterial.new()
	pm.friction = 0.85
	pm.bounce = 0.1
	physics_material_override = pm
	body_entered.connect(_on_body_entered)

	_visual = Node3D.new()
	add_child(_visual)
	var tag_color := Destinations.color(dest)
	var code := Destinations.code(dest)
	match kind:
		"duffel":
			var length := rng.randf_range(0.6, 0.75)
			size = LuggageArt.duffel(_visual, length, 0.17, LuggageArt.FABRIC_COLORS[rng.randi() % LuggageArt.FABRIC_COLORS.size()], tag_color, code)
			mass = rng.randf_range(6.0, 11.0)
		"carton":
			size = LuggageArt.carton(_visual, Vector3(rng.randf_range(0.42, 0.55), rng.randf_range(0.3, 0.4), rng.randf_range(0.35, 0.45)), tag_color, code)
			mass = rng.randf_range(4.0, 8.0)
		_:
			var s := Vector3(rng.randf_range(0.55, 0.75), rng.randf_range(0.24, 0.3), rng.randf_range(0.38, 0.48))
			size = LuggageArt.suitcase(_visual, s, LuggageArt.SHELL_COLORS[rng.randi() % LuggageArt.SHELL_COLORS.size()], tag_color, code)
			mass = rng.randf_range(9.0, 20.0)
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = size
	shape.shape = box
	add_child(shape)


func describe(close: bool) -> String:
	var what := {"suitcase": "Suitcase", "duffel": "Duffel bag", "carton": "Box · Fragile"}.get(kind, "Bag") as String
	if is_damaged:
		what += " · DAMAGED"
	if not close:
		return "%s  ·  tag too far to read" % what
	return "%s  %s  ·  %s" % [Destinations.code(destination), Destinations.city(destination), what]


func _physics_process(delta: float) -> void:
	if _judge_cooldown > 0.0:
		_judge_cooldown -= delta
	_prev_speed = linear_velocity.length()
	if state == State.SORTED and not leaving:
		# Knocked off its belt after being sorted: tidy it away.
		_sorted_age += delta
		if _sorted_age > 25.0:
			_vanish(State.LOST, Vector3.DOWN * 0.3, true)
	if holder and freeze and holder.has_method("carry_transform"):
		global_transform = holder.carry_transform()


func can_be_judged() -> bool:
	return state == State.LOOSE and holder == null and _judge_cooldown <= 0.0


func on_grabbed(by: Node3D) -> void:
	holder = by
	angular_damp = 8.0


func on_released() -> void:
	holder = null
	angular_damp = 1.0


## Carried rigidly by a worker (no physics while carried).
func attach_to(by: Node3D) -> void:
	holder = by
	freeze = true
	collision_layer = 0


func detach() -> void:
	holder = null
	collision_layer = Layers.BAGS
	freeze = false


## Wrong container: the bag gets pulled back out into the aisle.
func reject(toward: Vector3) -> void:
	_judge_cooldown = 1.5
	var dir := toward - global_position
	dir.y = 0
	dir = dir.normalized() if dir.length() > 0.01 else Vector3.BACK
	linear_velocity = dir * 3.5 + Vector3.UP * 3.0


## Accepted by an outgoing belt: it keeps riding but nobody can pick it up.
func mark_sorted() -> void:
	if state != State.LOOSE:
		return
	state = State.SORTED
	if holder and holder.has_method("release"):
		holder.release()
	holder = null


## Slide through the wall flaps along `dir`, then call `done` and disappear.
func ride_out(dir: Vector3, done: Callable) -> void:
	if leaving:
		return
	leaving = true
	freeze = true
	collision_layer = 0
	collision_mask = 0
	var t := create_tween()
	t.tween_property(self, "global_position", global_position + dir * 1.4, 1.4 / 1.2)
	t.tween_callback(done)
	t.tween_callback(queue_free)


## Hands the bag's look to someone else (the arrivals carousel).
func take_visual() -> Node3D:
	var v := _visual
	remove_child(v)
	_visual = Node3D.new()
	add_child(_visual)
	return v


func mark_lost() -> void:
	_vanish(State.LOST, Vector3.DOWN * 0.3)


func _vanish(new_state: State, drift: Vector3, force := false) -> void:
	if state != State.LOOSE and not force:
		return
	state = new_state
	if holder and holder.has_method("release"):
		holder.release()
	holder = null
	freeze = true
	collision_layer = 0
	collision_mask = 0
	var t := create_tween().set_parallel(true)
	t.tween_interval(0.6)
	t.chain().tween_property(_visual, "scale", Vector3.ONE * 0.05, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
	t.tween_property(self, "global_position", global_position + drift, 0.35)
	t.chain().tween_callback(queue_free)


func _on_body_entered(_body: Node) -> void:
	if kind == "carton" and not is_damaged and state == State.LOOSE and _prev_speed > BREAK_SPEED:
		is_damaged = true
		damaged.emit(self)
