class_name SortCart
extends StaticBody3D
## An open-top cart for one destination (or the "unclaimed" bin when
## destination is Destinations.UNCLAIMED). It doesn't judge bags itself; it
## reports bags that have settled inside and the game rules decide.

signal bag_landed(bag: Bag, cart: SortCart)

var destination := 0
var inner_size := Vector3(2.4, 0.8, 1.6)

var _area: Area3D


func setup(dest: int, p_inner_size: Vector3 = Vector3(2.4, 0.8, 1.6)) -> void:
	destination = dest
	inner_size = p_inner_size
	var accent := Destinations.color(dest)
	var metal := _mat(Color(0.42, 0.45, 0.5))
	metal.metallic = 0.7
	var rim := _mat(accent)
	rim.emission_enabled = true
	rim.emission = accent
	rim.emission_energy_multiplier = 0.6
	var floor_mat := _mat(accent.darkened(0.6))

	var t := 0.1
	var base := 0.15
	var s := inner_size
	_solid(Vector3(s.x + 2 * t, t, s.z + 2 * t), Vector3(0, base + t / 2, 0), floor_mat)
	_solid(Vector3(s.x + 2 * t, s.y, t), Vector3(0, base + s.y / 2, -(s.z / 2 + t / 2)), metal)
	_solid(Vector3(s.x + 2 * t, s.y, t), Vector3(0, base + s.y / 2, s.z / 2 + t / 2), metal)
	_solid(Vector3(t, s.y, s.z), Vector3(-(s.x / 2 + t / 2), base + s.y / 2, 0), metal)
	_solid(Vector3(t, s.y, s.z), Vector3(s.x / 2 + t / 2, base + s.y / 2, 0), metal)
	# Glowing rim and little wheels.
	var top := base + s.y + 0.03
	_box(Vector3(s.x + 2 * t + 0.02, 0.06, t + 0.02), Vector3(0, top, -(s.z / 2 + t / 2)), rim, true)
	_box(Vector3(s.x + 2 * t + 0.02, 0.06, t + 0.02), Vector3(0, top, s.z / 2 + t / 2), rim, true)
	_box(Vector3(t + 0.02, 0.06, s.z), Vector3(-(s.x / 2 + t / 2), top, 0), rim, true)
	_box(Vector3(t + 0.02, 0.06, s.z), Vector3(s.x / 2 + t / 2, top, 0), rim, true)
	var wheel := _mat(Color(0.05, 0.05, 0.05))
	for x in [-s.x / 2, s.x / 2]:
		for z in [-s.z / 2, s.z / 2]:
			_box(Vector3(0.18, 0.15, 0.08), Vector3(x, 0.075, z), wheel, false)

	# Sign on a post behind the cart, tilted back so the camera can read it.
	var sign_mat := _mat(accent.darkened(0.15))
	sign_mat.emission_enabled = true
	sign_mat.emission = accent
	sign_mat.emission_energy_multiplier = 0.2
	var sign_y := base + s.y + 1.0
	_box(Vector3(0.08, 1.0, 0.08), Vector3(0, base + s.y + 0.5, -(s.z / 2 + t)), metal, false)
	var board := Node3D.new()
	board.position = Vector3(0, sign_y, -(s.z / 2 + t))
	board.rotation_degrees.x = -50.0
	add_child(board)
	var panel := MeshInstance3D.new()
	var pm := BoxMesh.new()
	pm.size = Vector3(2.2, 0.9, 0.06)
	panel.mesh = pm
	panel.material_override = sign_mat
	board.add_child(panel)
	var label := Label3D.new()
	if dest == Destinations.UNCLAIMED:
		label.text = "UNCLAIMED"
		label.font_size = 72
	else:
		label.text = "%s  %s" % [Destinations.code(dest), Destinations.city(dest)]
		label.font_size = 64
	label.pixel_size = 0.0055
	label.outline_size = 16
	label.modulate = Color.WHITE
	label.outline_modulate = Color(0, 0, 0, 0.8)
	label.position = Vector3(0, 0, 0.04)
	board.add_child(label)

	_area = Area3D.new()
	var cs := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = Vector3(s.x - 0.1, s.y + 0.2, s.z - 0.1)
	cs.shape = bs
	cs.position = Vector3(0, base + t + (s.y + 0.2) / 2, 0)
	_area.add_child(cs)
	add_child(_area)


func _physics_process(_delta: float) -> void:
	if _area == null:
		return
	for body in _area.get_overlapping_bodies():
		var bag := body as Bag
		if bag and bag.can_be_judged() and bag.linear_velocity.length() < 4.0:
			bag_landed.emit(bag, self)


func _solid(box_size: Vector3, pos: Vector3, mat: Material) -> void:
	var cs := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = box_size
	cs.shape = bs
	cs.position = pos
	add_child(cs)
	_box(box_size, pos, mat, false)


func _box(box_size: Vector3, pos: Vector3, mat: Material, no_shadow: bool) -> void:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = box_size
	mi.mesh = bm
	mi.material_override = mat
	mi.position = pos
	if no_shadow:
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)


static func _mat(c: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.roughness = 0.6
	return m
