class_name SocSentinel
extends Control

const BG := Color("#0d1017")
const SIDE := Color("#0a0c11")
const CARD := Color("#161a24")
const LINE := Color("#2b3140")
const DIM := Color("#a6adbb")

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

func _card(_parent: Node, title: String) -> VBoxContainer:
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
		var t := Ui.strong(title, 13, Ui.TEXT)
		t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		head.add_child(t)
		head.add_child(Ui.pill("Live", Ui.OK))
	return v

func _fill_row(parent: Container, content: VBoxContainer) -> void:
	var panel: Control = content.get_parent().get_parent()
	panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	parent.add_child(panel)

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
	hv.add_child(Ui.label("SOC Sentinel", 14, Ui.TEXT))
	hv.add_child(Ui.label("Real-time Security Ops", 9, DIM))
	v.add_child(Ui.gap(8))
	var items := [
		["Overview", "grid", ""],
		["Real-time Monitor", "monitor", ""],
		["SIEM Search", "search", ""],
		["Alerts", "bell", "12"],
		["Incidents", "file", ""],
		["Threat Intelligence", "shield", ""],
		["Vulnerability Mgmt", "gear", ""],
		["Case Management", "folder", ""],
		["Reports", "notes", ""],
		["Playbooks", "code", ""],
	]
	for i in range(items.size()):
		v.add_child(_nav_row(String(items[i][0]), String(items[i][1]), String(items[i][2]), i == 0))
	var fill := Control.new()
	fill.size_flags_vertical = Control.SIZE_EXPAND_FILL
	fill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_child(fill)
	v.add_child(Ui.label("DATA SOURCES", 9, DIM))
	for src in ["Windows Logs", "Firewall", "DNS Logs", "EDR", "CloudTrail"]:
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 7)
		v.add_child(row)
		row.add_child(UiIcon.new("dot", 8, Ui.OK))
		row.add_child(Ui.label(src, 10, DIM))
	var sources_all := Ui.flat_button("View all sources  ›", 10)
	sources_all.focus_mode = Control.FOCUS_NONE
	sources_all.pressed.connect(_not_ready.bind("Data sources"))
	v.add_child(sources_all)
	return p

func _nav_row(text: String, kind: String, badge: String, active: bool) -> Button:
	var b := Button.new()
	b.flat = false
	b.focus_mode = Control.FOCUS_NONE
	b.custom_minimum_size = Vector2(0, 31)
	var bg := Color(0, 0, 0, 0)
	if active:
		bg = Color(Ui.ACCENT.r, Ui.ACCENT.g, Ui.ACCENT.b, 0.14)
	b.add_theme_stylebox_override("normal", Ui.box(bg, 6))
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
	row.add_child(UiIcon.new(kind, 14, Ui.ACCENT if active else DIM))
	var l := Ui.label(text, 11, Ui.TEXT if active else DIM)
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(l)
	if badge != "":
		row.add_child(Ui.pill(badge, Ui.DANGER))
	b.pressed.connect(_not_ready.bind(text))
	return b

func _not_ready(title: String) -> void:
	OSState.notify(title + " isn't implemented yet.")

func _main() -> Control:
	var v := VBoxContainer.new()
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.add_theme_constant_override("separation", 0)
	v.add_child(_topbar())
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	v.add_child(scroll)
	var m := MarginContainer.new()
	m.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	m.add_theme_constant_override("margin_left", 14)
	m.add_theme_constant_override("margin_right", 14)
	m.add_theme_constant_override("margin_top", 12)
	m.add_theme_constant_override("margin_bottom", 12)
	scroll.add_child(m)
	var body := VBoxContainer.new()
	body.add_theme_constant_override("separation", 10)
	m.add_child(body)
	body.add_child(_kpi_row())
	var mid := HBoxContainer.new()
	mid.add_theme_constant_override("separation", 10)
	body.add_child(mid)
	var left := VBoxContainer.new()
	left.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	left.add_theme_constant_override("separation", 10)
	mid.add_child(left)
	left.add_child(_attack_panel())
	left.add_child(_alerts_panel())
	var right := VBoxContainer.new()
	right.custom_minimum_size = Vector2(280, 0)
	right.add_theme_constant_override("separation", 10)
	mid.add_child(right)
	right.add_child(_distribution_panel())
	right.add_child(_status_panel())
	body.add_child(_ticker())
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
	row.add_theme_constant_override("separation", 18)
	m.add_child(row)
	for t: String in ["Dashboard", "Alerts", "Incidents", "Threat Intel", "Reports", "Cases", "Playbooks"]:
		var active: bool = t == "Dashboard"
		var l := Ui.flat_button(t, 12)
		l.focus_mode = Control.FOCUS_NONE
		l.add_theme_color_override("font_color", Ui.ACCENT if active else DIM)
		l.pressed.connect(_not_ready.bind(t))
		row.add_child(l)
	var fill := Control.new()
	fill.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(fill)
	row.add_child(UiIcon.new("bell", 15, DIM))
	row.add_child(Ui.pill("12", Ui.DANGER))
	row.add_child(UiIcon.new("gear", 15, DIM))
	row.add_child(UiIcon.new("user", 22, Ui.ACCENT))
	var who := VBoxContainer.new()
	who.add_theme_constant_override("separation", -4)
	row.add_child(who)
	who.add_child(Ui.label("Analyst", 11, Ui.TEXT))
	who.add_child(Ui.label(OSState.user_role, 9, DIM))
	return p

