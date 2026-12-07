extends SceneTree
## Dev helper: plays a little and saves screenshots to user://shot_*.png.
## Run: godot --resolution 1600x900 -s res://tools/screenshot.gd

func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	SaveGame.erase()
	var main: Node3D = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	main.use_local_input = false
	await _frames(10)
	await _save("title")
	if OS.get_cmdline_user_args().has("--carry-only"):
		pass
	main._on_new_game()
	var s: BusinessState = main.state
	s.money = 640
	s.hire_porter()
	s.start_day()
	s.elapsed = 95.0
	await _frames(10)
	await _save("prep_hint_gone")
	for i in 6:
		var b: Bag = main.spawn_bag()
		b.global_position = main.belts[0].to_global(Vector3(-5.5 + i * 2.0, 0.8, 0))
	var p: Player = main.player
	var bag: Bag = main.spawn_bag(1, "suitcase", 0)
	await _frames(4)
	p.global_position = Vector3(bag.global_position.x + 1.0, 0.05, -0.9)
	p.rotation.y = 0.0
	p.input.look = Vector2(0, 0.6)
	await _frames(3)
	p.grab(bag)
	for i in 12:
		p.input.look = Vector2(-2.3 / 12.0, -0.45 / 12.0)
		await _frames(1)
	await _frames(12)
	await _save("carry")
	main._open_computer()
	await _frames(10)
	await _save("computer")
	main.hud.close_menu()
	s.elapsed = s.day_length_sec
	await _frames(10)
	await _save("report")
	SaveGame.erase()
	quit()


func _frames(n: int) -> void:
	for i in n:
		await process_frame


func _save(tag: String) -> void:
	await RenderingServer.frame_post_draw
	var path := ProjectSettings.globalize_path("user://shot_%s.png" % tag)
	root.get_viewport().get_texture().get_image().save_png(path)
	print("saved ", path)
