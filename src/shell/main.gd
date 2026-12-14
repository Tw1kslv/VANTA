extends Control

const TASKBAR_H := 56.0
# Long enough to read a report or a mail thread without the workstation locking
# itself mid-sentence. The lock stays available from quick settings and Ctrl+L.
const IDLE_LOCK_SECONDS := 900.0
const Z_OVERLAY := 200
const Z_TASK_VIEW := 260
const Z_INDUCTION := 300
const Z_TOASTS := 340
# Brightness and night light are display properties, so they sit above the
# windows (z 20-90) and every shell surface rather than only the wallpaper.
const Z_DISPLAY := 400

var windows: WindowLayer
var start_menu: Panel
var start_button: Button
var running_box: HBoxContainer
var taskbar_center: HBoxContainer
var clock_label: Label
var date_label: Label
var shift_label: Label
var lock_layer: LockScreen = null
var toasts: VBoxContainer
var display_dim: ColorRect
var display_warm: ColorRect
var volume_icon: UiIcon
var start_body: VBoxContainer
var body_scroll: ScrollContainer
var _start_v: VBoxContainer
var results_scroll: ScrollContainer
var search_results: VBoxContainer
var search_box: LineEdit
var tray_button: Button
var bell_button: Button
var bell_badge: PanelContainer
var bell_badge_label: Label
var task_button: Button
var desktop_label: Label
var notification_center: NotificationCenter
var induction: Induction
var task_view: TaskView
var quick_panel: Panel
var quick_night: Button
var quick_notify: Button
var quick_vpn: Button = null
var quick_network: Button = null
var quick_brightness: HSlider
var quick_brightness_read: Label
var quick_volume: HSlider
var quick_volume_read: Label
var quick_status: Label
var jump_menu: PopupMenu
var power_menu: ShellMenu = null
var power_button: Button
var clock_button: Control = null
var onboarding_card: PanelContainer = null
var _welcome_closed := false
var _shift_summary: ShiftSummary = null
var calendar_flyout: CalendarFlyout = null

var _jump_actions: Array = []
var _overflow: Array = []
var _taskbar_nodes: Dictionary = {}
var _start_fit_token := 0

var _search_actions: Array = []
var _all_apps := false
var _more_recent := false

var _start_open := false
var _quick_open := false
var _idle := 0.0
var _sleep_layer: Control = null
var desktop_icons: Control = null
var _marquee: Panel = null
var _marquee_origin := Vector2.ZERO
var _marquee_on := false
var _start_mode := "pinned"
var _start_category := "All"
var _icon_size_menu: ShellMenu = null
var _tray_icons: Dictionary = {}

func _ready() -> void:
	OSState.ensure_session()
	get_tree().auto_accept_quit = false
	theme = Ui.theme()
	# The shell root must not swallow the wallpaper click: a mouse STOP control
	# under the cursor eats the event before the unhandled-input handler can
	# start the desktop selection box. Children keep their own filters.
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_build_background()
	_build_marquee()
	_build_desktop_icons()
	windows = WindowLayer.new()
	windows.name = "Windows"
	add_child(windows)
	windows.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	windows.windows_changed.connect(_refresh_taskbar)
	windows.windows_changed.connect(_refresh_onboarding)
	_build_taskbar()
	_build_start_menu()
	resized.connect(_fit_start_menu)
	_build_toasts()
	OSState.toast.connect(_toast)
	OSState.notifications_changed.connect(_on_notifications_changed)
	OSState.settings_changed.connect(_apply_display)
	OSState.shift_ended.connect(_on_shift_ended)
	OSState.environment_reset.connect(_on_environment_reset)
	OSState.mode_changed.connect(_on_mode_changed)
	OSState.push_notification("VANTA OS", "Signed in as " + OSState.user_name + " on " + OSState.machine_name + ".", "System")
	_start_clock()
	_build_display_layer()
	_apply_display()
	_build_notification_center()
	_build_induction()
	_build_quick_settings()
	_build_jump_menu()
	_build_calendar_flyout()
	_build_task_view()
	_build_onboarding()
	OSState.evidence_changed.connect(_refresh_onboarding)
	OSState.settings_changed.connect(_on_shell_settings)
	windows.set_desktops(OSState.desktop_names, OSState.desktop_index)
	if not OSState.window_session.is_empty():
		windows.restore_session(OSState.window_session)
	_refresh_taskbar()
	# A session loaded after 17:00 opens on the shift summary, not on a desktop
	# that pretends the day is still running.
	if OSState.shift_over():
		_show_shift_summary.call_deferred()
	_refresh_notification_badge()
	_show_induction_if_needed()
	_maybe_open_learning_guide()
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
	desktop_icons = Control.new()
	desktop_icons.name = "DesktopIcons"
	add_child(desktop_icons)
	desktop_icons.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	desktop_icons.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_refresh_desktop_icons()

# The desktop is a small, familiar set of shortcuts the user can move, resize
# and hide. Cybersecurity tools stay in Start and search.
func _refresh_desktop_icons() -> void:
	if desktop_icons == null:
		return
	for c in desktop_icons.get_children():
		desktop_icons.remove_child(c)
		c.queue_free()
	desktop_icons.visible = OSState.desktop_icons_visible
	if not OSState.desktop_icons_visible:
		return
	var px := OSState.icon_px()
	var index := 0
	# Two icons never share a cell, so a stale saved position cannot stack one
	# icon on top of another.
	var taken: Array = []
	for raw in OSState.desktop_shortcuts():
		var d: Dictionary = raw
		var name := String(d["name"])
		var path := String(d.get("path", ""))
		var ic := DesktopIcon.new()
		ic.setup(name, String(d["icon"]), Color(String(d["tint"])), px)
		ic.set_icon_size(px)
		var cell := _free_desktop_cell(OSState.icon_position(name, index), taken)
		taken.append(cell)
		ic.place(cell)
		if path != "":
			ic.activated.connect(_open_desktop_path.bind(path))
		else:
			ic.activated.connect(_launch_and_close.bind(String(d["app"])))
		ic.moved.connect(_on_icon_moved.bind(name))
		ic.context_menu.connect(_on_icon_menu.bind(d))
		desktop_icons.add_child(ic)
		index += 1

# Desktop items that are real files or folders open through the same dispatcher
# Explorer uses, so a shortcut to a .md report is not a special case.
func _open_desktop_path(path: String) -> void:
	if windows == null:
		return
	var node := OSState.resolve(path)
	if node.is_empty():
		OSState.notify("That item is no longer on the desktop.")
		_refresh_desktop_icons()
		return
	if String(node["type"]) == "folder":
		windows.open("explorer", {"path": path})
	else:
		windows.open_file(path)

func _on_icon_moved(cell: Vector2i, name: String) -> void:
	var taken: Array = []
	for node in desktop_icons.get_children():
		var other := node as DesktopIcon
		if other != null and other.label_text != name:
			taken.append(other.cell)
	var free := _free_desktop_cell(cell, taken)
	OSState.set_icon_position(name, free)
	for node in desktop_icons.get_children():
		var moved := node as DesktopIcon
		if moved != null and moved.label_text == name:
			moved.place(free)

# Nearest unoccupied cell: the drop target wins unless another shortcut already
# lives there, in which case the icon slides to the closest free neighbour.
func _free_desktop_cell(preferred: Vector2i, taken: Array) -> Vector2i:
	var cell := Vector2i(maxi(preferred.x, 0), maxi(preferred.y, 0))
	if not taken.has(cell):
		return cell
	for radius in range(1, 32):
		for dx in range(-radius, radius + 1):
			for dy in range(-radius, radius + 1):
				if maxi(absi(dx), absi(dy)) != radius:
					continue
				var candidate := Vector2i(cell.x + dx, cell.y + dy)
				if candidate.x < 0 or candidate.y < 0:
					continue
				if not taken.has(candidate):
					return candidate
	return cell

func _on_icon_menu(at: Vector2, entry: Dictionary) -> void:
	var name := String(entry["name"])
	var app_id := String(entry.get("app", ""))
	var path := String(entry.get("path", ""))
	var opening: Callable = _open_desktop_path.bind(path) if path != "" else _launch_and_close.bind(app_id)
	var items: Array = [
		{"id": "open", "label": "Open", "icon": "folder", "action": opening},
		{"separator": true},
		{"id": "size", "label": "Icon size", "icon": "grid", "hint": String(OSState.desktop_icon_size).capitalize()},
		{"id": "refresh", "label": "Refresh", "icon": "activity", "action": _refresh_desktop},
		{"id": "sort", "label": "Align icons to grid", "icon": "grid", "action": _align_desktop_icons},
		{"separator": true},
		{"id": "hide", "label": "Hide desktop icons", "icon": "monitor", "action": _toggle_desktop_icons},
		{"id": "display", "label": "Display settings", "icon": "gear", "action": _launch_and_close.bind("settings")},
	]
	if path != "":
		# Items that live in the Desktop folder can be renamed and removed, the
		# way any other file can.
		items.append_array([
			{"separator": true},
			{"id": "rename", "label": "Rename", "icon": "notes", "action": _rename_desktop_item.bind(path)},
			{"id": "delete", "label": "Delete", "icon": "bin", "tint": Ui.DANGER, "action": _delete_desktop_item.bind(path)},
		])
	items.append({"id": "props", "label": "Properties", "icon": "notes", "action": _show_icon_properties.bind(name)})
	ShellMenu.open_in(self, at, items, 236, "below-left")

func _rename_desktop_item(path: String) -> void:
	var node := OSState.resolve(path)
	if node.is_empty():
		return
	var dialog := TextPromptDialog.ask(self, "Rename", "Enter a new name for " + String(node["name"]) + ".", String(node["name"]), "Rename")
	if dialog != null:
		dialog.answered.connect(_rename_desktop_to.bind(String(node["name"]), path))

func _rename_desktop_to(text: String, old_name: String, path: String) -> void:
	var clean := text.strip_edges()
	if clean == "" or clean == old_name:
		return
	if not OSState.rename_item(path, clean):
		OSState.notify("That name is already used in this folder, or is not valid.")
		return
	if OSState.icon_positions.has(old_name):
		OSState.icon_positions[clean] = OSState.icon_positions[old_name]
		OSState.icon_positions.erase(old_name)
	OSState.save_if_changed()
	_refresh_desktop_icons()
	OSState.notify("Renamed " + old_name + " to " + clean + ".")

func _delete_desktop_item(path: String) -> void:
	var node := OSState.resolve(path)
	if node.is_empty():
		return
	var dialog := ConfirmDialog.ask(self, "Delete " + String(node["name"]), "Move " + String(node["name"]) + " to the Recycle Bin?" + (" Everything inside it goes with it." if String(node["type"]) == "folder" else " You can restore it from there."), "Delete", true)
	if dialog != null:
		dialog.answered.connect(_delete_desktop_confirmed.bind(path, String(node["name"])))

func _delete_desktop_confirmed(ok: bool, path: String, name: String) -> void:
	if not ok or OSState.recycle_item(path) == "":
		return
	OSState.icon_positions.erase(name)
	OSState.save_if_changed()
	_refresh_desktop_icons()
	OSState.notify("Deleted " + name + " from the desktop.")

func _show_icon_properties(name: String) -> void:
	var node := {"name": name, "type": "shortcut", "path": "/Desktop", "content": "Desktop shortcut"}
	PropertiesDialog.ask(self, node)

func _align_desktop_icons() -> void:
	var index := 0
	for raw in OSState.desktop_shortcuts():
		var name := String((raw as Dictionary)["name"])
		OSState.icon_positions[name] = Vector2i(0, index)
		index += 1
	OSState.save_if_changed()
	_refresh_desktop_icons()
	OSState.notify("Desktop icons aligned.")

