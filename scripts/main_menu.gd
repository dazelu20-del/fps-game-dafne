# Host / Join / Solo — three buttons and an IP box, on a dark themed screen.
extends Control

const NAVY := Color("0f1d33")
const NAVY_CARD := Color("1b2e4d")
const ORANGE := Color("f97316")
const SKY := Color("38bdf8")

var _status: Label

func _ready() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	set_anchors_preset(Control.PRESET_FULL_RECT)
	_build_backdrop()
	Net.status_message.connect(_show_status)

	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(center)

	var panel := VBoxContainer.new()
	panel.custom_minimum_size = Vector2(360, 0)
	panel.add_theme_constant_override("separation", 12)
	center.add_child(panel)

	var title := Label.new()
	title.text = "LAST CIRCLE"
	title.add_theme_font_size_override("font_size", 58)
	title.add_theme_color_override("font_color", Color.WHITE)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	panel.add_child(title)

	var subtitle := Label.new()
	subtitle.text = "a battle-royale slice · task-23"
	subtitle.add_theme_color_override("font_color", SKY)
	subtitle.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	panel.add_child(subtitle)

	panel.add_child(_spacer(18))
	panel.add_child(_button("Solo vs 5 bots", _start_solo, true))
	panel.add_child(_button("Host match (3 bots)",
		func(): Net.host_match(3)))

	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	var ip := LineEdit.new()
	ip.text = "127.0.0.1"
	ip.placeholder_text = "host IP"
	ip.custom_minimum_size = Vector2(0, 46)
	ip.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ip.add_theme_font_size_override("font_size", 18)
	_style_box(ip, "normal", NAVY_CARD.darkened(0.25), SKY.darkened(0.35))
	_style_box(ip, "focus", NAVY_CARD.darkened(0.25), SKY)
	row.add_child(ip)
	var join := _button("Join", func(): Net.join_match(ip.text))
	join.custom_minimum_size = Vector2(110, 46)
	row.add_child(join)
	panel.add_child(row)

	panel.add_child(_spacer(6))
	panel.add_child(_button("Quit", func(): get_tree().quit()))

	_status = Label.new()
	_status.text = ""
	_status.add_theme_font_size_override("font_size", 15)
	_status.add_theme_color_override("font_color", Color(1, 0.55, 0.45))
	_status.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_status.anchor_top = 1.0
	_status.anchor_bottom = 1.0
	_status.anchor_right = 1.0
	_status.offset_top = -78
	_status.offset_bottom = -52
	add_child(_status)

	var controls := Label.new()
	controls.text = "WASD move · mouse aim · LMB shoot · R reload · V camera · Shift sprint · Space jump"
	controls.add_theme_font_size_override("font_size", 14)
	controls.add_theme_color_override("font_color", Color(1, 1, 1, 0.45))
	controls.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	controls.anchor_top = 1.0
	controls.anchor_bottom = 1.0
	controls.anchor_right = 1.0
	controls.offset_top = -44
	controls.offset_bottom = -18
	add_child(controls)

	# headless CI hooks: boot straight into a match without clicking
	var args := OS.get_cmdline_user_args()
	if "--click-test" in args:
		# Simulate clicking the "Solo vs 5 bots" button after menu loads.
		await get_tree().create_timer(1.0).timeout
		print("DIAG: simulating button click")
		_start_solo()
	if "--inspect-ui" in args:
		await get_tree().create_timer(1.0).timeout
		_inspect_ui()
		get_tree().quit(0)
	if "--menu-smoke" in args:
		print("MENU OK")
		get_tree().quit(0)
	elif "--solo-smoke" in args:
		print("SOLO CLICK: calling _start_solo()")
		_start_solo()
	elif "--mp-host" in args:
		Net.host_match(1)
	elif "--mp-join" in args:
		Net.join_match("127.0.0.1")
	for arg in args:
		if arg.begins_with("--menu-shot="):
			await get_tree().create_timer(0.5).timeout
			get_viewport().get_texture().get_image().save_png(
				arg.trim_prefix("--menu-shot="))
			print("MENU SCREENSHOT saved")
			get_tree().quit(0)

func _build_backdrop() -> void:
	var background := ColorRect.new()
	background.color = NAVY
	background.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(background)
	# the "zone": a faint orange circle closing in on the title screen
	var rng := RandomNumberGenerator.new()
	rng.seed = 23
	for index in 3:
		var ring := _ring(220.0 + index * 130.0, Color(ORANGE, 0.10 - index * 0.03))
		add_child(ring)

func _ring(radius: float, color: Color) -> Control:
	var ring := Control.new()
	ring.set_anchors_preset(Control.PRESET_CENTER)
	ring.draw.connect(func(): ring.draw_arc(
		Vector2.ZERO, radius, 0.0, TAU, 96, color, 3.0, true))
	return ring

func _spacer(height: float) -> Control:
	var spacer := Control.new()
	spacer.custom_minimum_size = Vector2(0, height)
	return spacer

func _style_box(control: Control, state: String, fill: Color,
		border := Color.TRANSPARENT) -> void:
	var style := StyleBoxFlat.new()
	style.bg_color = fill
	style.set_corner_radius_all(8)
	style.set_content_margin_all(10)
	if border.a > 0:
		style.set_border_width_all(1)
		style.border_color = border
	control.add_theme_stylebox_override(state, style)

func _start_solo() -> void:
	print("DIAG: _start_solo clicked, calling Net.solo_match(5)")
	Net.solo_match(5)
	print("DIAG: Net.solo_match returned, current scene=", get_tree().current_scene.name)
	print("DIAG: peer=", multiplayer.multiplayer_peer, " solo_mode=", Net.solo_mode, " bots=", Net.bot_count)

func _inspect_ui() -> void:
	# Walk the tree, report every Control's rect, mouse_filter, and z order.
	print("=== UI INSPECT ===")
	var vp_size := get_viewport().get_visible_rect().size
	print("viewport size: ", vp_size)
	var idx := 0
	for child in get_children():
		print("[%d] %s (z=%d mf=%d rect=%s)" % [idx, child.name,
			child.get_index(), _mf(child), _rect_str(child)])
		idx += 1
		if child is Container:
			_dump_container(child, "  ")

func _dump_container(container: Container, prefix: String) -> void:
	for child in container.get_children():
		print("%s%s (mf=%d rect=%s visible=%s)" % [prefix, child.name,
			_mf(child), _rect_str(child), child.visible])
		if child is Container:
			_dump_container(child, prefix + "  ")

func _mf(c: Control) -> int:
	return c.mouse_filter

func _rect_str(c: Control) -> String:
	var r := c.get_global_rect()
	return "(%.0f,%.0f %.0fx%.0f)" % [r.position.x, r.position.y, r.size.x, r.size.y]

func _show_status(text: String, is_error: bool) -> void:
	if _status:
		_status.text = text
		_status.add_theme_color_override("font_color",
			Color(1, 0.55, 0.45) if is_error else SKY)

func _button(text: String, on_press: Callable, accent := false) -> Button:
	var button := Button.new()
	button.text = text
	button.custom_minimum_size = Vector2(0, 46)
	button.add_theme_font_size_override("font_size", 18)
	button.add_theme_color_override("font_color", Color.WHITE)
	button.add_theme_color_override("font_hover_color", Color.WHITE)
	button.add_theme_color_override("font_pressed_color", Color.WHITE)
	var base := ORANGE if accent else NAVY_CARD
	_style_box(button, "normal", base)
	_style_box(button, "hover", base.lightened(0.12))
	_style_box(button, "pressed", base.darkened(0.18))
	button.pressed.connect(on_press)
	return button
