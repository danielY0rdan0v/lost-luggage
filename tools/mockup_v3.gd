extends SceneTree
## Renders mockups for the "real airport" redesign to user://v3_*.png:
## the incoming belt out of the wall, outgoing belts per flight, and the
## arrivals hall where passengers collect their bags.

var rng := RandomNumberGenerator.new()
var w: Node3D
var arrivals_sun: DirectionalLight3D


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	rng.seed = 21
	w = Node3D.new()
	root.add_child(w)
	Hall.build(w)
	_makeup_room()
	_arrivals_hall(Vector3(0, 0, 40))

	var player := Player.new()
	w.add_child(player)
	player.controls_enabled = false
	await _frames(2)

	var only_arrivals := OS.get_cmdline_user_args().has("arrivals")
	if only_arrivals:
		player.set_physics_process(false)
	# Shot 1: the incoming belt out of the wall.
	_place(player, Vector3(-4.6, 0, -0.9), Vector3(-12.8, 1.0, -2.6))
	if not only_arrivals:
		await _frames(6)
		await _save("v3_wall_belt")

	# Shot 2: outgoing belts with a porter loading one, holding a bag yourself.
	var bag := Bag.new()
	bag.setup(1, "suitcase", rng)
	w.add_child(bag)
	_place(player, Vector3(2.6, 0, -0.6), Vector3(-3.2, 0.55, 4.5))
	bag.global_position = player.hold_point()
	player.grab(bag)
	if not only_arrivals:
		await _frames(25)
		await _save("v3_outgoing_belts")

	# Shot 3: the arrivals hall.
	player.release()
	bag.queue_free()
	player.hands.visible = false
	player.set_physics_process(false) # the arrivals mockup has no floor collision
	arrivals_sun.light_energy = 0.7
	var env: Environment = (w.get_child(0) as WorldEnvironment).environment
	env.ambient_light_energy = 0.6
	env.tonemap_exposure = 0.85
	env.volumetric_fog_enabled = false
	_place(player, Vector3(4.2, 0, 46.2), Vector3(-0.8, 0.6, 39.8))
	await _frames(6)
	await _save("v3_arrivals")
	quit()


func _place(p: Player, pos: Vector3, look_at: Vector3) -> void:
	p.global_position = pos
	var to := look_at - (pos + Vector3.UP * Player.EYE_HEIGHT)
	p.rotation.y = atan2(-to.x, -to.z)
	p.camera.rotation.x = atan2(to.y, Vector2(to.x, to.z).length())


# ---------------------------------------------------------------- make-up room

