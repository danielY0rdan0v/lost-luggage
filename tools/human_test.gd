extends SceneTree
## Dev helper: renders a line-up of procedural people to user://people.png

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
	env.ambient_light_energy = 0.5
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
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	var poses := ["stand", "carry", "reach", "wait", "phone", "stand"]
	for i in 6:
		var o := HumanArt.random_options(rng, "worker" if i < 2 else ("jacket" if i == 3 else "casual"))
		o["pose"] = poses[i]
		var hmn := HumanArt.build(w, o)
		hmn.position = Vector3(-2.5 + i * 1.0, 0, 0)
		hmn.rotation_degrees.y = 180 + (i - 2.5) * 8
	var cam := Camera3D.new()
	cam.fov = 40
	w.add_child(cam)
	cam.position = Vector3(0, 1.4, 5.2)
	cam.look_at(Vector3(0, 0.95, 0))
	for i in 8:
		await process_frame
	await RenderingServer.frame_post_draw
	var path := ProjectSettings.globalize_path("user://people.png")
	root.get_viewport().get_texture().get_image().save_png(path)
	print("saved ", path)
	var cam2 := Camera3D.new()
	cam2.fov = 30
	w.add_child(cam2)
	cam2.position = Vector3(-2.5, 1.62, 1.2)
	cam2.look_at(Vector3(-2.5, 1.55, 0))
	cam2.current = true
	for i in 4:
		await process_frame
	await RenderingServer.frame_post_draw
	root.get_viewport().get_texture().get_image().save_png(ProjectSettings.globalize_path("user://face.png"))
	quit()
