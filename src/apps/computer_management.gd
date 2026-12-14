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
	{"id": "domain", "label": "Domain Users & Groups", "icon": "user", "hint": "OUs, domain groups, joined computers and password policy"},
	{"id": "gpo", "label": "Group Policy", "icon": "shield", "hint": "Policies linked to an OU, and the computers they reach"},
	{"id": "network", "label": "Network", "icon": "wifi", "hint": "Interfaces, routing, connections and VPN"},
	{"id": "machines", "label": "Remote Machines", "icon": "monitor", "hint": "Independently simulated computers"},
	{"id": "events", "label": "Event Viewer", "icon": "notes", "hint": "System, security and application events"},
	{"id": "registry", "label": "Registry", "icon": "gear", "hint": "Policy and service configuration values"},
	{"id": "storage", "label": "Storage", "icon": "archive", "hint": "Disks, partitions, volumes and permissions"},
	{"id": "firewall", "label": "Firewall", "icon": "shield", "hint": "Inbound and outbound rules on this workstation"},
	{"id": "schedule", "label": "Task Scheduler", "icon": "clock", "hint": "Scheduled tasks and the persistence they leave behind"},
	{"id": "backup", "label": "Backup & Recovery", "icon": "archive", "hint": "Jobs, versions, integrity, off-site copies and restore"},
]

var _page := "processes"
var _nav: Dictionary = {}
var _body: VBoxContainer
var _scroll: ScrollContainer
var _title: Label
var _subtitle: Label
var _timer: Timer

var _selected_pid := -1
var _selected_account := ""
var _selected_volume := "C:"
var _reg_key := "HKLM\\SOFTWARE\\VANTA\\Agent"
var _reg_type := "String"
var _reg_name := ""
var _reg_data := ""
var _iface_name := "Ethernet"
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
	_selected_account = OSState.session_user()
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
	_title = Ui.strong(Loc.t("computer.title", "Computer Management"), 14, Ui.TEXT)
	col.add_child(_title)
	_subtitle = Ui.label("", 9, DIM)
	_subtitle.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	col.add_child(_subtitle)
	row.add_child(Ui.pill(OSState.machine_name, DIM))
	row.add_child(Ui.pill(OSState.session_user() + " · " + ("Administrator" if OSState.is_admin_account(OSState.session_user()) else "Standard user"), Ui.WARN if OSState.is_admin_account(OSState.session_user()) else DIM))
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
		b.flat = false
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
		"domain":
			_build_domain()
		"gpo":
			_build_gpo()
		"network":
			_build_network()
		"machines":
			_build_machines()
		"events":
			_build_events()
		"registry":
			_build_registry()
		"storage":
			_build_storage()
		"firewall":
			_build_firewall()
		"schedule":
			_build_schedule()
		"backup":
			_build_backup()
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
		OSState.note_process_inspected(_selected_pid)
		_details_panel(OSState.process_details(_selected_pid))

func _process_row(p: Dictionary) -> Control:
	var pid := int(p["pid"])
	var selected := pid == _selected_pid
	var depth := int(p.get("depth", 0))
	var b := Button.new()
	b.flat = false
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
	var lifecycle := HBoxContainer.new()
	lifecycle.add_theme_constant_override("separation", 8)
	v.add_child(lifecycle)
	var status := OSState.process_status(int(d["pid"]))
	var runtime: Dictionary = OSState.process_runtime_entry(int(d["pid"]))
	var note := Ui.label("State: " + status + " · restarts " + str(int(runtime.get("restarts", 0))), 9, DIM)
	note.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	note.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	lifecycle.add_child(note)
	if status == "Stopped" or status == "Crashed":
		lifecycle.add_child(_action("Start", _start_single.bind(int(d["pid"])), 78))
	lifecycle.add_child(_action("Restart", _restart_single.bind(int(d["pid"])), 84))
	lifecycle.add_child(_action("Simulate crash", _crash_single.bind(int(d["pid"])), 120))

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

func _start_single(pid: int) -> void:
	OSState.start_process(pid)
	OSState.notify("Process " + str(pid) + " started.")
	_rebuild()

func _restart_single(pid: int) -> void:
	var result := OSState.restart_process(pid)
	OSState.notify(String(result.get("reason", "")) if not bool(result.get("ok", false)) else "Process " + str(pid) + " restarted.")
	_rebuild()

func _crash_single(pid: int) -> void:
	var result := OSState.crash_process(pid)
	if not bool(result.get("ok", false)):
		OSState.notify(String(result.get("reason", "That process could not be crashed.")))
		_rebuild()
		return
	match String(result.get("recovery", "none")):
		"restarted":
			OSState.notify(String(result["name"]) + " crashed; the service recovery policy restarted it.")
		"stopped", "failed":
			OSState.notify(String(result["name"]) + " crashed and its service stayed stopped.")
		_:
			OSState.notify(String(result["name"]) + " crashed.")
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
	var v := _panel("Services", "Dependencies gate startup: a service will not start while something it needs is stopped, and stopping a service takes its dependents down with it.")
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 8)
	v.add_child(head)
	head.add_child(_cell("Service", 138, false, HORIZONTAL_ALIGNMENT_LEFT, DIM, 9))
	head.add_child(_cell("Description", 0, true, HORIZONTAL_ALIGNMENT_LEFT, DIM, 9))
	head.add_child(_cell("Startup", 92, false, HORIZONTAL_ALIGNMENT_LEFT, DIM, 9))
	head.add_child(_cell("Depends on", 108, false, HORIZONTAL_ALIGNMENT_LEFT, DIM, 9))
	head.add_child(_cell("PID", 50, false, HORIZONTAL_ALIGNMENT_RIGHT, DIM, 9))
	head.add_child(_cell("Status", 88, false, HORIZONTAL_ALIGNMENT_LEFT, DIM, 9))
	head.add_child(_cell("", 206, false, HORIZONTAL_ALIGNMENT_RIGHT, DIM, 9))
	for s in OSState.services:
		var service: Dictionary = s
		var service_name := String(service["name"])
		var running_now: bool = String(service["status"]) == "Running"
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 8)
		v.add_child(row)
		row.add_child(_cell(service_name, 138, false, HORIZONTAL_ALIGNMENT_LEFT, Ui.TEXT, 10))
		row.add_child(_cell(String(service["description"]), 0, true, HORIZONTAL_ALIGNMENT_LEFT, DIM, 10))
		row.add_child(_action(String(service["start"]), _cycle_start_type.bind(service_name), 92))
		var depends: Array = service.get("depends", [])
		var blocker: bool = not OSState.service_start_blockers(service_name).is_empty()
		var depends_text := "—" if depends.is_empty() else ", ".join(PackedStringArray(depends))
		row.add_child(_cell(depends_text, 108, false, HORIZONTAL_ALIGNMENT_LEFT, Ui.DANGER if blocker else DIM, 9))
		var pid := OSState.service_pid(service_name)
		row.add_child(_cell(str(pid) if pid > 0 else "—", 50, false, HORIZONTAL_ALIGNMENT_RIGHT, DIM, 10))
		var status := HBoxContainer.new()
		status.custom_minimum_size = Vector2(88, 0)
		status.add_theme_constant_override("separation", 6)
		row.add_child(status)
		status.add_child(UiIcon.new("dot", 8, Ui.OK if running_now else DIM))
		status.add_child(Ui.label("Running" if running_now else "Stopped", 10, Ui.OK if running_now else DIM))
		var actions := HBoxContainer.new()
		actions.custom_minimum_size = Vector2(206, 0)
		actions.add_theme_constant_override("separation", 6)
		row.add_child(actions)
		actions.add_child(_action("Stop" if running_now else "Start", _toggle_service.bind(service_name, running_now), 74))
		actions.add_child(_action("Restart", _restart_service.bind(service_name), 68))
		actions.add_child(_action("Crash", _crash_service.bind(service_name), 62))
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
	if not OSState.set_service(service_name, not running):
		OSState.notify(OSState.last_denial if OSState.last_denial != "" else "That service could not be changed.")
	_rebuild()

