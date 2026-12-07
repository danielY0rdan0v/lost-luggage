class_name HumanArt
extends RefCounted
## Builds a person from smooth primitives: proportions, face, hair and clothes.
## Origin at the feet, facing -Z. Returns the root so callers can pose it.
##
## Options (all optional):
##   skin, hair, shirt, pants, shoes: Color
##   hair_style: "short", "long", "bun", "bald"
##   outfit: "worker" (hi-vis vest + cap) or "casual" or "jacket"
##   height: float (1.0 = 1.75 m), build: float (width multiplier)
##   pose: "stand", "carry", "reach", "wait", "phone"
##   realistic: bool (default true) - use the rigged models from CharacterArt
##   role: "agent" for the baggage-services desk

const SKIN := [Color(0.94, 0.78, 0.66), Color(0.86, 0.66, 0.52), Color(0.72, 0.52, 0.38), Color(0.55, 0.38, 0.26), Color(0.38, 0.25, 0.17)]
const HAIR := [Color(0.08, 0.06, 0.05), Color(0.22, 0.14, 0.08), Color(0.45, 0.3, 0.16), Color(0.75, 0.6, 0.35), Color(0.55, 0.55, 0.55), Color(0.5, 0.2, 0.08)]
const SHIRTS := [Color(0.85, 0.85, 0.82), Color(0.15, 0.2, 0.35), Color(0.55, 0.1, 0.12), Color(0.2, 0.35, 0.25), Color(0.6, 0.55, 0.45), Color(0.1, 0.1, 0.1), Color(0.35, 0.5, 0.7)]
const PANTS := [Color(0.12, 0.14, 0.22), Color(0.2, 0.2, 0.2), Color(0.42, 0.36, 0.28), Color(0.25, 0.32, 0.45)]


static func random_options(rng: RandomNumberGenerator, outfit: String) -> Dictionary:
	return {
		"skin": SKIN[rng.randi() % SKIN.size()],
		"hair": HAIR[rng.randi() % HAIR.size()],
		"shirt": SHIRTS[rng.randi() % SHIRTS.size()],
		"pants": PANTS[rng.randi() % PANTS.size()],
		"shoes": Color(0.06, 0.05, 0.05) if rng.randf() < 0.6 else Color(0.85, 0.85, 0.85),
		"hair_style": ["short", "short", "long", "bun", "bald"][rng.randi() % 5],
		"outfit": outfit,
		"height": rng.randf_range(0.93, 1.06),
		"build": rng.randf_range(0.92, 1.12),
		"seed": rng.randi(),
	}


