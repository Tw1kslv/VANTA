class_name SettingsApp
extends Control

const SIDE := Color("#0a111e")

const PAGES := [
	["System", "monitor", "system"],
	["Play mode", "grid", "mode"],
	["Accessibility", "accessibility", "accessibility"],
	["Display", "image", "display"],
	["Sound", "volume", "sound"],
	["Network & internet", "wifi", "network"],
	["Desktop", "monitor", "desktop"],
	["Default apps", "file", "defaults"],
	["Accounts", "user", "accounts"],
	["Privacy & security", "shield", "privacy"],
	["Storage", "folder", "storage"],
	["Date & time", "clock", "datetime"],
	["Environment", "terminal", "environment"],
	["Installed apps", "grid", "apps"],
	["VANTA Update", "gear", "update"],
]

var _content: VBoxContainer
var _side_buttons: Dictionary = {}
var _page := "system"
var _volume_slider: HSlider = null
var _mute_check: CheckButton = null
var _volume_before_mute := 64

func _ready() -> void:
	var root := HBoxContainer.new()
	add_child(root)
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.add_theme_constant_override("separation", 0)
	var side := PanelContainer.new()
	side.add_theme_stylebox_override("panel", Ui.box(SIDE, 0))
	side.custom_minimum_size = Vector2(214, 0)
	root.add_child(side)
	var sm := MarginContainer.new()
	sm.add_theme_constant_override("margin_left", 14)
	sm.add_theme_constant_override("margin_right", 10)
	sm.add_theme_constant_override("margin_top", 14)
	sm.add_theme_constant_override("margin_bottom", 12)
	side.add_child(sm)
	var sv := VBoxContainer.new()
	sv.add_theme_constant_override("separation", 2)
	sm.add_child(sv)
	sv.add_child(Ui.label(OSState.user_name, 13, Ui.TEXT))
	sv.add_child(Ui.label(OSState.machine_name, 10, Ui.TEXT_FAINT))
	sv.add_child(Ui.gap(8))
	for page in PAGES:
		var b := _side_button(String(page[0]), String(page[1]), String(page[2]))
		sv.add_child(b)
		if String(page[2]) != "":
			_side_buttons[String(page[2])] = b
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
	_content.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_content.add_theme_constant_override("separation", 10)
	m.add_child(_content)
	_show("system")

func _side_button(text: String, kind: String, page: String) -> Button:
	var b := Button.new()
	b.flat = false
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
	var ic := UiIcon.new(kind, 14, Ui.TEXT_DIM)
	ic.name = "Icon"
	row.add_child(ic)
	var l := Ui.label(text, 12, Ui.TEXT_DIM)
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	l.name = "Text"
	row.add_child(l)
	b.pressed.connect(_on_side.bind(text, page))
	return b

func _on_side(text: String, page: String) -> void:
	if page == "":
		OSState.notify(text + " isn't implemented yet.")
		return
	_show(page)

func _restyle_side(page: String) -> void:
	for key in _side_buttons.keys():
		var b: Button = _side_buttons[key]
		var on: bool = String(key) == page
		var row := b.get_child(0)
		var l: Label = row.get_node("Text")
		l.add_theme_color_override("font_color", Ui.TEXT if on else Ui.TEXT_DIM)
		var ic: Control = row.get_node("Icon")
		ic.queue_redraw()
		b.add_theme_stylebox_override("normal", Ui.box(Color(Ui.ACCENT.r, Ui.ACCENT.g, Ui.ACCENT.b, 0.14), 6) if on else StyleBoxEmpty.new())

func _show(page: String) -> void:
	_page = page
	_volume_slider = null
	_mute_check = null
	_restyle_side(page)
	for c in _content.get_children():
		_content.remove_child(c)
		c.queue_free()
	match page:
		"system":
			_page_system()
		"mode":
			_page_mode()
		"accessibility":
			_page_accessibility()
		"display":
			_page_display()
		"sound":
			_page_sound()
		"network":
			_page_network()
		"desktop":
			_page_desktop()
		"defaults":
			_page_defaults()
		"accounts":
			_page_accounts()
		"privacy":
			_page_privacy()
		"storage":
			_page_storage()
		"datetime":
			_page_datetime()
		"environment":
			_page_environment()
		"apps":
			_page_apps()
		"update":
			_page_update()

