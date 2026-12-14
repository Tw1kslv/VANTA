class_name SocSentinel
extends Control

# The queue, the feed and the incidents all read OSState; triage and
# containment write back to it, so the alert list is no longer a picture.

const BG := Color("#0d1017")
const SIDE := Color("#0a0c11")
const CARD := Color("#161a24")
const LINE := Color("#2b3140")
const DIM := Color("#a6adbb")

const VIEWS := [
	{"id": "overview", "label": "Overview", "icon": "grid"},
	{"id": "monitor", "label": "Real-time Monitor", "icon": "monitor"},
	{"id": "search", "label": "SIEM Search", "icon": "search"},
	{"id": "alerts", "label": "Alerts", "icon": "bell"},
	{"id": "rules", "label": "Detection Rules", "icon": "code"},
	{"id": "incidents", "label": "Incidents", "icon": "file"},
	{"id": "playbooks", "label": "Playbooks", "icon": "code"},
	{"id": "vulnscan", "label": "Vulnerability Mgmt", "icon": "gear"},
	{"id": "report", "label": "Reports", "icon": "notes"},
]

var _view := "overview"
var _nav: Dictionary = {}
var _body: VBoxContainer
var _heading: Label
var _alert_filter := "All"
var _selected := ""
var _search_text := ""
var _search_mode := "logs"
var _results: VBoxContainer
var _map_host := ""
var _rule_test := ""
var _busy := false

func _ready() -> void:
	var bg := ColorRect.new()
	bg.color = BG
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(bg)
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var root := HBoxContainer.new()
	add_child(root)
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.add_theme_constant_override("separation", 0)
	root.add_child(_sidebar())
	root.add_child(_main())
	OSState.event_log_changed.connect(_on_live_change)
	show_view("overview")

func _on_live_change() -> void:
	if _busy or _body == null:
		return
	if _view == "monitor" or _view == "overview" or _view == "incidents":
		_rebuild()

func show_view(id: String) -> void:
	if id == "vulnscan" or id == "report":
		_open_app(id, {})
		OSState.notify(id.capitalize() + " opened in its own window.")
		return
	_view = id
	if _heading != null:
		_heading.text = _view_title()
	for key in _nav.keys():
		_style_nav(_nav[key], String(key) == id)
	_rebuild()

func _view_title() -> String:
	for v in VIEWS:
		if String(v["id"]) == _view:
			return Loc.t("soc.view." + _view, String(v["label"]))
	return Loc.t("soc.view.overview", "Overview")

func _rebuild() -> void:
	if _body == null:
		return
	_busy = true
	for c in _body.get_children():
		_body.remove_child(c)
		c.queue_free()
	match _view:
		"monitor":
			_build_monitor()
		"search":
			_build_search()
		"alerts":
			_build_alerts()
		"rules":
			_build_rules()
		"incidents":
			_build_incidents()
		"playbooks":
			_build_playbooks()
		_:
			_build_overview()
	_busy = false

func _sidebar() -> Control:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", Ui.box(SIDE, 0))
	p.custom_minimum_size = Vector2(212, 0)
	var m := MarginContainer.new()
	m.add_theme_constant_override("margin_left", 12)
	m.add_theme_constant_override("margin_right", 12)
	m.add_theme_constant_override("margin_top", 14)
	m.add_theme_constant_override("margin_bottom", 12)
	p.add_child(m)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 5)
	m.add_child(v)
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 9)
	v.add_child(head)
	head.add_child(UiIcon.new("shield", 24, Ui.ACCENT))
	var hv := VBoxContainer.new()
	hv.add_theme_constant_override("separation", -4)
	head.add_child(hv)
	hv.add_child(Ui.label(Loc.t("soc.title", "SOC Sentinel"), 14, Ui.TEXT))
	hv.add_child(Ui.label(Loc.t("soc.subtitle", "Real-time Security Ops"), 9, DIM))
	v.add_child(Ui.gap(8))
	for def in VIEWS:
		var view_id := String(def["id"])
		var b := _nav_row(view_id, Loc.t("soc.view." + view_id, String(def["label"])), String(def["icon"]))
		_nav[String(def["id"])] = b
		v.add_child(b)
	var fill := Control.new()
	fill.size_flags_vertical = Control.SIZE_EXPAND_FILL
	fill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_child(fill)
	v.add_child(Ui.label("DATA SOURCES", 9, DIM))
	for src in [["Windows Logs", true], ["Firewall", true], ["EDR", true], ["DNS Logs", not OSState.is_host_isolated("acme-web-01")], ["CloudTrail", false]]:
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 7)
		v.add_child(row)
		row.add_child(UiIcon.new("dot", 8, Ui.OK if bool(src[1]) else Ui.WARN))
		row.add_child(Ui.label(String(src[0]), 10, DIM))
	var sources_all := Ui.flat_button("Open Log Analyzer  ›", 10)
	sources_all.focus_mode = Control.FOCUS_NONE
	sources_all.pressed.connect(_open_app.bind("logs", {}))
	v.add_child(sources_all)
	return p

