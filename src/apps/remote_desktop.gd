class_name RemoteDesktopApp
extends Control

# A remote machine is a computer, not a row in a table: this window draws that
# machine's own desktop, with its own wallpaper, files, accounts and session
# log. Nothing shown here is the local workstation's state.

const BG := Color("#0b0d13")
const DIM := Color("#a6adbb")

var initial_ip := ""

var _ip := ""
var _path := "/"
var _file := ""
var _selected_account := ""
var _error := ""
var _root: VBoxContainer
var _timer: Timer

func _ready() -> void:
	_ip = initial_ip
	var bg := ColorRect.new()
	bg.color = BG
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(bg)
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_root = VBoxContainer.new()
	_root.add_theme_constant_override("separation", 0)
	add_child(_root)
	_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_timer = Timer.new()
	_timer.wait_time = 3.0
	_timer.autostart = true
	_timer.timeout.connect(_tick)
	add_child(_timer)
	_rebuild()

func _tick() -> void:
	if not is_visible_in_tree() or _ip == "":
		return
	if OSState.remote_session_for(_ip) >= 0:
		_rebuild()

func _rebuild() -> void:
	for child in _root.get_children():
		_root.remove_child(child)
		child.queue_free()
	if _ip == "":
		_build_picker()
		return
	var state := OSState.remote_desktop_state(_ip)
	if state.is_empty():
		_build_missing()
		return
	if not bool(state["online"]):
		_build_offline(state)
		return
	if not bool(state["connected"]):
		_build_sign_in(state)
		return
	_build_desktop(state)

func _panel(color: Color, radius: int = 10, border: Color = Color("#2b3140")) -> PanelContainer:
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", Ui.box(color, radius, border))
	return panel

func _margins(box: Control, left: int, right: int, top: int, bottom: int) -> MarginContainer:
	var margin := MarginContainer.new()
	margin.add_theme_constant_override("margin_left", left)
	margin.add_theme_constant_override("margin_right", right)
	margin.add_theme_constant_override("margin_top", top)
	margin.add_theme_constant_override("margin_bottom", bottom)
	margin.add_child(box)
	return margin

func _btn(text: String, cb: Callable, width: int = 92) -> Button:
	var button := Ui.flat_button(text, 10)
	button.custom_minimum_size = Vector2(width, 25)
	button.pressed.connect(cb)
	return button

# --- Machine picker ------------------------------------------------------

func _build_picker() -> void:
	var page := _margins(VBoxContainer.new(), 18, 18, 16, 16)
	page.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_root.add_child(page)
	var body: VBoxContainer = page.get_child(0)
	body.add_theme_constant_override("separation", 10)
	body.add_child(Ui.strong("Remote Desktop", 16, Ui.TEXT))
	body.add_child(Ui.label("Choose a machine. Each one has its own desktop, accounts and files; signing in there does not touch this workstation.", 10, DIM))
	var list := _panel(Color("#141822"))
	body.add_child(list)
	var inner := _margins(VBoxContainer.new(), 12, 12, 10, 10)
	list.add_child(inner)
	var rows: VBoxContainer = inner.get_child(0)
	rows.add_theme_constant_override("separation", 6)
	for raw in OSState.machines():
		var machine: Dictionary = raw
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 8)
		rows.add_child(row)
		row.add_child(UiIcon.new("monitor", 14, Ui.OK if bool(machine["online"]) else DIM))
		var col := VBoxContainer.new()
		col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		col.add_theme_constant_override("separation", 0)
		row.add_child(col)
		col.add_child(Ui.label(String(machine["hostname"]) + " · " + String(machine["role"]), 10, Ui.TEXT))
		col.add_child(Ui.label(String(machine["os"]) + " · " + String(machine["ip"]) + " · " + String(machine["protocol"] if String(machine["protocol"]) != "" else "no remote shell"), 9, DIM))
		var open := _btn("Open desktop", _open_machine.bind(String(machine["ip"])), 108)
		open.disabled = not bool(machine["online"]) or String(machine["protocol"]) == ""
		row.add_child(open)

func _open_machine(ip: String) -> void:
	_ip = ip
	_path = "/"
	_file = ""
	_error = ""
	_selected_account = ""
	_rebuild()

func _build_missing() -> void:
	var page := _margins(VBoxContainer.new(), 18, 18, 16, 16)
	_root.add_child(page)
	var body: VBoxContainer = page.get_child(0)
	body.add_theme_constant_override("separation", 10)
	body.add_child(Ui.strong("That address is not in the asset list.", 14, Ui.TEXT))
	body.add_child(_btn("Choose a machine", _back_to_picker, 130))

