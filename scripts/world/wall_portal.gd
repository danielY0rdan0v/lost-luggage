class_name WallPortal
extends Node3D
## A hole in the wall where a belt goes through: black opening, rubber flap
## curtain, yellow-black striped frame and an amber warning beacon that spins
## while the belt runs. Faces its local +Z (the side you see it from).

var _beacon_light: OmniLight3D
var _beacon_mat: StandardMaterial3D
var _flaps: Array[Node3D] = []
var _flashing := false
var _t := 0.0


## `style` is "service" (hazard frame + beacon) or "public" (steel trim only).
func setup(label: String, size := Vector2(1.7, 1.25), bottom := 0.48, style := "service") -> void:
	var hole := StandardMaterial3D.new()
	hole.albedo_color = Color(0.01, 0.01, 0.012)
	hole.roughness = 1.0
	var cy := bottom + size.y / 2
	MeshKit.add(self, MeshKit.box(Vector3(size.x, size.y, 0.04)), hole, Vector3(0, cy, 0.0))
	var frame: Material = Hall.hazard_mat() if style == "service" else MatKit.pbr(Color(0.62, 0.64, 0.67), 0.3, 1.0)
	var fw := 0.2 if style == "service" else 0.12
	MeshKit.add(self, MeshKit.box(Vector3(size.x + fw * 2, fw, 0.12)), frame, Vector3(0, bottom + size.y + fw / 2, 0.04))
	for side in [-1.0, 1.0]:
		MeshKit.add(self, MeshKit.box(Vector3(fw, size.y + 0.05, 0.12)), frame, Vector3(side * (size.x / 2 + fw / 2), cy, 0.04))
	var flap := MatKit.pbr(Color(0.03, 0.03, 0.03), 0.45, 0.0, 0.2, 0.6, 4.0)
	var n := int(size.x / 0.14)
	for i in n:
		var pivot := Node3D.new()
		pivot.position = Vector3(-size.x / 2 + 0.07 + i * size.x / n, bottom + size.y - 0.02, 0.08)
		add_child(pivot)
		var f := MeshKit.add(pivot, MeshKit.box(Vector3(size.x / n - 0.01, size.y - 0.08, 0.012)), flap, Vector3(0, -(size.y - 0.08) / 2, 0))
		f.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		pivot.rotation_degrees.x = randf_range(-4, 4)
		_flaps.append(pivot)
	if style == "service":
		_beacon_mat = MatKit.emissive(Color(1.0, 0.55, 0.05), 0.4)
		var post := MatKit.pbr(Color(0.15, 0.15, 0.16), 0.5, 0.6)
		var bx := size.x / 2 - 0.1
		var by := bottom + size.y + fw + 0.1
		MeshKit.add(self, MeshKit.cylinder(0.06, 0.06, 14), post, Vector3(bx, by - 0.03, 0.12))
		MeshKit.add(self, MeshKit.cylinder(0.065, 0.13, 16), _beacon_mat, Vector3(bx, by + 0.06, 0.12))
		_beacon_light = OmniLight3D.new()
		_beacon_light.light_color = Color(1.0, 0.55, 0.1)
		_beacon_light.light_energy = 0.0
		_beacon_light.omni_range = 3.5
		_beacon_light.position = Vector3(bx, by + 0.06, 0.4)
		add_child(_beacon_light)
	if label != "":
		var plate := MatKit.pbr(Color(0.05, 0.06, 0.08), 0.5)
		var py := bottom + size.y + fw + 0.45
		MeshKit.add(self, MeshKit.box(Vector3(1.2, 0.35, 0.05)), plate, Vector3(-0.15, py, 0.05))
		var l := Label3D.new()
		l.text = label
		l.font_size = 64
		l.pixel_size = 0.004
		l.outline_size = 0
		l.modulate = Color(1.0, 0.85, 0.3)
		l.position = Vector3(-0.15, py, 0.08)
		add_child(l)


func set_flashing(on: bool) -> void:
	_flashing = on
	if not on and _beacon_light:
		_beacon_light.light_energy = 0.0
		_beacon_mat.emission_energy_multiplier = 0.4


## Push the flaps when a bag goes through.
func nudge() -> void:
	for f in _flaps:
		var t := f.create_tween()
		t.tween_property(f, "rotation_degrees:x", randf_range(-40, -25), 0.12)
		t.tween_property(f, "rotation_degrees:x", randf_range(-4, 4), 0.6).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)


func _process(delta: float) -> void:
	if not _flashing or _beacon_light == null:
		return
	_t += delta
	var pulse := pow(maxf(0.0, sin(_t * 7.0)), 3.0)
	_beacon_light.light_energy = 1.6 * pulse
	_beacon_mat.emission_energy_multiplier = 0.6 + 5.0 * pulse
