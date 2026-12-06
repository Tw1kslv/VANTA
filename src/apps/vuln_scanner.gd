class_name VulnScannerApp
extends Control

const BG := Color("#0d1017")
const LINE := Color("#2b3140")
const DIM := Color("#a6adbb")

var _selected := 0
var _last_scan := "not run yet"

func _ready() -> void:
	OSState._build_cyber()
	_build()

func _build() -> void:
	for c in get_children():
		remove_child(c)
		c.queue_free()
	if _selected < 0 or _selected >= OSState.vulnerabilities.size():
		_selected = 0
	var bg := ColorRect.new()
	bg.color = BG
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(bg)
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var root := VBoxContainer.new()
	add_child(root)
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.add_theme_constant_override("separation", 0)
	root.add_child(CyberUi.header("Vulnerability Scanner", "VANTA VulnScope 2.8 · authenticated configuration review", "bug", Color("#ff9f6e")))
	var pad := MarginContainer.new()
	pad.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	pad.size_flags_vertical = Control.SIZE_EXPAND_FILL
	pad.add_theme_constant_override("margin_left", 14)
	pad.add_theme_constant_override("margin_right", 14)
	pad.add_theme_constant_override("margin_top", 12)
	pad.add_theme_constant_override("margin_bottom", 12)
	root.add_child(pad)
	var v := VBoxContainer.new()
	v.size_flags_vertical = Control.SIZE_EXPAND_FILL
	v.add_theme_constant_override("separation", 10)
	pad.add_child(v)
	v.add_child(_kpi_row())
	v.add_child(_toolbar())
	var columns := HBoxContainer.new()
	columns.size_flags_vertical = Control.SIZE_EXPAND_FILL
	columns.add_theme_constant_override("separation", 10)
	v.add_child(columns)
	columns.add_child(_list_card())
	columns.add_child(_detail_card())

func _kpi_row() -> Control:
	var counts := OSState.vuln_counts()
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	var defs := [
		["OPEN FINDINGS", str(int(counts["total"])), Ui.ACCENT],
		["CRITICAL", str(int(counts["critical"])), Ui.DANGER],
		["HIGH", str(int(counts["high"])), Color("#ffa94d")],
		["MEDIUM", str(int(counts["medium"])), Color("#f7ce63")],
	]
	for d in defs:
		var p := CyberUi.card(LINE)
		p.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(p)
		var inner := CyberUi.inner(p, 14)
		inner.add_child(Ui.label(String(d[0]), 9, DIM))
		inner.add_child(Ui.label(String(d[1]), 23, Ui.TEXT))
		inner.add_child(Ui.label("in this assessment", 9, d[2]))
	return row

func _toolbar() -> Control:
	var p := CyberUi.card(LINE)
	var v := CyberUi.inner(p, 12)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	v.add_child(row)
	row.add_child(Ui.pill("Scope: " + String(OSState.project["id"]), DIM))
	row.add_child(Ui.pill("ACME delivery hosts", Ui.ACCENT))
	var fill := Control.new()
	fill.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	fill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(fill)
	row.add_child(Ui.label("Last scan: " + _last_scan, 10, DIM))
	var scan := CyberUi.action_button("  Rescan ACME hosts  ", Color("#ff9f6e"))
	scan.pressed.connect(_scan)
	row.add_child(scan)
	return p

func _scan() -> void:
	_last_scan = "just now"
	OSState.note_activity(7.0, 5.0, 18.0, "vulnscan")
	var counts := OSState.vuln_counts()
	OSState.notify("Scan complete · %d findings across the ACME hosts (%d critical)" % [int(counts["total"]), int(counts["critical"])])
	OSState.collect_evidence("t4", 0, "finding", "Service versions fingerprinted", "%d findings checked for version disclosure on the ACME hosts." % int(counts["total"]), "Vulnerability Scanner")
	OSState.collect_evidence("t5", 1, "finding", "Impact confirmed across the findings", "Reviewed the validated findings and their exposure.", "Vulnerability Scanner")
	_build()