func _nav_row(id: String, text: String, kind: String) -> Button:
	var b := Button.new()
	b.flat = false
	b.focus_mode = Control.FOCUS_NONE
	b.custom_minimum_size = Vector2(0, 31)
	b.add_theme_stylebox_override("normal", Ui.box(Color(0, 0, 0, 0), 6))
	b.add_theme_stylebox_override("hover", Ui.box(Color(1, 1, 1, 0.07), 6))
	b.add_theme_stylebox_override("pressed", Ui.box(Color(1, 1, 1, 0.12), 6))
	b.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	var row := HBoxContainer.new()
	b.add_child(row)
	row.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	row.offset_left = 8
	row.offset_right = -8
	row.add_theme_constant_override("separation", 8)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(UiIcon.new(kind, 14, DIM))
	var l := Ui.label(text, 11, DIM)
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(l)
	if id == "alerts":
		var open_count := OSState.open_incidents()
		if open_count > 0:
			row.add_child(Ui.pill(str(open_count), Ui.DANGER))
	b.pressed.connect(show_view.bind(id))
	return b

func _style_nav(b: Button, active: bool) -> void:
	b.add_theme_stylebox_override("normal", Ui.box(Color(Ui.ACCENT.r, Ui.ACCENT.g, Ui.ACCENT.b, 0.14) if active else Color(0, 0, 0, 0), 6))
	var row: Node = b.get_child(0)
	var l: Label = row.get_child(1)
	l.add_theme_color_override("font_color", Ui.TEXT if active else DIM)

func _main() -> Control:
	var v := VBoxContainer.new()
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.add_theme_constant_override("separation", 0)
	v.add_child(_topbar())
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	v.add_child(scroll)
	var m := MarginContainer.new()
	m.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	m.add_theme_constant_override("margin_left", 14)
	m.add_theme_constant_override("margin_right", 14)
	m.add_theme_constant_override("margin_top", 12)
	m.add_theme_constant_override("margin_bottom", 12)
	scroll.add_child(m)
	_body = VBoxContainer.new()
	_body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_body.add_theme_constant_override("separation", 10)
	m.add_child(_body)
	return v

func _topbar() -> Control:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", Ui.box(Color("#12151e"), 0, LINE))
	var m := MarginContainer.new()
	m.add_theme_constant_override("margin_left", 16)
	m.add_theme_constant_override("margin_right", 16)
	m.add_theme_constant_override("margin_top", 9)
	m.add_theme_constant_override("margin_bottom", 9)
	p.add_child(m)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	m.add_child(row)
	_heading = Ui.label("Overview", 12, Ui.TEXT)
	row.add_child(_heading)
	row.add_child(Ui.pill("Live", Ui.OK))
	var fill := Control.new()
	fill.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(fill)
	row.add_child(Ui.label(OSState.sim_clock_text(), 10, DIM))
	var user := HBoxContainer.new()
	user.add_theme_constant_override("separation", 6)
	row.add_child(user)
	user.add_child(UiIcon.new("user", 20, Ui.ACCENT))
	var who := VBoxContainer.new()
	who.add_theme_constant_override("separation", -4)
	user.add_child(who)
	who.add_child(Ui.label(OSState.session_user(), 11, Ui.TEXT))
	who.add_child(Ui.label(OSState.user_role, 9, DIM))
	return p

# --- Shared pieces -------------------------------------------------------

func _card(title: String) -> VBoxContainer:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", Ui.box(CARD, 10, LINE))
	var m := MarginContainer.new()
	m.add_theme_constant_override("margin_left", 14)
	m.add_theme_constant_override("margin_right", 14)
	m.add_theme_constant_override("margin_top", 12)
	m.add_theme_constant_override("margin_bottom", 12)
	p.add_child(m)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 8)
	m.add_child(v)
	if title != "":
		var head := HBoxContainer.new()
		v.add_child(head)
		var t := Ui.strong(title, 12, Ui.TEXT)
		t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		head.add_child(t)
	return v

func _panel(v: VBoxContainer) -> Control:
	return v.get_parent().get_parent()

func _fill_row(parent: Container, content: VBoxContainer) -> void:
	var panel: Control = content.get_parent().get_parent()
	panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	parent.add_child(panel)

func _sev_color(text: String) -> Color:
	match text:
		"Critical":
			return Ui.DANGER
		"High":
			return Color("#ffa94d")
		"Medium":
			return Ui.WARN
	return Ui.ACCENT

func _status_color(text: String) -> Color:
	match text:
		"New":
			return Ui.DANGER
		"Investigating":
			return Ui.WARN
		"Blocked":
			return Color("#b197fc")
		"Closed":
			return Ui.OK
	return DIM

func _col(text: String, width: int, size: int, color: Color) -> Label:
	var l := Ui.label(text, size, color)
	l.custom_minimum_size = Vector2(width, 0)
	l.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return l

# --- Overview ------------------------------------------------------------

func _build_overview() -> void:
	_body.add_child(_kpi_row())
	var columns := HBoxContainer.new()
	columns.add_theme_constant_override("separation", 10)
	_body.add_child(columns)
	var left := VBoxContainer.new()
	left.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	left.add_theme_constant_override("separation", 10)
	columns.add_child(left)
	left.add_child(_queue_card())
	left.add_child(_attack_panel())
	var right := VBoxContainer.new()
	right.custom_minimum_size = Vector2(280, 0)
	right.add_theme_constant_override("separation", 10)
	columns.add_child(right)
	right.add_child(_containment_card())
	right.add_child(_distribution_panel())