func _cycle_start_type(service_name: String) -> void:
	var service := OSState.service_by_name(service_name)
	if service.is_empty():
		return
	var order: Array = ["Automatic", "Manual", "Disabled"]
	var at := order.find(String(service["start"]))
	var next := String(order[(maxi(at, 0) + 1) % order.size()])
	var error := OSState.set_service_start_type(service_name, next)
	if error != "":
		OSState.notify(error)
	_rebuild()

func _restart_service(service_name: String) -> void:
	var error := OSState.restart_service(service_name)
	if error != "":
		OSState.notify(error)
	_rebuild()

func _crash_service(service_name: String) -> void:
	var pid := OSState.service_pid(service_name)
	if pid <= 0:
		OSState.notify("That service has no running process to crash.")
		return
	var result := OSState.crash_process(pid)
	if not bool(result.get("ok", false)):
		OSState.notify(String(result.get("reason", "That process could not be crashed.")))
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
		{"title": "SIGNED IN", "value": OSState.session_user(), "sub": "Administrator" if OSState.is_admin_account(OSState.session_user()) else "Standard user", "tint": Ui.OK},
		{"title": "SESSIONS", "value": str(OSState.logon_sessions.size()), "sub": "interactive and remote", "tint": Ui.ACCENT},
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
		b.flat = false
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
		var account_status := OSState.account_status(name)
		var status_color := Ui.OK
		if account_status == "Locked out" or account_status == "Disabled":
			status_color = Ui.DANGER
		elif account_status != "Enabled":
			status_color = Ui.WARN
		row.add_child(_cell(account_status, 104, false, HORIZONTAL_ALIGNMENT_LEFT, status_color, 10))
		v.add_child(b)
	var add := HBoxContainer.new()
	add.add_theme_constant_override("separation", 8)
	v.add_child(add)
	var hint := Ui.label("Group membership decides what an account may do; the privileges panel shows the result. Signing in as a standard user changes what every tool allows.", 9, DIM)
	hint.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hint.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	add.add_child(hint)
	add.add_child(_action("Lock workstation", _lock_workstation, 118))
	add.add_child(_action("Add account", _add_account, 108))
	if _selected_account != "" and not OSState.account_by_name(_selected_account).is_empty():
		_account_panel(OSState.account_by_name(_selected_account))
	_sessions_panel()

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
	if OSState.account_locked(name):
		actions.add_child(_action("Unlock", _unlock_account.bind(name), 78))
	if name != OSState.session_user():
		actions.add_child(_action("Sign in as", _sign_in_as.bind(name), 96))
	else:
		actions.add_child(_action("Change password", _change_password.bind(name), 124))
	actions.add_child(_action("Delete account", _delete_account.bind(name), 112))
	var facts := Ui.label("Status: " + OSState.account_status(name) + " · password age %d day%s · %s · %d failed attempt%s" % [
		int(account.get("password_age", 0)),
		"" if int(account.get("password_age", 0)) == 1 else "s",
		("password expired" if OSState.password_expired(name) else ("expires in %d days" % OSState.password_days_left(name) if OSState.password_days_left(name) >= 0 else "password never expires")),
		int(account.get("failed", 0)),
		"" if int(account.get("failed", 0)) == 1 else "s",
	])
	facts.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v.add_child(facts)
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
	var inherited: Array = []
	for group in OSState.groups_for_account(name):
		var known := OSState.group_by_name(String(group))
		if (known.get("members", []) as Array).has(name):
			inherited.append(String(group))
		else:
			inherited.append(String(group) + " (inherited)")
	privileges.add_child(Ui.label("Effective groups: " + (" · ".join(PackedStringArray(inherited)) if not inherited.is_empty() else "none"), 9, DIM))

func _sessions_panel() -> void:
	var v := _panel("Logon sessions", "Every successful sign-in is a session with its own method, source and start time. Signing in on the lock screen or over Remote Desktop appears here.")
	if OSState.logon_sessions.is_empty():
		v.add_child(Ui.label("No sessions recorded.", 10, DIM))
		return
	for raw in OSState.logon_sessions:
		var session: Dictionary = raw
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 8)
		v.add_child(row)
		row.add_child(UiIcon.new("user", 12, Ui.OK if String(session.get("method", "")) == "Console" else Ui.ACCENT))
		var who := Ui.label(String(session.get("account", "")) + " · " + String(session.get("method", "")) + " from " + String(session.get("source", "")), 10, Ui.TEXT)
		who.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(who)
		row.add_child(_cell("since " + String(session.get("started", "")), 90, false, HORIZONTAL_ALIGNMENT_RIGHT, DIM, 10))
		if String(session.get("method", "")) != "Console":
			row.add_child(_action("Sign out", _end_session.bind(int(session.get("id", 0))), 84))

func _end_session(id: int) -> void:
	OSState.end_logon_session(id)
	_rebuild()

func _unlock_account(name: String) -> void:
	if OSState.unlock_account(name):
		OSState.notify(name + " is unlocked.")
	_rebuild()

func _sign_in_as(name: String) -> void:
	var dialog := TextPromptDialog.ask_secret(self, "Sign in as " + name, "Password for " + name + ". The console session switches and privileges change with it.")
	if dialog != null:
		dialog.answered.connect(_on_sign_in.bind(name))

func _on_sign_in(password: String, name: String) -> void:
	var result := OSState.switch_account(name, password)
	if bool(result.get("ok", false)):
		OSState.notify(String(result["reason"]))
		_selected_account = OSState.session_user()
	else:
		OSState.notify(String(result.get("reason", "Sign-in failed.")))
	_rebuild()

func _change_password(name: String) -> void:
	var dialog := TextPromptDialog.ask_secret(self, "Change password", "Current password for " + name + ".", "Continue")
	if dialog != null:
		dialog.answered.connect(_on_current_password.bind(name))

func _on_current_password(current: String, name: String) -> void:
	var dialog := TextPromptDialog.ask_secret(self, "New password", "New password for " + name + " · at least 8 characters.", "Change")
	if dialog != null:
		dialog.answered.connect(_on_new_password.bind(name, current))

func _on_new_password(fresh: String, name: String, current: String) -> void:
	var message := OSState.change_own_password(name, current, fresh)
	OSState.notify(message)
	_rebuild()

