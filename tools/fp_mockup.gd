extends SceneTree
## Renders a first-person "stylized realistic" mockup to user://fp_mockup.png.
## Run: godot --rendering-method forward_plus --resolution 1600x900 -s res://tools/fp_mockup.gd

var rng := RandomNumberGenerator.new()
var w: Node3D


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	rng.seed = 11
	w = Node3D.new()
	root.add_child(w)
	_environment()
	_hall()
	_ceiling()
	_belt(Vector3(-2.0, 0, -2.6), 14.0)
	_containers()
	_props()
	_camera_and_hands()
	_hud()
	for i in 40:
		await process_frame
	await RenderingServer.frame_post_draw
	var path := ProjectSettings.globalize_path("user://fp_mockup.png")
	root.get_viewport().get_texture().get_image().save_png(path)
	print("saved ", path)
	quit()


# ---------------------------------------------------------------- lighting

func _environment() -> void:
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.02, 0.02, 0.03)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.55, 0.6, 0.7)
	env.ambient_light_energy = 0.35
	env.tonemap_mode = Environment.TONE_MAPPER_AGX
	env.tonemap_exposure = 1.1
	env.ssao_enabled = true
	env.ssao_radius = 1.2
	env.ssao_intensity = 2.5
	env.ssil_enabled = true
	env.ssr_enabled = true
	env.glow_enabled = true
	env.glow_intensity = 0.6
	env.glow_bloom = 0.04
	env.volumetric_fog_enabled = true
	env.volumetric_fog_density = 0.012
	env.volumetric_fog_albedo = Color(0.9, 0.9, 0.85)
	env.adjustment_enabled = true
	env.adjustment_contrast = 1.08
	env.adjustment_saturation = 1.05
	var we := WorldEnvironment.new()
	we.environment = env
	w.add_child(we)
	var probe := ReflectionProbe.new()
	probe.size = Vector3(26, 7, 18)
	probe.position = Vector3(0, 3, 0)
	probe.box_projection = true
	probe.update_mode = ReflectionProbe.UPDATE_ALWAYS
	w.add_child(probe)


# ---------------------------------------------------------------- building

