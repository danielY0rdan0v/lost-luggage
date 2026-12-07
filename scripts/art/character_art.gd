class_name CharacterArt
extends RefCounted
## Realistic people: rigged MakeHuman (CC0) models from res://assets/characters.
## Same idea as HumanArt: origin at the feet, facing -Z, and the same pose,
## walk and carry calls. Poses are set on the skeleton in code, so the models
## need no baked animations.
##
## Kinds: "passenger", "worker", "agent".

const DIR := "res://assets/characters/"
const PASSENGERS := [
	"passenger_youngwoman", "passenger_businessman", "passenger_grandma",
	"passenger_student", "passenger_athlete", "passenger_oldgentleman",
]
const WORKERS := ["worker_handler"]
const AGENTS := ["passenger_businessman"]

## Skeleton space of the imported models: +X = the person's left, +Y = up,
## +Z = the way they face (the root turns them round to face -Z).
const ARM_DOWN := 42.0 # degrees from the A-pose the models are rigged in to arms at the sides

static var _fixed_materials := {}


## True when the model files are in the project (they are; kept for safety).
static func available() -> bool:
	return ResourceLoader.exists(DIR + PASSENGERS[0] + ".glb")


static func build(parent: Node3D, kind: String, rng: RandomNumberGenerator, pose := "stand") -> Node3D:
	var pool: Array = WORKERS if kind == "worker" else (AGENTS if kind == "agent" else PASSENGERS)
	var file: String = pool[rng.randi() % pool.size()]
	var scene := load(DIR + file + ".glb") as PackedScene
	var root := Node3D.new()
	root.name = "Character"
	parent.add_child(root)
	var model := scene.instantiate() as Node3D
	model.rotation.y = PI
	root.add_child(model)
	var s := rng.randf_range(0.97, 1.03)
	root.scale = Vector3(s, s, s)
	_fix_materials(model)
	var skel := _find_skeleton(model)
	root.set_meta("character_art", true)
	root.set_meta("model", file)
	root.set_meta("model_node", model)
	if skel:
		root.set_meta("skel", skel)
		var bones := {}
		for b in ["pelvis", "spine_01", "spine_02", "neck_01", "head",
				"upperarm_l", "lowerarm_l", "hand_l", "upperarm_r", "lowerarm_r", "hand_r",
				"thigh_l", "calf_l", "foot_l", "thigh_r", "calf_r", "foot_r"]:
			bones[b] = skel.find_bone(b)
		root.set_meta("bones", bones)
		# Elbow hinge of each arm, from the rest pose (axis and how bent it already is).
		for side in ["l", "r"]:
			var sh := skel.get_bone_global_rest(bones["upperarm_" + side]).origin
			var el := skel.get_bone_global_rest(bones["lowerarm_" + side]).origin
			var ha := skel.get_bone_global_rest(bones["hand_" + side]).origin
			var u := el - sh
			var f := ha - el
			root.set_meta("hinge_" + side, u.cross(f).normalized())
			root.set_meta("bend_" + side, rad_to_deg(u.angle_to(f)))
	root.set_meta("pose", pose)
	root.set_meta("carry", false)
	apply_pose(root, 0.0, 0.0, true)
	return root


## Walk cycle. `phase` grows with distance, `amount` 0 = standing, 1 = full stride.
## With `arms` false the arms keep their pose (carrying something).
static func animate_walk(person: Node3D, phase: float, amount: float, arms := true) -> void:
	apply_pose(person, phase, amount, arms)


## Both arms forward, as if holding a bag in front.
static func set_carry(person: Node3D, on: bool) -> void:
	person.set_meta("carry", on)
	apply_pose(person, 0.0, 0.0, false)


