extends Control

const TASKBAR_H := 56.0
const IDLE_LOCK_SECONDS := 180.0

var windows: WindowLayer
var start_menu: Panel
var start_button: Button
var running_box: HBoxContainer
var clock_label: Label
var date_label: Label
var shift_label: Label
var lock_layer: LockScreen = null
var toasts: VBoxContainer
var display_dim: ColorRect
var display_warm: ColorRect
var volume_icon: UiIcon

var _start_open := false
var _idle := 0.0

func _ready() -> void:
	OSState.ensure_session()
	get_tree().auto_accept_quit = false
	theme = Ui.theme()
	_build_background()
	_build_desktop_icons()
	windows = WindowLayer.new()
	windows.name = "Windows"
	add_child(windows)
	windows.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	windows.windows_changed.connect(_refresh_taskbar)
	_build_taskbar()
	_build_start_menu()
	_build_toasts()
	OSState.toast.connect(_toast)
	OSState.settings_changed.connect(_apply_display)
	OSState.shift_ended.connect(_on_shift_ended)
	_start_clock()
	_build_display_layer()
	_apply_display()
	_start_autosave()

func _build_background() -> void:
	var bg := TextureRect.new()
	bg.texture = Ui.wallpaper()
	bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	bg.stretch_mode = TextureRect.STRETCH_SCALE
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(bg)
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

func _build_desktop_icons() -> void:
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 0)
	grid.add_theme_constant_override("v_separation", 6)
	add_child(grid)
	grid.position = Vector2(14, 14)
	var defs := [
		["This PC", "monitor", Color("#9fb6d8"), "thispc"],
		["Recycle Bin", "bin", Color("#9fb6d8"), "bin"],
		["File Explorer", "folder", Color("#ffc65c"), "explorer"],
		["Browser", "browser", Color("#5ec8ff"), "browser"],
		["SOC Sentinel", "shield", Color("#5ec8ff"), "soc"],
		["Terminal", "terminal", Color("#c3cee6"), "terminal"],
		["Network Scanner", "wifi", Color("#5ec8ff"), "netscan"],
		["Vulnerability Scanner", "bug", Color("#ff9f6e"), "vulnscan"],
		["Career", "user", Color("#ffd98a"), "career"],
		["Notes", "notes", Color("#ffd98a"), "notes"],
		["Calculator", "calc", Color("#9fb2d6"), "calc"],
		["Photos", "image", Color("#ff9ad5"), "photos"],
		["Archive Manager", "bin", Color("#c8b48a"), "archive"],
		["Settings", "gear", Color("#a7b4d2"), "settings"],
		["Report", "notes", Color("#5cd79a"), "report"],
	]
	for d in defs:
		var ic := DesktopIcon.new()
		ic.setup(String(d[0]), String(d[1]), d[2])
		ic.activated.connect(_launch_and_close.bind(String(d[3])))
		grid.add_child(ic)