func _hall() -> void:
	var floor_mat := MatKit.grimy(Color(0.4, 0.41, 0.42), 0.6, 0.18, 0.08, 0.15)
	MeshKit.add(w, MeshKit.box(Vector3(26, 0.2, 18)), floor_mat, Vector3(0, -0.1, 0))
	# Painted walkway lines and hazard stripes along the belt.
	var paint := MatKit.pbr(Color(0.85, 0.65, 0.05), 0.6)
	for z in [-0.6, 3.4]:
		MeshKit.add(w, MeshKit.box(Vector3(20, 0.004, 0.12)), paint, Vector3(-1, 0.002, z))
	MeshKit.add(w, MeshKit.box(Vector3(14, 0.004, 0.35)), _hazard_mat(), Vector3(-2, 0.003, -1.55))

	var block := MatKit.grimy(Color(0.55, 0.56, 0.55), 0.85, 0.2, 0.5, 0.5, 0.0, 0.03)
	var panel := MatKit.grimy(Color(0.28, 0.33, 0.4), 0.5, 0.1, 0.15, 0.1, 0.4)
	var seam := MatKit.pbr(Color(0.15, 0.17, 0.2), 0.5, 0.6)
	# Back wall (z = -9) and left wall (x = -13).
	MeshKit.add(w, MeshKit.box(Vector3(26, 1.6, 0.3)), block, Vector3(0, 0.8, -9))
	MeshKit.add(w, MeshKit.box(Vector3(26, 5.0, 0.25)), panel, Vector3(0, 4.1, -9.03))
	MeshKit.add(w, MeshKit.box(Vector3(0.3, 1.6, 18)), block, Vector3(-13, 0.8, 0))
	MeshKit.add(w, MeshKit.box(Vector3(0.25, 5.0, 18)), panel, Vector3(-13.03, 4.1, 0))
	MeshKit.add(w, MeshKit.box(Vector3(0.3, 6.6, 18)), panel, Vector3(13, 3.3, 0))
	for i in 18:
		MeshKit.add(w, MeshKit.box(Vector3(0.06, 5.0, 0.06)), seam, Vector3(-12.5 + i * 1.5, 4.1, -8.88))
	for i in 12:
		MeshKit.add(w, MeshKit.box(Vector3(0.06, 5.0, 0.06)), seam, Vector3(-12.88, 4.1, -8.0 + i * 1.5))
	# Concrete columns.
	var col := MatKit.grimy(Color(0.6, 0.6, 0.58), 0.8, 0.2, 0.4, 0.4)
	for x in [-8.5, 0.5, 9.5]:
		MeshKit.add(w, MeshKit.box(Vector3(0.6, 6.6, 0.6)), col, Vector3(x, 3.3, -8.55))
		MeshKit.add(w, MeshKit.box(Vector3(0.62, 1.2, 0.62)), _hazard_mat(), Vector3(x, 0.6, -8.55))
	# High night windows.
	var night := MatKit.emissive(Color(0.12, 0.2, 0.42), 0.9)
	for x in [-6.0, -2.0, 4.5, 8.5]:
		MeshKit.add(w, MeshKit.box(Vector3(3.0, 0.9, 0.05)), night, Vector3(x, 5.3, -8.88))
	# Signs.
	_sign(Vector3(-4.5, 3.0, -8.85), Vector3(4.2, 0.6, 0.06), Color(0.05, 0.22, 0.5), "BAGGAGE MAKE-UP  ·  AREA B", 72)
	_sign(Vector3(-12.85, 2.4, 2.0), Vector3(0.06, 0.5, 1.8), Color(0.75, 0.08, 0.05), "STAFF ONLY", 64, Vector3(0, 90, 0))
	# Departures board hanging over the belt.
	var frame := MatKit.pbr(Color(0.04, 0.04, 0.045), 0.4, 0.5)
	MeshKit.add(w, MeshKit.rounded_box(Vector3(4.8, 1.15, 0.18), 0.03, 2), frame, Vector3(-1.0, 3.6, -5.0))
	for x in [-3.0, 1.0]:
		MeshKit.add(w, MeshKit.cylinder(0.015, 2.4, 8), seam, Vector3(x, 5.35, -5.0))
	var board := Label3D.new()
	board.text = "DEPARTURES                   GATE  STATUS\nLH 903   LONDON LHR   10:15   B12   BOARDING\nUA 61    NEW YORK JFK 10:40   B07   ON TIME\nNH 204   TOKYO NRT    11:05   B03   ON TIME"
	board.font_size = 24
	board.pixel_size = 0.0058
	board.modulate = Color(1.0, 0.62, 0.12)
	board.outline_size = 0
	board.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	board.position = Vector3(-1.0, 3.6, -4.9)
	w.add_child(board)


func _ceiling() -> void:
	var dark := MatKit.pbr(Color(0.1, 0.1, 0.11), 0.8)
	MeshKit.add(w, MeshKit.box(Vector3(26, 0.2, 18)), dark, Vector3(0, 6.7, 0))
	var steel := MatKit.pbr(Color(0.3, 0.32, 0.35), 0.5, 0.7)
	var galv := MatKit.pbr(Color(0.62, 0.64, 0.66), 0.35, 1.0, 0.1, 0.3, 3.0)
	for z in [-6.0, -2.0, 2.0, 6.0]:
		MeshKit.add(w, MeshKit.box(Vector3(26, 0.45, 0.25)), steel, Vector3(0, 6.3, z))
	MeshKit.add(w, MeshKit.cylinder(0.35, 26, 24), galv, Vector3(0, 5.7, -4.0), Vector3(0, 0, 90))
	MeshKit.add(w, MeshKit.cylinder(0.2, 26, 20), galv, Vector3(0, 5.9, 3.5), Vector3(0, 0, 90))
	var housing := MatKit.pbr(Color(0.75, 0.76, 0.78), 0.4, 0.6)
	var diffuser := MatKit.emissive(Color(1.0, 0.95, 0.86), 6.0)
	var shadows := 0
	for x in [-9.0, -4.5, 0.0, 4.5, 9.0]:
		for z in [-3.0, 1.5, 6.0]:
			var y := 4.6
			MeshKit.add(w, MeshKit.box(Vector3(1.6, 0.08, 0.3)), housing, Vector3(x, y + 0.04, z))
			MeshKit.add(w, MeshKit.box(Vector3(1.5, 0.02, 0.22)), diffuser, Vector3(x, y - 0.005, z))
			for dx in [-0.6, 0.6]:
				MeshKit.add(w, MeshKit.cylinder(0.008, 1.9, 6), steel, Vector3(x + dx, y + 1.0, z))
			var spot := SpotLight3D.new()
			spot.position = Vector3(x, y - 0.05, z)
			spot.rotation_degrees = Vector3(-90, 0, 0)
			spot.spot_angle = 62.0
			spot.spot_range = 9.0
			spot.light_energy = 4.0
			spot.light_color = Color(1.0, 0.93, 0.82)
			spot.light_volumetric_fog_energy = 0.6
			if absf(x) < 6.0 and z < 4.0 and shadows < 6:
				spot.shadow_enabled = true
				shadows += 1
			w.add_child(spot)


