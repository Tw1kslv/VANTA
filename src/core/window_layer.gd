class_name WindowLayer
extends Control

signal windows_changed

const TASKBAR := 56.0
const SNAP_EDGE := 34.0
const SNAP_CORNER := 190.0

var desktops: Array = ["Desktop 1"]
var current_desktop := 0

const Z_BASE := 20
const Z_MAX := 90

var _windows: Array = []
var _active = null
var _z := Z_BASE
var _cascade := 0
var _next_pid := 2000

var _drag = null
var _drag_offset := Vector2.ZERO
var _snap_hint := ""
var _resize = null
var _resize_origin := Vector2.ZERO
var _resize_base := Vector2.ZERO
var _resize_base_pos := Vector2.ZERO
var _resize_mode := "br"
var _snap_flyout: SnapFlyout = null
var _preview: Panel = null
var _focus_suspended := false

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_to_group("window_layer")
	_preview = Panel.new()
	_preview.add_theme_stylebox_override("panel", Ui.box(Color(0.37, 0.78, 1.0, 0.09), 8, Color(0.37, 0.78, 1.0, 0.45), 2, 14))
	_preview.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_preview.z_index = 10
	_preview.visible = false
	add_child(_preview)

func get_windows() -> Array:
	return _windows.duplicate()

func get_active():
	return _active

# Clicking the desktop leaves no window focused, the way a real shell behaves:
# the window stays open and running, it just stops reading as the current one.
func deactivate() -> void:
	if _active == null or not is_instance_valid(_active):
		_active = null
		return
	_active.set_active(false)
	_active = null
	windows_changed.emit()

func get_windows_on(desktop: int) -> Array:
	var out: Array = []
	for w in _windows:
		if is_instance_valid(w) and w.desktop == desktop:
			out.append(w)
	return out

func desktop_count() -> int:
	return desktops.size()

func set_desktops(names: Array, index: int) -> void:
	desktops = []
	for raw in names:
		var name := String(raw).strip_edges()
		if name != "":
			desktops.append(name)
		if desktops.size() >= 6:
			break
	if desktops.is_empty():
		desktops = ["Desktop 1"]
	current_desktop = clampi(index, 0, desktops.size() - 1)

func switch_desktop(index: int) -> void:
	if index < 0 or index >= desktops.size():
		return
	current_desktop = index
	for w in _windows:
		if not is_instance_valid(w):
			continue
		w.visible = not w.minimized and w.desktop == index
	_pick_active()
	windows_changed.emit()

func add_desktop() -> int:
	if desktops.size() >= 6:
		return current_desktop
	desktops.append("Desktop %d" % (desktops.size() + 1))
	switch_desktop(desktops.size() - 1)
	return current_desktop

func move_window_to_desktop(win, index: int) -> void:
	if win == null or not is_instance_valid(win):
		return
	if index < 0 or index >= desktops.size():
		return
	win.desktop = index
	win.visible = not win.minimized and index == current_desktop
	if index == current_desktop:
		_raise(win)
		if _active != null and _active != win and is_instance_valid(_active):
			_active.set_active(false)
		_active = win
		win.set_active(true)
	_pick_active()
	windows_changed.emit()

func _raise(win) -> void:
	if _z >= Z_MAX:
		_z = Z_BASE
		for w in _windows:
			if is_instance_valid(w):
				_z += 1
				w.z_index = _z
	_z += 1
	win.z_index = _z

func remove_desktop(index: int) -> bool:
	if desktops.size() <= 1:
		return false
	if index < 0 or index >= desktops.size():
		return false
	var fallback := maxi(index - 1, 0)
	desktops.remove_at(index)
	for w in _windows:
		if not is_instance_valid(w):
			continue
		if int(w.desktop) == index:
			w.desktop = fallback
		elif int(w.desktop) > index:
			w.desktop = int(w.desktop) - 1
	if current_desktop > index:
		current_desktop -= 1
	elif current_desktop == index:
		current_desktop = clampi(fallback, 0, desktops.size() - 1)
	current_desktop = clampi(current_desktop, 0, desktops.size() - 1)
	for w in _windows:
		if is_instance_valid(w):
			w.visible = not w.minimized and int(w.desktop) == current_desktop
	_pick_active()
	windows_changed.emit()
	return true

