class_name ComputerManagementApp
extends Control

# One console for the machine's administration surfaces: processes, services,
# accounts, networking, remote machines, events and storage. Windows keeps the
# same tools in compmgmt.msc, so the shell does too.

const BG := Color("#0d1017")
const CARD := Color("#161a24")
const LINE := Color("#2b3140")
const DIM := Color("#a6adbb")

const PAGES := [
	{"id": "processes", "label": "Processes", "icon": "activity", "hint": "Running processes, resources and termination"},
	{"id": "services", "label": "Services", "icon": "gear", "hint": "Background services and their startup behaviour"},
	{"id": "users", "label": "Users & Groups", "icon": "user", "hint": "Accounts, groups, permissions and privileges"},
	{"id": "network", "label": "Network", "icon": "wifi", "hint": "Interfaces, routing, connections and VPN"},
	{"id": "machines", "label": "Remote Machines", "icon": "monitor", "hint": "Independently simulated computers"},
	{"id": "events", "label": "Event Viewer", "icon": "notes", "hint": "System, security and application events"},
	{"id": "storage", "label": "Storage", "icon": "archive", "hint": "Disks, volumes, usage and permissions"},
]

var _page := "processes"
var _nav: Dictionary = {}
var _body: VBoxContainer
var _scroll: ScrollContainer
var _title: Label
var _subtitle: Label
var _timer: Timer

var _selected_pid := -1
var _selected_account := "a.johnson"
var _selected_volume := "C:"
var _event_source := "All"
var _event_level := "All"
var _event_search := ""
var _acl_path := "/Documents"
var _acl_principal := "Users"
var _acl_level := "Read & execute"

func _ready() -> void:
	var bg := ColorRect.new()
	bg.color = BG
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(bg)
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var root := VBoxContainer.new()
	add_child(root)
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.add_theme_constant_override("separation", 0)
	root.add_child(_top())
	var row := HBoxContainer.new()
	row.size_flags_vertical = Control.SIZE_EXPAND_FILL
	row.add_theme_constant_override("separation", 0)
	root.add_child(row)
	row.add_child(_nav_column())
	var scroll := ScrollContainer.new()
	scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	row.add_child(scroll)
	_scroll = scroll
	var m := MarginContainer.new()
	m.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	m.add_theme_constant_override("margin_left", 16)
	m.add_theme_constant_override("margin_right", 16)
	m.add_theme_constant_override("margin_top", 14)
	m.add_theme_constant_override("margin_bottom", 16)
	scroll.add_child(m)
	_body = VBoxContainer.new()
	_body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_body.add_theme_constant_override("separation", 10)
	m.add_child(_body)
	_timer = Timer.new()
	_timer.wait_time = 2.0
	_timer.autostart = true
	_timer.timeout.connect(_tick)
	add_child(_timer)
	show_page("processes")

func _top() -> Control:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", Ui.box(Color("#12151e"), 0, LINE))
	var m := MarginContainer.new()
	m.add_theme_constant_override("margin_left", 16)
	m.add_theme_constant_override("margin_right", 16)
	m.add_theme_constant_override("margin_top", 10)
	m.add_theme_constant_override("margin_bottom", 10)
	p.add_child(m)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	m.add_child(row)
	row.add_child(UiIcon.new("windows", 18, Ui.ACCENT))
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 0)
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(col)
	_title = Ui.strong("Computer Management", 14, Ui.TEXT)
	col.add_child(_title)
	_subtitle = Ui.label("", 9, DIM)
	_subtitle.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	col.add_child(_subtitle)
	row.add_child(Ui.pill(OSState.machine_name, DIM))
	row.add_child(Ui.pill("Administrator", Ui.WARN))
	return p

func _nav_column() -> Control:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", Ui.box(Color("#11141c"), 0, LINE))
	p.custom_minimum_size = Vector2(198, 0)
	var m := MarginContainer.new()
	m.add_theme_constant_override("margin_left", 8)
	m.add_theme_constant_override("margin_right", 8)
	m.add_theme_constant_override("margin_top", 12)
	m.add_theme_constant_override("margin_bottom", 12)
	p.add_child(m)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 2)
	m.add_child(v)
	v.add_child(Ui.label("SYSTEM TOOLS", 9, Ui.TEXT_FAINT))
	for raw in PAGES:
		var page: Dictionary = raw
		var b := Button.new()
		b.flat = true
		b.focus_mode = Control.FOCUS_NONE
		b.custom_minimum_size = Vector2(0, 34)
		b.tooltip_text = String(page["hint"])
		b.add_theme_stylebox_override("normal", Ui.box(Color(0, 0, 0, 0), 7))
		b.add_theme_stylebox_override("hover", Ui.box(Color(1, 1, 1, 0.06), 7))
		b.add_theme_stylebox_override("pressed", Ui.box(Color(1, 1, 1, 0.1), 7))
		b.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
		b.pressed.connect(show_page.bind(String(page["id"])))
		var inner := HBoxContainer.new()
		inner.add_theme_constant_override("separation", 9)
		inner.mouse_filter = Control.MOUSE_FILTER_IGNORE
		b.add_child(inner)
		inner.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		inner.offset_left = 9
		inner.offset_right = -9
		inner.add_child(UiIcon.new(String(page["icon"]), 14, DIM))
		var l := Ui.label(String(page["label"]), 11, DIM)
		l.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		l.mouse_filter = Control.MOUSE_FILTER_IGNORE
		inner.add_child(l)
		v.add_child(b)
		_nav[String(page["id"])] = b
	var fill := Control.new()
	fill.size_flags_vertical = Control.SIZE_EXPAND_FILL
	fill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_child(fill)
	v.add_child(Ui.label("Local Computer", 9, Ui.TEXT_FAINT))
	v.add_child(Ui.label(OSState.os_name + " · " + OSState.os_build, 9, Ui.TEXT_FAINT))
	return p

func _restyle_nav() -> void:
	for key in _nav.keys():
		var b: Button = _nav[key]
		var on: bool = String(key) == _page
		b.add_theme_stylebox_override("normal", Ui.box(Color(Ui.ACCENT.r, Ui.ACCENT.g, Ui.ACCENT.b, 0.16) if on else Color(0, 0, 0, 0), 7))
		var inner = b.get_child(0)
		if inner is HBoxContainer:
			var icon = (inner as HBoxContainer).get_child(0)
			if icon is UiIcon:
				(icon as UiIcon).tint = Ui.ACCENT if on else DIM
				(icon as UiIcon).queue_redraw()
			var label = (inner as HBoxContainer).get_child(1)
			if label is Label:
				(label as Label).add_theme_color_override("font_color", Ui.TEXT if on else DIM)

func show_page(id: String) -> void:
	_page = id
	_restyle_nav()
	for raw in PAGES:
		if String(raw["id"]) == id:
			_subtitle.text = String(raw["hint"])
	_rebuild()