func _belt(center: Vector3, length: float) -> void:
	var node := Node3D.new()
	node.position = center
	w.add_child(node)
	var h := 0.5
	var width := 1.1
	var steel := MatKit.pbr(Color(0.72, 0.74, 0.76), 0.32, 1.0, 0.05, 0.4, 4.0)
	var rubber := MatKit.pbr(Color(0.05, 0.05, 0.055), 0.75, 0.0, 0.2, 0.6, 8.0)
	var black := MatKit.pbr(Color(0.03, 0.03, 0.035), 0.55)
	MeshKit.add(node, MeshKit.box(Vector3(length, h - 0.05, width + 0.2)), steel, Vector3(0, (h - 0.05) / 2, 0))
	MeshKit.add(node, MeshKit.box(Vector3(length, 0.08, width + 0.22)), black, Vector3(0, 0.04, 0))
	var n := int(length / 0.26)
	for i in n:
		MeshKit.add(node, MeshKit.box(Vector3(0.245, 0.025, width)), rubber, Vector3(-length / 2 + 0.13 + i * 0.26, h - 0.03, 0))
	for side in [-1.0, 1.0]:
		MeshKit.add(node, MeshKit.rounded_box(Vector3(length, 0.1, 0.1), 0.045, 3), black, Vector3(0, h + 0.02, side * (width / 2 + 0.07)))
	# Shroud and rubber flap curtain where bags come in.
	var shroud_mat := MatKit.pbr(Color(0.45, 0.47, 0.5), 0.45, 0.8, 0.05, 0.3, 2.0)
	MeshKit.add(node, MeshKit.box(Vector3(1.4, 1.5, width + 0.5)), shroud_mat, Vector3(-length / 2 - 0.4, 0.75, 0))
	MeshKit.add(node, MeshKit.box(Vector3(0.05, 0.2, width + 0.5)), _hazard_mat(), Vector3(-length / 2 + 0.31, 1.42, 0))
	for i in 9:
		MeshKit.add(node, MeshKit.box(Vector3(0.01, 0.75, 0.115)), MatKit.pbr(Color(0.02, 0.02, 0.02), 0.5), Vector3(-length / 2 + 0.3, 0.92, -width / 2 + 0.06 + i * 0.125), Vector3(0, 0, rng.randf_range(-6, 6)))
	# Emergency stop button.
	MeshKit.add(node, MeshKit.box(Vector3(0.15, 0.15, 0.08)), MatKit.pbr(Color(0.9, 0.75, 0.05), 0.5), Vector3(-length / 2 + 2.0, 0.35, width / 2 + 0.14))
	MeshKit.add(node, MeshKit.cylinder(0.04, 0.05, 16), MatKit.pbr(Color(0.8, 0.05, 0.05), 0.35), Vector3(-length / 2 + 2.0, 0.35, width / 2 + 0.2), Vector3(90, 0, 0))
	# Luggage riding the belt.
	var x := -length / 2 + 1.0
	var kinds := ["suitcase", "duffel", "suitcase", "carton", "suitcase", "duffel", "suitcase", "suitcase"]
	for k: String in kinds:
		var bag := Node3D.new()
		node.add_child(bag)
		var dest := rng.randi_range(0, 2)
		var sz: Vector3
		match k:
			"suitcase":
				var s := Vector3(rng.randf_range(0.55, 0.75), rng.randf_range(0.24, 0.3), rng.randf_range(0.38, 0.48))
				sz = LuggageArt.suitcase(bag, s, LuggageArt.SHELL_COLORS[rng.randi() % LuggageArt.SHELL_COLORS.size()], Destinations.color(dest), Destinations.code(dest))
			"duffel":
				sz = LuggageArt.duffel(bag, rng.randf_range(0.6, 0.75), 0.17, LuggageArt.FABRIC_COLORS[rng.randi() % LuggageArt.FABRIC_COLORS.size()], Destinations.color(dest), Destinations.code(dest))
			"carton":
				sz = LuggageArt.carton(bag, Vector3(0.5, 0.36, 0.4), Destinations.color(dest), Destinations.code(dest))
		bag.position = Vector3(x + sz.x / 2, h + sz.y / 2, rng.randf_range(-0.12, 0.12))
		bag.rotation_degrees.y = rng.randf_range(-20, 20)
		x += sz.x + rng.randf_range(0.5, 1.0)
		if x > length / 2 - 0.5:
			break