func set_focus_suspended(on: bool) -> void:
	_focus_suspended = on

func available_rect() -> Rect2:
	return Rect2(Vector2.ZERO, size - Vector2(0, TASKBAR))

func open(app_id: String, args: Dictionary = {}):
	var app := _describe(app_id)
	if app.is_empty():
		OSState.notify("That application isn't available yet.")
		return null
	if not OSState.can_launch_app(app_id):
		OSState.notify(OSState.last_denial if OSState.last_denial != "" else "Access is denied.")
		return null
	# The same app asked for with the same arguments focuses what is already
	# open instead of stacking a duplicate. Entering Learning Mode opens the
	# guide automatically, so opening it again from Start used to leave two
	# identical windows on top of each other.
	for existing in _windows:
		if not is_instance_valid(existing) or String(existing.app_id) != app_id:
			continue
		var prior: Dictionary = existing.open_args if typeof(existing.open_args) == TYPE_DICTIONARY else {}
		if prior == args:
			if int(existing.desktop) != current_desktop:
				switch_desktop(int(existing.desktop))
			restore(existing)
			bring_to_front(existing)
			return existing
	var content = _make_content(app_id, args)
	if content == null:
		OSState.notify("That application isn't available yet.")
		return null
	var win := VantaWindow.new()
	win.layer = self
	win.pid = _next_pid
	_next_pid += 1
	win.focus_requested.connect(bring_to_front)
	win.minimize_requested.connect(_on_minimize)
	win.closed.connect(_on_close)
	win.configure(app, content)
	win.open_args = args.duplicate(true)
	win.desktop = current_desktop
	add_child(win)
	var target: Vector2 = app["size"]
	target.x = minf(target.x, maxf(640.0, size.x - 120.0))
	target.y = minf(target.y, maxf(420.0, size.y - TASKBAR - 100.0))
	win.size = target
	var step := 24.0 * float(_cascade)
	_cascade = (_cascade + 1) % 7
	var area := available_rect().size
	var spot := (area - target) * 0.5 + Vector2(step, step * 0.6)
	win.position = spot.clamp(Vector2(16, 16), (area - target).max(Vector2(16, 16)))
	_windows.append(win)
	bring_to_front(win)
	win.animate_open()
	OSState.note_app_opened(app_id)
	windows_changed.emit()
	match app_id:
		"portal":
			OSState.induction_step("portal")
		"taskboard":
			OSState.induction_step("taskboard")
		"report":
			OSState.induction_step("report")
	return win

# File associations live on the window layer so every app can hand a path to
# the same opener instead of deciding for itself what a .pcap is.
func open_file(path: String) -> void:
	open_file_with(path, OSState.file_default(path.get_extension().to_lower()))

func open_file_with(path: String, app_id: String) -> void:
	var node := OSState.resolve(path)
	if node.is_empty():
		OSState.notify("That file is no longer in the file system.")
		return
	if String(node["type"]) == "folder":
		open("explorer", {"path": path})
		return
	OSState.note_activity(0.5, 2.5, 0.3, app_id)
	match app_id:
		"photos":
			open("photos", {"path": path})
		"archive":
			open("archive", {"archive": path.get_file()})
		"packets":
			open("packets", {"path": path})
		"logs":
			open("logs", {"path": path})
		"notes":
			open("notes", {"file": path})
		"calc":
			open("calc", {"file": path})
		"pdf":
			open("pdf", {"path": path})
		"browser":
			open("browser", {"path": path})
		"terminal":
			# Scripts open in the shell that would run them, printed with their
			# path so the file is visible without executing it.
			var term = open("terminal")
			if term != null and is_instance_valid(term) and term.content != null:
				term.content.call("run", "cat \"" + path + "\"")
		_:
			open("viewer", {"path": path})