static func build(parent: Node3D, o: Dictionary) -> Node3D:
	if o.get("realistic", true) and CharacterArt.available():
		var rng := RandomNumberGenerator.new()
		rng.seed = o.get("seed", randi())
		var kind := "worker" if o.get("outfit", "") == "worker" else ("agent" if o.get("role", "") == "agent" else "passenger")
		return CharacterArt.build(parent, kind, rng, o.get("pose", "stand"))
	var root := Node3D.new()
	parent.add_child(root)
	var h: float = o.get("height", 1.0)
	var bw: float = o.get("build", 1.0)
	root.scale = Vector3(bw, h, bw)
	var outfit: String = o.get("outfit", "casual")
	var skin := MatKit.pbr(o.get("skin", SKIN[1]), 0.55)
	var hair := MatKit.pbr(o.get("hair", HAIR[0]), 0.7, 0.0, 0.5, 0.9, 30.0)
	var shirt_color: Color = o.get("shirt", SHIRTS[0])
	var pants_color: Color = o.get("pants", PANTS[0])
	if outfit == "worker":
		shirt_color = Color(0.12, 0.15, 0.25)
		pants_color = Color(0.1, 0.11, 0.14)
	var shirt := MatKit.pbr(shirt_color, 0.85, 0.0, 0.35, 0.6, 14.0)
	var pants := MatKit.pbr(pants_color, 0.85, 0.0, 0.4, 0.6, 14.0)
	var shoes := MatKit.pbr(o.get("shoes", Color(0.06, 0.05, 0.05)), 0.4)
	var white := MatKit.pbr(Color(0.95, 0.95, 0.93), 0.3)
	var iris := MatKit.pbr(Color(0.2, 0.25, 0.2).lerp(Color(0.3, 0.2, 0.1), randf()), 0.2)
	var lips := MatKit.pbr((o.get("skin", SKIN[1]) as Color).darkened(0.25).lerp(Color(0.6, 0.25, 0.25), 0.35), 0.5)
	var pose: String = o.get("pose", "stand")

	# Legs.
	# Each leg hangs from a hip pivot so walkers can swing them.
	for side: float in [-1.0, 1.0]:
		var hip := Node3D.new()
		hip.name = "HipL" if side < 0 else "HipR"
		hip.position = Vector3(side * 0.1, 0.92, 0)
		root.add_child(hip)
		_box(hip, Vector3(0.11, 0.09, 0.27), Vector3(0, 0.045 - 0.92, -0.04), shoes, 0.04)
		_taper(hip, 0.052, 0.066, 0.44, Vector3(0, 0.31 - 0.92, 0), pants)
		_ellip(hip, Vector3(0.068, 0.07, 0.068), Vector3(0, 0.53 - 0.92, 0), pants)
		_taper(hip, 0.068, 0.09, 0.42, Vector3(0, 0.74 - 0.92, 0), pants)
	_ellip(root, Vector3(0.19, 0.12, 0.13), Vector3(0, 0.95, 0), pants)

	# Upper body pivots at the hips so it can lean.
	var upper := Node3D.new()
	upper.name = "Upper"
	upper.position.y = 0.95
	root.add_child(upper)
	var lean := {"reach": -38.0, "carry": -4.0, "phone": -6.0}.get(pose, 0.0) as float
	upper.rotation_degrees.x = lean
	_taper(upper, 0.15, 0.185, 0.46, Vector3(0, 0.24, 0), shirt, Vector3(1, 1, 0.62))
	_box(upper, Vector3(0.3, 0.02, 0.2), Vector3(0, 0.02, 0), MatKit.pbr(Color(0.12, 0.08, 0.05), 0.5), 0.008)
	if outfit == "worker":
		var vest := MatKit.pbr(Color(0.78, 0.92, 0.1), 0.75, 0.0, 0.3, 0.6, 14.0)
		vest.emission_enabled = true
		vest.emission = Color(0.6, 0.75, 0.05)
		vest.emission_energy_multiplier = 0.08
		var band := MatKit.pbr(Color(0.82, 0.82, 0.82), 0.2, 0.7)
		_taper(upper, 0.165, 0.198, 0.4, Vector3(0, 0.24, 0), vest, Vector3(1, 1, 0.64))
		for y in [0.12, 0.22]:
			var r := lerpf(0.165, 0.198, (y + 0.2 - 0.24) / 0.4 + 0.5) + 0.006
			_taper(upper, r, r, 0.035, Vector3(0, y, 0), band, Vector3(1, 1, 0.65))
	elif outfit == "jacket":
		var jacket := MatKit.pbr((o.get("shirt", SHIRTS[1]) as Color).darkened(0.3), 0.7, 0.0, 0.3, 0.6, 14.0)
		_taper(upper, 0.165, 0.2, 0.44, Vector3(0, 0.24, 0), jacket, Vector3(1, 1, 0.66))
		shirt = jacket
	# Neck and head.
	_taper(upper, 0.05, 0.055, 0.12, Vector3(0, 0.56, 0.0), skin)
	var head := Node3D.new()
	head.name = "Head"
	head.position = Vector3(0, 0.7, -0.005)
	upper.add_child(head)
	head.rotation_degrees.x = {"reach": -15.0, "phone": -25.0}.get(pose, 0.0) as float
	_ellip(head, Vector3(0.098, 0.118, 0.108), Vector3.ZERO, skin)
	_ellip(head, Vector3(0.07, 0.055, 0.075), Vector3(0, -0.055, -0.012), skin) # jaw
	for side: float in [-1.0, 1.0]:
		_ellip(head, Vector3(0.014, 0.008, 0.006), Vector3(side * 0.036, 0.012, -0.1), white)
		_ellip(head, Vector3(0.0065, 0.0065, 0.003), Vector3(side * 0.036, 0.012, -0.105), iris)
		_box(head, Vector3(0.034, 0.007, 0.012), Vector3(side * 0.037, 0.034, -0.1), hair, 0.003)
		_ellip(head, Vector3(0.014, 0.03, 0.022), Vector3(side * 0.098, 0.0, 0.005), skin)
	var nose := MeshKit.add(head, MeshKit.rounded_box(Vector3(0.026, 0.05, 0.03), 0.012, 2), skin, Vector3(0, -0.005, -0.112))
	nose.rotation_degrees.x = -12
	_box(head, Vector3(0.04, 0.008, 0.01), Vector3(0, -0.05, -0.1), lips, 0.004)
	var style: String = o.get("hair_style", "short")
	if outfit == "worker":
		style = "short"
	match style:
		"short":
			_hemi(head, Vector3(0.103, 0.1, 0.113), Vector3(0, 0.015, 0.008), hair, -10.0)
		"long":
			_hemi(head, Vector3(0.108, 0.095, 0.118), Vector3(0, 0.025, 0.006), hair, -15.0)
			_ellip(head, Vector3(0.105, 0.17, 0.06), Vector3(0, -0.06, 0.06), hair)
		"bun":
			_hemi(head, Vector3(0.105, 0.09, 0.116), Vector3(0, 0.025, 0.006), hair, -18.0)
			_ellip(head, Vector3(0.05, 0.05, 0.05), Vector3(0, 0.07, 0.1), hair)
	if outfit == "worker":
		var cap := MatKit.pbr(Color(0.1, 0.12, 0.2), 0.7)
		_hemi(head, Vector3(0.107, 0.095, 0.117), Vector3(0, 0.03, 0.004), cap, -8.0)
		var brim := MeshKit.add(head, MeshKit.rounded_box(Vector3(0.15, 0.01, 0.08), 0.004, 2), cap, Vector3(0, 0.04, -0.14))
		brim.rotation_degrees.x = -6
	# Arms.
	var arm_pose := {
		"stand": [Vector3(4, 0, 6), Vector3(10, 0, 0)],
		"wait": [Vector3(6, 0, 4), Vector3(25, 0, 0)],
		"carry": [Vector3(38, 0, 8), Vector3(55, 0, 0)],
		"reach": [Vector3(60, 0, 8), Vector3(15, 0, 0)],
		"phone": [Vector3(20, 0, 8), Vector3(110, 0, 0)],
	}.get(pose, [Vector3.ZERO, Vector3.ZERO]) as Array
	for side: float in [-1.0, 1.0]:
		var shoulder := Node3D.new()
		shoulder.name = "ShoulderL" if side < 0 else "ShoulderR"
		shoulder.position = Vector3(side * 0.205, 0.44, 0)
		upper.add_child(shoulder)
		var sp: Vector3 = arm_pose[0]
		var right_phone := pose == "phone" and side > 0
		shoulder.rotation_degrees = Vector3(sp.x if (pose != "phone" or right_phone) else 6.0, 0, side * sp.z)
		shoulder.set_meta("rest", shoulder.rotation_degrees)
		_ellip(shoulder, Vector3(0.06, 0.055, 0.058), Vector3.ZERO, shirt)
		_taper(shoulder, 0.044, 0.054, 0.28, Vector3(0, -0.15, 0), shirt)
		var elbow := Node3D.new()
		elbow.position.y = -0.3
		shoulder.add_child(elbow)
		var ep: Vector3 = arm_pose[1]
		elbow.rotation_degrees.x = ep.x if (pose != "phone" or right_phone) else 10.0
		_taper(elbow, 0.036, 0.046, 0.26, Vector3(0, -0.13, 0), shirt if outfit != "casual" or randf() < 0.5 else skin)
		_box(elbow, Vector3(0.075, 0.095, 0.03), Vector3(0, -0.31, 0), skin, 0.014)
		var thumb := MeshKit.add(elbow, MeshKit.rounded_box(Vector3(0.022, 0.05, 0.022), 0.01, 2), skin, Vector3(side * -0.035, -0.29, -0.018))
		thumb.rotation_degrees.z = side * 25
		if right_phone:
			_box(elbow, Vector3(0.07, 0.14, 0.01), Vector3(0, -0.33, -0.02), MatKit.pbr(Color(0.05, 0.05, 0.06), 0.2), 0.008)
	root.set_meta("lean", lean)
	return root