func _toggle_desktop_icons() -> void:
	OSState.set_icons_visible(not OSState.desktop_icons_visible)
	_refresh_desktop_icons()

func _cycle_icon_size() -> void:
	var order := ["small", "medium", "large"]
	var next: String = String(order[(order.find(OSState.desktop_icon_size) + 1) % order.size()])
	OSState.set_icon_size(String(next))
	_refresh_desktop_icons()
	OSState.notify("Desktop icons: " + String(next) + ".")

func _cycle_icon_size_named(size: String) -> void:
	OSState.set_icon_size(size)
	_refresh_desktop_icons()

func _build_taskbar() -> void:
	var bar := Panel.new()
	bar.name = "Taskbar"
	# Slightly translucent so the wallpaper's warm bloom bleeds through the bar.
	bar.add_theme_stylebox_override("panel", Ui.box(Color(0.048, 0.053, 0.066, 0.9), 0, Color(1, 1, 1, 0.07)))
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
	bar.gui_input.connect(_on_taskbar_input)
	bar.add_child(margin)
	# Windows 11 keeps Start, Task view and the app icons as one centered group,
	# with the status cluster pinned to the right edge of the bar.
	taskbar_center = HBoxContainer.new()
	taskbar_center.name = "TaskbarCenter"
	taskbar_center.anchor_right = 1.0
	taskbar_center.anchor_bottom = 1.0
	taskbar_center.offset_top = 7
	taskbar_center.offset_bottom = -7
	taskbar_center.alignment = BoxContainer.ALIGNMENT_CENTER
	taskbar_center.add_theme_constant_override("separation", 2)
	taskbar_center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bar.add_child(taskbar_center)
	start_button = _taskbar_icon_button("windows", 22, Ui.ACCENT, "Start")
	start_button.pressed.connect(_toggle_start)
	taskbar_center.add_child(start_button)
	task_button = _taskbar_icon_button("grid", 18, Ui.TEXT_DIM, "Task View (Win + Tab)")
	task_button.pressed.connect(_toggle_task_view)
	taskbar_center.add_child(task_button)
	running_box = HBoxContainer.new()
	running_box.add_theme_constant_override("separation", 2)
	running_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	taskbar_center.add_child(running_box)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 6)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	margin.add_child(row)
	var fill := Control.new()
	fill.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	fill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(fill)
	bell_button = Button.new()
	bell_button.flat = false
	bell_button.focus_mode = Control.FOCUS_NONE
	bell_button.tooltip_text = "Notification center"
	bell_button.custom_minimum_size = Vector2(34, 34)
	bell_button.add_theme_stylebox_override("normal", StyleBoxEmpty.new())
	bell_button.add_theme_stylebox_override("hover", Ui.box(Color(1, 1, 1, 0.1), 6))
	bell_button.add_theme_stylebox_override("pressed", Ui.box(Color(1, 1, 1, 0.16), 6))
	bell_button.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	var bell_icon := UiIcon.new("bell", 15, Ui.TEXT_DIM)
	bell_icon.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	bell_button.add_child(bell_icon)
	bell_badge = PanelContainer.new()
	bell_badge.add_theme_stylebox_override("panel", Ui.box(Ui.ACCENT, 7))
	bell_badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bell_badge.anchor_left = 1.0
	bell_badge.anchor_right = 1.0
	bell_badge.anchor_top = 0.0
	bell_badge.anchor_bottom = 0.0
	bell_badge.offset_left = -16
	bell_badge.offset_right = -1
	bell_badge.offset_top = 1
	bell_badge.offset_bottom = 13
	bell_button.add_child(bell_badge)
	bell_badge_label = Ui.label("0", 9, Color("#06101c"))
	bell_badge_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	bell_badge_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	bell_badge_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bell_badge.add_child(bell_badge_label)
	bell_button.pressed.connect(_toggle_notifications)
	row.add_child(bell_button)
	tray_button = Button.new()
	tray_button.flat = false
	tray_button.focus_mode = Control.FOCUS_NONE
	tray_button.custom_minimum_size = Vector2(104, 34)
	tray_button.add_theme_stylebox_override("normal", StyleBoxEmpty.new())
	tray_button.add_theme_stylebox_override("hover", Ui.box(Color(1, 1, 1, 0.1), 6))
	tray_button.add_theme_stylebox_override("pressed", Ui.box(Color(1, 1, 1, 0.16), 6))
	tray_button.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	tray_button.pressed.connect(_toggle_quick)
	row.add_child(tray_button)
	var tray_icons := HBoxContainer.new()
	tray_icons.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	tray_icons.offset_left = 8
	tray_icons.offset_right = -8
	tray_icons.alignment = BoxContainer.ALIGNMENT_CENTER
	tray_icons.add_theme_constant_override("separation", 9)
	tray_icons.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tray_button.add_child(tray_icons)
	# Tray icons answer the state of the simulated machine: VPN, endpoint
	# protection, network and volume, not a fixed picture.
	_tray_icons = {}
	for raw in [["shield", "edr"], ["wifi", "network"], ["volume", "volume"]]:
		var ic := Ui.icon(String(raw[0]), 15, Ui.TEXT_DIM)
		_tray_icons[String(raw[1])] = ic
		tray_icons.add_child(ic)
	_refresh_tray()
	var clock_box := VBoxContainer.new()
	clock_box.add_theme_constant_override("separation", 0)
	clock_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(clock_box)
	# The clock text itself opens the calendar flyout.
	clock_button = clock_box
	var clock_top := HBoxContainer.new()
	clock_top.add_theme_constant_override("separation", 8)
	clock_top.alignment = BoxContainer.ALIGNMENT_END
	clock_top.mouse_filter = Control.MOUSE_FILTER_IGNORE
	clock_box.add_child(clock_top)
	clock_label = Ui.label("", 12, Ui.TEXT)
	clock_top.add_child(clock_label)
	var clock_bottom := HBoxContainer.new()
	clock_bottom.add_theme_constant_override("separation", 8)
	clock_bottom.alignment = BoxContainer.ALIGNMENT_END
	clock_bottom.mouse_filter = Control.MOUSE_FILTER_IGNORE
	clock_box.add_child(clock_bottom)
	desktop_label = Ui.label("", 9, Ui.TEXT_FAINT)
	desktop_label.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	desktop_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	clock_bottom.add_child(desktop_label)
	date_label = Ui.label("", 10, Ui.TEXT_DIM)
	clock_bottom.add_child(date_label)
	for l in [clock_label, desktop_label, date_label]:
		_wire_clock(l)
	_refresh_taskbar()

func _wire_clock(l: Control) -> void:
	if l == null:
		return
	l.mouse_filter = Control.MOUSE_FILTER_STOP
	l.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	l.tooltip_text = "Calendar"
	l.gui_input.connect(_on_clock_input)

func _on_clock_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		_toggle_calendar()
		get_viewport().set_input_as_handled()

func _start_clock() -> void:
	_update_clock()
	var t := Timer.new()
	t.wait_time = 1.0
	t.autostart = true
	t.timeout.connect(_update_clock)
	add_child(t)

func _update_clock() -> void:
	var now := OSState.sim_datetime()
	var hour := int(now["hour"])
	var h := hour % 12
	if h == 0:
		h = 12
	var suffix := "AM" if hour < 12 else "PM"
	clock_label.text = "%d:%02d %s" % [h, int(now["minute"]), suffix]
	date_label.text = OSState.sim_date_text()
	_refresh_tray()

# The shift countdown belongs to the engagement, not the system clock, so it is
# no longer printed beside the time. Quick settings carries it instead.
func _refresh_shift() -> void:
	_refresh_quick_status()

func _refresh_tray() -> void:
	if _tray_icons.is_empty():
		return
	var shield: UiIcon = _tray_icons.get("edr")
	if shield != null:
		var tint := Ui.OK
		if OSState.edr_state == "Threat Detected":
			tint = Ui.DANGER
		elif OSState.edr_state == "Updating":
			tint = Ui.WARN
		elif OSState.edr_state == "Service Stopped":
			tint = Ui.TEXT_FAINT
		shield.tint = tint
		shield.queue_redraw()
	var net: UiIcon = _tray_icons.get("network")
	if net != null:
		net.kind = "wifi" if OSState.network_connected else "wifi_off"
		net.tint = Ui.TEXT_DIM if OSState.network_connected else Ui.DANGER
		net.queue_redraw()
	var vol: UiIcon = _tray_icons.get("volume")
	if vol != null:
		vol.kind = "volume" if OSState.volume > 0 else "volume_off"
		vol.tint = Ui.DANGER if OSState.volume == 0 else Ui.TEXT_DIM
		vol.queue_redraw()
	if tray_button != null:
		var vpn := "on" if OSState.vpn_connected else "off"
		tray_button.tooltip_text = "Quick settings · VPN " + vpn + " · " + OSState.edr_state

func _on_shell_settings() -> void:
	_refresh_tray()
	_refresh_desktop_icons()
	_sync_quick()

# Focus changes call this on every window event. Rebuilding every icon each
# time threw away keyboard focus and hover mid-click and made the bar flicker,
# so entries are keyed and reused: only running state is restyled, and only
# stale keys are freed.
func _refresh_taskbar() -> void:
	_overflow = []
	var active = windows.get_active()
	var current := int(windows.current_desktop)
	var running := {}
	for w in windows.get_windows():
		if w.desktop != current:
			continue
		running[w.app_id] = true
	var entries: Array = []
	for pin in OSState.pinned_apps:
		var app_id := String(pin)
		if running.has(app_id):
			continue
		if _app_for(app_id).is_empty():
			continue
		entries.append({"key": "pin:" + app_id, "app": app_id, "window": null})
	for w in windows.get_windows():
		if w.desktop != current:
			continue
		entries.append({"key": "win:" + str(w.pid), "app": String(w.app_id), "window": w})
	# Taskbar overflow: icons that no longer fit beside the clock move into a
	# list instead of squeezing the centered group off its own bar.
	var cap := maxi(4, int((size.x - 470.0) / 52.0))
	if entries.size() > cap:
		var keep := maxi(cap - 1, 1)
		while entries.size() > keep:
			_overflow.push_front(entries[entries.size() - 1])
			entries.remove_at(entries.size() - 1)
	var used: Array = []
	for i in range(entries.size()):
		var entry: Dictionary = entries[i]
		var key := String(entry["key"])
		var button: Button = _taskbar_nodes.get(key) as Button
		if button == null or not is_instance_valid(button):
			var win = entry["window"]
			if win == null:
				button = _pinned_button(String(entry["app"]))
			else:
				button = _window_button(win, active)
			if button == null:
				continue
			_taskbar_nodes[key] = button
		elif entry["window"] != null:
			_style_running_button(button, entry["window"], active)
		if button.get_parent() == null:
			running_box.add_child(button)
		running_box.move_child(button, i)
		used.append(key)
	for key in _taskbar_nodes.keys():
		if used.has(key):
			continue
		var stale: Button = _taskbar_nodes[key] as Button
		if stale != null and is_instance_valid(stale):
			if stale.get_parent() != null:
				stale.get_parent().remove_child(stale)
			stale.queue_free()
		_taskbar_nodes.erase(key)
	if not _overflow.is_empty():
		running_box.add_child(_overflow_button())
	if desktop_label != null:
		if windows.desktop_count() > 1:
			desktop_label.text = "Desktop %d of %d" % [current + 1, windows.desktop_count()]
		else:
			desktop_label.text = ""

