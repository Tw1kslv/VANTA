class_name SettingsApp
extends Control

const SIDE := Color("#0a111e")

var _content: VBoxContainer

func _ready() -> void:
	var root := HBoxContainer.new()
	add_child(root)
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.add_theme_constant_override("separation", 0)
	var side := PanelContainer.new()
	side.add_theme_stylebox_override("panel", Ui.box(SIDE, 0))
	side.custom_minimum_size = Vector2(200, 0)
	root.add_child(side)
	var sm := MarginContainer.new()
	sm.add_theme_constant_override("margin_left", 14)
	sm.add_theme_constant_override("margin_right", 10)
	sm.add_theme_constant_override("margin_top", 14)
	side.add_child(sm)
	var sv := VBoxContainer.new()
	sv.add_theme_constant_override("separation", 4)
	sm.add_child(sv)
	sv.add_child(Ui.label(OSState.user_name, 13, Ui.TEXT))
	sv.add_child(Ui.label(OSState.machine_name, 10, Ui.TEXT_FAINT))
	sv.add_child(Ui.gap(8))
	sv.add_child(_side_button("System", "monitor", "system"))
	sv.add_child(_side_button("Network & internet", "wifi", "network"))
	sv.add_child(_side_button("Accounts", "user", "accounts"))
	sv.add_child(_side_button("Privacy & security", "shield", ""))
	sv.add_child(_side_button("VANTA Update", "gear", ""))
	var body := VBoxContainer.new()
	body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	root.add_child(body)
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	body.add_child(scroll)
	var m := MarginContainer.new()
	m.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	m.add_theme_constant_override("margin_left", 24)
	m.add_theme_constant_override("margin_right", 24)
	m.add_theme_constant_override("margin_top", 20)
	m.add_theme_constant_override("margin_bottom", 20)
	scroll.add_child(m)
	_content = VBoxContainer.new()
	_content.add_theme_constant_override("separation", 10)
	m.add_child(_content)
	_show("system")

func _side_button(text: String, kind: String, page: String) -> Button:
	var b := Button.new()
	b.flat = true
	b.focus_mode = Control.FOCUS_NONE
	b.custom_minimum_size = Vector2(0, 32)
	b.add_theme_stylebox_override("normal", StyleBoxEmpty.new())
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
	row.add_child(UiIcon.new(kind, 14, Ui.TEXT_DIM))
	var l := Ui.label(text, 12, Ui.TEXT_DIM)
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(l)
	b.pressed.connect(_on_side.bind(text, page))
	return b

func _on_side(text: String, page: String) -> void:
	if page == "":
		OSState.notify(text + " isn't implemented yet.")
		return
	_show(page)

func _show(page: String) -> void:
	for c in _content.get_children():
		_content.remove_child(c)
		c.queue_free()
	match page:
		"system":
			_content.add_child(Ui.label("System", 20, Ui.TEXT))
			_content.add_child(Ui.dim("Simulated device information for " + OSState.machine_name, 11))
			_content.add_child(Ui.gap(6))
			_content.add_child(_card("Device specifications", [
				["Device name", OSState.machine_name],
				["Operating system", OSState.os_name],
				["Build", OSState.os_build],
				["Processor", "Intel Core i7-13700H"],
				["Installed RAM", "32.0 GB"],
				["Storage", "1.0 TB SSD"],
				["System type", "64-bit operating system"],
			]))
			_content.add_child(_card("Environment", [
				["User", OSState.user_name],
				["Role", OSState.user_role],
				["Email", OSState.email],
				["Employer", OSState.company],
			]))
		"network":
			_content.add_child(Ui.label("Network & internet", 20, Ui.TEXT))
			_content.add_child(Ui.dim("Values are simulated for the assessment environment.", 11))
			_content.add_child(Ui.gap(6))
			_content.add_child(_card("Ethernet", [
				["Adapter", "Intel I219-V"],
				["IPv4 address", OSState.local_ip],
				["Subnet mask", OSState.subnet_mask],
				["Default gateway", OSState.gateway],
				["DNS servers", OSState.dns_servers],
			]))
			_content.add_child(_card("Firewall", [
				["Domain profile", "Enabled"],
				["Inbound rules", "112"],
				["Outbound rules", "96"],
			]))
		"accounts":
			_content.add_child(Ui.label("Accounts", 20, Ui.TEXT))
			_content.add_child(Ui.dim("This account exists only inside the simulation.", 11))
			_content.add_child(Ui.gap(6))
			_content.add_child(_card("Profile", [
				["Display name", OSState.user_name],
				["Job title", OSState.user_role],
				["Email", OSState.email],
				["Company", OSState.company],
				["Access tier", "Analyst — standard"],
			]))
	_content.add_child(Ui.gap(8))
	_content.add_child(Ui.dim("VANTA OS is a simulated environment. Only the System, Network and Accounts pages are wired up so far.", 10))

func _card(title: String, rows: Array) -> Control:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", Ui.box(Color("#101828"), 10, Ui.STROKE))
	var m := MarginContainer.new()
	m.add_theme_constant_override("margin_left", 16)
	m.add_theme_constant_override("margin_right", 16)
	m.add_theme_constant_override("margin_top", 14)
	m.add_theme_constant_override("margin_bottom", 14)
	p.add_child(m)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 8)
	m.add_child(v)
	v.add_child(Ui.label(title, 13, Ui.TEXT))
	for r in rows:
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 12)
		v.add_child(row)
		var k := Ui.label(String(r[0]), 11, Ui.TEXT_DIM)
		k.custom_minimum_size = Vector2(160, 0)
		row.add_child(k)
		var val := Ui.label(String(r[1]), 11, Ui.TEXT)
		val.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		val.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		row.add_child(val)
	return p