func _rebuild() -> void:
	if _body == null or not is_instance_valid(_body):
		return
	var keep_scroll := _scroll.scroll_vertical if _scroll != null and is_instance_valid(_scroll) else 0
	for c in _body.get_children():
		_body.remove_child(c)
		c.queue_free()
	match _page:
		"processes":
			_build_processes()
		"services":
			_build_services()
		"users":
			_build_users()
		"network":
			_build_network()
		"machines":
			_build_machines()
		"events":
			_build_events()
		"storage":
			_build_storage()
	# Live pages refresh on a timer, so the reader keeps their place in the list.
	if _scroll != null and is_instance_valid(_scroll) and keep_scroll > 0:
		_scroll.set_deferred("scroll_vertical", keep_scroll)

func _panel(title: String, caption: String = "") -> VBoxContainer:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", Ui.box(CARD, 10, LINE))
	_body.add_child(p)
	var m := MarginContainer.new()
	m.add_theme_constant_override("margin_left", 12)
	m.add_theme_constant_override("margin_right", 12)
	m.add_theme_constant_override("margin_top", 10)
	m.add_theme_constant_override("margin_bottom", 10)
	p.add_child(m)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 6)
	m.add_child(v)
	if title != "":
		v.add_child(Ui.label(title, 12, Ui.TEXT))
	if caption != "":
		var l := Ui.label(caption, 9, DIM)
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		v.add_child(l)
	return v

func _cell(text: String, width: int, expand: bool, align: int, color: Color, size: int = 10) -> Label:
	var l := Ui.label(text, size, color)
	if expand:
		l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	else:
		l.custom_minimum_size = Vector2(width, 0)
	l.horizontal_alignment = align
	l.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l

func _action(text: String, cb: Callable, min_width: int = 84) -> Button:
	var b := Ui.flat_button(text, 10)
	b.custom_minimum_size = Vector2(min_width, 24)
	b.pressed.connect(cb)
	return b

func _stat(title: String, value: String, sub: String, tint: Color) -> Control:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", Ui.box(CARD, 9, LINE))
	p.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var m := MarginContainer.new()
	m.add_theme_constant_override("margin_left", 11)
	m.add_theme_constant_override("margin_right", 11)
	m.add_theme_constant_override("margin_top", 8)
	m.add_theme_constant_override("margin_bottom", 8)
	p.add_child(m)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 0)
	m.add_child(v)
	v.add_child(Ui.label(title, 9, DIM))
	v.add_child(Ui.label(value, 17, tint))
	v.add_child(Ui.label(sub, 9, DIM))
	return p

func _stat_row(entries: Array) -> void:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	_body.add_child(row)
	for raw in entries:
		var e: Dictionary = raw
		row.add_child(_stat(String(e["title"]), String(e["value"]), String(e["sub"]), e["tint"]))

# --- Processes -----------------------------------------------------------

func _build_processes() -> void:
	_stat_row([
		{"title": "PROCESSES", "value": str(OSState.process_count()), "sub": "running now", "tint": Ui.TEXT},
		{"title": "CPU", "value": "%d%%" % int(round(OSState.perf_cpu())), "sub": "16 logical processors", "tint": Ui.ACCENT},
		{"title": "MEMORY", "value": "%.1f GB" % float(OSState.perf_memory()["used"]), "sub": "of 32.0 GB", "tint": Color("#b197fc")},
		{"title": "SERVICES", "value": str(OSState.services.size()), "sub": "registered", "tint": Ui.OK},
	])
	var v := _panel("Process tree")
	v.add_child(Ui.label("Children are indented under the process that started them. Ending a service stops the service, not just the row.", 9, DIM))
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 8)
	v.add_child(head)
	head.add_child(_cell("Name", 0, true, HORIZONTAL_ALIGNMENT_LEFT, DIM, 9))
	head.add_child(_cell("User", 118, false, HORIZONTAL_ALIGNMENT_LEFT, DIM, 9))
	head.add_child(_cell("CPU", 60, false, HORIZONTAL_ALIGNMENT_RIGHT, DIM, 9))
	head.add_child(_cell("Memory", 84, false, HORIZONTAL_ALIGNMENT_RIGHT, DIM, 9))
	head.add_child(_cell("PID", 54, false, HORIZONTAL_ALIGNMENT_RIGHT, DIM, 9))
	for raw in OSState.process_tree_rows():
		v.add_child(_process_row(raw))
	var foot := HBoxContainer.new()
	foot.add_theme_constant_override("separation", 8)
	v.add_child(foot)
	var hint := Ui.label("Select a process to end it or inspect its details.", 9, DIM)
	hint.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hint.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	foot.add_child(hint)
	var end_tree := _action("End tree", _end_tree, 90)
	foot.add_child(end_tree)
	foot.add_child(_action("Priority", _cycle_priority, 88))
	var end_button := _action("End process", _end_process, 102)
	end_button.add_theme_stylebox_override("normal", Ui.box(Color(Ui.DANGER.r, Ui.DANGER.g, Ui.DANGER.b, 0.16), 6, Color(Ui.DANGER.r, Ui.DANGER.g, Ui.DANGER.b, 0.36)))
	end_button.add_theme_stylebox_override("hover", Ui.box(Color(Ui.DANGER.r, Ui.DANGER.g, Ui.DANGER.b, 0.28), 6))
	foot.add_child(end_button)
	if _selected_pid > 0:
		_details_panel(OSState.process_details(_selected_pid))

func _process_row(p: Dictionary) -> Control:
	var pid := int(p["pid"])
	var selected := pid == _selected_pid
	var depth := int(p.get("depth", 0))
	var b := Button.new()
	b.flat = true
	b.focus_mode = Control.FOCUS_NONE
	b.custom_minimum_size = Vector2(0, 25)
	var bg := Color(Ui.ACCENT.r, Ui.ACCENT.g, Ui.ACCENT.b, 0.16) if selected else Color(0, 0, 0, 0)
	b.add_theme_stylebox_override("normal", Ui.box(bg, 4))
	b.add_theme_stylebox_override("hover", Ui.box(Color(1, 1, 1, 0.07), 4))
	b.add_theme_stylebox_override("pressed", Ui.box(Color(1, 1, 1, 0.12), 4))
	b.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	var svc := String(p.get("service", ""))
	b.tooltip_text = "%s · PID %d · %s · %s priority%s" % [String(p["name"]), pid, String(p.get("user", "")), String(p.get("priority", "Normal")), (" · " + svc) if svc != "" else ""]
	b.pressed.connect(_select_process.bind(pid))
	var row := HBoxContainer.new()
	b.add_child(row)
	row.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	row.offset_left = 8 + depth * 16
	row.offset_right = -8
	row.add_theme_constant_override("separation", 8)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(UiIcon.new("dot", 7, Ui.OK if String(p["status"]) == "Running" else DIM))
	row.add_child(_cell(String(p["name"]), 0, true, HORIZONTAL_ALIGNMENT_LEFT, Ui.TEXT, 10))
	row.add_child(_cell(String(p.get("user", "")), 118, false, HORIZONTAL_ALIGNMENT_LEFT, DIM, 10))
	row.add_child(_cell("%.1f%%" % float(p["cpu"]), 60, false, HORIZONTAL_ALIGNMENT_RIGHT, Ui.TEXT, 10))
	row.add_child(_cell("%.0f MB" % float(p["ram"]), 84, false, HORIZONTAL_ALIGNMENT_RIGHT, DIM, 10))
	row.add_child(_cell(str(pid), 54, false, HORIZONTAL_ALIGNMENT_RIGHT, DIM, 10))
	return b

