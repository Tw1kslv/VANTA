class_name TaskView
extends Control

const DIM := Color("#a6adbb")

class DesktopColumn extends PanelContainer:
	var index := 0
	var drop_handler := Callable()

	func _can_drop_data(_at: Vector2, data: Variant) -> bool:
		return typeof(data) == TYPE_DICTIONARY and (data as Dictionary).has("vanta_window")

	func _drop_data(_at: Vector2, data: Variant) -> void:
		if typeof(data) != TYPE_DICTIONARY:
			return
		var win = (data as Dictionary).get("vanta_window")
		if win == null:
			return
		drop_handler.call(win, index)

class WindowCard extends Button:
	var window_ref = null
	var preview := Callable()

	func _get_drag_data(_at: Vector2) -> Variant:
		set_drag_preview(preview.call())
		return {"vanta_window": window_ref}

var _layer = null
var _columns: HBoxContainer
var _hint: Label
var _new_desktop: Button

func setup(layer) -> void:
	_layer = layer

func _ready() -> void:
	add_to_group("focus_blocker")
	mouse_filter = Control.MOUSE_FILTER_STOP
	var dim := ColorRect.new()
	dim.color = Color(0.02, 0.022, 0.028, 0.86)
	dim.mouse_filter = Control.MOUSE_FILTER_STOP
	dim.gui_input.connect(_on_dim_input)
	add_child(dim)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var margin := MarginContainer.new()
	add_child(margin)
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	margin.add_theme_constant_override("margin_left", 48)
	margin.add_theme_constant_override("margin_right", 48)
	margin.add_theme_constant_override("margin_top", 40)
	margin.add_theme_constant_override("margin_bottom", 40)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 14)
	margin.add_child(v)
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 10)
	v.add_child(head)
	head.add_child(Ui.label("Task View", 20, Ui.TEXT))
	var sub := Ui.label("Click a desktop to switch · drag a window card onto another desktop to move it.", 11, DIM)
	sub.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	head.add_child(sub)
	var fill := Control.new()
	fill.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	fill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	head.add_child(fill)
	_new_desktop = Ui.flat_button("+ New desktop", 11)
	_new_desktop.custom_minimum_size = Vector2(0, 30)
	_new_desktop.pressed.connect(_on_new_desktop)
	head.add_child(_new_desktop)
	var close := Ui.flat_button("Close", 11)
	close.custom_minimum_size = Vector2(0, 30)
	close.pressed.connect(close_view)
	head.add_child(close)
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
	v.add_child(scroll)
	_columns = HBoxContainer.new()
	_columns.add_theme_constant_override("separation", 14)
	_columns.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(_columns)
	_hint = Ui.label("", 10, Ui.TEXT_FAINT)
	v.add_child(_hint)
	if _layer != null:
		_layer.windows_changed.connect(_on_windows_changed)
	visible = false

func show_view() -> void:
	if _layer == null:
		return
	visible = true
	_refresh()
	Ui.fade(self, true, 0.99, 0.5)

func close_view() -> void:
	if not visible:
		return
	Ui.fade(self, false, 0.99, 0.5)

func _on_windows_changed() -> void:
	if visible:
		_refresh()

func _on_dim_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		close_view()

func _on_new_desktop() -> void:
	if _layer == null:
		return
	_layer.add_desktop()
	_refresh()

func _refresh() -> void:
	if _columns == null or not is_instance_valid(_columns) or _layer == null:
		return
	for c in _columns.get_children():
		_columns.remove_child(c)
		c.queue_free()
	for i in range(_layer.desktops.size()):
		_columns.add_child(_desktop_column(i))
	_new_desktop.disabled = _layer.desktops.size() >= 6
	_hint.text = "Desktop %d of %d · click a card to switch · windows stay on the desktop you leave them · Esc closes Task View" % [int(_layer.current_desktop) + 1, int(_layer.desktops.size())]

func _desktop_column(index: int) -> Control:
	var col := DesktopColumn.new()
	col.index = index
	col.drop_handler = _move_window
	col.add_theme_stylebox_override("panel", Ui.box(Color(1, 1, 1, 0.06) if index == int(_layer.current_desktop) else Color(1, 1, 1, 0.04), 10, Color(Ui.ACCENT.r, Ui.ACCENT.g, Ui.ACCENT.b, 0.38) if index == int(_layer.current_desktop) else Color(1, 1, 1, 0.07)))
	col.custom_minimum_size = Vector2(300, 0)
	var margin := MarginContainer.new()
	margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	margin.add_theme_constant_override("margin_left", 12)
	margin.add_theme_constant_override("margin_right", 12)
	margin.add_theme_constant_override("margin_top", 10)
	margin.add_theme_constant_override("margin_bottom", 10)
	col.add_child(margin)
	var v := VBoxContainer.new()
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_theme_constant_override("separation", 6)
	margin.add_child(v)
	var head := HBoxContainer.new()
	head.mouse_filter = Control.MOUSE_FILTER_IGNORE
	head.add_theme_constant_override("separation", 6)
	v.add_child(head)
	var name_label := Ui.label(String(_layer.desktops[index]), 12, Ui.TEXT)
	name_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	name_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	head.add_child(name_label)
	if _layer.desktops.size() > 1:
		var drop := Ui.flat_button("", 10)
		drop.tooltip_text = "Close " + String(_layer.desktops[index])
		drop.custom_minimum_size = Vector2(22, 22)
		drop.add_child(Ui.icon("close", 11, Ui.TEXT_DIM))
		drop.pressed.connect(_close_desktop.bind(index))
		head.add_child(drop)
	if index == int(_layer.current_desktop):
		head.add_child(Ui.pill("current", Ui.ACCENT))
	var list := VBoxContainer.new()
	list.mouse_filter = Control.MOUSE_FILTER_IGNORE
	list.add_theme_constant_override("separation", 4)
	v.add_child(list)
	var shown := 0
	for w in _layer.get_windows_on(index):
		if not is_instance_valid(w):
			continue
		list.add_child(_window_row(w))
		shown += 1
	if shown == 0:
		list.add_child(Ui.label("No windows", 10, Ui.TEXT_FAINT))
	var fill := Control.new()
	fill.size_flags_vertical = Control.SIZE_EXPAND_FILL
	fill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_child(fill)
	# The whole card switches desktop: the card itself is the click target, so
	# there is no tiny "Show desktop" link to hunt for.
	col.add_child(_desk_backdrop(index))
	col.move_child(col.get_child(col.get_child_count() - 1), 0)
	return col