func _makeup_room() -> void:
	var inbound := Conveyor.new()
	inbound.position = Vector3(-4.4, 0, -2.6)
	w.add_child(inbound)
	inbound.setup(16.9, 0.0, false)
	_portal(Vector3(-12.84, 0, -2.6), 90.0, "")
	# Bags arriving from airside.
	var x := -12.0
	while x < 3.0:
		var b := Node3D.new()
		w.add_child(b)
		var dest := rng.randi_range(0, 2)
		var sz := _random_bag(b, dest)
		b.position = Vector3(x + sz.x / 2, 0.5 + sz.y / 2, -2.6 + rng.randf_range(-0.15, 0.15))
		b.rotation_degrees.y = rng.randf_range(-20, 20)
		x += sz.x + rng.randf_range(0.6, 1.3)

	# Outgoing belts, one per flight, running through the front wall.
	var xs := [-7.0, -3.5, 0.0]
	for i in 3:
		var belt := Conveyor.new()
		belt.position = Vector3(xs[i], 0, 4.72)
		belt.rotation_degrees.y = -90.0
		w.add_child(belt)
		belt.setup(8.2, 0.0, false)
		_portal(Vector3(xs[i], 0, 8.84), 180.0, "BELT %d" % (i + 1))
		_load_sign(Vector3(xs[i] + 0.95, 0, 0.75), i)
		# A couple of bags already riding away to arrivals.
		for k in 2:
			var b := Node3D.new()
			w.add_child(b)
			var sz := _random_bag(b, i)
			b.position = Vector3(xs[i] + rng.randf_range(-0.1, 0.1), 0.5 + sz.y / 2, 3.0 + k * 2.6 + i * 0.4)
			b.rotation_degrees.y = 90 + rng.randf_range(-15, 15)
		var bumper := MatKit.pbr(Color(0.9, 0.7, 0.05), 0.5)
		MeshKit.add(w, MeshKit.rounded_box(Vector3(1.4, 0.16, 0.16), 0.06, 3), bumper, Vector3(xs[i], 0.58, 0.58))
	# A porter loading belt 2.
	var o := HumanArt.random_options(rng, "worker")
	o["pose"] = "carry"
	var porter := HumanArt.build(w, o)
	porter.position = Vector3(-3.5 - 0.9, 0, 0.15)
	porter.rotation_degrees.y = -150.0
	var held := Node3D.new()
	porter.get_node("Upper").add_child(held)
	held.position = Vector3(0, 0.12, -0.42)
	LuggageArt.suitcase(held, Vector3(0.6, 0.25, 0.4), LuggageArt.SHELL_COLORS[2], Destinations.color(1), "JFK")
	# Another porter walking back.
	var o2 := HumanArt.random_options(rng, "worker")
	o2["pose"] = "reach"
	var porter2 := HumanArt.build(w, o2)
	porter2.position = Vector3(-9.6, 0, -1.65)
	porter2.rotation_degrees.y = 0.0
	# Office desk.
	var desk := OfficeDesk.new()
	desk.position = Vector3(7.5, 0, 2.2)
	desk.rotation_degrees.y = 180.0
	w.add_child(desk)
	desk.setup()


## A hole in the wall with rubber flaps, a hazard frame and an amber beacon.
func _portal(wall_point: Vector3, yaw: float, label: String) -> void:
	var n := Node3D.new()
	n.position = wall_point
	n.rotation_degrees.y = yaw
	w.add_child(n)
	var hole := StandardMaterial3D.new()
	hole.albedo_color = Color(0.01, 0.01, 0.012)
	hole.roughness = 1.0
	MeshKit.add(n, MeshKit.box(Vector3(1.7, 1.25, 0.04)), hole, Vector3(0, 1.1, 0.0))
	var frame := Hall.hazard_mat()
	MeshKit.add(n, MeshKit.box(Vector3(2.1, 0.2, 0.12)), frame, Vector3(0, 1.82, 0.04))
	for x in [-0.95, 0.95]:
		MeshKit.add(n, MeshKit.box(Vector3(0.2, 1.4, 0.12)), frame, Vector3(x, 1.0, 0.04))
	var flap := MatKit.pbr(Color(0.03, 0.03, 0.03), 0.45, 0.0, 0.2, 0.6, 4.0)
	for i in 12:
		var f := MeshKit.add(n, MeshKit.box(Vector3(0.13, 1.15, 0.012)), flap, Vector3(-0.77 + i * 0.14, 1.12, 0.08))
		f.rotation_degrees.x = rng.randf_range(-4, 4)
	var amber := MatKit.emissive(Color(1.0, 0.55, 0.05), 4.0)
	MeshKit.add(n, MeshKit.cylinder(0.07, 0.12, 16), amber, Vector3(0.8, 2.05, 0.12))
	var lamp := OmniLight3D.new()
	lamp.light_color = Color(1.0, 0.55, 0.1)
	lamp.light_energy = 1.2
	lamp.omni_range = 3.0
	lamp.position = Vector3(0.8, 2.05, 0.4)
	n.add_child(lamp)
	if label != "":
		MeshKit.add(n, MeshKit.box(Vector3(1.2, 0.35, 0.05)), MatKit.pbr(Color(0.05, 0.06, 0.08), 0.5), Vector3(0, 2.25, 0.05))
		var l := Label3D.new()
		l.text = label
		l.font_size = 64
		l.pixel_size = 0.004
		l.outline_size = 0
		l.modulate = Color(1.0, 0.85, 0.3)
		l.position = Vector3(0, 2.25, 0.08)
		n.add_child(l)