func _details_panel(d: Dictionary) -> void:
	if d.is_empty():
		return
	var v := _panel("Details · " + String(d["name"]))
	var lines := [
		["Command line", String(d["command"])],
		["Image path", String(d["path"])],
		["Parent", "%s (PID %d)" % [String(d["parent_name"]), int(d["parent"])]],
		["Service", String(d["service"]) if String(d["service"]) != "" else "—"],
		["Priority", String(d["priority"])],
		["Threads / handles", "%d / %d" % [int(d["threads"]), int(d["handles"])]],
		["Started", String(d["started"]) + " · " + String(d["status"])],
	]
	for raw in lines:
		var line: Array = raw
		var r := HBoxContainer.new()
		r.add_theme_constant_override("separation", 10)
		v.add_child(r)
		var key := _cell(String(line[0]), 138, false, HORIZONTAL_ALIGNMENT_LEFT, DIM, 10)
		r.add_child(key)
		var value := _cell(String(line[1]), 0, true, HORIZONTAL_ALIGNMENT_LEFT, Ui.TEXT, 10)
		value.add_theme_font_override("font", Ui.mono())
		r.add_child(value)

func _select_process(pid: int) -> void:
	_selected_pid = pid
	_rebuild()

func _end_process() -> void:
	if _selected_pid <= 0:
		OSState.notify("Select a process first.")
		return
	var d := OSState.process_details(_selected_pid)
	if d.is_empty():
		return
	if bool(d.get("protected", false)):
		AlertDialog.permission(self, "end " + String(d["name"]), "This process belongs to the operating system.")
		return
	var dialog := ConfirmDialog.ask(self, "End process", "Ending %s (PID %d) closes its work immediately." % [String(d["name"]), _selected_pid], "End process", true)
	if dialog != null:
		dialog.answered.connect(_on_end_confirmed.bind(_selected_pid, false))

func _end_tree() -> void:
	if _selected_pid <= 0:
		OSState.notify("Select a process first.")
		return
	var d := OSState.process_details(_selected_pid)
	if d.is_empty():
		return
	var dialog := ConfirmDialog.ask(self, "End process tree", "Ending the tree closes %s (PID %d) and every process under it." % [String(d["name"]), _selected_pid], "End tree", true)
	if dialog != null:
		dialog.answered.connect(_on_end_confirmed.bind(_selected_pid, true))

func _on_end_confirmed(ok: bool, pid: int, tree: bool) -> void:
	if not ok:
		return
	var results: Array = []
	if tree:
		results = OSState.end_process_tree(pid)
	else:
		var one := OSState.end_process(pid)
		if bool(one.get("ok", false)):
			results.append(one)
	if results.is_empty():
		OSState.notify("That process is protected or already gone.")
		return
	var layer = get_tree().get_first_node_in_group("window_layer")
	if layer != null:
		for w in layer.get_windows():
			if is_instance_valid(w) and int(w.pid) == pid:
				layer.close(w)
	OSState.notify("%d process%s ended." % [results.size(), "" if results.size() == 1 else "es"])
	_selected_pid = -1
	_rebuild()

func _cycle_priority() -> void:
	if _selected_pid <= 0:
		OSState.notify("Select a process first.")
		return
	var current := OSState.priority_of(_selected_pid)
	var levels := OSState.PRIORITY_LEVELS
	var at := levels.find(current)
	if at < 0:
		at = 2
	var next := String(levels[(at + 1) % levels.size()])
	OSState.set_process_level(_selected_pid, next)
	OSState.log_event("System", 4688, "Information", OSState.machine_name, "Process priority changed: PID " + str(_selected_pid) + " is now " + next + ".")
	_rebuild()

# --- Services ------------------------------------------------------------

func _build_services() -> void:
	var running := 0
	var automatic := 0
	for s in OSState.services:
		if String(s["status"]) == "Running":
			running += 1
		if String(s["start"]) == "Automatic":
			automatic += 1
	_stat_row([
		{"title": "RUNNING", "value": "%d / %d" % [running, OSState.services.size()], "sub": "services", "tint": Ui.OK},
		{"title": "AUTOMATIC", "value": str(automatic), "sub": "start with the machine", "tint": Ui.ACCENT},
		{"title": "STARTUP APPS", "value": str(OSState.STARTUP_ITEMS.size()), "sub": "entries at sign-in", "tint": Color("#ffd98a")},
	])
	var v := _panel("Services", "Stopping a service that owns the tray changes the tray: the endpoint sensor and VPN both report what they are actually doing.")
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 8)
	v.add_child(head)
	head.add_child(_cell("Service", 150, false, HORIZONTAL_ALIGNMENT_LEFT, DIM, 9))
	head.add_child(_cell("Description", 0, true, HORIZONTAL_ALIGNMENT_LEFT, DIM, 9))
	head.add_child(_cell("Startup", 96, false, HORIZONTAL_ALIGNMENT_LEFT, DIM, 9))
	head.add_child(_cell("Process", 66, false, HORIZONTAL_ALIGNMENT_RIGHT, DIM, 9))
	head.add_child(_cell("Status", 92, false, HORIZONTAL_ALIGNMENT_LEFT, DIM, 9))
	head.add_child(_cell("", 82, false, HORIZONTAL_ALIGNMENT_RIGHT, DIM, 9))
	for s in OSState.services:
		var service: Dictionary = s
		var running_now: bool = String(service["status"]) == "Running"
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 8)
		v.add_child(row)
		row.add_child(_cell(String(service["name"]), 150, false, HORIZONTAL_ALIGNMENT_LEFT, Ui.TEXT, 10))
		row.add_child(_cell(String(service["description"]), 0, true, HORIZONTAL_ALIGNMENT_LEFT, DIM, 10))
		row.add_child(_cell(String(service["start"]), 96, false, HORIZONTAL_ALIGNMENT_LEFT, DIM, 10))
		var pid := 0
		for p in OSState.sample_processes():
			if String(p.get("service", "")) == String(service["name"]):
				pid = int(p["pid"])
		row.add_child(_cell(str(pid) if pid > 0 else "—", 66, false, HORIZONTAL_ALIGNMENT_RIGHT, DIM, 10))
		var status := HBoxContainer.new()
		status.custom_minimum_size = Vector2(92, 0)
		status.add_theme_constant_override("separation", 6)
		row.add_child(status)
		status.add_child(UiIcon.new("dot", 8, Ui.OK if running_now else DIM))
		status.add_child(Ui.label("Running" if running_now else "Stopped", 10, Ui.OK if running_now else DIM))
		row.add_child(_action("Stop" if running_now else "Start", _toggle_service.bind(String(service["name"]), running_now), 82))
	var startup := _panel("Startup behaviour", "Automatic services start with the machine. Task Manager can disable a startup entry, which stops the service it owns.")
	var entries: Array = []
	for raw in OSState.STARTUP_ITEMS:
		var item: Dictionary = raw
		entries.append(String(item["name"]) + (" · enabled" if OSState.startup_enabled(String(item["id"])) else " · disabled"))
	var line := Ui.label(" · ".join(PackedStringArray(entries)), 10, DIM)
	line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	startup.add_child(line)
	startup.add_child(_action("Open Startup list in Task Manager", _open_task_manager, 240))