func _kpi_row() -> Control:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	var stats := OSState.alert_stats()
	var defs := [
		["TOTAL ALERTS", str(int(stats["total"])), "In the queue", Color("#ff6b6b")],
		["CRITICAL", str(int(stats["critical"])), "Needs triage", Color("#ffa94d")],
		["OPEN", str(OSState.open_incidents()), "Not closed or blocked", Color("#b197fc")],
		["BLOCKED IPS", str(OSState.blocked_ips.size()), "At dmz-fw-01", Color("#5cd79a")],
		["ISOLATED", str(OSState.isolated_hosts.size()), "Hosts off the network", Color("#8b9dff")],
	]
	for d in defs:
		var v := _card("")
		_fill_row(row, v)
		v.add_child(Ui.label(String(d[0]), 10, DIM))
		v.add_child(Ui.strong(String(d[1]), 22, Ui.TEXT))
		v.add_child(Ui.label(String(d[2]), 9, d[3]))
	return row

func _queue_card() -> Control:
	var v := _card("")
	var head := HBoxContainer.new()
	v.add_child(head)
	var t := Ui.label("Triage queue", 12, Ui.TEXT)
	t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(t)
	var all := Ui.flat_button("Open the queue  ›", 10)
	all.focus_mode = Control.FOCUS_NONE
	all.pressed.connect(show_view.bind("alerts"))
	head.add_child(all)
	v.add_child(_alert_header())
	var shown := 0
	for a in OSState.alert_rows("All", ""):
		if String(a["status"]) == "Closed":
			continue
		if shown >= 5:
			break
		v.add_child(_alert_row(a))
		shown += 1
	if shown == 0:
		v.add_child(Ui.label("Every alert is closed. Good shift.", 10, DIM))
	return _panel(v)

func _alert_header() -> Control:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	row.add_child(_col("TIME", 62, 9, DIM))
	row.add_child(_col("ALERT", 0, 9, DIM))
	row.add_child(_col("SEVERITY", 70, 9, DIM))
	row.add_child(_col("SOURCE", 100, 9, DIM))
	row.add_child(_col("STATUS", 84, 9, DIM))
	return row

func _alert_row(a: Dictionary) -> Button:
	var b := CyberUi.row_button(30)
	var row := CyberUi.row_content(b)
	row.add_theme_constant_override("separation", 8)
	row.add_child(_col(String(a["time"]), 62, 9, DIM))
	row.add_child(_col(String(a["title"]), 0, 10, Ui.TEXT))
	var sev := HBoxContainer.new()
	sev.custom_minimum_size = Vector2(70, 0)
	sev.add_child(Ui.pill(String(a["severity"]), _sev_color(String(a["severity"]))))
	row.add_child(sev)
	row.add_child(_col(String(a["source"]), 100, 9, DIM))
	row.add_child(_col(String(a["status"]), 84, 9, _status_color(String(a["status"]))))
	b.pressed.connect(_on_alert_picked.bind(String(a["id"])))
	return b

func _on_alert_picked(id: String) -> void:
	_selected = id
	show_view("alerts")

# The map is drawn from the same topology the terminal routes through, so a
# segment, a gateway or a refusal to reach a host is the real rule.
func _attack_panel() -> Control:
	var v := _card("")
	var head := HBoxContainer.new()
	v.add_child(head)
	var t := Ui.label("Network topology", 12, Ui.TEXT)
	t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(t)
	var known := 0
	var unknown := 0
	var segment_count := 0
	for raw in (OSState.topology()["segments"] as Array):
		var segment: Dictionary = raw
		known += int(segment.get("known", 0))
		unknown += int(segment.get("unknown", 0))
		segment_count += 1
	head.add_child(Ui.pill(str(segment_count) + " segments", DIM))
	head.add_child(Ui.pill(str(known) + " known · " + str(unknown) + " unknown", Ui.ACCENT))
	var map := AttackMap.new()
	map.custom_minimum_size = Vector2(0, 190)
	map.host_picked.connect(_on_map_pick)
	v.add_child(map)
	v.add_child(_map_detail())
	return _panel(v)

func _on_map_pick(ip: String) -> void:
	_map_host = ip
	_rebuild()

func _map_detail() -> Control:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	if _map_host == "":
		var hint := Ui.label("Click a host for its card. Unknown dots are ranges a scan has not reached yet.", 10, DIM)
		hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		# A wrapping label has no minimum width, so inside a row it collapsed to
		# one character per line and drew a column of letters under the map.
		hint.custom_minimum_size = Vector2(240, 0)
		hint.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(hint)
		return row
	var host := OSState.host_by_ip(_map_host)
	if host.is_empty():
		row.add_child(Ui.label(_map_host + " is a gateway address with no managed host.", 10, DIM))
		return row
	var ip := String(host["ip"])
	var discovered := OSState.is_discovered(ip)
	var who := Ui.label(String(host["hostname"]) + " · " + String(host["role"]) if discovered else "Unknown host at " + ip, 10, Ui.TEXT)
	who.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	who.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	row.add_child(who)
	var actions := OSState.host_actions(ip)
	for raw in actions:
		var action: Dictionary = raw
		row.add_child(_map_action(String(action["label"]), String(action["id"]), ip))
	return row