## Backlit flight sign at the loading end of an outgoing belt.
func _load_sign(pos: Vector3, dest: int) -> void:
	var n := Node3D.new()
	n.position = pos
	w.add_child(n)
	var post := MatKit.pbr(Color(0.25, 0.27, 0.3), 0.4, 0.8)
	MeshKit.add(n, MeshKit.cylinder(0.035, 1.9, 12), post, Vector3(0, 0.95, 0))
	var panel := Node3D.new()
	panel.position = Vector3(-0.4, 1.95, 0)
	n.add_child(panel)
	MeshKit.add(panel, MeshKit.rounded_box(Vector3(1.3, 0.55, 0.08), 0.02, 2), MatKit.pbr(Color(0.04, 0.04, 0.05), 0.4), Vector3.ZERO)
	MeshKit.add(panel, MeshKit.box(Vector3(1.22, 0.14, 0.01)), MatKit.emissive(Destinations.color(dest), 1.6), Vector3(0, 0.17, -0.045))
	var l := Label3D.new()
	l.text = "%s  %s\n%s" % [Destinations.code(dest), Destinations.flight(dest), Destinations.city(dest).to_upper()]
	l.font_size = 56
	l.pixel_size = 0.0035
	l.outline_size = 0
	l.position = Vector3(0, -0.05, -0.05)
	l.rotation_degrees.y = 180
	panel.add_child(l)


func _random_bag(b: Node3D, dest: int) -> Vector3:
	match rng.randi() % 4:
		0:
			return LuggageArt.duffel(b, rng.randf_range(0.6, 0.72), 0.17, LuggageArt.FABRIC_COLORS[rng.randi() % LuggageArt.FABRIC_COLORS.size()], Destinations.color(dest), Destinations.code(dest))
		1:
			return LuggageArt.carton(b, Vector3(0.5, 0.36, 0.4), Destinations.color(dest), Destinations.code(dest))
		_:
			return LuggageArt.suitcase(b, Vector3(rng.randf_range(0.55, 0.72), rng.randf_range(0.24, 0.3), rng.randf_range(0.38, 0.46)), LuggageArt.SHELL_COLORS[rng.randi() % LuggageArt.SHELL_COLORS.size()], Destinations.color(dest), Destinations.code(dest))


# ---------------------------------------------------------------- arrivals hall