func _toggle_service(service_name: String, running: bool) -> void:
	OSState.set_service(service_name, not running)
	_rebuild()

func _open_task_manager() -> void:
	var layer = get_tree().get_first_node_in_group("window_layer")
	if layer != null:
		var win = layer.open("taskmgr")
		if win != null and win.content != null:
			win.content.call("show_tab", "startup")

# --- Users and groups ----------------------------------------------------

func _build_users() -> void:
	var admins := OSState.accounts_in_group("Administrators").size()
	var enabled := 0
	for a in OSState.accounts:
		if bool(a["enabled"]):
			enabled += 1
	_stat_row([
		{"title": "ACCOUNTS", "value": str(OSState.accounts.size()), "sub": "%d enabled" % enabled, "tint": Ui.TEXT},
		{"title": "ADMINISTRATORS", "value": str(admins), "sub": "members", "tint": Ui.WARN},
		{"title": "GROUPS", "value": str(OSState.local_groups.size()), "sub": "local groups", "tint": Ui.ACCENT},
		{"title": "SIGNED IN", "value": String(OSState.username), "sub": "current session", "tint": Ui.OK},
	])
	var v := _panel("Local accounts")
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 8)
	v.add_child(head)
	head.add_child(_cell("User name", 130, false, HORIZONTAL_ALIGNMENT_LEFT, DIM, 9))
	head.add_child(_cell("Full name", 0, true, HORIZONTAL_ALIGNMENT_LEFT, DIM, 9))
	head.add_child(_cell("Type", 110, false, HORIZONTAL_ALIGNMENT_LEFT, DIM, 9))
	head.add_child(_cell("Last sign-in", 108, false, HORIZONTAL_ALIGNMENT_LEFT, DIM, 9))
	head.add_child(_cell("Status", 80, false, HORIZONTAL_ALIGNMENT_LEFT, DIM, 9))
	for a in OSState.accounts:
		var account: Dictionary = a
		var name := String(account["name"])
		var selected := name == _selected_account
		var b := Button.new()
		b.flat = true
		b.focus_mode = Control.FOCUS_NONE
		b.custom_minimum_size = Vector2(0, 26)
		var bg := Color(Ui.ACCENT.r, Ui.ACCENT.g, Ui.ACCENT.b, 0.16) if selected else Color(0, 0, 0, 0)
		b.add_theme_stylebox_override("normal", Ui.box(bg, 4))
		b.add_theme_stylebox_override("hover", Ui.box(Color(1, 1, 1, 0.07), 4))
		b.add_theme_stylebox_override("pressed", Ui.box(Color(1, 1, 1, 0.12), 4))
		b.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
		b.tooltip_text = String(account["description"])
		b.pressed.connect(_select_account.bind(name))
		var row := HBoxContainer.new()
		b.add_child(row)
		row.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		row.offset_left = 8
		row.offset_right = -8
		row.add_theme_constant_override("separation", 8)
		row.mouse_filter = Control.MOUSE_FILTER_IGNORE
		row.add_child(_cell(name, 130, false, HORIZONTAL_ALIGNMENT_LEFT, Ui.TEXT, 10))
		row.add_child(_cell(String(account["full"]), 0, true, HORIZONTAL_ALIGNMENT_LEFT, DIM, 10))
		row.add_child(_cell(String(account["type"]), 110, false, HORIZONTAL_ALIGNMENT_LEFT, Ui.WARN if String(account["type"]) == "Administrator" else DIM, 10))
		row.add_child(_cell(String(account["last"]), 108, false, HORIZONTAL_ALIGNMENT_LEFT, DIM, 10))
		row.add_child(_cell("Enabled" if bool(account["enabled"]) else "Disabled", 80, false, HORIZONTAL_ALIGNMENT_LEFT, Ui.OK if bool(account["enabled"]) else Ui.DANGER, 10))
		v.add_child(b)
	var add := HBoxContainer.new()
	add.add_theme_constant_override("separation", 8)
	v.add_child(add)
	var hint := Ui.label("Group membership decides what an account may do; the privileges panel shows the result.", 9, DIM)
	hint.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hint.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	add.add_child(hint)
	add.add_child(_action("Add account", _add_account, 108))
	if _selected_account != "" and not OSState.account_by_name(_selected_account).is_empty():
		_account_panel(OSState.account_by_name(_selected_account))

func _select_account(name: String) -> void:
	_selected_account = name
	_rebuild()

func _account_panel(account: Dictionary) -> void:
	var name := String(account["name"])
	var v := _panel("Account · " + name, String(account["description"]))
	var actions := HBoxContainer.new()
	actions.add_theme_constant_override("separation", 8)
	v.add_child(actions)
	var toggle := "Disable" if bool(account["enabled"]) else "Enable"
	actions.add_child(_action(toggle, _toggle_account.bind(name, bool(account["enabled"])), 88))
	var type_button := "Make standard" if String(account["type"]) == "Administrator" else "Make administrator"
	actions.add_child(_action(type_button, _toggle_account_type.bind(name), 132))
	actions.add_child(_action("Reset password", _reset_password.bind(name), 112))
	actions.add_child(_action("Delete account", _delete_account.bind(name), 112))
	var groups := _panel("Groups")
	for raw in OSState.local_groups:
		var group: Dictionary = raw
		var group_name := String(group["name"])
		var member: bool = (group["members"] as Array).has(name)
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 8)
		groups.add_child(row)
		row.add_child(UiIcon.new("dot", 8, Ui.OK if member else DIM))
		var l := Ui.label(group_name, 10, Ui.TEXT if member else DIM)
		l.custom_minimum_size = Vector2(158, 0)
		row.add_child(l)
		var d := Ui.label(String(group["description"]), 9, DIM)
		d.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		d.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		row.add_child(d)
		row.add_child(_action("Leave" if member else "Join", _toggle_membership.bind(name, group_name, member), 74))
	var privileges := _panel("Privileges", "Derived live from group membership. Administrators hold the sensitive privileges on this workstation.")
	var text := Ui.label(" · ".join(PackedStringArray(OSState.account_privileges(name))), 10, DIM)
	text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	privileges.add_child(text)
	privileges.add_child(Ui.label("Password age: %d days" % int(account.get("password_age", 0)), 9, DIM))

func _toggle_account(name: String, was_enabled: bool) -> void:
	if not was_enabled:
		OSState.set_account_enabled(name, true)
		_rebuild()
		return
	var dialog := ConfirmDialog.ask(self, "Disable account", name + " will no longer be able to sign in.", "Disable", true)
	if dialog != null:
		dialog.answered.connect(_on_account_toggle.bind(name))

func _on_account_toggle(ok: bool, name: String) -> void:
	if not ok:
		return
	if not OSState.set_account_enabled(name, false):
		OSState.notify("That account cannot be disabled.")
	_rebuild()

func _toggle_account_type(name: String) -> void:
	var account := OSState.account_by_name(name)
	if account.is_empty():
		return
	var next := "Standard" if String(account["type"]) == "Administrator" else "Administrator"
	OSState.set_account_type(name, next)
	_rebuild()