func _lock_workstation() -> void:
	var main = get_tree().current_scene
	if main != null and main.has_method("lock"):
		main.call("lock")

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

# --- Domain and Group Policy --------------------------------------------
# The domain page is the other half of the permission engine: group membership
# here decides what a share lets a player read.
func _build_domain() -> void:
	var joined := OSState.joined_computers()
	var mine := OSState.domain_groups_for(OSState.session_user())
	_stat_row([
		{"title": "DOMAIN", "value": OSState.domain.to_upper(), "sub": "Directory service", "tint": Ui.TEXT},
		{"title": "ACCOUNTS", "value": str(OSState.domain_users.size()), "sub": "in the directory", "tint": Ui.ACCENT},
		{"title": "GROUPS", "value": str(OSState.domain_groups.size()), "sub": "security groups", "tint": Color("#b197fc")},
		{"title": "JOINED", "value": str(joined.size()), "sub": "computers", "tint": Ui.OK},
	])
	var ous := _panel("Organisational units", "A policy is linked to an OU, so one change lands on every computer in it.")
	for raw in OSState.domain_ous:
		var ou: Dictionary = raw
		var count := 0
		for host in joined:
			if String((host as Dictionary)["ou"]) == String(ou["name"]):
				count += 1
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 8)
		ous.add_child(row)
		row.add_child(UiIcon.new("folder", 12, Ui.TEXT_DIM))
		var name_cell := _cell(String(ou["name"]), 110, false, HORIZONTAL_ALIGNMENT_LEFT, Ui.TEXT, 10)
		row.add_child(name_cell)
		var path_cell := _cell(String(ou["path"]), 0, true, HORIZONTAL_ALIGNMENT_LEFT, DIM, 10)
		row.add_child(path_cell)
		row.add_child(_cell(str(count) + " computers", 96, false, HORIZONTAL_ALIGNMENT_RIGHT, DIM, 10))
	var groups := _panel("Domain groups", "Membership is transitive and feeds the permission engine: the signed-in account is " + OSState.session_user() + ", a member of " + (" · ".join(PackedStringArray(mine)) if not mine.is_empty() else "no domain group") + ".")
	for raw in OSState.domain_groups:
		var group: Dictionary = raw
		var group_name := String(group["name"])
		var members: Array = group["members"]
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 8)
		groups.add_child(row)
		row.add_child(UiIcon.new("dot", 8, Ui.OK if mine.has(group_name) else DIM))
		row.add_child(_cell(group_name, 128, false, HORIZONTAL_ALIGNMENT_LEFT, Ui.TEXT, 10))
		var desc := _cell(String(group.get("description", "")), 0, true, HORIZONTAL_ALIGNMENT_LEFT, DIM, 10)
		row.add_child(desc)
		row.add_child(_cell("Members: " + ", ".join(PackedStringArray(members)), 230, false, HORIZONTAL_ALIGNMENT_LEFT, DIM, 9))
		var account := _selected_account if _selected_account != "" else OSState.session_user()
		var member := members.has(account)
		row.add_child(_action("Leave" if member else "Join", _domain_membership.bind(group_name, account, member), 72))
	var computers := _panel("Domain-joined computers", "Only a joined computer reads domain policy. A gateway or firewall appliance is not a member.")
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 8)
	computers.add_child(head)
	head.add_child(_cell("Computer", 150, false, HORIZONTAL_ALIGNMENT_LEFT, DIM, 9))
	head.add_child(_cell("Role", 0, true, HORIZONTAL_ALIGNMENT_LEFT, DIM, 9))
	head.add_child(_cell("OU", 104, false, HORIZONTAL_ALIGNMENT_LEFT, DIM, 9))
	head.add_child(_cell("Applied policy", 190, false, HORIZONTAL_ALIGNMENT_LEFT, DIM, 9))
	for raw in joined:
		var host: Dictionary = raw
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 8)
		computers.add_child(row)
		row.add_child(_cell(String(host["hostname"]), 150, false, HORIZONTAL_ALIGNMENT_LEFT, Ui.TEXT, 10))
		row.add_child(_cell(String(host["role"]), 0, true, HORIZONTAL_ALIGNMENT_LEFT, DIM, 10))
		row.add_child(_cell(String(host["ou"]), 104, false, HORIZONTAL_ALIGNMENT_LEFT, DIM, 10))
		row.add_child(_cell(", ".join(PackedStringArray(host["policies"])) if not (host["policies"] as Array).is_empty() else "None", 190, false, HORIZONTAL_ALIGNMENT_LEFT, Ui.ACCENT if not (host["policies"] as Array).is_empty() else DIM, 9))
	var password := _panel("Password and lockout policy", "The domain sets the floor for every member account; the local account page still shows the result for this machine.")
	var policy_rows := [
		["Minimum password length", str(int(OSState.password_policy.get("min_length", 8))) + " characters"],
		["Lockout threshold", str(int(OSState.password_policy.get("lockout_threshold", 5))) + " failed attempts"],
		["Lockout duration", str(int(OSState.password_policy.get("lockout_minutes", 3))) + " minutes"],
		["Maximum password age", str(int(OSState.password_policy.get("max_age_days", 90))) + " days"],
		["Complexity", "Required" if bool(OSState.password_policy.get("complexity", true)) else "Off"],
	]
	for pair in policy_rows:
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 8)
		password.add_child(row)
		row.add_child(_cell(String(pair[0]), 190, false, HORIZONTAL_ALIGNMENT_LEFT, DIM, 10))
		row.add_child(_cell(String(pair[1]), 0, true, HORIZONTAL_ALIGNMENT_LEFT, Ui.TEXT, 10))

func _domain_membership(group_name: String, account: String, member: bool) -> void:
	var message := OSState.remove_domain_member(group_name, account) if member else OSState.add_domain_member(group_name, account)
	if message != "":
		OSState.notify(message)
	_rebuild()

func _build_gpo() -> void:
	var enabled := 0
	for raw in OSState.group_policies:
		if bool((raw as Dictionary).get("enabled", true)):
			enabled += 1
	var joined := OSState.joined_computers()
	_stat_row([
		{"title": "POLICIES", "value": str(OSState.group_policies.size()), "sub": "linked to an OU", "tint": Ui.TEXT},
		{"title": "ENABLED", "value": str(enabled), "sub": "applied now", "tint": Ui.OK},
		{"title": "COMPUTERS", "value": str(joined.size()), "sub": "joined and reading policy", "tint": Ui.ACCENT},
		{"title": "DOMAIN", "value": OSState.domain.to_upper(), "sub": "policy store", "tint": Color("#b197fc")},
	])
	var v := _panel("Group Policy objects", "A policy applies to every joined computer in its OU. Enabling Share access restriction changes what the share layer allows on each of those servers.")
	for raw in OSState.group_policies:
		var policy: Dictionary = raw
		var policy_name := String(policy["name"])
		var hosts: Array = OSState.policy_hosts(policy_name)
		var on := bool(policy.get("enabled", true))
		var card := PanelContainer.new()
		card.add_theme_stylebox_override("panel", Ui.box(Color(1, 1, 1, 0.03), 7, Color(1, 1, 1, 0.06)))
		v.add_child(card)
		var m := MarginContainer.new()
		m.add_theme_constant_override("margin_left", 10)
		m.add_theme_constant_override("margin_right", 10)
		m.add_theme_constant_override("margin_top", 8)
		m.add_theme_constant_override("margin_bottom", 8)
		card.add_child(m)
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 8)
		m.add_child(row)
		row.add_child(UiIcon.new("shield", 14, Ui.OK if on else DIM))
		var col := VBoxContainer.new()
		col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		col.add_theme_constant_override("separation", 1)
		row.add_child(col)
		col.add_child(Ui.label(policy_name, 11, Ui.TEXT))
		var setting := Ui.label(String(policy["setting"]) + " = " + String(policy["value"]) + " · OU " + String(policy["ou"]) + " · " + String(policy.get("description", "")), 9, DIM)
		setting.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		col.add_child(setting)
		row.add_child(_cell(str(hosts.size()) + " computer" + ("" if hosts.size() == 1 else "s"), 100, false, HORIZONTAL_ALIGNMENT_RIGHT, DIM, 9))
		row.add_child(_action("Disable" if on else "Enable", _toggle_policy.bind(policy_name, on), 78))