func _heading(title: String, subtitle: String) -> void:
	_content.add_child(Ui.label(title, 20, Ui.TEXT))
	_content.add_child(Ui.dim(subtitle, 11))
	_content.add_child(Ui.gap(4))

func _panel(title: String) -> VBoxContainer:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", Ui.box(Color("#151923"), 10, Ui.STROKE))
	_content.add_child(p)
	var m := MarginContainer.new()
	m.add_theme_constant_override("margin_left", 16)
	m.add_theme_constant_override("margin_right", 16)
	m.add_theme_constant_override("margin_top", 14)
	m.add_theme_constant_override("margin_bottom", 14)
	p.add_child(m)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 8)
	m.add_child(v)
	if title != "":
		v.add_child(Ui.label(title, 13, Ui.TEXT))
	return v

func _key_value(parent: VBoxContainer, key: String, value: String) -> void:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	parent.add_child(row)
	var k := Ui.label(key, 11, Ui.TEXT_DIM)
	k.custom_minimum_size = Vector2(180, 0)
	row.add_child(k)
	var v := Ui.label(value, 11, Ui.TEXT)
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	row.add_child(v)

func _card(title: String, rows: Array) -> Control:
	var v := _panel(title)
	for r in rows:
		_key_value(v, String(r[0]), String(r[1]))
	return v.get_parent().get_parent()

func _slider_row(parent: VBoxContainer, key: String, value: int, min_v: int = 0) -> HSlider:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	parent.add_child(row)
	var k := Ui.label(key, 11, Ui.TEXT_DIM)
	k.custom_minimum_size = Vector2(180, 0)
	row.add_child(k)
	var slider := HSlider.new()
	slider.min_value = min_v
	slider.max_value = 100
	slider.step = 1
	slider.value = value
	slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	slider.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	slider.custom_minimum_size = Vector2(0, 24)
	row.add_child(slider)
	var readout := Ui.label(str(value) + "%", 11, Ui.TEXT)
	readout.custom_minimum_size = Vector2(48, 0)
	readout.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	row.add_child(readout)
	slider.value_changed.connect(_on_slider.bind(k.text, readout, slider))
	return slider

func _on_slider(_value: float, key: String, readout: Label, slider: HSlider) -> void:
	if key == "Master volume":
		OSState.set_volume(int(slider.value))
		if _mute_check != null and is_instance_valid(_mute_check):
			_mute_check.set_pressed_no_signal(int(slider.value) == 0)
	elif key == "Brightness":
		OSState.set_brightness(int(slider.value))
	slider.value = clampf(slider.value, slider.min_value, slider.max_value)
	readout.text = str(int(slider.value)) + "%"

func _toggle_row(parent: VBoxContainer, key: String, hint: String, on: bool, callback: Callable) -> CheckButton:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	parent.add_child(row)
	var box := VBoxContainer.new()
	box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	box.add_theme_constant_override("separation", 0)
	row.add_child(box)
	box.add_child(Ui.label(key, 11, Ui.TEXT))
	if hint != "":
		box.add_child(Ui.label(hint, 10, Ui.TEXT_FAINT))
	var check := CheckButton.new()
	check.button_pressed = on
	check.focus_mode = Control.FOCUS_NONE
	check.toggled.connect(callback)
	row.add_child(check)
	return check

func _choice_row(parent: VBoxContainer, key: String, options: Array, current: String, callback: Callable) -> void:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	parent.add_child(row)
	var k := Ui.label(key, 11, Ui.TEXT_DIM)
	k.custom_minimum_size = Vector2(180, 0)
	row.add_child(k)
	var pick := OptionButton.new()
	pick.focus_mode = Control.FOCUS_NONE
	pick.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	pick.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	pick.custom_minimum_size = Vector2(0, 28)
	pick.add_theme_font_size_override("font_size", 11)
	pick.add_theme_stylebox_override("normal", Ui.box(Color(1, 1, 1, 0.07), 6, Color(1, 1, 1, 0.1)))
	pick.add_theme_stylebox_override("hover", Ui.box(Color(1, 1, 1, 0.1), 6, Color(1, 1, 1, 0.14)))
	pick.add_theme_stylebox_override("pressed", Ui.box(Color(1, 1, 1, 0.12), 6, Ui.ACCENT))
	pick.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	var selected := 0
	for i in range(options.size()):
		pick.add_item(String(options[i]))
		if String(options[i]) == current:
			selected = i
	pick.selected = selected
	pick.item_selected.connect(func(index: int) -> void: callback.call(String(options[index])))
	row.add_child(pick)