func _arrivals_hall(o: Vector3) -> void:
	var a := Node3D.new()
	a.position = o
	w.add_child(a)
	var tiles := MatKit.grimy(Color(0.55, 0.54, 0.52), 0.3, 0.08, 0.25, 0.05)
	MeshKit.add(a, MeshKit.box(Vector3(30, 0.2, 22)), tiles, Vector3(0, -0.1, 0))
	var wall := MatKit.grimy(Color(0.7, 0.71, 0.72), 0.7, 0.04, 0.2, 0.05)
	var accent := MatKit.pbr(Color(0.15, 0.3, 0.55), 0.4)
	MeshKit.add(a, MeshKit.box(Vector3(30, 7, 0.3)), wall, Vector3(0, 3.5, -8))
	MeshKit.add(a, MeshKit.box(Vector3(0.3, 7, 22)), wall, Vector3(-12, 3.5, 0))
	MeshKit.add(a, MeshKit.box(Vector3(30, 0.6, 0.32)), accent, Vector3(0, 3.0, -7.99))
	# Glass wall with daylight on the right.
	var glass := MatKit.emissive(Color(0.75, 0.85, 1.0), 1.6)
	for i in 6:
		MeshKit.add(a, MeshKit.box(Vector3(0.1, 6.5, 3.4)), glass, Vector3(12, 3.3, -7 + i * 3.6))
		MeshKit.add(a, MeshKit.box(Vector3(0.2, 7, 0.15)), MatKit.pbr(Color(0.3, 0.32, 0.35), 0.4, 0.8), Vector3(11.95, 3.5, -8.8 + i * 3.6))
	var ceil := MatKit.pbr(Color(0.92, 0.92, 0.92), 0.8)
	MeshKit.add(a, MeshKit.box(Vector3(30, 0.2, 22)), ceil, Vector3(0, 7.1, 0))
	var panel := MatKit.emissive(Color(1.0, 0.98, 0.94), 3.0)
	for x in [-8.0, -4.0, 0.0, 4.0, 8.0]:
		for z in [-5.0, -1.0, 3.0, 7.0]:
			MeshKit.add(a, MeshKit.box(Vector3(1.2, 0.03, 1.2)), panel, Vector3(x, 6.99, z))
			var l := OmniLight3D.new()
			l.position = Vector3(x, 6.0, z)
			l.omni_range = 10.0
			l.light_energy = 1.1
			l.light_color = Color(1.0, 0.97, 0.92)
			a.add_child(l)
	arrivals_sun = DirectionalLight3D.new()
	arrivals_sun.rotation_degrees = Vector3(-35, 70, 0)
	arrivals_sun.light_energy = 0.0
	arrivals_sun.shadow_enabled = true
	a.add_child(arrivals_sun)

	_carousel(a, Vector3(-0.5, 0, 0.5), 0)
	# Feed belt coming out of the back wall onto the carousel.
	_portal_local(a, Vector3(-0.5, 0, -7.84), 0.0)
	var feed_mat := MatKit.pbr(Color(0.72, 0.74, 0.76), 0.32, 1.0)
	var feed := MeshKit.add(a, MeshKit.box(Vector3(1.3, 0.12, 6.0)), feed_mat, Vector3(-0.5, 1.05, -4.85))
	feed.rotation_degrees.x = -9.0
	MeshKit.add(a, MeshKit.box(Vector3(1.1, 0.03, 6.0)), MatKit.pbr(Color(0.05, 0.05, 0.055), 0.75), Vector3(-0.5, 1.12, -4.85), Vector3(-9, 0, 0))

	# Overhead screen.
	var scr := Node3D.new()
	scr.position = Vector3(-0.5, 4.0, -1.5)
	a.add_child(scr)
	MeshKit.add(scr, MeshKit.rounded_box(Vector3(2.4, 0.9, 0.12), 0.02, 2), MatKit.pbr(Color(0.03, 0.03, 0.03), 0.3), Vector3.ZERO)
	MeshKit.add(scr, MeshKit.box(Vector3(2.3, 0.8, 0.01)), MatKit.emissive(Color(0.05, 0.12, 0.3), 1.2), Vector3(0, 0, 0.065))
	var t := Label3D.new()
	t.text = "BELT 1\nLH 903  LONDON\nBags arriving"
	t.font_size = 56
	t.pixel_size = 0.0045
	t.outline_size = 0
	t.position = Vector3(0, 0, 0.075)
	scr.add_child(t)
	for x in [-0.8, 0.8]:
		MeshKit.add(a, MeshKit.cylinder(0.02, 2.6, 8), MatKit.pbr(Color(0.6, 0.6, 0.6), 0.3, 1.0), Vector3(-0.5 + x, 5.75, -1.5))
	# Wayfinding sign.
	var sign := Node3D.new()
	sign.position = Vector3(6.5, 4.3, 3.0)
	sign.rotation_degrees.y = -60
	a.add_child(sign)
	MeshKit.add(sign, MeshKit.box(Vector3(3.0, 0.6, 0.08)), MatKit.pbr(Color(0.08, 0.08, 0.1), 0.4), Vector3.ZERO)
	var s := Label3D.new()
	s.text = "Baggage reclaim  1  ·  2  ·  3   →"
	s.font_size = 64
	s.pixel_size = 0.0045
	s.modulate = Color(1.0, 0.82, 0.1)
	s.outline_size = 0
	s.position.z = 0.05
	sign.add_child(s)

	# Passengers waiting, one grabbing her bag.
	var spots := [
		[Vector3(-3.6, 0, 3.0), 150.0, "wait"], [Vector3(-2.2, 0, 3.4), 175.0, "phone"],
		[Vector3(0.9, 0, 3.15), 185.0, "reach"], [Vector3(2.6, 0, 2.6), 215.0, "stand"],
		[Vector3(3.1, 0, -0.6), 260.0, "wait"], [Vector3(-4.3, 0, -1.2), 100.0, "stand"],
		[Vector3(-1.0, 0, 4.6), 170.0, "stand"], [Vector3(5.6, 0, 1.4), 240.0, "phone"],
	]
	for sp in spots:
		var opt := HumanArt.random_options(rng, "jacket" if rng.randf() < 0.4 else "casual")
		opt["pose"] = sp[2]
		var hmn := HumanArt.build(a, opt)
		hmn.position = sp[0]
		hmn.rotation_degrees.y = sp[1]
	# Trolleys and carry-on bags.
	for p in [Vector3(-3.0, 0, 4.0), Vector3(3.4, 0, 3.7)]:
		_trolley(a, p)
	for p in [Vector3(-2.0, 0, 3.9), Vector3(2.9, 0, 3.1)]:
		var b := Node3D.new()
		a.add_child(b)
		LuggageArt.suitcase(b, Vector3(0.55, 0.24, 0.38), LuggageArt.SHELL_COLORS[rng.randi() % 8], Color(0.5, 0.5, 0.5), "")
		b.position = p + Vector3(0, 0.36, 0)
		b.rotation_degrees = Vector3(0, rng.randf_range(0, 90), 90)