func _toggle_policy(policy_name: String, was_enabled: bool) -> void:
	if OSState.set_group_policy_enabled(policy_name, not was_enabled):
		OSState.notify(policy_name + (" disabled." if was_enabled else " enabled."))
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
			row.add_child(_action("Configure", _configure_interface.bind(String(iface["name"])), 84))
			row.add_child(_action("Disable" if enabled else "Enable", _toggle_interface.bind(String(iface["name"]), enabled), 78))
	_adapter_editor()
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

func _configure_interface(interface_name: String) -> void:
	_iface_name = interface_name
	_rebuild()

func _field(text: String, width: int, placeholder: String) -> LineEdit:
	var edit := LineEdit.new()
	edit.text = text
	edit.placeholder_text = placeholder
	edit.custom_minimum_size = Vector2(width, 26)
	edit.add_theme_font_size_override("font_size", 10)
	edit.add_theme_stylebox_override("normal", Ui.box(Color(1, 1, 1, 0.06), 6, LINE))
	edit.add_theme_stylebox_override("focus", Ui.box(Color(1, 1, 1, 0.08), 6, Ui.ACCENT))
	return edit

func _adapter_editor() -> void:
	var iface := OSState.interface_by_name(_iface_name)
	if iface.is_empty() or String(iface["type"]) == "loopback":
		return
	var v := _panel("Configure " + String(iface["name"]), "Address, mask, gateway and DNS belong to the adapter. Changing the active adapter moves the routes and every tool that reports the local address.")
	var fields := HBoxContainer.new()
	fields.add_theme_constant_override("separation", 8)
	v.add_child(fields)
	fields.add_child(Ui.label("IP", 9, DIM))
	var ip := _field(String(iface.get("ip", "")), 118, "10.20.4.17")
	fields.add_child(ip)
	fields.add_child(Ui.label("Mask", 9, DIM))
	var mask := _field(String(iface.get("mask", "")), 118, "255.255.255.0")
	fields.add_child(mask)
	fields.add_child(Ui.label("Gateway", 9, DIM))
	var address_gateway := _field(String(iface.get("gateway", "")), 118, "10.20.4.1")
	fields.add_child(address_gateway)
	fields.add_child(Ui.label("DNS", 9, DIM))
	var dns := _field(String(iface.get("dns", "")), 0, "10.20.0.10, 10.20.0.11")
	dns.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	fields.add_child(dns)
	var actions := HBoxContainer.new()
	actions.add_theme_constant_override("separation", 8)
	v.add_child(actions)
	actions.add_child(Ui.label("DHCP: " + ("enabled" if bool(iface.get("dhcp", false)) else "static"), 9, DIM))
	actions.add_child(_action("Disable DHCP" if bool(iface.get("dhcp", false)) else "Enable DHCP", _toggle_dhcp.bind(String(iface["name"]), bool(iface.get("dhcp", false))), 112))
	actions.add_child(_action("Apply address", _apply_address.bind(String(iface["name"]), ip, mask, address_gateway), 110))
	actions.add_child(_action("Apply DNS", _apply_dns.bind(String(iface["name"]), dns), 92))
	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	spacer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	actions.add_child(spacer)
	actions.add_child(_action("Flush DNS cache", _flush_dns, 118))

func _toggle_dhcp(interface_name: String, on: bool) -> void:
	var error := OSState.set_interface_dhcp(interface_name, not on)
	if error != "":
		OSState.notify(error)
	_rebuild()

func _apply_address(interface_name: String, ip: LineEdit, mask: LineEdit, address_gateway: LineEdit) -> void:
	if ip == null or not is_instance_valid(ip) or mask == null or not is_instance_valid(mask) or address_gateway == null or not is_instance_valid(address_gateway):
		return
	var error := OSState.set_interface_address(interface_name, ip.text, mask.text, address_gateway.text)
	OSState.notify(error if error != "" else "Address applied to " + interface_name + ".")
	_rebuild()

func _apply_dns(interface_name: String, dns: LineEdit) -> void:
	if dns == null or not is_instance_valid(dns):
		return
	var error := OSState.set_interface_dns(interface_name, dns.text)
	OSState.notify(error if error != "" else "DNS servers applied to " + interface_name + ".")
	_rebuild()

func _flush_dns() -> void:
	var cleared := OSState.flush_dns()
	OSState.notify("DNS cache flushed (%d entries)." % cleared)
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
	if OSState.is_sandbox():
		var tools := HBoxContainer.new()
		tools.add_theme_constant_override("separation", 8)
		tools.add_child(_action("New machine", _new_machine, 110))
		var note := Ui.label("Sandbox: add a computer to the asset list, then use it like any other host.", 9, DIM)
		note.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		tools.add_child(note)
		v.add_child(tools)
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
	access.custom_minimum_size = Vector2(196, 0)
	access.add_theme_constant_override("separation", 6)
	row.add_child(access)
	var protocol := String(m["protocol"])
	var desktop := _action("Desktop", _open_remote_desktop.bind(ip), 76)
	desktop.disabled = not on or protocol == ""
	desktop.tooltip_text = "Open " + String(m["hostname"]) + " as its own desktop" if protocol != "" else "No remote shell is exposed on this host"
	access.add_child(desktop)
	if connected:
		access.add_child(_action("Connected", _noop, 86))
	else:
		access.add_child(_action("Connect", _connect_machine.bind(ip), 86))
	var power := _action("Power off" if on else "Power on", _power_machine.bind(ip, on), 74)
	row.add_child(power)
	if protocol == "" and on:
		power.tooltip_text = "No remote shell is exposed on this host"
	if OSState.is_sandbox() and OSState.is_custom_host(ip):
		row.add_child(_action("Remove", _remove_machine.bind(ip), 74))
	return row

func _new_machine() -> void:
	var dialog := TextPromptDialog.ask(self, "New sandbox machine", "Hostname for the new computer", "lab-host-01", "Create")
	if dialog != null:
		dialog.answered.connect(_create_machine)

