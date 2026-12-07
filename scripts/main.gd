extends Node3D
## Wires the game together: builds the hall from BusinessState (so upgrades
## change the world), spawns bags, routes input, and turns world events into
## BusinessState calls.

const BELT1_CENTER := Vector3(-2.0, 0, -2.6)
const BELT1_LENGTH := 14.0
const BELT2_CENTER := Vector3(-11.2, 0, 2.6)
const BELT2_LENGTH := 7.0
const CONTAINER_Z := 1.2
const CONTAINER_XS := [-7.2, -4.6, -2.0, 0.6]
const AISLE_Z := -0.4
const MAX_BAGS := 30

var state: BusinessState
var hud: Hud
var player: Player
var belts: Array[Conveyor] = []
var containers: Array[UldContainer] = []
var porters: Array[Porter] = []
var board: Label3D
## Tests set this false to drive the player themselves.
var use_local_input := true

var _input: LocalInput
var _rng := RandomNumberGenerator.new()
var _spawn_acc := 0.0
var _next_belt := 0
var _bags_root: Node3D
var _expansion_root: Node3D
var _built_expansion := false
var _paused := false


func _ready() -> void:
	_rng.randomize()
	LocalInput.ensure_actions()
	_input = LocalInput.new()
	add_child(_input)

	state = BusinessState.new()
	state.name = "BusinessState"
	add_child(state)

	Hall.build(self)
	_bags_root = Node3D.new()
	_bags_root.name = "Bags"
	add_child(_bags_root)
	_build_base_layout()

	player = Player.new()
	player.name = "Player"
	player.spawn_point = Vector3(3.0, 0.05, 0.6)
	player.position = player.spawn_point
	add_child(player)
	player.looked_at_changed.connect(func(t: String) -> void: hud.set_prompt(t))

	hud = Hud.new()
	add_child(hud)
	hud.bind(state)
	hud.new_game_pressed.connect(_on_new_game)
	hud.continue_pressed.connect(_on_continue)
	hud.start_day_pressed.connect(func() -> void: state.start_day())
	hud.next_day_pressed.connect(func() -> void: state.next_day())
	hud.resume_pressed.connect(func() -> void: _set_paused(false))
	hud.quit_pressed.connect(func() -> void: get_tree().quit())
	hud.menu_closed.connect(_update_mouse)

	state.phase_changed.connect(_on_phase_changed)
	state.changed.connect(_apply_upgrades)
	hud.show_title(SaveGame.exists())
	_update_mouse()


# ------------------------------------------------------------------ layout

func _build_base_layout() -> void:
	var belt := _add_belt(BELT1_CENTER, 0.0, BELT1_LENGTH)
	belt.name = "Belt1"
	_add_container(Destinations.UNCLAIMED, Vector3(BELT1_CENTER.x + BELT1_LENGTH / 2 + 1.05, 0, BELT1_CENTER.z), -90.0)
	for i in Destinations.BASE_COUNT:
		_add_container(i, Vector3(CONTAINER_XS[i], 0, CONTAINER_Z), 180.0)
	var desk := OfficeDesk.new()
	desk.name = "OfficeDesk"
	desk.position = Vector3(7.5, 0, 2.2)
	desk.rotation_degrees.y = 180.0
	add_child(desk)
	desk.setup()
	desk.used.connect(_open_computer)
	board = Hall.departures_board(self, Destinations.BASE_COUNT)


func _build_expansion() -> void:
	if _built_expansion:
		return
	_built_expansion = true
	var belt := _add_belt(BELT2_CENTER, 90.0, BELT2_LENGTH)
	belt.name = "Belt2"
	_add_container(Destinations.UNCLAIMED, Vector3(BELT2_CENTER.x, 0, BELT2_CENTER.z - BELT2_LENGTH / 2 - 1.05), 0.0)
	_add_container(3, Vector3(CONTAINER_XS[3], 0, CONTAINER_Z), 180.0)
	Hall.update_board(board, state.destination_count())
	for p in porters:
		p.belts = belts
		p.containers = containers


func _add_belt(center: Vector3, yaw: float, length: float) -> Conveyor:
	var belt := Conveyor.new()
	belt.position = center
	belt.rotation_degrees.y = yaw
	add_child(belt)
	belt.setup(length, 1.2)
	belt.set_running(false)
	belts.append(belt)
	return belt


func _add_container(dest: int, pos: Vector3, yaw: float) -> UldContainer:
	var c := UldContainer.new()
	c.name = "Container_%s" % ("Lost%d" % containers.size() if dest < 0 else Destinations.code(dest))
	c.position = pos
	c.rotation_degrees.y = yaw
	add_child(c)
	c.setup(dest)
	c.bag_landed.connect(_on_bag_landed)
	containers.append(c)
	return c


func _apply_upgrades() -> void:
	if state.has("expansion") and not _built_expansion:
		_build_expansion()
	player.speed_mult = 1.25 if state.has("shoes") else 1.0
	player.grip_mult = 1.35 if state.has("gloves") else 1.0
	player.scan_range = Player.SCAN_REACH if state.has("scanner") else 3.0
	for b in belts:
		b.speed = 1.6 if state.has("motor") else 1.2
		b.set_running(state.phase == BusinessState.Phase.WORKDAY)
	_sync_porters()