func _page_system() -> void:
	_heading("System", "Device information for " + OSState.machine_name)
	_card("Device specifications", [
		["Device name", OSState.machine_name],
		["Operating system", OSState.os_name],
		["Build", OSState.os_build],
		["Licensed to", OSState.user_name + " · " + OSState.company],
		["Processor", "Intel Core i7-13700H"],
		["Installed RAM", "32.0 GB"],
		["Storage", "1.0 TB SSD"],
		["System type", "64-bit operating system"],
	])
	_card("Environment", [
		["User", OSState.user_name],
		["Role", OSState.user_role],
		["Email", OSState.email],
		["Employer", OSState.company],
		["Play mode", OSState.mode_label()],
	])
	_card("Window management", [
		["Snap left or right", "Alt + Left / Right arrow"],
		["Maximize", "Alt + Up, or double-click the title bar"],
		["Restore or minimize", "Alt + Down"],
		["Snap to a corner", "Drag the window into a corner"],
		["Pull a snapped window out", "Drag its title bar away from the edge"],
		["Cycle windows", "Alt + Tab, or Alt + Shift + Tab backwards"],
		["Launch a pinned app", "Alt + 1 to Alt + 9, in the order they sit in Start"],
		["Task View", "Win + Tab, or the grid button in the taskbar"],
		["Move a window to another desktop", "Drag its card in Task View"],
		["Switch desktop", "Ctrl + Alt + Left / Right"],
		["File Explorer", "Ctrl + Alt + E"],
		["Run a program", "Ctrl + Alt + R"],
		["Settings", "Ctrl + Alt + I"],
		["Lock the workstation", "Ctrl + Alt + L, or Ctrl + L"],
		["Move a file between apps", "Drag it from File Explorer onto Terminal, Notes or Archive Manager"],
	])

# Play modes configure the experience around one simulation. Switching reloads
# the machine in the other mode and never copies state between the two saves.
func _page_mode() -> void:
	_heading("Play mode", "The machine and its rules are the same in every mode. Only the experience around them changes.")
	_card("Current session", [
		["Mode", OSState.mode_label()],
		["What it is", OSState.mode_tagline()],
		["Signed in as", OSState.session_user() + (" · Administrator" if OSState.is_admin_account(OSState.session_user()) else " · Standard user")],
		["Save file", OSState.save_file_for(OSState.game_mode)],
	])
	var panel := _panel("Choose a mode")
	_key_value(panel, "Normal", "The engagement, with no explanations unless you ask the machine.")
	panel.add_child(_mode_switch_row("normal"))
	_key_value(panel, "Learning", "Guided lessons, hints and after-action reports on the same rules.")
	panel.add_child(_mode_switch_row("learning"))
	_key_value(panel, "Sandbox", "Full administrative freedom, snapshots and its own save.")
	panel.add_child(_mode_switch_row("sandbox"))
	panel.add_child(Ui.gap(2))
	panel.add_child(Ui.dim(OSState.mode_description(), 10))
	panel.add_child(Ui.gap(4))
	panel.add_child(Ui.dim("Each mode keeps a separate save file, so a sandbox experiment cannot overwrite your progress.", 9))
	if OSState.is_learning():
		var guide := _panel("Learning Guide")
		_key_value(guide, "Lessons complete", "%d of %d" % [int(OSState.learning_overall()["lessons_done"]), int(OSState.learning_overall()["lessons"])])
		var open := CyberUi.action_button("Open the Learning Guide", Color("#5cd79a"))
		open.pressed.connect(_open_learning_guide)
		guide.add_child(open)
	if OSState.is_sandbox():
		_page_mode_sandbox()