func _map_action(text: String, action: String, ip: String) -> Button:
	var b := Ui.flat_button(text + "  ›", 10)
	b.focus_mode = Control.FOCUS_NONE
	b.pressed.connect(_run_map_action.bind(action, ip))
	return b

func _run_map_action(action: String, ip: String) -> void:
	var host := OSState.host_by_ip(ip)
	match action:
		"rdp":
			_open_app("rdp", {"ip": ip})
		"ssh":
			var users: Array = host.get("users", [])
			var user := String(users[0]) if not users.is_empty() else "admin"
			_open_app("terminal", {"command": "ssh " + user + "@" + String(host.get("hostname", ip))})
		"scan":
			var cidr := String(host.get("subnet", ""))
			var found := OSState.discover_subnet(cidr)
			if found > 0:
				OSState.notify("Discovery found " + str(found) + " new host(s) on " + cidr)
			else:
				OSState.notify("Every host on " + cidr + " was already known.")
			_rebuild()

func _containment_card() -> Control:
	var v := _card("")
	var t := Ui.label("Containment", 12, Ui.TEXT)
	v.add_child(t)
	if OSState.blocked_ips.is_empty() and OSState.isolated_hosts.is_empty():
		v.add_child(Ui.label("Nothing is blocked or isolated yet.", 10, DIM))
	for ip in OSState.blocked_ips:
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 6)
		v.add_child(row)
		row.add_child(UiIcon.new("dot", 7, Ui.OK))
		row.add_child(Ui.label("Blocked " + String(ip), 10, Ui.TEXT))
	for host in OSState.isolated_hosts:
		var row2 := HBoxContainer.new()
		row2.add_theme_constant_override("separation", 6)
		v.add_child(row2)
		row2.add_child(UiIcon.new("dot", 7, Color("#b197fc")))
		row2.add_child(Ui.label("Isolated " + String(host), 10, Ui.TEXT))
	var count := OSState.containment_log.size()
	v.add_child(Ui.label(str(count) + " containment action" + ("" if count == 1 else "s") + " recorded", 9, DIM))
	return _panel(v)

func _distribution_panel() -> Control:
	var v := _card("")
	var head := HBoxContainer.new()
	v.add_child(head)
	var t := Ui.label("Alert Distribution", 12, Ui.TEXT)
	t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(t)
	head.add_child(Ui.pill("24h", DIM))
	var stats := OSState.alert_stats()
	var total := maxi(1, int(stats["total"]))
	var donut := DonutChart.new([
		{"value": int(stats["critical"]), "color": Ui.DANGER},
		{"value": int(stats["high"]), "color": Color("#ffa94d")},
		{"value": int(stats["medium"]), "color": Color("#f7ce63")},
		{"value": int(stats["low"]), "color": Ui.ACCENT},
	], str(int(stats["total"])), "Total")
	donut.custom_minimum_size = Vector2(0, 122)
	v.add_child(donut)
	for g in [["Critical", "critical", Ui.DANGER], ["High", "high", Color("#ffa94d")], ["Medium", "medium", Color("#f7ce63")], ["Low", "low", Ui.ACCENT]]:
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 8)
		v.add_child(row)
		row.add_child(UiIcon.new("dot", 8, g[2]))
		var l := Ui.label(String(g[0]), 10, DIM)
		l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(l)
		var count := int(stats.get(String(g[1]), 0))
		row.add_child(Ui.label("%d (%d%%)" % [count, roundi(100.0 * float(count) / float(total))], 10, Ui.TEXT))
	return _panel(v)

# --- Real-time monitor ---------------------------------------------------

func _build_monitor() -> void:
	var bar := HBoxContainer.new()
	bar.add_theme_constant_override("separation", 8)
	_body.add_child(bar)
	bar.add_child(Ui.pill(str(OSState.event_log.size()) + " events", Ui.ACCENT))
	bar.add_child(Ui.pill(str(OSState.correlation_incidents().size()) + " correlated incidents", Ui.WARN))
	bar.add_child(Ui.pill("Blocks: " + (", ".join(PackedStringArray(OSState.blocked_ips)) if not OSState.blocked_ips.is_empty() else "none"), DIM))
	var fill := Control.new()
	fill.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bar.add_child(fill)
	var refresh := CyberUi.action_button("Refresh feed", Ui.ACCENT)
	refresh.pressed.connect(_rebuild)
	bar.add_child(refresh)
	var columns := HBoxContainer.new()
	columns.add_theme_constant_override("separation", 10)
	_body.add_child(columns)
	var left := VBoxContainer.new()
	left.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	columns.add_child(left)
	left.add_child(_feed_card())
	var right := VBoxContainer.new()
	right.custom_minimum_size = Vector2(300, 0)
	columns.add_child(right)
	right.add_child(_incidents_card())