func _create_machine(hostname: String) -> void:
	var error := OSState.create_sandbox_host(hostname, "Sandbox machine", "Ubuntu 24.04 LTS", "10.20.4.0/24", "")
	if error != "":
		OSState.push_notification("New machine", error, "Remote Machines")
		return
	_rebuild()

func _remove_machine(ip: String) -> void:
	var dialog := ConfirmDialog.ask(self, "Remove machine", "Remove " + ip + " from the sandbox asset list? Its remote state is discarded.", "Remove", true)
	if dialog != null:
		dialog.answered.connect(_on_remove_machine.bind(ip))

func _on_remove_machine(ok: bool, ip: String) -> void:
	if ok and OSState.remove_sandbox_host(ip):
		_rebuild()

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

func _open_remote_desktop(ip: String) -> void:
	var layer = get_tree().get_first_node_in_group("window_layer")
	if layer != null:
		layer.open("rdp", {"ip": ip})

# --- Event Viewer --------------------------------------------------------

func _build_events() -> void:
	var counts := OSState.event_counts()
	_stat_row([
		{"title": "EVENTS", "value": str(counts["total"]), "sub": "in the log", "tint": Ui.TEXT},
		{"title": "CRITICAL", "value": str(counts["critical"]), "sub": "needs review", "tint": Ui.DANGER},
		{"title": "WARNING", "value": str(counts["warning"]), "sub": "notable", "tint": Ui.WARN},
		{"title": "ERROR", "value": str(counts["error"]), "sub": "failures", "tint": Color("#ff9d4d")},
	])
	var incidents := OSState.correlation_incidents()
	var related := _panel("Correlated incidents", "Rules read this log and connect entries from different subsystems into one incident. A denial sweep, a failed sign-in spree or protection being stopped is more than a list of rows.")
	if incidents.is_empty():
		related.add_child(Ui.label("No incidents correlate yet. The rules need a second related event.", 10, DIM))
	for raw in incidents:
		var incident: Dictionary = raw
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 8)
		related.add_child(row)
		var tint := Ui.DANGER if String(incident["severity"]) == "Critical" else Ui.WARN
		row.add_child(UiIcon.new("shield", 12, tint))
		var title := Ui.label(String(incident["title"]), 10, Ui.TEXT)
		title.custom_minimum_size = Vector2(196, 0)
		row.add_child(title)
		row.add_child(_cell(String(incident["severity"]), 70, false, HORIZONTAL_ALIGNMENT_LEFT, tint, 9))
		row.add_child(_cell(str(int(incident["count"])) + " events", 78, false, HORIZONTAL_ALIGNMENT_RIGHT, DIM, 9))
		var detail := _cell(String(incident["detail"]), 0, true, HORIZONTAL_ALIGNMENT_LEFT, DIM, 9)
		detail.tooltip_text = String(incident["detail"])
		row.add_child(detail)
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
	var total_gb := maxf(float(disk["size_gb"]), 1.0)
	var layout := HBoxContainer.new()
	layout.add_theme_constant_override("separation", 3)
	v.add_child(layout)
	for raw_p in disk.get("partitions", []):
		var part: Dictionary = raw_p
		var chip := PanelContainer.new()
		chip.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		chip.size_flags_stretch_ratio = maxf(float(part["size_gb"]) / total_gb, 0.03)
		chip.add_theme_stylebox_override("panel", Ui.box(Color(Ui.ACCENT.r, Ui.ACCENT.g, Ui.ACCENT.b, 0.26), 3, Color(Ui.ACCENT.r, Ui.ACCENT.g, Ui.ACCENT.b, 0.4)))
		var tag := Ui.label("P%d · %s · %.1f GB" % [int(part["index"]), String(part["label"]), float(part["size_gb"])], 8, DIM)
		tag.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		chip.add_child(tag)
		layout.add_child(chip)
	var free_space := OSState.disk_unallocated(String(disk["disk"]))
	if free_space >= 1.0:
		var spare := PanelContainer.new()
		spare.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		spare.size_flags_stretch_ratio = maxf(free_space / total_gb, 0.03)
		spare.add_theme_stylebox_override("panel", Ui.box(Color(1, 1, 1, 0.05), 3, LINE))
		var spare_label := Ui.label("Unallocated · %.1f GB" % free_space, 8, Ui.TEXT_FAINT)
		spare_label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		spare.add_child(spare_label)
		layout.add_child(spare)
		var add_row := HBoxContainer.new()
		add_row.add_theme_constant_override("separation", 8)
		v.add_child(add_row)
		var hint := Ui.label("%.1f GB is unallocated on this disk." % free_space, 9, DIM)
		hint.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		hint.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		add_row.add_child(hint)
		add_row.add_child(_action("New volume", _new_volume.bind(String(disk["disk"]), free_space), 104))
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
	var owner := Ui.label("Owner: " + OSState.session_user() + " · " + OSState.acl_text(_acl_path), 9, DIM)
	owner.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	owner.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	bar.add_child(owner)
	var rights_line := HBoxContainer.new()
	rights_line.add_theme_constant_override("separation", 6)
	v.add_child(rights_line)
	var who_label := Ui.label("Rights for " + OSState.session_user(), 9, DIM)
	who_label.custom_minimum_size = Vector2(148, 0)
	rights_line.add_child(who_label)
	var held := OSState.effective_rights(_acl_path)
	for right in OSState.RIGHTS:
		var granted := bool(held.get(right, false))
		rights_line.add_child(Ui.pill(String(OSState.RIGHTS_LABEL.get(right, right)) + ("" if granted else " · no"), Ui.OK if granted else Ui.DANGER))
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

func _new_volume(disk_name: String, free_space: float) -> void:
	var dialog := ConfirmDialog.ask(self, "New volume", "Format %.1f GB of unallocated space on %s as NTFS and mount it under /Volumes?" % [free_space, disk_name], "Format", false)
	if dialog != null:
		dialog.answered.connect(_on_new_volume.bind(disk_name, free_space))

func _on_new_volume(ok: bool, disk_name: String, free_space: float) -> void:
	if not ok:
		return
	var letters: Array = ["F", "G", "H", "I", "J"]
	var letter := ""
	for candidate in letters:
		if OSState.volume_by_id(String(candidate) + ":").is_empty():
			letter = String(candidate)
			break
	if letter == "":
		OSState.notify("No free drive letter is available.")
		return
	var error := OSState.create_volume(disk_name, letter, "DATA " + letter, free_space)
	if error != "":
		OSState.notify(error)
	else:
		OSState.notify("Volume " + letter + ": created on " + disk_name + ".")
	_rebuild()

# --- Registry ------------------------------------------------------------

