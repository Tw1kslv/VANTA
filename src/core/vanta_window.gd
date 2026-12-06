class_name VantaWindow
extends Control

signal closed(window)
signal focus_requested(window)
signal minimize_requested(window)

const BAR_H := 40.0

var layer = null
var app_id := ""
var app_name := "Window"
var maximized := false
var snap := ""
var desktop := 0
var minimized := false
var pid := 0
var content: Control = null
var open_args: Dictionary = {}

var _frame: Panel
var _grip: Control = null
var _icon: Control = null
var _title: Label = null
var _active := false
var _restore_pos := Vector2.ZERO
var _restore_size := Vector2.ZERO
var _edges: Control = null
var _anim: Tween = null

func configure(app: Dictionary, body: Control) -> void:
	app_id = String(app["id"])
	app_name = String(app["name"])
	mouse_filter = Control.MOUSE_FILTER_STOP
	var floor_size: Vector2i = app.get("min", Vector2i(540, 340))
	custom_minimum_size = Vector2(floor_size.x, floor_size.y)
	clip_contents = true
	_frame = Panel.new()
	_frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_frame)
	_frame.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var bar := Control.new()
	bar.mouse_filter = Control.MOUSE_FILTER_STOP
	bar.anchor_right = 1.0
	bar.offset_bottom = BAR_H
	bar.gui_input.connect(_on_bar_input)
	_frame.add_child(bar)
	var margin := MarginContainer.new()
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	margin.add_theme_constant_override("margin_left", 12)
	margin.add_theme_constant_override("margin_right", 6)
	margin.add_theme_constant_override("margin_top", 4)
	margin.add_theme_constant_override("margin_bottom", 4)
	margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bar.add_child(margin)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	margin.add_child(row)
	var ic := UiIcon.new(String(app["icon"]), 15, app["tint"])
	ic.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_icon = ic
	row.add_child(ic)
	var title := Ui.strong(app_name, 13, Ui.TEXT_DIM)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	title.mouse_filter = Control.MOUSE_FILTER_IGNORE
	title.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_title = title
	row.add_child(title)
	var caps := HBoxContainer.new()
	caps.add_theme_constant_override("separation", 2)
	caps.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(caps)
	caps.add_child(_cap("min"))
	caps.add_child(_cap("max"))
	caps.add_child(_cap("close"))
	var host := Control.new()
	host.anchor_right = 1.0
	host.anchor_bottom = 1.0
	host.offset_top = BAR_H
	host.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_frame.add_child(host)
	if body != null:
		content = body
		host.add_child(body)
		body.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	# Resize handles on all four edges and corners, not just the corner grip.
	_edges = Control.new()
	_edges.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_frame.add_child(_edges)
	_edges.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_build_edges()
	var grip := Control.new()
	_grip = grip
	grip.anchor_left = 1.0
	grip.anchor_top = 1.0
	grip.offset_left = -20
	grip.offset_top = -20
	grip.mouse_default_cursor_shape = Control.CURSOR_FDIAGSIZE
	grip.gui_input.connect(_on_grip_input)
	_frame.add_child(grip)
	var gic := UiIcon.new("grip", 12, Color(1, 1, 1, 0.35))
	gic.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	grip.add_child(gic)
	set_active(true)

func _cap(kind: String) -> Button:
	var b := Button.new()
	b.flat = false
	b.focus_mode = Control.FOCUS_ALL
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	b.custom_minimum_size = Vector2(38, 28)
	b.add_theme_stylebox_override("normal", StyleBoxEmpty.new())
	b.add_theme_stylebox_override("hover", Ui.box(Color(1, 1, 1, 0.12), 6))
	b.add_theme_stylebox_override("pressed", Ui.box(Color(1, 1, 1, 0.2), 6))
	Ui.focus_ring(b, 6)
	var ic := UiIcon.new(kind, 12, Ui.TEXT_DIM)
	ic.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	b.add_child(ic)
	b.pressed.connect(_on_cap.bind(kind))
	if kind == "max":
		_max_cap = b
		b.mouse_entered.connect(_on_max_hover.bind(true))
		b.mouse_exited.connect(_on_max_hover.bind(false))
	return b

func _on_max_hover(on: bool) -> void:
	if layer == null or not is_instance_valid(layer) or _max_cap == null:
		return
	layer.snap_hover(self, _max_cap, on)

var _max_cap: Button = null