## Swing legs and arms for a walk cycle. `phase` advances with distance walked;
## `amount` 0 = standing still (arms back in their pose), 1 = full stride.
## Set `arms` false to keep the arms in pose (carrying something).
static func animate_walk(person: Node3D, phase: float, amount: float, arms := true) -> void:
	if person.has_meta("character_art"):
		CharacterArt.animate_walk(person, phase, amount, arms)
		return
	var swing := sin(phase) * 28.0 * amount
	var hl := person.get_node_or_null("HipL") as Node3D
	var hr := person.get_node_or_null("HipR") as Node3D
	if hl:
		hl.rotation_degrees.x = swing
		hr.rotation_degrees.x = -swing
	var upper := person.get_node_or_null("Upper") as Node3D
	if upper == null:
		return
	upper.position.y = 0.95 + absf(sin(phase)) * 0.025 * amount
	for nm in ["ShoulderL", "ShoulderR"]:
		var sh := upper.get_node_or_null(nm) as Node3D
		if sh == null:
			continue
		var rest: Vector3 = sh.get_meta("rest", Vector3.ZERO)
		if arms:
			var s := -1.0 if nm == "ShoulderL" else 1.0
			sh.rotation_degrees = rest.lerp(Vector3(s * swing * 0.8, 0, rest.z), amount)
		else:
			sh.rotation_degrees = rest