func _desk_backdrop(index: int) -> Button:
	var b := Button.new()
	b.flat = false
	b.focus_mode = Control.FOCUS_ALL
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	b.tooltip_text = "Switch to " + String(_layer.desktops[index])
	b.add_theme_stylebox_override("normal", Ui.box(Color(0, 0, 0, 0), 10))
	b.add_theme_stylebox_override("hover", Ui.box(Color(1, 1, 1, 0.04), 10))
	b.add_theme_stylebox_override("pressed", Ui.box(Color(1, 1, 1, 0.07), 10))
	b.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	b.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	Ui.focus_ring(b, 10)
	b.pressed.connect(_show_desktop.bind(index))
	return b

func _window_row(w) -> Control:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 4)
	var card := _window_card(w)
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(card)
	var close := Ui.flat_button("", 10)
	close.tooltip_text = "Close " + String(w.app_name)
	close.custom_minimum_size = Vector2(28, 62)
	close.add_child(Ui.icon("close", 12, Ui.TEXT_DIM))
	close.pressed.connect(_close_window.bind(w))
	row.add_child(close)
	return row

func _close_window(w) -> void:
	if _layer == null or not is_instance_valid(w):
		return
	_layer.close(w)

func _window_card(w) -> Control:
	var b := WindowCard.new()
	b.window_ref = w
	b.preview = _preview_for.bind(w)
	b.flat = false
	b.focus_mode = Control.FOCUS_ALL
	b.custom_minimum_size = Vector2(0, 62)
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.mouse_filter = Control.MOUSE_FILTER_PASS
	b.add_theme_stylebox_override("normal", Ui.box(Color(0.09, 0.097, 0.117), 8, Color(1, 1, 1, 0.08)))
	b.add_theme_stylebox_override("hover", Ui.box(Color(0.12, 0.129, 0.152), 8, Color(1, 1, 1, 0.18)))
	b.add_theme_stylebox_override("pressed", Ui.box(Color(0.15, 0.16, 0.185), 8, Ui.ACCENT))
	b.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	b.pressed.connect(_focus.bind(w))
	var m := MarginContainer.new()
	m.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(m)
	m.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	m.add_theme_constant_override("margin_left", 9)
	m.add_theme_constant_override("margin_right", 9)
	m.add_theme_constant_override("margin_top", 6)
	m.add_theme_constant_override("margin_bottom", 6)
	var row := HBoxContainer.new()
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_theme_constant_override("separation", 8)
	m.add_child(row)
	var app := {}
	for a in OSState.apps:
		if String(a["id"]) == String(w.app_id):
			app = a
			break
	var ic := UiIcon.new(String(app.get("icon", "folder")), 20, app.get("tint", Ui.TEXT_DIM))
	ic.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ic.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(ic)
	var col := VBoxContainer.new()
	col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_theme_constant_override("separation", 0)
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	col.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(col)
	var title := Ui.label(String(w.app_name), 11, Ui.TEXT_DIM if w.minimized else Ui.TEXT)
	title.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_child(title)
	var state := "Minimised" if w.minimized else ("Snapped" if w.is_snapped() else "Open")
	var meta := Ui.label(state + " · PID " + str(int(w.pid)), 9, Ui.TEXT_FAINT)
	meta.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_child(meta)
	return b

func _preview_for(w) -> Control:
	var app := {}
	for a in OSState.apps:
		if String(a["id"]) == String(w.app_id):
			app = a
			break
	return DragPayload.preview(String(w.app_name), String(app.get("icon", "folder")), app.get("tint", Ui.TEXT_DIM))

func _focus(w) -> void:
	if _layer == null or not is_instance_valid(w):
		return
	_layer.restore(w)
	close_view()

func _move_window(win, index: int) -> void:
	if _layer == null:
		return
	_layer.move_window_to_desktop(win, index)

func _show_desktop(index: int) -> void:
	if _layer == null:
		return
	_layer.switch_desktop(index)
	close_view()

func _close_desktop(index: int) -> void:
	if _layer == null:
		return
	if _layer.remove_desktop(index):
		_refresh()
