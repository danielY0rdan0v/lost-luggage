extends SceneTree
## Dev helper: renders the realistic cast in different poses to user://cast.png
## and a close-up to user://cast_face.png.
## Run: godot --path . -s res://tools/character_test.gd

func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var w := Node3D.new()
	root.add_child(w)
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.25, 0.27, 0.3)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.7, 0.72, 0.78)
	env.ambient_light_energy = 0.6
	env.tonemap_mode = Environment.TONE_MAPPER_AGX
	env.ssao_enabled = true
	var we := WorldEnvironment.new()
	we.environment = env
	w.add_child(we)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-40, -30, 0)
	sun.light_energy = 1.6
	sun.shadow_enabled = true
	w.add_child(sun)
	MeshKit.add(w, MeshKit.box(Vector3(20, 0.1, 20)), MatKit.pbr(Color(0.5, 0.5, 0.5), 0.7), Vector3(0, -0.05, 0))
	var files: Array = CharacterArt.PASSENGERS + CharacterArt.WORKERS
	var poses := ["stand", "wait", "phone", "walk", "stand", "reach", "carry"]
	var people: Array[Node3D] = []
	for i in files.size():
		var rng := RandomNumberGenerator.new()
		rng.seed = i
		var kind := "worker" if i >= CharacterArt.PASSENGERS.size() else "passenger"
		var pose: String = poses[i % poses.size()]
		var p := CharacterArt.build(w, kind, rng, "stand" if pose in ["walk", "carry"] else pose)
		# Force each model so all of them appear once.
		p.queue_free()
		p = _build_file(w, files[i], "stand" if pose in ["walk", "carry"] else pose)
		p.position = Vector3(-3.6 + i * 1.2, 0, 0)
		p.rotation_degrees.y = 180 + (i - 3) * 6
		if pose == "walk":
			CharacterArt.animate_walk(p, 1.3, 1.0)
		elif pose == "carry":
			CharacterArt.set_carry(p, true)
		people.append(p)
	var cam := Camera3D.new()
	cam.fov = 40
	w.add_child(cam)
	cam.position = Vector3(0, 1.4, 7.5)
	cam.look_at(Vector3(0, 0.9, 0))
	cam.current = true
	for i in 10:
		await process_frame
	await RenderingServer.frame_post_draw
	root.get_viewport().get_texture().get_image().save_png(ProjectSettings.globalize_path("user://cast.png"))
	var cam2 := Camera3D.new()
	cam2.fov = 30
	w.add_child(cam2)
	cam2.position = Vector3(-3.6, 1.6, 1.4)
	cam2.look_at(Vector3(-3.6, 1.5, 0))
	cam2.current = true
	for i in 4:
		await process_frame
	await RenderingServer.frame_post_draw
	root.get_viewport().get_texture().get_image().save_png(ProjectSettings.globalize_path("user://cast_face.png"))
	print("saved ", ProjectSettings.globalize_path("user://cast.png"))
	quit()


func _build_file(parent: Node3D, file: String, pose: String) -> Node3D:
	# Same as CharacterArt.build but for one named model.
	var keep_p: Array = CharacterArt.PASSENGERS
	var rng := RandomNumberGenerator.new()
	var idx := keep_p.find(file)
	if idx >= 0:
		# Find a seed that picks this file from the passenger pool.
		for s in 200:
			rng.seed = s
			if rng.randi() % keep_p.size() == idx:
				rng.seed = s
				return CharacterArt.build(parent, "passenger", rng, pose)
	return CharacterArt.build(parent, "worker", rng, pose)