func _build_edges() -> void:
	if _edges == null:
		return
	_edge("l", 0.0, 0.0, 0.0, 1.0, 0.0, 0.0, 6.0, 0.0, Control.CURSOR_HSIZE)
	_edge("r", 1.0, 0.0, 1.0, 1.0, -6.0, 0.0, 0.0, 0.0, Control.CURSOR_HSIZE)
	_edge("t", 0.0, 0.0, 1.0, 0.0, 0.0, 0.0, 0.0, 4.0, Control.CURSOR_VSIZE)
	_edge("b", 0.0, 1.0, 1.0, 1.0, 0.0, -6.0, 0.0, 0.0, Control.CURSOR_VSIZE)
	_edge("tl", 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 15.0, 15.0, Control.CURSOR_FDIAGSIZE)
	_edge("tr", 1.0, 0.0, 1.0, 0.0, -15.0, 0.0, 0.0, 15.0, Control.CURSOR_FDIAGSIZE)
	_edge("bl", 0.0, 1.0, 0.0, 1.0, 0.0, -15.0, 15.0, 0.0, Control.CURSOR_FDIAGSIZE)

func _edge(mode: String, al: float, at: float, ar: float, ab: float, ol: float, ot: float, orr: float, ob: float, cursor: int) -> void:
	var h := Control.new()
	h.anchor_left = al
	h.anchor_top = at
	h.anchor_right = ar
	h.anchor_bottom = ab
	h.offset_left = ol
	h.offset_top = ot
	h.offset_right = orr
	h.offset_bottom = ob
	h.mouse_default_cursor_shape = cursor
	h.mouse_filter = Control.MOUSE_FILTER_STOP
	h.gui_input.connect(_on_edge_input.bind(mode))
	_edges.add_child(h)

func _on_edge_input(event: InputEvent, mode: String) -> void:
	if not (event is InputEventMouseButton):
		return
	var mb := event as InputEventMouseButton
	if mb.button_index != MOUSE_BUTTON_LEFT or not mb.pressed:
		return
	focus_requested.emit(self)
	if layer != null:
		layer.start_edge_resize(self, mode)


func _on_cap(kind: String) -> void:
	match kind:
		"min":
			minimize_requested.emit(self)
		"max":
			toggle_maximize()
		"close":
			closed.emit(self)

func _on_bar_input(event: InputEvent) -> void:
	if not (event is InputEventMouseButton):
		return
	var mb := event as InputEventMouseButton
	# A right click on the title bar opens the window's system menu.
	if mb.button_index == MOUSE_BUTTON_RIGHT and mb.pressed:
		focus_requested.emit(self)
		if layer != null:
			layer.open_system_menu(self, get_global_mouse_position())
		return
	if mb.button_index != MOUSE_BUTTON_LEFT or not mb.pressed:
		return
	focus_requested.emit(self)
	if mb.double_click:
		toggle_maximize()
	elif layer != null:
		layer.start_drag(self, get_global_mouse_position() - position)

func _on_grip_input(event: InputEvent) -> void:
	if not (event is InputEventMouseButton):
		return
	var mb := event as InputEventMouseButton
	if mb.button_index == MOUSE_BUTTON_LEFT and mb.pressed and layer != null:
		focus_requested.emit(self)
		layer.start_edge_resize(self, "br")

func _stop_anim() -> void:
	if _anim != null and _anim.is_valid():
		_anim.kill()
	_anim = null

# Cancel any running transition and land the window at full opacity.
func settle() -> void:
	_stop_anim()
	modulate.a = 1.0
	scale = Vector2.ONE

func animate_open() -> void:
	_stop_anim()
	modulate.a = 0.0
	scale = Vector2(0.97, 0.97)
	pivot_offset = size * 0.5
	_anim = create_tween()
	_anim.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	_anim.tween_property(self, "modulate:a", 1.0, 0.12)
	_anim.parallel().tween_property(self, "scale", Vector2.ONE, 0.16)

func animate_close() -> void:
	_stop_anim()
	pivot_offset = size * 0.5
	_anim = create_tween()
	_anim.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)
	_anim.tween_property(self, "modulate:a", 0.0, 0.1)
	_anim.parallel().tween_property(self, "scale", Vector2(0.97, 0.97), 0.1)
	_anim.tween_callback(queue_free)

