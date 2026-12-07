class_name Bag
extends RigidBody3D
## A piece of luggage. Physics does most of the work; this script only tracks
## who is holding it, its destination tag, and its "bite back" tantrum.

signal bit_player(player: Node3D)

enum State { LOOSE, SORTED, LOST }

const BODY_COLORS: Array[Color] = [
	Color(0.36, 0.22, 0.12), Color(0.18, 0.2, 0.23), Color(0.2, 0.3, 0.2),
	Color(0.42, 0.12, 0.14), Color(0.13, 0.16, 0.32), Color(0.55, 0.5, 0.42),
	Color(0.3, 0.3, 0.3), Color(0.5, 0.35, 0.45),
]

var destination := 0
var state: State = State.LOOSE
## The Player currently carrying this bag, or null.
var holder: Node3D = null
var size := Vector3.ONE

var _visual: Node3D
var _tag_label: Label3D
var _body_mat: StandardMaterial3D
var _judge_cooldown := 0.0
var _angry_time := 0.0


func setup(dest: int, rng: RandomNumberGenerator) -> void:
	destination = dest
	size = Vector3(rng.randf_range(0.6, 1.0), rng.randf_range(0.35, 0.6), rng.randf_range(0.4, 0.6))
	mass = size.x * size.y * size.z * 60.0 # roughly 5 to 22 kg
	add_to_group("bags")
	contact_monitor = true
	max_contacts_reported = 4
	continuous_cd = true
	angular_damp = 1.0
	var pm := PhysicsMaterial.new()
	pm.friction = 0.9
	pm.bounce = 0.15
	physics_material_override = pm
	body_entered.connect(_on_body_entered)

	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = size
	shape.shape = box
	add_child(shape)

	_visual = Node3D.new()
	add_child(_visual)
	_body_mat = _mat(BODY_COLORS[rng.randi() % BODY_COLORS.size()])
	_box(_visual, size, Vector3.ZERO, _body_mat)
	# Handle on top.
	var dark := _mat(Color(0.08, 0.08, 0.09))
	_box(_visual, Vector3(size.x * 0.45, 0.07, 0.08), Vector3(0, size.y / 2 + 0.09, 0), dark)
	_box(_visual, Vector3(0.06, 0.1, 0.06), Vector3(-size.x * 0.2, size.y / 2 + 0.04, 0), dark)
	_box(_visual, Vector3(0.06, 0.1, 0.06), Vector3(size.x * 0.2, size.y / 2 + 0.04, 0), dark)
	# Colored destination tags on both faces and a strap around the middle.
	var tag_mat := _mat(Destinations.color(dest))
	tag_mat.emission_enabled = true
	tag_mat.emission = Destinations.color(dest)
	tag_mat.emission_energy_multiplier = 0.35
	_box(_visual, Vector3(0.22, size.y * 0.7, 0.02), Vector3(size.x * 0.28, 0, size.z / 2 + 0.011), tag_mat)
	_box(_visual, Vector3(0.22, size.y * 0.7, 0.02), Vector3(-size.x * 0.28, 0, -size.z / 2 - 0.011), tag_mat)
	_box(_visual, Vector3(0.1, size.y + 0.02, size.z + 0.02), Vector3(-size.x * 0.05, 0, 0), tag_mat)

	# Floating destination code, kept upright above the bag.
	_tag_label = Label3D.new()
	_tag_label.text = Destinations.code(dest)
	_tag_label.top_level = true
	_tag_label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_tag_label.no_depth_test = true
	_tag_label.font_size = 56
	_tag_label.outline_size = 14
	_tag_label.pixel_size = 0.006
	_tag_label.modulate = Destinations.color(dest).lightened(0.25)
	_tag_label.outline_modulate = Color(0, 0, 0, 0.9)
	add_child(_tag_label)


func _process(delta: float) -> void:
	if _tag_label:
		_tag_label.global_position = global_position + Vector3.UP * (size.y * 0.5 + 0.55)
	if _angry_time > 0.0:
		_angry_time -= delta
		var pulse := 0.5 + 0.5 * sin(Time.get_ticks_msec() * 0.03)
		_body_mat.emission_energy_multiplier = 1.5 * pulse
		_visual.position = Vector3(randf_range(-0.03, 0.03), 0, randf_range(-0.03, 0.03))
		if _angry_time <= 0.0:
			_calm_down()


func _physics_process(delta: float) -> void:
	if _judge_cooldown > 0.0:
		_judge_cooldown -= delta


## True when a cart or bin may decide what happens to this bag.
func can_be_judged() -> bool:
	return state == State.LOOSE and holder == null and _judge_cooldown <= 0.0


func is_angry() -> bool:
	return _angry_time > 0.0


func on_grabbed(by: Node3D) -> void:
	holder = by
	angular_damp = 6.0


func on_released() -> void:
	holder = null
	angular_damp = 1.0


## Wrong cart: the bag leaps out at `target` and knocks over whoever it hits.
func bite(target: Vector3) -> void:
	_judge_cooldown = 1.5
	_angry_time = 2.5
	_body_mat.emission_enabled = true
	_body_mat.emission = Color(1.0, 0.1, 0.05)
	var flat := target - global_position
	flat.y = 0.0
	var dist := flat.length()
	var dir := flat.normalized() if dist > 0.01 else Vector3.FORWARD
	var horizontal := clampf(dist / 1.1, 2.5, 8.0)
	linear_velocity = dir * horizontal + Vector3.UP * 5.5
	angular_velocity = Vector3(randf_range(-6, 6), randf_range(-6, 6), randf_range(-6, 6))


func mark_sorted() -> void:
	_vanish(State.SORTED, Vector3.UP * 1.5)


func mark_lost() -> void:
	_vanish(State.LOST, Vector3.DOWN * 0.5)


func _vanish(new_state: State, drift: Vector3) -> void:
	if state != State.LOOSE:
		return
	state = new_state
	if holder and holder.has_method("release"):
		holder.release()
	_calm_down()
	freeze = true
	collision_layer = 0
	collision_mask = 0
	var t := create_tween().set_parallel(true)
	t.tween_property(_visual, "scale", Vector3.ONE * 0.05, 0.45).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
	t.tween_property(self, "global_position", global_position + drift, 0.45)
	t.tween_property(_tag_label, "modulate:a", 0.0, 0.35)
	t.chain().tween_callback(queue_free)


func _calm_down() -> void:
	_angry_time = 0.0
	if _body_mat:
		_body_mat.emission_enabled = false
	if _visual:
		_visual.position = Vector3.ZERO


func _on_body_entered(body: Node) -> void:
	if _angry_time <= 0.0 or not body.has_method("knock_back"):
		return
	var push := (body as Node3D).global_position - global_position
	push.y = 0.0
	body.knock_back(push)
	bit_player.emit(body)
	_calm_down()


static func _mat(c: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.roughness = 0.75
	return m


static func _box(parent: Node3D, box_size: Vector3, pos: Vector3, mat: Material) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = box_size
	mi.mesh = bm
	mi.material_override = mat
	mi.position = pos
	parent.add_child(mi)
	return mi
