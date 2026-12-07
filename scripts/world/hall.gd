class_name Hall
extends RefCounted
## The baggage make-up hall: lighting, floor, walls, ceiling and set dressing.
## Everything is built from code with procedural materials.

const HALF_X := 13.0
const HALF_Z := 9.0
const HEIGHT := 6.6
## Staff door in the front wall, from x to y.
const DOOR_X := Vector2(7.0, 8.6)
const DOOR_H := 2.4

static var _hazard: StandardMaterial3D


static func build(root: Node3D) -> void:
	_environment(root)
	_shell(root)
	_ceiling(root)
	_dressing(root)


static func hazard_mat() -> StandardMaterial3D:
	if _hazard:
		return _hazard
	var g := Gradient.new()
	g.interpolation_mode = Gradient.GRADIENT_INTERPOLATE_CONSTANT
	g.set_color(0, Color(0.9, 0.7, 0.05))
	g.set_offset(0, 0.0)
	g.set_color(1, Color(0.04, 0.04, 0.04))
	g.set_offset(1, 0.5)
	var t := GradientTexture2D.new()
	t.gradient = g
	t.fill_to = Vector2(0.5, 0.5)
	t.repeat = GradientTexture2D.REPEAT
	t.width = 128
	t.height = 128
	_hazard = MatKit.pbr(Color.WHITE, 0.6)
	_hazard.albedo_texture = t
	_hazard.uv1_triplanar = true
	_hazard.uv1_world_triplanar = true
	_hazard.uv1_scale = Vector3.ONE * 2.0
	return _hazard


static func _environment(root: Node3D) -> void:
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.02, 0.02, 0.03)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.55, 0.6, 0.7)
	env.ambient_light_energy = 0.4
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
	env.volumetric_fog_density = 0.01
	env.adjustment_enabled = true
	env.adjustment_contrast = 1.08
	env.adjustment_saturation = 1.05
	var we := WorldEnvironment.new()
	we.add_to_group("world_env")
	we.environment = env
	root.add_child(we)
	var probe := ReflectionProbe.new()
	probe.size = Vector3(HALF_X * 2, 7, HALF_Z * 2)
	probe.position = Vector3(0, 3, 0)
	probe.box_projection = true
	root.add_child(probe)


static func _shell(root: Node3D) -> void:
	var floor_mat := MatKit.grimy(Color(0.4, 0.41, 0.42), 0.6, 0.18, 0.08, 0.15)
	_solid(root, Vector3(HALF_X * 2 + 1, 0.2, HALF_Z * 2 + 1), Vector3(0, -0.1, 0), floor_mat)
	var block := MatKit.grimy(Color(0.55, 0.56, 0.55), 0.85, 0.2, 0.5, 0.5, 0.0, 0.03)
	var panel := MatKit.grimy(Color(0.28, 0.33, 0.4), 0.5, 0.1, 0.15, 0.1, 0.4)
	var seam := MatKit.pbr(Color(0.15, 0.17, 0.2), 0.5, 0.6)
	# Four walls: concrete block below, metal panels above.
	# The front wall (+Z) has a staff door through to the arrivals hall.
	var dl := DOOR_X.x + HALF_X
	var dr := HALF_X - DOOR_X.y
	var dw := DOOR_X.y - DOOR_X.x
	var walls := [
		[Vector3(HALF_X * 2, 0, 0.3), Vector3(0, 0, -HALF_Z)],
		[Vector3(dl, 0, 0.3), Vector3(-HALF_X + dl / 2, 0, HALF_Z)],
		[Vector3(dr, 0, 0.3), Vector3(HALF_X - dr / 2, 0, HALF_Z)],
		[Vector3(0.3, 0, HALF_Z * 2), Vector3(-HALF_X, 0, 0)],
		[Vector3(0.3, 0, HALF_Z * 2), Vector3(HALF_X, 0, 0)],
	]
	for wdef in walls:
		var s: Vector3 = wdef[0]
		var p: Vector3 = wdef[1]
		_solid(root, Vector3(s.x, 1.6, s.z), p + Vector3(0, 0.8, 0), block)
		_solid(root, Vector3(s.x, HEIGHT - 1.6, s.z), p + Vector3(0, 1.6 + (HEIGHT - 1.6) / 2, 0), panel)
	_solid(root, Vector3(dw, HEIGHT - DOOR_H, 0.3), Vector3((DOOR_X.x + DOOR_X.y) / 2, DOOR_H + (HEIGHT - DOOR_H) / 2, HALF_Z), panel)
	for i in 18:
		MeshKit.add(root, MeshKit.box(Vector3(0.06, 5.0, 0.06)), seam, Vector3(-12.5 + i * 1.5, 4.1, -HALF_Z + 0.18))
		var sx := -12.5 + i * 1.5
		if sx < DOOR_X.x - 0.1 or sx > DOOR_X.y + 0.1:
			MeshKit.add(root, MeshKit.box(Vector3(0.06, 5.0, 0.06)), seam, Vector3(sx, 4.1, HALF_Z - 0.18))
	for i in 12:
		MeshKit.add(root, MeshKit.box(Vector3(0.06, 5.0, 0.06)), seam, Vector3(-HALF_X + 0.18, 4.1, -8.0 + i * 1.5))
		MeshKit.add(root, MeshKit.box(Vector3(0.06, 5.0, 0.06)), seam, Vector3(HALF_X - 0.18, 4.1, -8.0 + i * 1.5))
	var col := MatKit.grimy(Color(0.6, 0.6, 0.58), 0.8, 0.2, 0.4, 0.4)
	for x in [-8.5, 0.5, 9.5]:
		for z in [-HALF_Z + 0.45, HALF_Z - 0.45]:
			_solid(root, Vector3(0.6, HEIGHT, 0.6), Vector3(x, HEIGHT / 2, z), col)
			MeshKit.add(root, MeshKit.box(Vector3(0.62, 1.2, 0.62)), hazard_mat(), Vector3(x, 0.6, z))
	var night := MatKit.emissive(Color(0.12, 0.2, 0.42), 0.9)
	for x in [-6.0, -2.0, 4.5, 8.5]:
		MeshKit.add(root, MeshKit.box(Vector3(3.0, 0.9, 0.05)), night, Vector3(x, 5.3, -HALF_Z + 0.17))