func animate_minimize() -> void:
	_stop_anim()
	pivot_offset = size * 0.5
	_anim = create_tween()
	_anim.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)
	_anim.tween_property(self, "modulate:a", 0.0, 0.1)
	_anim.parallel().tween_property(self, "scale", Vector2(0.94, 0.94), 0.1)
	_anim.tween_callback(_hide_after_minimize)

func _hide_after_minimize() -> void:
	if minimized:
		visible = false

func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed:
		focus_requested.emit(self)

func _apply_frame() -> void:
	if _frame == null:
		return
	var bg := Color("#0c1119") if _active else Color("#0e1218")
	var edge := Color("#5b6f99") if _active else Color("#353c4c")
	# A maximized window fills the screen, so its frame is square: the rounded
	# corner would leave a dead notch where the close button sits.
	if maximized:
		_frame.add_theme_stylebox_override("panel", Ui.box(bg, 0, edge, 0, 0))
	else:
		var sb := Ui.box(bg, 10, edge, 1, 0)
		# A soft drop shadow lifts the window off the wallpaper, and the active
		# window carries a deeper one so focus reads at a glance.
		sb.shadow_color = Color(0, 0, 0, 0.62 if _active else 0.42)
		sb.shadow_size = 32 if _active else 16
		sb.shadow_offset = Vector2(0, 16 if _active else 8)
		_frame.add_theme_stylebox_override("panel", sb)
	# Focused title text is bright; an unfocused window recedes.
	if _title != null:
		_title.add_theme_color_override("font_color", Ui.TEXT if _active else Ui.TEXT_FAINT)
	if _icon != null:
		_icon.modulate = Color(1, 1, 1, 1.0 if _active else 0.6)
	if _grip != null:
		_grip.visible = not maximized
	if _edges != null:
		_edges.visible = not maximized

func toggle_maximize() -> void:
	if layer == null:
		return
	if snap != "":
		unsnap()
	else:
		snap_to("max")

func is_snapped() -> bool:
	return snap != ""

func snap_rect(mode: String) -> Rect2:
	var r := Rect2(Vector2.ZERO, size)
	if layer != null:
		r = layer.available_rect()
	var half := r.size * 0.5
	match mode:
		"max":
			return r
		"left":
			return Rect2(r.position, Vector2(half.x, r.size.y))
		"right":
			return Rect2(r.position + Vector2(half.x, 0.0), Vector2(half.x, r.size.y))
		"tl":
			return Rect2(r.position, half)
		"tr":
			return Rect2(r.position + Vector2(half.x, 0.0), half)
		"bl":
			return Rect2(r.position + Vector2(0.0, half.y), half)
		"br":
			return Rect2(r.position + half, half)
	return Rect2(position, size)

func snap_to(mode: String) -> void:
	if layer == null or mode == "":
		return
	if snap == "":
		_restore_pos = position
		_restore_size = size
	var r := snap_rect(mode)
	position = r.position
	size = r.size
	snap = mode
	maximized = mode == "max"
	_apply_frame()

func unsnap() -> void:
	if snap == "":
		return
	position = _restore_pos
	size = _restore_size
	snap = ""
	maximized = false
	_apply_frame()

func resize_to(new_size: Vector2) -> void:
	var limit := Vector2(2000, 1400)
	if layer != null:
		limit = layer.available_rect().size
	size = new_size.clamp(custom_minimum_size, limit)

# Resize from any edge or corner: the edge being dragged stays where it is, so
# the opposite edge moves and the position shifts for left/top drags.
func resize_from(base_pos: Vector2, base_size: Vector2, delta: Vector2, mode: String) -> void:
	var limit := Vector2(2000, 1400)
	if layer != null:
		limit = layer.available_rect().size
	var new_size := base_size
	var new_pos := base_pos
	var minimum := custom_minimum_size
	if mode.contains("r"):
		new_size.x = clampf(base_size.x + delta.x, minimum.x, limit.x)
	elif mode.contains("l"):
		new_size.x = clampf(base_size.x - delta.x, minimum.x, limit.x)
		new_pos.x = base_pos.x + (base_size.x - new_size.x)
	if mode.contains("b"):
		new_size.y = clampf(base_size.y + delta.y, minimum.y, limit.y)
	elif mode.contains("t"):
		new_size.y = clampf(base_size.y - delta.y, minimum.y, limit.y)
		new_pos.y = base_pos.y + (base_size.y - new_size.y)
	position = new_pos
	size = new_size
	_apply_frame()

func set_active(on: bool) -> void:
	_active = on
	_apply_frame()