func _toggle_membership(name: String, group_name: String, member: bool) -> void:
	if member:
		if group_name == "Administrators" and name == OSState.username:
			OSState.notify("You cannot remove the signed-in account from Administrators.")
			return
		OSState.remove_account_from_group(name, group_name)
	else:
		OSState.add_account_to_group(name, group_name)
	_rebuild()

func _reset_password(name: String) -> void:
	var dialog := TextPromptDialog.ask(self, "Reset password", "New password for " + name + " · at least 8 characters.", "", "Reset")
	if dialog != null:
		dialog.answered.connect(_on_password_answered.bind(name))

func _on_password_answered(password: String, name: String) -> void:
	var result := OSState.set_account_password(name, password)
	OSState.notify(result)
	_rebuild()

func _add_account() -> void:
	var dialog := TextPromptDialog.ask(self, "New account", "User name for the new local account. It joins Users as a standard account.", "", "Create")
	if dialog != null:
		dialog.answered.connect(_on_account_name.bind(dialog))

func _on_account_name(name: String, dialog: Node) -> void:
	if dialog == null or not is_instance_valid(dialog):
		return
	var result := OSState.add_account(name, name, "Standard")
	OSState.notify(result)
	var added := OSState.account_by_name(name.strip_edges())
	if not added.is_empty():
		_selected_account = String(added["name"])
	_rebuild()

func _delete_account(name: String) -> void:
	if name == OSState.username:
		AlertDialog.permission(self, "delete the signed-in account")
		return
	var dialog := ConfirmDialog.ask(self, "Delete account", "Deleting " + name + " removes the profile and its group membership.", "Delete", true)
	if dialog != null:
		dialog.answered.connect(_on_account_delete.bind(name))

func _on_account_delete(ok: bool, name: String) -> void:
	if not ok:
		return
	if OSState.remove_account(name):
		OSState.notify(name + " was deleted.")
		_selected_account = OSState.username
	_rebuild()

# --- Network -------------------------------------------------------------

func _build_network() -> void:
	_stat_row([
		{"title": "CONNECTION", "value": "Connected" if OSState.network_connected else "Disconnected", "sub": String(OSState.active_interface().get("description", "No adapter")), "tint": Ui.OK if OSState.network_connected else Ui.DANGER},
		{"title": "ADDRESS", "value": OSState.local_ip if OSState.network_connected else "—", "sub": "mask " + OSState.subnet_mask, "tint": Ui.TEXT},
		{"title": "VPN", "value": "Connected" if OSState.vpn_connected else "Off", "sub": "10.20.12.17", "tint": Ui.OK if OSState.vpn_connected else DIM},
		{"title": "THROUGHPUT", "value": "%.1f Mbps" % OSState.perf_network(), "sub": "live sample", "tint": Color("#ffc25c")},
	])
	var v := _panel("Interfaces", "Enabling or disabling an adapter changes the whole simulation, including the tray and every tool that reports traffic.")
	for raw in OSState.interfaces:
		var iface: Dictionary = raw
		var enabled := bool(iface["enabled"])
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 10)
		v.add_child(row)
		row.add_child(UiIcon.new("wifi" if String(iface["type"]) != "ethernet" else "monitor", 14, Ui.OK if enabled else DIM))
		var col := VBoxContainer.new()
		col.add_theme_constant_override("separation", 0)
		col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(col)
		col.add_child(Ui.label(String(iface["name"]) + " · " + String(iface["description"]), 10, Ui.TEXT))
		var detail := "Disabled · " + String(iface["mac"])
		if enabled:
			detail = String(iface["ip"]) + " / " + String(iface["mask"]) + " · gw " + String(iface["gateway"]) + " · " + String(iface["mac"]) + " · " + String(iface["speed"])
		col.add_child(Ui.label(detail, 9, DIM))
		if String(iface["type"]) != "loopback":
			row.add_child(_action("Disable" if enabled else "Enable", _toggle_interface.bind(String(iface["name"]), enabled), 78))
	var routes_panel := _panel("Routing table")
	var rhead := HBoxContainer.new()
	rhead.add_theme_constant_override("separation", 8)
	routes_panel.add_child(rhead)
	rhead.add_child(_cell("Destination", 132, false, HORIZONTAL_ALIGNMENT_LEFT, DIM, 9))
	rhead.add_child(_cell("Mask", 118, false, HORIZONTAL_ALIGNMENT_LEFT, DIM, 9))
	rhead.add_child(_cell("Gateway", 116, false, HORIZONTAL_ALIGNMENT_LEFT, DIM, 9))
	rhead.add_child(_cell("Interface", 0, true, HORIZONTAL_ALIGNMENT_LEFT, DIM, 9))
	rhead.add_child(_cell("Metric", 56, false, HORIZONTAL_ALIGNMENT_RIGHT, DIM, 9))
	for raw in OSState.routes:
		var route: Dictionary = raw
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 8)
		routes_panel.add_child(row)
		row.add_child(_cell(String(route["destination"]), 132, false, HORIZONTAL_ALIGNMENT_LEFT, Ui.TEXT, 10))
		row.add_child(_cell(String(route["mask"]), 118, false, HORIZONTAL_ALIGNMENT_LEFT, DIM, 10))
		row.add_child(_cell(String(route["gateway"]), 116, false, HORIZONTAL_ALIGNMENT_LEFT, DIM, 10))
		row.add_child(_cell(String(route["interface"]) + " · " + String(route["note"]), 0, true, HORIZONTAL_ALIGNMENT_LEFT, DIM, 10))
		row.add_child(_cell(str(int(route["metric"])), 56, false, HORIZONTAL_ALIGNMENT_RIGHT, DIM, 10))
	var conn := _panel("Connections")
	var chead := HBoxContainer.new()
	chead.add_theme_constant_override("separation", 8)
	conn.add_child(chead)
	chead.add_child(_cell("Proto", 50, false, HORIZONTAL_ALIGNMENT_LEFT, DIM, 9))
	chead.add_child(_cell("Local", 168, false, HORIZONTAL_ALIGNMENT_LEFT, DIM, 9))
	chead.add_child(_cell("Remote", 168, false, HORIZONTAL_ALIGNMENT_LEFT, DIM, 9))
	chead.add_child(_cell("Process", 0, true, HORIZONTAL_ALIGNMENT_LEFT, DIM, 9))
	chead.add_child(_cell("State", 96, false, HORIZONTAL_ALIGNMENT_RIGHT, DIM, 9))
	for raw in OSState.connection_rows():
		var c: Dictionary = raw
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 8)
		conn.add_child(row)
		row.add_child(_cell(String(c["proto"]), 50, false, HORIZONTAL_ALIGNMENT_LEFT, DIM, 10))
		row.add_child(_cell(String(c["local"]), 168, false, HORIZONTAL_ALIGNMENT_LEFT, Ui.TEXT, 10))
		row.add_child(_cell(String(c["remote"]), 168, false, HORIZONTAL_ALIGNMENT_LEFT, Ui.TEXT, 10))
		row.add_child(_cell(String(c["process"]) + " (" + str(int(c["pid"])) + ")", 0, true, HORIZONTAL_ALIGNMENT_LEFT, DIM, 10))
		var state_color := Ui.OK if String(c["state"]) == "Established" else (Ui.DANGER if String(c["state"]) == "Blocked" else DIM)
		row.add_child(_cell(String(c["state"]), 96, false, HORIZONTAL_ALIGNMENT_RIGHT, state_color, 10))
	var foot := HBoxContainer.new()
	foot.add_theme_constant_override("separation", 8)
	conn.add_child(foot)
	var hint := Ui.label("DNS cache: " + str(OSState.dns_cache.size()) + " names cached", 9, DIM)
	hint.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hint.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	foot.add_child(hint)
	foot.add_child(_action("Test gateway", _ping_gateway, 104))
	foot.add_child(_action("Disconnect VPN" if OSState.vpn_connected else "Connect VPN", _toggle_vpn, 118))

