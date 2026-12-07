class_name LuggageArt
extends RefCounted
## Builds the visual for different kinds of luggage, centered on the origin.
## Returns the outer size so physics can fit a collision box to it.

const SHELL_COLORS: Array[Color] = [
	Color(0.08, 0.09, 0.1), Color(0.55, 0.06, 0.08), Color(0.06, 0.18, 0.4), Color(0.62, 0.64, 0.66),
	Color(0.1, 0.3, 0.25), Color(0.75, 0.55, 0.2), Color(0.4, 0.2, 0.45), Color(0.85, 0.8, 0.72),
]
const FABRIC_COLORS: Array[Color] = [
	Color(0.12, 0.14, 0.12), Color(0.25, 0.28, 0.2), Color(0.35, 0.12, 0.1), Color(0.12, 0.15, 0.28), Color(0.4, 0.33, 0.25),
]


## Hard-shell spinner suitcase lying on its back (as it would on a belt).
static func suitcase(parent: Node3D, size: Vector3, shell: Color, tag_color: Color, code: String) -> Vector3:
	var shell_mat := MatKit.pbr(shell, 0.28, 0.0, 0.15, 0.2, 2.0)
	shell_mat.clearcoat_enabled = true
	shell_mat.clearcoat = 0.6
	var trim := MatKit.pbr(Color(0.05, 0.05, 0.055), 0.6)
	var alu := MatKit.pbr(Color(0.7, 0.72, 0.75), 0.3, 1.0)
	var r := minf(size.y * 0.35, 0.09)
	MeshKit.add(parent, MeshKit.rounded_box(size, r, 4), shell_mat, Vector3.ZERO)
	# Zipper seam around the middle of its thickness.
	MeshKit.add(parent, MeshKit.rounded_box(Vector3(size.x + 0.012, 0.025, size.z + 0.012), r, 3), trim, Vector3.ZERO)
	# Raised ribs on the top shell.
	for i in 4:
		var x := lerpf(-size.x * 0.3, size.x * 0.3, i / 3.0)
		MeshKit.add(parent, MeshKit.rounded_box(Vector3(0.05, 0.02, size.z * 0.8), 0.009, 2), shell_mat, Vector3(x, size.y * 0.5 - 0.002, 0))
	# Telescopic handle housing and carry handle on the "top" end (+x).
	MeshKit.add(parent, MeshKit.rounded_box(Vector3(0.05, size.y * 0.5, size.z * 0.5), 0.015, 2), trim, Vector3(size.x * 0.5 + 0.015, 0, 0))
	MeshKit.add(parent, MeshKit.rounded_box(Vector3(0.04, 0.04, size.z * 0.35), 0.018, 3), trim, Vector3(size.x * 0.5 + 0.06, 0, 0))
	# Side carry handle (+z face).
	MeshKit.add(parent, MeshKit.rounded_box(Vector3(size.x * 0.3, 0.035, 0.035), 0.016, 3), trim, Vector3(0, 0, size.z * 0.5 + 0.035))
	# Spinner wheels at the -x end.
	for zy in [Vector2(-1, -1), Vector2(-1, 1), Vector2(1, -1), Vector2(1, 1)]:
		var p := Vector3(-size.x * 0.5 - 0.035, zy.y * size.y * 0.32, zy.x * size.z * 0.38)
		MeshKit.add(parent, MeshKit.rounded_box(Vector3(0.05, 0.07, 0.07), 0.02, 2), trim, p)
		MeshKit.add(parent, MeshKit.cylinder(0.03, 0.025, 12), alu, p + Vector3(-0.035, 0, 0), Vector3(90, 0, 0))
	_bag_tag(parent, Vector3(size.x * 0.5 + 0.08, size.y * 0.2, size.z * 0.12), tag_color, code)
	return size + Vector3(0.14, 0.0, 0.07)