func _taskbar_icon_button(kind: String, px: int, tint: Color, tip: String) -> Button:
	var b := Button.new()
	b.flat = false
	b.focus_mode = Control.FOCUS_ALL
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	b.custom_minimum_size = Vector2(46, 42)
	b.tooltip_text = tip
	b.add_theme_stylebox_override("normal", StyleBoxEmpty.new())
	b.add_theme_stylebox_override("hover", Ui.box(Color(1, 1, 1, 0.12), 7))
	b.add_theme_stylebox_override("pressed", Ui.box(Color(1, 1, 1, 0.18), 7))
	b.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	Ui.focus_ring(b, 7)
	var holder := CenterContainer.new()
	holder.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(holder)
	holder.add_child(UiIcon.new(kind, px, tint))
	return b

func _window_button(w, active) -> Button:
	var app := _app_for(w.app_id)
	var b := _taskbar_icon_button(String(app.get("icon", "folder")), 24, app.get("tint", Ui.TEXT_DIM), w.app_name)
	_style_running_button(b, w, active)
	b.gui_input.connect(_on_window_button_input.bind(w))
	b.pressed.connect(windows.toggle_from_taskbar.bind(w))
	return b

# A focused app carries a light overlay behind its icon and a wide accent bar
# under it; an app that is open but in the background carries a small grey dot,
# and an app that is not running carries nothing.
func _style_running_button(b: Button, w, active) -> void:
	var lit: bool = w == active and w.visible
	for c in b.get_children():
		if c.name == "TaskbarIndicator":
			b.remove_child(c)
			c.queue_free()
	b.remove_theme_stylebox_override("normal")
	b.remove_theme_stylebox_override("hover")
	b.add_theme_stylebox_override("normal", StyleBoxEmpty.new())
	b.add_theme_stylebox_override("hover", Ui.box(Color(1, 1, 1, 0.12), 7))
	if lit:
		b.add_theme_stylebox_override("normal", Ui.box(Color(1, 1, 1, 0.1), 7, Color(1, 1, 1, 0.08)))
		b.add_theme_stylebox_override("hover", Ui.box(Color(1, 1, 1, 0.16), 7))
		b.add_child(_running_indicator(16.0, 5.0, Color("#5cc8ff")))
	else:
		# An open but unfocused window keeps its bar, now white, and loses the
		# background wash so only the focused app reads as current.
		b.add_child(_running_indicator(16.0, 5.0, Color(1, 1, 1, 0.7)))

func _running_indicator(width: float, height: float, color: Color) -> Panel:
	var bar := Panel.new()
	bar.name = "TaskbarIndicator"
	bar.add_theme_stylebox_override("panel", Ui.box(color, int(height / 2.0)))
	bar.anchor_left = 0.5
	bar.anchor_right = 0.5
	bar.anchor_top = 1.0
	bar.anchor_bottom = 1.0
	bar.offset_left = -width / 2.0
	bar.offset_right = width / 2.0
	bar.offset_top = -4.0 - height
	bar.offset_bottom = -4.0
	bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return bar

func _open_pinned(app_id: String) -> void:
	for w in windows.get_windows():
		if is_instance_valid(w) and String(w.app_id) == app_id:
			if int(w.desktop) != int(windows.current_desktop):
				windows.switch_desktop(int(w.desktop))
			windows.restore(w)
			return
	launch(app_id)

func _pinned_button(app_id: String) -> Button:
	var app := _app_for(app_id)
	if app.is_empty():
		return null
	# A pinned app that isn't running is simply an icon: no label, no pin glyph
	# and no running indicator until it actually has a window.
	var tint: Color = app.get("tint", Ui.TEXT_DIM)
	var b := _taskbar_icon_button(String(app.get("icon", "folder")), 24, Color(tint.r, tint.g, tint.b, 0.8), String(app.get("name", app_id)))
	b.gui_input.connect(_on_pinned_button_input.bind(app_id))
	b.pressed.connect(_open_pinned.bind(app_id))
	return b

func _on_window_button_input(event: InputEvent, w) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_RIGHT:
		if is_instance_valid(w):
			_open_jump_menu(w.app_id, w)

func _on_pinned_button_input(event: InputEvent, app_id: String) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_RIGHT:
		_open_jump_menu(app_id, null)

func _overflow_button() -> Button:
	var b := _taskbar_icon_button("more", 16, Ui.TEXT_DIM, "More windows")
	b.pressed.connect(_open_overflow)
	return b

func _open_overflow() -> void:
	var items: Array = []
	for raw in _overflow:
		var win = raw["window"]
		if win != null and is_instance_valid(win):
			items.append({"id": "win", "label": String(win.app_name), "icon": "windows", "action": windows.restore.bind(win)})
		else:
			var app := _app_for(String(raw["app"]))
			items.append({"id": "app", "label": String(app.get("name", raw["app"])), "icon": String(app.get("icon", "folder")), "action": launch.bind(String(raw["app"]))})
	var at := running_box.get_global_rect().position + Vector2(running_box.size.x, 0)
	ShellMenu.open_in(self, at, items, 226, "above-right")

func _on_taskbar_input(event: InputEvent) -> void:
	if not (event is InputEventMouseButton):
		return
	var mb := event as InputEventMouseButton
	if mb.button_index != MOUSE_BUTTON_RIGHT or not mb.pressed:
		return
	var items: Array = [
		{"id": "start", "label": "Open Start", "icon": "windows", "action": _set_start.bind(true)},
		{"id": "taskview", "label": "Task View", "icon": "grid", "action": _toggle_task_view},
		{"id": "taskmgr", "label": "Task Manager", "icon": "monitor", "action": _launch_and_close.bind("taskmgr")},
		{"separator": true},
		{"id": "settings", "label": "Taskbar settings", "icon": "gear", "action": _launch_and_close.bind("settings")},
		{"id": "desktop", "label": "Show desktop", "icon": "monitor", "action": _show_desktop_all},
	]
	ShellMenu.open_in(self, get_global_mouse_position(), items, 224, "above-left")
	get_viewport().set_input_as_handled()

func _show_desktop_all() -> void:
	for w in windows.get_windows():
		if is_instance_valid(w) and w.visible and not w.minimized:
			windows.minimize(w)

func _open_desktop_menu(at: Vector2) -> void:
	var sizes: Array = []
	for size in OSState.ICON_SIZES:
		sizes.append({
			"id": "size_" + String(size),
			"label": String(size).capitalize(),
			"icon": "grid",
			"checked": OSState.desktop_icon_size == String(size),
			"action": _cycle_icon_size_named.bind(String(size)),
		})
	var items: Array = [
		{"id": "new_folder", "label": "New folder", "icon": "folder", "action": _new_desktop_folder},
		{"id": "terminal", "label": "Open Terminal", "icon": "terminal", "action": launch.bind("terminal")},
		{"id": "explorer", "label": "Open File Explorer", "icon": "folder", "action": launch.bind("explorer")},
		{"separator": true},
		{"id": "view", "label": "Task View", "icon": "grid", "action": _toggle_task_view},
		{"id": "sort", "label": "Align icons to grid", "icon": "grid", "action": _align_desktop_icons},
		{"id": "refresh", "label": "Refresh", "icon": "activity", "action": _refresh_desktop},
		{"separator": true},
		{"id": "size", "label": "Icon size", "icon": "image", "hint": String(OSState.desktop_icon_size).capitalize()},
	]
	for raw in sizes:
		items.append(raw)
	items.append({"id": "hide", "label": "Show desktop icons" if not OSState.desktop_icons_visible else "Hide desktop icons", "icon": "monitor", "checked": OSState.desktop_icons_visible, "action": _toggle_desktop_icons})
	items.append({"separator": true})
	items.append({"id": "display", "label": "Display settings", "icon": "monitor", "action": _launch_and_close.bind("settings")})
	items.append({"id": "personalize", "label": "Personalize", "icon": "image", "action": _launch_and_close.bind("settings")})
	ShellMenu.open_in(self, at, items, 236, "below-left")

func _new_desktop_folder() -> void:
	var parent := OSState.resolve("/Desktop")
	if parent.is_empty():
		return
	var name := "New folder"
	var index := 1
	while parent["children"].has(name.to_lower()):
		index += 1
		name = "New folder (" + str(index) + ")"
	if OSState.make_folder("/Desktop", name):
		OSState.notify("Created " + name + " on the desktop.")
		OSState.save_if_changed()
		_refresh_desktop_icons()

func _refresh_desktop() -> void:
	get_tree().call_group("desktop_icons", "clear_selection")
	_refresh_desktop_icons()
	OSState.notify("Desktop refreshed.")

func _app_for(app_id: String) -> Dictionary:
	for a in OSState.apps:
		if String(a["id"]) == app_id:
			return a
	return {}

func _build_quick_settings() -> void:
	quick_panel = Panel.new()
	quick_panel.add_theme_stylebox_override("panel", Ui.floating(Color(0.078, 0.084, 0.103, 0.96), 14, Color(1, 1, 1, 0.11), 46))
	add_child(quick_panel)
	quick_panel.anchor_left = 1.0
	quick_panel.anchor_right = 1.0
	quick_panel.anchor_top = 1.0
	quick_panel.anchor_bottom = 1.0
	quick_panel.offset_left = -372
	quick_panel.offset_right = -12
	quick_panel.offset_top = -(TASKBAR_H + 392.0)
	quick_panel.offset_bottom = -(TASKBAR_H + 10.0)
	quick_panel.visible = false
	quick_panel.z_index = Z_OVERLAY
	var margin := MarginContainer.new()
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	margin.add_theme_constant_override("margin_left", 16)
	margin.add_theme_constant_override("margin_right", 16)
	margin.add_theme_constant_override("margin_top", 14)
	margin.add_theme_constant_override("margin_bottom", 14)
	quick_panel.add_child(margin)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 10)
	margin.add_child(v)
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 8)
	v.add_child(head)
	var title := Ui.strong("Quick settings", 14, Ui.TEXT)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(title)
	# One way into Settings from this panel: the All settings button below. A
	# second gear in the header just made the choice look like two doors.
	var toggles := HBoxContainer.new()
	toggles.add_theme_constant_override("separation", 8)
	v.add_child(toggles)
	quick_night = _quick_toggle("Night light")
	quick_night.pressed.connect(_on_quick_night)
	toggles.add_child(quick_night)
	quick_notify = _quick_toggle("Notifications")
	quick_notify.pressed.connect(_on_quick_notify)
	toggles.add_child(quick_notify)
	var second := HBoxContainer.new()
	second.add_theme_constant_override("separation", 8)
	v.add_child(second)
	quick_vpn = _quick_toggle("VPN")
	quick_vpn.pressed.connect(_on_quick_vpn)
	second.add_child(quick_vpn)
	quick_network = _quick_toggle("Network")
	quick_network.pressed.connect(_on_quick_network)
	second.add_child(quick_network)
	v.add_child(_quick_slider("Brightness", true))
	v.add_child(_quick_slider("Volume", false))
	quick_status = Ui.label("", 10, Ui.TEXT_FAINT)
	quick_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v.add_child(quick_status)
	var fill := Control.new()
	fill.size_flags_vertical = Control.SIZE_EXPAND_FILL
	fill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_child(fill)
	var foot := HBoxContainer.new()
	foot.add_theme_constant_override("separation", 8)
	v.add_child(foot)
	var all_settings := Ui.flat_button("All settings", 11)
	all_settings.custom_minimum_size = Vector2(0, 32)
	all_settings.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	all_settings.pressed.connect(_open_settings_from_quick)
	foot.add_child(all_settings)
	var tour := Ui.flat_button("First-day tour", 11)
	tour.custom_minimum_size = Vector2(0, 32)
	tour.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tour.pressed.connect(_open_induction_from_quick)
	foot.add_child(tour)
	var lock_now := Ui.flat_button("Lock", 11)
	lock_now.custom_minimum_size = Vector2(72, 32)
	lock_now.pressed.connect(_lock_from_quick)
	foot.add_child(lock_now)
	_sync_quick()

