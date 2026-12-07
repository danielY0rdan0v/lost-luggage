extends SceneTree
## Headless smoke test: plays a scripted workday through the real main scene.
## Run: godot --headless --fixed-fps 60 -s res://tests/smoke_test.gd
## Exits with code 0 when every check passes, 1 otherwise.

var _failures := 0
var main: Node3D


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	SaveGame.erase()
	main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	main.use_local_input = false
	await _frames(5)
	var s: BusinessState = main.state
	var p: Player = main.player
	_check(s.phase == BusinessState.Phase.TITLE, "starts on the title screen")

	main._on_new_game()
	await _frames(2)
	_check(s.phase == BusinessState.Phase.PREP and s.money == Catalog.START_MONEY, "new game starts in prep with starting money")
	s.start_day()
	main.set("_spawn_acc", -99999.0) # the test spawns bags itself
	await _frames(2)
	_check(main.belts[0].running, "belt runs during the workday")

	# 1. Belt carries bags.
	var bag: Bag = main.spawn_bag(0, "suitcase", 0)
	await _frames(30)
	var x0 := bag.global_position.x
	await _frames(90)
	_check(bag.global_position.x - x0 > 1.2, "belt moves bags (%.2f m)" % (bag.global_position.x - x0))

	# 2. Aim at it and pick it up with the interact button.
	p.global_position = Vector3(bag.global_position.x, 0.05, -1.0)
	p.rotation.y = 0.0
	p.input.look = Vector2(0, 0.6)
	await _frames(3)
	p.input.interact = true
	await _frames(15)
	_check(p.held == bag, "player picks up the bag they look at")

	# 3. Walk to the London container and drop it in.
	var c0: UldContainer = main.containers[1]
	var stand := c0.load_stand()
	await _walk_to(p, stand)
	# Turn around slowly to face the container (+z) without flinging the bag.
	for i in 45:
		p.input.look = Vector2(PI / 45.0, -0.2 / 45.0)
		await physics_frame
	await _frames(30)
	_check(p.held == bag, "still holding the bag at the container")
	var money_before := s.money
	p.input.interact = true
	await _frames(90)
	_check(s.money == money_before + s.pay_for("suitcase"), "correct container pays (money %d -> %d)" % [money_before, s.money])

	# 4. Wrong container charges a fee and kicks the bag out.
	var wrong: Bag = main.spawn_bag(1, "duffel", 0)
	wrong.global_position = c0.drop_point()
	wrong.linear_velocity = Vector3.ZERO
	money_before = s.money
	await _frames(60)
	_check(s.money == money_before - Catalog.WRONG_CONTAINER_FEE and s.today["wrong"] == 1, "wrong container costs a fee")
	_check(wrong.state == Bag.State.LOOSE, "wrongly loaded bag stays in play")

	# 5. Bags riding off the belt end land in the lost-bag cage.
	var lost: Bag = main.spawn_bag(2, "suitcase", 0)
	lost.global_position = main.belts[0].to_global(Vector3(main.BELT1_LENGTH / 2 - 0.6, 0.8, 0))
	await _frames(240)
	_check(s.today["unclaimed"] == 1, "bag off the belt end counts as missed (%d)" % s.today["unclaimed"])

	# 6. Shop: upgrades, hiring and the expansion.
	_check(s.buy("shoes") and p.speed_mult > 1.0, "buying running shoes speeds you up")
	s.money += 3000
	_check(s.hire_porter() and main.porters.size() == 1, "hiring a porter adds one to the hall")
	_check(s.buy("expansion"), "can buy the terminal expansion")
	await _frames(2)
	_check(main.belts.size() == 2 and s.destination_count() == 4, "expansion adds a second belt and Paris")

	# 7. The porter sorts bags on its own.
	for i in 4:
		main.spawn_bag(i % 3, "suitcase", 0)
		await _frames(45)
	var waited := 0
	while s.today["by_staff"] < 1 and waited < 60 * 40:
		await physics_frame
		waited += 1
	_check(s.today["by_staff"] >= 1, "porter sorts bags by itself (%d after %.0f s)" % [s.today["by_staff"], waited / 60.0])

	# 8. End of day: rent and wages, report, save, reload.
	var m := s.money
	s.elapsed = s.day_length_sec - 0.01
	await _frames(3)
	_check(s.phase == BusinessState.Phase.REPORT, "day ends with a report")
	_check(s.money == m - Catalog.RENT_PER_DAY - Catalog.PORTER_WAGE, "rent and wages are paid")
	_check(SaveGame.exists(), "progress is saved")
	var copy := BusinessState.new()
	root.add_child(copy)
	SaveGame.load_into(copy)
	_check(copy.money == s.money and copy.porters == 1 and copy.has("expansion"), "save loads back")
	s.next_day()
	await _frames(2)
	_check(s.day == 2 and s.phase == BusinessState.Phase.PREP, "next day starts in prep")

	SaveGame.erase()
	print("SMOKE TEST %s (%d failures)" % ["PASSED" if _failures == 0 else "FAILED", _failures])
	quit(0 if _failures == 0 else 1)


func _walk_to(p: Player, target: Vector3) -> void:
	for i in 600:
		var to := target - p.global_position
		to.y = 0
		if to.length() < 0.2:
			break
		# Player moves relative to where it faces (-z forward at yaw 0).
		var m := to.normalized().rotated(Vector3.UP, -p.rotation.y)
		p.input.move = Vector2(m.x, m.z)
		await physics_frame
	p.input.move = Vector2.ZERO
	await _frames(10)


func _frames(n: int) -> void:
	for i in n:
		await physics_frame


func _check(ok: bool, what: String) -> void:
	print(("  ok    " if ok else "  FAIL  ") + what)
	if not ok:
		_failures += 1