func _portal_local(parent: Node3D, pos: Vector3, yaw: float) -> void:
	var n := Node3D.new()
	n.position = pos
	n.rotation_degrees.y = yaw
	parent.add_child(n)
	var hole := StandardMaterial3D.new()
	hole.albedo_color = Color(0.01, 0.01, 0.012)
	MeshKit.add(n, MeshKit.box(Vector3(1.6, 1.0, 0.04)), hole, Vector3(0, 1.6, 0.0))
	var trim := MatKit.pbr(Color(0.6, 0.62, 0.65), 0.3, 1.0)
	MeshKit.add(n, MeshKit.box(Vector3(1.9, 0.12, 0.1)), trim, Vector3(0, 2.15, 0.04))
	var flap := MatKit.pbr(Color(0.03, 0.03, 0.03), 0.45)
	for i in 11:
		MeshKit.add(n, MeshKit.box(Vector3(0.13, 0.9, 0.012)), flap, Vector3(-0.7 + i * 0.14, 1.62, 0.07))


## An oval reclaim carousel with bags on it.
func _carousel(parent: Node3D, center: Vector3, dest: int) -> void:
	var n := Node3D.new()
	n.position = center
	parent.add_child(n)
	var straight := 5.0
	var r := 1.5
	var steel := MatKit.pbr(Color(0.75, 0.77, 0.79), 0.28, 1.0, 0.04, 0.4, 3.0)
	var slat := MatKit.pbr(Color(0.06, 0.06, 0.065), 0.7, 0.0, 0.2, 0.6, 8.0)
	var bumper := MatKit.pbr(Color(0.03, 0.03, 0.035), 0.5)
	# Centre island and outer skirt.
	MeshKit.add(n, MeshKit.rounded_box(Vector3(2 * r - 1.7, 0.5, straight + 2 * r - 1.7), 0.3, 4), steel, Vector3(0, 0.45, 0))
	var perim := _stadium_points(straight, r, 72)
	for i in perim.size():
		var p: Vector3 = perim[i]
		var q: Vector3 = perim[(i + 1) % perim.size()]
		var mid := (p + q) * 0.5
		var tangent := (q - p)
		var yaw := atan2(tangent.x, tangent.z)
		var outward := Vector3(tangent.z, 0, -tangent.x).normalized()
		if outward.dot(mid) < 0:
			outward = -outward
		var seg := tangent.length() * 1.6
		var s := MeshKit.add(n, MeshKit.box(Vector3(0.95, 0.03, seg)), slat, mid + Vector3(0, 0.42, 0))
		s.rotation.y = yaw
		var skirt := MeshKit.add(n, MeshKit.box(Vector3(0.06, 0.42, seg)), steel, mid + outward * 0.5 + Vector3(0, 0.21, 0))
		skirt.rotation.y = yaw
		var bump := MeshKit.add(n, MeshKit.box(Vector3(0.1, 0.08, seg)), bumper, mid + outward * 0.52 + Vector3(0, 0.46, 0))
		bump.rotation.y = yaw
	# Bags going round.
	for i in 9:
		var p: Vector3 = perim[int(i * perim.size() / 9.0 + rng.randi_range(0, 3)) % perim.size()]
		var b := Node3D.new()
		n.add_child(b)
		var sz := _random_bag(b, dest)
		b.position = p + Vector3(0, 0.44 + sz.y / 2, 0)
		b.rotation_degrees.y = rng.randf_range(0, 180)