func _containers() -> void:
	var xs := [-7.2, -4.6, -2.0]
	for i in 3:
		_uld(Vector3(xs[i], 0, 1.2), i)


## An AKE-style airline luggage container with its front curtain rolled up.
func _uld(pos: Vector3, dest: int) -> void:
	var node := Node3D.new()
	node.position = pos
	w.add_child(node)
	var alu := MatKit.pbr(Color(0.7, 0.72, 0.74), 0.42, 0.85, 0.04, 0.3, 1.0)
	var combiner := CSGCombiner3D.new()
	combiner.material_override = alu
	node.add_child(combiner)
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
		MeshKit.add(node, MeshKit.box(Vector3(0.03, 1.5, 0.04)), rib, Vector3(-0.92, 0.775, z))
		MeshKit.add(node, MeshKit.box(Vector3(1.9, 0.03, 0.04)), rib, Vector3(0.05, 1.565, z))
	var base := MatKit.pbr(Color(0.15, 0.15, 0.16), 0.6, 0.5)
	MeshKit.add(node, MeshKit.box(Vector3(1.5, 0.06, 1.55)), base, Vector3(-0.15, 0.03, 0))
	# Rolled-up curtain and frame edges.
	var curtain := MatKit.pbr(Color(0.75, 0.55, 0.1), 0.8, 0.0, 0.4, 0.4, 6.0)
	MeshKit.add(node, MeshKit.cylinder(0.08, 1.85, 16), curtain, Vector3(0.05, 1.45, 0.76), Vector3(0, 0, 90))
	var edge := MatKit.pbr(Color(0.5, 0.52, 0.55), 0.3, 1.0)
	for x in [-0.9, 1.0]:
		MeshKit.add(node, MeshKit.box(Vector3(0.05, 1.55, 0.05)), edge, Vector3(x, 0.775, 0.75))
	# Destination placard on the front post.
	var plate := MatKit.pbr(Destinations.color(dest), 0.5)
	MeshKit.add(node, MeshKit.box(Vector3(0.56, 0.4, 0.02)), MatKit.pbr(Color(0.95, 0.95, 0.92), 0.6), Vector3(-0.55, 1.15, 0.77))
	MeshKit.add(node, MeshKit.box(Vector3(0.56, 0.12, 0.022)), plate, Vector3(-0.55, 1.29, 0.77))
	var l := Label3D.new()
	l.text = "%s\n%s" % [Destinations.code(dest), Destinations.city(dest).to_upper()]
	l.font_size = 64
	l.pixel_size = 0.0025
	l.modulate = Color(0.05, 0.05, 0.05)
	l.outline_size = 0
	l.position = Vector3(-0.55, 1.08, 0.785)
	node.add_child(l)
	var serial := Label3D.new()
	serial.text = "AKE %05d LH" % rng.randi_range(10000, 99999)
	serial.font_size = 48
	serial.pixel_size = 0.003
	serial.modulate = Color(0.1, 0.1, 0.12)
	serial.outline_size = 0
	serial.position = Vector3(-0.2, 0.25, 0.755)
	node.add_child(serial)
	# A few bags already loaded.
	for i in 2 + dest % 2:
		var bag := Node3D.new()
		node.add_child(bag)
		var s := Vector3(0.62, 0.27, 0.42)
		var sz := LuggageArt.suitcase(bag, s, LuggageArt.SHELL_COLORS[rng.randi() % LuggageArt.SHELL_COLORS.size()], Destinations.color(dest), Destinations.code(dest))
		bag.position = Vector3(-0.35 + (i % 2) * 0.7, 0.06 + sz.y / 2 + (i / 2) * 0.3, -0.25 + i * 0.12)
		bag.rotation_degrees.y = rng.randf_range(-25, 25)


