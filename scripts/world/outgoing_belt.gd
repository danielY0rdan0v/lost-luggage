class_name OutgoingBelt
extends Node3D
## One belt per flight. You drop a bag on its loading end; the belt checks the
## tag and carries it through the wall to that flight's carousel in arrivals.
## The node's origin is the loading end; the belt runs along local +X.

signal bag_landed(bag: Bag, belt: OutgoingBelt)
signal bag_delivered(bag: Bag, belt: OutgoingBelt)

var destination := 0
var length := 8.4
var conveyor: Conveyor
var portal: WallPortal

var _judge: Area3D
var _exit: Area3D
var _lamp_mat: StandardMaterial3D
var _lamp_light: OmniLight3D
var _flash_t := 0.0


func setup(dest: int, p_length: float, wall_x: float, number: int) -> void:
	destination = dest
	length = p_length
	add_to_group("outgoing_belts")
	conveyor = Conveyor.new()
	conveyor.name = "Conveyor"
	conveyor.position = Vector3(length / 2, 0, 0)
	add_child(conveyor)
	conveyor.setup(length, 1.2, false)
	conveyor.set_meta("outgoing", self)
	var col := Destinations.color(dest)

	# Colour stripe along both rails so you can tell the belts apart at a glance.
	var stripe := MatKit.emissive(col, 0.6)
	for side in [-1.0, 1.0]:
		MeshKit.add(self, MeshKit.box(Vector3(length - 0.4, 0.03, 0.02)), stripe, Vector3(length / 2 + 0.2, Conveyor.HEIGHT - 0.06, side * (Conveyor.WIDTH / 2 + 0.11)))
	# Loading end: bumper, floor box in flight colour.
	var bumper := MatKit.pbr(Color(0.9, 0.7, 0.05), 0.5)
	MeshKit.add(self, MeshKit.rounded_box(Vector3(0.16, 0.16, 1.4), 0.06, 3), bumper, Vector3(-0.02, Conveyor.HEIGHT + 0.08, 0))
	var paint := MatKit.pbr(col.darkened(0.15), 0.7)
	for z in [-0.85, 0.85]:
		MeshKit.add(self, MeshKit.box(Vector3(1.6, 0.004, 0.08)), paint, Vector3(-0.6, 0.003, z))
	MeshKit.add(self, MeshKit.box(Vector3(0.08, 0.004, 1.78)), paint, Vector3(-1.4, 0.003, 0))
	var floor_l := Label3D.new()
	floor_l.text = Destinations.code(dest)
	floor_l.font_size = 160
	floor_l.pixel_size = 0.004
	floor_l.outline_size = 0
	floor_l.modulate = col.darkened(0.1)
	floor_l.rotation_degrees = Vector3(-90, 90, 0)
	floor_l.position = Vector3(-0.7, 0.006, 0)
	add_child(floor_l)
	_build_sign(col)

	# Wall portal at the far end, facing back into the room.
	portal = WallPortal.new()
	portal.position = Vector3(wall_x, 0, 0)
	portal.rotation_degrees.y = -90.0
	add_child(portal)
	portal.setup("BELT %d" % number, Vector2(1.7, 1.15), 0.5)

	_judge = _area(Vector3(length - 1.6, 1.0, Conveyor.WIDTH), Vector3((length - 1.6) / 2 + 0.05, Conveyor.HEIGHT + 0.5, 0))
	_exit = _area(Vector3(0.6, 1.2, Conveyor.WIDTH + 0.2), Vector3(length - 1.1, Conveyor.HEIGHT + 0.5, 0))


