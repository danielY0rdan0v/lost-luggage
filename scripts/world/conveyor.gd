class_name Conveyor
extends StaticBody3D
## A baggage belt along its local +X. `constant_linear_velocity` makes physics
## carry whatever rests on it; the slats scroll so you can see it move.

const HEIGHT := 0.5
const WIDTH := 1.1

var length := 14.0
var speed := 1.2
var running := true
## Which side workers stand on to pick bags off: +1 = local +Z, -1 = local -Z.
var pickup_side := 1.0

var _slats: Array[MeshInstance3D] = []
var _slat_root: Node3D


func setup(p_length: float, p_speed: float, shroud := true) -> void:
	length = p_length
	speed = p_speed
	var pm := PhysicsMaterial.new()
	pm.friction = 1.0
	physics_material_override = pm

	var steel := MatKit.pbr(Color(0.72, 0.74, 0.76), 0.32, 1.0, 0.05, 0.4, 4.0)
	var rubber := MatKit.pbr(Color(0.05, 0.05, 0.055), 0.75, 0.0, 0.2, 0.6, 8.0)
	var black := MatKit.pbr(Color(0.03, 0.03, 0.035), 0.55)
	_solid(Vector3(length, HEIGHT, WIDTH + 0.2), Vector3(0, HEIGHT / 2, 0))
	MeshKit.add(self, MeshKit.box(Vector3(length, HEIGHT - 0.05, WIDTH + 0.2)), steel, Vector3(0, (HEIGHT - 0.05) / 2, 0))
	MeshKit.add(self, MeshKit.box(Vector3(length, 0.08, WIDTH + 0.22)), black, Vector3(0, 0.04, 0))
	_slat_root = Node3D.new()
	add_child(_slat_root)
	var n := int(length / 0.26)
	for i in n:
		_slats.append(MeshKit.add(_slat_root, MeshKit.box(Vector3(0.245, 0.025, WIDTH)), rubber, Vector3(-length / 2 + 0.13 + i * 0.26, HEIGHT - 0.03, 0)))
	for side in [-1.0, 1.0]:
		var p := Vector3(0, HEIGHT + 0.02, side * (WIDTH / 2 + 0.07))
		MeshKit.add(self, MeshKit.rounded_box(Vector3(length, 0.1, 0.1), 0.045, 3), black, p)
		_solid(Vector3(length, 0.1, 0.1), p)
	if shroud:
		_build_shroud()
	_update_velocity()


func _build_shroud() -> void:
	# Shroud and rubber flaps where bags come in from airside.
	var shroud_mat := MatKit.pbr(Color(0.45, 0.47, 0.5), 0.45, 0.8, 0.05, 0.3, 2.0)
	var shroud_pos := Vector3(-length / 2 - 0.4, 0.75, 0)
	MeshKit.add(self, MeshKit.box(Vector3(1.4, 1.5, WIDTH + 0.5)), shroud_mat, shroud_pos)
	_solid(Vector3(1.4, 1.5, WIDTH + 0.5), shroud_pos)
	MeshKit.add(self, MeshKit.box(Vector3(0.05, 0.2, WIDTH + 0.5)), Hall.hazard_mat(), Vector3(-length / 2 + 0.31, 1.42, 0))
	var flap := MatKit.pbr(Color(0.02, 0.02, 0.02), 0.5)
	for i in 9:
		MeshKit.add(self, MeshKit.box(Vector3(0.01, 0.75, 0.115)), flap, Vector3(-length / 2 + 0.3, 0.92, -WIDTH / 2 + 0.06 + i * 0.125), Vector3(0, 0, randf_range(-5, 5)))


## Where new bags appear, in global space.
func spawn_point() -> Vector3:
	return to_global(Vector3(-length / 2 + 0.6, HEIGHT, 0))


## Global position a worker stands at to pick from the belt near `x_local`.
func pickup_stand(global_near: Vector3) -> Vector3:
	var local := to_local(global_near)
	local.x = clampf(local.x, -length / 2 + 1.0, length / 2 - 0.5)
	return to_global(Vector3(local.x, 0, pickup_side * (WIDTH / 2 + 0.75)))


func set_running(on: bool) -> void:
	running = on
	_update_velocity()


func _update_velocity() -> void:
	if is_inside_tree():
		constant_linear_velocity = global_basis.x * (speed if running else 0.0)


func _ready() -> void:
	_update_velocity()


func _process(delta: float) -> void:
	if not running:
		return
	for s in _slats:
		s.position.x += speed * delta
		if s.position.x > length / 2:
			s.position.x -= length


func _solid(size: Vector3, pos: Vector3) -> void:
	var cs := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = size
	cs.shape = bs
	cs.position = pos
	add_child(cs)
