class_name MeshKit
extends RefCounted
## Procedural meshes for a "stylized realistic" look without imported assets.


## A box with rounded edges and corners. `seg` is the number of steps per bevel.
static func rounded_box(size: Vector3, radius: float, seg: int = 4) -> ArrayMesh:
	var half := size * 0.5
	radius = minf(radius, minf(half.x, minf(half.y, half.z)) * 0.99)
	var inner := half - Vector3.ONE * radius
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	# Each face: outward axis, and the two in-plane axes.
	var faces := [
		[Vector3.RIGHT, Vector3.BACK, Vector3.UP], [Vector3.LEFT, Vector3.FORWARD, Vector3.UP],
		[Vector3.UP, Vector3.RIGHT, Vector3.BACK], [Vector3.DOWN, Vector3.RIGHT, Vector3.FORWARD],
		[Vector3.BACK, Vector3.LEFT, Vector3.UP], [Vector3.FORWARD, Vector3.RIGHT, Vector3.UP],
	]
	for f in faces:
		var n: Vector3 = f[0]
		var u: Vector3 = f[1]
		var v: Vector3 = f[2]
		var hu := absf(u.dot(half))
		var hv := absf(v.dot(half))
		var hn := absf(n.dot(half))
		var iu := absf(u.dot(inner))
		var iv := absf(v.dot(inner))
		var us := _coords(hu, iu, seg)
		var vs := _coords(hv, iv, seg)
		for a in us.size() - 1:
			for b in vs.size() - 1:
				var quad := [
					n * hn + u * us[a] + v * vs[b], n * hn + u * us[a + 1] + v * vs[b],
					n * hn + u * us[a + 1] + v * vs[b + 1], n * hn + u * us[a] + v * vs[b + 1],
				]
				var uvq := [
					Vector2(us[a], vs[b]), Vector2(us[a + 1], vs[b]),
					Vector2(us[a + 1], vs[b + 1]), Vector2(us[a], vs[b + 1]),
				]
				for tri in [[0, 1, 2], [0, 2, 3]]:
					for i in tri:
						var p: Vector3 = quad[i]
						var q := p.clamp(-inner, inner)
						var d := p - q
						var nn := d.normalized() if d.length() > 0.00001 else n
						st.set_normal(nn)
						st.set_uv(uvq[i])
						st.add_vertex(q + nn * radius)
	st.generate_tangents()
	return st.commit()


static func _coords(h: float, i: float, seg: int) -> Array[float]:
	var out: Array[float] = []
	for k in seg + 1:
		out.append(lerpf(-h, -i, float(k) / seg))
	for k in seg + 1:
		out.append(lerpf(i, h, float(k) / seg))
	return out


static func box(size: Vector3) -> BoxMesh:
	var m := BoxMesh.new()
	m.size = size
	return m


static func cylinder(radius: float, height: float, sides: int = 16) -> CylinderMesh:
	var m := CylinderMesh.new()
	m.top_radius = radius
	m.bottom_radius = radius
	m.height = height
	m.radial_segments = sides
	m.rings = 1
	return m


static func add(parent: Node3D, mesh: Mesh, mat: Material, pos: Vector3, rot_deg: Vector3 = Vector3.ZERO, scl: Vector3 = Vector3.ONE) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = mat
	mi.position = pos
	mi.rotation_degrees = rot_deg
	mi.scale = scl
	parent.add_child(mi)
	return mi