func _build_sign(col: Color) -> void:
	var n := Node3D.new()
	n.position = Vector3(-0.35, 0, -0.95)
	add_child(n)
	var post := MatKit.pbr(Color(0.25, 0.27, 0.3), 0.4, 0.8)
	MeshKit.add(n, MeshKit.cylinder(0.035, 2.0, 12), post, Vector3(0, 1.0, 0))
	var panel := Node3D.new()
	panel.position = Vector3(0, 2.05, 0.55)
	panel.rotation_degrees.y = -90.0 # face the aisle (local -X)
	n.add_child(panel)
	MeshKit.add(panel, MeshKit.rounded_box(Vector3(1.3, 0.62, 0.08), 0.02, 2), MatKit.pbr(Color(0.04, 0.04, 0.05), 0.4), Vector3.ZERO)
	MeshKit.add(panel, MeshKit.box(Vector3(1.22, 0.15, 0.01)), MatKit.emissive(col, 1.8), Vector3(0, 0.2, 0.045))
	var l := Label3D.new()
	l.text = "%s  %s\n%s" % [Destinations.code(destination), Destinations.flight(destination), Destinations.city(destination).to_upper()]
	l.font_size = 56
	l.pixel_size = 0.0035
	l.outline_size = 0
	l.position = Vector3(0, -0.06, 0.05)
	panel.add_child(l)
	# Status lamp: flashes green for a good bag, red for a wrong one.
	_lamp_mat = MatKit.emissive(Color(0.2, 0.2, 0.2), 0.3)
	MeshKit.add(panel, SphereMesh.new(), _lamp_mat, Vector3(0.55, 0.2, 0.06), Vector3.ZERO, Vector3.ONE * 0.09)
	_lamp_light = OmniLight3D.new()
	_lamp_light.omni_range = 2.5
	_lamp_light.light_energy = 0.0
	_lamp_light.position = Vector3(0.55, 0.2, 0.3)
	panel.add_child(_lamp_light)
	var light := OmniLight3D.new()
	light.light_color = col.lerp(Color.WHITE, 0.5)
	light.light_energy = 0.5
	light.omni_range = 2.2
	light.position = Vector3(0, 0, 0.5)
	panel.add_child(light)


func flash(good: bool) -> void:
	var c := Color(0.2, 1.0, 0.3) if good else Color(1.0, 0.15, 0.1)
	_lamp_mat.albedo_color = c
	_lamp_mat.emission = c
	_lamp_light.light_color = c
	_flash_t = 1.2


func set_running(on: bool, speed: float) -> void:
	conveyor.speed = speed
	conveyor.set_running(on)
	portal.set_flashing(on)


func load_stand() -> Vector3:
	return to_global(Vector3(-0.6, 0, 0))


func drop_point() -> Vector3:
	return to_global(Vector3(randf_range(0.5, 0.9), Conveyor.HEIGHT + 0.45, randf_range(-0.1, 0.1)))


func describe() -> String:
	return "Belt %s  %s  ·  %s  →  arrivals" % [Destinations.code(destination), Destinations.city(destination), Destinations.flight(destination)]


func _physics_process(delta: float) -> void:
	if _flash_t > 0.0:
		_flash_t -= delta
		var k := clampf(_flash_t / 1.2, 0.0, 1.0)
		_lamp_mat.emission_energy_multiplier = 0.3 + 5.0 * k
		_lamp_light.light_energy = 1.5 * k
	for body in _judge.get_overlapping_bodies():
		var bag := body as Bag
		if bag and bag.can_be_judged() and bag.linear_velocity.length() < 3.0:
			bag_landed.emit(bag, self)
	for body in _exit.get_overlapping_bodies():
		var bag := body as Bag
		if bag == null or bag.holder != null:
			continue
		if bag.state == Bag.State.LOOSE and bag.can_be_judged():
			bag_landed.emit(bag, self)
		if bag.state == Bag.State.SORTED and not bag.leaving:
			portal.nudge()
			bag.ride_out(global_basis.x, func() -> void: bag_delivered.emit(bag, self))


func _area(size: Vector3, pos: Vector3) -> Area3D:
	var a := Area3D.new()
	a.collision_layer = 0
	a.collision_mask = Layers.BAGS
	var cs := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = size
	cs.shape = bs
	cs.position = pos
	a.add_child(cs)
	add_child(a)
	return a