func _describe(app_id: String) -> Dictionary:
	for a in OSState.apps:
		if String(a["id"]) == app_id:
			return a
	if app_id == "viewer":
		return {"id": "viewer", "name": "Text Viewer", "icon": "file", "tint": Color("#b2b9c8"), "size": Vector2i(920, 620)}
	return {}

func _make_content(app_id: String, args: Dictionary):
	match app_id:
		"explorer":
			var e = load("res://src/apps/file_explorer.gd").new()
			e.initial_path = String(args.get("path", "/"))
			return e
		"soc":
			return load("res://src/apps/soc_sentinel.gd").new()
		"casefile":
			return load("res://src/apps/casefile.gd").new()
		"cloud":
			return load("res://src/apps/cloud.gd").new()
		"settings":
			return load("res://src/apps/settings.gd").new()
		"notes":
			var nt = load("res://src/apps/notes.gd").new()
			nt.initial_note = String(args.get("note", ""))
			nt.initial_file = String(args.get("file", ""))
			return nt
		"calc":
			return load("res://src/apps/calculator.gd").new()
		"photos":
			var ph = load("res://src/apps/photos.gd").new()
			ph.initial_path = String(args.get("path", ""))
			return ph
		"archive":
			var am = load("res://src/apps/archive_manager.gd").new()
			am.initial_archive = String(args.get("archive", ""))
			return am
		"terminal":
			var term = load("res://src/apps/terminal.gd").new()
			term.initial_input = String(args.get("command", ""))
			return term
		"taskmgr":
			return load("res://src/apps/task_manager.gd").new()
		"compmgmt":
			return load("res://src/apps/computer_management.gd").new()
		"rdp":
			var rdp = load("res://src/apps/remote_desktop.gd").new()
			rdp.initial_ip = String(args.get("ip", ""))
			return rdp
		"learning":
			return load("res://src/apps/learning_guide.gd").new()
		"mail":
			return load("res://src/apps/mail.gd").new()
		"portal":
			return load("res://src/apps/company_portal.gd").new()
		"taskboard":
			return load("res://src/apps/task_board.gd").new()
		"chat":
			return load("res://src/apps/team_chat.gd").new()
		"netscan":
			return load("res://src/apps/network_scanner.gd").new()
		"packets":
			var pa = load("res://src/apps/packet_analyzer.gd").new()
			pa.capture_path = String(args.get("path", ""))
			pa.initial_filter = String(args.get("query", ""))
			return pa
		"vulnscan":
			return load("res://src/apps/vuln_scanner.gd").new()
		"logs":
			var la = load("res://src/apps/log_analyzer.gd").new()
			la.log_path = String(args.get("path", ""))
			la.initial_filter = String(args.get("query", ""))
			return la
		"hashes":
			return load("res://src/apps/hash_calculator.gd").new()
		"report":
			return load("res://src/apps/report.gd").new()
		"career":
			return load("res://src/apps/career.gd").new()
		"pdf":
			var reader = load("res://src/apps/pdf_reader.gd").new()
			reader.file_path = String(args.get("path", ""))
			return reader
		"browser":
			var b = load("res://src/apps/browser.gd").new()
			b.initial_page = String(args.get("page", ""))
			b.initial_file = String(args.get("path", ""))
			return b
		"viewer":
			var v = load("res://src/apps/text_viewer.gd").new()
			v.file_path = String(args.get("path", ""))
			v.editable = bool(args.get("edit", false))
			return v
	return null