func _toggle_interface(interface_name: String, enabled: bool) -> void:
	OSState.set_interface_enabled(interface_name, not enabled)
	_rebuild()

func _ping_gateway() -> void:
	var result := OSState.ping_target(OSState.gateway)
	OSState.push_notification("Network", String(result["text"]), "ping")
	_rebuild()

func _toggle_vpn() -> void:
	OSState.set_vpn(not OSState.vpn_connected)
	_rebuild()

# --- Remote machines -----------------------------------------------------

func _build_machines() -> void:
	var online := 0
	var all_machines := OSState.machines()
	for raw in all_machines:
		if bool((raw as Dictionary).get("online", false)):
			online += 1
	_stat_row([
		{"title": "ASSETS", "value": str(all_machines.size()), "sub": "known machines", "tint": Ui.TEXT},
		{"title": "POWERED ON", "value": str(online), "sub": "reachable now", "tint": Ui.OK},
		{"title": "SESSIONS", "value": str(OSState.remote_sessions.size()), "sub": "remote sessions", "tint": Ui.ACCENT},
		{"title": "WORKSTATION", "value": OSState.machine_name.substr(0, 12), "sub": "this computer", "tint": DIM},
	])
	var v := _panel("Remote machines", "Every host keeps its own power, uptime and load. Powering one off ends its sessions and makes tools report it as unreachable.")
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 8)
	v.add_child(head)
	head.add_child(_cell("Machine", 0, true, HORIZONTAL_ALIGNMENT_LEFT, DIM, 9))
	head.add_child(_cell("Power", 70, false, HORIZONTAL_ALIGNMENT_LEFT, DIM, 9))
	head.add_child(_cell("Uptime", 92, false, HORIZONTAL_ALIGNMENT_LEFT, DIM, 9))
	head.add_child(_cell("CPU", 52, false, HORIZONTAL_ALIGNMENT_RIGHT, DIM, 9))
	head.add_child(_cell("RAM", 52, false, HORIZONTAL_ALIGNMENT_RIGHT, DIM, 9))
	head.add_child(_cell("Disk", 52, false, HORIZONTAL_ALIGNMENT_RIGHT, DIM, 9))
	head.add_child(_cell("Access", 128, false, HORIZONTAL_ALIGNMENT_RIGHT, DIM, 9))
	for raw in all_machines:
		v.add_child(_machine_row(raw))
	var sessions := _panel("Sessions", "Connections made from this workstation. A session ends when you disconnect or the remote machine loses power.")
	if OSState.remote_sessions.is_empty():
		sessions.add_child(Ui.label("No remote sessions.", 10, DIM))
	for raw in OSState.remote_sessions:
		var session: Dictionary = raw
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 8)
		sessions.add_child(row)
		row.add_child(UiIcon.new("monitor", 13, Ui.OK))
		var l := Ui.label(String(session["protocol"]) + " · " + String(session["user"]) + "@" + String(session["ip"]), 10, Ui.TEXT)
		l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(l)
		row.add_child(_cell("since " + String(session["since"]), 96, false, HORIZONTAL_ALIGNMENT_RIGHT, DIM, 10))
		row.add_child(_action("Disconnect", _disconnect_machine.bind(String(session["ip"])), 96))

func _machine_row(raw: Dictionary) -> Control:
	var m: Dictionary = raw
	var ip := String(m["ip"])
	var on := bool(m["online"])
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	var route := VBoxContainer.new()
	route.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	route.add_theme_constant_override("separation", 0)
	row.add_child(route)
	route.add_child(Ui.label(String(m["hostname"]) + " · " + String(m["role"]), 10, Ui.TEXT))
	route.add_child(Ui.label(String(m["os"]) + " · " + ip + " · " + String(m["user"]), 9, DIM))
	row.add_child(_cell(String(m["power"]), 70, false, HORIZONTAL_ALIGNMENT_LEFT, Ui.OK if on else Ui.DANGER, 10))
	row.add_child(_cell(String(m["uptime"]), 92, false, HORIZONTAL_ALIGNMENT_LEFT, DIM, 10))
	row.add_child(_cell("%d%%" % int(m["cpu"]), 52, false, HORIZONTAL_ALIGNMENT_RIGHT, DIM, 10))
	row.add_child(_cell("%d%%" % int(m["ram"]), 52, false, HORIZONTAL_ALIGNMENT_RIGHT, DIM, 10))
	row.add_child(_cell("%d%%" % int(m["disk"]), 52, false, HORIZONTAL_ALIGNMENT_RIGHT, Ui.WARN if int(m["disk"]) > 80 else DIM, 10))
	var connected := OSState.remote_session_for(ip) >= 0
	var access := HBoxContainer.new()
	access.custom_minimum_size = Vector2(128, 0)
	access.add_theme_constant_override("separation", 6)
	row.add_child(access)
	if connected:
		access.add_child(_action("Connected", _noop, 86))
	else:
		access.add_child(_action("Connect", _connect_machine.bind(ip), 86))
	var power := _action("Power off" if on else "Power on", _power_machine.bind(ip, on), 74)
	row.add_child(power)
	var protocol := String(m["protocol"])
	if protocol == "" and on:
		power.tooltip_text = "No remote shell is exposed on this host"
	return row

func _noop() -> void:
	pass

func _connect_machine(ip: String) -> void:
	var result := OSState.connect_machine(ip)
	if not bool(result.get("ok", false)):
		OSState.push_notification("Remote access", String(result["reason"]), ip)
	else:
		OSState.push_notification("Remote access", "Connected to " + ip + " over " + String(result.get("protocol", "RDP")) + ".", "Remote Machines")
	_rebuild()

func _disconnect_machine(ip: String) -> void:
	OSState.disconnect_machine(ip)
	_rebuild()

func _power_machine(ip: String, on: bool) -> void:
	OSState.set_machine_power(ip, not on)
	_rebuild()

# --- Event Viewer --------------------------------------------------------