func _build_taskbar() -> void:
	var bar := Panel.new()
	bar.add_theme_stylebox_override("panel", Ui.box(Color(0.035, 0.05, 0.09, 0.92), 0, Color(1, 1, 1, 0.05)))
	add_child(bar)
	bar.anchor_right = 1.0
	bar.anchor_top = 1.0
	bar.anchor_bottom = 1.0
	bar.offset_top = -TASKBAR_H
	var margin := MarginContainer.new()
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	margin.add_theme_constant_override("margin_left", 8)
	margin.add_theme_constant_override("margin_right", 10)
	margin.add_theme_constant_override("margin_top", 7)
	margin.add_theme_constant_override("margin_bottom", 7)
	margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bar.add_child(margin)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 6)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	margin.add_child(row)
	start_button = Button.new()
	start_button.flat = true
	start_button.focus_mode = Control.FOCUS_NONE
	start_button.custom_minimum_size = Vector2(44, 42)
	start_button.add_theme_stylebox_override("normal", StyleBoxEmpty.new())
	start_button.add_theme_stylebox_override("hover", Ui.box(Color(1, 1, 1, 0.1), 8))
	start_button.add_theme_stylebox_override("pressed", Ui.box(Color(1, 1, 1, 0.16), 8))
	start_button.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	var sicon := UiIcon.new("windows", 18, Ui.ACCENT)
	sicon.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	start_button.add_child(sicon)
	start_button.pressed.connect(_toggle_start)
	row.add_child(start_button)
	running_box = HBoxContainer.new()
	running_box.add_theme_constant_override("separation", 4)
	running_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(running_box)
	var fill := Control.new()
	fill.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	fill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(fill)
	row.add_child(Ui.icon("shield", 15, Ui.OK))
	row.add_child(Ui.icon("wifi", 15, Ui.TEXT_DIM))
	volume_icon = Ui.icon("volume", 15, Ui.TEXT_DIM)
	row.add_child(volume_icon)
	row.add_child(Ui.icon("battery", 17, Ui.TEXT_DIM))
	var clock_box := VBoxContainer.new()
	clock_box.add_theme_constant_override("separation", -2)
	clock_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(clock_box)
	clock_label = Ui.label("", 12, Ui.TEXT)
	clock_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	clock_box.add_child(clock_label)
	date_label = Ui.label("", 11, Ui.TEXT_DIM)
	date_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	clock_box.add_child(date_label)
	shift_label = Ui.label("", 10, Ui.TEXT_FAINT)
	shift_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	clock_box.add_child(shift_label)

func _start_clock() -> void:
	_update_clock()
	var t := Timer.new()
	t.wait_time = 1.0
	t.autostart = true
	t.timeout.connect(_update_clock)
	add_child(t)

func _update_clock() -> void:
	var now := Time.get_time_dict_from_system()
	var hour := int(now["hour"])
	var h := hour % 12
	if h == 0:
		h = 12
	var suffix := "AM" if hour < 12 else "PM"
	clock_label.text = "%d:%02d %s" % [h, int(now["minute"]), suffix]
	var d := Time.get_date_dict_from_system()
	date_label.text = "%d/%d/%d" % [int(d["month"]), int(d["day"]), int(d["year"])]
	_refresh_shift()

func _refresh_shift() -> void:
	if shift_label == null:
		return
	if OSState.shift_over():
		shift_label.text = "Shift over"
		shift_label.add_theme_color_override("font_color", Ui.DANGER)
		return
	var left := OSState.shift_remaining_minutes()
	shift_label.text = "Shift ends in " + OSState.shift_remaining_text()
	var tint := Ui.TEXT_FAINT
	if left <= 30:
		tint = Ui.DANGER
	elif left <= 60:
		tint = Ui.WARN
	shift_label.add_theme_color_override("font_color", tint)

func _refresh_taskbar() -> void:
	for c in running_box.get_children():
		running_box.remove_child(c)
		c.queue_free()
	var active = windows.get_active()
	for w in windows.get_windows():
		var b := Button.new()
		b.flat = true
		b.focus_mode = Control.FOCUS_NONE
		b.custom_minimum_size = Vector2(168, 42)
		var lit: bool = w == active and w.visible
		b.add_theme_stylebox_override("normal", Ui.box(Color(1, 1, 1, 0.12 if lit else 0.05), 8))
		b.add_theme_stylebox_override("hover", Ui.box(Color(1, 1, 1, 0.1), 8))
		b.add_theme_stylebox_override("pressed", Ui.box(Color(1, 1, 1, 0.14), 8))
		b.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
		running_box.add_child(b)
		var row := HBoxContainer.new()
		b.add_child(row)
		row.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		row.offset_left = 10
		row.offset_right = -10
		row.add_theme_constant_override("separation", 8)
		row.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var app := _app_for(w.app_id)
		row.add_child(UiIcon.new(String(app.get("icon", "folder")), 15, app.get("tint", Ui.TEXT_DIM)))
		var l := Ui.label(w.app_name, 12, Ui.TEXT if w.visible else Ui.TEXT_FAINT)
		l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		l.mouse_filter = Control.MOUSE_FILTER_IGNORE
		l.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		row.add_child(l)
		b.pressed.connect(windows.toggle_from_taskbar.bind(w))