func _series(seed_value: int, count: int) -> Array:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	var out: Array = []
	var value := 50.0
	for i in range(count):
		value += rng.randf_range(-9.0, 11.0)
		value = clampf(value, 8.0, 100.0)
		out.append(value)
	return out

func _kpi_row() -> Control:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	var stats := OSState.alert_stats()
	var defs := [
		["TOTAL ALERTS", str(int(stats["total"])), "Last 24 hours", false, Color("#ff6b6b"), 11],
		["CRITICAL ALERTS", str(int(stats["critical"])), "Needs triage", false, Color("#ffa94d"), 21],
		["OPEN INCIDENTS", str(OSState.open_incidents()), "Assigned to you", false, Color("#b197fc"), 32],
		["ASSETS MONITORED", str(OSState.hosts.size()), "Discovered hosts", true, Color("#8b9dff"), 43],
		["THREATS BLOCKED", str(OSState.blocked_threats()), "Blocked by controls", true, Color("#5cd79a"), 54],
	]
	for d in defs:
		var v := _card(null, "")
		_fill_row(row, v)
		v.add_child(Ui.label(String(d[0]), 10, DIM))
		v.add_child(Ui.strong(String(d[1]), 23, Ui.TEXT))
		v.add_child(Ui.label(String(d[2]), 10, Ui.OK if bool(d[3]) else Ui.DANGER))
		var spark := Sparkline.new(_series(int(d[5]), 24), d[4])
		spark.custom_minimum_size = Vector2(0, 28)
		v.add_child(spark)
	return row

func _attack_panel() -> Control:
	var v := _card(null, "")
	var head := HBoxContainer.new()
	v.add_child(head)
	var t := Ui.label("Real-time Attack Map", 12, Ui.TEXT)
	t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(t)
	head.add_child(Ui.pill("Last 24 Hours", DIM))
	var map := AttackMap.new()
	map.custom_minimum_size = Vector2(0, 132)
	v.add_child(map)
	for pair in [["United States", 256, 1.0], ["Russia", 142, 0.55], ["China", 98, 0.38], ["Netherlands", 64, 0.25], ["Germany", 42, 0.16]]:
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 8)
		v.add_child(row)
		var name_label := Ui.label(String(pair[0]), 10, DIM)
		name_label.custom_minimum_size = Vector2(96, 0)
		row.add_child(name_label)
		# A plain Control, not a container: a PanelContainer would stretch every
		# bar to its full width and all the counts would look the same.
		var track := Panel.new()
		track.add_theme_stylebox_override("panel", Ui.box(Color(1, 1, 1, 0.06), 3))
		track.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		track.custom_minimum_size = Vector2(0, 6)
		track.clip_contents = true
		row.add_child(track)
		var bar := ColorRect.new()
		bar.color = Color(Ui.DANGER.r, Ui.DANGER.g, Ui.DANGER.b, 0.8)
		bar.anchor_right = float(pair[2])
		bar.anchor_bottom = 1.0
		track.add_child(bar)
		row.add_child(Ui.label(str(pair[1]), 10, Ui.TEXT))
	return v.get_parent().get_parent()

func _alerts_panel() -> Control:
	var v := _card(null, "")
	# A SIEM table is dense: tight rows with zebra striping for scanning.
	v.add_theme_constant_override("separation", 3)
	var panel: Control = v.get_parent().get_parent()
	var head := HBoxContainer.new()
	v.add_child(head)
	var t := Ui.label("Recent Alerts", 12, Ui.TEXT)
	t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(t)
	var alerts_all := Ui.flat_button("View all alerts  ›", 10)
	alerts_all.focus_mode = Control.FOCUS_NONE
	alerts_all.pressed.connect(_not_ready.bind("Alerts"))
	head.add_child(alerts_all)
	v.add_child(_alert_row(["Time", "Alert Name", "Severity", "Source", "Destination", "Status"], true))
	var rule := ColorRect.new()
	rule.color = LINE
	rule.custom_minimum_size = Vector2(0, 1)
	v.add_child(rule)
	var rows := OSState.recent_alerts(5)
	for i in range(rows.size()):
		var a = rows[i]
		var holder := PanelContainer.new()
		holder.add_theme_stylebox_override("panel", Ui.box(Color(1, 1, 1, 0.03) if i % 2 == 1 else Color(0, 0, 0, 0), 4))
		v.add_child(holder)
		holder.add_child(_alert_row([
			String(a["time"]),
			String(a["title"]),
			String(a["severity"]),
			String(a["source"]),
			String(a["destination"]),
			String(a["status"]),
		], false))
	return panel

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
	return Ui.OK