func _mode_switch_row(mode: String) -> Control:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	var current := OSState.game_mode == mode
	var state := Ui.label("Current mode" if current else OSState.mode_tagline(mode), 10, Ui.OK if current else Ui.TEXT_FAINT)
	state.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(state)
	var button := CyberUi.row_button(30)
	button.text = "Switch"
	button.disabled = current
	button.pressed.connect(_request_mode_switch.bind(mode))
	row.add_child(button)
	return row

func _request_mode_switch(mode: String) -> void:
	var dialog := ConfirmDialog.ask(self, "Switch to " + OSState.mode_label(mode) + " mode", "Your current session is saved first, then the machine reloads in " + OSState.mode_label(mode) + " mode. " + OSState.mode_description(mode), "Switch mode", false)
	if dialog != null:
		dialog.answered.connect(_on_mode_switch_answered.bind(mode))

func _on_mode_switch_answered(ok: bool, mode: String) -> void:
	if not ok:
		return
	OSState.enter_game_mode(mode)
	get_tree().call_deferred("change_scene_to_file", "res://src/main.tscn")

func _page_mode_sandbox() -> void:
	var panel := _panel("Sandbox snapshots")
	panel.add_child(Ui.dim("Snapshots capture the whole simulated environment: files, accounts, services, network and processes. Restoring one replaces the machine you are using.", 10))
	var create := CyberUi.action_button("Create snapshot", Color("#5cd79a"))
	create.pressed.connect(_ask_snapshot_name)
	panel.add_child(create)
	var import_button := Ui.flat_button("Import snapshot from a file", 11)
	import_button.pressed.connect(_ask_import_snapshot)
	panel.add_child(import_button)
	var snapshots := OSState.sandbox_snapshots()
	if snapshots.is_empty():
		panel.add_child(Ui.dim("No snapshots yet.", 10))
	for raw in snapshots:
		panel.add_child(_snapshot_row(raw))
	panel.add_child(Ui.gap(4))
	var reset := Ui.flat_button("Reset environment", 11)
	reset.pressed.connect(_ask_reset_sandbox)
	panel.add_child(reset)

func _ask_import_snapshot() -> void:
	var dialog := FileDialog.new()
	dialog.file_mode = FileDialog.FILE_MODE_OPEN_FILE
	dialog.access = FileDialog.ACCESS_USERDATA
	dialog.use_native_dialog = false
	dialog.title = "Import a snapshot file"
	dialog.add_filter("*.save", "VANTA snapshot")
	dialog.current_dir = OSState.SNAPSHOT_EXPORT_DIR
	dialog.file_selected.connect(_import_snapshot)
	dialog.canceled.connect(dialog.queue_free)
	add_child(dialog)
	dialog.popup_centered(Vector2i(760, 540))

func _import_snapshot(path: String) -> void:
	if OSState.import_sandbox_snapshot(path) == "":
		OSState.notify("That file is not a snapshot this build can read.")
		return
	OSState.notify("Snapshot imported into this sandbox.")
	_show("mode")

func _export_snapshot(id: String) -> void:
	var path := OSState.export_sandbox_snapshot(id)
	if path == "":
		OSState.notify("The snapshot could not be exported.")
		return
	OSState.notify("Snapshot written to " + path)

func _snapshot_row(raw: Dictionary) -> Control:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	var text := VBoxContainer.new()
	text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	text.add_theme_constant_override("separation", 0)
	row.add_child(text)
	text.add_child(Ui.label(String(raw.get("label", "Snapshot")), 11, Ui.TEXT))
	text.add_child(Ui.label(String(raw.get("created", "")) + " · " + _bytes_text(int(raw.get("size", 0))), 9, Ui.TEXT_FAINT))
	var restore := CyberUi.row_button(28)
	restore.text = "Restore"
	restore.pressed.connect(_ask_restore_snapshot.bind(String(raw.get("id", ""))))
	row.add_child(restore)
	var export_button := CyberUi.row_button(28)
	export_button.text = "Export"
	export_button.tooltip_text = "Write this snapshot to user://exports so it can be shared"
	export_button.pressed.connect(_export_snapshot.bind(String(raw.get("id", ""))))
	row.add_child(export_button)
	var remove := CyberUi.row_button(28)
	remove.text = "Delete"
	remove.pressed.connect(_delete_snapshot.bind(String(raw.get("id", ""))))
	row.add_child(remove)
	return row

