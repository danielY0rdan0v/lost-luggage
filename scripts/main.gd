extends Node3D
## Wires the game together: builds the hall from BusinessState (so upgrades
## change the world), spawns bags, routes input, and turns world events into
## BusinessState calls.

## Incoming belts come out of the side walls along z = BELT_Z.
const BELT_Z := -2.6
const BELT1_FROM_X := -Hall.HALF_X + 0.15
const BELT1_TO_X := 1.0
const BELT2_FROM_X := Hall.HALF_X - 0.15
const BELT2_TO_X := 5.0
## Outgoing belts: one per flight, from the loading end at OUT_Z to the front wall.
const OUT_XS := [-10.0, -5.5, -1.0, 3.5]
const OUT_Z := 0.6
const AISLE_Z := -0.4
const MAX_BAGS := 30

var state: BusinessState
var hud: Hud
var player: Player
var belts: Array[Conveyor] = []
var outgoing: Array[OutgoingBelt] = []
var cages: Array[UldContainer] = []
var arrivals: ArrivalsHall
var incoming_portals: Array[WallPortal] = []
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
	player.spawn_point = Vector3(6.0, 0.05, -0.2)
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
	Settings.apply(get_tree())
	hud.show_title(SaveGame.exists())
	_update_mouse()


# ------------------------------------------------------------------ layout

func _build_base_layout() -> void:
	var belt := _add_incoming(BELT1_FROM_X, BELT1_TO_X)
	belt.name = "Belt1"
	arrivals = ArrivalsHall.new()
	add_child(arrivals)
	arrivals.build(Hall.DOOR_X)
	for i in Destinations.BASE_COUNT:
		_add_outgoing(i)
	var desk := OfficeDesk.new()
	desk.name = "OfficeDesk"
	desk.position = Vector3(10.5, 0, 2.2)
	desk.rotation_degrees.y = 180.0
	add_child(desk)
	desk.setup()
	desk.used.connect(_open_computer)
	board = Hall.departures_board(self, Destinations.BASE_COUNT)


func _build_expansion() -> void:
	if _built_expansion:
		return
	_built_expansion = true
	var belt := _add_incoming(BELT2_FROM_X, BELT2_TO_X)
	belt.name = "Belt2"
	_add_outgoing(3)
	Hall.update_board(board, state.destination_count())
	for p in porters:
		p.belts = belts
		p.targets = outgoing


## An incoming belt that comes out of a side wall, with a lost-bag cage at its end.
func _add_incoming(from_x: float, to_x: float) -> Conveyor:
	var dir := signf(to_x - from_x)
	var length := absf(to_x - from_x)
	var belt := Conveyor.new()
	belt.position = Vector3((from_x + to_x) / 2, 0, BELT_Z)
	belt.rotation_degrees.y = 0.0 if dir > 0 else 180.0
	# Workers stand on the aisle side (+Z in the world).
	belt.pickup_side = 1.0 if dir > 0 else -1.0
	add_child(belt)
	belt.setup(length, 1.2, false)
	belt.set_running(false)
	belts.append(belt)
	var portal := WallPortal.new()
	portal.position = Vector3(from_x - dir * 0.02, 0, BELT_Z)
	portal.rotation_degrees.y = 90.0 * dir
	add_child(portal)
	portal.setup("", Vector2(1.6, 1.2), 0.5)
	incoming_portals.append(portal)
	var cage := UldContainer.new()
	cage.name = "LostCage%d" % cages.size()
	cage.position = Vector3(to_x + dir * 1.05, 0, BELT_Z)
	cage.rotation_degrees.y = -90.0 * dir
	add_child(cage)
	cage.setup(Destinations.UNCLAIMED)
	cage.bag_landed.connect(_on_bag_caged)
	cages.append(cage)
	return belt


func _add_outgoing(dest: int) -> OutgoingBelt:
	var ob := OutgoingBelt.new()
	ob.name = "Out_%s" % Destinations.code(dest)
	ob.position = Vector3(OUT_XS[dest], 0, OUT_Z)
	ob.rotation_degrees.y = -90.0 # belt runs toward +Z, through the front wall
	add_child(ob)
	var wall_inner := Hall.HALF_Z - 0.15
	ob.setup(dest, Hall.HALF_Z - OUT_Z, wall_inner - 0.06 - OUT_Z, dest + 1)
	ob.bag_landed.connect(_on_bag_landed)
	ob.bag_delivered.connect(_on_bag_delivered)
	outgoing.append(ob)
	arrivals.open_route(dest, OUT_XS[dest], dest + 1)
	return ob


func _apply_upgrades() -> void:
	if state.has("expansion") and not _built_expansion:
		_build_expansion()
	player.speed_mult = 1.25 if state.has("shoes") else 1.0
	player.grip_mult = 1.35 if state.has("gloves") else 1.0
	player.scan_range = Player.SCAN_REACH if state.has("scanner") else 3.0
	var on := state.phase == BusinessState.Phase.WORKDAY
	for b in belts:
		b.speed = 1.6 if state.has("motor") else 1.2
		b.set_running(on)
	for pt in incoming_portals:
		pt.set_flashing(on)
	for ob in outgoing:
		ob.set_running(on, 1.2)
	_sync_porters()


func _sync_porters() -> void:
	while porters.size() < state.porters:
		var p := Porter.new()
		p.name = "Porter%d" % (porters.size() + 1)
		p.position = Vector3(6.0 - porters.size() * 0.8, 0.05, 4.0)
		p.aisle_z = AISLE_Z
		p.belts = belts
		p.targets = outgoing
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
	_clear_bags(true)
	state.reset_new_game()
	hud.close_menu()
	SaveGame.save(state)
	_update_mouse()


func _on_continue() -> void:
	_clear_bags(true)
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


func _clear_bags(include_arrivals := false) -> void:
	if include_arrivals and arrivals:
		arrivals.clear()
	for p in porters:
		p.release()
	for node in get_tree().get_nodes_in_group("bags"):
		node.remove_from_group("bags")
		node.queue_free()


## A bag settled on an outgoing belt: right flight pays, wrong flight costs.
func _on_bag_landed(bag: Bag, ob: OutgoingBelt) -> void:
	if state.phase != BusinessState.Phase.WORKDAY:
		return
	var by_staff: bool = bag.get_meta("by_staff", false)
	if ob.destination == bag.destination:
		bag.mark_sorted()
		ob.flash(true)
		if bag.is_damaged:
			state.today["sorted"] += 1
		else:
			state.bag_sorted(bag.kind, by_staff)
	else:
		bag.remove_meta("by_staff")
		bag.remove_meta("claimed")
		ob.flash(false)
		bag.reject(Vector3(ob.global_position.x, 0, AISLE_Z - 1.0))
		# Charge once per mistake, not again if it bounces back on.
		var now := Time.get_ticks_msec()
		if bag.get_meta("rejected_by", "") != ob.name or now - int(bag.get_meta("rejected_at", 0)) > 6000:
			state.bag_wrong(Destinations.code(bag.destination))
		bag.set_meta("rejected_by", ob.name)
		bag.set_meta("rejected_at", now)


## A sorted bag went through the wall: it shows up on its carousel in arrivals.
func _on_bag_delivered(bag: Bag, ob: OutgoingBelt) -> void:
	var size := bag.size
	var visual := bag.take_visual()
	arrivals.receive(ob.destination, visual, size)
	state.bag_delivered()


func _on_bag_caged(bag: Bag, _c: UldContainer) -> void:
	if state.phase != BusinessState.Phase.WORKDAY:
		return
	bag.mark_lost()
	state.bag_unclaimed()