func _alert_row(data: Array, header: bool) -> Control:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	var widths := [62, 0, 74, 96, 96, 76]
	for i in range(data.size()):
		var text := String(data[i])
		if i == 2 and not header:
			var holder := HBoxContainer.new()
			holder.custom_minimum_size = Vector2(widths[2], 0)
			holder.add_child(Ui.pill(text, _sev_color(text)))
			row.add_child(holder)
			continue
		if i == 5 and not header:
			var holder2 := HBoxContainer.new()
			holder2.custom_minimum_size = Vector2(widths[5], 0)
			holder2.add_child(Ui.label(text, 10, _status_color(text)))
			row.add_child(holder2)
			continue
		var l: Label
		if i == 0 or (i == 3 or i == 4) and not header:
			# Times and addresses are technical data: give them the mono face.
			l = CyberUi.mono_label(text, 9 if header else 10, DIM if header else Ui.TEXT)
		else:
			l = Ui.label(text, 9 if header else 10, DIM if header else Ui.TEXT)
		l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		l.custom_minimum_size = Vector2(widths[i], 0)
		l.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		row.add_child(l)
	return row

func _distribution_panel() -> Control:
	# The card's own header is the only one: a second title row (and its stray
	# "Live" pill) used to float above this panel's real header.
	var v := _card(null, "")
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
	donut.custom_minimum_size = Vector2(0, 128)
	v.add_child(donut)
	for g in [
		["Critical", "critical", Ui.DANGER],
		["High", "high", Color("#ffa94d")],
		["Medium", "medium", Color("#f7ce63")],
		["Low", "low", Ui.ACCENT],
		["Informational", "info", DIM],
	]:
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 8)
		v.add_child(row)
		row.add_child(UiIcon.new("dot", 8, g[2]))
		var l := Ui.label(String(g[0]), 10, DIM)
		l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(l)
		var count := int(stats.get(String(g[1]), 0))
		var pct := roundi(100.0 * float(count) / float(total))
		row.add_child(Ui.label("%d (%d%%)" % [count, pct], 10, Ui.TEXT))
	var panel: Control = v.get_parent().get_parent()
	return panel

func _status_panel() -> Control:
	var v := _card(null, "")

	var head := HBoxContainer.new()
	v.add_child(head)
	var t := Ui.label("System Status", 12, Ui.TEXT)
	t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(t)
	var status_all := Ui.flat_button("View all  ›", 10)
	status_all.focus_mode = Control.FOCUS_NONE
	status_all.pressed.connect(_not_ready.bind("System status"))
	head.add_child(status_all)
	for name in ["SIEM", "EDR", "Network Sensors", "Threat Intel Feeds", "SOAR"]:
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 8)
		v.add_child(row)
		var l := Ui.label(name, 10, DIM)
		l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(l)
		var dot := UiIcon.new("dot", 8, Ui.OK)
		row.add_child(dot)
		row.add_child(Ui.label("Operational", 10, Ui.OK))
	var panel: Control = v.get_parent().get_parent()
	return panel

func _ticker() -> Control:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", Ui.box(Color("#12151e"), 8, LINE))
	var m := MarginContainer.new()
	m.add_theme_constant_override("margin_left", 12)
	m.add_theme_constant_override("margin_right", 12)
	m.add_theme_constant_override("margin_top", 7)
	m.add_theme_constant_override("margin_bottom", 7)
	p.add_child(m)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	m.add_child(row)
	row.add_child(Ui.pill("Threat Intelligence Feed", Ui.DANGER))
	row.add_child(Ui.label("New IOC: malicious IP 185.220.101.45 in active attacks · Malware campaign \"Luminous Mantle\" targets financial sector", 10, DIM))
	var fill := Control.new()
	fill.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(fill)
	var feed_all := Ui.flat_button("View all  ›", 10)
	feed_all.focus_mode = Control.FOCUS_NONE
	feed_all.pressed.connect(_not_ready.bind("Threat intelligence"))
	row.add_child(feed_all)
	return p
