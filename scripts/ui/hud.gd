class_name Hud
extends CanvasLayer
## Everything on screen: status panels, crosshair, prompts, money popups,
## and the menus (title, office computer, end-of-day report, pause).
## It reads BusinessState and calls its shop methods; the game reacts to
## the signals below.

signal new_game_pressed
signal continue_pressed
signal start_day_pressed
signal next_day_pressed
signal resume_pressed
signal quit_pressed
signal menu_closed

var _s: BusinessState
var _root: Control
var _day: Label
var _rep_bar: ProgressBar
var _money: Label
var _today: Label
var _prompt_panel: PanelContainer
var _prompt: Label
var _hint: Label
var _toast: Label
var _toast_time := 0.0
var _crosshair: ColorRect
var _overlay: PanelContainer
var _overlay_box: VBoxContainer
var _menu_open := false
var _fps: Label
var _fps_t := 0.0


func bind(state: BusinessState) -> void:
	_s = state
	_build()
	_fps = Label.new()
	_fps.add_theme_font_size_override("font_size", 18)
	_fps.add_theme_color_override("font_color", Color(0.75, 1.0, 0.6))
	_fps.add_theme_color_override("font_outline_color", Color.BLACK)
	_fps.add_theme_constant_override("outline_size", 4)
	_fps.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT)
	_fps.offset_left = 16
	_fps.offset_top = -40
	_fps.offset_bottom = -12
	_fps.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_fps)
	Settings.load_settings()
	_fps.visible = Settings.show_fps
	state.changed.connect(_refresh)
	state.toast.connect(show_toast)
	state.money_popup.connect(_on_money_popup)
	_refresh()


func is_menu_open() -> bool:
	return _menu_open


func set_prompt(text: String) -> void:
	_prompt.text = text
	_prompt_panel.visible = text != "" and not _menu_open


func show_toast(text: String, good: bool = true) -> void:
	_toast.text = text
	_toast.add_theme_color_override("font_color", Color(0.65, 1.0, 0.7) if good else Color(1.0, 0.55, 0.45))
	_toast_time = 3.0


## F3 (or the pause menu) shows frames per second and frame time.
func set_fps_visible(on: bool) -> void:
	_fps.visible = on
	_fps_t = 0.0
	Settings.show_fps = on
	Settings.save()


func _input(event: InputEvent) -> void:
	if event.is_action_pressed("toggle_fps"):
		set_fps_visible(not _fps.visible)
		get_viewport().set_input_as_handled()


func _process(delta: float) -> void:
	if _fps.visible:
		_fps_t -= delta
		if _fps_t <= 0.0:
			_fps_t = 0.25
			var fps := Engine.get_frames_per_second()
			_fps.text = "%d FPS  ·  %.1f ms" % [fps, 1000.0 / maxf(fps, 1.0)]
	_toast_time -= delta
	_toast.modulate.a = clampf(_toast_time / 0.6, 0.0, 1.0)


func _refresh() -> void:
	if _s == null:
		return
	var when := "PREP"
	match _s.phase:
		BusinessState.Phase.WORKDAY:
			when = _s.clock_text()
		BusinessState.Phase.REPORT, BusinessState.Phase.BANKRUPT:
			when = "CLOSED"
	_day.text = "DAY %d   %s" % [_s.day, when]
	_rep_bar.value = _s.reputation
	_money.text = _money_str(_s.money)
	_money.add_theme_color_override("font_color", Color(0.55, 1.0, 0.6) if _s.money >= 0 else Color(1, 0.45, 0.4))
	if _s.phase == BusinessState.Phase.WORKDAY:
		_today.text = "today %s  ·  %d bags" % [_signed(int(_s.today["income"]) - int(_s.today["fees"])), _s.today["sorted"]]
	else:
		_today.text = "rent $%d  ·  wages $%d per day" % [Catalog.RENT_PER_DAY, _s.daily_wages()]
	_hint.visible = _s.phase == BusinessState.Phase.PREP and not _menu_open
	_hint.text = "Day %d is about to start.  Use the office computer to shop, or press Enter to open the belts." % _s.day


func _on_money_popup(amount: int, text: String) -> void:
	var l := _label(_root, ("%s %s" % [_signed(amount), text]).strip_edges(), 30)
	l.add_theme_color_override("font_color", Color(0.55, 1.0, 0.6) if amount >= 0 else Color(1.0, 0.45, 0.4))
	l.position = get_viewport().get_visible_rect().size * 0.5 + Vector2(30, -20)
	var t := create_tween().set_parallel(true)
	t.tween_property(l, "position:y", l.position.y - 70, 1.2)
	t.tween_property(l, "modulate:a", 0.0, 1.2).set_delay(0.4)
	t.chain().tween_callback(l.queue_free)


# ------------------------------------------------------------------ menus

