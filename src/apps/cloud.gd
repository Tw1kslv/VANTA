class_name CloudConsole
extends Control

# One console for the pack's cloud account. Every list is read from OSState,
# and a fix writes back to it, so the bucket a player closes stays closed.

const BG := Color("#0d1017")
const SIDE := Color("#0a0c11")
const CARD := Color("#161a24")
const LINE := Color("#2b3140")
const DIM := Color("#a6adbb")

const VIEWS := [
	{"id": "overview", "label": "Overview", "icon": "grid"},
	{"id": "storage", "label": "Storage", "icon": "archive"},
	{"id": "identity", "label": "Identity", "icon": "user"},
	{"id": "compute", "label": "Compute", "icon": "monitor"},
	{"id": "audit", "label": "Audit Log", "icon": "notes"},
]

var _view := "overview"
var _nav: Dictionary = {}
var _body: VBoxContainer
var _heading: Label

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
	show_view("overview")

func show_view(id: String) -> void:
	_view = id
	if _heading != null:
		_heading.text = _title()
	for key in _nav.keys():
		_style_nav(_nav[key], String(key) == id)
	_rebuild()

func _title() -> String:
	for v in VIEWS:
		if String(v["id"]) == _view:
			return String(v["label"])
	return "Overview"

func _sidebar() -> Control:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", Ui.box(SIDE, 0))
	p.custom_minimum_size = Vector2(196, 0)
	var m := MarginContainer.new()
	m.add_theme_constant_override("margin_left", 12)
	m.add_theme_constant_override("margin_right", 12)
	m.add_theme_constant_override("margin_top", 14)
	p.add_child(m)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 5)
	m.add_child(v)
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 9)
	v.add_child(head)
	head.add_child(UiIcon.new("browser", 22, Ui.ACCENT))
	var hv := VBoxContainer.new()
	hv.add_theme_constant_override("separation", -4)
	head.add_child(hv)
	hv.add_child(Ui.label("Cloud Console", 14, Ui.TEXT))
	hv.add_child(Ui.label("Assets and misconfigurations", 9, DIM))
	v.add_child(Ui.gap(8))
	for def in VIEWS:
		var b := _nav_row(String(def["id"]), String(def["label"]), String(def["icon"]))
		_nav[String(def["id"])] = b
		v.add_child(b)
	var fill := Control.new()
	fill.size_flags_vertical = Control.SIZE_EXPAND_FILL
	fill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_child(fill)
	v.add_child(Ui.label("ACCOUNT", 9, DIM))
	v.add_child(Ui.label(OSState.username + "@" + OSState.domain, 9, Ui.TEXT_FAINT))
	return p

func _nav_row(id: String, text: String, kind: String) -> Button:
	var b := Button.new()
	b.flat = false
	b.focus_mode = Control.FOCUS_NONE
	b.custom_minimum_size = Vector2(0, 31)
	b.add_theme_stylebox_override("normal", Ui.box(Color(0, 0, 0, 0), 6))
	b.add_theme_stylebox_override("hover", Ui.box(Color(1, 1, 1, 0.07), 6))
	b.add_theme_stylebox_override("pressed", Ui.box(Color(1, 1, 1, 0.12), 6))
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
	var top := PanelContainer.new()
	top.add_theme_stylebox_override("panel", Ui.box(Color("#12151e"), 0, LINE))
	var tm := MarginContainer.new()
	tm.add_theme_constant_override("margin_left", 16)
	tm.add_theme_constant_override("margin_right", 16)
	tm.add_theme_constant_override("margin_top", 9)
	tm.add_theme_constant_override("margin_bottom", 9)
	top.add_child(tm)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	tm.add_child(row)
	_heading = Ui.label("Overview", 12, Ui.TEXT)
	row.add_child(_heading)
	var fill := Control.new()
	fill.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(fill)
	row.add_child(Ui.pill(OSState.sim_clock_text(), DIM))
	v.add_child(top)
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