func _feed_card() -> Control:
	var v := _card("")
	var head := HBoxContainer.new()
	v.add_child(head)
	var t := Ui.label("Event feed", 12, Ui.TEXT)
	t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(t)
	head.add_child(Ui.pill("Live", Ui.OK))
	var shown := 0
	for e in OSState.event_log:
		if shown >= 16:
			break
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 8)
		v.add_child(row)
		row.add_child(_col(String(e["time"]), 64, 9, DIM))
		row.add_child(_col(String(e["source"]), 76, 9, DIM))
		var level := HBoxContainer.new()
		level.custom_minimum_size = Vector2(64, 0)
		level.add_child(Ui.pill(String(e["level"]), _level_color(String(e["level"]))))
		row.add_child(level)
		var message := Ui.label(String(e["message"]), 10, Ui.TEXT)
		message.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		message.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		row.add_child(message)
		shown += 1
	return _panel(v)

func _level_color(text: String) -> Color:
	match text:
		"Critical":
			return Ui.DANGER
		"Error":
			return Ui.DANGER
		"Warning":
			return Ui.WARN
	return Ui.OK

func _incidents_card() -> Control:
	var v := _card("")
	var t := Ui.label("Correlated incidents", 12, Ui.TEXT)
	v.add_child(t)
	var incidents := OSState.correlation_incidents()
	if incidents.is_empty():
		v.add_child(Ui.label("No rule fires on the current log.", 10, DIM))
	for raw in incidents:
		var inc: Dictionary = raw
		var p := PanelContainer.new()
		p.add_theme_stylebox_override("panel", Ui.box(Color(1, 1, 1, 0.03), 8, LINE))
		v.add_child(p)
		var m := MarginContainer.new()
		m.add_theme_constant_override("margin_left", 10)
		m.add_theme_constant_override("margin_right", 10)
		m.add_theme_constant_override("margin_top", 8)
		m.add_theme_constant_override("margin_bottom", 8)
		p.add_child(m)
		var iv := VBoxContainer.new()
		iv.add_theme_constant_override("separation", 3)
		m.add_child(iv)
		var head := HBoxContainer.new()
		iv.add_child(head)
		var title := Ui.label(String(inc["title"]), 11, Ui.TEXT)
		title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		head.add_child(title)
		head.add_child(Ui.pill(String(inc["severity"]), _sev_color(String(inc["severity"]))))
		var detail := Ui.label(String(inc["detail"]), 9, DIM)
		detail.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		iv.add_child(detail)
	return _panel(v)

# --- SIEM search ---------------------------------------------------------

func _build_search() -> void:
	var v := _card("")
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	v.add_child(row)
	var field := LineEdit.new()
	field.text = _search_text
	field.placeholder_text = "Search logs and packets, e.g. 185.220.101.45 or luminous"
	field.custom_minimum_size = Vector2(0, 30)
	field.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	field.add_theme_stylebox_override("normal", Ui.box(Color(1, 1, 1, 0.06), 7, Color(1, 1, 1, 0.08)))
	field.add_theme_stylebox_override("focus", Ui.box(Color(1, 1, 1, 0.09), 7, Ui.ACCENT))
	field.text_submitted.connect(_run_search)
	row.add_child(field)
	var logs := CyberUi.action_button("Search logs", Ui.ACCENT)
	logs.pressed.connect(_run_search.bind("", "logs"))
	row.add_child(logs)
	var packets := CyberUi.action_button("Search packets", Ui.OK)
	packets.pressed.connect(_run_search.bind("", "packets"))
	row.add_child(packets)
	_body.add_child(_panel(v))
	var out := _card("")
	_results = out
	_body.add_child(_panel(out))
	_render_results()

func _run_search(_text: String, mode: String = "") -> void:
	if mode != "":
		_search_mode = mode
	if _search_field() != null:
		_search_text = _search_field().text
	_render_results()

func _search_field() -> LineEdit:
	for child in _body.get_children():
		var panel: Control = child
		var found := _find_edit(panel)
		if found != null:
			return found
	return null

func _find_edit(node: Node) -> LineEdit:
	if node is LineEdit:
		return node
	for c in node.get_children():
		var hit := _find_edit(c)
		if hit != null:
			return hit
	return null

func _render_results() -> void:
	if _results == null:
		return
	for c in _results.get_children():
		_results.remove_child(c)
		c.queue_free()
	var needle := _search_text.strip_edges()
	var title := "Results · " + ("packets" if _search_mode == "packets" else "event log")
	_results.add_child(Ui.strong(title, 12, Ui.TEXT))
	if needle == "":
		_results.add_child(Ui.label("Type an indicator, host, account or port.", 10, DIM))
		return
	if _search_mode == "packets":
		var packets := OSState.packets_matching(needle)
		_results.add_child(Ui.label(str(packets.size()) + " packets match " + needle, 10, DIM))
		var shown := 0
		for p in packets:
			if shown >= 14:
				break
			var row := HBoxContainer.new()
			row.add_theme_constant_override("separation", 8)
			_results.add_child(row)
			row.add_child(_col(str(int(p["no"])), 38, 9, DIM))
			row.add_child(_col(String(p["src"]), 110, 9, Ui.TEXT))
			row.add_child(_col(String(p["dst"]), 110, 9, Ui.TEXT))
			row.add_child(_col(String(p["protocol"]), 62, 9, DIM))
			row.add_child(_col(String(p["info"]), 0, 9, Ui.TEXT))
			shown += 1
		return
	var events := OSState.filtered_events("All", needle)
	_results.add_child(Ui.label(str(events.size()) + " events match " + needle, 10, DIM))
	var count := 0
	for e in events:
		if count >= 14:
			break
		var row2 := HBoxContainer.new()
		row2.add_theme_constant_override("separation", 8)
		_results.add_child(row2)
		row2.add_child(_col(String(e["time"]), 64, 9, DIM))
		row2.add_child(_col(String(e["source"]), 76, 9, DIM))
		row2.add_child(_col(String(e["event_id"]), 48, 9, DIM))
		row2.add_child(_col(String(e["message"]), 0, 9, Ui.TEXT))
		count += 1
	if events.is_empty():
		_results.add_child(Ui.label("Nothing in the log carries that indicator.", 10, DIM))