func _build_registry() -> void:
	var keys := OSState.registry_keys()
	if not keys.has(_reg_key):
		_reg_key = String(keys[0]) if not keys.is_empty() else ""
	var value_count := 0
	for raw in keys:
		value_count += OSState.registry_values(String(raw)).size()
	_stat_row([
		{"title": "KEYS", "value": str(keys.size()), "sub": "simulated hives", "tint": Ui.TEXT},
		{"title": "VALUES", "value": str(value_count), "sub": "across all keys", "tint": Ui.ACCENT},
		{"title": "TASK MANAGER", "value": "Blocked" if OSState.registry_dword(OSState.TASK_MANAGER_POLICY, "DisableTaskMgr", 0) == 1 else "Allowed", "sub": "policy", "tint": Ui.DANGER if OSState.registry_dword(OSState.TASK_MANAGER_POLICY, "DisableTaskMgr", 0) == 1 else Ui.OK},
		{"title": "REMOTE DESKTOP", "value": "Enabled" if OSState.registry_dword(OSState.REG_TSCONFIG, "fDenyTSConnections", 1) == 0 else "Denied", "sub": "fDenyTSConnections", "tint": Ui.WARN},
	])
	var v := _panel("Registry editor", "These values are policy: DisableTaskMgr blocks Task Manager, NoDesktopIcons hides the desktop, and a service's Start value changes its startup type. Editing requires an administrator.")
	var bar := HBoxContainer.new()
	bar.add_theme_constant_override("separation", 8)
	v.add_child(bar)
	var pick := OptionButton.new()
	pick.focus_mode = Control.FOCUS_NONE
	pick.custom_minimum_size = Vector2(430, 26)
	pick.add_theme_font_size_override("font_size", 10)
	pick.add_theme_stylebox_override("normal", Ui.box(Color(1, 1, 1, 0.06), 6, LINE))
	pick.add_theme_stylebox_override("hover", Ui.box(Color(1, 1, 1, 0.1), 6, LINE))
	pick.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	for index in range(keys.size()):
		pick.add_item(String(keys[index]))
		if String(keys[index]) == _reg_key:
			pick.selected = index
	pick.item_selected.connect(_on_reg_key)
	bar.add_child(pick)
	bar.add_child(_action("Edit value", _registry_edit, 92))
	bar.add_child(_action("New value", _registry_new, 92))
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 8)
	v.add_child(head)
	head.add_child(_cell("Name", 190, false, HORIZONTAL_ALIGNMENT_LEFT, DIM, 9))
	head.add_child(_cell("Type", 84, false, HORIZONTAL_ALIGNMENT_LEFT, DIM, 9))
	head.add_child(_cell("Data", 0, true, HORIZONTAL_ALIGNMENT_LEFT, DIM, 9))
	head.add_child(_cell("", 150, false, HORIZONTAL_ALIGNMENT_RIGHT, DIM, 9))
	var values := OSState.registry_values(_reg_key)
	if values.is_empty():
		v.add_child(Ui.label("This key has no values.", 10, DIM))
	var names: Array = values.keys()
	names.sort()
	for raw_name in names:
		var value_name := String(raw_name)
		var entry: Dictionary = values[value_name]
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 8)
		v.add_child(row)
		row.add_child(_cell(value_name, 190, false, HORIZONTAL_ALIGNMENT_LEFT, Ui.TEXT, 10))
		row.add_child(_cell(String(entry.get("type", "String")), 84, false, HORIZONTAL_ALIGNMENT_LEFT, DIM, 9))
		row.add_child(_cell(String(entry.get("data", "")), 0, true, HORIZONTAL_ALIGNMENT_LEFT, DIM, 10))
		var actions := HBoxContainer.new()
		actions.custom_minimum_size = Vector2(150, 0)
		actions.add_theme_constant_override("separation", 6)
		row.add_child(actions)
		actions.add_child(_action("Edit", _registry_load.bind(value_name), 64))
		actions.add_child(_action("Delete", _registry_delete.bind(value_name), 72))
	var editor := HBoxContainer.new()
	editor.add_theme_constant_override("separation", 8)
	v.add_child(editor)
	editor.add_child(Ui.label("Name", 9, DIM))
	var name_field := _field(_reg_name, 150, "Value name")
	editor.add_child(name_field)
	var kind_pick := OptionButton.new()
	kind_pick.focus_mode = Control.FOCUS_NONE
	kind_pick.custom_minimum_size = Vector2(96, 26)
	kind_pick.add_theme_font_size_override("font_size", 10)
	kind_pick.add_theme_stylebox_override("normal", Ui.box(Color(1, 1, 1, 0.06), 6, LINE))
	kind_pick.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	for index in range(OSState.REG_VALUE_TYPES.size()):
		kind_pick.add_item(String(OSState.REG_VALUE_TYPES[index]))
		if String(OSState.REG_VALUE_TYPES[index]) == _reg_type:
			kind_pick.selected = index
	editor.add_child(kind_pick)
	var data_field := _field(_reg_data, 0, "Value data")
	data_field.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	editor.add_child(data_field)
	editor.add_child(_action("Write", _registry_write.bind(name_field, kind_pick, data_field), 74))
	var reset := _action("Apply policy", OSState.apply_registry, 96)
	reset.tooltip_text = "Re-apply every policy value to the machine"
	editor.add_child(reset)

func _on_reg_key(index: int) -> void:
	var keys := OSState.registry_keys()
	if index >= 0 and index < keys.size():
		_reg_key = String(keys[index])
		_reg_name = ""
		_reg_data = ""
	_rebuild()

func _registry_edit() -> void:
	OSState.notify("Choose a value's Edit button to load it into the editor.")

func _registry_new() -> void:
	_reg_name = ""
	_reg_data = ""
	_reg_type = "String"
	_rebuild()

func _registry_load(value_name: String) -> void:
	_reg_name = value_name
	_reg_type = OSState.registry_value_type(_reg_key, value_name)
	_reg_data = OSState.registry_string(_reg_key, value_name, "")
	_rebuild()

func _registry_write(name_field: LineEdit, kind_pick: OptionButton, data_field: LineEdit) -> void:
	if name_field == null or not is_instance_valid(name_field) or kind_pick == null or not is_instance_valid(kind_pick) or data_field == null or not is_instance_valid(data_field):
		return
	_reg_name = name_field.text
	_reg_type = kind_pick.get_item_text(kind_pick.selected)
	_reg_data = data_field.text
	var error := OSState.registry_set(_reg_key, _reg_name, _reg_type, _reg_data)
	OSState.notify(error if error != "" else "Registry value written.")
	_rebuild()

func _registry_delete(value_name: String) -> void:
	var error := OSState.registry_delete(_reg_key, value_name)
	if error != "":
		OSState.notify(error)
	_rebuild()

# --- Live refresh --------------------------------------------------------

# --- Firewall ------------------------------------------------------------