func _sync_porters() -> void:
	while porters.size() < state.porters:
		var p := Porter.new()
		p.name = "Porter%d" % (porters.size() + 1)
		p.position = Vector3(6.0 - porters.size() * 0.8, 0.05, 4.0)
		p.aisle_z = AISLE_Z
		p.belts = belts
		p.containers = containers
		add_child(p)
		porters.append(p)
	while porters.size() > state.porters:
		var p: Porter = porters.pop_back()
		p.release()
		p.queue_free()
	for p in porters:
		p.working = state.phase == BusinessState.Phase.WORKDAY


# ------------------------------------------------------------------ flow

func _on_new_game() -> void:
	SaveGame.erase()
	_clear_bags()
	state.reset_new_game()
	hud.close_menu()
	SaveGame.save(state)
	_update_mouse()


func _on_continue() -> void:
	_clear_bags()
	if not SaveGame.load_into(state):
		state.reset_new_game()
	hud.close_menu()
	_update_mouse()


func _on_phase_changed(phase: BusinessState.Phase) -> void:
	_apply_upgrades()
	match phase:
		BusinessState.Phase.WORKDAY:
			_spawn_acc = 0.6
		BusinessState.Phase.REPORT:
			player.release()
			_clear_bags()
			SaveGame.save(state)
			hud.show_report(state.last_report, false)
		BusinessState.Phase.BANKRUPT:
			player.release()
			_clear_bags()
			SaveGame.erase()
			hud.show_report(state.last_report, true)
		BusinessState.Phase.PREP:
			player.respawn()
			SaveGame.save(state)
	_update_mouse()


func _open_computer() -> void:
	player.release()
	hud.show_computer()
	_update_mouse()


func _set_paused(on: bool) -> void:
	_paused = on
	get_tree().paused = false # world keeps running; only the menu blocks input
	if on:
		hud.show_pause()
	else:
		hud.close_menu()
	_update_mouse()


func _update_mouse() -> void:
	var menu := hud != null and hud.is_menu_open()
	_input.enabled = not menu and use_local_input
	player.controls_enabled = not menu
	if DisplayServer.get_name() == "headless":
		return
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE if menu else Input.MOUSE_MODE_CAPTURED


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("pause") and state.phase != BusinessState.Phase.TITLE:
		if _paused:
			_set_paused(false)
		elif not hud.is_menu_open():
			_set_paused(true)
		else:
			hud.close_menu()
			_update_mouse()
	elif event.is_action_pressed("start_day") and state.phase == BusinessState.Phase.PREP and not hud.is_menu_open():
		state.start_day()
	elif event is InputEventMouseButton and event.pressed and not hud.is_menu_open() and Input.mouse_mode != Input.MOUSE_MODE_CAPTURED:
		_update_mouse()


func _physics_process(delta: float) -> void:
	if use_local_input:
		_input.poll_into(player.input, delta)
	if player.global_position.y < -5.0:
		player.respawn()

	if state.phase == BusinessState.Phase.WORKDAY:
		_spawn_acc += delta * state.bag_rate()
		while _spawn_acc >= 1.0:
			_spawn_acc -= 1.0
			_spawn_bag()

	for node in get_tree().get_nodes_in_group("bags"):
		var bag := node as Bag
		if bag and bag.state == Bag.State.LOOSE and bag.global_position.y < -5.0:
			bag.mark_lost()
			state.bag_unclaimed()


func spawn_bag(dest: int = -1, kind: String = "", belt_index: int = -1) -> Bag:
	return _spawn_bag(dest, kind, belt_index)


func _spawn_bag(dest: int = -1, kind: String = "", belt_index: int = -1) -> Bag:
	if get_tree().get_nodes_in_group("bags").size() >= MAX_BAGS:
		return null
	if dest < 0:
		dest = _rng.randi_range(0, state.destination_count() - 1)
	if kind == "":
		kind = Bag.KINDS[_rng.randi() % Bag.KINDS.size()]
	if belt_index < 0:
		belt_index = _next_belt % belts.size()
		_next_belt += 1
	var belt := belts[belt_index]
	var bag := Bag.new()
	bag.setup(dest, kind, _rng)
	bag.damaged.connect(func(_b: Bag) -> void: state.bag_damaged())
	_bags_root.add_child(bag)
	bag.global_position = belt.spawn_point() + Vector3.UP * (bag.size.y / 2 + 0.05)
	bag.global_rotation.y = belt.global_rotation.y + _rng.randf_range(-0.25, 0.25)
	return bag


func _clear_bags() -> void:
	for p in porters:
		p.release()
	for node in get_tree().get_nodes_in_group("bags"):
		node.remove_from_group("bags")
		node.queue_free()


func _on_bag_landed(bag: Bag, c: UldContainer) -> void:
	if state.phase != BusinessState.Phase.WORKDAY:
		return
	var by_staff: bool = bag.get_meta("by_staff", false)
	if c.destination == Destinations.UNCLAIMED:
		bag.mark_lost()
		state.bag_unclaimed()
	elif c.destination == bag.destination:
		bag.mark_sorted()
		if bag.is_damaged:
			state.today["sorted"] += 1
		else:
			state.bag_sorted(bag.kind, by_staff)
	else:
		bag.remove_meta("by_staff")
		bag.remove_meta("claimed")
		bag.reject(Vector3(c.global_position.x, 0, AISLE_Z))
		state.bag_wrong(Destinations.code(bag.destination))