# --- Alerts --------------------------------------------------------------

func _build_alerts() -> void:
	var filters := HBoxContainer.new()
	filters.add_theme_constant_override("separation", 6)
	_body.add_child(filters)
	for name in ["All", "New", "Investigating", "Blocked", "Closed"]:
		var b := Ui.flat_button(name, 11)
		b.focus_mode = Control.FOCUS_NONE
		b.add_theme_color_override("font_color", Ui.ACCENT if name == _alert_filter else DIM)
		b.pressed.connect(_set_filter.bind(name))
		filters.add_child(b)
	var rows := OSState.alert_rows(_alert_filter, "")
	filters.add_child(Ui.pill(str(rows.size()) + " alerts", DIM))
	var columns := HBoxContainer.new()
	columns.add_theme_constant_override("separation", 10)
	_body.add_child(columns)
	var left := VBoxContainer.new()
	left.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	columns.add_child(left)
	var table := _card("")
	table.add_theme_constant_override("separation", 3)
	table.add_child(_alert_header())
	var rule := ColorRect.new()
	rule.color = LINE
	rule.custom_minimum_size = Vector2(0, 1)
	table.add_child(rule)
	for a in rows:
		table.add_child(_alert_row(a))
	if rows.is_empty():
		table.add_child(Ui.label("No alerts in this state.", 10, DIM))
	left.add_child(_panel(table))
	var right := VBoxContainer.new()
	right.custom_minimum_size = Vector2(330, 0)
	columns.add_child(right)
	right.add_child(_detail_card())

func _set_filter(name: String) -> void:
	_alert_filter = name
	_rebuild()

# --- Detection rules -----------------------------------------------------
# The rule list is state, not copy: a threshold change here changes what the
# next event can raise. Test counts the whole log; the hit count is the window.
func _build_rules() -> void:
	var intro := _card("")
	intro.add_child(Ui.label("A rule tests the event log. It fires when its threshold of matching events lands inside its window. Tune it to trade false positives against silence.", 10, DIM))
	var bar := HBoxContainer.new()
	bar.add_theme_constant_override("separation", 6)
	bar.add_child(Ui.pill(str(OSState.detection_fired_count()) + " fired", Ui.WARN))
	bar.add_child(Ui.pill(str(OSState.conditional_event_rows().size()) + " pack events", Ui.ACCENT))
	if _rule_test != "":
		bar.add_child(Ui.pill(_rule_test, Ui.OK))
	intro.add_child(bar)
	_body.add_child(_panel(intro))
	for raw in OSState.detection_rule_rows():
		var rule: Dictionary = raw
		var v := _card("")
		var head := HBoxContainer.new()
		v.add_child(head)
		var t := Ui.label(String(rule["name"]), 12, Ui.TEXT)
		t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		head.add_child(t)
		head.add_child(Ui.pill(String(rule["severity"]), _sev_color(String(rule["severity"]))))
		head.add_child(Ui.pill("on" if bool(rule["enabled"]) else "off", Ui.OK if bool(rule["enabled"]) else DIM))
		if bool(rule.get("fired", false)):
			head.add_child(Ui.pill("fired", Ui.DANGER))
		if bool(rule.get("suppressed", false)):
			head.add_child(Ui.pill("suppressed", Ui.WARN))
		var id := String(rule["id"])
		var condition := String(rule["source"]) + " / " + str(int(rule["event_id"]))
		if String(rule["match"]) != "":
			condition += " / \"" + String(rule["match"]) + "\""
		v.add_child(Ui.label(condition + "  ·  threshold " + str(int(rule["threshold"])) + " in " + str(int(rule["window"])) + " min  ·  " + str(int(rule["matches"])) + " in the log", 9, DIM))
		var actions := HBoxContainer.new()
		actions.add_theme_constant_override("separation", 6)
		v.add_child(actions)
		actions.add_child(_rule_button("Disable" if bool(rule["enabled"]) else "Enable", "toggle", id))
		actions.add_child(_rule_button("Unsuppress" if bool(rule["suppressed"]) else "Suppress", "suppress", id))
		actions.add_child(_rule_button("Lower threshold", "lower", id))
		actions.add_child(_rule_button("Raise threshold", "raise", id))
		actions.add_child(_rule_button("Test", "test", id))
		if bool(rule.get("fired", false)):
			actions.add_child(_rule_button("Re-arm", "rearm", id))
		_body.add_child(_panel(v))