func capture_session() -> Array:
	var out: Array = []
	for w in _windows:
		if not is_instance_valid(w):
			continue
		if out.size() >= 8:
			break
		out.append({
			"app": w.app_id,
			"args": (w.open_args as Dictionary).duplicate(true),
			"x": w.position.x,
			"y": w.position.y,
			"w": w.size.x,
			"h": w.size.y,
			"snap": w.snap,
			"desk": w.desktop,
			"min": w.minimized,
			"active": w == _active,
		})
	return out

func restore_session(entries: Array) -> void:
	if entries.is_empty():
		return
	var restore_active = null
	var count := 0
	for raw in entries:
		if count >= 8:
			break
		if typeof(raw) != TYPE_DICTIONARY:
			continue
		var data: Dictionary = raw
		var app_id := String(data.get("app", ""))
		if app_id == "" or _describe(app_id).is_empty():
			continue
		var raw_args = data.get("args", {})
		var args: Dictionary = raw_args if typeof(raw_args) == TYPE_DICTIONARY else {}
		var win = open(app_id, args)
		if win == null or not is_instance_valid(win):
			continue
		count += 1
		var area := available_rect()
		var w := clampf(float(data.get("w", win.size.x)), 360.0, area.size.x)
		var h := clampf(float(data.get("h", win.size.y)), 260.0, area.size.y)
		win.size = Vector2(w, h)
		var x := clampf(float(data.get("x", win.position.x)), -w + 180.0, area.size.x - 180.0)
		var y := clampf(float(data.get("y", win.position.y)), 0.0, area.size.y - 44.0)
		win.position = Vector2(x, y)
		var snap := String(data.get("snap", ""))
		if snap != "":
			win.snap_to(snap)
		win.desktop = clampi(int(data.get("desk", 0)), 0, desktops.size() - 1)
		if win.desktop != current_desktop:
			win.visible = false
		if bool(data.get("min", false)):
			_on_minimize(win)
		if bool(data.get("active", false)):
			restore_active = win
	if restore_active != null and is_instance_valid(restore_active):
		restore(restore_active)

func bring_to_front(win) -> void:
	if win == null or not is_instance_valid(win):
		return
	if win.desktop != current_desktop:
		win.visible = not win.minimized
		current_desktop = clampi(win.desktop, 0, desktops.size() - 1)
		for w in _windows:
			if is_instance_valid(w):
				w.visible = not w.minimized and w.desktop == current_desktop
	var was = _active
	_raise(win)
	if _windows.has(win):
		_windows.erase(win)
		_windows.append(win)
	if _active != null and _active != win and is_instance_valid(_active):
		_active.set_active(false)
	_active = win
	win.set_active(true)
	if was != win:
		windows_changed.emit()

func restore(win) -> void:
	if win == null or not is_instance_valid(win):
		return
	win.minimized = false
	win.settle()
	if win.desktop != current_desktop:
		win.desktop = clampi(win.desktop, 0, desktops.size() - 1)
		current_desktop = win.desktop
		for w in _windows:
			if is_instance_valid(w):
				w.visible = not w.minimized and w.desktop == current_desktop
	win.visible = true
	bring_to_front(win)
	windows_changed.emit()

func minimize(win) -> void:
	_on_minimize(win)

func close(win) -> void:
	_on_close(win)

# Used when the simulated environment is replaced under the shell, such as a
# sandbox snapshot restore: every open window belongs to the old machine.
func close_all() -> void:
	for win in _windows.duplicate():
		if is_instance_valid(win):
			_on_close(win)
	_windows = []
	_active = null
	windows_changed.emit()

# Alt + Tab: walk the windows on the current desktop in stacking order.
func cycle_windows(step: int = 1) -> void:
	var live: Array = []
	for w in _windows:
		if is_instance_valid(w) and w.desktop == current_desktop:
			live.append(w)
	if live.is_empty():
		return
	var index := live.find(_active)
	if index < 0:
		index = live.size() - 1
	var next := (index + step) % live.size()
	if next < 0:
		next += live.size()
	restore(live[next])

