class_name ShellMenu
extends Control

# A themed flyout that is part of the scene, not a native PopupMenu: it renders
# above every shell surface, never gets clipped by its anchor, and keeps its own
# hover/focus styling. One instance lives per host control and is reused, so the
# power flyout, context menus, window system menus and the overflow list all
# share the same look.
signal picked(id: String)

var _panel: PanelContainer = null
var _rows_box: VBoxContainer = null
var _rows: Array = []
var _actions: Array = []

static func close_all(tree: SceneTree) -> void:
	if tree == null:
		return
	for raw in tree.get_nodes_in_group("shell_menu"):
		if raw is ShellMenu and is_instance_valid(raw):
			(raw as ShellMenu).close()

# anchor: "below-left" (default), "above-right" (power flyout), "below-right".
static func open_in(host: Control, at: Vector2, items: Array, width: int = 230, origin: String = "below-left") -> ShellMenu:
	if host == null or not host.is_inside_tree():
		return null
	close_all(host.get_tree())
	var menu: ShellMenu = null
	if host.has_meta("shell_menu"):
		var known = host.get_meta("shell_menu")
		if is_instance_valid(known) and known is ShellMenu:
			menu = known
	if menu == null:
		menu = ShellMenu.new()
		host.add_child(menu)
		menu.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		menu.z_index = 520
		menu._build_shell()
		host.set_meta("shell_menu", menu)
	menu.show_items(items, at, width, origin)
	return menu

static func open_for(host: Control, anchor: Control, items: Array, width: int = 214, origin: String = "below-left") -> ShellMenu:
	if anchor == null or not is_instance_valid(anchor) or host == null:
		return null
	var local := anchor.get_global_rect().position - host.get_global_rect().position
	var at := local
	if origin.begins_with("above"):
		at = local + Vector2(anchor.size.x, -10.0)
	else:
		at = local + Vector2(0.0, anchor.size.y + 8.0)
	return open_in(host, at, items, width, origin)

func _build_shell() -> void:
	add_to_group("shell_menu")
	mouse_filter = Control.MOUSE_FILTER_STOP
	var shade := ColorRect.new()
	shade.name = "Shade"
	shade.color = Color(0, 0, 0, 0.001)
	shade.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(shade)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	shade.gui_input.connect(_on_shade_input)
	_panel = PanelContainer.new()
	_panel.name = "Panel"
	_panel.add_theme_stylebox_override("panel", Ui.floating(Color(0.078, 0.084, 0.103, 0.985), 10, Color(1, 1, 1, 0.13), 34))
	_panel.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(_panel)
	var margin := MarginContainer.new()
	margin.add_theme_constant_override("margin_left", 6)
	margin.add_theme_constant_override("margin_right", 6)
	margin.add_theme_constant_override("margin_top", 6)
	margin.add_theme_constant_override("margin_bottom", 6)
	margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_panel.add_child(margin)
	_rows_box = VBoxContainer.new()
	_rows_box.add_theme_constant_override("separation", 1)
	_rows_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	margin.add_child(_rows_box)
	visible = false

func show_items(items: Array, at: Vector2, width: int, origin: String) -> void:
	if _rows_box == null:
		return
	for c in _rows_box.get_children():
		_rows_box.remove_child(c)
		c.queue_free()
	_rows = []
	_actions = []
	for raw in items:
		if typeof(raw) != TYPE_DICTIONARY:
			continue
		var item: Dictionary = raw
		if bool(item.get("separator", false)):
			var rule := ColorRect.new()
			rule.color = Color(1, 1, 1, 0.09)
			rule.custom_minimum_size = Vector2(0, 1)
			rule.mouse_filter = Control.MOUSE_FILTER_IGNORE
			_rows_box.add_child(rule)
			var gap := Control.new()
			gap.custom_minimum_size = Vector2(0, 4)
			gap.mouse_filter = Control.MOUSE_FILTER_IGNORE
			_rows_box.add_child(gap)
			continue
		_rows_box.add_child(_row(item, width))
		if item.get("action") is Callable:
			_actions.append({"id": String(item.get("id", "")), "action": item["action"]})
	visible = true
	_panel.reset_size()
	var need := _panel.get_combined_minimum_size()
	var pos := at
	if origin.begins_with("above"):
		pos.y -= need.y
	elif origin.ends_with("right"):
		pos.x -= need.x
	pos.x = clampf(pos.x, 4.0, maxf(size.x - need.x - 4.0, 4.0))
	pos.y = clampf(pos.y, 4.0, maxf(size.y - need.y - 4.0, 4.0))
	_panel.position = pos
	_panel.size = need
	Ui.fade(self, true, 0.98, -1.0)

func _row(item: Dictionary, width: int) -> Button:
	var b := Button.new()
	b.flat = false
	b.focus_mode = Control.FOCUS_ALL
	b.custom_minimum_size = Vector2(width - 12, 30)
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	b.disabled = bool(item.get("disabled", false))
	var text := String(item.get("label", ""))
	b.set_meta("label", text)
	b.tooltip_text = text
	var tint: Color = item.get("tint", Ui.TEXT)
	b.add_theme_stylebox_override("normal", Ui.box(Color(0, 0, 0, 0), 6))
	b.add_theme_stylebox_override("hover", Ui.box(Color(1, 1, 1, 0.09), 6))
	b.add_theme_stylebox_override("pressed", Ui.box(Color(1, 1, 1, 0.15), 6))
	b.add_theme_stylebox_override("disabled", Ui.box(Color(0, 0, 0, 0), 6))
	b.add_theme_font_size_override("font_size", 12)
	b.add_theme_color_override("font_color", tint)
	b.add_theme_color_override("font_hover_color", Ui.TEXT)
	b.add_theme_color_override("font_disabled_color", Ui.TEXT_FAINT)
	var row := HBoxContainer.new()
	b.add_child(row)
	row.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	row.offset_left = 9
	row.offset_right = -9
	row.add_theme_constant_override("separation", 9)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var icon := String(item.get("icon", ""))
	if icon != "":
		var ic := UiIcon.new(icon, 15, Color(tint.r, tint.g, tint.b, 0.9))
		ic.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		row.add_child(ic)
	var label := Ui.label(text, 12, tint)
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	label.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(label)
	var hint := String(item.get("hint", ""))
	if hint != "":
		row.add_child(Ui.label(hint, 10, Ui.TEXT_FAINT))
	elif bool(item.get("checked", false)):
		var mark := UiIcon.new("check", 12, Ui.ACCENT)
		mark.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		row.add_child(mark)
	b.pressed.connect(_pick.bind(String(item.get("id", ""))))
	Ui.focus_ring(b, 6)
	_rows.append(b)
	return b

func _pick(id: String) -> void:
	if id == "":
		return
	var action := Callable()
	for raw in _actions:
		if String(raw["id"]) == id:
			action = raw["action"]
			break
	close()
	if action.is_valid():
		action.call()

func labels() -> Array:
	var out: Array = []
	for b in _rows:
		out.append(String((b as Button).get_meta("label", "")))
	return out

func close() -> void:
	if not is_instance_valid(self) or not visible:
		return
	if _panel != null:
		Ui.fade(self, false, 0.98, -1.0)

func _input(event: InputEvent) -> void:
	if not visible:
		return
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_ESCAPE:
		close()
		get_viewport().set_input_as_handled()

func _on_shade_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed:
		close()