func show_title(can_continue: bool) -> void:
	_open_overlay("LOST LUGGAGE")
	_text("You've taken over the night-and-day baggage contract at a small airport.\nPut each bag on the belt for its flight, earn money, upgrade, hire porters and grow the business.")
	_text("WASD move  ·  Mouse look  ·  E / Left click pick up & use  ·  F / Right click throw  ·  Shift run  ·  Esc pause  ·  F3 FPS", 18, Color(0.75, 0.75, 0.75))
	if can_continue:
		_button("Continue", func() -> void: continue_pressed.emit())
	_button("New game", func() -> void: new_game_pressed.emit())
	_button("Quit", func() -> void: quit_pressed.emit())


func show_computer() -> void:
	_open_overlay("BagCo OS  ·  Day %d" % _s.day)
	_text("Balance  %s      Reputation  %d%%" % [_money_str(_s.money), int(_s.reputation)], 22)
	_section("UPGRADES")
	for u in Catalog.UPGRADES:
		var id: String = u["id"]
		var owned := _s.has(id)
		var label := "%s  —  %s" % [u["name"], "Owned" if owned else "$%d" % u["price"]]
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 16)
		_overlay_box.add_child(row)
		var b := _button(label, func() -> void:
			_s.buy(id)
			show_computer(), row)
		b.size_flags_horizontal = Control.SIZE_FILL
		b.custom_minimum_size = Vector2(320, 38)
		b.disabled = owned or not _s.can_buy(id)
		var d := _label(row, u["desc"], 16)
		d.add_theme_color_override("font_color", Color(0.75, 0.75, 0.75))
		d.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		d.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		d.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_section("STAFF")
	_text("Porters: %d / %d     Hire fee $%d, wage $%d per day each" % [_s.porters, _s.porter_cap(), Catalog.PORTER_HIRE_FEE, Catalog.PORTER_WAGE], 18)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	_overlay_box.add_child(row)
	var hire := _button("Hire porter", func() -> void:
		_s.hire_porter()
		show_computer(), row)
	hire.disabled = not _s.can_hire()
	var fire := _button("Let one go", func() -> void:
		_s.fire_porter()
		show_computer(), row)
	fire.disabled = _s.porters == 0
	_section("")
	if _s.phase == BusinessState.Phase.PREP:
		_button("Start day %d" % _s.day, func() -> void:
			_close_overlay()
			start_day_pressed.emit())
	_button("Close", func() -> void:
		_close_overlay()
		menu_closed.emit())


func show_report(r: Dictionary, bankrupt: bool) -> void:
	_open_overlay("END OF DAY %d" % r.get("day", 0))
	var lines := [
		"Bags sorted:  %d   (by porters: %d)" % [r["sorted"], r["by_staff"]],
		"Income:  %s" % _money_str(r["income"]),
		"Bags reunited with passengers in arrivals:  %d" % int(r.get("delivered", 0)),
		"Fees (wrong belts %d, damaged %d):  -%s" % [r["wrong"], r["damaged"], _money_str(r["fees"])],
		"Bags that missed their flight:  %d" % r["unclaimed"],
		"Rent:  -%s" % _money_str(r["rent"]),
		"Wages:  -%s" % _money_str(r["wages"]),
	]
	_text("\n".join(lines), 22)
	_text("Net today:  %s        Balance:  %s" % [_signed(r["net"]), _money_str(r["money"])], 26, Color(0.55, 1.0, 0.6) if int(r["net"]) >= 0 else Color(1.0, 0.5, 0.45))
	if bankrupt:
		_text("You can't cover the bills. The airport has ended your contract.", 22, Color(1.0, 0.5, 0.45))
		_button("New game", func() -> void: new_game_pressed.emit())
		_button("Quit", func() -> void: quit_pressed.emit())
	else:
		_text("Progress saved.", 16, Color(0.7, 0.7, 0.7))
		_button("Next day", func() -> void:
			_close_overlay()
			next_day_pressed.emit())


func show_pause() -> void:
	_open_overlay("PAUSED")
	_button("Resume", func() -> void:
		_close_overlay()
		resume_pressed.emit())
	_button("Show FPS: %s  (F3)" % ("on" if _fps.visible else "off"), func() -> void:
		set_fps_visible(not _fps.visible)
		show_pause())
	_button("Frame cap: %s FPS" % Settings.cap_text(), func() -> void:
		Settings.next_cap()
		Settings.apply(get_tree())
		show_pause())
	_button("Graphics: %s" % Settings.QUALITIES[Settings.quality], func() -> void:
		Settings.next_quality()
		Settings.apply(get_tree())
		show_pause())
	_button("Quit to desktop", func() -> void: quit_pressed.emit())


func close_menu() -> void:
	_close_overlay()


func _open_overlay(title: String) -> void:
	for c in _overlay_box.get_children():
		c.queue_free()
	_menu_open = true
	_overlay.visible = true
	_crosshair.visible = false
	_prompt_panel.visible = false
	var t := _label(_overlay_box, title, 44)
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	t.add_theme_color_override("font_color", Color(0.95, 0.75, 0.3))
	_refresh()