static func _ceiling(root: Node3D) -> void:
	var dark := MatKit.pbr(Color(0.1, 0.1, 0.11), 0.8)
	MeshKit.add(root, MeshKit.box(Vector3(HALF_X * 2, 0.2, HALF_Z * 2)), dark, Vector3(0, HEIGHT + 0.1, 0))
	var steel := MatKit.pbr(Color(0.3, 0.32, 0.35), 0.5, 0.7)
	var galv := MatKit.pbr(Color(0.62, 0.64, 0.66), 0.35, 1.0, 0.1, 0.3, 3.0)
	for z in [-6.0, -2.0, 2.0, 6.0]:
		MeshKit.add(root, MeshKit.box(Vector3(HALF_X * 2, 0.45, 0.25)), steel, Vector3(0, 6.3, z))
	MeshKit.add(root, MeshKit.cylinder(0.35, HALF_X * 2, 24), galv, Vector3(0, 5.7, -4.0), Vector3(0, 0, 90))
	MeshKit.add(root, MeshKit.cylinder(0.2, HALF_X * 2, 20), galv, Vector3(0, 5.9, 3.5), Vector3(0, 0, 90))
	var housing := MatKit.pbr(Color(0.75, 0.76, 0.78), 0.4, 0.6)
	var diffuser := MatKit.emissive(Color(1.0, 0.95, 0.86), 6.0)
	var shadows := 0
	for x in [-9.0, -4.5, 0.0, 4.5, 9.0]:
		for z in [-5.0, -1.0, 3.5, 7.0]:
			var y := 4.6
			MeshKit.add(root, MeshKit.box(Vector3(1.6, 0.08, 0.3)), housing, Vector3(x, y + 0.04, z))
			MeshKit.add(root, MeshKit.box(Vector3(1.5, 0.02, 0.22)), diffuser, Vector3(x, y - 0.005, z))
			for dx in [-0.6, 0.6]:
				MeshKit.add(root, MeshKit.cylinder(0.008, 1.9, 6), steel, Vector3(x + dx, y + 1.0, z))
			var spot := SpotLight3D.new()
			spot.position = Vector3(x, y - 0.05, z)
			spot.rotation_degrees = Vector3(-90, 0, 0)
			spot.spot_angle = 62.0
			spot.spot_range = 9.0
			spot.light_energy = 3.5
			spot.light_color = Color(1.0, 0.93, 0.82)
			spot.light_volumetric_fog_energy = 0.5
			if absf(x) < 6.0 and z > -4.0 and z < 4.0 and shadows < 6:
				spot.shadow_enabled = true
				spot.add_to_group("shadow_lights")
				spot.set_meta("shadow_rank", shadows)
				shadows += 1
			root.add_child(spot)


