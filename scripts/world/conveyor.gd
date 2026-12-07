class_name Conveyor
extends StaticBody3D
## A baggage belt. `constant_linear_velocity` makes the physics engine carry
## anything resting on it; the stripes are just there so you can see it move.

var length := 18.0
var width := 1.6
var height := 0.8
var speed := 1.8

var _stripes: Array[MeshInstance3D] = []


func setup(p_length: float, p_width: float, p_height: float, p_speed: float) -> void:
	length = p_length
	width = p_width
	height = p_height
	speed = p_speed
	constant_linear_velocity = Vector3(speed, 0.0, 0.0)
	var pm := PhysicsMaterial.new()
	pm.friction = 1.0
	physics_material_override = pm

	var frame_mat := _mat(Color(0.25, 0.27, 0.3), 0.4)
	frame_mat.metallic = 0.6
	var belt_mat := _mat(Color(0.06, 0.06, 0.07), 0.9)
	var stripe_mat := _mat(Color(0.35, 0.35, 0.33), 0.8)
	var rail_mat := _mat(Color(0.75, 0.6, 0.1), 0.5)

	_solid(Vector3(length, height, width), Vector3(0, height / 2, 0), frame_mat)
	_visual_box(Vector3(length, 0.02, width * 0.94), Vector3(0, height + 0.01, 0), belt_mat)
	for side in [-1.0, 1.0]:
		_solid(Vector3(length, 0.14, 0.08), Vector3(0, height + 0.07, side * (width / 2 + 0.04)), rail_mat)
	var n := int(length / 0.9)
	for i in n:
		var s := _visual_box(Vector3(0.1, 0.025, width * 0.9), Vector3(-length / 2 + i * length / n, height + 0.015, 0), stripe_mat)
		_stripes.append(s)


func _process(delta: float) -> void:
	for s in _stripes:
		s.position.x += speed * delta
		if s.position.x > length / 2:
			s.position.x -= length


func _solid(box_size: Vector3, pos: Vector3, mat: Material) -> void:
	var cs := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = box_size
	cs.shape = bs
	cs.position = pos
	add_child(cs)
	_visual_box(box_size, pos, mat)


func _visual_box(box_size: Vector3, pos: Vector3, mat: Material) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = box_size
	mi.mesh = bm
	mi.material_override = mat
	mi.position = pos
	add_child(mi)
	return mi


static func _mat(c: Color, rough: float) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.roughness = rough
	return m