func _ask_snapshot_name() -> void:
	var dialog := TextPromptDialog.ask(self, "Create snapshot", "Name this snapshot", "Before changes", "Create")
	if dialog != null:
		dialog.answered.connect(_create_snapshot)

func _create_snapshot(label: String) -> void:
	if OSState.create_sandbox_snapshot(label) == "":
		OSState.notify("The snapshot could not be written.")
		return
	_show("mode")

func _ask_restore_snapshot(id: String) -> void:
	var dialog := ConfirmDialog.ask(self, "Restore snapshot", "The current environment is replaced by the snapshot. Unsaved changes in this sandbox are lost.", "Restore", true)
	if dialog != null:
		dialog.answered.connect(_restore_snapshot.bind(id))

func _restore_snapshot(ok: bool, id: String) -> void:
	if ok:
		OSState.restore_sandbox_snapshot(id)

func _delete_snapshot(id: String) -> void:
	OSState.delete_sandbox_snapshot(id)
	_show("mode")

func _ask_reset_sandbox() -> void:
	var dialog := ConfirmDialog.ask(self, "Reset environment", "This discards the sandbox and builds a clean machine. Snapshots are kept.", "Reset", true)
	if dialog != null:
		dialog.answered.connect(_on_reset_sandbox_answered)

func _on_reset_sandbox_answered(ok: bool) -> void:
	if ok:
		OSState.reset_sandbox()

func _open_learning_guide() -> void:
	var layer = get_tree().get_first_node_in_group("window_layer")
	if layer != null and layer.has_method("open"):
		layer.call("open", "learning")

func _page_display() -> void:
	var win := get_window()
	var size := win.size if win != null else Vector2i(get_viewport().get_visible_rect().size)
	_heading("Display", "Resolution, scaling and brightness for this simulated display.")
	_card("Display", [
		["Resolution", "%d × %d" % [int(size.x), int(size.y)]],
		["Scale", OSState.display_scale],
		["Orientation", "Landscape"],
		["HDR", "Not supported on this simulated panel"],
	])
	var s := _panel("Scale")
	_choice_row(s, "Text and UI scale", OSState.SCALES, OSState.display_scale, _on_scale)
	var v := _panel("Brightness & colour")
	_slider_row(v, "Brightness", OSState.brightness, OSState.MIN_BRIGHTNESS)
	_toggle_row(v, "Night light", "Warm tint for low-light work", OSState.night_light, _on_night_light)

func _on_scale(text: String) -> void:
	OSState.set_display_scale(text)
	_show.call_deferred("display")

func _on_night_light(on: bool) -> void:
	OSState.set_night_light(on)

func _page_sound() -> void:
	_heading(Loc.t("settings.sound", "Sound"), "Audio devices and notification settings.")
	var v := _panel("Output")
	_key_value(v, "Device", "Speakers (Realtek(R) Audio)")
	_key_value(v, "Format", "24 bit, 48000 Hz (Studio Quality)")
	_volume_slider = _slider_row(v, "Master volume", OSState.volume)
	_mute_check = _toggle_row(v, "Mute", "Applies to all simulated output", OSState.volume == 0, _on_mute)
	_toggle_row(v, "Interface sounds", "Short tones for toasts, alerts and shift events", OSState.sound_enabled, _on_sound_enabled)
	var test := Ui.flat_button(Loc.t("settings.play_test", "Play a test sound"), 11)
	test.pressed.connect(_on_test_sound)
	_content.add_child(test)
	var n := _panel("Notifications")
	_toggle_row(n, "Show desktop notifications", "System toasts and app alerts", OSState.notifications, _on_notifications)

func _on_sound_enabled(on: bool) -> void:
	OSState.set_sound_enabled(on)

func _on_test_sound() -> void:
	Audio.play("success")

