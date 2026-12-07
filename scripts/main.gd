extends Node3D
## Wires one night shift together: builds the hall, spawns bags and players,
## routes input, and turns world events into GameState calls.
##
## Co-op seams: players are created by `add_player(peer_id)`, each owns a
## PlayerInput that is filled here for the local player only, and every rules
## decision goes through GameState. When networking is added, the host keeps
## running this logic and clients just send their PlayerInput.

const BELT_Z := -5.0
const BELT_START_X := -11.5
const BELT_END_X := 6.0
const BELT_HEIGHT := 0.8
const BELT_SPEED := 1.4
const MAX_LOOSE_BAGS := 24
const PLAYER_COLORS: Array[Color] = [
	Color(1.0, 0.5, 0.05), Color(0.2, 0.85, 0.4), Color(0.8, 0.3, 0.95), Color(0.2, 0.8, 0.95),
]

var game: GameState
var hud: Hud
var players: Array[Player] = []
var local_peer_id := 1

var _local_input := LocalInput.new()
var _rng := RandomNumberGenerator.new()
var _spawn_timer := 1.5
var _bags_root: Node3D


func _ready() -> void:
	_rng.randomize()
	LocalInput.ensure_actions()

	game = GameState.new()
	game.name = "GameState"
	add_child(game)

	HallBuilder.build(self)
	_build_belt_and_carts()
	_bags_root = Node3D.new()
	_bags_root.name = "Bags"
	add_child(_bags_root)

	add_player(local_peer_id)

	hud = Hud.new()
	add_child(hud)
	hud.bind(game)
	game.phase_changed.connect(_on_phase_changed)


func add_player(peer_id: int) -> Player:
	var p := Player.new()
	p.name = "Player%d" % peer_id
	p.peer_id = peer_id
	p.player_color = PLAYER_COLORS[(peer_id - 1) % PLAYER_COLORS.size()]
	p.spawn_point = Vector3(-1.5 + 1.0 * players.size(), 0.1, 0.0)
	p.position = p.spawn_point
	p.bitten.connect(func() -> void: hud.show_toast("Ouch! Bitten by a bag!", false))
	add_child(p)
	players.append(p)
	return p


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("quit"):
		get_tree().quit()
	elif event.is_action_pressed("start"):
		match game.phase:
			GameState.Phase.BRIEFING:
				game.start_shift()
			GameState.Phase.WON, GameState.Phase.LOST:
				get_tree().reload_current_scene()


func _physics_process(delta: float) -> void:
	for p in players:
		if p.peer_id == local_peer_id:
			_local_input.poll_into(p.input)
		if p.global_position.y < -5.0:
			p.respawn()

	if game.is_running():
		_spawn_timer -= delta
		if _spawn_timer <= 0.0:
			_spawn_timer = lerpf(7.0, 4.0, game.progress()) * _rng.randf_range(0.8, 1.2)
			_spawn_bag()

	for node in get_tree().get_nodes_in_group("bags"):
		var bag := node as Bag
		if bag and bag.state == Bag.State.LOOSE and bag.global_position.y < -5.0:
			bag.mark_lost()
			game.register_strike("A %s bag fell out of the hall!" % Destinations.code(bag.destination))


func spawn_bag(dest: int = -1) -> Bag:
	return _spawn_bag(dest)


func _spawn_bag(dest: int = -1) -> Bag:
	if get_tree().get_nodes_in_group("bags").size() >= MAX_LOOSE_BAGS:
		return null
	if dest < 0:
		dest = _rng.randi_range(0, Destinations.count() - 1)
	var bag := Bag.new()
	bag.setup(dest, _rng)
	bag.position = Vector3(BELT_START_X + 1.0, BELT_HEIGHT + bag.size.y / 2 + 0.3, BELT_Z)
	bag.rotation.y = _rng.randf_range(-0.3, 0.3)
	_bags_root.add_child(bag)
	return bag


func _build_belt_and_carts() -> void:
	var belt := Conveyor.new()
	belt.name = "Belt"
	var length := BELT_END_X - BELT_START_X
	belt.position = Vector3((BELT_START_X + BELT_END_X) / 2, 0, BELT_Z)
	add_child(belt)
	belt.setup(length, 1.6, BELT_HEIGHT, BELT_SPEED)

	# The hatch bags come out of.
	var hatch_mat := StandardMaterial3D.new()
	hatch_mat.albedo_color = Color(0.08, 0.08, 0.1)
	var hatch := MeshInstance3D.new()
	var hm := BoxMesh.new()
	hm.size = Vector3(1.0, 2.2, 2.4)
	hatch.mesh = hm
	hatch.material_override = hatch_mat
	hatch.position = Vector3(BELT_START_X - 0.3, 1.1, BELT_Z)
	add_child(hatch)

	# Unclaimed bin catches whatever rides off the end of the belt.
	var bin := SortCart.new()
	bin.name = "UnclaimedBin"
	bin.position = Vector3(BELT_END_X + 1.5, 0, BELT_Z)
	add_child(bin)
	bin.setup(Destinations.UNCLAIMED, Vector3(2.2, 0.5, 2.2))
	bin.bag_landed.connect(_on_bag_landed)

	var xs := [-6.5, 0.0, 6.5]
	for i in Destinations.count():
		var cart := SortCart.new()
		cart.name = "Cart_%s" % Destinations.code(i)
		cart.position = Vector3(xs[i], 0, 4.0)
		add_child(cart)
		cart.setup(i)
		cart.bag_landed.connect(_on_bag_landed)


func _on_bag_landed(bag: Bag, cart: SortCart) -> void:
	if not game.is_running():
		return
	var code := Destinations.code(bag.destination)
	if cart.destination == Destinations.UNCLAIMED:
		bag.mark_lost()
		game.register_strike("A %s bag went unclaimed!" % code)
	elif cart.destination == bag.destination:
		bag.mark_sorted()
		game.register_sorted(code)
	else:
		bag.bite(_nearest_player_position(bag.global_position))
		game.register_strike("Wrong cart! That %s bag is furious!" % code)


func _nearest_player_position(from: Vector3) -> Vector3:
	var best := from + Vector3(0, 0, -2)
	var best_d := INF
	for p in players:
		var d := p.global_position.distance_to(from)
		if d < best_d:
			best_d = d
			best = p.global_position
	return best


func _on_phase_changed(phase: GameState.Phase) -> void:
	for p in players:
		p.controls_enabled = phase == GameState.Phase.SHIFT
		if phase != GameState.Phase.SHIFT:
			p.release()