func _build_offline(state: Dictionary) -> void:
	var page := _margins(VBoxContainer.new(), 18, 18, 16, 16)
	_root.add_child(page)
	var body: VBoxContainer = page.get_child(0)
	body.add_theme_constant_override("separation", 10)
	body.add_child(Ui.strong(String(state["hostname"]) + " is powered off", 14, Ui.DANGER))
	body.add_child(Ui.label("A remote desktop is a running computer. Power the machine on from Computer Management → Remote Machines first.", 10, DIM))
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	body.add_child(row)
	row.add_child(_btn("Power on", _power_on, 92))
	row.add_child(_btn("Choose a machine", _back_to_picker, 130))

func _power_on() -> void:
	OSState.set_machine_power(_ip, true)
	_rebuild()

func _back_to_picker() -> void:
	_ip = ""
	_path = "/"
	_file = ""
	_error = ""
	_rebuild()

# --- Sign in -------------------------------------------------------------

func _build_sign_in(state: Dictionary) -> void:
	var page := _margins(VBoxContainer.new(), 18, 18, 16, 16)
	_root.add_child(page)
	var body: VBoxContainer = page.get_child(0)
	body.add_theme_constant_override("separation", 10)
	body.add_child(Ui.strong(String(state["hostname"]) + " · " + String(state["protocol"]) + " sign-in", 16, Ui.TEXT))
	body.add_child(Ui.label("This machine has its own local accounts. The password is checked here, not on your workstation.", 10, DIM))
	var card := _panel(Color("#141822"))
	body.add_child(card)
	var inner := _margins(VBoxContainer.new(), 14, 14, 12, 12)
	card.add_child(inner)
	var form: VBoxContainer = inner.get_child(0)
	form.add_theme_constant_override("separation", 8)
	var accounts := OSState.remote_accounts(_ip)
	var pick := OptionButton.new()
	pick.focus_mode = Control.FOCUS_NONE
	pick.custom_minimum_size = Vector2(240, 28)
	pick.add_theme_font_size_override("font_size", 10)
	pick.add_theme_stylebox_override("normal", Ui.box(Color(1, 1, 1, 0.06), 6, Color("#2b3140")))
	pick.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	for index in range(accounts.size()):
		var account: Dictionary = accounts[index]
		pick.add_item(String(account["name"]) + " · " + String(account["type"]))
		if String(account["name"]) == _selected_account or (_selected_account == "" and index == 0):
			pick.selected = index
	form.add_child(pick)
	var password := LineEdit.new()
	password.secret = true
	password.placeholder_text = "Password"
	password.custom_minimum_size = Vector2(240, 28)
	password.add_theme_font_size_override("font_size", 10)
	password.add_theme_stylebox_override("normal", Ui.box(Color(1, 1, 1, 0.06), 6, Color("#2b3140")))
	password.add_theme_stylebox_override("focus", Ui.box(Color(1, 1, 1, 0.08), 6, Ui.ACCENT))
	form.add_child(password)
	var actions := HBoxContainer.new()
	actions.add_theme_constant_override("separation", 8)
	form.add_child(actions)
	actions.add_child(_btn("Sign in", _sign_in.bind(pick, password), 92))
	actions.add_child(_btn("Choose a machine", _back_to_picker, 130))
	if _error != "":
		var error := Ui.label(_error, 10, Ui.DANGER)
		error.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		form.add_child(error)
	form.add_child(Ui.label("Accounts on this host: " + ", ".join(PackedStringArray(_account_names(accounts))), 9, DIM))
	password.text_submitted.connect(func(_text: String) -> void: _sign_in(pick, password))

func _account_names(accounts: Array) -> Array:
	var out: Array = []
	for raw in accounts:
		out.append(String((raw as Dictionary).get("name", "")))
	return out

func _sign_in(pick: OptionButton, password: LineEdit) -> void:
	if pick == null or not is_instance_valid(pick) or password == null or not is_instance_valid(password):
		return
	var accounts := OSState.remote_accounts(_ip)
	if pick.selected < 0 or pick.selected >= accounts.size():
		return
	var account: Dictionary = accounts[pick.selected]
	var result := OSState.remote_attempt_logon(_ip, String(account["name"]), password.text)
	if not bool(result.get("ok", false)):
		_error = String(result.get("reason", "Sign-in failed."))
		_rebuild()
		return
	_error = ""
	_selected_account = String(account["name"])
	_path = "/"
	_file = ""
	_rebuild()

# --- The remote desktop --------------------------------------------------