func _quick_toggle(text: String) -> Button:
	var b := Button.new()
	b.text = text
	b.focus_mode = Control.FOCUS_ALL
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	Ui.focus_ring(b, 9)
	b.custom_minimum_size = Vector2(0, 52)
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.add_theme_font_size_override("font_size", 11)
	b.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	return b

func _quick_slider(text: String, is_bright: bool) -> Control:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	var label := Ui.label(text, 11, Ui.TEXT_DIM)
	label.custom_minimum_size = Vector2(72, 0)
	label.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(label)
	var slider := HSlider.new()
	slider.step = 1
	slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	slider.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	slider.custom_minimum_size = Vector2(0, 24)
	var readout := Ui.label("", 11, Ui.TEXT)
	readout.custom_minimum_size = Vector2(42, 0)
	readout.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	readout.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	if is_bright:
		slider.min_value = OSState.MIN_BRIGHTNESS
		slider.max_value = 100
		slider.value = OSState.brightness
		quick_brightness = slider
		quick_brightness_read = readout
		slider.value_changed.connect(_on_quick_brightness.bind(readout))
	else:
		slider.min_value = 0
		slider.max_value = 100
		slider.value = OSState.volume
		quick_volume = slider
		quick_volume_read = readout
		slider.value_changed.connect(_on_quick_volume.bind(readout))
	row.add_child(slider)
	row.add_child(readout)
	return row

func _style_quick_toggle(b: Button, on: bool, tint: Color) -> void:
	if b == null:
		return
	var bg := Color(tint.r, tint.g, tint.b, 0.2) if on else Color(1, 1, 1, 0.05)
	var edge := Color(tint.r, tint.g, tint.b, 0.5) if on else Color(1, 1, 1, 0.08)
	b.add_theme_stylebox_override("normal", Ui.box(bg, 9, edge))
	b.add_theme_stylebox_override("hover", Ui.box(Color(bg.r, bg.g, bg.b, minf(bg.a + 0.07, 1.0)), 9, Color(1, 1, 1, 0.16)))
	b.add_theme_stylebox_override("pressed", Ui.box(Color(bg.r, bg.g, bg.b, minf(bg.a + 0.12, 1.0)), 9, tint))

func _sync_quick() -> void:
	if quick_panel == null:
		return
	_style_quick_toggle(quick_night, OSState.night_light, Ui.WARN)
	_style_quick_toggle(quick_notify, OSState.notifications, Ui.ACCENT)
	_style_quick_toggle(quick_vpn, OSState.vpn_connected, Ui.OK)
	_style_quick_toggle(quick_network, OSState.network_connected, Ui.INFO)
	quick_night.add_theme_color_override("font_color", Ui.TEXT if OSState.night_light else Ui.TEXT_DIM)
	quick_notify.add_theme_color_override("font_color", Ui.TEXT if OSState.notifications else Ui.TEXT_DIM)
	if quick_vpn != null:
		quick_vpn.add_theme_color_override("font_color", Ui.TEXT if OSState.vpn_connected else Ui.TEXT_DIM)
	if quick_network != null:
		quick_network.add_theme_color_override("font_color", Ui.TEXT if OSState.network_connected else Ui.TEXT_DIM)
	if quick_brightness != null:
		quick_brightness.value = OSState.brightness
	if quick_brightness_read != null:
		quick_brightness_read.text = str(OSState.brightness) + "%"
	if quick_volume != null:
		quick_volume.value = OSState.volume
	if quick_volume_read != null:
		quick_volume_read.text = str(OSState.volume) + "%"
	_refresh_quick_status()

# The engagement countdown lives here rather than under the clock, so the
# taskbar keeps to system time and date.
func _refresh_quick_status() -> void:
	if quick_status == null:
		return
	var link := "VPN on" if OSState.vpn_connected else "VPN off"
	if OSState.shift_over():
		quick_status.text = "Shift over  ·  next sign-in starts a new day  ·  " + link
		return
	quick_status.text = "Shift ends in " + OSState.shift_remaining_text() + "  ·  " + OSState.local_ip + "  ·  " + link

func _on_quick_night() -> void:
	OSState.set_night_light(not OSState.night_light)

func _on_quick_notify() -> void:
	OSState.set_notifications(not OSState.notifications)

func _on_quick_vpn() -> void:
	OSState.set_vpn(not OSState.vpn_connected)

func _on_quick_network() -> void:
	OSState.set_network(not OSState.network_connected)

func _on_quick_brightness(value: float, readout: Label) -> void:
	OSState.set_brightness(int(value))
	readout.text = str(int(value)) + "%"

func _on_quick_volume(value: float, readout: Label) -> void:
	OSState.set_volume(int(value))
	readout.text = str(int(value)) + "%"

func _toggle_quick() -> void:
	_set_quick(not _quick_open)

func _set_quick(on: bool) -> void:
	if on:
		_set_start(false)
		_close_task_view()
		if notification_center != null:
			Ui.fade(notification_center, false, 0.98, 1.0)
		if calendar_flyout != null and calendar_flyout.visible:
			calendar_flyout.close()
		ShellMenu.close_all(get_tree())
	_quick_open = on
	if quick_panel != null:
		Ui.fade(quick_panel, on, 0.97, 1.0)
	if on:
		_sync_quick()
	if windows != null:
		windows.set_focus_suspended(on or _start_open)

func _open_settings_from_quick() -> void:
	_set_quick(false)
	_launch_and_close("settings")

func _lock_from_quick() -> void:
	_set_quick(false)
	lock()

func _open_induction_from_quick() -> void:
	_set_quick(false)
	OSState.reopen_induction()
	_show_induction_if_needed()

func _build_notification_center() -> void:
	notification_center = NotificationCenter.new()
	notification_center.name = "Notifications"
	add_child(notification_center)
	notification_center.anchor_left = 1.0
	notification_center.anchor_right = 1.0
	notification_center.anchor_top = 1.0
	notification_center.anchor_bottom = 1.0
	notification_center.offset_left = -392
	notification_center.offset_right = -16
	notification_center.offset_top = -(TASKBAR_H + 452.0)
	notification_center.offset_bottom = -(TASKBAR_H + 10.0)
	notification_center.visible = false
	notification_center.z_index = Z_OVERLAY

func _toggle_notifications() -> void:
	if notification_center == null:
		return
	var on := not notification_center.visible
	if on:
		_set_start(false)
		_set_quick(false)
		_close_task_view()
		if calendar_flyout != null and calendar_flyout.visible:
			calendar_flyout.close()
		ShellMenu.close_all(get_tree())
		OSState.mark_notifications_read()
	Ui.fade(notification_center, on, 0.97, 1.0)

func _on_notifications_changed() -> void:
	_refresh_notification_badge()

func _refresh_notification_badge() -> void:
	if bell_badge == null or bell_badge_label == null:
		return
	var count := OSState.unread_notifications
	bell_badge.visible = count > 0
	bell_badge_label.text = "9+" if count > 9 else str(count)

func _build_induction() -> void:
	induction = Induction.new()
	induction.name = "Induction"
	add_child(induction)
	induction.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	induction.launch_app.connect(_on_induction_launch)
	induction.dismissed.connect(_on_induction_dismissed)
	induction.visible = false
	induction.z_index = Z_INDUCTION

func _show_induction_if_needed() -> void:
	if induction == null:
		return
	if OSState.should_show_induction():
		induction.show_induction()
	else:
		induction.visible = false
	# The two cards share the top-right corner, so showing or hiding one always
	# re-evaluates the other.
	_refresh_onboarding()

func _on_induction_launch(app_id: String) -> void:
	if app_id == "start":
		_set_start(true)
		OSState.induction_step("start")
		return
	launch(app_id)

func _on_induction_dismissed() -> void:
	if induction != null:
		induction.visible = false
	_refresh_onboarding()

func _build_task_view() -> void:
	task_view = TaskView.new()
	task_view.name = "TaskView"
	task_view.setup(windows)
	add_child(task_view)
	task_view.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	task_view.visible = false
	task_view.z_index = Z_TASK_VIEW

func _toggle_task_view() -> void:
	if task_view == null:
		return
	if task_view.visible:
		task_view.close_view()
		return
	_set_start(false)
	_set_quick(false)
	if notification_center != null:
		Ui.fade(notification_center, false, 0.98, 1.0)
	if calendar_flyout != null and calendar_flyout.visible:
		calendar_flyout.close()
	ShellMenu.close_all(get_tree())
	task_view.show_view()

func _close_task_view() -> void:
	if task_view != null:
		task_view.close_view()

func _build_jump_menu() -> void:
	jump_menu = PopupMenu.new()
	jump_menu.add_theme_font_override("font", Ui.font())
	jump_menu.add_theme_font_size_override("font_size", 12)
	jump_menu.add_theme_stylebox_override("panel", Ui.floating(Color(0.078, 0.084, 0.103, 0.97), 8, Color(1, 1, 1, 0.12), 40))
	jump_menu.add_theme_stylebox_override("hover", Ui.box(Color(1, 1, 1, 0.1), 6))
	jump_menu.id_pressed.connect(_on_jump_pressed)
	add_child(jump_menu)

func _open_jump_menu(app_id: String, win) -> void:
	if jump_menu == null:
		return
	jump_menu.clear()
	_jump_actions = []
	var app := _app_for(app_id)
	if app.is_empty():
		return
	var items := _jump_items(app_id)
	if not items.is_empty():
		jump_menu.add_item("Recent", -2)
		jump_menu.set_item_disabled(jump_menu.item_count - 1, true)
		for item in items:
			jump_menu.add_item(String(item["title"]) + "   ·   " + String(item["sub"]), _jump_actions.size())
			_jump_actions.append(item["action"])
		jump_menu.add_separator()
	jump_menu.add_item("Unpin from taskbar" if OSState.is_pinned(app_id) else "Pin to taskbar", _jump_actions.size())
	_jump_actions.append(_toggle_pin.bind(app_id))
	jump_menu.add_separator()
	if win != null and is_instance_valid(win):
		jump_menu.add_item("Close window", _jump_actions.size())
		_jump_actions.append(_close_window.bind(win))
	else:
		jump_menu.add_item("Open " + String(app.get("name", app_id)), _jump_actions.size())
		_jump_actions.append(_launch_and_close.bind(app_id))
	var need := maxf(jump_menu.get_contents_minimum_size().y, 26.0 * float(maxi(jump_menu.item_count, 1)))
	var mp := get_global_mouse_position()
	var at := Vector2i(int(clampf(mp.x - 30.0, 8.0, maxf(size.x - 280.0, 8.0))), int(maxf(size.y - TASKBAR_H - need - 8.0, 8.0)))
	jump_menu.popup(Rect2i(at, Vector2i(280, int(need))))

func _jump_items(app_id: String) -> Array:
	var out: Array = []
	match app_id:
		"explorer":
			for item in _recent_files(4):
				var path := String(item["path"])
				out.append({"title": String(item["name"]), "sub": OSState.parent_path(path), "action": _open_file.bind(path)})
		"notes":
			for note in OSState.notes:
				if out.size() >= 4:
					break
				var id := String(note["id"])
				out.append({"title": String(note["title"]), "sub": "Edited " + String(note.get("updated", "")), "action": _open_note.bind(id)})
		"photos":
			for photo in OSState.photos():
				if out.size() >= 4:
					break
				var path := String(photo.get("path", ""))
				out.append({"title": String(photo.get("name", "")), "sub": OSState.parent_path(path), "action": _open_file.bind(path)})
	return out

func _on_jump_pressed(id: int) -> void:
	if id < 0 or id >= _jump_actions.size():
		return
	var action: Callable = _jump_actions[id]
	action.call()

func _toggle_pin(app_id: String) -> void:
	OSState.set_pinned(app_id, not OSState.is_pinned(app_id))
	OSState.save_game()
	_refresh_taskbar()

