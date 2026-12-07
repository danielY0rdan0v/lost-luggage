class_name Hud
extends CanvasLayer
## On-screen clock, quota, strikes, pop-up messages, and the briefing / end
## screens. It only reads GameState; it never changes it.

var _game: GameState
var _clock: Label
var _quota: Label
var _strikes: Label
var _toast: Label
var _toast_time := 0.0
var _overlay: PanelContainer
var _overlay_title: Label
var _overlay_body: Label
var _night_bar: ProgressBar


func bind(game: GameState) -> void:
	_game = game
	_build()
	game.changed.connect(_refresh)
	game.event_message.connect(show_toast)
	game.phase_changed.connect(_on_phase)
	_refresh()
	_on_phase(game.phase)


func show_toast(text: String, good: bool = true) -> void:
	_toast.text = text
	_toast.add_theme_color_override("font_color", Color(0.6, 1.0, 0.6) if good else Color(1.0, 0.45, 0.4))
	_toast.modulate.a = 1.0
	_toast_time = 2.5


func _process(delta: float) -> void:
	if _toast_time > 0.0:
		_toast_time -= delta
		_toast.modulate.a = clampf(_toast_time / 0.6, 0.0, 1.0)


func _refresh() -> void:
	_clock.text = _game.clock_text()
	_night_bar.value = _game.progress() * 100.0
	_quota.text = "Sorted  %d / %d" % [_game.sorted_count, _game.quota]
	_quota.add_theme_color_override("font_color", Color(0.6, 1.0, 0.6) if _game.sorted_count >= _game.quota else Color.WHITE)
	_strikes.text = "Strikes  %d / %d" % [_game.strikes, _game.max_strikes]
	_strikes.add_theme_color_override("font_color", Color(1.0, 0.45, 0.4) if _game.strikes > 0 else Color.WHITE)


func _on_phase(phase: GameState.Phase) -> void:
	match phase:
		GameState.Phase.BRIEFING:
			_overlay_title.text = "LOST LUGGAGE"
			_overlay_body.text = (
				"Night shift, Baggage Hall B.\n\n"
				+ "Grab bags off the belt and toss them into the cart that matches their tag.\n"
				+ "Sort %d bags before 6:00 AM.\n\n" % _game.quota
				+ "Wrong cart? The bag bites back.\n"
				+ "Bags that fall into UNCLAIMED count as a strike. %d strikes and you're fired.\n\n" % _game.max_strikes
				+ "WASD move  ·  E / Left click grab & drop  ·  F / Right click throw  ·  Space jump\n\n"
				+ "Press Enter to clock in"
			)
			_overlay.visible = true
		GameState.Phase.SHIFT:
			_overlay.visible = false
		GameState.Phase.WON:
			_overlay_title.text = "MORNING! YOU MADE IT"
			_overlay_body.text = "%s\nStrikes: %d\n\nPress Enter to work another night   ·   Esc to quit" % [_game.end_reason, _game.strikes]
			_overlay.visible = true
		GameState.Phase.LOST:
			_overlay_title.text = "SHIFT OVER"
			_overlay_body.text = "%s\n\nPress Enter to try again   ·   Esc to quit" % _game.end_reason
			_overlay.visible = true


func _build() -> void:
	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root)

	_clock = _label(root, 44)
	_clock.position = Vector2(28, 16)
	_night_bar = ProgressBar.new()
	_night_bar.show_percentage = false
	_night_bar.position = Vector2(30, 80)
	_night_bar.size = Vector2(220, 10)
	_night_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(_night_bar)

	_quota = _label(root, 36)
	_quota.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	_quota.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_quota.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_quota.position.y = 20

	_strikes = _label(root, 32)
	_strikes.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	_strikes.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_strikes.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	_strikes.offset_right = -28
	_strikes.offset_top = 22

	_toast = _label(root, 30)
	_toast.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	_toast.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_toast.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_toast.position.y = 110
	_toast.modulate.a = 0.0

	var hint := _label(root, 20)
	hint.text = "WASD move  ·  E / LMB grab  ·  F / RMB throw  ·  Space jump  ·  Esc quit"
	hint.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hint.grow_horizontal = Control.GROW_DIRECTION_BOTH
	hint.grow_vertical = Control.GROW_DIRECTION_BEGIN
	hint.offset_bottom = -14
	hint.modulate.a = 0.75

	_overlay = PanelContainer.new()
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.04, 0.05, 0.1, 0.88)
	style.border_color = Color(0.95, 0.75, 0.3)
	style.set_border_width_all(3)
	style.set_corner_radius_all(14)
	style.set_content_margin_all(36)
	_overlay.add_theme_stylebox_override("panel", style)
	_overlay.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	_overlay.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_overlay.grow_vertical = Control.GROW_DIRECTION_BOTH
	_overlay.custom_minimum_size = Vector2(1060, 0)
	root.add_child(_overlay)
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 18)
	_overlay.add_child(vb)
	_overlay_title = _label(vb, 56)
	_overlay_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_overlay_title.add_theme_color_override("font_color", Color(0.95, 0.75, 0.3))
	_overlay_body = _label(vb, 24)
	_overlay_body.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_overlay_body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART


func _label(parent: Control, font_size: int) -> Label:
	var l := Label.new()
	l.add_theme_font_size_override("font_size", font_size)
	l.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.85))
	l.add_theme_constant_override("outline_size", 8)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(l)
	return l
