class_name ArrivalsHall
extends Node3D
## The public arrivals hall on the other side of the make-up hall's front
## wall. Each outgoing belt feeds one carousel here; passengers come in from
## the gates, wait for their bag, grab it and head for the exit.

const WALL_Z := 9.15 # arrivals side of the shared wall
const FAR_Z := 27.5
const HALF_X := 13.0
const HEIGHT := 7.0
const CAROUSEL_Z := 17.0
const ENTRANCE := Vector3(-6.0, 0, 27.0)
const EXIT := Vector3(6.0, 0, 27.0)
const MAX_PASSENGERS := 14

var carousels := {} # destination -> Carousel
var _spawn_t := 0.0
var _seed := 1


func build(door_x: Vector2) -> void:
	name = "ArrivalsHall"
	var tiles := MatKit.grimy(Color(0.6, 0.59, 0.56), 0.28, 0.08, 0.35, 0.06)
	_solid(Vector3(HALF_X * 2, 0.2, FAR_Z - 9.5), Vector3(0, -0.1, (FAR_Z + 9.5) / 2), tiles)
	var wall := MatKit.pbr(Color(0.8, 0.81, 0.82), 0.9)
	var accent := MatKit.pbr(Color(0.12, 0.28, 0.52), 0.4)
	var depth := FAR_Z - WALL_Z
	_solid(Vector3(HALF_X * 2 + 0.6, HEIGHT, 0.3), Vector3(0, HEIGHT / 2, FAR_Z + 0.15), wall)
	_solid(Vector3(0.3, HEIGHT, depth), Vector3(-HALF_X - 0.15, HEIGHT / 2, WALL_Z + depth / 2), wall)
	_solid(Vector3(0.3, HEIGHT, depth), Vector3(HALF_X + 0.15, HEIGHT / 2, WALL_Z + depth / 2), null)
	# Public-side cladding on the shared wall, with a gap for the staff door.
	var clad_left := door_x.x + HALF_X
	var clad_right := HALF_X - door_x.y
	MeshKit.add(self, MeshKit.box(Vector3(clad_left, HEIGHT, 0.04)), wall, Vector3(-HALF_X + clad_left / 2, HEIGHT / 2, WALL_Z + 0.02))
	MeshKit.add(self, MeshKit.box(Vector3(clad_right, HEIGHT, 0.04)), wall, Vector3(HALF_X - clad_right / 2, HEIGHT / 2, WALL_Z + 0.02))
	MeshKit.add(self, MeshKit.box(Vector3(door_x.y - door_x.x, HEIGHT - 2.4, 0.04)), wall, Vector3((door_x.x + door_x.y) / 2, 2.4 + (HEIGHT - 2.4) / 2, WALL_Z + 0.02))
	MeshKit.add(self, MeshKit.box(Vector3(HALF_X * 2, 0.5, 0.06)), accent, Vector3(0, 3.1, WALL_Z + 0.04))
	MeshKit.add(self, MeshKit.box(Vector3(HALF_X * 2, 0.5, 0.06)), accent, Vector3(0, 3.1, FAR_Z - 0.02))
	# Glass curtain wall with daylight on the right.
	var glass := MatKit.emissive(Color(0.72, 0.84, 1.0), 1.5)
	var mullion := MatKit.pbr(Color(0.3, 0.32, 0.35), 0.4, 0.8)
	for i in 5:
		var z := WALL_Z + 1.9 + i * 3.6
		MeshKit.add(self, MeshKit.box(Vector3(0.06, 6.2, 3.4)), glass, Vector3(HALF_X - 0.02, 3.3, z))
		MeshKit.add(self, MeshKit.box(Vector3(0.18, HEIGHT, 0.15)), mullion, Vector3(HALF_X - 0.05, HEIGHT / 2, z + 1.8))
	var sun := OmniLight3D.new()
	sun.position = Vector3(HALF_X - 2.0, 4.0, (WALL_Z + FAR_Z) / 2)
	sun.omni_range = 12.0
	sun.light_energy = 1.2
	sun.light_color = Color(0.85, 0.92, 1.0)
	add_child(sun)
	# Ceiling with light panels.
	MeshKit.add(self, MeshKit.box(Vector3(HALF_X * 2, 0.2, depth)), MatKit.pbr(Color(0.9, 0.9, 0.9), 0.8), Vector3(0, HEIGHT + 0.1, WALL_Z + depth / 2))
	var panel := MatKit.emissive(Color(1.0, 0.98, 0.94), 3.0)
	for x in [-8.0, -2.5, 3.0, 8.5]:
		for z in [12.5, 18.0, 23.5]:
			MeshKit.add(self, MeshKit.box(Vector3(1.4, 0.03, 1.4)), panel, Vector3(x, HEIGHT - 0.01, z))
			var l := OmniLight3D.new()
			l.position = Vector3(x, HEIGHT - 1.0, z)
			l.omni_range = 9.0
			l.light_energy = 1.0
			l.light_color = Color(1.0, 0.97, 0.92)
			add_child(l)
	var probe := ReflectionProbe.new()
	probe.size = Vector3(HALF_X * 2, HEIGHT, depth)
	probe.position = Vector3(0, HEIGHT / 2, WALL_Z + depth / 2)
	probe.box_projection = true
	add_child(probe)

	_doorway(ENTRANCE, "FROM GATES  ↓", Color(0.12, 0.28, 0.52))
	_doorway(EXIT, "EXIT  ·  TAXIS  ·  TRAINS", Color(0.08, 0.45, 0.2))
	_staff_door(door_x)
	_dressing()