func _close_window(win) -> void:
	if is_instance_valid(win):
		windows.close(win)

func _build_start_menu() -> void:
	start_menu = Panel.new()
	# A floating shell surface needs real elevation: a deep, soft shadow and a
	# brighter edge so it reads as its own layer above the window behind it.
	start_menu.add_theme_stylebox_override("panel", Ui.floating(Color(0.078, 0.084, 0.103, 0.965), 14, Color(1, 1, 1, 0.13), 54))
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
	start_menu.z_index = Z_OVERLAY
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
	_start_v = v
	var search := LineEdit.new()
	search.placeholder_text = "Type here to search"
	search.custom_minimum_size = Vector2(0, 34)
	search.add_theme_font_size_override("font_size", 13)
	# The override replaces the theme's stylebox, including its content margins.
	# With zero margins the caret and placeholder were drawn against the top
	# edge and clipped, so the field sets its own padding.
	var search_normal := Ui.box(Color(1, 1, 1, 0.07), 8, Color(1, 1, 1, 0.1))
	search_normal.content_margin_left = 10
	search_normal.content_margin_right = 10
	search_normal.content_margin_top = 7
	search_normal.content_margin_bottom = 7
	var search_focus := Ui.box(Color(1, 1, 1, 0.09), 8, Ui.ACCENT)
	search_focus.content_margin_left = 10
	search_focus.content_margin_right = 10
	search_focus.content_margin_top = 7
	search_focus.content_margin_bottom = 7
	search.add_theme_stylebox_override("normal", search_normal)
	search.add_theme_stylebox_override("focus", search_focus)
	search_box = search
	search.text_submitted.connect(_on_search)
	search.text_changed.connect(_on_search_changed)
	v.add_child(search)
	body_scroll = ScrollContainer.new()
	body_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	v.add_child(body_scroll)
	start_body = VBoxContainer.new()
	start_body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	start_body.add_theme_constant_override("separation", 10)
	body_scroll.add_child(start_body)
	results_scroll = ScrollContainer.new()
	results_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	results_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	results_scroll.visible = false
	v.add_child(results_scroll)
	search_results = VBoxContainer.new()
	search_results.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	search_results.add_theme_constant_override("separation", 4)
	results_scroll.add_child(search_results)
	_fill_start_body()
	var fill := Control.new()
	fill.size_flags_vertical = Control.SIZE_EXPAND_FILL
	fill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_child(fill)
	var foot := HBoxContainer.new()
	foot.add_theme_constant_override("separation", 10)
	v.add_child(foot)
	var profile := Ui.flat_button("", 11)
	profile.custom_minimum_size = Vector2(0, 34)
	profile.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	profile.tooltip_text = "Account options"
	profile.pressed.connect(_open_profile_menu)
	foot.add_child(profile)
	var prow := HBoxContainer.new()
	profile.add_child(prow)
	prow.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	prow.offset_left = 2
	prow.add_theme_constant_override("separation", 8)
	prow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	prow.add_child(UiIcon.new("user", 28, Ui.ACCENT))
	var who := VBoxContainer.new()
	who.add_theme_constant_override("separation", -2)
	who.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	who.mouse_filter = Control.MOUSE_FILTER_IGNORE
	prow.add_child(who)
	var who_name := Ui.label(OSState.user_name, 12, Ui.TEXT)
	who_name.mouse_filter = Control.MOUSE_FILTER_IGNORE
	who.add_child(who_name)
	var who_role := Ui.label(OSState.user_role, 10, Ui.TEXT_DIM)
	who_role.mouse_filter = Control.MOUSE_FILTER_IGNORE
	who.add_child(who_role)
	var power := Button.new()
	power.flat = false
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
	power_button = power
	foot.add_child(power)
	# The footer is added after the body was filled, so the fit that ran there
	# did not know about the profile row or the power button. Re-fit now or the
	# footer spills out under the menu and onto the taskbar.
	_fit_start_menu()

func _app_tile(app: Dictionary, installed: bool) -> Button:
	var b := Button.new()
	b.flat = false
	b.focus_mode = Control.FOCUS_ALL
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	Ui.focus_ring(b, 8)
	b.custom_minimum_size = Vector2(96, 84)
	b.add_theme_stylebox_override("normal", StyleBoxEmpty.new())
	b.add_theme_stylebox_override("hover", Ui.box(Color(1, 1, 1, 0.08), 8))
	b.add_theme_stylebox_override("pressed", Ui.box(Color(1, 1, 1, 0.14), 8))
	b.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	b.tooltip_text = String(app["name"])
	var v := VBoxContainer.new()
	b.add_child(v)
	v.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	v.add_theme_constant_override("separation", 5)
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var ic := UiIcon.new(String(app["icon"]), 28, app["tint"])
	ic.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	v.add_child(ic)
	var l := Ui.label(String(app["name"]), 10, Ui.TEXT if installed else Ui.TEXT_DIM)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	# One line per tile with an ellipsis, so long names never wrap the grid.
	l.autowrap_mode = TextServer.AUTOWRAP_OFF
	l.clip_text = true
	l.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	l.custom_minimum_size = Vector2(88, 0)
	v.add_child(l)
	if installed:
		b.pressed.connect(_launch_and_close.bind(String(app["id"])))
		b.gui_input.connect(_on_tile_input.bind(app))
	else:
		b.pressed.connect(_notify_missing.bind(String(app["name"])))
	return b

# Right-clicking a tile pins or unpins it, and pins can be reordered by dragging
# one tile onto another.
func _on_tile_input(event: InputEvent, app: Dictionary) -> void:
	if not (event is InputEventMouseButton):
		return
	var mb := event as InputEventMouseButton
	if mb.button_index != MOUSE_BUTTON_RIGHT or not mb.pressed:
		return
	var app_id := String(app["id"])
	var pinned: bool = OSState.is_pinned(app_id)
	var items: Array = [
		{"id": "open", "label": "Open", "icon": String(app.get("icon", "folder")), "action": _launch_and_close.bind(app_id)},
		{"separator": true},
		{"id": "pin", "label": "Unpin from Start" if pinned else "Pin to Start", "icon": "pin", "action": _toggle_start_pin.bind(app_id)},
		{"id": "taskbar", "label": "Unpin from taskbar" if OSState.is_pinned(app_id) and OSState.pinned_apps.has(app_id) else "Pin to taskbar", "icon": "pin", "action": _toggle_taskbar_pin.bind(app_id)},
	]
	if OSState.is_pinned(app_id) and OSState.pinned_apps.size() > 1:
		items.append({"id": "left", "label": "Move left", "icon": "chev_left", "action": _move_pin.bind(app_id, -1)})
		items.append({"id": "right", "label": "Move right", "icon": "chev_right", "action": _move_pin.bind(app_id, 1)})
	items.append({"separator": true})
	items.append({"id": "props", "label": "App settings", "icon": "gear", "action": _launch_and_close.bind("settings")})
	ShellMenu.open_in(self, get_global_mouse_position(), items, 226, "below-left")
	get_viewport().set_input_as_handled()

func _toggle_start_pin(app_id: String) -> void:
	OSState.set_pinned(app_id, not OSState.is_pinned(app_id))
	OSState.save_if_changed()
	_refresh_taskbar()
	_fill_start_body()

func _toggle_taskbar_pin(app_id: String) -> void:
	_toggle_pin(app_id)
	_fill_start_body()

func _move_pin(app_id: String, step: int) -> void:
	var index := OSState.pinned_apps.find(app_id)
	if index < 0:
		return
	var target := clampi(index + step, 0, OSState.pinned_apps.size() - 1)
	if target == index:
		return
	OSState.pinned_apps.remove_at(index)
	OSState.pinned_apps.insert(target, app_id)
	OSState.save_if_changed()
	_refresh_taskbar()
	_fill_start_body()

func _fill_start_body() -> void:
	for c in start_body.get_children():
		start_body.remove_child(c)
		c.queue_free()
	if _start_mode == "all":
		_fill_all_apps()
	else:
		_fill_pinned()
	var fill := Control.new()
	fill.size_flags_vertical = Control.SIZE_EXPAND_FILL
	fill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	start_body.add_child(fill)
	_fit_start_menu()

func _fill_pinned() -> void:
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 8)
	start_body.add_child(head)
	var title := Ui.strong("Pinned", 14, Ui.TEXT)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(title)
	var toggle := Ui.flat_button("All apps  >", 12)
	toggle.pressed.connect(_on_all_apps)
	head.add_child(toggle)
	var grid := GridContainer.new()
	grid.columns = 6
	grid.add_theme_constant_override("h_separation", 6)
	grid.add_theme_constant_override("v_separation", 6)
	start_body.add_child(grid)
	var shown := 0
	for pin in OSState.pinned_apps:
		var app := _app_for(String(pin))
		if app.is_empty():
			continue
		grid.add_child(_app_tile(app, true))
		shown += 1
		if shown >= 12:
			break
	if shown == 0:
		start_body.add_child(Ui.label("Nothing pinned yet — right-click any app to pin it here.", 10, Ui.TEXT_FAINT))
	# Recently used applications, before the recent files below them.
	var used := _recent_apps(3)
	if not used.is_empty():
		start_body.add_child(Ui.gap(2))
		start_body.add_child(Ui.strong("Recently used", 12, Ui.TEXT))
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 6)
		start_body.add_child(row)
		for app in used:
			row.add_child(_app_tile(app, true))
	var rhead := HBoxContainer.new()
	rhead.add_theme_constant_override("separation", 8)
	start_body.add_child(rhead)
	var rec := Ui.strong("Recommended", 14, Ui.TEXT)
	rec.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rhead.add_child(rec)
	var more := Ui.flat_button("Show less  ^" if _more_recent else "More  >", 12)
	more.pressed.connect(_on_more)
	rhead.add_child(more)
	var files := _recent_files(8 if _more_recent else 4)
	for item in files:
		start_body.add_child(_recent_row(item))
	if files.is_empty():
		start_body.add_child(Ui.label("Files you open appear here — try File Explorer.", 10, Ui.TEXT_FAINT))

# All apps: alphabetical, grouped by category, with uninstalled entries listed
# separately so an installable app never looks like a broken shortcut.
func _fill_all_apps() -> void:
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 8)
	start_body.add_child(head)
	var title := Ui.strong("All apps", 14, Ui.TEXT)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(title)
	var toggle := Ui.flat_button("<  Back", 12)
	toggle.pressed.connect(_on_all_apps)
	head.add_child(toggle)
	var chips := HBoxContainer.new()
	chips.add_theme_constant_override("separation", 6)
	start_body.add_child(chips)
	for category in _app_categories():
		var chip := Ui.flat_button(String(category), 11)
		chip.custom_minimum_size = Vector2(0, 26)
		var on: bool = String(category) == _start_category
		chip.add_theme_color_override("font_color", Ui.TEXT if on else Ui.TEXT_FAINT)
		chip.add_theme_stylebox_override("normal", Ui.box(Color(Ui.ACCENT.r, Ui.ACCENT.g, Ui.ACCENT.b, 0.16), 7, Color(Ui.ACCENT.r, Ui.ACCENT.g, Ui.ACCENT.b, 0.4)) if on else Ui.box(Color(1, 1, 1, 0.05), 7))
		chip.pressed.connect(_on_category.bind(String(category)))
		chips.add_child(chip)
	var grid := GridContainer.new()
	grid.columns = 6
	grid.add_theme_constant_override("h_separation", 6)
	grid.add_theme_constant_override("v_separation", 6)
	start_body.add_child(grid)
	var apps: Array = []
	for app in OSState.apps:
		if _start_category == "All" or _app_category(app) == _start_category:
			apps.append(app)
	apps.sort_custom(func(a, b): return String(a["name"]).to_lower() < String(b["name"]).to_lower())
	for app in apps:
		grid.add_child(_app_tile(app, true))
	if _start_category == "All" and not OSState.placeholder_apps.is_empty():
		start_body.add_child(Ui.gap(4))
		start_body.add_child(Ui.strong("Not installed", 12, Ui.TEXT_DIM))
		start_body.add_child(Ui.label("Available from the store — open Settings · Installed apps.", 9, Ui.TEXT_FAINT))
		var missing := GridContainer.new()
		missing.columns = 6
		missing.add_theme_constant_override("h_separation", 6)
		missing.add_theme_constant_override("v_separation", 6)
		start_body.add_child(missing)
		for app in OSState.placeholder_apps:
			missing.add_child(_app_tile(app, false))