func _page_accessibility() -> void:
	_heading(Loc.t("settings.accessibility", "Accessibility"), "Motion, contrast and text size. These settings are stored in the current save.")
	var motion := _panel("Motion")
	_toggle_row(motion, "Reduce motion", "Windows, menus and flyouts appear without the fade and scale animation", OSState.reduce_motion, _on_reduce_motion)
	var contrast := _panel("Contrast")
	_toggle_row(contrast, "High contrast", "Stronger text and borders on shell surfaces", OSState.high_contrast, _on_high_contrast)
	var scale := _panel("Text size")
	_choice_row(scale, "Text and UI scale", OSState.SCALES, OSState.display_scale, _on_scale)
	_content.add_child(Ui.label("Keyboard: Tab moves focus, Enter activates, Escape closes the top surface. Focus rings only appear when the keyboard is in use.", 10, Ui.TEXT_FAINT))

func _on_reduce_motion(on: bool) -> void:
	OSState.set_reduce_motion(on)

func _on_high_contrast(on: bool) -> void:
	OSState.set_high_contrast(on)
	OSState.notify("High contrast applies to new windows and panels.")

func _on_mute(on: bool) -> void:
	if on:
		if OSState.volume > 0:
			_volume_before_mute = OSState.volume
		OSState.set_volume(0)
	else:
		OSState.set_volume(maxi(_volume_before_mute, 1))
	if _mute_check != null and is_instance_valid(_mute_check):
		_mute_check.set_pressed_no_signal(OSState.volume == 0)
	if _volume_slider != null and is_instance_valid(_volume_slider):
		_volume_slider.value = OSState.volume

func _on_notifications(on: bool) -> void:
	OSState.set_notifications(on)

func _page_network() -> void:
	_heading("Network & internet", "Values are simulated for the assessment environment.")
	var v := _panel("Connections")
	_toggle_row(v, "Ethernet", "Intel I219-V · " + ("connected" if OSState.network_connected else "cable unplugged"), OSState.network_connected, _on_network)
	_toggle_row(v, "VANTA Corporate VPN", "Tunnel to the assessment network", OSState.vpn_connected, _on_vpn)
	_card("Ethernet", [
		["Status", "Connected" if OSState.network_connected else "Disconnected"],
		["Adapter", "Intel I219-V"],
		["IPv4 address", OSState.local_ip],
		["Subnet mask", OSState.subnet_mask],
		["Default gateway", OSState.gateway],
		["DNS servers", OSState.dns_servers],
		["DNS suffix", OSState.domain],
	])
	_card("Firewall", [
		["Domain profile", "Enabled"],
		["Inbound rules", "112"],
		["Outbound rules", "96"],
	])

# Desktop: what the icons look like, and whether they are shown at all.
func _page_desktop() -> void:
	_heading("Desktop", "Shortcuts, icon size and how the desktop is arranged.")
	var v := _panel("Desktop icons")
	_toggle_row(v, "Show desktop icons", "Turn off for a completely clean desktop", OSState.desktop_icons_visible, _on_icons_visible)
	_choice_row(v, "Icon size", OSState.ICON_SIZES, OSState.desktop_icon_size, _on_icon_size)
	var align := Ui.flat_button("Align icons to grid", 11)
	align.custom_minimum_size = Vector2(0, 28)
	align.pressed.connect(_on_align)
	v.add_child(align)
	var w := _panel("Shortcuts")
	for raw in OSState.desktop_shortcuts():
		var item: Dictionary = raw
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 10)
		w.add_child(row)
		row.add_child(UiIcon.new(String(item["icon"]), 15, Color(String(item["tint"]))))
		var l := Ui.label(String(item["name"]), 11, Ui.TEXT)
		l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		l.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		row.add_child(l)
		row.add_child(Ui.pill("Shortcut", Ui.TEXT_FAINT))

func _on_icons_visible(on: bool) -> void:
	OSState.set_icons_visible(on)

func _on_icon_size(size: String) -> void:
	OSState.set_icon_size(size)
	_show.call_deferred("desktop")

func _on_align() -> void:
	var index := 0
	for raw in OSState.desktop_shortcuts():
		OSState.icon_positions[String((raw as Dictionary)["name"])] = Vector2i(0, index)
		index += 1
	OSState.save_if_changed()
	OSState.settings_changed.emit()
	OSState.notify("Desktop icons aligned.")