static func _dressing(root: Node3D) -> void:
	var paint := MatKit.pbr(Color(0.85, 0.65, 0.05), 0.6)
	MeshKit.add(root, MeshKit.box(Vector3(22, 0.004, 0.12)), paint, Vector3(0, 0.002, -0.9))
	MeshKit.add(root, MeshKit.box(Vector3(13.6, 0.004, 0.35)), hazard_mat(), Vector3(-5.95, 0.003, -1.55))
	_sign(root, Vector3(-4.5, 3.0, -HALF_Z + 0.2), Vector2(4.2, 0.6), Color(0.05, 0.22, 0.5), "BAGGAGE MAKE-UP  ·  AREA B", 72, 0.0)
	_sign(root, Vector3(-HALF_X + 0.2, 2.4, 6.5), Vector2(1.8, 0.5), Color(0.75, 0.08, 0.05), "STAFF ONLY", 64, 90.0)
	_sign(root, Vector3(HALF_X - 0.2, 2.4, 1.5), Vector2(1.8, 0.5), Color(0.08, 0.45, 0.2), "OFFICE", 64, -90.0)
	# Pallet with cargo boxes in the corner.
	var wood := MatKit.grimy(Color(0.55, 0.42, 0.28), 0.85, 0.15, 2.0, 0.4)
	for i in 3:
		MeshKit.add(root, MeshKit.box(Vector3(1.2, 0.1, 0.1)), wood, Vector3(10.8, 0.05, 6.6 + i * 0.45))
	MeshKit.add(root, MeshKit.box(Vector3(1.2, 0.03, 1.0)), wood, Vector3(10.8, 0.115, 7.05))
	for i in 4:
		var c := Node3D.new()
		root.add_child(c)
		LuggageArt.carton(c, Vector3(0.5, 0.4, 0.45), Color(0.6, 0.6, 0.6), "CARGO")
		c.position = Vector3(10.55 + (i % 2) * 0.55, 0.33 + (i / 2) * 0.41, 7.05)
	var red := MatKit.pbr(Color(0.75, 0.06, 0.04), 0.3)
	var cap := CapsuleMesh.new()
	cap.radius = 0.09
	cap.height = 0.55
	MeshKit.add(root, cap, red, Vector3(HALF_X - 0.3, 1.15, -2.5))
	var yellow := MatKit.pbr(Color(0.92, 0.72, 0.05), 0.45, 0.3)
	for x in [-9.6, 5.3]:
		_solid(root, Vector3(0.2, 1.0, 0.2), Vector3(x, 0.5, -1.4), null)
		MeshKit.add(root, MeshKit.cylinder(0.1, 1.0, 20), yellow, Vector3(x, 0.5, -1.4))


## Departures board that lists the open routes.
static func departures_board(root: Node3D, routes: int) -> Label3D:
	var frame := MatKit.pbr(Color(0.04, 0.04, 0.045), 0.4, 0.5)
	var steel := MatKit.pbr(Color(0.15, 0.17, 0.2), 0.5, 0.6)
	MeshKit.add(root, MeshKit.rounded_box(Vector3(4.8, 1.3, 0.18), 0.03, 2), frame, Vector3(-1.0, 3.7, -5.0))
	for x in [-3.0, 1.0]:
		MeshKit.add(root, MeshKit.cylinder(0.015, 2.4, 8), steel, Vector3(x, 5.5, -5.0))
	var board := Label3D.new()
	board.font_size = 24
	board.pixel_size = 0.0058
	board.modulate = Color(1.0, 0.62, 0.12)
	board.outline_size = 0
	board.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	board.position = Vector3(-1.0, 3.7, -4.9)
	root.add_child(board)
	update_board(board, routes)
	return board


static func update_board(board: Label3D, routes: int) -> void:
	var lines := ["DEPARTURES"]
	for i in routes:
		lines.append("%-8s %-10s %-4s   ON TIME" % [Destinations.flight(i), Destinations.city(i).to_upper(), Destinations.code(i)])
	board.text = "\n".join(lines)


static func _sign(root: Node3D, pos: Vector3, size: Vector2, color: Color, text: String, font: int, yaw: float) -> void:
	var n := Node3D.new()
	n.position = pos
	n.rotation_degrees.y = yaw
	root.add_child(n)
	MeshKit.add(n, MeshKit.box(Vector3(size.x, size.y, 0.05)), MatKit.pbr(color, 0.5), Vector3.ZERO)
	var l := Label3D.new()
	l.text = text
	l.font_size = font
	l.pixel_size = 0.005
	l.outline_size = 0
	l.position.z = 0.03
	n.add_child(l)


static func _solid(root: Node3D, size: Vector3, pos: Vector3, mat: Material) -> StaticBody3D:
	var body := StaticBody3D.new()
	body.position = pos
	var cs := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = size
	cs.shape = bs
	body.add_child(cs)
	if mat:
		MeshKit.add(body, MeshKit.box(size), mat, Vector3.ZERO)
	root.add_child(body)
	return body