## Builds the carousel for a route once it's open. Its feed portal sits right
## behind the outgoing belt that feeds it.
func open_route(dest: int, x: float, number: int) -> Carousel:
	if carousels.has(dest):
		return carousels[dest]
	var c := Carousel.new()
	c.name = "Carousel_%s" % Destinations.code(dest)
	c.position = Vector3(x, 0, CAROUSEL_Z)
	add_child(c)
	c.setup(dest, WALL_Z - CAROUSEL_Z, number)
	var portal := WallPortal.new()
	portal.position = Vector3(x, 0, WALL_Z + 0.05)
	add_child(portal)
	portal.setup("", Vector2(1.4, 0.9), 1.0, "public")
	c.set_meta("portal", portal)
	carousels[dest] = c
	return c


func receive(dest: int, visual: Node3D, size: Vector3) -> void:
	var c: Carousel = carousels.get(dest)
	if c == null:
		visual.queue_free()
		return
	(c.get_meta("portal") as WallPortal).nudge()
	c.receive(visual, size)


func set_running(on: bool) -> void:
	for c: Carousel in carousels.values():
		c.running = on


func clear() -> void:
	for p in get_tree().get_nodes_in_group("passengers"):
		p.queue_free()
	for c: Carousel in carousels.values():
		for b in c.bags:
			(b["node"] as Node3D).queue_free()
		c.bags.clear()


func _process(delta: float) -> void:
	_spawn_t -= delta
	if _spawn_t > 0.0:
		return
	_spawn_t = 1.3
	var all := get_tree().get_nodes_in_group("passengers")
	if all.size() >= MAX_PASSENGERS:
		return
	# Send someone for the carousel that needs people most.
	var best: Carousel = null
	var best_need := 0
	for c: Carousel in carousels.values():
		var waiting := 0
		for p: Passenger in all:
			if p.carousel == c and not p.has_bag() and p.step != Passenger.Step.LEAVE:
				waiting += 1
		var unowned := 0
		for b in c.bags:
			if b["owner"] == null:
				unowned += 1
		var need := mini(unowned + 1, 4) - waiting
		if need > best_need:
			best_need = need
			best = c
	if best:
		spawn_passenger(best)


func spawn_passenger(c: Carousel) -> Passenger:
	var p := Passenger.new()
	add_child(p)
	_seed += 1
	p.setup(c, ENTRANCE + Vector3(randf_range(-0.8, 0.8), 0, 0), EXIT + Vector3(randf_range(-0.8, 0.8), 0, 0.3), _seed * 7919)
	return p


