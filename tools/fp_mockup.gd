extends SceneTree
## Renders a first-person mockup of the business-sim direction to user://fp_mockup.png
## Run: godot --rendering-driver opengl3 --resolution 1600x900 -s res://tools/fp_mockup.gd

func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var w := Node3D.new()
	root.add_child(w)
	HallBuilder.build(w)
	var rng := RandomNumberGenerator.new()
	rng.seed = 7

	var belt := Conveyor.new()
	belt.position = Vector3(-2, 0, -3.5)
	w.add_child(belt)
	belt.setup(16.0, 1.6, 0.8, 0.0)
	var xs := [-8.0, -6.0, -3.6, -1.5, 0.6, 2.4, 4.5]
	for i in xs.size():
		var b := Bag.new()
		b.setup(rng.randi_range(0, 2), rng)
		b.position = Vector3(xs[i], 0.8 + b.size.y / 2 + 0.01, -3.5 + rng.randf_range(-0.2, 0.2))
		b.rotation.y = rng.randf_range(-0.4, 0.4)
		b.freeze = true
		w.add_child(b)
	for i in 3:
		var c := SortCart.new()
		c.position = Vector3(-7.5 + i * 3.2, 0, -0.2)
		w.add_child(c)
		c.setup(i)
	# A couple of bags already sorted in the first cart.
	for i in 2:
		var b := Bag.new()
		b.setup(0, rng)
		b.position = Vector3(-8.0 + i * 0.9, 0.55, -0.2)
		b.rotation.y = rng.randf_range(-0.5, 0.5)
		b.freeze = true
		w.add_child(b)

	# Office computer desk on the right.
	var desk_mat := _mat(Color(0.35, 0.25, 0.16))
	_box(w, Vector3(1.6, 0.08, 0.8), Vector3(4.2, 0.78, 0.6), desk_mat)
	_box(w, Vector3(1.5, 0.74, 0.7), Vector3(4.2, 0.37, 0.6), _mat(Color(0.22, 0.16, 0.1)))
	var screen := _mat(Color(0.1, 0.3, 0.25))
	screen.emission_enabled = true
	screen.emission = Color(0.15, 0.6, 0.45)
	screen.emission_energy_multiplier = 0.8
	var mon := _box(w, Vector3(0.9, 0.55, 0.05), Vector3(4.2, 1.15, 0.35), screen)
	mon.rotation_degrees.y = -35
	var shop := Label3D.new()
	shop.text = "BAGCO OS\nUpgrades · Staff\nExpand"
	shop.font_size = 40
	shop.pixel_size = 0.004
	shop.position = Vector3(4.2, 1.15, 0.35)
	shop.rotation_degrees.y = -35
	shop.translate_object_local(Vector3(0, 0, 0.04))
	w.add_child(shop)

	# Departures board on the back wall.
	var board := Label3D.new()
	board.text = "DEPARTURES\nLHR  London     10:15  BOARDING\nJFK  New York   10:40  ON TIME\nNRT  Tokyo      11:05  ON TIME"
	board.font_size = 64
	board.pixel_size = 0.006
	board.modulate = Color(1.0, 0.8, 0.3)
	board.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	board.position = Vector3(-2, 2.9, -7.95)
	w.add_child(board)

	# First-person camera with hands holding a bag.
	var cam := Camera3D.new()
	cam.fov = 75
	w.add_child(cam)
	cam.position = Vector3(2.2, 1.65, 3.4)
	cam.look_at(Vector3(-2.2, 0.85, -2.8))
	cam.current = true
	var held := Bag.new()
	held.setup(1, rng)
	held.freeze = true
	cam.add_child(held)
	held.position = Vector3(0.55, -0.62, -1.35)
	held.rotation_degrees = Vector3(8, 18, -4)
	var sleeve := _mat(Color(1.0, 0.5, 0.05))
	var skin := _mat(Color(0.85, 0.68, 0.55))
	for side in [-1.0, 1.0]:
		var arm := MeshInstance3D.new()
		var cm := CapsuleMesh.new()
		cm.radius = 0.07
		cm.height = 0.7
		arm.mesh = cm
		arm.material_override = sleeve
		arm.position = Vector3(0.55 + side * 0.36, -0.82, -0.9)
		arm.rotation_degrees = Vector3(-70, 0, side * -12)
		cam.add_child(arm)
		var hand := MeshInstance3D.new()
		var sm := SphereMesh.new()
		sm.radius = 0.08
		sm.height = 0.16
		hand.mesh = sm
		hand.material_override = skin
		hand.position = Vector3(0.55 + side * 0.3, -0.67, -1.22)
		cam.add_child(hand)

	# First-person tweaks: no floating tags, upright cart signs, a ceiling.
	for n in w.find_children("*", "Label3D", true, false):
		var l := n as Label3D
		if l.top_level:
			l.visible = false
		if l.text.begins_with("BAGGAGE HALL"):
			l.visible = false
	for n in w.find_children("*", "Node3D", true, false):
		if n.get_parent() is SortCart and not (n is MeshInstance3D) and not (n is Label3D) and absf(n.rotation_degrees.x + 50.0) < 0.1:
			n.rotation_degrees.x = 0.0
	var ceil_mat := _mat(Color(0.16, 0.17, 0.2))
	_box(w, Vector3(26, 0.3, 18), Vector3(0, 4.1, 0), ceil_mat)
	var lamp_mat := _mat(Color(1, 0.95, 0.8))
	lamp_mat.emission_enabled = true
	lamp_mat.emission = Color(1, 0.92, 0.75)
	lamp_mat.emission_energy_multiplier = 3.0
	for x in [-7.0, 0.0, 7.0]:
		for z in [-3.5, 3.5]:
			_box(w, Vector3(1.6, 0.06, 0.4), Vector3(x, 3.93, z), lamp_mat)
	for n in w.find_children("*", "OmniLight3D", true, false):
		n.position.y = 3.6
		n.light_energy = 1.6
	_hud()
	for i in 10:
		await process_frame
	await RenderingServer.frame_post_draw
	var path := ProjectSettings.globalize_path("user://fp_mockup.png")
	root.get_viewport().get_texture().get_image().save_png(path)
	print("saved ", path)
	quit()