# Default apps: which application opens which kind of file.
func _page_defaults() -> void:
	_heading("Default apps", "The application VANTA uses when you open a file.")
	var v := _panel("File types")
	var seen: Dictionary = {}
	for ext in FileTypes.DEFAULTS.keys():
		var key := String(ext)
		if seen.has(key):
			continue
		seen[key] = true
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 10)
		v.add_child(row)
		var icon: Array = FileTypes.icon("file." + key)
		row.add_child(UiIcon.new(String(icon[0]), 14, Color(String(icon[1]))))
		var l := Ui.label("." + key, 11, Ui.TEXT)
		l.custom_minimum_size = Vector2(80, 0)
		row.add_child(l)
		var type_label := Ui.label(FileTypes.type_name(key), 10, Ui.TEXT_FAINT)
		type_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(type_label)
		var current := OSState.file_default(key)
		var pick := OptionButton.new()
		pick.focus_mode = Control.FOCUS_NONE
		pick.custom_minimum_size = Vector2(170, 26)
		pick.add_theme_font_size_override("font_size", 10)
		pick.add_theme_stylebox_override("normal", Ui.box(Color(1, 1, 1, 0.07), 6, Color(1, 1, 1, 0.1)))
		pick.add_theme_stylebox_override("hover", Ui.box(Color(1, 1, 1, 0.1), 6, Color(1, 1, 1, 0.14)))
		pick.add_theme_stylebox_override("pressed", Ui.box(Color(1, 1, 1, 0.12), 6, Ui.ACCENT))
		pick.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
		var options: Array = FileTypes.handlers(key)
		var selected := 0
		for i in range(options.size()):
			var app_id := String(options[i])
			var app: Dictionary = OSState._app_by_id(app_id)
			var label := "Text Viewer" if app_id == "viewer" else String(app.get("name", app_id))
			pick.add_item(label)
			if app_id == current:
				selected = i
		pick.selected = selected
		pick.item_selected.connect(_on_default_picked.bind(key, options))
		row.add_child(pick)

func _on_default_picked(index: int, ext: String, options: Array) -> void:
	if index < 0 or index >= options.size():
		return
	OSState.set_file_default(ext, String(options[index]))

# VANTA Update: the OS reports its own identity and update state.
func _page_update() -> void:
	_heading("VANTA Update", OSState.os_name + " · " + OSState.os_build)
	_card("Update status", [
		["Device", OSState.machine_name],
		["Edition", "VANTA OS Enterprise"],
		["Version", OSState.os_name],
		["Build", OSState.os_build],
		["Channel", "Semi-annual · general availability"],
		["Last checked", "Today, " + OSState.sim_clock_text()],
		["Status", "Up to date"],
	])
	var v := _panel("Quality updates")
	var counts := OSState.vuln_counts()
	_key_value(v, "Endpoint protection definitions", OSState.edr_state)
	_key_value(v, "Policy source", OSState.domain + "\\VANTA\\Endpoint")
	_key_value(v, "Managed by", OSState.company)
	var check := Ui.flat_button("Check for updates", 11)
	check.custom_minimum_size = Vector2(0, 28)
	check.pressed.connect(_on_check_updates)
	v.add_child(check)
	if counts.is_empty():
		v.add_child(Ui.label("No pending updates for this workstation.", 10, Ui.TEXT_FAINT))

func _on_check_updates() -> void:
	OSState.set_edr("Updating")
	OSState.notify("VANTA Update is checking for definitions.")
	var timer := get_tree().create_timer(3.0)
	timer.timeout.connect(_finish_update)

func _finish_update() -> void:
	if not is_instance_valid(self) or not is_inside_tree():
		return
	OSState.set_edr("Protected")
	OSState.push_notification("VANTA Update", "Update downloaded and ready to install. No restart is required.", "System")
	if _page == "update":
		_show("update")

func _page_accounts() -> void:
	_heading("Accounts", "This account exists only inside the simulation.")
	_card("Profile", [
		["Display name", OSState.user_name],
		["User name", OSState.username],
		["Job title", OSState.user_role],
		["Email", OSState.email],
		["Company", OSState.company],
		["Access tier", "Analyst — standard"],
	])