func _rule_button(text: String, action: String, id: String) -> Button:
	var b := Ui.flat_button(text, 10)
	b.focus_mode = Control.FOCUS_NONE
	b.pressed.connect(_run_rule.bind(action, id))
	return b

func _run_rule(action: String, id: String) -> void:
	var rule := OSState.detection_rule(id)
	if rule.is_empty():
		return
	match action:
		"toggle":
			OSState.set_detection_rule(id, {"enabled": not bool(rule["enabled"])})
		"suppress":
			OSState.set_detection_rule(id, {"suppressed": not bool(rule["suppressed"])})
		"lower":
			OSState.set_detection_rule(id, {"threshold": int(rule["threshold"]) - 1})
		"raise":
			OSState.set_detection_rule(id, {"threshold": int(rule["threshold"]) + 1})
		"test":
			var matches := OSState.test_detection_rule(id)
			_rule_test = "%s: %d matching events" % [String(rule["name"]), matches]
			OSState.notify("Rule test: " + _rule_test)
		"rearm":
			OSState.rearm_detection_rule(id)
	_rebuild()

func _detail_card() -> Control:
	var v := _card("")
	if _selected == "":
		var open_rows := OSState.alert_rows("All", "")
		for a in open_rows:
			if String(a["status"]) != "Closed":
				_selected = String(a["id"])
				break
	var alert := OSState.alert_by_id(_selected)
	if alert.is_empty():
		v.add_child(Ui.label("Select an alert to triage it.", 10, DIM))
		return _panel(v)
	var id := String(alert["id"])
	var head := HBoxContainer.new()
	v.add_child(head)
	var title := Ui.label(String(alert["title"]), 12, Ui.TEXT)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	head.add_child(title)
	head.add_child(Ui.pill(String(alert["severity"]), _sev_color(String(alert["severity"]))))
	v.add_child(Ui.label(id + " · " + String(alert["time"]) + " · " + String(alert["status"]), 9, DIM))
	v.add_child(Ui.label("Source  " + String(alert["source"]), 10, Ui.TEXT))
	v.add_child(Ui.label("Destination  " + String(alert["destination"]), 10, Ui.TEXT))
	var owner := String(alert.get("owner", ""))
	v.add_child(Ui.label("Owner  " + (owner if owner != "" else "unassigned"), 10, DIM))
	v.add_child(Ui.gap(2))
	var actions := HBoxContainer.new()
	actions.add_theme_constant_override("separation", 6)
	v.add_child(actions)
	if owner == "":
		var assign := CyberUi.action_button("Assign to me", Ui.ACCENT)
		assign.pressed.connect(_assign.bind(id))
		actions.add_child(assign)
	if String(alert["status"]) != "Investigating":
		var investigate := CyberUi.action_button("Investigating", Ui.WARN)
		investigate.pressed.connect(_triage.bind(id, "Investigating"))
		actions.add_child(investigate)
	if String(alert["status"]) != "Closed":
		var close := CyberUi.action_button("Close", Ui.OK)
		close.pressed.connect(_triage.bind(id, "Closed"))
		actions.add_child(close)
	v.add_child(Ui.gap(4))
	v.add_child(Ui.label("CONTAINMENT", 9, DIM))
	var contain_row := HBoxContainer.new()
	contain_row.add_theme_constant_override("separation", 6)
	v.add_child(contain_row)
	var source := String(alert["source"])
	# A detection alert blames an event source, not an address, so it offers no
	# block action it could not carry out.
	if OSState.valid_ipv4(source):
		var block := CyberUi.action_button("Block " + source, Ui.DANGER)
		block.pressed.connect(_contain.bind("ip", source))
		contain_row.add_child(block)
	var dest_host := OSState.host_by_ip(String(alert["destination"]))
	if not dest_host.is_empty():
		var isolate := CyberUi.action_button("Isolate " + String(dest_host["hostname"]), Color("#b197fc"))
		isolate.pressed.connect(_contain.bind("host", String(dest_host["hostname"])))
		contain_row.add_child(isolate)
	v.add_child(Ui.gap(4))
	v.add_child(Ui.label("PIVOT", 9, DIM))
	var pivots := HBoxContainer.new()
	pivots.add_theme_constant_override("separation", 6)
	v.add_child(pivots)
	var logs := CyberUi.action_button("Log Analyzer", Ui.ACCENT)
	logs.pressed.connect(_open_app.bind("logs", {"query": source}))
	pivots.add_child(logs)
	var packets := CyberUi.action_button("Packet Analyzer", Ui.OK)
	packets.pressed.connect(_open_app.bind("packets", {"query": source}))
	pivots.add_child(packets)
	return _panel(v)

func _assign(id: String) -> void:
	if OSState.triage_alert(id, "Investigating", OSState.session_user()):
		OSState.notify("Alert " + id + " assigned to " + OSState.session_user() + ".")
	_rebuild()

func _triage(id: String, status: String) -> void:
	if OSState.triage_alert(id, status):
		OSState.notify("Alert " + id + " moved to " + status + ".")
	_rebuild()

