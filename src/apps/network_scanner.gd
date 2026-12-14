class_name NetworkScannerApp
extends Control

const BG := Color("#0d1017")
const SIDE := Color("#0a0c11")
const LINE := Color("#2b3140")
const DIM := Color("#a6adbb")

# The profile is the trade-off the improvement asked for: a full scan is fast
# and finds high ports, but the firewall sees it; a stealth scan is slow and
# stays below the threshold; a ping sweep only proves the host is up.
const PROFILES := [
	{"id": "service", "name": "Service discovery", "detail": "22 · 80 · 443", "wait": 1.2, "aggressive": false},
	{"id": "full", "name": "Full TCP (aggressive)", "detail": "all ports", "wait": 0.5, "aggressive": true},
	{"id": "stealth", "name": "Stealth (slow)", "detail": "below IDS", "wait": 2.6, "aggressive": false},
	{"id": "ping", "name": "Ping sweep", "detail": "hosts only", "wait": 0.8, "aggressive": false},
]

var _subnet := "10.20.4.0/24"
var _selected_ip := ""
var _profile := "service"
var _last_scan := "not run yet"
var _scanning := false
var _scan_timer: Timer = null

func _ready() -> void:
	OSState._build_cyber()
	_build()

func _build() -> void:
	for c in get_children():
		remove_child(c)
		c.queue_free()
	var hosts := _subnet_hosts()
	var keep := ""
	for h in hosts:
		if String(h["ip"]) == _selected_ip:
			keep = _selected_ip
	_selected_ip = keep
	if _selected_ip == "" and not hosts.is_empty():
		_selected_ip = String(hosts[0]["ip"])
	var bg := ColorRect.new()
	bg.color = BG
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(bg)
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var root := VBoxContainer.new()
	add_child(root)
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.add_theme_constant_override("separation", 0)
	root.add_child(CyberUi.header("Network Scanner", "VANTA NetScope 4.2 · service discovery", "wifi", Ui.ACCENT))
	var body := HBoxContainer.new()
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.add_theme_constant_override("separation", 0)
	root.add_child(body)
	body.add_child(_sidebar())
	var pad := MarginContainer.new()
	pad.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	pad.size_flags_vertical = Control.SIZE_EXPAND_FILL
	pad.add_theme_constant_override("margin_left", 14)
	pad.add_theme_constant_override("margin_right", 14)
	pad.add_theme_constant_override("margin_top", 12)
	pad.add_theme_constant_override("margin_bottom", 12)
	body.add_child(pad)
	var v := VBoxContainer.new()
	v.size_flags_vertical = Control.SIZE_EXPAND_FILL
	v.add_theme_constant_override("separation", 10)
	pad.add_child(v)
	v.add_child(_target_bar())
	var columns := HBoxContainer.new()
	columns.size_flags_vertical = Control.SIZE_EXPAND_FILL
	columns.add_theme_constant_override("separation", 10)
	v.add_child(columns)
	columns.add_child(_host_card())
	columns.add_child(_detail_card())

func _subnet_hosts() -> Array:
	return OSState.hosts_on(_subnet)

func _sidebar() -> Control:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", Ui.box(SIDE, 0, LINE))
	p.custom_minimum_size = Vector2(210, 0)
	var m := MarginContainer.new()
	m.add_theme_constant_override("margin_left", 12)
	m.add_theme_constant_override("margin_right", 12)
	m.add_theme_constant_override("margin_top", 14)
	m.add_theme_constant_override("margin_bottom", 12)
	p.add_child(m)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 5)
	m.add_child(v)
	v.add_child(Ui.label("SUBNETS", 9, DIM))
	for subnet in OSState.net_subnets:
		v.add_child(_subnet_row(subnet))
	v.add_child(Ui.gap(8))
	v.add_child(Ui.label("PROFILE", 9, DIM))
	for raw in PROFILES:
		v.add_child(_profile_row(raw))
	var fill := Control.new()
	fill.size_flags_vertical = Control.SIZE_EXPAND_FILL
	fill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_child(fill)
	var note := Ui.label("Scanning stays inside the VANTA network.", 9, DIM)
	note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v.add_child(note)
	return p

