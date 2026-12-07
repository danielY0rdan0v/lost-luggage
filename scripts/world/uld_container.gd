class_name UldContainer
extends StaticBody3D
## An airline luggage container (AKE style). Its open side faces local +Z.
## Reports bags that settle inside; the business rules decide what they pay.
## With destination == Destinations.UNCLAIMED it is the lost-bag cage.

signal bag_landed(bag: Bag, container: UldContainer)

var destination := 0
var _area: Area3D


func setup(dest: int) -> void:
	destination = dest
	add_to_group("containers")
	var unclaimed := dest == Destinations.UNCLAIMED
	var alu := MatKit.pbr(Color(0.7, 0.72, 0.74) if not unclaimed else Color(0.35, 0.37, 0.4), 0.42, 0.85, 0.04, 0.3, 1.0)
	var combiner := CSGCombiner3D.new()
	combiner.material_override = alu
	add_child(combiner)
	var outer := CSGPolygon3D.new()
	outer.polygon = PackedVector2Array([Vector2(-0.9, 0), Vector2(0.55, 0), Vector2(1.0, 0.55), Vector2(1.0, 1.55), Vector2(-0.9, 1.55)])
	outer.depth = 1.5
	outer.position.z = 0.75
	combiner.add_child(outer)
	var inner := CSGPolygon3D.new()
	inner.operation = CSGShape3D.OPERATION_SUBTRACTION
	inner.polygon = PackedVector2Array([Vector2(-0.85, 0.06), Vector2(0.52, 0.06), Vector2(0.95, 0.57), Vector2(0.95, 1.5), Vector2(-0.85, 1.5)])
	inner.depth = 1.5
	inner.position.z = 0.8
	combiner.add_child(inner)
	var rib := MatKit.pbr(Color(0.6, 0.62, 0.64), 0.35, 0.9)
	for z in [-0.6, -0.2, 0.2, 0.6]:
		MeshKit.add(self, MeshKit.box(Vector3(0.03, 1.5, 0.04)), rib, Vector3(-0.92, 0.775, z))
		MeshKit.add(self, MeshKit.box(Vector3(1.9, 0.03, 0.04)), rib, Vector3(0.05, 1.565, z))
	MeshKit.add(self, MeshKit.box(Vector3(1.5, 0.06, 1.55)), MatKit.pbr(Color(0.15, 0.15, 0.16), 0.6, 0.5), Vector3(-0.15, 0.03, 0))
	var curtain := MatKit.pbr(Color(0.75, 0.55, 0.1) if not unclaimed else Color(0.5, 0.1, 0.08), 0.8, 0.0, 0.4, 0.4, 6.0)
	MeshKit.add(self, MeshKit.cylinder(0.08, 1.85, 16), curtain, Vector3(0.05, 1.45, 0.76), Vector3(0, 0, 90))
	var edge := MatKit.pbr(Color(0.5, 0.52, 0.55), 0.3, 1.0)
	for x in [-0.9, 1.0]:
		MeshKit.add(self, MeshKit.box(Vector3(0.05, 1.55, 0.05)), edge, Vector3(x, 0.775, 0.75))

	# Placard.
	MeshKit.add(self, MeshKit.box(Vector3(0.7, 0.46, 0.02)), MatKit.pbr(Color(0.95, 0.95, 0.92), 0.6), Vector3(-0.45, 1.12, 0.77))
	MeshKit.add(self, MeshKit.box(Vector3(0.7, 0.12, 0.022)), MatKit.pbr(Destinations.color(dest), 0.5), Vector3(-0.45, 1.29, 0.77))
	var l := Label3D.new()
	l.text = "LOST BAGS" if unclaimed else "%s\n%s" % [Destinations.code(dest), Destinations.city(dest).to_upper()]
	l.font_size = 64
	l.pixel_size = 0.0028
	l.modulate = Color(0.05, 0.05, 0.05)
	l.outline_size = 0
	l.position = Vector3(-0.45, 1.06, 0.785)
	add_child(l)
	if not unclaimed:
		var serial := Label3D.new()
		serial.text = "AKE %05d  ·  %s" % [10000 + dest * 7919 % 89999, Destinations.flight(dest)]
		serial.font_size = 40
		serial.pixel_size = 0.003
		serial.modulate = Color(0.1, 0.1, 0.12)
		serial.outline_size = 0
		serial.position = Vector3(-0.1, 0.25, 0.755)
		add_child(serial)

	# Collision: floor, back, left wall, slanted side, right wall, roof.
	_solid(Vector3(1.9, 0.06, 1.5), Vector3(0.05, 0.03, 0))
	_solid(Vector3(1.9, 1.55, 0.05), Vector3(0.05, 0.775, -0.75))
	_solid(Vector3(0.05, 1.55, 1.5), Vector3(-0.9, 0.775, 0))
	_solid(Vector3(0.05, 1.0, 1.5), Vector3(1.0, 1.05, 0))
	_solid(Vector3(0.71, 0.05, 1.5), Vector3(0.775, 0.275, 0), Vector3(0, 0, 50.7))
	_solid(Vector3(1.9, 0.05, 1.5), Vector3(0.05, 1.55, 0))

	_area = Area3D.new()
	_area.collision_layer = 0
	_area.collision_mask = Layers.BAGS
	var cs := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = Vector3(1.7, 1.3, 1.3)
	cs.shape = bs
	cs.position = Vector3(0.0, 0.72, -0.05)
	_area.add_child(cs)
	add_child(_area)


## Global spot in front of the open side where a worker stands to load it.
func load_stand() -> Vector3:
	return to_global(Vector3(0.0, 0, 1.6))


## Global spot just inside, where a worker drops a bag.
func drop_point() -> Vector3:
	return to_global(Vector3(randf_range(-0.5, 0.4), 0.8, 0.1))


func _physics_process(_delta: float) -> void:
	if _area == null:
		return
	for body in _area.get_overlapping_bodies():
		var bag := body as Bag
		if bag and bag.can_be_judged() and bag.linear_velocity.length() < 3.0:
			bag_landed.emit(bag, self)


func _solid(size: Vector3, pos: Vector3, rot_deg: Vector3 = Vector3.ZERO) -> void:
	var cs := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = size
	cs.shape = bs
	cs.position = pos
	cs.rotation_degrees = rot_deg
	add_child(cs)