func _props() -> void:
	var yellow := MatKit.pbr(Color(0.92, 0.72, 0.05), 0.45, 0.3)
	for x in [-9.5, 4.8]:
		MeshKit.add(w, MeshKit.cylinder(0.1, 1.0, 20), yellow, Vector3(x, 0.5, -1.35))
	# Pallet with cartons by the wall.
	var wood := MatKit.grimy(Color(0.55, 0.42, 0.28), 0.85, 0.15, 2.0, 0.4)
	for i in 3:
		MeshKit.add(w, MeshKit.box(Vector3(1.2, 0.1, 0.1)), wood, Vector3(-11.2, 0.05, 4.0 + i * 0.45))
	MeshKit.add(w, MeshKit.box(Vector3(1.2, 0.03, 1.0)), wood, Vector3(-11.2, 0.115, 4.45))
	for i in 4:
		var c := Node3D.new()
		w.add_child(c)
		LuggageArt.carton(c, Vector3(0.5, 0.4, 0.45), Color(0.6, 0.6, 0.6), "CARGO")
		c.position = Vector3(-11.45 + (i % 2) * 0.55, 0.33 + (i / 2) * 0.41, 4.45)
	# Fire extinguisher on the left wall.
	var red := MatKit.pbr(Color(0.75, 0.06, 0.04), 0.3)
	var cap := CapsuleMesh.new()
	cap.radius = 0.09
	cap.height = 0.55
	MeshKit.add(w, cap, red, Vector3(-12.75, 1.15, -0.5))
	# Staff desk with the business computer, at the end of the belt.
	var desk := MatKit.grimy(Color(0.35, 0.36, 0.38), 0.5, 0.1, 1.0, 0.1, 0.5)
	MeshKit.add(w, MeshKit.box(Vector3(1.6, 0.05, 0.75)), MatKit.pbr(Color(0.5, 0.42, 0.32), 0.6), Vector3(7.4, 0.76, 0.2))
	MeshKit.add(w, MeshKit.box(Vector3(1.55, 0.72, 0.7)), desk, Vector3(7.4, 0.37, 0.2))
	MeshKit.add(w, MeshKit.rounded_box(Vector3(0.62, 0.4, 0.04), 0.01, 2), MatKit.pbr(Color(0.03, 0.03, 0.03), 0.4), Vector3(7.4, 1.1, 0.0), Vector3(0, -20, 0))
	MeshKit.add(w, MeshKit.box(Vector3(0.58, 0.34, 0.01)), MatKit.emissive(Color(0.25, 0.55, 0.85), 1.4), Vector3(7.4, 1.1, 0.02), Vector3(0, -20, 0))


func _sign(pos: Vector3, size: Vector3, color: Color, text: String, font: int, rot: Vector3 = Vector3.ZERO) -> void:
	var n := Node3D.new()
	n.position = pos
	n.rotation_degrees = rot
	w.add_child(n)
	MeshKit.add(n, MeshKit.box(Vector3(maxf(size.x, size.z), size.y, 0.05)), MatKit.pbr(color, 0.5), Vector3.ZERO)
	var l := Label3D.new()
	l.text = text
	l.font_size = font
	l.pixel_size = 0.005
	l.outline_size = 0
	l.position.z = 0.03
	n.add_child(l)


func _hazard_mat() -> StandardMaterial3D:
	var g := Gradient.new()
	g.interpolation_mode = Gradient.GRADIENT_INTERPOLATE_CONSTANT
	g.set_color(0, Color(0.9, 0.7, 0.05))
	g.set_offset(0, 0.0)
	g.set_color(1, Color(0.04, 0.04, 0.04))
	g.set_offset(1, 0.5)
	var t := GradientTexture2D.new()
	t.gradient = g
	t.fill_from = Vector2(0, 0)
	t.fill_to = Vector2(0.5, 0.5)
	t.repeat = GradientTexture2D.REPEAT
	t.width = 128
	t.height = 128
	var m := MatKit.pbr(Color.WHITE, 0.6)
	m.albedo_texture = t
	m.uv1_triplanar = true
	m.uv1_world_triplanar = true
	m.uv1_scale = Vector3.ONE * 2.0
	return m