func _stadium_points(straight: float, r: float, count: int) -> Array[Vector3]:
	var pts: Array[Vector3] = []
	var total := 2 * straight + 2 * PI * r
	for i in count:
		var d := total * i / count
		if d < straight:
			pts.append(Vector3(r, 0, -straight / 2 + d))
		elif d < straight + PI * r:
			var a := (d - straight) / r
			pts.append(Vector3(r * cos(a), 0, straight / 2 + r * sin(a)))
		elif d < 2 * straight + PI * r:
			pts.append(Vector3(-r, 0, straight / 2 - (d - straight - PI * r)))
		else:
			var a := PI + (d - 2 * straight - PI * r) / r
			pts.append(Vector3(r * cos(a), 0, -straight / 2 + r * sin(a)))
	return pts


func _trolley(parent: Node3D, pos: Vector3) -> void:
	var metal := MatKit.pbr(Color(0.7, 0.72, 0.75), 0.3, 1.0)
	var n := Node3D.new()
	n.position = pos
	n.rotation_degrees.y = rng.randf_range(0, 360)
	parent.add_child(n)
	MeshKit.add(n, MeshKit.box(Vector3(0.55, 0.03, 0.9)), metal, Vector3(0, 0.25, 0))
	MeshKit.add(n, MeshKit.box(Vector3(0.55, 0.7, 0.03)), metal, Vector3(0, 0.6, 0.45), Vector3(-15, 0, 0))
	MeshKit.add(n, MeshKit.cylinder(0.02, 0.6, 10), MatKit.pbr(Color(0.1, 0.1, 0.1), 0.5), Vector3(0, 1.0, 0.55), Vector3(0, 0, 90))
	for x in [-0.25, 0.25]:
		for z in [-0.4, 0.4]:
			MeshKit.add(n, MeshKit.cylinder(0.07, 0.04, 14), MatKit.pbr(Color(0.08, 0.08, 0.08), 0.6), Vector3(x, 0.07, z), Vector3(0, 0, 90))


func _frames(n: int) -> void:
	for i in n:
		await process_frame


func _save(tag: String) -> void:
	await RenderingServer.frame_post_draw
	var path := ProjectSettings.globalize_path("user://%s.png" % tag)
	root.get_viewport().get_texture().get_image().save_png(path)
	print("saved ", path)