func _contain(kind: String, target: String) -> void:
	var message := OSState.contain(kind, target)
	OSState.notify(message)
	_rebuild()

func _open_app(app_id: String, args: Dictionary = {}) -> void:
	var layer = get_tree().get_first_node_in_group("window_layer")
	if layer != null:
		layer.open(app_id, args)

# --- Incidents -----------------------------------------------------------

func _build_incidents() -> void:
	var incidents := OSState.correlation_incidents()
	if incidents.is_empty():
		var empty := _card("")
		empty.add_child(Ui.label("No incident rule fires on the current log.", 11, Ui.TEXT))
		empty.add_child(Ui.label("Correlation groups repeated failures, permission denials and stopped protection.", 9, DIM))
		_body.add_child(_panel(empty))
		return
	for raw in incidents:
		var inc: Dictionary = raw
		var v := _card("")
		var head := HBoxContainer.new()
		v.add_child(head)
		var t := Ui.label(String(inc["title"]), 12, Ui.TEXT)
		t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		head.add_child(t)
		head.add_child(Ui.pill(String(inc["severity"]), _sev_color(String(inc["severity"]))))
		head.add_child(Ui.pill(str(int(inc["count"])) + " events", DIM))
		var detail := Ui.label(String(inc["detail"]), 10, DIM)
		detail.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		v.add_child(detail)
		var actions := HBoxContainer.new()
		actions.add_theme_constant_override("separation", 6)
		v.add_child(actions)
		var logs := CyberUi.action_button("Open the matching log", Ui.ACCENT)
		logs.pressed.connect(_open_app.bind("logs", {"query": String((inc["sources"] as Array)[0])}))
		actions.add_child(logs)
		var host := Ui.label("Source of truth · " + ", ".join(PackedStringArray(inc["sources"])), 9, DIM)
		actions.add_child(host)
		_body.add_child(_panel(v))

# --- Playbooks -----------------------------------------------------------

func _build_playbooks() -> void:
	var intro := _card("")
	intro.add_child(Ui.label("A playbook is a short sequence of state changes. Each button acts on the selected alert, so the action is real and appears in the log.", 10, DIM))
	_body.add_child(_panel(intro))
	var selected := OSState.alert_by_id(_selected)
	if selected.is_empty():
		var pick := _card("")
		pick.add_child(Ui.label("No alert is selected yet.", 11, Ui.TEXT))
		var b := CyberUi.action_button("Choose an alert", Ui.ACCENT)
		b.pressed.connect(show_view.bind("alerts"))
		pick.add_child(b)
		_body.add_child(_panel(pick))
		return
	var v := _card("")
	v.add_child(Ui.label("Selected  " + String(selected["id"]) + " · " + String(selected["title"]), 11, Ui.TEXT))
	var playbooks := [
		{"title": "Contain a malicious source", "why": "Stop traffic from the address that caused the alert.", "action": "block", "steps": ["Confirm the source address in Packet Analyzer", "Install a block rule at dmz-fw-01", "Close the alert as blocked"]},
		{"title": "Isolate a compromised host", "why": "Keep an infected server on the management channel only.", "action": "isolate", "steps": ["Read the destination host in the asset list", "Apply network isolation", "Record what the host still serves"]},
		{"title": "Triage by hand", "why": "Assign, investigate and close without containment.", "action": "triage", "steps": ["Assign the alert to yourself", "Pivot to the log and packet evidence", "Close with a note"]},
	]
	for pb in playbooks:
		var p := PanelContainer.new()
		p.add_theme_stylebox_override("panel", Ui.box(Color(1, 1, 1, 0.03), 8, LINE))
		v.add_child(p)
		var m := MarginContainer.new()
		m.add_theme_constant_override("margin_left", 12)
		m.add_theme_constant_override("margin_right", 12)
		m.add_theme_constant_override("margin_top", 9)
		m.add_theme_constant_override("margin_bottom", 9)
		p.add_child(m)
		var iv := VBoxContainer.new()
		iv.add_theme_constant_override("separation", 4)
		m.add_child(iv)
		var head := HBoxContainer.new()
		iv.add_child(head)
		var t := Ui.label(String(pb["title"]), 11, Ui.TEXT)
		t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		head.add_child(t)
		var run := CyberUi.action_button("Run", Ui.ACCENT)
		run.pressed.connect(_run_playbook.bind(String(pb["action"])))
		head.add_child(run)
		iv.add_child(Ui.label(String(pb["why"]), 9, DIM))
		for step in pb["steps"]:
			iv.add_child(Ui.label("· " + String(step), 9, DIM))
	_body.add_child(_panel(v))

func _run_playbook(action: String) -> void:
	var alert := OSState.alert_by_id(_selected)
	if alert.is_empty():
		OSState.notify("Select an alert first.")
		return
	match action:
		"block":
			_contain("ip", String(alert["source"]))
		"isolate":
			var host := OSState.host_by_ip(String(alert["destination"]))
			if host.is_empty():
				OSState.notify("The destination is not one of our hosts; block the source instead.")
			else:
				_contain("host", String(host["hostname"]))
		_:
			_assign(String(alert["id"]))