func toggle_from_taskbar(win) -> void:
	if win == null or not is_instance_valid(win):
		return
	if not win.visible or _active != win:
		restore(win)
	else:
		_on_minimize(win)

func start_drag(win, offset: Vector2) -> void:
	if win == null or not is_instance_valid(win):
		return
	if win.is_snapped():
		var width: float = maxf(win.size.x, 1.0)
		var fx: float = clampf(offset.x / width, 0.12, 0.88)
		win.unsnap()
		offset = Vector2(win.size.x * fx, 18.0)
	_drag = win
	_drag_offset = offset
	_snap_hint = ""
	_hide_preview()

func start_resize(win, origin: Vector2, base: Vector2) -> void:
	if win == null:
		return
	start_edge_resize(win, "br")

func start_edge_resize(win, mode: String) -> void:
	if win == null or not is_instance_valid(win):
		return
	if win.is_snapped():
		win.unsnap()
	_resize = win
	_resize_mode = mode
	_resize_origin = get_global_mouse_position()
	_resize_base = win.size
	_resize_base_pos = win.position
	_snap_hint = ""
	_hide_preview()

func snap_hover(win, cap: Control, on: bool) -> void:
	if win == null or not is_instance_valid(win):
		return
	if _snap_flyout == null or not is_instance_valid(_snap_flyout):
		_snap_flyout = SnapFlyout.new()
		add_child(_snap_flyout)
		_snap_flyout.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_snap_flyout.attach(self, cap, win, _on_snap_pick.bind(win))
	if on:
		_snap_flyout.arm_show()
	else:
		_snap_flyout.disarm()

# The window is bound to the callable, so it arrives after the zone the tile
# passes in: swapping the parameters made every pick fail on a type error.
func _on_snap_pick(zone: String, win) -> void:
	if is_instance_valid(win):
		win.snap_to(zone)

func open_system_menu(win, at: Vector2) -> void:
	if win == null or not is_instance_valid(win):
		return
	var items: Array = []
	if win.is_snapped():
		items.append({"id": "max", "label": "Restore", "icon": "max", "action": win.unsnap})
	else:
		items.append({"id": "max", "label": "Maximize", "icon": "max", "action": win.toggle_maximize})
	items.append({"id": "move", "label": "Move", "icon": "pin", "action": _start_move.bind(win)})
	items.append({"id": "size", "label": "Size", "icon": "grip", "action": start_edge_resize.bind(win, "br")})
	items.append({"separator": true})
	items.append({"id": "min", "label": "Minimize", "icon": "min", "action": _on_minimize.bind(win)})
	items.append({"separator": true})
	items.append({"id": "close", "label": "Close", "icon": "close", "tint": Ui.DANGER, "action": _on_close.bind(win)})
	ShellMenu.open_in(self, at - get_global_rect().position, items, 200, "below-left")

func _start_move(win) -> void:
	if is_instance_valid(win) and win.is_snapped():
		win.unsnap()
	if is_instance_valid(win):
		start_drag(win, Vector2(win.size.x * 0.5, 18.0))