func _rebuild() -> void:
	if _body == null:
		return
	for c in _body.get_children():
		_body.remove_child(c)
		c.queue_free()
	if not OSState.has_cloud_account():
		var empty := _card("")
		empty.add_child(Ui.label("This engagement has no cloud account.", 11, Ui.TEXT))
		empty.add_child(Ui.label("Open an engagement that carries cloud assets, such as the Meridian cloud assessment.", 9, DIM))
		return
	match _view:
		"storage":
			_build_storage()
		"identity":
			_build_identity()
		"compute":
			_build_compute()
		"audit":
			_build_audit()
		_:
			_build_overview()

func _card(title: String, caption: String = "") -> VBoxContainer:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", Ui.box(CARD, 10, LINE))
	_body.add_child(p)
	var m := MarginContainer.new()
	m.add_theme_constant_override("margin_left", 14)
	m.add_theme_constant_override("margin_right", 14)
	m.add_theme_constant_override("margin_top", 12)
	m.add_theme_constant_override("margin_bottom", 12)
	p.add_child(m)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 7)
	m.add_child(v)
	if title != "":
		v.add_child(Ui.strong(title, 12, Ui.TEXT))
	if caption != "":
		var l := Ui.label(caption, 9, DIM)
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		v.add_child(l)
	return v

func _row(parent: VBoxContainer, text: String, value: String, color: Color = DIM) -> void:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	parent.add_child(row)
	var l := Ui.label(text, 10, Ui.TEXT)
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	l.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	row.add_child(l)
	row.add_child(Ui.label(value, 10, color))

func _fix_button(parent: Container, kind: String, id: String) -> void:
	var b := Ui.flat_button("Fix", 10)
	b.focus_mode = Control.FOCUS_NONE
	b.pressed.connect(_run_fix.bind(kind, id))
	parent.add_child(b)

func _run_fix(kind: String, id: String) -> void:
	var message := OSState.cloud_fix(kind, id)
	OSState.notify(message)
	_rebuild()

func _build_overview() -> void:
	var cloud := OSState.cloud_assets()
	var head := _card("")
	head.add_child(Ui.label(String(cloud.get("account", "Cloud account")), 13, Ui.TEXT))
	_row(head, "Provider", String(cloud.get("provider", "Vanta Cloud")))
	_row(head, "Region", String(cloud.get("region", "eu-west-2")))
	_row(head, "Environment", String(cloud.get("environment", "staging")))
	var findings := OSState.cloud_findings()
	var stats := _card("")
	stats.add_child(Ui.label("Open findings", 11, Ui.TEXT))
	if findings.is_empty():
		stats.add_child(Ui.label("Every described asset is clean. A reloaded session keeps the fixes.", 10, DIM))
	for raw in findings:
		var finding: Dictionary = raw
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 8)
		stats.add_child(row)
		row.add_child(Ui.pill(String(finding["severity"]), Ui.DANGER if String(finding["severity"]) == "Critical" else Ui.WARN))
		var v := VBoxContainer.new()
		v.add_theme_constant_override("separation", 1)
		v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(v)
		v.add_child(Ui.label(String(finding["title"]), 11, Ui.TEXT))
		v.add_child(Ui.label(String(finding["detail"]), 9, DIM))
		_fix_button(row, String(finding["kind"]), String(finding["id"]))
	var audit := _card("", "Every fix writes an audit entry.")
	var entries := OSState.cloud_audit_rows(4)
	if entries.is_empty():
		audit.add_child(Ui.label("No console action yet.", 9, DIM))
	for raw in entries:
		var entry: Dictionary = raw
		_row(audit, String(entry.get("time", "")) + " · " + String(entry.get("action", "")), String(entry.get("actor", "")), DIM)