func _build_desktop(state: Dictionary) -> void:
	var wallpaper: Color = state["wallpaper"]
	var accent: Color = state["accent"]
	var page := VBoxContainer.new()
	page.add_theme_constant_override("separation", 0)
	_root.add_child(page)
	page.add_child(_taskbar_top(state, accent))
	var body := HBoxContainer.new()
	body.add_theme_constant_override("separation", 10)
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	page.add_child(_margins(body, 12, 12, 10, 8))
	var desktop := _panel(wallpaper, 8, Color(wallpaper.r + 0.1, wallpaper.g + 0.1, wallpaper.b + 0.12))
	desktop.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	desktop.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.add_child(desktop)
	var inner := _margins(VBoxContainer.new(), 12, 12, 10, 10)
	desktop.add_child(inner)
	var surface: VBoxContainer = inner.get_child(0)
	surface.add_theme_constant_override("separation", 8)
	surface.add_child(_breadcrumb(accent))
	var grid := GridContainer.new()
	grid.columns = 5
	grid.add_theme_constant_override("h_separation", 8)
	grid.add_theme_constant_override("v_separation", 8)
	surface.add_child(grid)
	var items := OSState.remote_children_of(_ip, _path)
	if items.is_empty():
		surface.add_child(Ui.label("This folder is empty.", 10, DIM))
	for raw in items:
		grid.add_child(_desktop_icon(raw, accent))
	var fill := Control.new()
	fill.size_flags_vertical = Control.SIZE_EXPAND_FILL
	fill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	surface.add_child(fill)
	surface.add_child(_file_preview())
	var sessions := _panel(Color("#141822"))
	sessions.custom_minimum_size = Vector2(262, 0)
	body.add_child(sessions)
	var right := _margins(VBoxContainer.new(), 12, 12, 10, 10)
	sessions.add_child(right)
	var column: VBoxContainer = right.get_child(0)
	column.add_theme_constant_override("separation", 8)
	var summary := OSState.remote_system_summary(_ip)
	if not summary.is_empty():
		column.add_child(Ui.label(String(summary["title"]), 9, Ui.TEXT_FAINT))
		column.add_child(_system_block(summary, accent))
	column.add_child(Ui.label("LOCAL ACCOUNTS", 9, Ui.TEXT_FAINT))
	column.add_child(_accounts_block(accent))
	column.add_child(Ui.label("SESSION LOG", 9, Ui.TEXT_FAINT))
	column.add_child(_log_block())
	page.add_child(_taskbar(state, accent))

func _taskbar_top(state: Dictionary, accent: Color) -> Control:
	var panel := _panel(Color("#12151e"), 0, Color("#2b3140"))
	var inner := _margins(HBoxContainer.new(), 14, 14, 8, 8)
	panel.add_child(inner)
	var row: HBoxContainer = inner.get_child(0)
	row.add_theme_constant_override("separation", 10)
	row.add_child(UiIcon.new("monitor", 16, accent))
	var title := Ui.label(String(state["hostname"]) + " · " + String(state["os"]), 11, Ui.TEXT)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(title)
	row.add_child(Ui.pill(String(state["ip"]), DIM))
	row.add_child(Ui.pill(String(state["protocol"]) + " · " + String(state["user"]), accent))
	row.add_child(_btn("Disconnect", _disconnect, 96))
	return panel

func _breadcrumb(accent: Color) -> Control:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 6)
	row.add_child(_btn("Up", _go_up, 52))
	row.add_child(_btn("Desktop", _go_root, 72))
	var path := Ui.label(String(_path), 9, DIM)
	path.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	path.add_theme_font_override("font", Ui.mono())
	row.add_child(path)
	row.add_child(Ui.pill("%d items" % OSState.remote_children_of(_ip, _path).size(), accent))
	return row

func _desktop_icon(raw: Dictionary, accent: Color) -> Control:
	var node: Dictionary = raw
	var folder := String(node["type"]) == "folder"
	var button := Button.new()
	button.flat = false
	button.focus_mode = Control.FOCUS_NONE
	button.custom_minimum_size = Vector2(104, 74)
	button.add_theme_stylebox_override("normal", Ui.box(Color(1, 1, 1, 0.04), 6, Color(1, 1, 1, 0.06)))
	button.add_theme_stylebox_override("hover", Ui.box(Color(1, 1, 1, 0.12), 6, Color(1, 1, 1, 0.12)))
	button.add_theme_stylebox_override("pressed", Ui.box(Color(1, 1, 1, 0.18), 6))
	button.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	button.tooltip_text = String(node["path"])
	var column := VBoxContainer.new()
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_theme_constant_override("separation", 4)
	button.add_child(column)
	column.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	column.alignment = BoxContainer.ALIGNMENT_CENTER
	var icon := UiIcon.new("folder" if folder else "file", 26, accent if folder else Color("#c8b48a"))
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_child(icon)
	var label := Ui.label(String(node["name"]), 9, Ui.TEXT)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_child(label)
	button.pressed.connect(_open_item.bind(node))
	return button

func _open_item(node: Dictionary) -> void:
	if String(node["type"]) == "folder":
		_path = String(node["path"])
		_file = ""
	else:
		_file = String(node["path"])
	_rebuild()