func _profile_row(profile: Dictionary) -> Button:
	var id := String(profile["id"])
	var active := id == _profile
	var b := Button.new()
	b.flat = false
	b.focus_mode = Control.FOCUS_NONE
	b.tooltip_text = "Full TCP is faster and finds high ports, but dmz-fw-01 raises an alert. Stealth stays below the IDS threshold and takes longer."
	b.add_theme_stylebox_override("normal", Ui.box(Color(Ui.ACCENT.r, Ui.ACCENT.g, Ui.ACCENT.b, 0.14) if active else Color(0, 0, 0, 0), 5))
	b.add_theme_stylebox_override("hover", Ui.box(Color(1, 1, 1, 0.07), 5))
	b.add_theme_stylebox_override("pressed", Ui.box(Color(1, 1, 1, 0.12), 5))
	b.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	# Name over detail, never side by side: in a 210 px sidebar the two labels
	# and the dot were squeezed into each other and overlapped.
	b.custom_minimum_size = Vector2(0, 38)
	var row := CyberUi.row_content(b)
	row.add_child(UiIcon.new("dot", 7, Ui.ACCENT if active else DIM))
	var text := VBoxContainer.new()
	text.add_theme_constant_override("separation", -4)
	text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	text.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(text)
	var label := Ui.label(String(profile["name"]), 10, Ui.TEXT if active else DIM)
	label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	text.add_child(label)
	var detail := Ui.label(String(profile["detail"]), 8, DIM)
	detail.mouse_filter = Control.MOUSE_FILTER_IGNORE
	text.add_child(detail)
	b.pressed.connect(_pick_profile.bind(id))
	return b

func _pick_profile(id: String) -> void:
	if _scanning:
		return
	_profile = id
	_build()

func _profile_data() -> Dictionary:
	for raw in PROFILES:
		var profile: Dictionary = raw
		if String(profile["id"]) == _profile:
			return profile
	return PROFILES[0]

func _subnet_row(subnet: Dictionary) -> Button:
	var cidr := String(subnet["cidr"])
	var active := cidr == _subnet
	var b := Button.new()
	b.flat = false
	b.focus_mode = Control.FOCUS_NONE
	b.custom_minimum_size = Vector2(0, 44)
	var bg := Color(Ui.ACCENT.r, Ui.ACCENT.g, Ui.ACCENT.b, 0.14) if active else Color(0, 0, 0, 0)
	b.add_theme_stylebox_override("normal", Ui.box(bg, 6))
	b.add_theme_stylebox_override("hover", Ui.box(Color(1, 1, 1, 0.07), 6))
	b.add_theme_stylebox_override("pressed", Ui.box(Color(1, 1, 1, 0.12), 6))
	b.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	var row := CyberUi.row_content(b)
	row.add_child(UiIcon.new("wifi", 13, Ui.ACCENT if active else DIM))
	var text := VBoxContainer.new()
	text.add_theme_constant_override("separation", -2)
	text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	text.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(text)
	var name_label := Ui.label(String(subnet["name"]), 10, Ui.TEXT if active else DIM)
	name_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	text.add_child(name_label)
	var cidr_label := CyberUi.mono_label(cidr, 9, DIM)
	cidr_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	text.add_child(cidr_label)
	var count := Ui.label(str(OSState.hosts_on(cidr).size()), 9, DIM)
	count.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(count)
	b.pressed.connect(_pick_subnet.bind(cidr))
	return b

func _pick_subnet(cidr: String) -> void:
	_subnet = cidr
	_selected_ip = ""
	_build()

func _target_bar() -> Control:
	var p := CyberUi.card(LINE)
	var v := CyberUi.inner(p, 14)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	v.add_child(row)
	var cap := VBoxContainer.new()
	cap.add_theme_constant_override("separation", -2)
	row.add_child(cap)
	cap.add_child(Ui.label("TARGET", 8, DIM))
	cap.add_child(CyberUi.mono_label(_subnet, 14, Ui.TEXT))
	# The status carries the width so the Scan button can never be pushed past the
	# window edge and clipped to "Sca".
	var status := Ui.label("Scanning " + _subnet + "…" if _scanning else "Last scan: " + _last_scan, 10, Ui.ACCENT if _scanning else DIM)
	status.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	status.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	status.clip_text = true
	status.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	status.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(status)
	var scan := CyberUi.action_button("  Scanning…  " if _scanning else "  Scan  ", Ui.ACCENT)
	scan.size_flags_horizontal = Control.SIZE_SHRINK_END
	scan.custom_minimum_size = Vector2(92, 30)
	scan.disabled = _scanning
	scan.pressed.connect(_scan)
	row.add_child(scan)
	return p