func _input(event: InputEvent) -> void:
	if not _interactive():
		return
	if _drag != null:
		if event is InputEventMouseMotion:
			var target: Vector2 = get_global_mouse_position() - _drag_offset
			target.x = clampf(target.x, -_drag.size.x + 180.0, size.x - 180.0)
			target.y = clampf(target.y, 0.0, size.y - TASKBAR - 44.0)
			_drag.position = target
			_update_preview(get_local_mouse_position())
	if _resize != null and event is InputEventMouseMotion:
		_resize.resize_from(_resize_base_pos, _resize_base, get_global_mouse_position() - _resize_origin, _resize_mode)
	if event is InputEventKey and event.pressed and not event.echo and not event.ctrl_pressed and (event.alt_pressed or event.meta_pressed):
		var win = _active
		if win != null and is_instance_valid(win) and win.visible:
			match event.keycode:
				KEY_LEFT:
					win.snap_to("left")
					get_viewport().set_input_as_handled()
				KEY_RIGHT:
					win.snap_to("right")
					get_viewport().set_input_as_handled()
				KEY_UP:
					win.snap_to("max")
					get_viewport().set_input_as_handled()
				KEY_DOWN:
					if win.is_snapped():
						win.unsnap()
					else:
						_on_minimize(win)
					get_viewport().set_input_as_handled()
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		_focus_at(get_global_mouse_position())
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and not event.pressed:
		if _drag != null and _snap_hint != "" and is_instance_valid(_drag):
			_drag.snap_to(_snap_hint)
		_snap_hint = ""
		_hide_preview()
		_drag = null
		_resize = null

func _interactive() -> bool:
	if get_tree() == null:
		return false
	return get_tree().get_nodes_in_group("modal").is_empty() and get_tree().get_nodes_in_group("lock_screen").is_empty()

func _focus_at(point: Vector2) -> void:
	if _focus_suspended or not available_rect().has_point(point):
		return
	for blocker in get_tree().get_nodes_in_group("focus_blocker"):
		if blocker is Control and (blocker as Control).is_visible_in_tree() and (blocker as Control).get_global_rect().has_point(point):
			return
	for i in range(_windows.size() - 1, -1, -1):
		var w = _windows[i]
		if is_instance_valid(w) and w.visible and w.get_global_rect().has_point(point):
			if w != _active:
				bring_to_front(w)
			return

func _snap_target(pos: Vector2) -> String:
	var area := available_rect()
	if not area.has_point(pos):
		return ""
	var rel := pos - area.position
	var left := rel.x <= SNAP_EDGE
	var right := rel.x >= area.size.x - SNAP_EDGE
	var top := rel.y <= SNAP_EDGE
	var bottom := rel.y >= area.size.y - SNAP_EDGE
	if top and rel.x <= SNAP_CORNER:
		return "tl"
	if top and rel.x >= area.size.x - SNAP_CORNER:
		return "tr"
	if bottom and rel.x <= SNAP_CORNER:
		return "bl"
	if bottom and rel.x >= area.size.x - SNAP_CORNER:
		return "br"
	if top:
		return "max"
	if left:
		return "left"
	if right:
		return "right"
	return ""

func _update_preview(pos: Vector2) -> void:
	var hint := _snap_target(pos)
	if hint == _snap_hint:
		return
	_snap_hint = hint
	if hint == "" or _drag == null or not is_instance_valid(_drag):
		_hide_preview()
		return
	var r: Rect2 = _drag.snap_rect(hint)
	_preview.position = r.position
	_preview.size = r.size
	_preview.visible = true

func _hide_preview() -> void:
	if _preview != null:
		_preview.visible = false

func _on_minimize(win) -> void:
	if win == null or not is_instance_valid(win):
		return
	win.minimized = true
	if _active == win:
		_pick_active()
	win.animate_minimize()
	windows_changed.emit()

func _on_close(win) -> void:
	if win == null or not is_instance_valid(win):
		return
	_windows.erase(win)
	if _active == win:
		_active = null
	win.animate_close()
	_pick_active()
	windows_changed.emit()
	if OSState.session_ready:
		OSState.save_if_changed()

func _pick_active() -> void:
	_active = null
	for i in range(_windows.size() - 1, -1, -1):
		var w = _windows[i]
		# A minimized window is still visible until its animation ends, so the
		# focus must not land on it: otherwise the taskbar keeps its light wash
		# after the player minimizes the focused app.
		if is_instance_valid(w) and w.visible and not w.minimized and w.desktop == current_desktop:
			_active = w
			break
	for w in _windows:
		if is_instance_valid(w):
			w.set_active(w == _active)