func _doorway(pos: Vector3, text: String, col: Color) -> void:
	var frame := MatKit.pbr(Color(0.35, 0.37, 0.4), 0.3, 0.9)
	var dark := MatKit.pbr(Color(0.05, 0.06, 0.07), 0.2, 0.3)
	MeshKit.add(self, MeshKit.box(Vector3(3.0, 2.8, 0.05)), dark, Vector3(pos.x, 1.4, FAR_Z - 0.03))
	MeshKit.add(self, MeshKit.box(Vector3(3.2, 0.15, 0.1)), frame, Vector3(pos.x, 2.85, FAR_Z - 0.05))
	for s in [-1.0, 1.0]:
		MeshKit.add(self, MeshKit.box(Vector3(0.1, 2.8, 0.1)), frame, Vector3(pos.x + s * 1.55, 1.4, FAR_Z - 0.05))
		MeshKit.add(self, MeshKit.box(Vector3(0.75, 2.6, 0.03)), MatKit.emissive(Color(0.55, 0.7, 0.85), 0.5), Vector3(pos.x + s * 1.1, 1.35, FAR_Z - 0.08))
	MeshKit.add(self, MeshKit.box(Vector3(3.6, 0.5, 0.08)), MatKit.pbr(col, 0.5), Vector3(pos.x, 3.35, FAR_Z - 0.06))
	var l := Label3D.new()
	l.text = text
	l.font_size = 64
	l.pixel_size = 0.0042
	l.outline_size = 0
	l.position = Vector3(pos.x, 3.35, FAR_Z - 0.11)
	l.rotation_degrees.y = 180
	add_child(l)


func _staff_door(door_x: Vector2) -> void:
	var w := door_x.y - door_x.x
	var cx := (door_x.x + door_x.y) / 2
	var frame := MatKit.pbr(Color(0.35, 0.37, 0.4), 0.3, 0.9)
	for z in [WALL_Z + 0.06, WALL_Z - 0.36]:
		MeshKit.add(self, MeshKit.box(Vector3(w + 0.2, 0.12, 0.08)), frame, Vector3(cx, 2.46, z))
		for s in [-1.0, 1.0]:
			MeshKit.add(self, MeshKit.box(Vector3(0.1, 2.4, 0.08)), frame, Vector3(cx + s * (w / 2 + 0.05), 1.2, z))
	var plate := Node3D.new()
	plate.position = Vector3(cx, 2.8, WALL_Z + 0.07)
	add_child(plate)
	MeshKit.add(plate, MeshKit.box(Vector3(1.4, 0.3, 0.04)), MatKit.pbr(Color(0.75, 0.08, 0.05), 0.5), Vector3.ZERO)
	var l := Label3D.new()
	l.text = "STAFF ONLY"
	l.font_size = 56
	l.pixel_size = 0.004
	l.outline_size = 0
	l.position.z = 0.03
	plate.add_child(l)
	var inside := Node3D.new()
	inside.position = Vector3(cx, 2.8, WALL_Z - 0.38)
	inside.rotation_degrees.y = 180
	add_child(inside)
	MeshKit.add(inside, MeshKit.box(Vector3(1.6, 0.3, 0.04)), MatKit.pbr(Color(0.12, 0.28, 0.52), 0.5), Vector3.ZERO)
	var l2 := Label3D.new()
	l2.text = "ARRIVALS HALL"
	l2.font_size = 56
	l2.pixel_size = 0.0024
	l2.outline_size = 0
	l2.position.z = 0.03
	inside.add_child(l2)