func _scan() -> void:
	if _scanning:
		return
	_scanning = true
	# A scan is real work: it shows up as CPU and network load in Task Manager.
	OSState.note_activity(6.0, 4.0, 42.0, "netscan")
	_build()
	if _scan_timer == null:
		_scan_timer = Timer.new()
		_scan_timer.one_shot = true
		_scan_timer.wait_time = float(_profile_data()["wait"])
		_scan_timer.timeout.connect(_finish_scan)
		add_child(_scan_timer)
	_scan_timer.start()

func _finish_scan() -> void:
	_scanning = false
	OSState.note_activity(2.0, 6.0, 26.0, "netscan")
	var hosts := _subnet_hosts()
	var profile := _profile_data()
	var aggressive := bool(profile["aggressive"])
	var ping_only := String(_profile) == "ping"
	var revealed := 0
	if aggressive:
		for host in hosts:
			if String(host["state"]) == "online":
				revealed += OSState.reveal_services(String(host["ip"]))
	var services := 0
	if not ping_only:
		for host in hosts:
			services += OSState.open_ports(String(host["ip"])).size()
	_last_scan = "just now"
	if _subnet != "10.20.4.0/24" and _subnet != "10.20.8.0/24":
		OSState.record_scope_breach(_subnet)
		OSState.notify("Scan of " + _subnet + " runs outside the ACME scope. Nothing was collected.")
		_build()
		return
	# A scan is what turns an unknown dot on the map into a host with a card.
	OSState.discover_subnet(_subnet)
	# The scan leaves packets behind: Packet Analyzer now shows the player's own
	# discovery traffic instead of a canned capture.
	for host in hosts:
		if String(host["state"]) != "online":
			continue
		var ports := OSState.open_ports(String(host["ip"]))
		var port := 0
		if not ports.is_empty():
			port = int((ports[0] as Dictionary)["port"])
		OSState.record_traffic(OSState.local_ip, String(host["ip"]), "TCP", "SYN to %d · host discovery from Network Scanner" % port, 0, port, "0x0002")
	OSState.log_event("Firewall", 5156, "Information", "dmz-fw-01", "Scan of " + _subnet + " reached " + str(hosts.size()) + " hosts and " + str(services) + " open services.")
	if aggressive:
		# The fast scan is loud: the firewall alerts and the SOC queue grows.
		OSState.raise_aggressive_scan(_subnet)
		OSState.notify("Full TCP scan found %d extra high port(s), and dmz-fw-01 raised an alert." % revealed)
	elif String(_profile) == "stealth":
		OSState.notify("Stealth scan complete · %d hosts stayed below the IDS threshold." % hosts.size())
	elif ping_only:
		OSState.notify("Ping sweep complete · %d hosts answered on %s" % [hosts.size(), _subnet])
	else:
		OSState.notify("Scan complete · %d hosts and %d open services on %s" % [hosts.size(), services, _subnet])
	if not ping_only:
		OSState.collect_evidence("t3", 2, "log", "Scope scan of " + _subnet, "%d hosts and %d open services recorded" % [hosts.size(), services], "Network Scanner")
	_build()

func _host_card() -> Control:
	var p := CyberUi.card(LINE)
	p.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var v := CyberUi.inner(p, 14)
	var head := HBoxContainer.new()
	v.add_child(head)
	var title := Ui.label("Discovered hosts", 12, Ui.TEXT)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(title)
	head.add_child(Ui.pill(str(_subnet_hosts().size()) + " hosts", Ui.ACCENT))
	if _scanning:
		v.add_child(CyberUi.empty("wifi", "Scanning " + _subnet + "…", "Probing hosts and their open services."))
		return p
	v.add_child(_host_header())
	for host in _subnet_hosts():
		v.add_child(_host_row(host))
	var fill := Control.new()
	fill.size_flags_vertical = Control.SIZE_EXPAND_FILL
	fill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_child(fill)
	return p