func _app_categories() -> Array:
	return ["All", "Security", "Analysis", "Productivity", "System"]

func _app_category(app: Dictionary) -> String:
	match String(app.get("id", "")):
		"soc", "netscan", "vulnscan", "logs", "packets", "hashes", "report":
			return "Security"
		"mail", "portal", "taskboard", "chat", "browser":
			return "Productivity"
		"explorer", "terminal", "taskmgr", "compmgmt", "rdp", "settings", "calc", "archive", "photos":
			return "System"
	return "Analysis"

func _on_category(category: String) -> void:
	_start_category = category
	_fill_start_body()

func _recent_apps(limit: int) -> Array:
	var out: Array = []
	if windows == null:
		return out
	for i in range(windows.get_windows().size() - 1, -1, -1):
		var w = windows.get_windows()[i]
		if not is_instance_valid(w):
			continue
		var app := _app_for(String(w.app_id))
		if app.is_empty():
			continue
		var known := false
		for seen in out:
			if String((seen as Dictionary)["id"]) == String(app["id"]):
				known = true
				break
		if known:
			continue
		out.append(app)
		if out.size() >= limit:
			break
	return out

func _fit_start_menu() -> void:
	if start_menu == null or _start_v == null or body_scroll == null or start_body == null:
		return
	# Minimum sizes are only refreshed a frame after the body is rebuilt, so a fit
	# taken straight after switching Pinned <-> All apps would size the card for
	# the rows that were there before: a scrollbar plus dead space under the body.
	# Fit now for a stable frame, then fit again once the new rows are measured.
	_start_fit_token += 1
	var token := _start_fit_token
	_apply_start_menu_fit()
	await get_tree().process_frame
	await get_tree().process_frame
	if token != _start_fit_token or not is_instance_valid(start_menu):
		return
	_apply_start_menu_fit()

func _apply_start_menu_fit() -> void:
	if start_menu == null or _start_v == null or body_scroll == null or start_body == null:
		return
	var scroll: ScrollContainer = body_scroll
	var body: VBoxContainer = start_body
	if not body_scroll.visible and results_scroll != null and results_scroll.visible:
		scroll = results_scroll
		body = search_results
	# The card is the fixed rows (search field, footer) plus the body. The body
	# and the spacer that pushes the footer down both expand, so they are sized
	# separately instead of being read off the card's minimum size.
	var fixed := 0.0
	var visible_count := 0
	for child in _start_v.get_children():
		var c := child as Control
		if c == null or not c.visible:
			continue
		visible_count += 1
		if (c.size_flags_vertical & Control.SIZE_EXPAND) != 0:
			continue
		fixed += c.get_combined_minimum_size().y
	var content := body.get_combined_minimum_size().y
	var gap := float(_start_v.get_theme_constant("separation"))
	# The card's own padding sits outside the column, so it counts too.
	var margins := 0.0
	var frame := start_menu.get_child(0) as MarginContainer
	if frame != null:
		margins = float(frame.get_theme_constant("margin_top") + frame.get_theme_constant("margin_bottom"))
	var need := fixed + content + gap * float(maxi(visible_count - 1, 0)) + margins
	var limit := maxf(size.y - TASKBAR_H - 24.0, 360.0)
	if need <= limit:
		scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
		scroll.custom_minimum_size = Vector2(0, content)
		start_menu.offset_top = -(TASKBAR_H + 10.0 + need)
	else:
		scroll.custom_minimum_size = Vector2.ZERO
		scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
		start_menu.offset_top = -(TASKBAR_H + 10.0 + limit)

func _recent_files(limit: int = 3) -> Array:
	var out: Array = []
	for entry in OSState.recent_files:
		var node := OSState.resolve(String(entry))
		if node.is_empty() or String(node["type"]) != "file":
			continue
		out.append(node)
		if out.size() >= limit:
			break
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

# One entry point for opening a file, so the shell, File Explorer and Start
# search all honour the same file associations and Open With choice.
func _open_file(path: String) -> void:
	_set_start(false)
	OSState.note_file_opened(path)
	open_path(path)

func open_path(path: String) -> void:
	var node := OSState.resolve(path)
	if node.is_empty():
		OSState.notify("That file is no longer there.")
		return
	if String(node["type"]) == "folder":
		windows.open("explorer", {"path": path})
		return
	var ext := path.get_extension().to_lower()
	open_with(path, OSState.file_default(ext))

func open_with(path: String, app_id: String) -> void:
	OSState.note_activity(0.6, 2.0, 0.4, app_id)
	match app_id:
		"photos":
			windows.open("photos", {"path": path})
		"archive":
			windows.open("archive", {"archive": path.get_file()})
		"packets":
			windows.open("packets", {"path": path})
		"logs":
			windows.open("logs", {"path": path})
		"notes":
			windows.open("notes", {"file": path})
		"calc":
			windows.open("calc", {"file": path})
		_:
			windows.open("viewer", {"path": path})

func _open_with_menu(path: String) -> void:
	var ext := path.get_extension().to_lower()
	var items: Array = []
	for id in FileTypes.handlers(ext):
		var app := _app_for(id)
		if id == "viewer":
			app = {"name": "Text Viewer", "icon": "file"}
		if app.is_empty():
			continue
		items.append({
			"id": "ow_" + id,
			"label": String(app.get("name", id)),
			"icon": String(app.get("icon", "file")),
			"checked": OSState.file_default(ext) == id,
			"action": _choose_default_app.bind(path, id),
		})
	if items.is_empty():
		return
	ShellMenu.open_in(self, get_global_mouse_position(), items, 226, "below-left")

func _choose_default_app(path: String, app_id: String) -> void:
	var ext := path.get_extension().to_lower()
	OSState.set_file_default(ext, app_id)
	OSState.notify(ext.to_upper() + " files now open in " + app_id.capitalize() + ".")
	open_with(path, app_id)

func _toggle_start() -> void:
	_set_start(not _start_open)
	if _start_open:
		OSState.induction_step("start")

func _set_start(on: bool) -> void:
	if on:
		_set_quick(false)
		_close_task_view()
		if notification_center != null:
			Ui.fade(notification_center, false, 0.98, 1.0)
		if calendar_flyout != null and calendar_flyout.visible:
			calendar_flyout.close()
	_start_open = on
	if start_menu != null:
		Ui.fade(start_menu, on, 0.97, 1.0)
	if on:
		ShellMenu.close_all(get_tree())
		if search_box != null:
			search_box.grab_focus.call_deferred()
	if windows != null:
		windows.set_focus_suspended(on or _quick_open)

func _on_search(text: String) -> void:
	if text.strip_edges() == "":
		return
	_fill_search(text.strip_edges())
	_set_searching(true)
	if not _search_actions.is_empty():
		_run_result(_search_actions[0])

func _on_search_changed(text: String) -> void:
	if text.strip_edges() == "":
		_set_searching(false)
		return
	_fill_search(text.strip_edges())
	_set_searching(true)

func _set_searching(on: bool) -> void:
	if body_scroll != null:
		body_scroll.visible = not on
	if results_scroll != null:
		results_scroll.visible = on
	_fit_start_menu()

func _fill_search(query: String) -> void:
	for c in search_results.get_children():
		search_results.remove_child(c)
		c.queue_free()
	_search_actions = []
	var needle := query.to_lower()
	var total := 0
	total += _search_apps(needle)
	total += _search_files(needle)
	total += _search_notes(needle)
	total += _search_pages(needle)
	if total == 0:
		search_results.add_child(Ui.label("No results for \"" + query + "\".", 11, Ui.TEXT_DIM))
		search_results.add_child(Ui.label("Search covers apps, files, notes and web pages.", 10, Ui.TEXT_FAINT))

func _search_section(title: String, count: int) -> void:
	if count <= 0:
		return
	var head := HBoxContainer.new()
	search_results.add_child(head)
	var l := Ui.label(title, 10, Ui.TEXT_FAINT)
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(l)
	head.add_child(Ui.label(str(count), 10, Ui.TEXT_FAINT))

func _search_apps(needle: String) -> int:
	var hits: Array = []
	for app in OSState.apps:
		if String(app["name"]).to_lower().contains(needle):
			hits.append(app)
	_search_section("Apps", hits.size())
	for app in hits:
		_result_row(String(app["icon"]), app["tint"], String(app["name"]), "Application", launch.bind(String(app["id"])))
	var misses: Array = []
	for app in OSState.placeholder_apps:
		if String(app["name"]).to_lower().contains(needle):
			misses.append(app)
	_search_section("Not installed", misses.size())
	for app in misses:
		_result_row(String(app["icon"]), Ui.TEXT_FAINT, String(app["name"]), "Not installed on this workstation", _notify_missing.bind(String(app["name"])))
	return hits.size() + misses.size()

func _search_files(needle: String) -> int:
	var hits: Array = []
	for node in OSState.all_files():
		var name := String(node["name"])
		var content := String(node.get("content", ""))
		if name.to_lower().contains(needle) or content.to_lower().contains(needle):
			hits.append(node)
		if hits.size() >= 8:
			break
	_search_section("Files", hits.size())
	for node in hits:
		var path := String(node["path"])
		var icon := _file_result_icon(String(node["name"]))
		_result_row(icon[0], icon[1], String(node["name"]), OSState.parent_path(path).replace("/", "  ›  "), _open_file.bind(path))
	return hits.size()

func _file_result_icon(name: String) -> Array:
	var ext := name.get_extension().to_lower()
	match ext:
		"png", "jpg", "jpeg":
			return ["image", Color("#ff9ad5")]
		"zip":
			return ["archive", Color("#c8b48a")]
		"csv":
			return ["calc", Color("#5cd79a")]
		"json":
			return ["code", Color("#ffc25c")]
		"txt", "log":
			return ["notes", Color("#b2b9c8")]
		"md":
			return ["notes", Color("#8b9dff")]
	return ["file", Color("#b2b9c8")]

func _search_notes(needle: String) -> int:
	var hits: Array = []
	for note in OSState.notes:
		if String(note["title"]).to_lower().contains(needle) or String(note["body"]).to_lower().contains(needle):
			hits.append(note)
		if hits.size() >= 5:
			break
	_search_section("Notes", hits.size())
	for note in hits:
		var id := String(note["id"])
		var preview := String(note["body"]).strip_edges().replace("\n", " ")
		if preview == "":
			preview = "Note · edited " + String(note["updated"])
		_result_row("notes", Color("#ffd98a"), String(note["title"]), preview, _open_note.bind(id))
	return hits.size()

func _search_pages(needle: String) -> int:
	var hits: Array = []
	for url in OSState.web_pages.keys():
		var page: Dictionary = OSState.web_pages[url]
		if String(page.get("title", "")).to_lower().contains(needle) or String(page.get("site", "")).to_lower().contains(needle):
			hits.append([String(url), page])
		if hits.size() >= 5:
			break
	_search_section("Web pages", hits.size())
	for hit in hits:
		var url := String(hit[0])
		var page: Dictionary = hit[1]
		_result_row("browser", Color("#8b9dff"), String(page.get("title", url)), _website_name(String(page.get("site", ""))) + " · " + url, _open_page.bind(url))
	return hits.size()

