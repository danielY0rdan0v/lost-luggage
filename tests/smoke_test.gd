extends SceneTree
## Headless smoke test: loads the main scene and plays a scripted shift.
## Run: godot --headless --fixed-fps 60 -s res://tests/smoke_test.gd
## Exits with code 0 when every check passes, 1 otherwise.

var _failures := 0
var main: Node3D


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	await _frames(5)
	var game: GameState = main.game
	var player: Player = main.players[0]
	_check(game.phase == GameState.Phase.BRIEFING, "starts in briefing")

	game.start_shift()
	main.set("_spawn_timer", 99999.0) # we spawn bags ourselves
	main.local_peer_id = 0 # this test drives the player's input, not the keyboard
	await _frames(2)
	_check(player.controls_enabled, "controls enabled once the shift starts")

	# 1. The belt carries bags.
	var bag: Bag = main.spawn_bag(0)
	await _frames(30)
	var x0 := bag.global_position.x
	await _frames(90)
	var moved := bag.global_position.x - x0
	_check(moved > 1.5, "belt moves bags (moved %.2f m in 1.5 s)" % moved)

	# 2. Grab it from beside the belt.
	player.global_position = Vector3(bag.global_position.x, 0.1, bag.global_position.z + 1.6)
	player.facing = Vector3(0, 0, -1)
	await _frames(5)
	player.input.grab = true
	await _frames(20)
	_check(player.held == bag, "player can grab a bag")
	_check(bag.global_position.y > 1.2, "held bag is lifted (y=%.2f)" % bag.global_position.y)

	# 3. Carry it to the LHR cart and drop it in.
	var cart_pos := Vector3(-6.5, 0.0, 4.0)
	var stand := cart_pos + Vector3(0, 0, -1.6)
	for i in 600:
		var to := stand - player.global_position
		to.y = 0
		if to.length() < 0.25:
			break
		var m := to.normalized()
		player.input.move = Vector2(m.x, m.z)
		await physics_frame
	player.input.move = Vector2(0, 0.15)
	await _frames(40)
	player.input.move = Vector2.ZERO
	await _frames(30)
	_check(player.held == bag, "still holding the bag after the walk")
	player.input.grab = true
	await _frames(120)
	_check(game.sorted_count == 1, "dropping into the matching cart scores (sorted=%d)" % game.sorted_count)

	# 4. Wrong cart bites back.
	var wrong: Bag = main.spawn_bag(1)
	wrong.global_position = cart_pos + Vector3(0, 1.5, 0)
	wrong.linear_velocity = Vector3.ZERO
	await _frames(60)
	_check(game.strikes == 1, "wrong cart gives a strike (strikes=%d)" % game.strikes)
	_check(wrong.state == Bag.State.LOOSE, "wrongly sorted bag stays in play")

	# 5. Bags riding off the belt end up unclaimed.
	var lost: Bag = main.spawn_bag(2)
	lost.global_position = Vector3(5.0, 1.3, -5.0)
	await _frames(180)
	_check(game.strikes == 2, "bag falling off the belt end is a strike (strikes=%d)" % game.strikes)

	# 6. Night ends: not enough bags sorted means a loss.
	game.elapsed = game.night_length_sec - 0.01
	await _frames(3)
	_check(game.phase == GameState.Phase.LOST, "missing the quota at 6 AM loses")
	_check(game.clock_text() == "6:00 AM", "clock reads 6:00 AM at the end (%s)" % game.clock_text())

	print("SMOKE TEST %s (%d failures)" % ["PASSED" if _failures == 0 else "FAILED", _failures])
	quit(0 if _failures == 0 else 1)


func _frames(n: int) -> void:
	for i in n:
		await physics_frame


func _check(ok: bool, what: String) -> void:
	print(("  ok    " if ok else "  FAIL  ") + what)
	if not ok:
		_failures += 1