func _app_for(app_id: String) -> Dictionary:
	for a in OSState.apps:
		if String(a["id"]) == app_id:
			return a
	return {}

func _build_start_menu() -> void:
	start_menu = Panel.new()
	start_menu.add_theme_stylebox_override("panel", Ui.box(Color(0.05, 0.075, 0.13, 0.97), 14, Color(1, 1, 1, 0.08), 1, 30))
	add_child(start_menu)
	start_menu.anchor_left = 0.5
	start_menu.anchor_right = 0.5
	start_menu.anchor_top = 1.0
	start_menu.anchor_bottom = 1.0
	start_menu.offset_left = -330
	start_menu.offset_right = 330
	start_menu.offset_top = -(TASKBAR_H + 780.0)
	start_menu.offset_bottom = -(TASKBAR_H + 10.0)
	start_menu.visible = false
	var margin := MarginContainer.new()
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	margin.add_theme_constant_override("margin_left", 20)
	margin.add_theme_constant_override("margin_right", 20)
	margin.add_theme_constant_override("margin_top", 18)
	margin.add_theme_constant_override("margin_bottom", 16)
	start_menu.add_child(margin)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 10)
	margin.add_child(v)
	var search := LineEdit.new()
	search.placeholder_text = "Type here to search"
	search.custom_minimum_size = Vector2(0, 34)
	search.add_theme_font_size_override("font_size", 13)
	search.add_theme_stylebox_override("normal", Ui.box(Color(1, 1, 1, 0.07), 8, Color(1, 1, 1, 0.1)))
	search.add_theme_stylebox_override("focus", Ui.box(Color(1, 1, 1, 0.09), 8, Ui.ACCENT))
	search.text_submitted.connect(_on_search)
	v.add_child(search)
	var head := HBoxContainer.new()
	v.add_child(head)
	var pinned := Ui.label("Pinned", 13, Ui.TEXT_DIM)
	pinned.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(pinned)
	var all := Ui.flat_button("All apps  >", 12)
	all.pressed.connect(_on_all_apps)
	head.add_child(all)
	var grid := GridContainer.new()
	grid.columns = 6
	grid.add_theme_constant_override("h_separation", 6)
	grid.add_theme_constant_override("v_separation", 6)
	v.add_child(grid)
	for app in OSState.apps:
		grid.add_child(_app_tile(app, true))
	for app in OSState.placeholder_apps:
		grid.add_child(_app_tile(app, false))
	var rhead := HBoxContainer.new()
	v.add_child(rhead)
	var rec := Ui.label("Recommended", 13, Ui.TEXT_DIM)
	rec.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rhead.add_child(rec)
	var more := Ui.flat_button("More  >", 12)
	more.pressed.connect(_on_more)
	rhead.add_child(more)
	for item in _recent_files():
		v.add_child(_recent_row(item))
	var fill := Control.new()
	fill.size_flags_vertical = Control.SIZE_EXPAND_FILL
	fill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_child(fill)
	var foot := HBoxContainer.new()
	foot.add_theme_constant_override("separation", 10)
	v.add_child(foot)
	foot.add_child(UiIcon.new("user", 30, Ui.ACCENT))
	var who := VBoxContainer.new()
	who.add_theme_constant_override("separation", -2)
	who.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	foot.add_child(who)
	who.add_child(Ui.label(OSState.user_name, 12, Ui.TEXT))
	who.add_child(Ui.label(OSState.user_role, 11, Ui.TEXT_DIM))
	var power := Button.new()
	power.flat = true
	power.focus_mode = Control.FOCUS_NONE
	power.custom_minimum_size = Vector2(34, 32)
	power.add_theme_stylebox_override("normal", StyleBoxEmpty.new())
	power.add_theme_stylebox_override("hover", Ui.box(Color(1, 1, 1, 0.1), 6))
	power.add_theme_stylebox_override("pressed", Ui.box(Color(1, 1, 1, 0.16), 6))
	power.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	var picon := UiIcon.new("power", 15, Ui.TEXT_DIM)
	picon.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	power.add_child(picon)
	power.pressed.connect(_on_power)
	foot.add_child(power)