func _list_card() -> Control:
	var p := CyberUi.card(LINE)
	p.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var v := CyberUi.inner(p, 12)
	var head := HBoxContainer.new()
	v.add_child(head)
	var title := Ui.label("Findings", 12, Ui.TEXT)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(title)
	head.add_child(Ui.pill(str(OSState.vulnerabilities.size()) + " open", Color("#ff9f6e")))
	v.add_child(_table_header())
	for i in range(OSState.vulnerabilities.size()):
		v.add_child(_finding_row(i))
	var fill := Control.new()
	fill.size_flags_vertical = Control.SIZE_EXPAND_FILL
	fill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_child(fill)
	return p

func _table_header() -> Control:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	row.add_child(CyberUi.table_label("SEVERITY", 80, 9, DIM))
	row.add_child(CyberUi.table_label("CVSS", 48, 9, DIM))
	row.add_child(CyberUi.table_label("HOST", 132, 9, DIM))
	row.add_child(CyberUi.table_label("FINDING", 0, 9, DIM))
	row.add_child(CyberUi.table_label("STATUS", 62, 9, DIM))
	return row

func _finding_row(index: int) -> Button:
	var finding: Dictionary = OSState.vulnerabilities[index]
	var severity := String(finding["severity"])
	var b := CyberUi.selected_row_button(32) if index == _selected else CyberUi.row_button(32)
	var row := CyberUi.row_content(b)
	var holder := HBoxContainer.new()
	holder.custom_minimum_size = Vector2(80, 0)
	holder.add_child(Ui.pill(severity, CyberUi.severity_color(severity)))
	row.add_child(holder)
	row.add_child(CyberUi.table_label(String(finding["cvss"]), 48, 10, Ui.TEXT))
	row.add_child(CyberUi.table_label(String(finding["host"]), 132, 10, DIM))
	row.add_child(CyberUi.table_label(String(finding["title"]), 0, 10, Ui.TEXT))
	row.add_child(CyberUi.table_label(String(finding["status"]), 62, 10, Ui.OK))
	b.pressed.connect(_pick.bind(index))
	return b

func _pick(index: int) -> void:
	_selected = index
	if index >= 0 and index < OSState.vulnerabilities.size():
		var finding: Dictionary = OSState.vulnerabilities[index]
		OSState.review_vuln(String(finding["id"]))
		if String(finding["id"]) == "VANTA-001":
			OSState.collect_evidence("t5", 0, "finding", "Default credentials on " + String(finding["host"]), "admin:changeme accepted by the Tomcat manager.", "Vulnerability Scanner")
	_build()

func _detail_card() -> Control:
	var p := CyberUi.card(LINE)
	p.custom_minimum_size = Vector2(470, 0)
	var v := CyberUi.inner(p, 14)
	if OSState.vulnerabilities.is_empty():
		v.add_child(Ui.label("No findings.", 10, DIM))
		return p
	var finding: Dictionary = OSState.vulnerabilities[_selected]
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 8)
	v.add_child(head)
	var title := Ui.label(String(finding["title"]), 13, Ui.TEXT)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	head.add_child(title)
	head.add_child(Ui.pill(String(finding["id"]), DIM))
	var meta := HBoxContainer.new()
	meta.add_theme_constant_override("separation", 6)
	v.add_child(meta)
	meta.add_child(Ui.pill(String(finding["hostname"]) + " : " + str(int(finding["port"])), Ui.ACCENT))
	meta.add_child(Ui.pill("CVSS " + String(finding["cvss"]), CyberUi.severity_color(String(finding["severity"]))))
	meta.add_child(Ui.pill(String(finding["severity"]), CyberUi.severity_color(String(finding["severity"]))))
	v.add_child(_section("DESCRIPTION", String(finding["description"])))
	v.add_child(_section("EVIDENCE", String(finding["evidence"])))
	v.add_child(_section("REMEDIATION", String(finding["remediation"])))
	var fill := Control.new()
	fill.size_flags_vertical = Control.SIZE_EXPAND_FILL
	fill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_child(fill)
	return p

func _section(title: String, body: String) -> Control:
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 2)
	v.add_child(Ui.label(title, 9, DIM))
	var text := Ui.label(body, 10, Ui.TEXT)
	text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.add_child(text)
	return v