func _on_network(on: bool) -> void:
	OSState.set_network(on)
	_show.call_deferred("network")

func _on_vpn(on: bool) -> void:
	OSState.set_vpn(on)
	_show.call_deferred("network")

func _page_privacy() -> void:
	_heading("Privacy & security", "Protection status for this simulated workstation.")
	_card("Security", [
		["VANTA Endpoint Protection", OSState.edr_state],
		["Virus & threat protection", "VANTA Endpoint Sensor — up to date"],
		["Firewall", "Domain, private and public profiles on"],
		["Last scan", "Today, 08:12 (quick scan)"],
		["Reputation-based protection", "On"],
	])
	var v := _panel("App permissions")
	_toggle_row(v, "Location", "Off by default for this workstation", false, _on_noop)
	_toggle_row(v, "Camera", "Used by meeting software", true, _on_noop)
	_toggle_row(v, "Diagnostic data", "Send required diagnostic data only", true, _on_noop)

func _on_noop(_on: bool) -> void:
	OSState.notify("This simulated setting is read-only for now.")
	_show.call_deferred(_page)

func _page_storage() -> void:
	var used := OSState.disk_usage_bytes()
	_heading("Storage", "Disk layout and the space used by the simulated file system.")
	_card("Storage", [
		["Local Disk (C:)", "412 GB used of 1.0 TB"],
		["Assessment files", _bytes_text(used) + " in " + str(OSState.file_count()) + " files"],
		["Downloads", _bytes_text(OSState.disk_usage_bytes("/Downloads"))],
		["Documents", _bytes_text(OSState.disk_usage_bytes("/Documents"))],
		["Desktop", _bytes_text(OSState.disk_usage_bytes("/Desktop"))],
	])
	var v := _panel("Storage sense")
	_key_value(v, "Temporary files", "12.4 GB")
	_key_value(v, "Recycle Bin", _bytes_text(OSState.disk_usage_bytes("/Recycle Bin")))
	_toggle_row(v, "Remove temporary files automatically", "Runs when disk space is low", true, _on_noop)

func _page_datetime() -> void:
	_heading("Date & time", "One clock for the whole workstation, advanced by the shift.")
	_card("Date & time", [
		["Date", OSState.sim_date_text()],
		["Time", OSState.sim_seconds_text()],
		["Time zone", "VANTA local (UTC-05:00)"],
		["Clock source", "Shift clock · Day %d" % OSState.shift_day],
	])
	var v := _panel("Time synchronisation")
	_key_value(v, "Server", "time.vanta.local")
	_key_value(v, "Last sync", OSState.sim_long_stamp())
	_key_value(v, "Next sync", "When the shift clock advances")

func _page_environment() -> void:
	_heading("Environment", "Variables available to the terminal and installed applications.")
	var v := _panel("User and system variables")
	var keys: Array = OSState.env_vars.keys()
	keys.sort()
	for k in keys:
		_key_value(v, String(k), String(OSState.env_vars[k]))
	_content.add_child(Ui.dim("The terminal reads these values with 'env', and 'set NAME=value' adds new ones.", 10))

func _page_apps() -> void:
	_heading("Installed apps", "Applications available inside this simulated operating system.")
	var v := _panel("Installed")
	for app in OSState.apps:
		_app_row(v, String(app["name"]), String(app["icon"]), app["tint"], "Installed", Ui.OK)
	var a := _panel("Available in the store")
	for app in OSState.placeholder_apps:
		_app_row(a, String(app["name"]), String(app["icon"]), app["tint"], "Not installed", Ui.TEXT_FAINT)

func _app_row(parent: VBoxContainer, name: String, kind: String, tint: Color, status: String, color: Color) -> void:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	parent.add_child(row)
	row.add_child(UiIcon.new(kind, 16, tint))
	var l := Ui.label(name, 11, Ui.TEXT)
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	l.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(l)
	row.add_child(Ui.pill(status, color))

func _bytes_text(bytes: int) -> String:
	if bytes < 1024:
		return "%d B" % bytes
	if bytes < 1024 * 1024:
		return "%.1f KB" % (float(bytes) / 1024.0)
	return "%.1f MB" % (float(bytes) / (1024.0 * 1024.0))