func _app_tile(app: Dictionary, installed: bool) -> Button:
	var b := Button.new()
	b.flat = true
	b.focus_mode = Control.FOCUS_NONE
	b.custom_minimum_size = Vector2(96, 82)
	b.add_theme_stylebox_override("normal", StyleBoxEmpty.new())
	b.add_theme_stylebox_override("hover", Ui.box(Color(1, 1, 1, 0.08), 8))
	b.add_theme_stylebox_override("pressed", Ui.box(Color(1, 1, 1, 0.14), 8))
	b.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	var v := VBoxContainer.new()
	b.add_child(v)
	v.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	v.add_theme_constant_override("separation", 6)
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var ic := UiIcon.new(String(app["icon"]), 30, app["tint"])
	ic.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	v.add_child(ic)
	var l := Ui.label(String(app["name"]), 11, Ui.TEXT if installed else Ui.TEXT_DIM)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	l.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	v.add_child(l)
	b.pressed.connect(_launch_and_close.bind(String(app["id"])))
	return b

func _recent_files() -> Array:
	var out: Array = []
	for path in ["/Documents/Clients/ACME", "/Desktop", "/Downloads"]:
		for item in OSState.children_of(path):
			if item["type"] == "file":
				out.append(item)
			if out.size() >= 4:
				return out
	return out

func _recent_row(item: Dictionary) -> Button:
	var b := Ui.flat_button("", 12)
	b.custom_minimum_size = Vector2(0, 40)
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.pressed.connect(_open_file.bind(String(item["path"])))
	var row := HBoxContainer.new()
	b.add_child(row)
	row.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	row.offset_left = 6
	row.add_theme_constant_override("separation", 10)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var ext := String(item["name"]).get_extension().to_lower()
	var kind := "notes"
	if ext == "csv":
		kind = "calc"
	elif ext != "txt" and ext != "md" and ext != "log":
		kind = "file"
	row.add_child(UiIcon.new(kind, 18, Ui.TEXT_DIM))
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", -2)
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(v)
	var n := Ui.label(String(item["name"]), 12, Ui.TEXT)
	n.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_child(n)
	var sub := Ui.label(OSState.parent_path(String(item["path"])).replace("/", "  ›  "), 10, Ui.TEXT_FAINT)
	sub.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_child(sub)
	return b

func _open_file(path: String) -> void:
	_set_start(false)
	windows.open("viewer", {"path": path})

func _toggle_start() -> void:
	_set_start(not _start_open)

func _set_start(on: bool) -> void:
	_start_open = on
	if start_menu != null:
		start_menu.visible = on
	if windows != null:
		windows.set_focus_suspended(on)

func _on_search(_text: String) -> void:
	OSState.notify("Search isn't wired up yet.")

func _on_all_apps() -> void:
	OSState.notify("The all apps view isn't implemented yet.")

func _on_more() -> void:
	OSState.notify("There is nothing more to show yet.")

func _on_power() -> void:
	_set_start(false)
	var dialog := ConfirmDialog.ask(self, "Sign out", "Your session is saved before you leave the workstation.", "Sign out", true)
	if dialog != null:
		dialog.answered.connect(_on_sign_out_answered)

func _on_sign_out_answered(ok: bool) -> void:
	if not ok:
		return
	OSState.save_game()
	get_tree().change_scene_to_file("res://src/shell/menu.tscn")

func _launch_and_close(app_id: String) -> void:
	_set_start(false)
	launch(app_id)

func launch(app_id: String) -> void:
	match app_id:
		"thispc":
			windows.open("explorer", {"path": "/"})
		"bin":
			windows.open("explorer", {"path": "/Recycle Bin"})
		"explorer", "soc", "settings", "terminal", "taskmgr", "mail", "portal", "taskboard", "chat", "netscan", "packets", "vulnscan", "logs", "hashes", "report", "career", "browser", "notes", "calc", "photos", "archive":
			windows.open(app_id)
		_:
			var name := app_id.capitalize()
			for a in OSState.placeholder_apps:
				if String(a["id"]) == app_id:
					name = String(a["name"])
			OSState.notify(name + " isn't installed yet.")