static func apply_pose(person: Node3D, phase: float, amount: float, arms: bool) -> void:
	if not person.has_meta("skel"):
		return
	var skel: Skeleton3D = person.get_meta("skel")
	var b: Dictionary = person.get_meta("bones")
	var pose: String = person.get_meta("pose", "stand")
	var carry: bool = person.get_meta("carry", false)
	var swing := sin(phase) * 26.0 * amount
	var knee_l := maxf(0.0, sin(phase + 1.2)) * 35.0 * amount
	var knee_r := maxf(0.0, sin(phase + 1.2 + PI)) * 35.0 * amount
	# Legs: positive X turns a hanging limb backwards.
	_rot(skel, b, "thigh_l", [Vector3.RIGHT, -swing])
	_rot(skel, b, "thigh_r", [Vector3.RIGHT, swing])
	_rot(skel, b, "calf_l", [Vector3.RIGHT, knee_l])
	_rot(skel, b, "calf_r", [Vector3.RIGHT, knee_r])
	_rot(skel, b, "foot_l", [Vector3.RIGHT, -knee_l * 0.3])
	_rot(skel, b, "foot_r", [Vector3.RIGHT, -knee_r * 0.3])
	# Upper body.
	var lean := {"reach": 30.0, "carry": 4.0, "phone": 6.0}.get(pose, 0.0) as float
	if carry:
		lean = 4.0
	_rot(skel, b, "spine_01", [Vector3.RIGHT, lean * 0.5 + absf(swing) * 0.05])
	_rot(skel, b, "spine_02", [Vector3.RIGHT, lean * 0.5])
	var nod := {"phone": 28.0, "reach": 10.0}.get(pose, 0.0) as float
	_rot(skel, b, "neck_01", [Vector3.RIGHT, nod * 0.5])
	_rot(skel, b, "head", [Vector3.RIGHT, nod * 0.5])
	# Arms: lower from the A-pose, then pose or swing them.
	for side in ["l", "r"]:
		var sgn := 1.0 if side == "l" else -1.0
		var fwd := 0.0 # negative X swings the arm forward
		var bend := 10.0 # elbow bend in degrees, 0 = straight arm
		if carry:
			fwd = -30.0
			bend = 60.0
		else:
			match pose:
				"wait":
					fwd = -6.0
					bend = 75.0
				"phone":
					if side == "r":
						fwd = -20.0
						bend = 125.0
				"reach":
					fwd = -60.0
					bend = 15.0
			if arms and amount > 0.0:
				fwd += (swing if side == "l" else -swing) * 0.8
				bend += 10.0 * amount
		var out := 6.0 if not carry else 14.0
		_rot(skel, b, "upperarm_" + side, [Vector3(0, 0, 1), -sgn * (ARM_DOWN - out)], [Vector3.RIGHT, fwd])
		var hinge: Vector3 = person.get_meta("hinge_" + side)
		_rot(skel, b, "lowerarm_" + side, [hinge, bend - float(person.get_meta("bend_" + side))])
	# Bob up and down a little while walking.
	var model: Node3D = person.get_meta("model_node")
	model.position.y = absf(sin(phase)) * 0.02 * amount


## Sets a bone to its rest pose turned by the given [axis, degrees] pairs,
## each axis in skeleton space; later pairs are applied on top of earlier ones.
static func _rot(skel: Skeleton3D, b: Dictionary, bone: String, r1: Array, r2: Array = []) -> void:
	var i: int = b.get(bone, -1)
	if i < 0:
		return
	var q := Quaternion(r1[0] as Vector3, deg_to_rad(r1[1]))
	if not r2.is_empty():
		q = Quaternion(r2[0] as Vector3, deg_to_rad(r2[1])) * q
	var g := skel.get_bone_global_rest(i).basis.get_rotation_quaternion()
	var rest := skel.get_bone_rest(i).basis.get_rotation_quaternion()
	skel.set_bone_pose_rotation(i, rest * (g.inverse() * q * g))


static func _find_skeleton(n: Node) -> Skeleton3D:
	if n is Skeleton3D:
		return n
	for c in n.get_children():
		var s := _find_skeleton(c)
		if s:
			return s
	return null


## Hair, brows and lashes come in alpha-blended; cut them out instead so they
## sort correctly and cast shadows. Done once per material resource.
static func _fix_materials(n: Node) -> void:
	if n is MeshInstance3D:
		var mi := n as MeshInstance3D
		if mi.mesh:
			for s in mi.mesh.get_surface_count():
				var m := mi.mesh.surface_get_material(s) as BaseMaterial3D
				if m == null or _fixed_materials.has(m.get_instance_id()):
					continue
				_fixed_materials[m.get_instance_id()] = true
				if m.transparency != BaseMaterial3D.TRANSPARENCY_DISABLED:
					m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
					m.alpha_scissor_threshold = 0.45
					m.cull_mode = BaseMaterial3D.CULL_DISABLED
				m.roughness = maxf(m.roughness, 0.55)
	for c in n.get_children():
		_fix_materials(c)