func _build_firewall() -> void:
	var active := 0
	var blocks := 0
	for raw in OSState.firewall_rows():
		var rule: Dictionary = raw
		if bool(rule["enabled"]):
			active += 1
		if String(rule["action"]) == "Block":
			blocks += 1
	_stat_row([
		{"title": "PROFILE", "value": "Domain", "sub": "Workstation policy", "tint": Ui.TEXT},
		{"title": "ACTIVE RULES", "value": str(active), "sub": "of " + str(OSState.firewall_rows().size()), "tint": Ui.OK},
		{"title": "BLOCK RULES", "value": str(blocks), "sub": "Inbound and outbound", "tint": Ui.DANGER},
		{"title": "BLOCKED IPS", "value": str(OSState.blocked_ips.size()), "sub": "Installed at dmz-fw-01", "tint": Color("#b197fc")},
	])
	var v := _panel("Rules for " + OSState.machine_name, "Disabling an inbound allow rule closes that port to the network; enabling a block rule drops the traffic. Every change writes a 5157 or 5158 event.")
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 8)
	v.add_child(head)
	head.add_child(_cell("Rule", 0, true, HORIZONTAL_ALIGNMENT_LEFT, DIM, 9))
	head.add_child(_cell("Direction", 76, false, HORIZONTAL_ALIGNMENT_LEFT, DIM, 9))
	head.add_child(_cell("Protocol", 88, false, HORIZONTAL_ALIGNMENT_LEFT, DIM, 9))
	head.add_child(_cell("Remote", 132, false, HORIZONTAL_ALIGNMENT_LEFT, DIM, 9))
	head.add_child(_cell("Action", 62, false, HORIZONTAL_ALIGNMENT_LEFT, DIM, 9))
	head.add_child(_cell("State", 68, false, HORIZONTAL_ALIGNMENT_LEFT, DIM, 9))
	head.add_child(_cell("", 84, false, HORIZONTAL_ALIGNMENT_RIGHT, DIM, 9))
	for raw in OSState.firewall_rows():
		var rule2: Dictionary = raw
		var enabled := bool(rule2["enabled"])
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 8)
		v.add_child(row)
		row.add_child(_cell(String(rule2["name"]), 0, true, HORIZONTAL_ALIGNMENT_LEFT, Ui.TEXT, 10))
		row.add_child(_cell(String(rule2["direction"]), 76, false, HORIZONTAL_ALIGNMENT_LEFT, DIM, 10))
		row.add_child(_cell(String(rule2["protocol"]) + " " + str(int(rule2["port"])), 88, false, HORIZONTAL_ALIGNMENT_LEFT, DIM, 10))
		row.add_child(_cell(String(rule2["remote"]), 132, false, HORIZONTAL_ALIGNMENT_LEFT, DIM, 10))
		row.add_child(_cell(String(rule2["action"]), 62, false, HORIZONTAL_ALIGNMENT_LEFT, Ui.DANGER if String(rule2["action"]) == "Block" else Ui.OK, 10))
		row.add_child(_cell("Enabled" if enabled else "Disabled", 68, false, HORIZONTAL_ALIGNMENT_LEFT, Ui.OK if enabled else DIM, 10))
		row.add_child(_action("Disable" if enabled else "Enable", _toggle_rule.bind(String(rule2["id"]), enabled), 84))
	if not OSState.isolated_hosts.is_empty():
		var iso := _panel("Isolated hosts")
		for host in OSState.isolated_hosts:
			iso.add_child(Ui.label(String(host) + " · only the management channel stays open", 10, Color("#b197fc")))

func _toggle_rule(id: String, enabled: bool) -> void:
	OSState.notify(OSState.toggle_firewall_rule(id, not enabled))
	OSState.save_if_changed()
	_rebuild()

# --- Task Scheduler ------------------------------------------------------

func _build_schedule() -> void:
	var malicious := 0
	for raw in OSState.scheduled_task_rows():
		if bool((raw as Dictionary)["malicious"]):
			malicious += 1
	_stat_row([
		{"title": "TASKS", "value": str(OSState.scheduled_task_rows().size()), "sub": "Registered on this machine", "tint": Ui.TEXT},
		{"title": "ENABLED", "value": str(_enabled_tasks()), "sub": "Will run on schedule", "tint": Ui.OK},
		{"title": "SUSPICIOUS", "value": str(malicious), "sub": "Binary outside System32", "tint": Ui.DANGER},
		{"title": "NEXT RUN", "value": "05:00", "sub": "Telemetry task", "tint": Color("#ffc25c")},
	])
	var v := _panel("Task Scheduler Library", "A task runs a binary as its stored account. Disabling it stops the run; deleting a task that is also launched from a Run key does not remove the persistence.")
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 8)
	v.add_child(head)
	head.add_child(_cell("Task", 172, false, HORIZONTAL_ALIGNMENT_LEFT, DIM, 9))
	head.add_child(_cell("Program", 0, true, HORIZONTAL_ALIGNMENT_LEFT, DIM, 9))
	head.add_child(_cell("Schedule", 138, false, HORIZONTAL_ALIGNMENT_LEFT, DIM, 9))
	head.add_child(_cell("Run as", 74, false, HORIZONTAL_ALIGNMENT_LEFT, DIM, 9))
	head.add_child(_cell("State", 66, false, HORIZONTAL_ALIGNMENT_LEFT, DIM, 9))
	head.add_child(_cell("", 216, false, HORIZONTAL_ALIGNMENT_RIGHT, DIM, 9))
	for raw in OSState.scheduled_task_rows():
		var task: Dictionary = raw
		var enabled := bool(task["enabled"])
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 8)
		v.add_child(row)
		var name_color := Ui.DANGER if bool(task["malicious"]) else Ui.TEXT
		row.add_child(_cell(String(task["name"]), 172, false, HORIZONTAL_ALIGNMENT_LEFT, name_color, 10))
		row.add_child(_cell(String(task["binary"]), 0, true, HORIZONTAL_ALIGNMENT_LEFT, DIM, 10))
		row.add_child(_cell(String(task["schedule"]), 138, false, HORIZONTAL_ALIGNMENT_LEFT, DIM, 10))
		row.add_child(_cell(String(task["user"]), 74, false, HORIZONTAL_ALIGNMENT_LEFT, DIM, 10))
		row.add_child(_cell("Ready" if enabled else "Disabled", 66, false, HORIZONTAL_ALIGNMENT_LEFT, Ui.OK if enabled else DIM, 10))
		row.add_child(_action("Run now", _run_task.bind(String(task["id"])), 74))
		row.add_child(_action("Disable" if enabled else "Enable", _toggle_task.bind(String(task["id"]), enabled), 74))
		row.add_child(_action("Delete", _delete_task.bind(String(task["id"])), 64))
	var hint := Ui.label("HKLM\\Software\\Microsoft\\Windows\\CurrentVersion\\Run is checked by the scheduled-task service on every start.", 9, DIM)
	hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v.add_child(hint)