func _build_storage() -> void:
	var cloud := OSState.cloud_assets()
	var v := _card("Buckets", "A public bucket is readable by anyone on the internet.")
	var buckets: Array = cloud.get("buckets", [])
	if buckets.is_empty():
		v.add_child(Ui.label("No buckets in this account.", 9, DIM))
	for raw in buckets:
		var bucket: Dictionary = raw
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 8)
		v.add_child(row)
		row.add_child(Ui.pill("public" if bool(bucket.get("public", false)) else "private", Ui.DANGER if bool(bucket.get("public", false)) else Ui.OK))
		var col := VBoxContainer.new()
		col.add_theme_constant_override("separation", 1)
		col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(col)
		col.add_child(Ui.label(String(bucket.get("name", "")), 11, Ui.TEXT))
		col.add_child(Ui.label(str(int(bucket.get("objects", 0))) + " objects · " + String(bucket.get("purpose", "")), 9, DIM))
		if bool(bucket.get("public", false)):
			_fix_button(row, "bucket", String(bucket.get("name", "")))
	var objects := _card("Sample objects")
	for raw in (cloud.get("objects", []) as Array):
		var obj: Dictionary = raw
		_row(objects, String(obj.get("path", "")), String(obj.get("kind", "object")))

func _build_identity() -> void:
	var cloud := OSState.cloud_assets()
	var users := _card("Users", "An administrator without MFA is one password away from the whole account.")
	for raw in (cloud.get("users", []) as Array):
		var user: Dictionary = raw
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 8)
		users.add_child(row)
		row.add_child(Ui.pill("admin" if bool(user.get("admin", false)) else "member", Ui.WARN if bool(user.get("admin", false)) else DIM))
		var col := VBoxContainer.new()
		col.add_theme_constant_override("separation", 1)
		col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(col)
		col.add_child(Ui.label(String(user.get("name", "")), 11, Ui.TEXT))
		col.add_child(Ui.label("MFA " + ("on" if bool(user.get("mfa", false)) else "off") + " · " + String(user.get("role", "")), 9, Ui.OK if bool(user.get("mfa", false)) else Ui.DANGER))
		if bool(user.get("admin", false)) and not bool(user.get("mfa", false)):
			_fix_button(row, "user", String(user.get("name", "")))
	var keys := _card("API keys", "A key with the * scope cannot be limited after it leaks; rotate it.")
	for raw in (cloud.get("keys", []) as Array):
		var key: Dictionary = raw
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 8)
		keys.add_child(row)
		row.add_child(Ui.pill("*" if String(key.get("scope", "")) == "*" else "scoped", Ui.DANGER if String(key.get("scope", "")) == "*" else Ui.OK))
		var col := VBoxContainer.new()
		col.add_theme_constant_override("separation", 1)
		col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(col)
		col.add_child(Ui.label(String(key.get("name", "")), 11, Ui.TEXT))
		col.add_child(Ui.label("scope " + String(key.get("scope", "")) + " · " + str(int(key.get("age_days", 0))) + " days old", 9, DIM))
		_fix_button(row, "key", String(key.get("name", "")))
	var roles := _card("Roles")
	for raw in (cloud.get("roles", []) as Array):
		var role: Dictionary = raw
		_row(roles, String(role.get("name", "")), String(role.get("scope", "")), DIM)

func _build_compute() -> void:
	var cloud := OSState.cloud_assets()
	var vms := _card("Virtual machines", "Staging hosts should not answer on a public address.")
	for raw in (cloud.get("vms", []) as Array):
		var vm: Dictionary = raw
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 8)
		vms.add_child(row)
		var public_ip := String(vm.get("public_ip", ""))
		row.add_child(Ui.pill("internet" if public_ip != "" else "internal", Ui.WARN if public_ip != "" else Ui.OK))
		var col := VBoxContainer.new()
		col.add_theme_constant_override("separation", 1)
		col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(col)
		col.add_child(Ui.label(String(vm.get("name", "")), 11, Ui.TEXT))
		col.add_child(Ui.label(String(vm.get("size", "")) + " · " + String(vm.get("private_ip", "")) + ("" if public_ip == "" else " · public " + public_ip), 9, DIM))
		if public_ip != "":
			_fix_button(row, "vm", String(vm.get("name", "")))

func _build_audit() -> void:
	var v := _card("Audit log", "Newest first. A fix by the analyst appears here as an action.")
	var rows := OSState.cloud_audit_rows(30)
	if rows.is_empty():
		v.add_child(Ui.label("No entries yet.", 9, DIM))
	for raw in rows:
		var entry: Dictionary = raw
		_row(v, String(entry.get("time", "")) + "  ·  " + String(entry.get("action", "")), String(entry.get("actor", "")), DIM)