func _host_header() -> Control:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	row.add_child(CyberUi.table_label("IP", 96, 9, DIM))
	row.add_child(CyberUi.table_label("HOSTNAME", 124, 9, DIM))
	row.add_child(CyberUi.table_label("ROLE", 0, 9, DIM))
	row.add_child(CyberUi.table_label("LATENCY", 56, 9, DIM))
	return row

func _host_row(host: Dictionary) -> Button:
	var ip := String(host["ip"])
	var b := CyberUi.selected_row_button(30) if ip == _selected_ip else CyberUi.row_button(30)
	var row := CyberUi.row_content(b)
	row.add_child(CyberUi.mono_label(ip, 10, Ui.ACCENT if ip == _selected_ip else Ui.TEXT))
	row.add_child(CyberUi.table_label(String(host["hostname"]), 124, 10, Ui.TEXT))
	row.add_child(CyberUi.table_label(String(host["role"]), 0, 10, DIM))
	var latency := Ui.label(str(int(host["latency"])) + " ms", 10, Ui.OK)
	latency.custom_minimum_size = Vector2(56, 0)
	row.add_child(latency)
	b.pressed.connect(_pick_host.bind(ip))
	return b

func _pick_host(ip: String) -> void:
	_selected_ip = ip
	if ip == "10.20.4.31":
		OSState.collect_evidence("t4", 1, "finding", "Admin console on 10.20.4.31:8080", "Tomcat manager reachable from the assessment desk.", "Network Scanner")
	elif ip == "10.20.4.44":
		OSState.collect_evidence("t4", 2, "finding", "Default certificate on 10.20.4.44", "TLS handshake offers the snakeoil default certificate.", "Network Scanner")
	_build()

func _detail_card() -> Control:
	var p := CyberUi.card(LINE)
	p.custom_minimum_size = Vector2(380, 0)
	var v := CyberUi.inner(p, 14)
	var host := OSState.host_by_ip(_selected_ip)
	if host.is_empty():
		v.add_child(Ui.label("Select a host to inspect its services.", 11, DIM))
		return p
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 8)
	v.add_child(head)
	head.add_child(UiIcon.new("monitor", 18, Ui.ACCENT))
	var who := VBoxContainer.new()
	who.add_theme_constant_override("separation", -2)
	who.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(who)
	who.add_child(Ui.label(String(host["hostname"]), 13, Ui.TEXT))
	who.add_child(Ui.label(String(host["role"]) + " · " + String(host["os"]), 10, DIM))
	head.add_child(Ui.pill(String(host["ip"]), DIM))
	v.add_child(Ui.gap(2))
	v.add_child(Ui.label("SERVICES", 9, DIM))
	v.add_child(_service_header())
	for port in host["ports"]:
		v.add_child(_service_row(port))
	v.add_child(Ui.gap(2))
	var notes := Ui.label(String(host["notes"]), 10, DIM)
	notes.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v.add_child(notes)
	var fill := Control.new()
	fill.size_flags_vertical = Control.SIZE_EXPAND_FILL
	fill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_child(fill)
	return p

func _service_header() -> Control:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	row.add_child(CyberUi.table_label("PORT", 46, 9, DIM))
	row.add_child(CyberUi.table_label("PROTO", 52, 9, DIM))
	row.add_child(CyberUi.table_label("SERVICE", 84, 9, DIM))
	row.add_child(CyberUi.table_label("VERSION", 0, 9, DIM))
	return row

func _service_row(port: Dictionary) -> Control:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	var open := String(port["state"]) == "open"
	var color := Ui.TEXT if open else DIM
	row.add_child(CyberUi.table_label(str(int(port["port"])), 46, 10, color))
	row.add_child(CyberUi.table_label(String(port["protocol"]), 52, 10, DIM))
	row.add_child(CyberUi.table_label(String(port["service"]), 84, 10, color))
	row.add_child(CyberUi.table_label(String(port["version"]), 0, 10, Ui.TEXT if open else DIM))
	return row
