extends SceneTree
## Dev helper: renders two screenshots to the user:// folder (needs a GPU or xvfb + llvmpipe).
## Run: godot --rendering-driver opengl3 -s res://tools/screenshot.gd
func _initialize() -> void:
	_run.call_deferred()
func _run() -> void:
	var main: Node3D = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	for i in 20: await process_frame
	await _save("user://briefing.png")
	main.game.start_shift()
	main.game.max_strikes = 99
	main.local_peer_id = 0
	main.set("_spawn_timer", 99999.0)
	var p: Player = main.players[0]
	for i in 6:
		var b: Bag = main.spawn_bag(i % 3)
		b.global_position = Vector3(-10 + i * 2.2, 1.4, -5)
		await process_frame
	var b2: Bag = main.spawn_bag(1)
	b2.global_position = Vector3(-3, 0.6, -1.5)
	p.global_position = Vector3(-3, 0.1, -0.1)
	await physics_frame
	p.input.grab = true
	for i in 40: await physics_frame
	p.input.move = Vector2(0.6, 0.3)
	for i in 30: await physics_frame
	p.input.move = Vector2.ZERO
	for i in 60: await process_frame
	await _save("user://shift.png")
	quit()
func _save(path: String) -> void:
	await RenderingServer.frame_post_draw
	root.get_viewport().get_texture().get_image().save_png(ProjectSettings.globalize_path(path))
	print("saved ", ProjectSettings.globalize_path(path))