func _close_overlay() -> void:
	_menu_open = false
	_overlay.visible = false
	_crosshair.visible = true
	_refresh()


func _section(title: String) -> void:
	var sep := HSeparator.new()
	_overlay_box.add_child(sep)
	if title != "":
		_label(_overlay_box, title, 20).add_theme_color_override("font_color", Color(0.6, 0.8, 1.0))


func _text(text: String, size: int = 20, color: Color = Color.WHITE) -> void:
	var l := _label(_overlay_box, text, size)
	l.add_theme_color_override("font_color", color)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER


func _button(text: String, cb: Callable, parent: Control = null) -> Button:
	var b := Button.new()
	b.text = text
	b.add_theme_font_size_override("font_size", 20)
	b.custom_minimum_size = Vector2(0, 40)
	b.pressed.connect(cb)
	(parent if parent else _overlay_box).add_child(b)
	if parent:
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return b


# ------------------------------------------------------------------ layout

func _build() -> void:
	_root = Control.new()
	_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_root)

	var tl := _panel(_root, Control.PRESET_TOP_LEFT, Vector2(24, 20))
	var tlv := VBoxContainer.new()
	tl.add_child(tlv)
	_day = _label(tlv, "", 30)
	var rep_row := HBoxContainer.new()
	tlv.add_child(rep_row)
	_label(rep_row, "Reputation", 18)
	_rep_bar = ProgressBar.new()
	_rep_bar.custom_minimum_size = Vector2(140, 14)
	_rep_bar.show_percentage = false
	_rep_bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var fill := StyleBoxFlat.new()
	fill.bg_color = Color(0.35, 0.8, 0.45)
	fill.set_corner_radius_all(4)
	_rep_bar.add_theme_stylebox_override("fill", fill)
	var bg := StyleBoxFlat.new()
	bg.bg_color = Color(1, 1, 1, 0.12)
	bg.set_corner_radius_all(4)
	_rep_bar.add_theme_stylebox_override("background", bg)
	rep_row.add_child(_rep_bar)

	var tr := _panel(_root, Control.PRESET_TOP_RIGHT, Vector2(-24, 20))
	var trv := VBoxContainer.new()
	tr.add_child(trv)
	_money = _label(trv, "", 38)
	_money.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_today = _label(trv, "", 17)
	_today.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT

	_crosshair = ColorRect.new()
	_crosshair.color = Color(1, 1, 1, 0.85)
	_crosshair.size = Vector2(6, 6)
	_crosshair.set_anchors_preset(Control.PRESET_CENTER)
	_crosshair.position -= Vector2(3, 3)
	_crosshair.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(_crosshair)

	_prompt_panel = _panel(_root, Control.PRESET_CENTER_BOTTOM, Vector2(0, -60))
	_prompt = _label(_prompt_panel, "", 21)
	_prompt.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_prompt_panel.visible = false

	_hint = _label(_root, "", 22)
	_hint.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	_hint.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_hint.offset_top = 130

	_toast = _label(_root, "", 24)
	_toast.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	_toast.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_toast.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_toast.offset_top = 90
	_toast.modulate.a = 0.0

	_overlay = PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.03, 0.04, 0.07, 0.94)
	sb.border_color = Color(0.95, 0.75, 0.3)
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(12)
	sb.set_content_margin_all(30)
	_overlay.add_theme_stylebox_override("panel", sb)
	_overlay.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	_overlay.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_overlay.grow_vertical = Control.GROW_DIRECTION_BOTH
	_overlay.custom_minimum_size = Vector2(900, 0)
	_overlay.visible = false
	_root.add_child(_overlay)
	_overlay_box = VBoxContainer.new()
	_overlay_box.add_theme_constant_override("separation", 10)
	_overlay.add_child(_overlay_box)


func _panel(parent: Control, preset: Control.LayoutPreset, offset: Vector2) -> PanelContainer:
	var p := PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.02, 0.03, 0.05, 0.6)
	sb.set_corner_radius_all(10)
	sb.set_content_margin_all(14)
	p.add_theme_stylebox_override("panel", sb)
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(p)
	p.set_anchors_and_offsets_preset(preset)
	match preset:
		Control.PRESET_TOP_RIGHT:
			p.grow_horizontal = Control.GROW_DIRECTION_BEGIN
		Control.PRESET_CENTER_BOTTOM:
			p.grow_horizontal = Control.GROW_DIRECTION_BOTH
			p.grow_vertical = Control.GROW_DIRECTION_BEGIN
	p.position += offset
	return p


func _label(parent: Control, text: String, size: int) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.6))
	l.add_theme_constant_override("outline_size", 4)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(l)
	return l


static func _money_str(v: int) -> String:
	var s := str(absi(v))
	var out := ""
	while s.length() > 3:
		out = "," + s.substr(s.length() - 3) + out
		s = s.substr(0, s.length() - 3)
	return ("-$" if v < 0 else "$") + s + out


static func _signed(v: int) -> String:
	return ("+" if v >= 0 else "") + _money_str(v)