func _build_backup() -> void:
	var summary := OSState.backup_summary()
	_stat_row([
		{"title": "JOBS", "value": str(summary["jobs"]), "sub": "Scheduled backup jobs", "tint": Ui.TEXT},
		{"title": "VERSIONS", "value": str(summary["versions"]), "sub": "Restore points", "tint": Ui.ACCENT},
		{"title": "RPO", "value": str(int(summary["rpo_minutes"]) / 60) + "h", "sub": "Longest data loss", "tint": Color("#ffc25c")},
		{"title": "RTO", "value": str(int(summary["rto_minutes"]) / 60) + "h", "sub": "Longest restore time", "tint": Color("#ffc25c")},
		{"title": "OFF SITE", "value": str(summary["offsite"]), "sub": "Versions outside the site", "tint": Ui.OK},
	])
	var v := _panel("Backup jobs", "A job writes a version to its target. Verify checks the manifest, and Restore writes the files in that version back to the disk.")
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 8)
	v.add_child(head)
	head.add_child(_cell("Job", 168, false, HORIZONTAL_ALIGNMENT_LEFT, DIM, 9))
	head.add_child(_cell("Source", 0, true, HORIZONTAL_ALIGNMENT_LEFT, DIM, 9))
	head.add_child(_cell("Schedule", 118, false, HORIZONTAL_ALIGNMENT_LEFT, DIM, 9))
	head.add_child(_cell("Last", 58, false, HORIZONTAL_ALIGNMENT_LEFT, DIM, 9))
	head.add_child(_cell("State", 92, false, HORIZONTAL_ALIGNMENT_LEFT, DIM, 9))
	head.add_child(_cell("", 214, false, HORIZONTAL_ALIGNMENT_RIGHT, DIM, 9))
	for raw in OSState.backup_rows():
		var job: Dictionary = raw
		var id := String(job["id"])
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 8)
		v.add_child(row)
		row.add_child(_cell(String(job["name"]), 168, false, HORIZONTAL_ALIGNMENT_LEFT, Ui.TEXT, 10))
		row.add_child(_cell(String(job["source"]) + " → " + String(job["target"]), 0, true, HORIZONTAL_ALIGNMENT_LEFT, DIM, 10))
		row.add_child(_cell(String(job["schedule"]), 118, false, HORIZONTAL_ALIGNMENT_LEFT, DIM, 10))
		row.add_child(_cell(String(job["last"]), 58, false, HORIZONTAL_ALIGNMENT_LEFT, DIM, 10))
		var status := String(job.get("status", "Unknown"))
		row.add_child(_cell(status, 92, false, HORIZONTAL_ALIGNMENT_LEFT, Ui.OK if status == "Success" else Ui.DANGER, 10))
		row.add_child(_action("Run now", _run_backup.bind(id), 68))
		row.add_child(_action("Verify", _verify_backup.bind(id), 58))
		row.add_child(_action("Off-site", _offsite_backup.bind(id), 66))
	var versions := _panel("Versions", "Restore writes the files in a version back to the disk. A version with no file data can only prove the job ran.")
	var vhead := HBoxContainer.new()
	vhead.add_theme_constant_override("separation", 8)
	versions.add_child(vhead)
	vhead.add_child(_cell("Version", 82, false, HORIZONTAL_ALIGNMENT_LEFT, DIM, 9))
	vhead.add_child(_cell("When", 74, false, HORIZONTAL_ALIGNMENT_LEFT, DIM, 9))
	vhead.add_child(_cell("Kind", 92, false, HORIZONTAL_ALIGNMENT_LEFT, DIM, 9))
	vhead.add_child(_cell("Files", 58, false, HORIZONTAL_ALIGNMENT_LEFT, DIM, 9))
	vhead.add_child(_cell("Integrity", 0, true, HORIZONTAL_ALIGNMENT_LEFT, DIM, 9))
	vhead.add_child(_cell("", 84, false, HORIZONTAL_ALIGNMENT_RIGHT, DIM, 9))
	for raw in OSState.backup_rows():
		var job: Dictionary = raw
		for entry in (job.get("versions", []) as Array):
			var version: Dictionary = entry
			var vrow := HBoxContainer.new()
			vrow.add_theme_constant_override("separation", 8)
			versions.add_child(vrow)
			vrow.add_child(_cell(String(version["id"]), 82, false, HORIZONTAL_ALIGNMENT_LEFT, Ui.TEXT, 10))
			vrow.add_child(_cell(String(version.get("when", "")), 74, false, HORIZONTAL_ALIGNMENT_LEFT, DIM, 10))
			vrow.add_child(_cell(String(version.get("kind", "")), 92, false, HORIZONTAL_ALIGNMENT_LEFT, DIM, 10))
			vrow.add_child(_cell(str(int(version.get("files", 0))), 58, false, HORIZONTAL_ALIGNMENT_LEFT, DIM, 10))
			var integrity := "Verified" if bool(version.get("verified", false)) else "Unchecked"
			if bool(version.get("offsite", false)):
				integrity += " · off site"
			vrow.add_child(_cell(integrity, 0, true, HORIZONTAL_ALIGNMENT_LEFT, Ui.OK if bool(version.get("verified", false)) else DIM, 10))
			vrow.add_child(_action("Restore", _restore_backup.bind(String(version["id"])), 84))
	if OSState.encrypted_paths.is_empty():
		var clean := _panel("Encrypted files", "No file on this machine is encrypted. A pack can start with a share already locked.")
		clean.add_child(_cell("Nothing to restore.", 0, true, HORIZONTAL_ALIGNMENT_LEFT, DIM, 10))
	else:
		var locked := _panel("Encrypted files", "These files are unreadable. Restore a clean version to make them readable again.")
		for path in OSState.encrypted_paths:
			locked.add_child(_cell(String(path), 0, true, HORIZONTAL_ALIGNMENT_LEFT, Ui.DANGER, 10))

func _run_backup(id: String) -> void:
	var version := OSState.run_backup(id)
	OSState.notify("Backup wrote " + version + "." if version.begins_with("v-") else version)
	OSState.save_if_changed()
	_rebuild()

func _verify_backup(id: String) -> void:
	OSState.notify(OSState.verify_backup(id))
	OSState.save_if_changed()
	_rebuild()

func _offsite_backup(id: String) -> void:
	OSState.notify(OSState.send_backup_offsite(id))
	OSState.save_if_changed()
	_rebuild()

func _restore_backup(version_id: String) -> void:
	OSState.notify(OSState.restore_backup(version_id))
	OSState.save_if_changed()
	_rebuild()

func _enabled_tasks() -> int:
	var count := 0
	for raw in OSState.scheduled_task_rows():
		if bool((raw as Dictionary)["enabled"]):
			count += 1
	return count

func _run_task(id: String) -> void:
	for raw in OSState.scheduled_task_rows():
		var task: Dictionary = raw
		if String(task["id"]) != id:
			continue
		if not bool(task["enabled"]):
			OSState.notify(String(task["name"]) + " is disabled and did not run.")
			return
		OSState.log_event("Security", 4688, "Critical" if bool(task["malicious"]) else "Information", OSState.machine_name, "A new process has been created by the task scheduler: " + String(task["binary"]) + " as " + String(task["user"]) + ".", bool(task["malicious"]))
		if bool(task["malicious"]):
			OSState.record_traffic(OSState.local_ip, "185.220.101.45", "TLS", "Client Hello (SNI: update-checker.example) · scheduled beacon", 0, 443)
		OSState.notify("Scheduled task " + String(task["name"]) + " started " + String(task["binary"]) + ".")
		return

func _toggle_task(id: String, enabled: bool) -> void:
	OSState.notify(OSState.toggle_scheduled_task(id, not enabled))
	OSState.save_if_changed()
	_rebuild()

func _delete_task(id: String) -> void:
	OSState.notify(OSState.delete_scheduled_task(id))
	OSState.save_if_changed()
	_rebuild()

func _tick() -> void:
	if not is_visible_in_tree():
		return
	match _page:
		"processes":
			_rebuild()
		"network", "machines":
			_rebuild()