func _go_up() -> void:
	if _path == "/":
		return
	var parts := _path.trim_prefix("/").split("/", false)
	parts.remove_at(parts.size() - 1)
	_path = "/" + "/".join(PackedStringArray(parts)) if not parts.is_empty() else "/"
	_file = ""
	_rebuild()

func _go_root() -> void:
	_path = "/"
	_file = ""
	_rebuild()

func _file_preview() -> Control:
	var panel := _panel(Color(0, 0, 0, 0.22), 6, Color(1, 1, 1, 0.08))
	panel.custom_minimum_size = Vector2(0, 132)
	var inner := _margins(VBoxContainer.new(), 10, 10, 8, 8)
	panel.add_child(inner)
	var column: VBoxContainer = inner.get_child(0)
	column.add_theme_constant_override("separation", 4)
	if _file == "":
		column.add_child(Ui.label("Open a file on this desktop to read it here.", 9, DIM))
		return panel
	column.add_child(Ui.label(String(_file), 10, Ui.TEXT))
	var text := Ui.label(OSState.remote_read_file(_ip, _file), 9, DIM)
	text.add_theme_font_override("font", Ui.mono())
	text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	column.add_child(text)
	return panel

# The right-hand column describes the operating system that is actually on
# this host, so pivoting from the file server to the build box feels different.
func _system_block(summary: Dictionary, accent: Color) -> Control:
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 2)
	var rows: Array = summary.get("rows", [])
	for raw in rows:
		var line := Ui.label(String(raw), 8, DIM)
		line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		line.add_theme_font_override("font", Ui.mono())
		box.add_child(line)
	var health := OSState.machine_state(_ip)
	box.add_child(Ui.pill("uptime " + String(health.get("uptime", "unknown")), accent))
	return box

func _accounts_block(accent: Color) -> Control:
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 4)
	for raw in OSState.remote_accounts(_ip):
		var account: Dictionary = raw
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 6)
		box.add_child(row)
		row.add_child(UiIcon.new("user", 11, accent if bool(account.get("enabled", true)) else DIM))
		var col := VBoxContainer.new()
		col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		col.add_theme_constant_override("separation", 0)
		row.add_child(col)
		col.add_child(Ui.label(String(account["name"]), 9, Ui.TEXT))
		col.add_child(Ui.label(String(account["type"]) + ("" if bool(account.get("enabled", true)) else " · disabled"), 8, DIM))
		row.add_child(_btn("Reset", _remote_reset.bind(String(account["name"])), 54))
		row.add_child(_btn("Disable" if bool(account.get("enabled", true)) else "Enable", _remote_toggle.bind(String(account["name"]), bool(account.get("enabled", true))), 62))
	return box

func _remote_reset(name: String) -> void:
	var dialog := TextPromptDialog.ask_secret(self, "Reset remote password", "New password for " + name + " on this remote machine. Your workstation accounts are not touched.", "Reset")
	if dialog != null:
		dialog.answered.connect(_on_remote_password.bind(name))

func _on_remote_password(password: String, name: String) -> void:
	var error := OSState.remote_set_password(_ip, name, password)
	OSState.notify(error if error != "" else "Password reset on the remote machine only.")
	_rebuild()

func _remote_toggle(name: String, enabled: bool) -> void:
	var error := OSState.remote_set_account_enabled(_ip, name, not enabled)
	if error != "":
		OSState.notify(error)
	_rebuild()

func _log_block() -> Control:
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 2)
	var lines := OSState.remote_log_lines(_ip)
	if lines.is_empty():
		box.add_child(Ui.label("No entries yet.", 9, DIM))
	var count := 0
	for raw in lines:
		if count >= 9:
			break
		count += 1
		var line := Ui.label(String(raw), 8, DIM)
		line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		line.add_theme_font_override("font", Ui.mono())
		box.add_child(line)
	return box

func _taskbar(state: Dictionary, accent: Color) -> Control:
	var panel := _panel(Color("#12151e"), 0, Color("#2b3140"))
	var inner := _margins(HBoxContainer.new(), 12, 12, 6, 6)
	panel.add_child(inner)
	var row: HBoxContainer = inner.get_child(0)
	row.add_theme_constant_override("separation", 8)
	row.add_child(UiIcon.new("windows", 14, accent))
	row.add_child(_btn("Start", _go_root, 62))
	row.add_child(Ui.pill(String(state["user"]) + "@" + String(state["hostname"]), DIM))
	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	spacer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(spacer)
	row.add_child(Ui.label("Uptime " + String(state["uptime"]), 9, DIM))
	row.add_child(Ui.label(OSState.sim_clock_text(), 10, Ui.TEXT))
	return panel

func _disconnect() -> void:
	OSState.disconnect_machine(_ip)
	OSState.notify("Disconnected from " + _ip + ".")
	_ip = ""
	_path = "/"
	_file = ""
	_back_to_picker()
