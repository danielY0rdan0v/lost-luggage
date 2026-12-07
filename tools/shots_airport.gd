extends SceneTree
## Screenshots of the airport layout: wall belt, outgoing belts, arrivals hall.
## Run: xvfb-run godot --rendering-driver vulkan --resolution 1600x900 -s res://tools/shots_airport.gd

var rng := RandomNumberGenerator.new()


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	rng.seed = 5
	SaveGame.erase()
	var main: Node3D = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	main.use_local_input = false
	await _frames(2)
	main._on_new_game()
	var s: BusinessState = main.state
	s.money = 5000
	s.hire_porter()
	s.hire_porter()
	s.start_day()
	main.set("_spawn_acc", -99999.0)
	await _frames(2)
	var p: Player = main.player
	# Bags along the incoming belt and riding the outgoing ones.
	for i in 7:
		var b: Bag = main.spawn_bag(rng.randi_range(0, 2), "", 0)
		b.global_position = main.belts[0].to_global(Vector3(-6.5 + i * 1.9, 0.8, 0))
	for ob: OutgoingBelt in main.outgoing:
		for k in 2:
			var b: Bag = main.spawn_bag(ob.destination, "", 0)
			b.global_position = ob.to_global(Vector3(2.0 + k * 3.0, 0.9, 0))
	# Fill the carousels and the hall.
	var arr: ArrivalsHall = main.arrivals
	for c: Carousel in arr.carousels.values():
		for k in 5:
			var b := Bag.new()
			b.setup(c.destination, Bag.KINDS[rng.randi() % Bag.KINDS.size()], rng)
			var sz := b.size
			c.receive(b.take_visual(), sz)
			c.bags[-1]["feed"] = -1.0
			c.bags[-1]["d"] = k * 3.0 + rng.randf()
			b.free()
		for k in 3:
			var ps := arr.spawn_passenger(c)
			ps.global_position = c.wait_spot()
			ps.step = Passenger.Step.WAIT
			ps.set("_path", [] as Array[Vector3])
			ps.look_at(Vector3(c.global_position.x, 0, ps.global_position.z), Vector3.UP)
	main.hud.set_fps_visible(true)
	await _frames(20)
	var only: String = OS.get_cmdline_user_args()[0] if OS.get_cmdline_user_args().size() > 0 else ""
	if only == "" or only == "wall":
		_place(p, Vector3(-6.5, 0.05, -0.6), Vector3(-12.8, 1.0, -2.6))
		await _frames(6)
		await _save("wall_belt")
	if only == "" or only == "out":
		_place(p, Vector3(1.8, 0.05, -1.3), Vector3(-5.5, 0.4, 5.5))
		await _frames(6)
		await _save("outgoing")
	if only == "" or only == "arr":
		_place(p, Vector3(10.5, 0.05, 23.5), Vector3(-2.0, 0.3, 15.0))
		await _frames(8)
		await _save("arrivals")
	if only == "" or only == "people":
		var c0: Carousel = arr.carousels.values()[0]
		var cp := c0.global_position
		_place(p, cp + Vector3(3.2, 0.05, 4.2), cp + Vector3(0, 0.9, 0))
		await _frames(8)
		await _save("people")
	if only == "" or only == "door":
		_place(p, Vector3(7.8, 0.05, 6.0), Vector3(7.8, 1.4, 12.0))
		await _frames(6)
		await _save("door")
	main.hud.set_fps_visible(false)
	SaveGame.erase()
	quit()


func _place(p: Player, pos: Vector3, look_at: Vector3) -> void:
	p.global_position = pos
	p.velocity = Vector3.ZERO
	var to := look_at - (pos + Vector3.UP * Player.EYE_HEIGHT)
	p.rotation.y = atan2(-to.x, -to.z)
	p.camera.rotation.x = atan2(to.y, Vector2(to.x, to.z).length())
	p.set("_pitch", p.camera.rotation.x)


func _frames(n: int) -> void:
	for i in n:
		await process_frame


func _save(tag: String) -> void:
	await RenderingServer.frame_post_draw
	var path := ProjectSettings.globalize_path("user://air_%s.png" % tag)
	root.get_viewport().get_texture().get_image().save_png(path)
	print("saved ", path)