## Soft duffel bag.
static func duffel(parent: Node3D, length: float, radius: float, fabric: Color, tag_color: Color, code: String) -> Vector3:
	var cloth := MatKit.pbr(fabric, 0.92, 0.0, 0.6, 0.35, 6.0)
	var strap := MatKit.pbr(Color(0.05, 0.05, 0.05), 0.8, 0.0, 0.3, 0.5, 8.0)
	var cap := CapsuleMesh.new()
	cap.radius = radius
	cap.height = length
	cap.radial_segments = 24
	cap.rings = 8
	MeshKit.add(parent, cap, cloth, Vector3.ZERO, Vector3(0, 0, 90), Vector3(1, 0.78, 1))
	for x in [-length * 0.22, length * 0.22]:
		MeshKit.add(parent, MeshKit.cylinder(radius * 1.01, 0.05, 24), strap, Vector3(x, 0, 0), Vector3(0, 0, 90), Vector3(1, 1, 0.8))
	MeshKit.add(parent, MeshKit.rounded_box(Vector3(length * 0.5, 0.03, 0.04), 0.012, 2), strap, Vector3(0, radius * 0.8, 0))
	_bag_tag(parent, Vector3(length * 0.22, radius * 0.6, radius * 0.6), tag_color, code)
	return Vector3(length, radius * 1.6, radius * 2.0)


## Taped cardboard box.
static func carton(parent: Node3D, size: Vector3, tag_color: Color, code: String) -> Vector3:
	var card := MatKit.grimy(Color(0.62, 0.45, 0.27), 0.85, 0.12, 3.0, 0.2, 0.0, 0.05)
	var tape := MatKit.pbr(Color(0.75, 0.6, 0.38), 0.35)
	MeshKit.add(parent, MeshKit.rounded_box(size, 0.01, 1), card, Vector3.ZERO)
	MeshKit.add(parent, MeshKit.box(Vector3(size.x + 0.004, 0.004, 0.07)), tape, Vector3(0, size.y * 0.5, 0))
	MeshKit.add(parent, MeshKit.box(Vector3(0.004, size.y * 0.6, 0.07)), tape, Vector3(size.x * 0.5, size.y * 0.2, 0))
	MeshKit.add(parent, MeshKit.box(Vector3(0.004, size.y * 0.6, 0.07)), tape, Vector3(-size.x * 0.5, size.y * 0.2, 0))
	var fragile := Label3D.new()
	fragile.text = "FRAGILE"
	fragile.font_size = 48
	fragile.pixel_size = 0.002
	fragile.modulate = Color(0.7, 0.08, 0.05)
	fragile.outline_size = 0
	fragile.position = Vector3(-size.x * 0.15, size.y * 0.5 + 0.003, size.z * 0.3)
	fragile.rotation_degrees = Vector3(-90, 0, 0)
	parent.add_child(fragile)
	_bag_tag(parent, Vector3(size.x * 0.25, size.y * 0.5 + 0.004, -size.z * 0.2), tag_color, code, true)
	return size


## Paper airline tag with a colored destination band.
static func _bag_tag(parent: Node3D, pos: Vector3, color: Color, code: String, flat: bool = false) -> void:
	var tag := Node3D.new()
	tag.position = pos
	tag.rotation_degrees = Vector3(-90, 0, 0) if flat else Vector3(-70, 15, 0)
	parent.add_child(tag)
	var paper := MatKit.pbr(Color(0.93, 0.92, 0.88), 0.7)
	var band := MatKit.pbr(color, 0.6)
	MeshKit.add(tag, MeshKit.box(Vector3(0.09, 0.2, 0.003)), paper, Vector3.ZERO)
	MeshKit.add(tag, MeshKit.box(Vector3(0.09, 0.05, 0.004)), band, Vector3(0, 0.065, 0))
	var l := Label3D.new()
	l.text = code
	l.font_size = 64
	l.pixel_size = 0.0007
	l.modulate = Color(0.05, 0.05, 0.05)
	l.outline_size = 0
	l.position = Vector3(0, 0.0, 0.003)
	tag.add_child(l)
	var bars := Label3D.new()
	bars.text = "||| |||| || ||||| |"
	bars.font_size = 40
	bars.pixel_size = 0.0007
	bars.modulate = Color(0.05, 0.05, 0.05)
	bars.outline_size = 0
	bars.position = Vector3(0, -0.06, 0.003)
	tag.add_child(bars)