## Raise both arms forward as if holding a box (porters carrying a bag).
static func set_carry(person: Node3D, on: bool) -> void:
	if person.has_meta("character_art"):
		CharacterArt.set_carry(person, on)
		return
	var upper := person.get_node_or_null("Upper") as Node3D
	if upper == null:
		return
	for nm in ["ShoulderL", "ShoulderR"]:
		var sh := upper.get_node_or_null(nm) as Node3D
		if sh == null:
			continue
		var s := -1.0 if nm == "ShoulderL" else 1.0
		var rest: Vector3 = Vector3(40, 0, s * 8) if on else Vector3(4, 0, s * 6)
		sh.set_meta("rest", rest)
		sh.rotation_degrees = rest
		var elbow := sh.get_child(sh.get_child_count() - 1) as Node3D
		for c in sh.get_children():
			if c is Node3D and not (c is MeshInstance3D):
				elbow = c
		if elbow:
			elbow.rotation_degrees.x = 55.0 if on else 10.0


static func _taper(p: Node3D, r_bottom: float, r_top: float, height: float, pos: Vector3, mat: Material, scl := Vector3.ONE) -> MeshInstance3D:
	var m := CylinderMesh.new()
	m.top_radius = r_top
	m.bottom_radius = r_bottom
	m.height = height
	m.radial_segments = 20
	m.rings = 2
	var mi := MeshKit.add(p, m, mat, pos)
	mi.scale = scl
	# Round off the ends so limbs don't look like pipes.
	var cap_t := SphereMesh.new()
	cap_t.radius = r_top
	cap_t.height = r_top * 2
	cap_t.radial_segments = 16
	cap_t.rings = 8
	MeshKit.add(p, cap_t, mat, pos + Vector3(0, height / 2, 0)).scale = scl
	var cap_b := SphereMesh.new()
	cap_b.radius = r_bottom
	cap_b.height = r_bottom * 2
	cap_b.radial_segments = 16
	cap_b.rings = 8
	MeshKit.add(p, cap_b, mat, pos - Vector3(0, height / 2, 0)).scale = scl
	return mi


static func _ellip(p: Node3D, radii: Vector3, pos: Vector3, mat: Material) -> MeshInstance3D:
	var m := SphereMesh.new()
	m.radius = 1.0
	m.height = 2.0
	m.radial_segments = 24
	m.rings = 12
	var mi := MeshKit.add(p, m, mat, pos)
	mi.scale = radii
	return mi


static func _hemi(p: Node3D, radii: Vector3, pos: Vector3, mat: Material, tilt: float) -> void:
	var m := SphereMesh.new()
	m.radius = 1.0
	m.height = 1.0
	m.is_hemisphere = true
	m.radial_segments = 24
	m.rings = 8
	var mi := MeshKit.add(p, m, mat, pos)
	mi.scale = radii
	mi.rotation_degrees.x = tilt


static func _box(p: Node3D, size: Vector3, pos: Vector3, mat: Material, r: float) -> MeshInstance3D:
	return MeshKit.add(p, MeshKit.rounded_box(size, r, 2), mat, pos)