func _website_name(site: String) -> String:
	return String(OSState.web_site(site).get("name", site))

func _result_row(kind: String, tint: Color, title: String, sub: String, action: Callable) -> void:
	var b := Ui.flat_button("", 12)
	b.custom_minimum_size = Vector2(0, 38)
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.pressed.connect(_run_result.bind(action))
	var row := HBoxContainer.new()
	b.add_child(row)
	row.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	row.offset_left = 6
	row.offset_right = -6
	row.add_theme_constant_override("separation", 10)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(UiIcon.new(kind, 16, tint))
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", -3)
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(v)
	var t := Ui.label(title, 11, Ui.TEXT)
	t.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_child(t)
	var s := Ui.label(sub, 9, Ui.TEXT_FAINT)
	s.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	s.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_child(s)
	search_results.add_child(b)
	_search_actions.append(action)

func _run_result(action: Callable) -> void:
	_set_start(false)
	action.call()

func _open_note(id: String) -> void:
	windows.open("notes", {"note": id})

func _open_page(url: String) -> void:
	windows.open("browser", {"page": url})

func _notify_missing(name: String) -> void:
	OSState.notify(name + " isn't installed yet.")

func _on_all_apps() -> void:
	_all_apps = _start_mode != "all"
	_start_mode = "all" if _all_apps else "pinned"
	_fill_start_body()

func _on_more() -> void:
	_more_recent = not _more_recent
	_fill_start_body()

# Global shortcuts, kept in one place so the shell, not each app, owns them.
func _global_shortcut(event: InputEventKey) -> bool:
	var meta: bool = event.meta_pressed or event.ctrl_pressed and event.alt_pressed
	if not meta:
		return false
	match event.keycode:
		KEY_E:
			_launch_and_close("explorer")
			return true
		KEY_D:
			_show_desktop_all()
			return true
		KEY_L:
			lock()
			return true
		KEY_I:
			_launch_and_close("settings")
			return true
		KEY_R:
			_open_run_dialog()
			return true
	return false

func _open_run_dialog() -> void:
	_set_start(false)
	var dialog := TextPromptDialog.ask(self, "Run", "Type the name of a program, folder or document.", "", "OK")
	if dialog != null:
		dialog.answered.connect(_on_run_submitted)

func _on_run_submitted(text: String) -> void:
	var command := text.strip_edges().to_lower()
	if command == "":
		return
	var target := ""
	match command:
		"cmd", "powershell", "powershell.exe", "cmd.exe", "terminal":
			target = "terminal"
		"taskmgr", "taskmgr.exe":
			target = "taskmgr"
		"control", "control.exe", "settings":
			target = "settings"
		"explorer", "explorer.exe":
			target = "explorer"
		"notepad", "notepad.exe":
			target = "notes"
		"calc", "calc.exe":
			target = "calc"
		"ncpa.cpl":
			windows.open("settings")
			OSState.notify("Network settings are under Settings · Network & internet.")
			return
		"services.msc":
			var win = windows.open("taskmgr")
			if win != null:
				win.content.show_tab.call_deferred("services")
			return
	if target == "":
		var node := OSState.resolve("/" + text.strip_edges().trim_prefix("/"))
		if not node.is_empty():
			open_path(String(node["path"]))
			return
		OSState.notify("VANTA cannot find \"" + text.strip_edges() + "\". Check the name and try again.")
		return
	_launch_and_close(target)

func _build_calendar_flyout() -> void:
	calendar_flyout = CalendarFlyout.new()
	calendar_flyout.name = "Calendar"
	add_child(calendar_flyout)
	calendar_flyout.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

func _toggle_calendar() -> void:
	if calendar_flyout == null:
		return
	if calendar_flyout.visible:
		calendar_flyout.close()
		return
	_set_start(false)
	_set_quick(false)
	_close_task_view()
	if notification_center != null:
		notification_center.visible = false
	ShellMenu.close_all(get_tree())
	calendar_flyout.open(clock_button, self)

# Profile menu: account picture, settings, switch user, lock, sign out.
func _open_profile_menu() -> void:
	var items: Array = [
		{"id": "account", "label": OSState.user_name, "icon": "user", "hint": OSState.username},
		{"separator": true},
		{"id": "settings", "label": "Account settings", "icon": "gear", "action": _launch_and_close.bind("settings")},
		{"id": "switch", "label": "Switch user", "icon": "user", "action": _switch_user},
		{"id": "lock", "label": "Lock", "icon": "monitor", "action": lock},
		{"id": "signout", "label": "Sign out", "icon": "terminal", "action": _sign_out},
	]
	ShellMenu.open_in(self, power_button.get_global_rect().position + Vector2(0.0, -6.0) - get_global_rect().position, items, 226, "above-right")

func _switch_user() -> void:
	_set_start(false)
	var dialog := ConfirmDialog.ask(self, "Switch user", "Your session is saved. The next sign-in continues from here.", "Switch user", false)
	if dialog != null:
		dialog.answered.connect(_on_sign_out_answered)

func _open_power_menu() -> void:
	if power_button == null:
		return
	var items: Array = [
		{"id": "lock", "label": "Lock", "icon": "user", "action": lock},
		{"id": "sleep", "label": "Sleep", "icon": "clock", "action": _sleep},
		{"id": "signout", "label": "Sign out", "icon": "terminal", "action": _sign_out},
		{"separator": true},
		{"id": "shutdown", "label": "Shut down", "icon": "power", "tint": Ui.DANGER, "action": _shut_down},
	]
	power_menu = ShellMenu.open_for(self, power_button, items, 200, "above-right")

func _on_power() -> void:
	# The power button lives in the Start menu footer. Closing the menu here
	# would take the button away with it, so the menu stays open behind the
	# flyout and the button keeps toggling it.
	if power_menu != null and is_instance_valid(power_menu) and power_menu.visible:
		power_menu.close()
		return
	if not _start_open:
		_set_start(true)
	_open_power_menu()

func _sign_out() -> void:
	var dialog := ConfirmDialog.ask(self, "Sign out", "Your session is saved before you leave the workstation.", "Sign out", true)
	if dialog != null:
		dialog.answered.connect(_on_sign_out_answered)

func _on_sign_out_answered(ok: bool) -> void:
	if not ok:
		return
	OSState.save_game()
	get_tree().change_scene_to_file("res://src/shell/menu.tscn")

func _shut_down() -> void:
	var dialog := ConfirmDialog.ask(self, "Shut down", "Your session is saved, then VANTA closes.", "Shut down", true)
	if dialog != null:
		dialog.answered.connect(_on_shut_down_answered)

func _on_shut_down_answered(ok: bool) -> void:
	if not ok:
		return
	OSState.save_game()
	get_tree().quit()

func _sleep() -> void:
	_set_start(false)
	_set_quick(false)
	if lock_layer != null:
		return
	if _sleep_layer != null:
		return
	OSState.save_game()
	_sleep_layer = Control.new()
	_sleep_layer.mouse_filter = Control.MOUSE_FILTER_STOP
	_sleep_layer.z_index = 600
	add_child(_sleep_layer)
	_sleep_layer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var bg := ColorRect.new()
	bg.color = Color(0.012, 0.014, 0.018, 1.0)
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_sleep_layer.add_child(bg)
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var v := VBoxContainer.new()
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	v.add_theme_constant_override("separation", 6)
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_sleep_layer.add_child(v)
	v.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var title := Ui.label("Sleeping", 26, Ui.TEXT_DIM)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_child(title)
	var hint := Ui.label("Press any key or click to wake", 11, Ui.TEXT_FAINT)
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hint.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_child(hint)

func _wake() -> void:
	if _sleep_layer == null:
		return
	_sleep_layer.queue_free()
	_sleep_layer = null
	lock()

func _launch_and_close(app_id: String) -> void:
	_set_start(false)
	launch(app_id)

func launch(app_id: String) -> void:
	OSState.note_activity(1.4, 3.0, 0.6, app_id)
	match app_id:
		"thispc":
			windows.open("explorer", {"path": "/"})
		"bin":
			windows.open("explorer", {"path": "/Recycle Bin"})
		"userfolder":
			windows.open("explorer", {"path": "/Documents"})
		"taskmgr":
			windows.open("taskmgr")
		"settings":
			windows.open("settings")
		"explorer", "soc", "settings", "terminal", "taskmgr", "mail", "portal", "taskboard", "chat", "netscan", "packets", "vulnscan", "logs", "hashes", "report", "career", "browser", "notes", "calc", "photos", "archive", "compmgmt", "rdp", "pdf", "learning":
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
	toasts.z_index = Z_TOASTS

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

# The desktop's selection box. It starts on empty wallpaper, follows the mouse
# and selects every shortcut it touches on release.
func _build_marquee() -> void:
	_marquee = Panel.new()
	_marquee.name = "DesktopMarquee"
	_marquee.add_theme_stylebox_override("panel", Ui.box(Color(Ui.ACCENT.r, Ui.ACCENT.g, Ui.ACCENT.b, 0.12), 0, Color(Ui.ACCENT.r, Ui.ACCENT.g, Ui.ACCENT.b, 0.7), 1))
	_marquee.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_marquee.z_index = 5
	_marquee.visible = false
	add_child(_marquee)


# True only for a point on the wallpaper: no window, no shell flyout and no
# desktop shortcut under it.
func _desktop_clickable(mp: Vector2) -> bool:
	if windows == null or not windows.available_rect().has_point(mp):
		return false
	if _over_shell(mp):
		return false
	for w in windows.get_windows():
		if is_instance_valid(w) and w.visible and w.get_global_rect().has_point(mp):
			return false
	if desktop_icons != null and desktop_icons.visible:
		for node in desktop_icons.get_children():
			var ic := node as DesktopIcon
			if ic != null and ic.get_global_rect().has_point(mp):
				return false
	return true

func _marquee_rect(now: Vector2) -> Rect2:
	# The shell fills the viewport from (0, 0), so a canvas point and a point
	# relative to this control are the same pair of numbers.
	var rect := Rect2(_marquee_origin, now - _marquee_origin).abs()
	var limit := Vector2(size.x, size.y - TASKBAR_H)
	rect.position = rect.position.clamp(Vector2.ZERO, limit)
	rect.size = rect.size.min(limit - rect.position)
	return rect

func _update_marquee(now: Vector2) -> void:
	var rect := _marquee_rect(now)
	_marquee.position = rect.position
	_marquee.size = rect.size
	_marquee.visible = rect.size.x > 4.0 or rect.size.y > 4.0

func _finish_marquee(now: Vector2) -> void:
	var rect := _marquee_rect(now)
	_marquee.visible = false
	if rect.size.x < 4.0 and rect.size.y < 4.0:
		return
	if desktop_icons == null:
		return
	for node in desktop_icons.get_children():
		var ic := node as DesktopIcon
		if ic == null:
			continue
		ic.set_selected(rect.intersects(ic.get_global_rect()))

