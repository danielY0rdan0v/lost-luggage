class_name OfficeDesk
extends StaticBody3D
## The staff desk with the business computer. Look at it and press E.

signal used


func setup() -> void:
	add_to_group("interactable")
	var desk := MatKit.grimy(Color(0.35, 0.36, 0.38), 0.5, 0.1, 1.0, 0.1, 0.5)
	MeshKit.add(self, MeshKit.box(Vector3(1.6, 0.05, 0.75)), MatKit.pbr(Color(0.5, 0.42, 0.32), 0.6), Vector3(0, 0.76, 0))
	MeshKit.add(self, MeshKit.box(Vector3(1.55, 0.72, 0.7)), desk, Vector3(0, 0.37, 0))
	var monitor := Node3D.new()
	monitor.position = Vector3(0, 1.1, -0.15)
	add_child(monitor)
	MeshKit.add(monitor, MeshKit.rounded_box(Vector3(0.62, 0.4, 0.04), 0.01, 2), MatKit.pbr(Color(0.03, 0.03, 0.03), 0.4), Vector3.ZERO)
	MeshKit.add(monitor, MeshKit.box(Vector3(0.58, 0.34, 0.01)), MatKit.emissive(Color(0.2, 0.5, 0.85), 1.4), Vector3(0, 0, 0.021))
	MeshKit.add(self, MeshKit.box(Vector3(0.06, 0.2, 0.06)), MatKit.pbr(Color(0.05, 0.05, 0.05), 0.4), Vector3(0, 0.88, -0.17))
	var l := Label3D.new()
	l.text = "BagCo OS\nUpgrades · Staff"
	l.font_size = 32
	l.pixel_size = 0.0022
	l.outline_size = 0
	l.position = Vector3(0, 0, 0.03)
	monitor.add_child(l)
	MeshKit.add(self, MeshKit.box(Vector3(0.45, 0.02, 0.15)), MatKit.pbr(Color(0.1, 0.1, 0.1), 0.5), Vector3(0, 0.795, 0.15))
	var cs := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = Vector3(1.6, 1.4, 0.8)
	cs.shape = bs
	cs.position = Vector3(0, 0.7, 0)
	add_child(cs)
	var lamp := OmniLight3D.new()
	lamp.position = Vector3(0, 1.2, 0.3)
	lamp.light_color = Color(0.4, 0.65, 1.0)
	lamp.light_energy = 0.4
	lamp.omni_range = 1.5
	add_child(lamp)


func interact_text() -> String:
	return "[E] Use computer"


func interact(_by: Node) -> void:
	used.emit()