func _build_events() -> void:
	var counts := OSState.event_counts()
	_stat_row([
		{"title": "EVENTS", "value": str(counts["total"]), "sub": "in the log", "tint": Ui.TEXT},
		{"title": "CRITICAL", "value": str(counts["critical"]), "sub": "needs review", "tint": Ui.DANGER},
		{"title": "WARNING", "value": str(counts["warning"]), "sub": "notable", "tint": Ui.WARN},
		{"title": "ERROR", "value": str(counts["error"]), "sub": "failures", "tint": Color("#ff9d4d")},
	])
	var v := _panel("Event log", "Every subsystem writes here: services, process termination, accounts, network changes, remote sessions and file operations.")
	var tools := HBoxContainer.new()
	tools.add_theme_constant_override("separation", 8)
	v.add_child(tools)
	tools.add_child(Ui.label("Source", 9, DIM))
	var source_pick := OptionButton.new()
	source_pick.focus_mode = Control.FOCUS_NONE
	source_pick.custom_minimum_size = Vector2(118, 26)
	source_pick.add_theme_font_size_override("font_size", 10)
	source_pick.add_theme_stylebox_override("normal", Ui.box(Color(1, 1, 1, 0.06), 6, LINE))
	source_pick.add_theme_stylebox_override("hover", Ui.box(Color(1, 1, 1, 0.1), 6, LINE))
	source_pick.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	var sources: Array = ["All"]
	for s in OSState.event_sources():
		sources.append(String(s))
	var picked := 0
	for i in range(sources.size()):
		source_pick.add_item(String(sources[i]))
		if String(sources[i]) == _event_source:
			picked = i
	source_pick.selected = picked
	source_pick.item_selected.connect(_on_event_source)
	tools.add_child(source_pick)
	tools.add_child(Ui.label("Level", 9, DIM))
	var level_pick := OptionButton.new()
	level_pick.focus_mode = Control.FOCUS_NONE
	level_pick.custom_minimum_size = Vector2(104, 26)
	level_pick.add_theme_font_size_override("font_size", 10)
	level_pick.add_theme_stylebox_override("normal", Ui.box(Color(1, 1, 1, 0.06), 6, LINE))
	level_pick.add_theme_stylebox_override("hover", Ui.box(Color(1, 1, 1, 0.1), 6, LINE))
	level_pick.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	var levels: Array = ["All", "Information", "Warning", "Error", "Critical"]
	for i in range(levels.size()):
		level_pick.add_item(String(levels[i]))
		if String(levels[i]) == _event_level:
			level_pick.selected = i
	level_pick.item_selected.connect(_on_event_level)
	tools.add_child(level_pick)
	var search := LineEdit.new()
	search.text = _event_search
	search.placeholder_text = "Filter text · Enter"
	search.custom_minimum_size = Vector2(0, 26)
	search.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	search.add_theme_font_size_override("font_size", 10)
	search.add_theme_stylebox_override("normal", Ui.box(Color(1, 1, 1, 0.06), 6, LINE))
	search.add_theme_stylebox_override("focus", Ui.box(Color(1, 1, 1, 0.08), 6, Ui.ACCENT))
	search.text_submitted.connect(_on_event_search)
	tools.add_child(search)
	tools.add_child(_action("Clear log", _clear_events, 84))
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 8)
	v.add_child(head)
	head.add_child(_cell("Time", 78, false, HORIZONTAL_ALIGNMENT_LEFT, DIM, 9))
	head.add_child(_cell("Level", 76, false, HORIZONTAL_ALIGNMENT_LEFT, DIM, 9))
	head.add_child(_cell("Source", 78, false, HORIZONTAL_ALIGNMENT_LEFT, DIM, 9))
	head.add_child(_cell("ID", 52, false, HORIZONTAL_ALIGNMENT_RIGHT, DIM, 9))
	head.add_child(_cell("Computer", 122, false, HORIZONTAL_ALIGNMENT_LEFT, DIM, 9))
	head.add_child(_cell("Message", 0, true, HORIZONTAL_ALIGNMENT_LEFT, DIM, 9))
	var listed := OSState.filtered_events(_event_source, _event_search, _event_level)
	if listed.is_empty():
		v.add_child(Ui.label("No events match this filter.", 10, DIM))
	for raw in listed:
		var e: Dictionary = raw
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 8)
		row.custom_minimum_size = Vector2(0, 22)
		v.add_child(row)
		row.add_child(_cell(String(e.get("time", "")), 78, false, HORIZONTAL_ALIGNMENT_LEFT, DIM, 9))
		var level := String(e.get("level", "Information"))
		var tint := Ui.OK if level == "Information" else (Ui.WARN if level == "Warning" else (Ui.DANGER if level == "Critical" else Color("#ff9d4d")))
		row.add_child(_cell(level, 76, false, HORIZONTAL_ALIGNMENT_LEFT, tint, 9))
		row.add_child(_cell(String(e.get("source", "")), 78, false, HORIZONTAL_ALIGNMENT_LEFT, DIM, 9))
		row.add_child(_cell(str(int(e.get("event_id", 0))), 52, false, HORIZONTAL_ALIGNMENT_RIGHT, DIM, 9))
		row.add_child(_cell(String(e.get("computer", "")), 122, false, HORIZONTAL_ALIGNMENT_LEFT, DIM, 9))
		var message := _cell(String(e.get("message", "")), 0, true, HORIZONTAL_ALIGNMENT_LEFT, Ui.TEXT, 9)
		message.tooltip_text = String(e.get("message", ""))
		row.add_child(message)

func _on_event_source(index: int) -> void:
	var sources: Array = ["All"]
	for s in OSState.event_sources():
		sources.append(String(s))
	_event_source = String(sources[index]) if index >= 0 and index < sources.size() else "All"
	_rebuild()

func _on_event_level(index: int) -> void:
	var levels: Array = ["All", "Information", "Warning", "Error", "Critical"]
	_event_level = String(levels[index]) if index >= 0 and index < levels.size() else "All"
	_rebuild()

func _on_event_search(text: String) -> void:
	_event_search = text
	_rebuild()

func _clear_events() -> void:
	var dialog := ConfirmDialog.ask(self, "Clear event log", "Clearing the log removes every event. The clear itself is recorded.", "Clear", true)
	if dialog != null:
		dialog.answered.connect(_on_clear_events)

func _on_clear_events(ok: bool) -> void:
	if not ok:
		return
	OSState.clear_event_log()
	_rebuild()

# --- Storage -------------------------------------------------------------

func _build_storage() -> void:
	var disks := OSState.storage_disks_view()
	var total_gb := 0.0
	var used_gb := 0.0
	for raw in disks:
		for volume in (raw as Dictionary)["volumes"]:
			total_gb += float((volume as Dictionary)["total_gb"])
			used_gb += float((volume as Dictionary)["used_gb"])
	_stat_row([
		{"title": "VOLUMES", "value": str(OSState.storage_volumes.size()), "sub": str(disks.size()) + " disks", "tint": Ui.TEXT},
		{"title": "USED", "value": "%.0f GB" % used_gb, "sub": "of %.0f GB" % total_gb, "tint": Ui.ACCENT},
		{"title": "FREE", "value": "%.0f GB" % maxf(total_gb - used_gb, 0.0), "sub": "across all volumes", "tint": Ui.OK},
		{"title": "HEALTH", "value": "Check disk 1", "sub": "USB enclosure", "tint": Ui.WARN},
	])
	for raw in disks:
		_disk_panel(raw)
	if OSState.volume_by_id(_selected_volume).is_empty():
		_selected_volume = "C:"
	_permissions_panel()