func _dressing() -> void:
	# Big wayfinding sign.
	var sign := Node3D.new()
	sign.position = Vector3(0, 5.2, 24.0)
	sign.rotation_degrees.y = 180
	add_child(sign)
	MeshKit.add(sign, MeshKit.box(Vector3(6.0, 0.7, 0.1)), MatKit.pbr(Color(0.08, 0.08, 0.1), 0.4), Vector3.ZERO)
	var s := Label3D.new()
	s.text = "BAGGAGE RECLAIM   1 · 2 · 3 · 4"
	s.font_size = 72
	s.pixel_size = 0.0055
	s.modulate = Color(1.0, 0.82, 0.1)
	s.outline_size = 0
	s.position.z = 0.06
	sign.add_child(s)
	# Baggage services counter on the open side of the hall.
	var counter := MatKit.pbr(Color(0.85, 0.86, 0.88), 0.35, 0.2)
	var top := MatKit.pbr(Color(0.12, 0.28, 0.52), 0.3)
	_solid(Vector3(0.8, 1.05, 3.2), Vector3(9.6, 0.525, 13.5), counter)
	MeshKit.add(self, MeshKit.box(Vector3(0.9, 0.05, 3.3)), top, Vector3(9.6, 1.07, 13.5))
	var o := HumanArt.random_options(RandomNumberGenerator.new(), "jacket")
	o["shirt"] = Color(0.12, 0.28, 0.52)
	o["role"] = "agent"
	var agent := HumanArt.build(self, o)
	agent.position = Vector3(10.5, 0, 13.3)
	agent.rotation_degrees.y = 90.0
	var desk_sign := Node3D.new()
	desk_sign.position = Vector3(10.0, 3.0, 13.5)
	desk_sign.rotation_degrees.y = -90.0
	add_child(desk_sign)
	MeshKit.add(desk_sign, MeshKit.box(Vector3(3.0, 0.5, 0.08)), top, Vector3.ZERO)
	var ds := Label3D.new()
	ds.text = "BAGGAGE SERVICES  ·  LOST & FOUND"
	ds.font_size = 56
	ds.pixel_size = 0.0035
	ds.outline_size = 0
	ds.position.z = 0.05
	desk_sign.add_child(ds)
	for x in [-0.9, 0.9]:
		MeshKit.add(self, MeshKit.cylinder(0.015, 3.8, 8), MatKit.pbr(Color(0.6, 0.6, 0.6), 0.3, 1.0), Vector3(10.0, 5.1, 13.5 + x))
	# Trolley bay along the left wall.
	for i in 6:
		_trolley(Vector3(-12.2, 0, 21.0 + i * 0.45), 90.0)
	# Benches by the glass.
	var seat := MatKit.pbr(Color(0.2, 0.22, 0.26), 0.5, 0.6)
	var leg := MatKit.pbr(Color(0.6, 0.62, 0.65), 0.3, 1.0)
	for z in [13.0, 20.0]:
		MeshKit.add(self, MeshKit.rounded_box(Vector3(0.6, 0.08, 2.4), 0.03, 2), seat, Vector3(11.8, 0.45, z))
		MeshKit.add(self, MeshKit.rounded_box(Vector3(0.08, 0.45, 2.4), 0.03, 2), seat, Vector3(12.1, 0.72, z))
		for dz in [-1.0, 1.0]:
			MeshKit.add(self, MeshKit.box(Vector3(0.5, 0.42, 0.05)), leg, Vector3(11.8, 0.21, z + dz))
	# Planters.
	var pot := MatKit.pbr(Color(0.3, 0.3, 0.32), 0.6)
	var green := MatKit.pbr(Color(0.15, 0.35, 0.12), 0.8, 0.0, 0.5, 0.9, 6.0)
	for p in [Vector3(-12.0, 0, 10.5), Vector3(12.0, 0, 26.5), Vector3(-1.0, 0, 26.6)]:
		MeshKit.add(self, MeshKit.cylinder(0.35, 0.7, 20), pot, p + Vector3(0, 0.35, 0))
		var bush := SphereMesh.new()
		bush.radius = 0.55
		bush.height = 1.2
		MeshKit.add(self, bush, green, p + Vector3(0, 1.2, 0))


func _trolley(pos: Vector3, yaw: float) -> void:
	var metal := MatKit.pbr(Color(0.7, 0.72, 0.75), 0.3, 1.0)
	var n := Node3D.new()
	n.position = pos
	n.rotation_degrees.y = yaw
	add_child(n)
	MeshKit.add(n, MeshKit.box(Vector3(0.55, 0.03, 0.9)), metal, Vector3(0, 0.25, 0))
	MeshKit.add(n, MeshKit.box(Vector3(0.55, 0.7, 0.03)), metal, Vector3(0, 0.6, 0.45), Vector3(-15, 0, 0))
	MeshKit.add(n, MeshKit.cylinder(0.02, 0.6, 10), MatKit.pbr(Color(0.1, 0.1, 0.1), 0.5), Vector3(0, 1.0, 0.55), Vector3(0, 0, 90))
	for x in [-0.25, 0.25]:
		for z in [-0.4, 0.4]:
			MeshKit.add(n, MeshKit.cylinder(0.07, 0.04, 14), MatKit.pbr(Color(0.08, 0.08, 0.08), 0.6), Vector3(x, 0.07, z), Vector3(0, 0, 90))


func _solid(size: Vector3, pos: Vector3, mat: Material) -> void:
	var body := StaticBody3D.new()
	body.position = pos
	var cs := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = size
	cs.shape = bs
	body.add_child(cs)
	if mat:
		MeshKit.add(body, MeshKit.box(size), mat, Vector3.ZERO)
	add_child(body)