func _input(event: InputEvent) -> void:
	if event is InputEventKey:
		Ui.keyboard_nav = true
	elif event is InputEventMouseButton or event is InputEventMouseMotion:
		Ui.keyboard_nav = false
	if _sleep_layer != null:
		if (event is InputEventKey and event.pressed and not event.echo) or (event is InputEventMouseButton and event.pressed):
			_wake()
			get_viewport().set_input_as_handled()
		return
	# The box is driven here, before the GUI, because a motion event over an
	# icon is consumed by that icon and would stop updating the rectangle. The
	# event's own position is used because that is the point the player clicked.
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		var box_click := event as InputEventMouseButton
		if box_click.pressed:
			var tree := get_tree()
			var blocked := not tree.get_nodes_in_group("modal").is_empty() or not tree.get_nodes_in_group("lock_screen").is_empty()
			if not blocked and _desktop_clickable(box_click.position):
				_marquee_origin = box_click.position
				_marquee_on = true
				if _marquee != null:
					_marquee.visible = false
		elif _marquee_on:
			_finish_marquee(box_click.position)
	elif event is InputEventMouseMotion and _marquee_on:
		_update_marquee((event as InputEventMouseMotion).position)
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
		get_tree().call_group("desktop_icons", "clear_selection")
		if windows != null and _desktop_clickable(get_global_mouse_position()):
			windows.deactivate()
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_RIGHT and event.pressed:
		_open_desktop_at()
		return
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_ESCAPE:
		get_tree().call_group("desktop_icons", "clear_selection")
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_L and (event.ctrl_pressed or event.meta_pressed):
		var active = windows.get_active() if windows != null else null
		if active == null or String(active.app_id) != "terminal":
			if lock_layer == null:
				lock()
			get_viewport().set_input_as_handled()
			return
	_idle = 0.0
	if event is InputEventKey and event.pressed and not event.echo and lock_layer == null and _sleep_layer == null:
		if _global_shortcut(event):
			get_viewport().set_input_as_handled()
			return
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_TAB and (event.meta_pressed or (event.ctrl_pressed and event.alt_pressed)):
			_toggle_task_view()
			get_viewport().set_input_as_handled()
			return
		if event.keycode == KEY_TAB and event.alt_pressed and windows != null:
			windows.cycle_windows(-1 if event.shift_pressed else 1)
			get_viewport().set_input_as_handled()
			return
		# Pinned apps are the taskbar's fixed order, so the digit means the same
		# thing before and after their windows exist.
		if event.alt_pressed and not event.ctrl_pressed and event.keycode >= KEY_1 and event.keycode <= KEY_9:
			var slot := int(event.keycode - KEY_1)
			if slot < OSState.pinned_apps.size():
				_open_pinned(String(OSState.pinned_apps[slot]))
				get_viewport().set_input_as_handled()
				return
		if event.keycode == KEY_ESCAPE and event.ctrl_pressed and event.shift_pressed:
			_launch_and_close("taskmgr")
			get_viewport().set_input_as_handled()
			return
		if event.ctrl_pressed and event.alt_pressed and (event.keycode == KEY_LEFT or event.keycode == KEY_RIGHT):
			if windows != null:
				var step := -1 if event.keycode == KEY_LEFT else 1
				windows.switch_desktop(int(windows.current_desktop) + step)
			get_viewport().set_input_as_handled()
			return
		if event.keycode == KEY_ESCAPE and task_view != null and task_view.visible:
			task_view.close_view()
			get_viewport().set_input_as_handled()
			return
	if notification_center != null and notification_center.visible:
		if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
			var mp := get_global_mouse_position()
			if not notification_center.get_global_rect().has_point(mp) and not bell_button.get_global_rect().has_point(mp):
				notification_center.visible = false
	if not (_start_open or _quick_open):
		return
	if event is InputEventKey and event.pressed and event.keycode == KEY_ESCAPE:
		_set_start(false)
		_set_quick(false)
		return
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		var mp := get_global_mouse_position()
		if _start_open:
			if start_menu.get_global_rect().has_point(mp) or start_button.get_global_rect().has_point(mp):
				return
			_set_start(false)
		if _quick_open:
			if quick_panel.get_global_rect().has_point(mp) or tray_button.get_global_rect().has_point(mp):
				return
			_set_quick(false)

func _open_desktop_at() -> void:
	var mp := get_global_mouse_position()
	if windows == null or not windows.available_rect().has_point(mp):
		return
	if _over_shell(mp):
		return
	for w in windows.get_windows():
		if is_instance_valid(w) and w.visible and w.get_global_rect().has_point(mp):
			return
	_open_desktop_menu(mp)
	get_viewport().set_input_as_handled()

func _over_shell(mp: Vector2) -> bool:
	if mp.y >= size.y - TASKBAR_H:
		return true
	if task_view != null and task_view.visible:
		return true
	for c in [start_menu, quick_panel, notification_center, calendar_flyout]:
		if c is Control and is_instance_valid(c) and (c as Control).visible and (c as Control).get_global_rect().has_point(mp):
			return true
	for raw in get_tree().get_nodes_in_group("shell_menu"):
		if raw is ShellMenu and (raw as ShellMenu).visible:
			return true
	return false

func _build_display_layer() -> void:
	display_dim = ColorRect.new()
	display_dim.color = Color(0, 0, 0, 0)
	display_dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	display_dim.z_index = Z_DISPLAY
	add_child(display_dim)
	display_dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	display_warm = ColorRect.new()
	display_warm.color = Color(1.0, 0.78, 0.5, 0)
	display_warm.mouse_filter = Control.MOUSE_FILTER_IGNORE
	display_warm.z_index = Z_DISPLAY + 1
	add_child(display_warm)
	display_warm.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

func _apply_display() -> void:
	_sync_quick()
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
	_set_quick(false)
	if notification_center != null:
		notification_center.visible = false
	_close_task_view()
	if induction != null:
		induction.visible = false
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
		_show_shift_summary()
		return
	if lock_layer != null:
		lock_layer.queue_free()
		lock_layer = null
	_idle = 0.0
	_show_induction_if_needed()

func _on_shift_ended() -> void:
	OSState.save_game()
	Audio.play("end")
	lock(true)

# The shift used to end by dropping the player back on the launcher with no
# account of what they had done. Signing in after 17:00 now lands on this card
# first; the launcher is one click behind it.
func _show_shift_summary() -> void:
	if _shift_summary != null and is_instance_valid(_shift_summary):
		return
	if lock_layer != null:
		lock_layer.queue_free()
		lock_layer = null
	_shift_summary = ShiftSummary.new()
	_shift_summary.name = "ShiftSummary"
	add_child(_shift_summary)
	_shift_summary.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_shift_summary.closed.connect(_leave_shift)
	_shift_summary.setup()

func _leave_shift() -> void:
	get_tree().change_scene_to_file("res://src/shell/menu.tscn")

func _process(delta: float) -> void:
	if lock_layer == null:
		if _sleep_layer == null:
			_idle += delta
			OSState.tick_jobs(delta)
			OSState.tick_activity(delta)
			# Sandbox has no shift and no idle lock: an experiment should not be
			# interrupted by the engagement's clock.
			if _idle >= IDLE_LOCK_SECONDS and not OSState.is_sandbox():
				lock()
	if not OSState.is_sandbox():
		OSState.tick_shift(delta)

# Learning Mode opens its guide once, the way a real machine would open the
# manual it shipped with. Closing it is remembered per save.
# --- First ten minutes and welcome back ----------------------------------
# One floating card, computed from machine state. The checklist cannot be
# ticked by clicking it, and dismissing it is remembered in the save.
func _build_onboarding() -> void:
	onboarding_card = PanelContainer.new()
	onboarding_card.name = "GettingStarted"
	onboarding_card.z_index = Z_OVERLAY
	onboarding_card.add_theme_stylebox_override("panel", Ui.floating(Color(0.078, 0.084, 0.103, 0.975), 12, Color(1, 1, 1, 0.14), 30))
	onboarding_card.custom_minimum_size = Vector2(344, 0)
	onboarding_card.anchor_left = 1.0
	onboarding_card.anchor_right = 1.0
	onboarding_card.offset_left = -376.0
	onboarding_card.offset_right = -32.0
	onboarding_card.offset_top = 96.0
	onboarding_card.visible = false
	add_child(onboarding_card)
	_refresh_onboarding()

func _refresh_onboarding() -> void:
	if onboarding_card == null or not is_instance_valid(onboarding_card):
		return
	for c in onboarding_card.get_children():
		onboarding_card.remove_child(c)
		c.queue_free()
	var progress := OSState.onboarding_progress()
	var resuming := OSState.resumed and not _welcome_closed
	# The induction card occupies the same top-right corner. Drawing this card
	# over it hid the induction's close button, so a click meant for "✕" landed
	# here and the first-day card looked impossible to dismiss.
	var induction_open := induction != null and is_instance_valid(induction) and induction.visible
	var guiding := not OSState.onboarding_dismissed() and not bool(progress["complete"]) and not induction_open
	onboarding_card.visible = (resuming or guiding) and not induction_open
	if not onboarding_card.visible:
		return
	var margin := MarginContainer.new()
	margin.add_theme_constant_override("margin_left", 16)
	margin.add_theme_constant_override("margin_right", 16)
	margin.add_theme_constant_override("margin_top", 14)
	margin.add_theme_constant_override("margin_bottom", 14)
	onboarding_card.add_child(margin)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 6)
	margin.add_child(v)
	if resuming:
		v.add_child(Ui.label("Welcome back", 13, Ui.TEXT))
		var counts := OSState.mission_counts()
		v.add_child(Ui.label("Shift " + str(OSState.shift_day) + " · " + OSState.shift_clock_text() + " · " + OSState.career_title(), 10, Ui.TEXT_DIM))
		v.add_child(Ui.label("%d of %d objectives · %d evidence · %d window(s) restored" % [int(counts["done"]), int(counts["total"]), int(counts["evidence"]), OSState.window_session.size()], 10, Ui.TEXT_DIM))
		var resume_button := Ui.flat_button("Pick up where I left off", 10)
		resume_button.pressed.connect(_dismiss_welcome)
		v.add_child(resume_button)
		if guiding:
			v.add_child(Ui.gap(4))
	if guiding:
		v.add_child(Ui.label("Your first ten minutes", 12, Ui.TEXT))
		v.add_child(Ui.label("%d of %d done" % [int(progress["done"]), int(progress["total"])], 9, Ui.TEXT_FAINT))
		for raw in OSState.onboarding_steps():
			var step: Dictionary = raw
			var done := bool(step["done"])
			var row := HBoxContainer.new()
			row.add_theme_constant_override("separation", 8)
			v.add_child(row)
			var mark := Ui.icon("dot", 8, Ui.OK if done else Ui.TEXT_FAINT)
			mark.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
			row.add_child(mark)
			var text := VBoxContainer.new()
			text.add_theme_constant_override("separation", 0)
			text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			row.add_child(text)
			text.add_child(Ui.label(String(step["title"]), 10, Ui.TEXT if done else Ui.TEXT_DIM))
			text.add_child(Ui.label(String(step["hint"]), 9, Ui.TEXT_FAINT))
		var hide := Ui.flat_button("Hide this list", 9)
		hide.pressed.connect(_dismiss_onboarding)
		v.add_child(hide)

func _dismiss_welcome() -> void:
	_welcome_closed = true
	_refresh_onboarding()

func _dismiss_onboarding() -> void:
	OSState.dismiss_onboarding()
	_refresh_onboarding()

func _maybe_open_learning_guide() -> void:
	if not OSState.is_learning() or OSState.learning_intro_seen():
		return
	OSState.mark_learning_intro()
	if windows != null:
		windows.open("learning")

func _on_mode_changed(_mode: String) -> void:
	if windows == null:
		return
	_refresh_taskbar()
	_refresh_desktop_icons()

# A snapshot restore or reset replaces the machine under the shell. Windows and
# desktop icons belong to the old one, so they are rebuilt against the new state.
func _on_environment_reset() -> void:
	if windows == null:
		return
	windows.close_all()
	windows.set_desktops(OSState.desktop_names, OSState.desktop_index)
	_refresh_desktop_icons()
	_refresh_taskbar()
	_apply_display()
	_refresh_notification_badge()
	if OSState.is_learning():
		_maybe_open_learning_guide()

func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST:
		OSState.save_game()
		get_tree().quit()