func _build_toasts() -> void:
	toasts = VBoxContainer.new()
	add_child(toasts)
	toasts.anchor_left = 1.0
	toasts.anchor_right = 1.0
	toasts.anchor_top = 1.0
	toasts.anchor_bottom = 1.0
	toasts.offset_left = -350
	toasts.offset_right = -16
	toasts.offset_top = -(TASKBAR_H + 280.0)
	toasts.offset_bottom = -(TASKBAR_H + 16.0)
	toasts.alignment = BoxContainer.ALIGNMENT_END
	toasts.add_theme_constant_override("separation", 8)
	toasts.mouse_filter = Control.MOUSE_FILTER_IGNORE

func _toast(text: String) -> void:
	if toasts == null:
		return
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", Ui.box(Color("#111c2e"), 10, Ui.STROKE, 1, 20))
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var m := MarginContainer.new()
	m.add_theme_constant_override("margin_left", 14)
	m.add_theme_constant_override("margin_right", 14)
	m.add_theme_constant_override("margin_top", 10)
	m.add_theme_constant_override("margin_bottom", 10)
	var l := Ui.label(text, 12, Ui.TEXT)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	m.add_child(l)
	p.add_child(m)
	toasts.add_child(p)
	var t := get_tree().create_timer(3.8)
	t.timeout.connect(_drop_toast.bind(p))

func _drop_toast(p: Control) -> void:
	if is_instance_valid(p):
		p.queue_free()

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		get_tree().call_group("desktop_icons", "clear_selection")

func _input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_L and (event.ctrl_pressed or event.meta_pressed):
		if lock_layer == null:
			lock()
		get_viewport().set_input_as_handled()
		return
	_idle = 0.0
	if not _start_open:
		return
	if event is InputEventKey and event.pressed and event.keycode == KEY_ESCAPE:
		_set_start(false)
		return
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		var mp := get_global_mouse_position()
		if start_menu.get_global_rect().has_point(mp) or start_button.get_global_rect().has_point(mp):
			return
		_set_start(false)

func _build_display_layer() -> void:
	display_dim = ColorRect.new()
	display_dim.color = Color(0, 0, 0, 0)
	display_dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(display_dim)
	display_dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	display_warm = ColorRect.new()
	display_warm.color = Color(1.0, 0.78, 0.5, 0)
	display_warm.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(display_warm)
	display_warm.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

func _apply_display() -> void:
	if display_dim != null:
		var dark := float(100 - OSState.brightness) / 100.0 * 0.62
		display_dim.color = Color(0, 0, 0, dark)
	if display_warm != null:
		display_warm.color = Color(1.0, 0.78, 0.5, 0.1 if OSState.night_light else 0.0)
	if volume_icon != null and is_instance_valid(volume_icon):
		volume_icon.tint = Ui.DANGER if OSState.volume == 0 else Ui.TEXT_DIM
		volume_icon.queue_redraw()

func _start_autosave() -> void:
	var t := Timer.new()
	t.wait_time = 6.0
	t.autostart = true
	t.timeout.connect(OSState.save_if_changed)
	add_child(t)

func lock(end_of_shift: bool = false) -> void:
	if lock_layer != null:
		if end_of_shift:
			lock_layer.finish_shift()
		return
	_set_start(false)
	if is_inside_tree():
		get_viewport().gui_release_focus()
	lock_layer = LockScreen.new()
	lock_layer.setup(end_of_shift)
	lock_layer.unlocked.connect(_on_unlocked)
	add_child(lock_layer)
	lock_layer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_idle = 0.0

func _on_unlocked() -> void:
	if OSState.shift_over():
		OSState.save_game()
		get_tree().change_scene_to_file("res://src/shell/menu.tscn")
		return
	if lock_layer != null:
		lock_layer.queue_free()
		lock_layer = null
	_idle = 0.0

func _on_shift_ended() -> void:
	OSState.save_game()
	lock(true)

func _process(delta: float) -> void:
	if lock_layer == null:
		_idle += delta
		if _idle >= IDLE_LOCK_SECONDS:
			lock()
	OSState.tick_shift(delta)

func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST:
		OSState.save_game()
		get_tree().quit()