func _disk_panel(raw: Dictionary) -> void:
	var disk: Dictionary = raw
	var v := _panel(String(disk["disk"]) + " · " + String(disk["model"]), String(disk["bus"]) + " · %.0f GB · %d°C · %s" % [float(disk["size_gb"]), int(disk["temperature"]), String(disk["health"])])
	for raw_v in (disk["volumes"] as Array):
		var volume: Dictionary = raw_v
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 10)
		v.add_child(row)
		var col := VBoxContainer.new()
		col.add_theme_constant_override("separation", 2)
		col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(col)
		col.add_child(Ui.label(String(volume["id"]) + " " + String(volume["label"]) + " · " + String(volume["fs"]), 10, Ui.TEXT))
		var bar := ProgressBar.new()
		bar.custom_minimum_size = Vector2(0, 7)
		bar.show_percentage = false
		bar.max_value = 100.0
		bar.value = float(volume["percent"])
		bar.add_theme_stylebox_override("background", Ui.box(Color(1, 1, 1, 0.08), 3))
		bar.add_theme_stylebox_override("fill", Ui.box(Ui.DANGER if float(volume["percent"]) > 88.0 else Ui.ACCENT, 3))
		col.add_child(bar)
		var caption := "%.1f GB free of %.1f GB · %s" % [float(volume["free_gb"]), float(volume["total_gb"]), String(volume["status"])]
		if bool(volume.get("boot", false)):
			caption += " · system volume"
		col.add_child(Ui.label(caption, 9, DIM))
		if String(volume.get("path", "")) != "":
			row.add_child(_action("Permissions", _show_permissions.bind(String(volume["id"])), 100))
		else:
			row.add_child(_cell("No mailbox path", 100, false, HORIZONTAL_ALIGNMENT_RIGHT, Ui.TEXT_FAINT, 9))

func _show_permissions(volume_id: String) -> void:
	_selected_volume = volume_id
	_acl_path = "/Documents"
	_rebuild()

func _permissions_panel() -> void:
	var v := _panel("Filesystem permissions", "Access control on a simulated path. Changes are recorded as security events and survive the session.")
	var bar := HBoxContainer.new()
	bar.add_theme_constant_override("separation", 8)
	v.add_child(bar)
	var folders: Array = ["/", "/Documents", "/Downloads", "/Desktop", "/Pictures", "/Recycle Bin"]
	var pick := OptionButton.new()
	pick.focus_mode = Control.FOCUS_NONE
	pick.custom_minimum_size = Vector2(156, 26)
	pick.add_theme_font_size_override("font_size", 10)
	pick.add_theme_stylebox_override("normal", Ui.box(Color(1, 1, 1, 0.06), 6, LINE))
	pick.add_theme_stylebox_override("hover", Ui.box(Color(1, 1, 1, 0.1), 6, LINE))
	pick.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	for i in range(folders.size()):
		pick.add_item(String(folders[i]))
		if String(folders[i]) == _acl_path:
			pick.selected = i
	pick.item_selected.connect(_on_acl_path)
	bar.add_child(pick)
	var owner := Ui.label("Owner: " + String(OSState.username) + " · " + OSState.acl_text(_acl_path), 9, DIM)
	owner.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	owner.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	bar.add_child(owner)
	for raw in OSState.folder_acl(_acl_path):
		var entry: Dictionary = raw
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 8)
		v.add_child(row)
		var principal := String(entry["principal"])
		row.add_child(UiIcon.new("user" if principal != "SYSTEM" else "gear", 12, DIM))
		row.add_child(_cell(principal, 150, false, HORIZONTAL_ALIGNMENT_LEFT, Ui.TEXT, 10))
		row.add_child(_cell("Allow" if bool(entry["allow"]) else "Deny", 56, false, HORIZONTAL_ALIGNMENT_LEFT, Ui.OK if bool(entry["allow"]) else Ui.DANGER, 10))
		row.add_child(_cell(String(entry["level"]), 0, true, HORIZONTAL_ALIGNMENT_LEFT, DIM, 10))
		row.add_child(_cell("Inherited" if bool(entry["inherited"]) else "Explicit", 80, false, HORIZONTAL_ALIGNMENT_RIGHT, DIM, 9))
		if not bool(entry["inherited"]):
			row.add_child(_action("Remove", _remove_acl.bind(_acl_path, principal), 76))
	var editor := HBoxContainer.new()
	editor.add_theme_constant_override("separation", 8)
	v.add_child(editor)
	editor.add_child(Ui.label("Grant", 9, DIM))
	var who := OptionButton.new()
	who.focus_mode = Control.FOCUS_NONE
	who.custom_minimum_size = Vector2(140, 26)
	who.add_theme_font_size_override("font_size", 10)
	who.add_theme_stylebox_override("normal", Ui.box(Color(1, 1, 1, 0.06), 6, LINE))
	who.add_theme_stylebox_override("hover", Ui.box(Color(1, 1, 1, 0.1), 6, LINE))
	who.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	var principals: Array = ["Administrators", "SYSTEM", "Users"]
	for a in OSState.accounts:
		if not principals.has(String((a as Dictionary)["name"])):
			principals.append(String((a as Dictionary)["name"]))
	for i in range(principals.size()):
		who.add_item(String(principals[i]))
		if String(principals[i]) == _acl_principal:
			who.selected = i
	editor.add_child(who)
	var rights := OptionButton.new()
	rights.focus_mode = Control.FOCUS_NONE
	rights.custom_minimum_size = Vector2(126, 26)
	rights.add_theme_font_size_override("font_size", 10)
	rights.add_theme_stylebox_override("normal", Ui.box(Color(1, 1, 1, 0.06), 6, LINE))
	rights.add_theme_stylebox_override("hover", Ui.box(Color(1, 1, 1, 0.1), 6, LINE))
	rights.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	for i in range(OSState.ACL_LEVELS.size()):
		rights.add_item(String(OSState.ACL_LEVELS[i]))
		if String(OSState.ACL_LEVELS[i]) == _acl_level:
			rights.selected = i
	editor.add_child(rights)
	editor.add_child(_action("Apply", _apply_acl.bind(who, rights), 78))

func _on_acl_path(index: int) -> void:
	var folders: Array = ["/", "/Documents", "/Downloads", "/Desktop", "/Pictures", "/Recycle Bin"]
	_acl_path = String(folders[index]) if index >= 0 and index < folders.size() else "/Documents"
	_rebuild()

func _apply_acl(who: OptionButton, rights: OptionButton) -> void:
	if who == null or rights == null or not is_instance_valid(who) or not is_instance_valid(rights):
		return
	_acl_principal = who.get_item_text(who.selected)
	_acl_level = rights.get_item_text(rights.selected)
	OSState.set_acl_entry(_acl_path, _acl_principal, _acl_level, true)
	_rebuild()

func _remove_acl(path: String, principal: String) -> void:
	OSState.remove_acl_entry(path, principal)
	_rebuild()

# --- Live refresh --------------------------------------------------------

func _tick() -> void:
	if not is_visible_in_tree():
		return
	match _page:
		"processes":
			_rebuild()
		"network", "machines":
			_rebuild()