# ---------------------------------------------------------------- player view

func _camera_and_hands() -> void:
	var cam := Camera3D.new()
	cam.fov = 72
	w.add_child(cam)
	cam.position = Vector3(1.2, 1.65, 3.2)
	cam.look_at(Vector3(-2.8, 0.7, -1.8))
	cam.current = true
	var hold := Node3D.new()
	cam.add_child(hold)
	hold.position = Vector3(0.34, -0.44, -0.95)
	hold.rotation_degrees = Vector3(8, 70, 0)
	var bag := Node3D.new()
	hold.add_child(bag)
	LuggageArt.suitcase(bag, Vector3(0.62, 0.26, 0.42), Color(0.06, 0.18, 0.45), Destinations.color(1), "JFK")
	bag.rotation_degrees = Vector3(0, 0, 0)
	var vest := MatKit.pbr(Color(0.75, 0.9, 0.1), 0.7, 0.0, 0.4, 0.4, 6.0)
	var reflect := MatKit.pbr(Color(0.75, 0.75, 0.75), 0.25, 0.6)
	var glove := MatKit.pbr(Color(0.07, 0.07, 0.08), 0.75, 0.0, 0.5, 0.5, 8.0)
	for side in [-1.0, 1.0]:
		var arm := Node3D.new()
		cam.add_child(arm)
		arm.position = Vector3(0.34 + side * 0.42, -0.8, -0.62)
		arm.rotation_degrees = Vector3(-60, 0, side * 22)
		var sleeve := CapsuleMesh.new()
		sleeve.radius = 0.075
		sleeve.height = 0.62
		MeshKit.add(arm, sleeve, vest, Vector3(0, 0.1, 0))
		MeshKit.add(arm, MeshKit.cylinder(0.078, 0.05, 20), reflect, Vector3(0, 0.15, 0))
		MeshKit.add(arm, MeshKit.rounded_box(Vector3(0.11, 0.15, 0.09), 0.04, 3), glove, Vector3(0, 0.44, 0))
		MeshKit.add(arm, MeshKit.rounded_box(Vector3(0.035, 0.08, 0.035), 0.016, 2), glove, Vector3(side * -0.055, 0.45, -0.04))


func _hud() -> void:
	var layer := CanvasLayer.new()
	root.add_child(layer)
	_panel(layer, Vector2(24, 20), Vector2(300, 92))
	_label(layer, "DAY 3   09:42", 32, Vector2(42, 26), Color.WHITE)
	_label(layer, "Reputation  ●●●○○", 20, Vector2(44, 72), Color(0.85, 0.85, 0.85))
	_panel(layer, Vector2(1316, 20), Vector2(260, 92))
	_label(layer, "$1,284", 40, Vector2(1336, 22), Color(0.55, 1.0, 0.6))
	_label(layer, "today +$186   ·   23 bags", 18, Vector2(1338, 76), Color(0.85, 0.85, 0.85))
	var dot := ColorRect.new()
	dot.color = Color(1, 1, 1, 0.85)
	dot.size = Vector2(6, 6)
	dot.position = Vector2(797, 447)
	layer.add_child(dot)
	_panel(layer, Vector2(600, 770), Vector2(400, 84))
	_label(layer, "JFK · New York   ·   Fragile   +$14", 22, Vector2(626, 780), Color.WHITE)
	_label(layer, "[E] Drop     [F] Throw     [Tab] Manifest", 18, Vector2(640, 818), Color(0.8, 0.8, 0.8))
	_label(layer, "+$9", 34, Vector2(300, 330), Color(0.55, 1.0, 0.6))


func _panel(parent: Node, pos: Vector2, size: Vector2) -> void:
	var p := Panel.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.02, 0.03, 0.05, 0.6)
	sb.set_corner_radius_all(10)
	p.add_theme_stylebox_override("panel", sb)
	p.position = pos
	p.size = size
	parent.add_child(p)


func _label(parent: Node, text: String, font_size: int, pos: Vector2, color: Color) -> void:
	var l := Label.new()
	l.text = text
	l.position = pos
	l.add_theme_font_size_override("font_size", font_size)
	l.add_theme_color_override("font_color", color)
	l.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.6))
	l.add_theme_constant_override("outline_size", 4)
	parent.add_child(l)
