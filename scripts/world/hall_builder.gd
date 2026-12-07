class_name HallBuilder
extends RefCounted
## Builds the static parts of the baggage hall from primitives: lighting,
## floor, walls and the fixed camera. No imported assets.

const HALL_HALF_X := 12.0
const HALL_HALF_Z := 8.0
const WALL_HEIGHT := 4.0


static func build(root: Node3D) -> void:
	_environment(root)
	_lights(root)
	_floor(root)
	_walls(root)
	_camera(root)


static func _environment(root: Node3D) -> void:
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.03, 0.035, 0.07)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.55, 0.57, 0.68)
	env.ambient_light_energy = 0.55
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.glow_enabled = true
	env.glow_intensity = 0.5
	env.glow_bloom = 0.05
	var we := WorldEnvironment.new()
	we.environment = env
	root.add_child(we)


static func _lights(root: Node3D) -> void:
	var moon := DirectionalLight3D.new()
	moon.rotation_degrees = Vector3(-60, -25, 0)
	moon.light_color = Color(0.75, 0.8, 1.0)
	moon.light_energy = 0.45
	moon.shadow_enabled = true
	root.add_child(moon)
	for x in [-7.0, 0.0, 7.0]:
		for z in [-3.5, 3.5]:
			var lamp := OmniLight3D.new()
			lamp.position = Vector3(x, 4.5, z)
			lamp.light_color = Color(1.0, 0.85, 0.6)
			lamp.light_energy = 1.3
			lamp.omni_range = 9.0
			root.add_child(lamp)


static func _floor(root: Node3D) -> void:
	var concrete := _mat(Color(0.3, 0.31, 0.33))
	_solid(root, Vector3(HALL_HALF_X * 2 + 4, 1.0, HALL_HALF_Z * 2 + 4), Vector3(0, -0.5, 0), concrete)
	# Painted safety lines.
	var yellow := _mat(Color(0.85, 0.7, 0.1))
	for z in [-3.4, 2.0]:
		_visual(root, Vector3(HALL_HALF_X * 2 - 2, 0.01, 0.12), Vector3(0, 0.005, z), yellow)


static func _walls(root: Node3D) -> void:
	var wall := _mat(Color(0.2, 0.22, 0.28))
	var trim := _mat(Color(0.12, 0.13, 0.17))
	var t := 0.5
	_solid(root, Vector3(HALL_HALF_X * 2 + 2 * t, WALL_HEIGHT, t), Vector3(0, WALL_HEIGHT / 2, -HALL_HALF_Z - t / 2), wall)
	_solid(root, Vector3(t, WALL_HEIGHT, HALL_HALF_Z * 2), Vector3(-HALL_HALF_X - t / 2, WALL_HEIGHT / 2, 0), wall)
	_solid(root, Vector3(t, WALL_HEIGHT, HALL_HALF_Z * 2), Vector3(HALL_HALF_X + t / 2, WALL_HEIGHT / 2, 0), wall)
	# Low barrier at the camera side, plus an invisible wall above it.
	_solid(root, Vector3(HALL_HALF_X * 2 + 2 * t, 0.6, t), Vector3(0, 0.3, HALL_HALF_Z + t / 2), trim)
	var body := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = Vector3(HALL_HALF_X * 2 + 2 * t, 10.0, t)
	cs.shape = bs
	cs.position = Vector3(0, 5.0, HALL_HALF_Z + t / 2)
	body.add_child(cs)
	root.add_child(body)
	# Hall sign and departure-board style windows on the back wall.
	var sign := Label3D.new()
	sign.text = "BAGGAGE HALL B  ·  NIGHT SHIFT"
	sign.font_size = 96
	sign.pixel_size = 0.008
	sign.outline_size = 0
	sign.modulate = Color(0.95, 0.75, 0.3)
	sign.position = Vector3(0, 3.3, -HALL_HALF_Z + 0.02)
	root.add_child(sign)
	var glass := _mat(Color(0.1, 0.15, 0.3))
	glass.emission_enabled = true
	glass.emission = Color(0.12, 0.18, 0.4)
	glass.emission_energy_multiplier = 0.6
	for x in [-9.0, -4.5, 4.5, 9.0]:
		_visual(root, Vector3(3.0, 1.2, 0.05), Vector3(x, 1.9, -HALL_HALF_Z + 0.03), glass)


static func _camera(root: Node3D) -> void:
	var cam := Camera3D.new()
	cam.name = "Camera"
	cam.fov = 50.0
	cam.position = Vector3(0, 14.5, 11.0)
	root.add_child(cam)
	cam.look_at(Vector3(0, 0, -0.6), Vector3.UP)
	cam.current = true


static func _solid(root: Node3D, size: Vector3, pos: Vector3, mat: Material) -> StaticBody3D:
	var body := StaticBody3D.new()
	body.position = pos
	var cs := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = size
	cs.shape = bs
	body.add_child(cs)
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = size
	mi.mesh = bm
	mi.material_override = mat
	body.add_child(mi)
	root.add_child(body)
	return body


static func _visual(root: Node3D, size: Vector3, pos: Vector3, mat: Material) -> void:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = size
	mi.mesh = bm
	mi.material_override = mat
	mi.position = pos
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(mi)


static func _mat(c: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.roughness = 0.85
	return m