func _hud() -> void:
	var layer := CanvasLayer.new()
	root.add_child(layer)
	var day := _label(layer, "Day 3  ·  9:42 AM", 34, Vector2(28, 18))
	var rep := _label(layer, "Reputation  72%", 24, Vector2(30, 66))
	var money := _label(layer, "$ 1,284", 44, Vector2(1360, 14))
	money.add_theme_color_override("font_color", Color(0.55, 1.0, 0.55))
	var goal := _label(layer, "Today  $186  ·  Bags sorted 23", 24, Vector2(1220, 70))
	var cross := _label(layer, "+", 34, Vector2(790, 425))
	cross.modulate.a = 0.85
	var prompt := _label(layer, "JFK  New York  ·  Fragile  +$14\n[E] Drop    [F] Throw    [Tab] Clipboard", 26, Vector2(560, 760))
	prompt.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	prompt.size = Vector2(480, 0)
	var popup := _label(layer, "+$9", 40, Vector2(330, 330))
	popup.add_theme_color_override("font_color", Color(0.55, 1.0, 0.55))
	for l in [day, rep, goal]:
		pass


func _label(parent: Node, text: String, font_size: int, pos: Vector2) -> Label:
	var l := Label.new()
	l.text = text
	l.position = pos
	l.add_theme_font_size_override("font_size", font_size)
	l.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.85))
	l.add_theme_constant_override("outline_size", 8)
	parent.add_child(l)
	return l


func _mat(c: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.roughness = 0.7
	return m


func _box(parent: Node3D, size: Vector3, pos: Vector3, mat: Material) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = size
	mi.mesh = bm
	mi.material_override = mat
	mi.position = pos
	parent.add_child(mi)
	return mi
