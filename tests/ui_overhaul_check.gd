extends Node

var fails := 0

func _check(ok: bool, label: String) -> void:
	print(("PASS " if ok else "FAIL ") + label)
	if not ok:
		fails += 1

func _on_prompt_answered(ok: bool, answer: Array) -> void:
	answer[0] = ok

# A real click through the viewport, so a control that looks present but never
# receives the mouse fails the check.
func _click_now(main, spot: Vector2) -> void:
	var window_spot: Vector2 = main.get_viewport().get_final_transform() * spot
	var motion := InputEventMouseMotion.new()
	motion.position = window_spot
	motion.global_position = window_spot
	main.get_viewport().push_input(motion)
	await get_tree().process_frame
	for pressed in [true, false]:
		var event := InputEventMouseButton.new()
		event.button_index = MOUSE_BUTTON_LEFT
		event.button_mask = MOUSE_BUTTON_MASK_LEFT
		event.pressed = pressed
		event.position = window_spot
		event.global_position = window_spot
		main.get_viewport().push_input(event)
		await get_tree().process_frame
	await get_tree().process_frame

func _app_by_name(title: String) -> Dictionary:
	for app in OSState.apps:
		if String(app["name"]) == title:
			return app
	return {}

func _find_grid(node: Node):
	if node is GridContainer:
		return node
	for c in node.get_children():
		var hit = _find_grid(c)
		if hit != null:
			return hit
	return null

func _ready() -> void:
	# Start from a clean session: the credential and permission checks need the
	# seeded accounts, not whatever a previous run left behind.
	OSState.discard_save()
	OSState.session_ready = false
	var main = load("res://src/main.tscn").instantiate()
	add_child(main)
	await get_tree().process_frame
	await get_tree().process_frame
	# Earlier runs persist their windows to the session, so start from a clean desktop.
	for stale in main.windows.get_windows():
		main.windows.close(stale)
	await get_tree().process_frame
	OSState.window_session = []
	_check(main.start_menu.z_index > 90, "start menu above window band")
	_check(main.quick_panel.z_index > 90, "quick panel above window band")
	_check(main.task_view.z_index > 90, "task view above window band")
	_check(main.notification_center.z_index > 90, "notifications above window band")
	_check(main.toasts.z_index >= main.task_view.z_index, "toasts in top shell layer")
	var w1 = main.windows.open("explorer")
	var w2 = main.windows.open("soc")
	_check(w1 != null and w2 != null, "windows open")
	_check(main.windows.get_active() == w2, "new window is active")
	_check(w2.z_index < main.start_menu.z_index, "window below start menu")
	for i in range(160):
		main.windows.bring_to_front(w1 if i % 2 == 0 else w2)
	var top := 0
	for w in main.windows.get_windows():
		top = maxi(top, int(w.z_index))
	_check(top < main.start_menu.z_index, "window z stays below shell band after 160 raises")
	main.windows.add_desktop()
	main.windows.add_desktop()
	_check(main.windows.desktop_count() == 3, "three desktops")
	main.task_view.show_view()
	await get_tree().process_frame
	var switch_card: Button = null
	for node in main.task_view.find_children("*", "Button", true, false):
		if (node as Button).tooltip_text == "Switch to Desktop 2":
			switch_card = node as Button
	_check(switch_card != null, "task view cards, not a tiny link, switch desktop")
	if switch_card != null:
		switch_card.pressed.emit()
		await get_tree().process_frame
		_check(main.windows.current_desktop == 1, "clicking a desktop card switches desktop")
	main.task_view.close_view()
	for i in range(3):
		await get_tree().process_frame
	main.windows.switch_desktop(0)
	var moved = main.windows.get_windows()[0]
	main.windows.move_window_to_desktop(moved, 1)
	main.windows.switch_desktop(1)
	_check(main.windows.remove_desktop(1), "desktop removal accepted")
	_check(main.windows.desktop_count() == 2, "desktop count dropped")
	var live: int = main.windows.get_windows().size()
	if live != 2:
		print("windows after desktop removal: " + str(live))
	_check(live == 2, "windows survived desktop removal")
	_check(int(moved.desktop) < main.windows.desktop_count(), "moved window landed on a live desktop")
	_check(main.windows.current_desktop == 0, "active desktop clamped")
	main.windows.switch_desktop(0)
	_check(main.windows.remove_desktop(0) and main.windows.desktop_count() == 1, "can close down to one desktop")
	_check(not main.windows.remove_desktop(0), "last desktop cannot be closed")
	_check(load("res://src/apps/mail.gd") != null, "mail script parses")
	var mail = load("res://src/apps/mail.gd").new()
	add_child(mail)
	await get_tree().process_frame
	_check(mail.get_child_count() > 0, "mail app builds its layout")
	mail._open_compose("priya.nair@vanta.security", "Re: scope")
	await get_tree().process_frame
	_check(mail._compose_open, "mail compose opens")
	mail._compose_body_edit.text = "Scope confirmed; report follows."
	mail._send_compose()
	await get_tree().process_frame
	_check(not mail._compose_open, "mail compose closes after send")
	_check(OSState.mail[0]["from"] == OSState.user_name + " (you)", "sent mail lands in the mailbox")
	w2.snap_to("max")
	var frame_box = w2._frame.get_theme_stylebox("panel") as StyleBoxFlat
	_check(w2.maximized and frame_box != null and frame_box.corner_radius_top_right == 0, "maximized window has square corners")
	w2.unsnap()
	main.windows.open_system_menu(w2, Vector2(420.0, 300.0))
	for i in range(2):
		await get_tree().process_frame
	var system_menu: ShellMenu = main.windows.get_meta("shell_menu") if main.windows.has_meta("shell_menu") else null
	_check(system_menu != null and system_menu.visible, "right click on a title bar opens the system menu")
	if system_menu != null:
		_check(system_menu.labels() == ["Maximize", "Move", "Size", "Minimize", "Close"], "system menu offers restore, move, size, minimize and close")
		system_menu.close()
	await get_tree().process_frame
	main.windows.snap_hover(w2, w2._max_cap, true)
	await get_tree().create_timer(0.5).timeout
	var snap: SnapFlyout = main.windows._snap_flyout
	_check(snap != null and snap.visible, "hovering maximize shows the snap layouts")
	if snap != null:
		# Clicking a tile is the whole point of the prompt: it must snap the window.
		var tile: Control = null
		for node in snap.find_children("*", "Control", true, false):
			if node.get("zone") != null and String(node.get("zone")) == "left":
				tile = node as Control
				break
		_check(tile != null, "the snap prompt builds its layout tiles")
		if tile != null:
			var click := InputEventMouseButton.new()
			click.button_index = MOUSE_BUTTON_LEFT
			click.pressed = true
			tile.gui_input.emit(click)
			await get_tree().process_frame
			_check(w2.snap == "left" and is_equal_approx(w2.size.x, main.windows.available_rect().size.x * 0.5), "clicking a snap tile snaps the window")
			w2.unsnap()
	main.windows.snap_hover(w2, w2._max_cap, false)
	await get_tree().create_timer(0.45).timeout
	_check(snap == null or not snap.visible, "leaving the maximize button hides the snap layouts")
	var before_resize: Vector2 = w2.size
	w2.size = Vector2(820.0, 560.0)
	var base_pos: Vector2 = w2.position
	w2.resize_from(base_pos, w2.size, Vector2(-50.0, -40.0), "tl")
	_check(is_equal_approx(w2.size.x, 870.0) and is_equal_approx(w2.size.y, 600.0), "window resizes from a corner")
	_check(is_equal_approx(w2.position.x, base_pos.x - 50.0) and is_equal_approx(w2.position.y, base_pos.y - 40.0), "corner resize moves the opposite edge, not the anchor")
	w2.resize_from(w2.position, w2.size, Vector2(20.0, 20.0), "l")
	_check(is_equal_approx(w2.size.x, 850.0) and is_equal_approx(w2.position.x, base_pos.x - 30.0), "left edge resize follows the pointer")
	w2.size = before_resize
	frame_box = w2._frame.get_theme_stylebox("panel") as StyleBoxFlat
	_check(not w2.maximized and frame_box != null and frame_box.corner_radius_top_right == 10, "restored window rounds its corners")
	var calc = load("res://src/apps/calculator.gd").new()
	add_child(calc)
	await get_tree().process_frame
	var grid = _find_grid(calc)
	_check(grid != null and grid.columns == 4, "calculator keypad grid found")
	if grid != null:
		_check(grid.get_child_count() == 24, "calculator keypad has 24 keys")
		var key = grid.get_child(0)
		_check((key.size_flags_horizontal & Control.SIZE_EXPAND_FILL) != 0, "keys expand to fill their cell")
	_check(calc.evaluate("(2+3)*4") == [true, "20"], "calculator brackets")
	_check(calc.evaluate("sqrt(9)") == [true, "3"], "calculator square root")
	_check(calc.evaluate("2^10") == [true, "1024"], "calculator power")
	_check(calc.find_children("*", "CenteredWidth", true, false).size() > 0, "calculator keypad is width-capped")
	var cw = main.windows.open("calc")
	_check(cw != null and cw.size.x <= 420, "calculator opens as a compact window")
	var header_probe = CyberUi.header("Probe", "sub", "shield", Color.WHITE)
	add_child(header_probe)
	var saw_badge := false
	for n in header_probe.find_children("*", "Label", true, false):
		if (n as Label).text == "Simulated":
			saw_badge = true
	header_probe.queue_free()
	_check(not saw_badge, "no simulated badge in app headers")
	var career_app = load("res://src/apps/career.gd").new()
	add_child(career_app)
	await get_tree().process_frame
	_check(career_app.find_children("*", "CenteredWidth", true, false).size() > 0, "career page is width-capped")
	career_app.queue_free()
	var start_box = main.start_menu.get_theme_stylebox("panel") as StyleBoxFlat
	_check(start_box != null and start_box.shadow_size >= 40 and start_box.shadow_color.a > 0.5, "start menu casts a deep shadow")
	var sided = w2.find_children("*", "AttackMap", true, false)
	_check(sided.size() == 1 and sided[0]._links.size() > 0, "attack map draws threat arcs")
	_check(main.taskbar_center.alignment == BoxContainer.ALIGNMENT_CENTER and main.start_button.get_parent() == main.taskbar_center, "taskbar keeps its app group centered")
	var labelled := false
	var focus_bar := false
	var background_bar := false
	# The focused app keeps its light overlay and blue bar. An open but unfocused
	# window keeps a bar of the same width, white, with no overlay behind it.
	for node in main.running_box.get_children():
		if not (node is Button):
			continue
		var b := node as Button
		if b.text != "":
			labelled = true
		var lit := b.get_theme_stylebox("normal") is StyleBoxFlat
		for mark in b.find_children("TaskbarIndicator", "Panel", true, false):
			var bar := mark as Control
			var width := bar.offset_right - bar.offset_left
			if width < 12.0:
				continue
			if lit:
				focus_bar = true
			else:
				background_bar = true
	_check(not labelled, "taskbar icons carry no app text")
	_check(focus_bar and background_bar, "the taskbar lights only the focused app and keeps a white bar on background windows")
	_check(main.display_dim.z_index > 90, "brightness dims app windows as well as the desktop")
	var explorer_app = load("res://src/apps/file_explorer.gd").new()
	add_child(explorer_app)
	await get_tree().process_frame
	var hover_hits := 0
	for node in explorer_app.find_children("*", "Button", true, false):
		if not (node is Button):
			continue
		var sb := (node as Button).get_theme_stylebox("hover")
		if sb is StyleBoxFlat and (sb as StyleBoxFlat).bg_color.a >= 0.1:
			hover_hits += 1
	_check(hover_hits >= 4, "file explorer highlights rows on hover")
	explorer_app.queue_free()
	var map_hits = w2.find_children("*", "AttackMap", true, false)
	if map_hits.size() == 1:
		var am := map_hits[0] as AttackMap
		var inside := true
		for link in am._links:
			var a: Vector2 = am._nodes[link[0]]["p"] * am.size
			var b: Vector2 = am._nodes[link[1]]["p"] * am.size
			for p in am._arc(a, b):
				if p.x < -0.5 or p.y < -0.5 or p.x > am.size.x + 0.5 or p.y > am.size.y + 0.5:
					inside = false
		_check(inside, "attack map arcs stay inside the panel")
	var soc_app = load("res://src/apps/soc_sentinel.gd").new()
	add_child(soc_app)
	await get_tree().process_frame
	# The map is the topology: segments, hosts and links from the state, and a
	# click that opens the host's card with its actions.
	var soc_maps: Array = soc_app.find_children("*", "AttackMap", true, false)
	_check(soc_maps.size() == 1, "the SOC overview draws the topology map")
	if soc_maps.size() == 1:
		var topo_map := soc_maps[0] as AttackMap
		var canvas := Vector2(640, 190)
		topo_map.size = canvas
		_check(topo_map._nodes.size() >= 3 and topo_map._links.size() > 0, "the map places hosts and links them")
		var click_ip := ""
		var click_at := Vector2.ZERO
		for node in topo_map._nodes:
			if String(node["kind"]) == "host":
				click_ip = String(node["ip"])
				click_at = (node["p"] as Vector2) * canvas
				break
		_check(click_ip != "", "a host sits on the map")
		var click := InputEventMouseButton.new()
		click.button_index = MOUSE_BUTTON_LEFT
		click.pressed = true
		click.position = click_at
		topo_map._gui_input(click)
		_check(topo_map._selected == click_ip, "a click selects the host under the pointer")
		await get_tree().process_frame
		var saw_action := false
		for node in soc_app.find_children("*", "Button", true, false):
			if (node as Button).text.begins_with("Scan range"):
				saw_action = true
		_check(saw_action, "the picked host's card offers its actions")
	# The detection rules page edits state, and a toggle here changes what the
	# next event can raise.
	soc_app.show_view("rules")
	await get_tree().process_frame
	_check(soc_app._body.get_child_count() > 1, "the rules view lists its rules")
	_check(OSState.detection_rule_rows().size() >= 3, "the rule list comes from state")
	var rule_id := String(OSState.detection_rule_rows()[0]["id"])
	soc_app._run_rule("toggle", rule_id)
	_check(not bool(OSState.detection_rule(rule_id)["enabled"]), "the rules view disables a rule")
	soc_app._run_rule("toggle", rule_id)
	_check(bool(OSState.detection_rule(rule_id)["enabled"]), "the rules view enables it again")
	soc_app.queue_free()
	# The queue is live: triage and containment change the simulation.
	var first_alert: Dictionary = OSState.alert_rows("New", "")[0]
	var alert_id := String(first_alert["id"])
	_check(OSState.triage_alert(alert_id, "Investigating", "analyst"), "an alert can be triaged")
	_check(String(OSState.alert_by_id(alert_id)["status"]) == "Investigating", "triage changes the queue")
	var blocked_ip := String(first_alert["source"])
	OSState.contain("ip", blocked_ip)
	_check(OSState.is_ip_blocked(blocked_ip), "containment blocks the source")
	_check(String(OSState.alert_by_id(alert_id)["status"]) == "Blocked", "containing an alert blocks it in the queue")
	OSState.contain("host", "acme-app-01")
	_check(OSState.is_host_isolated("acme-app-01"), "a host can be isolated")
	_check(OSState.containment_log.size() == 2, "containment actions are recorded")
	# The backup page and the cloud console are state views, so a headless build
	# proves they read OSState instead of a second machine.
	var cm_backup = load("res://src/apps/computer_management.gd").new()
	add_child(cm_backup)
	await get_tree().process_frame
	cm_backup.show_page("backup")
	await get_tree().process_frame
	_check(cm_backup._body.get_child_count() > 1, "the backup page lists its jobs and versions")
	cm_backup.queue_free()
	await get_tree().process_frame
	var cloud_app = load("res://src/apps/cloud.gd").new()
	add_child(cloud_app)
	await get_tree().process_frame
	cloud_app.show_view("storage")
	await get_tree().process_frame
	_check(cloud_app._body.get_child_count() >= 1, "the cloud console builds its storage view")
	cloud_app.queue_free()
	await get_tree().process_frame
	# The Forensics view is a reading of the session and offers nothing to press.
	var case_forensics = load("res://src/apps/casefile.gd").new()
	add_child(case_forensics)
	await get_tree().process_frame
	case_forensics._tab = "forensics"
	case_forensics._refresh()
	await get_tree().process_frame
	_check(case_forensics._body.get_child_count() >= 5, "the case file builds the forensics view")
	var forensics_buttons: Array = case_forensics._body.find_children("*", "Button", true, false)
	_check(forensics_buttons.is_empty(), "the forensics view is read-only")
	case_forensics.queue_free()
	await get_tree().process_frame
	# A scanner lead is not a finding until the probe proves it.
	_check(not OSState.vuln_validated("VANTA-001"), "a finding starts unvalidated")
	var lead_probe := OSState.validate_vuln("VANTA-001")
	_check(not bool(lead_probe["ok"]), "an isolated host cannot be validated")
	var refused := OSState.confirm_vuln("VANTA-001")
	_check(not bool(refused["ok"]), "an unvalidated finding cannot be confirmed")
	OSState.isolated_hosts = []
	var good_probe := OSState.validate_vuln("VANTA-001")
	_check(bool(good_probe["ok"]), "an online host answers the probe")
	var confirmed := OSState.confirm_vuln("VANTA-001")
	_check(bool(confirmed["ok"]) and OSState.reviewed_vulns.has("VANTA-001"), "a validated finding is confirmed for the report")
	# Firewall and scheduled tasks are state, not pictures.
	OSState.toggle_firewall_rule("rdp-in", true)
	var rdp_on := false
	for raw in OSState.firewall_rows():
		if String((raw as Dictionary)["id"]) == "rdp-in":
			rdp_on = bool((raw as Dictionary)["enabled"])
	_check(rdp_on, "a firewall rule can be enabled")
	OSState.toggle_scheduled_task("telemetry", false)
	var telemetry_on := true
	for raw in OSState.scheduled_task_rows():
		if String((raw as Dictionary)["id"]) == "telemetry":
			telemetry_on = bool((raw as Dictionary)["enabled"])
	_check(not telemetry_on, "a scheduled task can be disabled")
	_check(OSState.delete_scheduled_task("telemetry").contains("recreated"), "deleting the persistence exposes the Run key")
	# Explorer clipboard, the editor and the shell tabs.
	var made := OSState.create_text_file("/Documents", "harness_note.txt", "hello")
	_check(OSState.read_file(made) == "hello", "a new text file is a real file")
	OSState.clip_files([made], false)
	OSState.paste_files("/Downloads")
	_check(OSState.read_file("/Downloads/harness_note.txt") == "hello", "copy and paste duplicates a file")
	OSState.clip_files([made], true)
	OSState.paste_files("/Downloads/harness_note_cut.txt")
	_check(OSState.resolve(made).is_empty() == false, "a failed paste leaves the source in place")
	var term_tabs = load("res://src/apps/terminal.gd").new()
	add_child(term_tabs)
	await get_tree().process_frame
	term_tabs._new_tab()
	_check(term_tabs._tabs.size() == 2 and term_tabs._tab == 1, "the shell opens a second tab")
	term_tabs.queue_free()
	# The exposed console answers a login the same way the server would.
	var browser_app = load("res://src/apps/browser.gd").new()
	add_child(browser_app)
	await get_tree().process_frame
	browser_app._on_address("m.torres")
	_check(String(browser_app._page_key).begins_with("search:"), "an unresolved address becomes a search")
	_check(browser_app._search_results.size() >= 3, "the search joins the profile, the paste and the team page")
	browser_app._page_key = "acme/manager/html"
	browser_app._render()
	var login_user := LineEdit.new()
	login_user.text = "admin"
	var login_secret := LineEdit.new()
	login_secret.text = "changeme"
	browser_app.add_child(login_user)
	browser_app.add_child(login_secret)
	browser_app._tomcat_login(login_user, login_secret)
	_check(int(OSState.event_log[0]["event_id"]) == 4001, "the Tomcat console accepts the default login")
	browser_app.queue_free()
	# Explorer selection is a set: a plain click replaces it, Ctrl toggles one
	# item and Shift takes the run from the anchor.
	var explorer_polish = load("res://src/apps/file_explorer.gd").new()
	explorer_polish.initial_path = "/Documents"
	add_child(explorer_polish)
	await get_tree().process_frame
	_check(explorer_polish._visible.size() > 0, "the explorer lists a folder")
	var paths: Array = explorer_polish._visible.duplicate()
	explorer_polish._select_only(String(paths[0]))
	_check(explorer_polish._selection.size() == 1, "a plain click selects one item")
	if paths.size() > 1:
		explorer_polish._select_toggle(String(paths[1]))
		_check(explorer_polish._selection.size() == 2, "ctrl click adds to the selection")
		explorer_polish._select_toggle(String(paths[1]))
		_check(explorer_polish._selection.size() == 1, "ctrl click removes from the selection")
	explorer_polish._select_only(String(paths[0]))
	if paths.size() > 2:
		explorer_polish._select_range(String(paths[2]))
		_check(explorer_polish._selection.size() == 3, "shift click selects a range")
	explorer_polish._clear_selection()
	_check(explorer_polish._selection.is_empty(), "escape clears the selection")
	explorer_polish._select_only(String(paths[0]))
	var background := InputEventMouseButton.new()
	background.button_index = MOUSE_BUTTON_LEFT
	background.pressed = true
	explorer_polish._on_grid_input(background)
	_check(explorer_polish._selection.is_empty(), "a click on empty list space clears the explorer selection")
	explorer_polish._move_selection(1)
	_check(explorer_polish._selected_path != "", "the arrow keys move the selection")
	OSState.make_folder("/", "HarnessEmpty")
	explorer_polish._navigate("/HarnessEmpty", true)
	await get_tree().process_frame
	_check(explorer_polish._empty.visible and explorer_polish._empty.text.contains("empty"), "an empty folder says so")
	explorer_polish._navigate("/NoSuchFolder", true)
	await get_tree().process_frame
	_check(explorer_polish._empty.visible and explorer_polish._empty.text.contains("cannot be opened"), "a bad path shows an error state")
	OSState.delete_item("/HarnessEmpty")
	explorer_polish.queue_free()
	var tw = main.windows.open("terminal")
	if tw != null:
		tw.content.run("ls")
		await get_tree().process_frame
		var painted: Array = tw.content._log.get_children()
		_check(painted.size() > 0 and painted[painted.size() - 1] is RichTextLabel, "terminal colours its output")
		# History lives in the session, and help takes a command name.
		tw.content.run("pwd")
		_check(OSState.terminal_history.has("pwd"), "terminal history is kept in the session")
		tw.content.run("help ls")
		var help_text := ""
		for node in tw.content._log.get_children():
			if node is RichTextLabel:
				help_text += (node as RichTextLabel).text
		_check(help_text.contains("lists a directory"), "help <command> explains one command")
		# Keyboard order: a window's controls must be reachable in sequence.
		var focus_button: Button = null
		for node in tw.find_children("*", "Button", true, false):
			var candidate := node as Button
			if candidate.focus_mode == Control.FOCUS_ALL and candidate.is_visible_in_tree():
				focus_button = candidate
				break
		_check(focus_button != null, "a window exposes a keyboard-focusable control")
		if focus_button != null:
			focus_button.grab_focus()
			await get_tree().process_frame
			var next_focus := focus_button.find_next_valid_focus()
			_check(next_focus != null and next_focus != focus_button, "the focus order has a next control")
			if next_focus != null:
				next_focus.grab_focus()
				await get_tree().process_frame
				_check(main.get_viewport().gui_get_focus_owner() == next_focus, "focus moves to the next control")
				_check(tw.is_ancestor_of(next_focus), "focus stays inside the window")
	main._set_start(true)
	for i in range(3):
		await get_tree().process_frame
	# The fit settles over two frames (minimum sizes update late), so assert on
	# the geometry the container actually produced.
	var pinned_body: float = main.start_body.get_combined_minimum_size().y
	_check(main.body_scroll.size.y <= pinned_body + 2.0, "start menu body has no dead space under it")
	_check(main.body_scroll.vertical_scroll_mode == ScrollContainer.SCROLL_MODE_DISABLED, "pinned start menu fits its body without a scrollbar")
	main._on_all_apps()
	for i in range(3):
		await get_tree().process_frame
	var overflow: bool = main.start_body.get_combined_minimum_size().y > main.body_scroll.size.y + 2.0
	_check((main.body_scroll.vertical_scroll_mode == ScrollContainer.SCROLL_MODE_AUTO) == overflow, "all apps scrolls only when its grid overflows")
	main._on_all_apps()
	for i in range(3):
		await get_tree().process_frame
	var menu_rect: Rect2 = main.start_menu.get_global_rect()
	var foot_rect: Rect2 = main.power_button.get_parent().get_global_rect()
	_check(menu_rect.encloses(foot_rect), "profile and power fit inside the start menu")
	_check(menu_rect.encloses(main.power_button.get_global_rect()), "power button inside the start menu")
	main._set_start(true)
	await get_tree().process_frame
	main._on_power()
	for i in range(4):
		await get_tree().process_frame
	_check(main.start_menu.visible and main._start_open, "power button keeps the start menu open")
	_check(main.power_menu != null and main.power_menu.visible, "power button opens the flyout beside it")
	if main.power_menu != null:
		var power_labels: Array = main.power_menu.labels()
		_check(power_labels == ["Lock", "Sleep", "Sign out", "Shut down"], "power flyout offers lock, sleep, sign out and shut down")
		if power_labels != ["Lock", "Sleep", "Sign out", "Shut down"]:
			print("power labels: " + str(power_labels))
		var flyout_rect: Rect2 = (main.power_menu.get_child(1) as Control).get_global_rect()
		var power_rect: Rect2 = main.power_button.get_global_rect()
		_check(flyout_rect.end.y <= power_rect.position.y + 1.0, "power flyout sits above its button")
		_check(flyout_rect.position.x < power_rect.end.x and flyout_rect.end.x <= main.size.x, "power flyout is anchored to the button, not the start card")
	main._on_power()
	await get_tree().create_timer(0.25).timeout
	_check(not main.power_menu.visible and main.start_menu.visible, "pressing power again only closes the flyout")
	main._set_start(false)
	await get_tree().process_frame
	main._sleep()
	await get_tree().process_frame
	_check(main._sleep_layer != null, "sleep covers the desktop")
	main._wake()
	await get_tree().process_frame
	_check(main._sleep_layer == null and main.lock_layer != null, "waking opens the lock screen")
	if main.lock_layer != null:
		main.lock_layer.queue_free()
		main.lock_layer = null
	var answer := [false]
	var prompt := ConfirmDialog.ask(main, "Sign out", "Your session is saved before you leave the workstation.", "Sign out", true)
	await get_tree().process_frame
	await get_tree().process_frame
	if prompt != null:
		prompt.answered.connect(_on_prompt_answered.bind(answer))
		var target: Button = prompt._confirm_button
		var spot: Vector2 = target.get_global_rect().get_center()
		# Input events arrive in window pixels, which the stretch transform
		# maps onto the logical 1920 canvas.
		var window_spot: Vector2 = main.get_viewport().get_final_transform() * spot
		var motion := InputEventMouseMotion.new()
		motion.position = window_spot
		motion.global_position = window_spot
		main.get_viewport().push_input(motion)
		await get_tree().process_frame
		for pressed in [true, false]:
			var event := InputEventMouseButton.new()
			event.button_index = MOUSE_BUTTON_LEFT
			event.button_mask = MOUSE_BUTTON_MASK_LEFT
			event.pressed = pressed
			event.position = window_spot
			event.global_position = window_spot
			main.get_viewport().push_input(event)
		await get_tree().process_frame
		await get_tree().process_frame
		_check(answer[0], "the confirmation prompt buttons take clicks")
	main._open_desktop_menu(Vector2(320.0, 260.0))
	await get_tree().process_frame
	var desk_menu: ShellMenu = main.get_meta("shell_menu") if main.has_meta("shell_menu") else null
	_check(desk_menu != null and desk_menu.visible and desk_menu.labels().has("Open Terminal"), "desktop right click offers a context menu")
	if desk_menu != null and not desk_menu.labels().has("Open Terminal"):
		print("desktop labels: " + str(desk_menu.labels()))
	if desk_menu != null:
		desk_menu.close()
	await get_tree().process_frame
	main._toggle_calendar()
	await get_tree().process_frame
	_check(main.calendar_flyout != null and main.calendar_flyout.visible, "the clock opens a calendar flyout")
	if main.calendar_flyout != null:
		_check(main.calendar_flyout.find_children("*", "Label", true, false).size() >= 20, "the calendar flyout draws a month grid")
	main._toggle_calendar()
	await get_tree().process_frame
	OSState.notify("Check the desk queue")
	OSState.notify("Report draft saved")
	await get_tree().process_frame
	# Dismiss by id: a background job finishing during the frame must not make
	# the entry count look wrong.
	var doomed := int(OSState.notification_log[0]["id"])
	OSState.dismiss_notification(doomed)
	var still_listed := false
	for raw in OSState.notification_log:
		if typeof(raw) == TYPE_DICTIONARY and int((raw as Dictionary).get("id", -1)) == doomed:
			still_listed = true
	_check(not still_listed, "a notification can be dismissed from the list")
	main.notification_center.visible = true
	main.notification_center._refresh()
	await get_tree().process_frame
	var dismiss_buttons := 0
	for node in main.notification_center.find_children("*", "Button", true, false):
		if (node as Button).text == "Dismiss":
			dismiss_buttons += 1
	_check(dismiss_buttons >= 1, "notification rows carry a dismiss action")
	main.notification_center.visible = false
	OSState.clear_notifications()
	var shell_theme := Ui.theme()
	var grabber := shell_theme.get_stylebox("grabber", "VScrollBar") as StyleBoxFlat
	_check(grabber != null and grabber.bg_color.a > 0.1, "scrollbars wear the shell theme")
	var tip_panel := shell_theme.get_stylebox("panel", "TooltipPanel") as StyleBoxFlat
	_check(tip_panel != null, "tooltips wear the shell theme")
	var ring := Ui.ring(8)
	_check(ring.border_width_left == 2 and ring.border_color.a > 0.5, "keyboard focus rings use the accent")
	_check(main.clock_button != null, "the clock is clickable")
	var icon_check := UiIcon.new("gear", 30, Ui.TEXT)
	add_child(icon_check)
	_check(icon_check.size.x >= 29.0, "icons honour their requested size")
	var power_line := 0
	for node in main.running_box.get_children():
		if not (node is Button):
			continue
		var b := node as Button
		var bars := b.find_children("TaskbarIndicator", "Panel", true, false)
		if b.get_theme_stylebox("normal") is StyleBoxFlat and bars.size() == 1 and (bars[0] as Control).offset_right - (bars[0] as Control).offset_left >= 12.0:
			power_line += 1
	_check(power_line >= 1, "a focused app keeps a lit overlay and the wide accent bar")
	# Minimizing the focused app used to leave it as the active window, because
	# the focus picker still saw it as visible during the animation.
	main.windows.open("notes")
	await get_tree().process_frame
	var doomed_win = main.windows.get_active()
	main.windows.minimize(doomed_win)
	await get_tree().process_frame
	_check(doomed_win != null and main.windows.get_active() != doomed_win, "minimizing the focused app hands the focus to another window")
	main.windows.close(doomed_win)
	await get_tree().process_frame

	# --- Pinned and All Apps are separate, and pins persist -------------------
	main._set_start(true)
	main._start_mode = "pinned"
	main._all_apps = false
	main._fill_start_body()
	for i in range(3):
		await get_tree().process_frame
	# Only the pinned grid counts: the Recently used row below it reuses tiles.
	var pinned_grid: GridContainer = null
	for node in main.start_body.find_children("*", "GridContainer", true, false):
		if pinned_grid == null:
			pinned_grid = node as GridContainer
	var pinned_tiles: int = pinned_grid.get_child_count() if pinned_grid != null else 0
	_check(pinned_tiles == mini(OSState.pinned_apps.size(), 12), "pinned grid shows exactly the pinned apps")
	if pinned_tiles != mini(OSState.pinned_apps.size(), 12):
		print("pinned tiles: %d of %d" % [pinned_tiles, OSState.pinned_apps.size()])
	var before_pins: Array = OSState.pinned_apps.duplicate()
	main._toggle_start_pin("calc")
	_check(OSState.is_pinned("calc"), "an app can be pinned from the Start menu")
	main._move_pin("calc", -1)
	_check(OSState.pinned_apps.find("calc") == before_pins.size() - 1, "a pin can be reordered")
	main._toggle_start_pin("calc")
	_check(not OSState.is_pinned("calc"), "and unpinned again")
	main._on_all_apps()
	for i in range(3):
		await get_tree().process_frame
	var all_apps_rows: int = main.start_body.get_child_count()
	_check(main._start_mode == "all" and all_apps_rows > 3, "All apps is a separate, longer list")
	main._on_category("Security")
	for i in range(3):
		await get_tree().process_frame
	var security_only := true
	for node in main.start_body.find_children("*", "Button", true, false):
		var b := node as Button
		if b.custom_minimum_size != Vector2(96, 84):
			continue
		var app := _app_by_name(String(b.tooltip_text))
		if app.is_empty() or main._app_category(app) != "Security":
			security_only = false
	_check(security_only, "category chips filter All apps")
	main._on_category("All")
	main._on_all_apps()
	main._set_start(false)
	await get_tree().process_frame

	# --- Desktop shortcuts, icon size and visibility ------------------------
	_check(main.desktop_icons.get_child_count() == OSState.desktop_shortcuts().size(), "desktop shows the reduced shortcut set")
	_check(OSState.DESKTOP_SHORTCUTS.size() <= 6, "the built-in shortcut list stayed short")
	OSState.set_icon_size("large")
	await get_tree().process_frame
	var big_icon: DesktopIcon = main.desktop_icons.get_child(0)
	_check(big_icon != null and big_icon.icon_px == 46, "desktop icons follow the size setting")
	OSState.set_icon_size("medium")
	main._toggle_desktop_icons()
	await get_tree().process_frame
	_check(not main.desktop_icons.visible, "desktop icons can be hidden")
	main._toggle_desktop_icons()
	await get_tree().process_frame
	_check(main.desktop_icons.visible, "and shown again")
	OSState.set_icon_position("This PC", Vector2i(0, 3))
	main._refresh_desktop_icons()
	await get_tree().process_frame
	var placed := false
	for node in main.desktop_icons.get_children():
		var ic := node as DesktopIcon
		if ic != null and ic.label_text == "This PC" and ic.position.y > 300.0:
			placed = true
	_check(placed, "a dragged icon keeps its position")
	main._align_desktop_icons()
	await get_tree().process_frame

	# --- Dragging snaps and persists ---------------------------------------
	var drag_icon: DesktopIcon = main.desktop_icons.get_child(0)
	var start_cell: Vector2i = drag_icon.cell
	drag_icon.cell = start_cell + Vector2i(2, 1)
	# Leave it between cells the way a real drag does, then release.
	drag_icon.position = Vector2(drag_icon.cell) * DesktopIcon.CELL + Vector2(13.0, 9.0)
	drag_icon._dragging = true
	drag_icon.release_drag()
	_check(drag_icon.cell == start_cell + Vector2i(2, 1), "releasing a drag snaps the icon to its grid cell")
	_check(drag_icon.position == Vector2(drag_icon.cell) * DesktopIcon.CELL, "and the icon is drawn on that cell")
	_check(OSState.icon_position(drag_icon.label_text, 0) == drag_icon.cell, "the desktop remembers the dropped cell")
	main._align_desktop_icons()
	await get_tree().process_frame

	# --- Desktop shortcuts open and take a selection box -------------------
	# A lambda captures locals by value, so the flag lives in a dictionary that
	# the lambda keeps a reference to.
	var icon_opened := {"value": false}
	var probe_icon: DesktopIcon = main.desktop_icons.get_child(0)
	probe_icon.activated.connect(func() -> void: icon_opened["value"] = true)
	var double_click := InputEventMouseButton.new()
	double_click.button_index = MOUSE_BUTTON_LEFT
	double_click.pressed = true
	double_click.double_click = true
	probe_icon._gui_input(double_click)
	_check(bool(icon_opened["value"]), "a double click on a desktop icon opens it")
	# The box starts from a real press on the wallpaper. Calling the handler
	# directly is what let the shipped build pass while the shell root swallowed
	# the click, so this drives the viewport instead.
	for stale_win in main.windows.get_windows():
		main.windows.close(stale_win)
	await get_tree().process_frame
	var marquee_spot := Vector2(900, 700)
	var marquee_screen: Vector2 = main.get_viewport().get_final_transform() * marquee_spot
	var hover := InputEventMouseMotion.new()
	hover.position = marquee_screen
	hover.global_position = marquee_screen
	main.get_viewport().push_input(hover)
	await get_tree().process_frame
	var box_press := InputEventMouseButton.new()
	box_press.button_index = MOUSE_BUTTON_LEFT
	box_press.button_mask = MOUSE_BUTTON_MASK_LEFT
	box_press.pressed = true
	box_press.position = marquee_screen
	box_press.global_position = marquee_screen
	main.get_viewport().push_input(box_press)
	await get_tree().process_frame
	_check(main._marquee_on, "a press on the wallpaper starts the desktop selection box")
	var corner_screen: Vector2 = main.get_viewport().get_final_transform() * Vector2(2, 2)
	var drag := InputEventMouseMotion.new()
	drag.button_mask = MOUSE_BUTTON_MASK_LEFT
	drag.position = corner_screen
	drag.global_position = corner_screen
	main.get_viewport().push_input(drag)
	await get_tree().process_frame
	_check(main._marquee != null and main._marquee.visible, "dragging the wallpaper draws the selection box")
	var box_release := InputEventMouseButton.new()
	box_release.button_index = MOUSE_BUTTON_LEFT
	box_release.pressed = false
	box_release.position = corner_screen
	box_release.global_position = corner_screen
	main.get_viewport().push_input(box_release)
	await get_tree().process_frame
	var boxed := 0
	for node in main.desktop_icons.get_children():
		var boxed_icon := node as DesktopIcon
		if boxed_icon != null and boxed_icon.is_selected():
			boxed += 1
	_check(boxed > 0, "a drag box on the desktop selects the shortcuts inside it")
	get_tree().call_group("desktop_icons", "clear_selection")
	main._align_desktop_icons()
	await get_tree().process_frame

	# --- Tray reflects the simulated machine -------------------------------
	var tray: Dictionary = OSState.tray_state()
	_check(tray.has("vpn") and tray.has("network") and tray.has("edr"), "the tray reports vpn, network and endpoint state")
	OSState.set_vpn(false)
	_check(not OSState.vpn_connected and not main._tray_icons.is_empty(), "turning the VPN off updates the tray")
	OSState.set_vpn(true)
	var vol_icon: UiIcon = main._tray_icons.get("volume")
	var mute_before := OSState.volume
	OSState.set_volume(0)
	main._refresh_tray()
	_check(vol_icon != null and vol_icon.kind == "volume_off", "a muted tray shows the muted glyph")
	OSState.set_volume(mute_before)
	main._refresh_tray()

	# --- File associations --------------------------------------------------
	_check(FileTypes.default_app("pcap") == "packets", "packet captures open in Packet Analyzer")
	_check(FileTypes.default_app("png") == "photos", "images open in Photos")
	_check(FileTypes.default_app("txt") == "viewer", "text files open in the text viewer")
	_check(FileTypes.icon("capture.pcapng")[0] == "activity", "capture files get their own icon")
	OSState.set_file_default("log", "logs")
	_check(OSState.file_default("log") == "logs", "a default app can be changed")
	OSState.set_file_default("log", FileTypes.default_app("log"))
	var bad_types: Array = []
	for ext in FileTypes.extensions():
		if not FileTypes.handlers(String(ext)).has(FileTypes.default_app(String(ext))):
			bad_types.append(String(ext) + " has no reachable default")
		for id in FileTypes.handlers(String(ext)):
			if not FileTypes.opener_supported(String(id)):
				bad_types.append(String(ext) + " -> " + String(id))
	_check(bad_types.is_empty(), "every file type has a default and handlers the dispatcher supports " + str(bad_types))
	_check(FileTypes.icon("export.csv")[0] == "grid" and FileTypes.default_app("csv") == "viewer", "a CSV is drawn as a table and opens in the viewer")
	_check(FileTypes.default_app("ps1") == "terminal", "a PowerShell script opens in the terminal")
	OSState.set_file_default("log", "viewer")
	var probe = load("res://src/apps/file_explorer.gd").new()
	main.add_child(probe)
	await get_tree().process_frame
	var log_node: Dictionary = OSState.resolve("/Downloads/suspicious_activity.log")
	probe._open_with(log_node, "logs")
	await get_tree().process_frame
	_check(OSState.file_default("log") == "viewer", "Open with opens the file once, it does not take the extension")
	probe._always_open_with(log_node, "logs")
	await get_tree().process_frame
	_check(OSState.file_default("log") == "logs", "Always open with does take the extension")
	OSState.set_file_default("log", "viewer")
	probe.queue_free()
	await get_tree().process_frame
	OSState.copy_text("/Documents/Clients/ACME/scope_of_work.txt")
	_check(OSState.paste_text() == "/Documents/Clients/ACME/scope_of_work.txt", "clipboard text survives between apps")

	# --- PDF reader and local pages -----------------------------------------
	_check(FileTypes.default_app("pdf") == "pdf", "a PDF opens in the PDF Reader")
	_check(FileTypes.default_app("html") == "browser", "an HTML file opens in the browser")
	main.windows.open_file("/Documents/Clients/ACME/scope_of_work.pdf")
	await get_tree().process_frame
	var pdf_window = null
	for w in main.windows.get_windows():
		if is_instance_valid(w) and String(w.app_id) == "pdf":
			pdf_window = w
	_check(pdf_window != null, "opening a PDF creates a reader window")
	if pdf_window != null:
		var reader = pdf_window.content
		await get_tree().process_frame
		_check(reader._pages.size() >= 2, "the reader splits the document into pages")
		_check(reader._page_label != null and String(reader._page_label.text).begins_with("Page 1 of"), "the reader shows its page count")
		var paper_text := ""
		for node in reader.find_children("*", "Label", true, false):
			paper_text += String((node as Label).text) + "\n"
		_check(paper_text.contains("Scope of Work"), "the first page renders the document heading")
		reader._turn(1)
		await get_tree().process_frame
		_check(reader._page == 1, "the reader turns to the next page")
		var zoom_before: float = reader._zoom
		reader._zoom_by(1)
		await get_tree().process_frame
		_check(reader._zoom > zoom_before, "the reader zooms in")
		_check(String(reader._zoom_label.text).ends_with("%"), "and reports the zoom level")
		reader._zoom_by(-1)
		reader._on_search("testing")
		await get_tree().process_frame
		_check(not reader._matches.is_empty(), "search finds text in the document")
		_check(reader._page == int(reader._matches[0]["page"]), "search jumps to the first hit")
		var marks_before: int = OSState.pdf_bookmark_pages("/Documents/Clients/ACME/scope_of_work.pdf").size()
		reader._toggle_bookmark()
		_check(OSState.pdf_bookmark_pages("/Documents/Clients/ACME/scope_of_work.pdf").size() == marks_before + 1, "a page can be bookmarked")
		reader._toggle_bookmark()
		_check(OSState.pdf_bookmark_pages("/Documents/Clients/ACME/scope_of_work.pdf").size() == marks_before, "and un-bookmarked")
		var meta_found := false
		for node in reader.find_children("*", "Label", true, false):
			if String((node as Label).text).contains("VANTA Document Engine"):
				meta_found = true
		_check(meta_found, "the sidebar shows document metadata")
		main.windows.close(pdf_window)
		await get_tree().process_frame
	main.windows.open_file("/Documents/Clients/ACME/engagement_brief.html")
	await get_tree().process_frame
	var html_window = null
	for w in main.windows.get_windows():
		if is_instance_valid(w) and String(w.app_id) == "browser":
			html_window = w
	_check(html_window != null, "opening a local page creates a browser window")
	if html_window != null:
		var local_page = html_window.content
		await get_tree().process_frame
		_check(String(local_page._page_key).begins_with("file://"), "the browser opens the file over file://")
		_check(String(local_page._address.text).begins_with("file://"), "the address bar shows the local path")
		var heading_found := false
		var markup_leaked := false
		for node in local_page.find_children("*", "Label", true, false):
			var shown := String((node as Label).text)
			if shown.begins_with("ACME engagement brief"):
				heading_found = true
			if shown.contains("<h1>") or shown.contains("<p>"):
				markup_leaked = true
		_check(heading_found and not markup_leaked, "the local page renders its content instead of its markup")
		main.windows.close(html_window)
		await get_tree().process_frame

	# --- Recycle Bin --------------------------------------------------------
	OSState.make_folder("/Documents", "Codebuff bin test")
	OSState.write_file("/Documents/Codebuff bin test/note.txt", "restore me")
	_check(OSState.recycle_item("/Documents/Codebuff bin test").begins_with("/Recycle Bin/"), "deleting moves the item into the Recycle Bin")
	var parked: Dictionary = OSState.resolve("/Recycle Bin/Codebuff bin test")
	_check(not parked.is_empty() and OSState.bin_origin(parked) == "/Documents/Codebuff bin test", "the bin remembers where the item came from")
	_check(parked.get("deleted", "") != "", "and when it was deleted")
	_check(OSState.resolve("/Documents/Codebuff bin test").is_empty(), "the original location is empty")
	var restored_path := OSState.restore_item("/Recycle Bin/Codebuff bin test")
	_check(restored_path == "/Documents/Codebuff bin test" and not OSState.resolve(restored_path).is_empty(), "restoring returns the item to its original folder")
	_check(OSState.resolve("/Recycle Bin/Codebuff bin test").is_empty(), "and removes it from the bin")
	OSState.recycle_item("/Documents/Codebuff bin test")
	var emptied := OSState.empty_bin()
	_check(emptied >= 1 and OSState.bin_count() == 0, "emptying the bin permanently deletes everything")

	# --- Desktop icons never share a cell -----------------------------------
	OSState.set_icon_position("This PC", Vector2i(4, 2))
	OSState.set_icon_position("File Explorer", Vector2i(4, 2))
	main._refresh_desktop_icons()
	await get_tree().process_frame
	var cells: Array = []
	var duplicates := false
	for node in main.desktop_icons.get_children():
		var ic := node as DesktopIcon
		if ic == null:
			continue
		if cells.has(ic.cell):
			duplicates = true
		cells.append(ic.cell)
	_check(not duplicates, "two desktop icons never occupy the same cell")
	var target_icon: DesktopIcon = null
	for node in main.desktop_icons.get_children():
		var ic2 := node as DesktopIcon
		if ic2 != null and ic2.label_text == "This PC":
			target_icon = ic2
	var busy_cell := Vector2i(-1, -1)
	for node in main.desktop_icons.get_children():
		var ic3 := node as DesktopIcon
		if ic3 != null and ic3.label_text == "Browser":
			busy_cell = ic3.cell
	if target_icon != null and busy_cell.x >= 0:
		main._on_icon_moved(busy_cell, "This PC")
		await get_tree().process_frame
		_check(target_icon.cell != busy_cell, "dropping an icon on an occupied cell slides it to the nearest free one")
	main._align_desktop_icons()
	await get_tree().process_frame

	# --- Processes, services and priorities ---------------------------------
	var sample: Array = OSState.sample_processes()
	var has_background := false
	var has_parent := true
	for raw in sample:
		var proc: Dictionary = raw
		if String(proc["kind"]) == "background":
			has_background = true
		if not proc.has("parent") or not proc.has("priority"):
			has_parent = false
	_check(has_background, "background programs appear in the process list")
	_check(has_parent, "every process lists its parent and priority")
	OSState.set_service("VantaEDR", false)
	_check(OSState.edr_state == "Service Stopped", "stopping the endpoint service changes the tray state")
	var edr_row := OSState.process_by_pid(2140)
	_check(edr_row.is_empty(), "a stopped service leaves the process list")
	var ended := OSState.end_process(1440)
	_check(bool(ended.get("ok", false)) and String(ended.get("kind", "")) == "service", "End task stops a service-backed process")
	_check(not OSState.service_running("WinDefend"), "and the service reports stopped")
	var protected_end := OSState.end_process(720)
	_check(not bool(protected_end.get("ok", true)), "protected system processes refuse to end")
	OSState.set_service("VantaEDR", true)
	OSState.set_service("WinDefend", true)
	var soc_pid := 2088
	var normal_cpu := OSState.priority_multiplier(soc_pid)
	OSState.set_process_level(soc_pid, "High")
	_check(OSState.priority_multiplier(soc_pid) > normal_cpu, "raising a process priority raises its CPU share")
	OSState.set_process_level(soc_pid, "Normal")
	var startup_before := OSState.service_running("VantaEDR")
	OSState.set_startup("edr", not startup_before)
	_check(OSState.service_running("VantaEDR") != startup_before, "a startup entry turns its service on and off")
	OSState.set_startup("edr", startup_before)

	# --- Downloads land in the file system ----------------------------------
	# A previous run may have left the export behind, so start from a known state.
	if not OSState.resolve("/Downloads/scan_export.txt").is_empty():
		OSState.delete_item("/Downloads/scan_export.txt")
	var downloads_before := OSState.children_of("/Downloads").size()
	var saved := OSState.download_file("scan_export.txt", "host,port\n10.20.4.31,8080\n", "Browser")
	_check(saved == "/Downloads/scan_export.txt" and not OSState.resolve(saved).is_empty(), "a download appears in Downloads")
	_check(OSState.children_of("/Downloads").size() == downloads_before + 1, "the download is a real file")

	# --- Performance comes from the simulation ------------------------------
	var cpu_idle: float = OSState.perf_cpu()
	var mem_idle: Dictionary = OSState.perf_memory()
	main.windows.open("notes")
	await get_tree().process_frame
	_check(OSState.perf_cpu() > cpu_idle, "opening an application raises the reported CPU load")
	_check(float(OSState.perf_memory()["used"]) > float(mem_idle["used"]), "and the reported memory use")
	var disk_idle: float = OSState.perf_disk()
	OSState.note_activity(0.0, 40.0, 0.0)
	_check(OSState.perf_disk() > disk_idle, "disk activity follows what the tools do")
	OSState.activity_disk = 0.0
	OSState.set_network(false)
	_check(is_equal_approx(OSState.perf_network(), 0.0), "a disconnected adapter reports no network traffic")
	OSState.set_network(true)

	# --- Each process reports its own share ---------------------------------
	var soc_window = main.windows.open("soc")
	await get_tree().process_frame
	OSState.tick_activity(1.0)
	_check(OSState.process_cpu_for("soc") > OSState.process_cpu_for("terminal") * 4.0, "a heavy tool reports its own CPU, not the window count")
	_check(OSState.process_ram_for("soc") > OSState.process_ram_for("terminal"), "and its own memory")
	var soc_before := OSState.process_cpu_for("soc")
	OSState.note_activity(6.0, 0.0, 0.0, "soc")
	OSState.tick_activity(1.0)
	_check(OSState.process_cpu_for("soc") > soc_before, "activity reported by a tool lands on that tool's process")
	main.windows.close(soc_window)
	await get_tree().process_frame

	# --- The desktop mirrors the Desktop folder -----------------------------
	OSState.make_folder("/Desktop", "Codebuff temp")
	main._refresh_desktop_icons()
	await get_tree().process_frame
	var listed := false
	for node in main.desktop_icons.get_children():
		var shortcut := node as DesktopIcon
		if shortcut != null and shortcut.label_text == "Codebuff temp":
			listed = true
	_check(listed, "a folder created on the desktop appears as an icon")
	main._rename_desktop_to("Codebuff renamed", "Codebuff temp", "/Desktop/Codebuff temp")
	await get_tree().process_frame
	_check(not OSState.resolve("/Desktop/Codebuff renamed").is_empty(), "a desktop icon can be renamed")
	OSState.delete_item("/Desktop/Codebuff renamed")
	main._refresh_desktop_icons()
	await get_tree().process_frame

	# --- Dialogs ------------------------------------------------------------
	var alert := AlertDialog.permission(main, "delete C:\\Windows\\System32\\drivers", "Protected system files are read-only.")
	await get_tree().process_frame
	_check(alert != null and alert.find_children("*", "Label", true, false).size() >= 2, "a permission dialog explains the block")
	if alert != null:
		alert._close()
	await get_tree().process_frame

	# --- Global shortcuts and the Run dialog --------------------------------
	var run_target: Array = [""]
	var run_dialog := TextPromptDialog.ask(main, "Run", "Type the name of a program.", "", "OK")
	await get_tree().process_frame
	if run_dialog != null:
		run_dialog.answered.connect(func(text: String) -> void: run_target[0] = text)
		run_dialog._close("taskmgr")
		await get_tree().process_frame
	_check(run_target[0] == "taskmgr", "the Run dialog returns the typed command")
	var key := InputEventKey.new()
	key.pressed = true
	key.keycode = KEY_E
	key.meta_pressed = true
	# Opening the same app with the same arguments focuses the existing window,
	# so start from no Explorer window to test the launch itself.
	for existing in main.windows.get_windows():
		if String(existing.app_id) == "explorer":
			main.windows.close(existing)
	await get_tree().process_frame
	var wins_before: int = main.windows.get_windows().size()
	main._global_shortcut(key)
	await get_tree().process_frame
	var explorer_after := false
	for existing in main.windows.get_windows():
		if String(existing.app_id) == "explorer":
			explorer_after = true
	_check(explorer_after and main.windows.get_windows().size() == wins_before + 1, "Win + E opens File Explorer")
	key.keycode = KEY_D
	main._global_shortcut(key)
	await get_tree().process_frame
	var visible_windows := 0
	for w in main.windows.get_windows():
		if is_instance_valid(w) and w.visible and not w.minimized:
			visible_windows += 1
	_check(visible_windows == 0, "Win + D shows the desktop")

	# --- Computer Management: users, groups and privileges ------------------
	_check(OSState.accounts.size() >= 5, "the workstation has local accounts to manage")
	_check(OSState.groups_for_account("a.johnson").has("Administrators"), "the signed-in analyst is an administrator")
	_check(OSState.account_privileges("a.johnson").has("SeDebugPrivilege"), "administrators hold the sensitive privileges")
	_check(not OSState.account_privileges("helpdesk").has("SeDebugPrivilege"), "a standard user does not hold debug privilege")
	var added_msg: String = OSState.add_account("codebuff.test", "Codebuff Test", "Standard")
	_check(OSState.account_by_name("codebuff.test").is_empty() == false and added_msg.begins_with("Created"), "an account can be added")
	_check(OSState.groups_for_account("codebuff.test").has("Users"), "a new account joins Users")
	OSState.add_account_to_group("codebuff.test", "Backup Operators")
	_check(OSState.account_privileges("codebuff.test").has("SeBackupPrivilege"), "group membership grants privileges")
	_check(OSState.set_account_enabled("codebuff.test", false) and not bool(OSState.account_by_name("codebuff.test")["enabled"]), "an account can be disabled")
	_check(not OSState.set_account_enabled(OSState.username, false), "the signed-in account cannot disable itself")
	_check(OSState.remove_account("codebuff.test"), "an account can be deleted")
	_check(OSState.account_by_name("codebuff.test").is_empty(), "and it leaves the account list")

	# --- Event log ----------------------------------------------------------
	var events_before: int = OSState.event_log.size()
	var mark := OSState.log_event("System", 9001, "Warning", OSState.machine_name, "Codebuff harness marker")
	_check(OSState.event_log.size() == events_before + 1, "subsystems append to the system event log")
	_check(String(OSState.event_log[0]["message"]) == "Codebuff harness marker", "the newest event is first")
	_check(OSState.filtered_events("System", "harness marker").size() >= 1, "events can be searched")
	_check(OSState.filtered_events("All", "", "Warning").size() >= 1, "events can be filtered by level")
	OSState.set_service("Spooler", true)
	var service_event := false
	for raw in OSState.event_log.slice(0, 4):
		if int((raw as Dictionary).get("event_id", 0)) == 7036:
			service_event = true
	_check(service_event, "starting a service writes an event")
	OSState.set_service("Spooler", false)
	_check(int(mark.get("seq", 0)) > 0, "each event carries a sequence number")

	# --- Network interfaces, routes and reachability ------------------------
	_check(OSState.interfaces.size() >= 3, "interfaces are modelled")
	_check(not OSState.interface_by_name("Ethernet").is_empty() and String(OSState.interface_by_name("Ethernet")["ip"]) == OSState.local_ip, "Ethernet holds the workstation address")
	_check(OSState.routes.size() >= 4 and String(OSState.routes[0]["destination"]) == "0.0.0.0", "the routing table has a default route")
	_check(OSState.connection_rows().size() >= 3, "established connections are listed")
	var ping_ok: Dictionary = OSState.ping_target(OSState.gateway)
	_check(bool(ping_ok["ok"]) and int(ping_ok["latency"]) > 0, "the gateway answers a ping")
	OSState.set_interface_enabled("Ethernet", false)
	_check(not OSState.network_connected and String(OSState.interface_by_name("Ethernet")["ip"]) == "", "disabling the adapter drops the address and the link")
	_check(not bool(OSState.ping_target(OSState.gateway)["ok"]), "a disconnected adapter cannot ping")
	OSState.set_interface_enabled("Ethernet", true)
	_check(OSState.network_connected and String(OSState.interface_by_name("Ethernet")["ip"]) == OSState.local_ip, "enabling it restores the connection")

	# --- Remote machines are independent computers --------------------------
	_check(OSState.machines().size() == OSState.hosts.size(), "every host has a machine profile")
	var dc := OSState.machine_state("10.20.4.10")
	_check(not dc.is_empty() and String(dc["power"]) == "On" and int(dc["processes"]) > 0, "a remote machine reports its own load")
	_check(OSState.set_machine_power("10.20.4.10", false), "a remote machine can be powered off")
	_check(not OSState.machine_online("10.20.4.10"), "and reports itself off")
	_check(not bool(OSState.connect_machine("10.20.4.10")["ok"]), "a powered-off machine refuses a session")
	OSState.set_machine_power("10.20.4.10", true)
	_check(not bool(OSState.connect_machine("10.20.4.10")["ok"]), "filtered RDP with no shell is refused with a reason")
	var ssh_result: Dictionary = OSState.connect_machine("10.20.4.31")
	_check(bool(ssh_result["ok"]) and String(ssh_result["protocol"]) == "SSH", "a host with SSH accepts a remote session")
	_check(OSState.remote_session_for("10.20.4.31") >= 0, "the session is tracked")
	_check(OSState.disconnect_machine("10.20.4.31") and OSState.remote_session_for("10.20.4.31") == -1, "and can be disconnected")

	# --- Storage and permissions --------------------------------------------
	var disks_view: Array = OSState.storage_disks_view()
	_check(disks_view.size() >= 2 and (disks_view[0] as Dictionary)["volumes"].size() == 2, "disks and their volumes are modelled")
	var c_volume: Dictionary = OSState.volume_by_id("C:")
	var c_usage: Dictionary = OSState.volume_usage(c_volume)
	_check(float(c_usage["used"]) > 0.0 and float(c_usage["percent"]) > 0.0, "volume usage is calculated")
	var used_before_file: float = float(OSState.volume_usage(OSState.volume_by_id("C:"))["used"])
	OSState.write_file("/Downloads/storage_probe.bin", "x".repeat(40000))
	_check(float(OSState.volume_usage(OSState.volume_by_id("C:"))["used"]) > used_before_file, "a new file moves the volume's used space")
	OSState.delete_item("/Downloads/storage_probe.bin")
	var acl_before: int = OSState.folder_acl("/Documents").size()
	_check(OSState.set_acl_entry("/Documents", "helpdesk", "Modify"), "an explicit permission can be granted")
	_check(OSState.folder_acl("/Documents").size() == acl_before + 1, "the new entry appears on the folder")
	OSState.set_acl_entry("/Documents", "helpdesk", "Read")
	var acl_count_after_edit := 0
	var edited_level := ""
	for raw in OSState.folder_acl("/Documents"):
		if String((raw as Dictionary)["principal"]) == "helpdesk":
			acl_count_after_edit += 1
			edited_level = String((raw as Dictionary)["level"])
	_check(acl_count_after_edit == 1 and edited_level == "Read", "regranting a principal replaces its entry")
	_check(OSState.remove_acl_entry("/Documents", "helpdesk"), "an explicit permission can be removed")

	# --- Process tree -------------------------------------------------------
	var tree_rows: Array = OSState.process_tree_rows()
	var saw_depth := false
	for raw in tree_rows:
		if int((raw as Dictionary).get("depth", 0)) > 0:
			saw_depth = true
	_check(tree_rows.size() == OSState.process_count() and saw_depth, "the process list nests children under parents")
	var details: Dictionary = OSState.process_details(2088)
	_check(not details.is_empty() and int(details["threads"]) > 0 and String(details["parent_name"]) != "", "process details carry parent, threads and handles")
	var killed: Array = OSState.end_process_tree(3108)
	_check(killed.size() == 1, "ending a process tree ends the process")
	OSState.start_process(3108)

	# --- The console app builds every page ----------------------------------
	var console_window = main.windows.open("compmgmt")
	_check(console_window != null, "Computer Management opens as a window")
	if console_window != null and console_window.content != null:
		var console = console_window.content
		await get_tree().process_frame
		var empty_pages: Array = []
		for page_id in ["processes", "services", "users", "network", "machines", "events", "registry", "storage"]:
			console.show_page(String(page_id))
			await get_tree().process_frame
			if console._body.get_child_count() == 0:
				empty_pages.append(String(page_id))
		_check(empty_pages.is_empty(), "every console page builds content " + str(empty_pages))
		console.show_page("events")
		await get_tree().process_frame
		console._on_event_level(0)
		await get_tree().process_frame
		console._on_acl_path(1)
		await get_tree().process_frame
		_check(console._acl_path == "/Documents", "the permission editor follows the chosen folder")
		main.windows.close(console_window)
		await get_tree().process_frame

	# --- Authentication and account policy ---------------------------------
	var analyst := OSState.session_user()
	var analyst_password := String(OSState.account_by_name(analyst).get("password", ""))
	_check(OSState.account_status(analyst) == "Enabled", "the signed-in account is enabled")
	_check(not bool(OSState.attempt_logon("j.hale", "Contractor#22")["ok"]), "a disabled account cannot sign in")
	var expired := OSState.attempt_logon("helpdesk", "Helpdesk#1", "Console")
	_check(not bool(expired["ok"]) and String(expired["reason"]).contains("expired"), "an expired password is refused")
	_check(OSState.password_expired("helpdesk"), "password expiry is reported for the account")
	for i in range(5):
		OSState.attempt_logon("Administrator", "not-the-password", "Console")
	_check(OSState.account_locked("Administrator"), "five failed attempts lock the account")
	_check(not bool(OSState.attempt_logon("Administrator", "Adm1n#Vanta")["ok"]), "a locked account refuses the correct password")
	_check(OSState.unlock_account("Administrator"), "an administrator can unlock the account")
	_check(bool(OSState.attempt_logon("Administrator", "Adm1n#Vanta")["ok"]), "the unlocked account signs in again")
	_check(OSState.change_own_password("Administrator", "wrong-password", "NewPass#2026").contains("incorrect"), "a password change needs the current password")
	_check(OSState.change_own_password("Administrator", "Adm1n#Vanta", "NewPass#2026").contains("changed"), "the owner can change their own password")
	_check(bool(OSState.attempt_logon("Administrator", "NewPass#2026")["ok"]), "the changed password works")
	_check(OSState.set_account_password("Administrator", "Adm1n#Vanta") != "", "an administrator can reset another password")

	# --- Rights resolve from groups and ACLs --------------------------------
	_check(OSState.can("admin", "/"), "the signed-in analyst holds administrative rights")
	_check(OSState.can("write", "/Documents"), "administrators may write anywhere")
	_check(OSState.groups_for_account("helpdesk").has("Remote Desktop Users"), "the helpdesk account is directly in Remote Desktop Users")
	_check(OSState.groups_for_account("helpdesk").has("Users"), "nested group membership is inherited from Users")
	var switched := OSState.switch_account("svc_backup", "Svc!Backup2026")
	_check(bool(switched["ok"]) and OSState.session_user() == "svc_backup", "the interactive session switches to a standard account")
	_check(not OSState.can("admin", "/"), "admin operations are denied to the standard user")
	_check(not OSState.set_service("Spooler", true), "a standard user cannot start a service")
	_check(not bool(OSState.add_account("intruder", "Intruder", "Administrator").begins_with("Created")), "a standard user cannot create accounts")
	_check(not OSState.set_acl_entry("/Documents", "svc_backup", "Full control", true), "a standard user cannot rewrite ACLs")
	_check(OSState.can("read", "/Documents/Clients"), "the standard user may read the client folder")
	_check(not OSState.can("write", "/Documents/Clients"), "the ACL denies modification to the standard user")
	_check(not OSState.write_file("/Documents/Clients/denied.txt", "x"), "a denied write does not happen")
	_check(OSState.resolve("/Documents/Clients/denied.txt").is_empty(), "the denied file was not created")
	_check(not OSState.make_folder("/Program Files", "Denied"), "the program folder is read-only for standard users")
	_check(OSState.denial_count > 2, "denials are counted and written to the security log")
	var back := OSState.switch_account(analyst, analyst_password)
	_check(bool(back["ok"]) and OSState.session_user() == analyst, "the analyst signs back in")
	_check(OSState.can("write", "/Documents"), "administration is restored with the account")

	# --- ACL changes take effect --------------------------------------------
	_check(OSState.set_acl_entry("/Documents/Clients", "Users", "Modify", true), "an administrator can grant a right")
	var standard_rights := OSState.effective_rights("/Documents/Clients", "svc_backup")
	_check(bool(standard_rights["write"]), "the grant reaches the standard account through its group")
	OSState.set_acl_entry("/Documents/Clients", "Users", "Read", true)
	_check(not bool(OSState.effective_rights("/Documents/Clients", "svc_backup")["write"]), "revoking the grant takes the right away")

	# --- Services: dependencies, lifecycle and recovery ---------------------
	_check(OSState.service_dependencies("VantaVPN").has("Dnscache"), "a service lists what it depends on")
	OSState.set_service("Dnscache", false)
	_check(OSState.service_start_blockers("VantaVPN").has("Dnscache"), "a stopped dependency blocks its dependents")
	_check(not OSState.set_service("VantaVPN", true), "the dependent service refuses to start")
	OSState.set_service("Dnscache", true)
	_check(OSState.set_service("VantaVPN", true), "the dependent starts once its dependency is running")
	OSState.set_service("VantaAgent", true)
	OSState.set_service("VantaEDR", true)
	var no_recovery := OSState.crash_process(2088)
	_check(bool(no_recovery.get("ok", false)) and String(no_recovery["recovery"]) == "stopped", "a crash follows the service recovery policy")
	OSState.start_process(2088)
	OSState.set_service("VantaAgent", true)
	var recovered := OSState.crash_process(2140)
	_check(String(recovered.get("recovery", "")) == "restarted", "the restart policy brings a crashed service back")
	_check(OSState.service_running("VantaEDR"), "the recovered service is running again")
	_check(OSState.restart_service("Spooler") == "", "a service can be restarted from the console")
	_check(OSState.set_service_start_type("Spooler", "Manual") == "", "the startup type can be changed")
	_check(not OSState.set_service_start_type("Spooler", "Sometimes").is_empty(), "an invalid startup type is refused")
	_check(OSState.set_service_start_type("Spooler", "Automatic") == "", "the startup type is restored")
	var restarted := OSState.restart_process(3108)
	_check(bool(restarted.get("ok", false)), "a process can be restarted")
	_check(int(OSState.process_runtime_entry(3108).get("restarts", 0)) > 0, "restarts are counted per process")

	# --- Registry policy ----------------------------------------------------
	_check(OSState.registry_set(OSState.TASK_MANAGER_POLICY, "DisableTaskMgr", "DWORD", "1") == "", "an administrator can write a policy value")
	_check(not OSState.can_launch_app("taskmgr"), "the policy blocks Task Manager")
	_check(OSState.registry_set(OSState.TASK_MANAGER_POLICY, "DisableTaskMgr", "DWORD", "0") == "", "the policy can be cleared")
	_check(OSState.can_launch_app("taskmgr"), "clearing the policy allows Task Manager again")
	_check(OSState.registry_set(OSState.REG_EXPLORER, "NoDesktopIcons", "DWORD", "1") == "" and not OSState.desktop_icons_visible, "the icon policy hides desktop icons")
	OSState.registry_set(OSState.REG_EXPLORER, "NoDesktopIcons", "DWORD", "0")
	_check(OSState.desktop_icons_visible, "clearing the icon policy shows them again")
	_check(OSState.registry_set(OSState.TASK_MANAGER_POLICY, "DisableTaskMgr", "DWORD", "not-a-number") != "", "a DWORD value must be numeric")
	_check(OSState.registry_values(OSState.REG_SERVICES + "\\VantaVPN").has("Start"), "service startup values live in the registry")

	# --- Partitions ---------------------------------------------------------
	_check(OSState.disk_unallocated("Disk 2") > 400.0, "the spare disk reports its unallocated space")
	var created := OSState.create_volume("Disk 2", "F", "LAB", 64.0)
	_check(created == "", "a volume can be formatted from unallocated space")
	_check(not OSState.volume_by_id("F:").is_empty(), "the new volume is registered")
	_check(OSState.disk_unallocated("Disk 2") < 420.0, "the partition map shrinks the free space")
	_check(not OSState.resolve("/Volumes/F").is_empty(), "the new volume is mounted under a folder")
	_check(not OSState.create_volume("Disk 2", "F", "DUP", 8.0).is_empty(), "a drive letter cannot be reused")

	# --- Adapter configuration ---------------------------------------------
	_check(not OSState.set_interface_address("Ethernet", "300.1.1.1", "255.255.255.0", "").is_empty(), "an invalid address is refused")
	_check(OSState.set_interface_address("Ethernet", "10.20.4.99", "255.255.255.0", "10.20.4.1") == "", "a valid address is accepted")
	_check(OSState.local_ip == "10.20.4.99", "the machine address follows the adapter")
	_check(OSState.set_interface_address("Ethernet", "10.20.4.17", "255.255.255.0", "10.20.4.1") == "", "the address can be restored")
	_check(OSState.set_interface_dns("Ethernet", "1.1.1.1") == "" and OSState.dns_servers == "1.1.1.1", "DNS follows the adapter")
	OSState.set_interface_dns("Ethernet", "10.20.0.10, 10.20.0.11")
	_check(OSState.set_interface_dhcp("Ethernet", true) == "" and OSState.local_ip == "10.20.4.17", "DHCP restores the leased address")
	_check(OSState.flush_dns() > 0, "the DNS cache can be flushed")

	# --- Remote machines are separate computers -----------------------------
	var target_ip := ""
	for raw in OSState.machines():
		var machine: Dictionary = raw
		if bool(machine["online"]) and String(machine["protocol"]) != "":
			target_ip = String(machine["ip"])
			break
	if target_ip == "":
		OSState.set_machine_power("10.20.4.1", true)
		target_ip = "10.20.4.1"
	_check(target_ip != "" and String(OSState.machine_state(target_ip)["protocol"]) != "", "a remote host exposes a shell")
	if target_ip != "":
		var local_password := String(OSState.account_by_name("svc_backup").get("password", ""))
		var remote_accounts := OSState.remote_accounts(target_ip)
		_check(not remote_accounts.is_empty(), "the remote host has its own accounts")
		var remote_name := String((remote_accounts[0] as Dictionary)["name"])
		_check(OSState.remote_set_password(target_ip, remote_name, "Remote#12345") == "", "a remote password can be reset")
		_check(String(OSState.account_by_name("svc_backup").get("password", "")) == local_password, "the local account password is untouched")
		var local_default := String(OSState.account_by_name("Administrator").get("password", ""))
		OSState.set_account_password("Administrator", "LocalReset#1")
		_check(String((OSState.remote_accounts(target_ip)[0] as Dictionary)["password"]) == "Remote#12345", "a local reset does not touch the remote account")
		OSState.set_account_password("Administrator", local_default)
		var remote_login := OSState.remote_attempt_logon(target_ip, remote_name, "Remote#12345")
		_check(bool(remote_login.get("ok", false)), "the remote account signs in with its own password")
		_check(OSState.remote_write_file(target_ip, "/tmp/remote-only.txt", "only here"), "the remote file system accepts a write")
		_check(OSState.remote_read_file(target_ip, "/tmp/remote-only.txt") == "only here", "the remote file is readable there")
		_check(OSState.resolve("/tmp/remote-only.txt").is_empty(), "the local file system does not gain the remote file")
		_check(not OSState.remote_log_lines(target_ip).is_empty(), "the remote host keeps its own session log")
		var desktop_window = main.windows.open("rdp", {"ip": target_ip})
		_check(desktop_window != null, "the remote desktop opens on a signed-in host")
		if desktop_window != null and desktop_window.content != null:
			await get_tree().process_frame
			_check(desktop_window.content._root.get_child_count() > 0, "the remote desktop builds its own surface")
			main.windows.close(desktop_window)
			await get_tree().process_frame
		OSState.disconnect_machine(target_ip, true)

	# --- Event correlation --------------------------------------------------
	OSState.log_event("Security", 4656, "Warning", OSState.machine_name, "Correlation probe one.")
	OSState.log_event("Security", 4656, "Warning", OSState.machine_name, "Correlation probe two.")
	var incident_ids: Array = []
	for raw in OSState.correlation_incidents():
		incident_ids.append(String((raw as Dictionary)["id"]))
	_check(incident_ids.has("denials") or incident_ids.has("bruteforce"), "related events correlate into one incident")

	# --- The remote desktop app --------------------------------------------
	var remote_window = main.windows.open("rdp")
	_check(remote_window != null, "Remote Desktop opens as a machine picker")
	if remote_window != null:
		main.windows.close(remote_window)
		await get_tree().process_frame

	# --- The new state survives a save --------------------------------------
	var payload: Dictionary = OSState._payload()
	_check(payload.has("accounts") and payload.has("events") and payload.has("interfaces") and payload.has("machines") and payload.has("acl"), "the new subsystems are part of the save payload")
	_check(payload.has("services") and payload.has("registry") and payload.has("logons") and payload.has("remote_sessions") and payload.has("process_runtime"), "authentication, registry and lifecycle state are saved")
	_check(OSState.save_game(), "the session saves with the new state")

	# --- Play modes share one simulation ------------------------------------
	_check(OSState.is_normal(), "a session loaded from the main save runs in Normal Mode")
	_check(_app_by_name("Learning Guide").is_empty(), "Normal Mode does not install the Learning Guide")
	_check(OSState.save_path_for("normal") != OSState.save_path_for("learning") and OSState.save_path_for("learning") != OSState.save_path_for("sandbox"), "every mode owns a separate save file")
	_check(OSState.can("read", "/Documents/Clients", "helpdesk"), "Normal Mode answers permissions from the account")
	_check(OSState.create_sandbox_host("outside-sandbox", "Lab", "", "", "") != "", "machines cannot be created outside Sandbox Mode")

	main.windows.close_all()
	await get_tree().process_frame
	OSState.start_session({"name": "Test Analyst", "role": "SOC Analyst", "mode": "learning"})
	await get_tree().process_frame
	_check(OSState.is_learning(), "the session starts in Learning Mode")
	_check(not _app_by_name("Learning Guide").is_empty(), "Learning Mode installs the Learning Guide")
	_check(OSState.learning_lessons().size() >= 6, "the guide ships with lessons")
	var max_objectives := 0
	for raw_lesson in LearningCatalog.lessons():
		max_objectives = maxi(max_objectives, ((raw_lesson as Dictionary)["learn"] as Array).size())
	_check(max_objectives <= 4, "every lesson keeps its learning objectives to four or fewer")
	_check(not OSState.can("write", "/Documents/Clients", "svc_backup"), "Learning Mode enforces the same ACLs as Normal Mode")
	_check(OSState.learning_hint_level("process_investigation", 0) == 0, "hints begin hidden")
	var first_hint := OSState.learning_reveal_hint("process_investigation", 0)
	_check(first_hint != "", "a hint can be requested one at a time")
	_check(OSState.learning_hint_level("process_investigation", 0) == 1, "the revealed hint is remembered")
	var guide_window = main.windows.open("learning")
	_check(guide_window != null, "the Learning Guide opens in Learning Mode")
	if guide_window != null and guide_window.content != null:
		await get_tree().process_frame
		_check(guide_window.content._side.get_child_count() > 0, "the guide builds its lesson list and reference")
		var raw_steps: Array = (LearningCatalog.lesson("process_investigation")["steps"] as Array)
		var later_card: Control = guide_window.content._step_card("process_investigation", 1, raw_steps[1], false, false)
		var later_detail := false
		for node in later_card.find_children("*", "Label", true, false):
			if String((node as Label).text) == String((raw_steps[1] as Dictionary)["detail"]):
				later_detail = true
		_check(not later_detail, "steps the player has not reached keep their instructions collapsed")
		later_card.queue_free()
		var current_card: Control = guide_window.content._step_card("process_investigation", 0, raw_steps[0], false, true)
		var current_detail := false
		for node in current_card.find_children("*", "Label", true, false):
			if String((node as Label).text) == String((raw_steps[0] as Dictionary)["detail"]):
				current_detail = true
		_check(current_detail, "the current step shows its instructions")
		current_card.queue_free()
	OSState.learning_start_lesson("process_investigation")
	OSState.note_app_opened("taskmgr")
	OSState.note_process_inspected(2964)
	OSState.end_process(2964)
	OSState.learning_sync()
	var lesson_progress: Dictionary = OSState.learning_progress("process_investigation")
	_check(int(lesson_progress["percent"]) == 100, "real machine actions complete the lesson's steps")
	var after_action: Dictionary = OSState.learning_report("process_investigation")
	_check(not after_action.is_empty() and not (after_action["behind"] as Array).is_empty(), "finishing a lesson writes an after-action report")
	_check(int(after_action.get("hints", 0)) == 1, "the report records how much help the attempt needed")
	var lock := LockScreen.new()
	add_child(lock)
	lock.setup(false)
	await get_tree().process_frame
	var real_password := String(OSState.account_by_name(OSState.session_user()).get("password", ""))
	lock._entry.text = "definitely-wrong"
	lock._attempt()
	lock._entry.text = "definitely-wrong"
	lock._attempt()
	var lock_hint := String(lock._hint.text)
	_check(real_password != "" and not lock_hint.contains(real_password), "the lock screen never prints the real password")
	_check(lock_hint.to_lower().contains("hint"), "a second failed sign-in offers a non-spoiling hint in Learning Mode")
	lock.queue_free()
	await get_tree().process_frame
	if guide_window != null and is_instance_valid(guide_window):
		main.windows.close(guide_window)
		await get_tree().process_frame
	main.launch("learning")
	await get_tree().process_frame
	var reopened_guide := false
	for open_window in main.windows.get_windows():
		if is_instance_valid(open_window) and String(open_window.app_id) == "learning":
			reopened_guide = true
	_check(reopened_guide, "the Learning Guide reopens after it was closed")
	main.windows.close_all()
	await get_tree().process_frame
	_check(OSState.save_game(), "a Learning Mode session saves")
	_check(OSState.mode_has_save("learning") and not OSState.mode_has_save("sandbox"), "the learning save stays in its own file")

	# --- Sandbox freedom and snapshots --------------------------------------
	OSState.start_session({"name": "Test Analyst", "role": "SOC Analyst", "mode": "sandbox"})
	await get_tree().process_frame
	_check(OSState.is_sandbox(), "the session starts in Sandbox Mode")
	_check(_app_by_name("Learning Guide").is_empty(), "Sandbox does not install the Learning Guide")
	_check(OSState.can("admin") and OSState.can("write", "/Program Files"), "Sandbox grants full administrative rights")
	_check(OSState.create_sandbox_host("lab-host-01", "Lab", "Ubuntu 24.04 LTS", "10.20.4.0/24", "") == "", "sandbox can add a machine")
	var lab_host: Dictionary = OSState.host_by_name("lab-host-01")
	_check(not lab_host.is_empty() and OSState.is_custom_host(String(lab_host.get("ip", ""))), "the new machine joins the asset list")
	var lab_ip := String(lab_host.get("ip", ""))
	if lab_ip != "":
		_check(not OSState.remote_accounts(lab_ip).is_empty(), "a new machine seeds its own accounts")
		_check(OSState.remote_write_file(lab_ip, "/tmp/lab.txt", "lab"), "a new machine has its own file system")
		_check(OSState.resolve("/tmp/lab.txt").is_empty(), "the new machine is not the local workstation")
		_check(OSState.remove_sandbox_host(lab_ip) and OSState.host_by_name("lab-host-01").is_empty(), "sandbox can remove a machine again")
	OSState.registry_set(OSState.TASK_MANAGER_POLICY, "DisableTaskMgr", "DWORD", "1")
	_check(OSState.can_launch_app("taskmgr"), "a policy cannot lock the sandbox out of its own tools")
	OSState.registry_delete(OSState.TASK_MANAGER_POLICY, "DisableTaskMgr")
	_check(not OSState.shift_over(), "Sandbox has no shift to end")
	var snapshot_id := OSState.create_sandbox_snapshot("before the probe")
	_check(snapshot_id != "", "a sandbox snapshot can be created")
	_check(OSState.sandbox_snapshots().size() == 1, "the snapshot is listed")
	OSState.add_account("sandbox_probe", "Probe", "Standard")
	_check(not OSState.account_by_name("sandbox_probe").is_empty(), "the sandbox can create accounts")
	_check(OSState.restore_sandbox_snapshot(snapshot_id), "a snapshot can be restored")
	_check(OSState.account_by_name("sandbox_probe").is_empty(), "restoring removes changes made after the snapshot")
	_check(OSState.is_sandbox(), "restoring stays in Sandbox Mode")
	OSState.delete_sandbox_snapshot(snapshot_id)
	_check(OSState.sandbox_snapshots().is_empty(), "snapshots can be deleted")
	OSState.reset_sandbox()
	await get_tree().process_frame
	_check(OSState.is_sandbox() and OSState.account_by_name("sandbox_probe").is_empty(), "reset starts a clean sandbox")
	var settings_window = main.windows.open("settings")
	_check(settings_window != null, "Settings opens")
	if settings_window != null and settings_window.content != null:
		await get_tree().process_frame
		settings_window.content._show("mode")
		await get_tree().process_frame
		_check(settings_window.content._content.get_child_count() > 0, "the play-mode page builds")
		main.windows.close(settings_window)
		await get_tree().process_frame
	var menu = load("res://src/shell/menu.tscn").instantiate()
	add_child(menu)
	await get_tree().process_frame
	menu.show_page("new")
	await get_tree().process_frame
	_check(menu.body.get_child_count() > 0, "the launcher builds the new-session page with mode choices")
	var mode_cards := 0
	var selected_cards := 0
	var rails := 0
	for card in menu.body.find_children("ModeCard_*", "Button", true, false):
		mode_cards += 1
		var button := card as Button
		var box := button.get_theme_stylebox("normal") as StyleBoxFlat
		if button.flat:
			selected_cards = 99
		elif box != null and box.border_width_left >= 2:
			selected_cards += 1
		if button.find_children("ModeSelected", "Panel", true, false).size() > 0:
			rails += 1
	_check(mode_cards == 3 and selected_cards == 1, "the mode picker draws a highlight on exactly the selected card")
	_check(rails == 0, "the mode cards carry no decorative line above the title")
	menu.queue_free()
	await get_tree().process_frame

	# --- Regressions the software-rendered capture sheet exposed -------------
	var desk_captions := 0
	if main.desktop_icons != null:
		for node in main.desktop_icons.get_children():
			if not (node is DesktopIcon):
				continue
			for group in node.get_children():
				for child in group.get_children():
					if child is Label and (child as Label).text != "" and (child as Label).size.y > 4.0:
						desk_captions += 1
	_check(desk_captions >= 1, "desktop shortcuts show their captions")
	var search_style := main.search_box.get_theme_stylebox("normal") as StyleBoxFlat
	_check(search_style != null and search_style.content_margin_top >= 4.0, "the Start search field pads its text instead of clipping it")
	# Focus changes must reuse taskbar entries: rebuilding them dropped keyboard
	# focus and hover mid-click.
	main.windows.open("soc")
	await get_tree().process_frame
	var reused: Button = null
	for node in main.running_box.get_children():
		if node is Button and node.find_children("TaskbarIndicator", "Panel", true, false).size() > 0:
			reused = node as Button
			break
	main._refresh_taskbar()
	await get_tree().process_frame
	_check(reused != null and is_instance_valid(reused) and reused.get_parent() == main.running_box, "refreshing the taskbar reuses its buttons")
	for stale in main.windows.get_windows():
		if String(stale.app_id) == "explorer":
			main.windows.close(stale)
	await get_tree().process_frame
	var alt_one := InputEventKey.new()
	alt_one.keycode = KEY_1
	alt_one.alt_pressed = true
	alt_one.pressed = true
	main._input(alt_one)
	await get_tree().process_frame
	var opened_explorer := false
	for win in main.windows.get_windows():
		if String(win.app_id) == "explorer":
			opened_explorer = true
	_check(opened_explorer, "Alt + 1 opens the first pinned app")

	# --- Content pipeline ----------------------------------------------------
	_check(LearningCatalog.lessons().size() >= 6, "lessons load from content/lessons.json")
	_check(not LearningCatalog.apps().is_empty() and not LearningCatalog.glossary().is_empty(), "reference content loads from content/")
	var unknown_checks := 0
	for raw_lesson in LearningCatalog.lessons():
		for raw_step in ((raw_lesson as Dictionary).get("steps", []) as Array):
			if not OSState.LEARNING_CHECK_IDS.has(String((raw_step as Dictionary).get("check", ""))):
				unknown_checks += 1
	_check(unknown_checks == 0, "every lesson step names a check the engine implements")

	# --- Lesson baseline and restart ----------------------------------------
	OSState.discard_save()
	OSState.session_ready = false
	OSState.enter_game_mode("learning")
	await get_tree().process_frame
	OSState.learning_start_lesson("process_investigation")
	_check(OSState.learning_has_baseline("process_investigation"), "starting a lesson captures a machine baseline")
	OSState.make_folder("/Documents", "LessonProbe")
	_check(not OSState.resolve("/Documents/LessonProbe").is_empty(), "the probe folder was created")
	var probe_steps: Dictionary = OSState.learning.get("steps", {})
	probe_steps["process_investigation"] = [0]
	OSState.learning["steps"] = probe_steps
	_check(OSState.learning_restart("process_investigation"), "a lesson can be restarted from its baseline")
	_check(OSState.resolve("/Documents/LessonProbe").is_empty(), "restarting a lesson rewinds the files it changed")
	var restarted_steps: Array = (OSState.learning.get("steps", {}) as Dictionary).get("process_investigation", [])
	_check(restarted_steps.is_empty(), "restarting a lesson clears its completed steps")
	_check(not OSState.learning_has_baseline("" ) and OSState.learning_restart("") == false, "restart refuses an unknown lesson")

	# --- Snapshot export and import -----------------------------------------
	OSState.enter_game_mode("sandbox")
	await get_tree().process_frame
	var snap_id := OSState.create_sandbox_snapshot("Capture sheet")
	var export_path := OSState.export_sandbox_snapshot(snap_id)
	_check(snap_id != "" and export_path != "" and FileAccess.file_exists(export_path), "sandbox snapshots export to a file")
	var imported := OSState.import_sandbox_snapshot(export_path)
	_check(imported != "", "an exported snapshot imports back")
	var imported_label := ""
	for raw in OSState.sandbox_snapshots():
		if String((raw as Dictionary).get("id", "")) == imported:
			imported_label = String((raw as Dictionary).get("label", ""))
	_check(imported_label.contains("(imported)"), "an imported snapshot is marked as imported")
	OSState.delete_sandbox_snapshot(snap_id)
	OSState.delete_sandbox_snapshot(imported)
	OSState.enter_game_mode("normal")

	# --- Every registered application builds ---------------------------------
	# `learning` is opened in Learning Mode below, which is the only mode that
	# grants it.
	var app_ids: Array = ["explorer", "soc", "casefile", "cloud", "settings", "notes", "calc", "photos", "archive", "terminal", "taskmgr", "compmgmt", "rdp", "mail", "portal", "taskboard", "chat", "netscan", "packets", "vulnscan", "logs", "hashes", "report", "career", "pdf", "browser", "viewer"]
	var dead_apps: Array = []
	for raw_id in app_ids:
		var app_id := String(raw_id)
		# A mode-gated app is a permission decision, not a dead window.
		if not OSState.can_launch_app(app_id):
			continue
		var opened = main.windows.open(app_id)
		if opened == null or opened.content == null:
			dead_apps.append(app_id)
			continue
		main.windows.close(opened)
	await get_tree().process_frame
	_check(dead_apps.is_empty(), "every registered app builds a window")
	if not dead_apps.is_empty():
		print("apps that did not open: " + str(dead_apps))

	# --- Task Board takes real clicks ---------------------------------------
	var board = main.windows.open("taskboard")
	for i in range(4):
		await get_tree().process_frame
	_check(board != null and board.content != null, "the task board opens")
	if board != null and board.content != null:
		var rows: Array = []
		for node in board.content.find_children("*", "Button", true, false):
			var b := node as Button
			if b.has_meta("task_id"):
				rows.append(b)
		_check(rows.size() >= 2, "the board lists task rows")
		if rows.size() >= 2:
			var before := String(board.content._selected)
			await _click_now(main, (rows[1] as Button).get_global_rect().get_center())
			var picked := String(board.content._selected)
			_check(picked != before, "clicking a task row selects it")
			var fresh: Array = []
			for node in board.content.find_children("*", "Button", true, false):
				var b := node as Button
				if b.has_meta("task_id") and String(b.get_meta("task_id")) != picked:
					fresh.append(b)
			_check(not fresh.is_empty(), "the list still holds its other rows after a selection")
			if not fresh.is_empty():
				var rect := (fresh[0] as Button).get_global_rect()
				await _click_now(main, Vector2(rect.end.x - 24.0, rect.get_center().y))
				_check(String(board.content._selected) == String((fresh[0] as Button).get_meta("task_id")), "a click on the row's right-hand side selects it too")
		main.windows.close(board)

	# --- Case File: four views, a hypothesis written from the view ----------
	var casefile = main.windows.open("casefile")
	for i in range(4):
		await get_tree().process_frame
	_check(casefile != null and casefile.content != null, "the case file opens")
	if casefile != null and casefile.content != null:
		var app = casefile.content
		var tabs: Array = []
		for node in app.find_children("*", "Button", true, false):
			var b := node as Button
			if b.has_meta("tab"):
				tabs.append(String(b.get_meta("tab")))
		_check(tabs.size() == 6, "the case file has six views")
		var timeline_tab: Button = app._tab_button("timeline")
		await _click_now(main, timeline_tab.get_global_rect().get_center())
		_check(String(app._tab) == "timeline", "the timeline tab opens")
		var timeline_labels := 0
		for node in app.find_children("*", "Label", true, false):
			if String((node as Label).text).contains("EVENTS"):
				timeline_labels += 1
		_check(timeline_labels == 1, "the timeline reports its rows")
		var hypotheses_tab: Button = app._tab_button("hypotheses")
		await _click_now(main, hypotheses_tab.get_global_rect().get_center())
		_check(String(app._tab) == "hypotheses", "the hypotheses tab opens")
		_check(app._note_input != null and app._add_button != null, "the hypotheses view offers an input and an Add button")
		if app._note_input != null and app._add_button != null:
			var before_notes := OSState.case_hypotheses().size()
			app._note_input.text = "The beacon followed the invoice lure"
			await _click_now(main, app._add_button.get_global_rect().get_center())
			for i in range(2):
				await get_tree().process_frame
			_check(OSState.case_hypotheses().size() == before_notes + 1, "Add records a hypothesis from the view")
			var confirm: Button = app._hypothesis_action("Confirmed")
			_check(confirm != null, "a hypothesis offers its status actions")
			if confirm != null:
				await _click_now(main, confirm.get_global_rect().get_center())
				for i in range(2):
					await get_tree().process_frame
				var notes := OSState.case_hypotheses()
				_check(not notes.is_empty() and String(notes[0]["status"]) == "Confirmed", "Confirm changes the saved hypothesis")
		main.windows.close(casefile)
	await get_tree().process_frame

	# --- Domain, policy and the Network view --------------------------------
	var console = main.windows.open("compmgmt")
	for i in range(4):
		await get_tree().process_frame
	_check(console != null and console.content != null, "computer management opens")
	if console != null and console.content != null:
		var cm = console.content
		cm.show_page("domain")
		await get_tree().process_frame
		var domain_text := false
		for node in cm.find_children("*", "Label", true, false):
			if String((node as Label).text).contains("Domain groups"):
				domain_text = true
		_check(domain_text, "the domain page lists its groups")
		cm.show_page("gpo")
		await get_tree().process_frame
		var toggle: Button = null
		for node in cm.find_children("*", "Button", true, false):
			var b := node as Button
			if b.text == "Disable" or b.text == "Enable":
				toggle = b
				break
		_check(toggle != null, "a policy offers its enable toggle")
		if toggle != null:
			var policy_before := bool((OSState.group_policies[0] as Dictionary)["enabled"])
			await _click_now(main, toggle.get_global_rect().get_center())
			await get_tree().process_frame
			_check(bool((OSState.group_policies[0] as Dictionary)["enabled"]) != policy_before, "the toggle changes the policy state")
		main.windows.close(console)
		await get_tree().process_frame
	# The Explorer Network view opens a share through the permission engine.
	var share_target := ""
	for raw in OSState.share_rows():
		if String((raw as Dictionary)["name"]) == "Public":
			share_target = String((raw as Dictionary)["unc"])
	var explorer_net = main.windows.open("explorer")
	for i in range(3):
		await get_tree().process_frame
	if explorer_net != null and explorer_net.content != null:
		var ex = explorer_net.content
		ex._open_network()
		await get_tree().process_frame
		_check(ex._network and ex._grid.get_child_count() > 0, "the Explorer Network view lists the shares")
		ex._open_share(share_target)
		await get_tree().process_frame
		_check(ex._share == share_target and ex._grid.get_child_count() > 0, "a share opens and lists its files")
		main.windows.close(explorer_net)
		await get_tree().process_frame
	# net use and net share read and write the same state.
	var term_net = load("res://src/apps/terminal.gd").new()
	add_child(term_net)
	await get_tree().process_frame
	var shares_out: Dictionary = term_net._net(["share"])
	_check(not (shares_out["out"] as Array).is_empty(), "net share lists the published shares")
	var use_out: Dictionary = term_net._net(["use"])
	_check(not (use_out["out"] as Array).is_empty(), "net use lists the mapped drives")
	var map_out: Dictionary = term_net._net(["use", "Z:", share_target])
	_check(String(map_out["err"]) == "" and OSState.drive_mappings.size() >= 1, "net use maps a share")
	OSState.unmap_drive("Z:")
	term_net.queue_free()

	# --- The first-day card can be dismissed --------------------------------
	OSState.reopen_induction()
	main._show_induction_if_needed()
	await get_tree().process_frame
	var card = main.induction
	_check(card != null and card.visible, "the first-day card can be shown")
	_check(main.onboarding_card == null or not main.onboarding_card.visible, "the first-day card leaves the induction card's buttons reachable")
	if card != null and card.visible:
		await _click_now(main, (card._footer as Button).get_global_rect().get_center())
		_check(not card.visible and OSState.induction_dismissed, "Continue working closes the first-day card")

	# --- Window chrome and headers fit --------------------------------------
	_check(float(main.IDLE_LOCK_SECONDS) >= 600.0, "the idle lock does not interrupt ordinary reading")
	var netscan = main.windows.open("netscan")
	for i in range(4):
		await get_tree().process_frame
	var scan_text := ""
	var scan_right := 0.0
	if netscan != null and netscan.content != null:
		for node in netscan.content.find_children("*", "Button", true, false):
			var b := node as Button
			if String(b.text).strip_edges() == "Scan":
				scan_text = String(b.text)
				scan_right = b.get_global_rect().end.x
		_check(scan_text != "", "the network scanner offers its Scan button")
		var content_right: float = (netscan.content as Control).get_global_rect().end.x
		_check(content_right >= scan_right - 0.5, "the Scan button fits inside the window instead of clipping")
		if content_right < scan_right - 0.5:
			print("scan right=%.1f content right=%.1f window width=%.1f" % [scan_right, content_right, netscan.size.x])
		main.windows.close(netscan)

	# --- A Learning save belongs to Learning --------------------------------
	OSState.enter_game_mode("learning")
	await get_tree().process_frame
	var guide = main.windows.open("learning")
	_check(guide != null and guide.content != null, "the learning guide builds in Learning Mode")
	if guide != null:
		main.windows.close(guide)
	await get_tree().process_frame
	OSState.save_game()
	_check(not OSState.save_info("learning").is_empty(), "a Learning save is recognised as a Learning save")
	_check(OSState.save_problem("learning") == "", "the launcher does not call the Learning save unmatched")
	OSState.enter_game_mode("normal")
	await get_tree().process_frame

	# --- Report review ------------------------------------------------------
	# A delivered report is scored from the state, not from its wording.
	OSState._report_submitted = true
	var report_win = main.windows.open("report")
	await get_tree().process_frame
	var review_found := false
	if report_win != null:
		for node in report_win.find_children("*", "Label", true, false):
			if (node as Label).text == "Quality review":
				review_found = true
	_check(review_found, "a delivered report shows its quality review")
	if report_win != null:
		main.windows.close(report_win)
	OSState._report_submitted = false
	await get_tree().process_frame

	# --- Shift end explains itself -----------------------------------------
	var summary := ShiftSummary.new()
	add_child(summary)
	summary.setup()
	await get_tree().process_frame
	_check(summary.find_children("*", "Label", true, false).size() >= 4, "the end of a shift reports what it produced")
	_check(summary.is_in_group("modal"), "the shift summary blocks the desktop behind it")
	var next_day_found := false
	for node in summary.find_children("*", "Button", true, false):
		if (node as Button).text.begins_with("Start day"):
			next_day_found = true
	_check(next_day_found, "the shift summary offers the next day")
	_check(not OSState.begin_next_day(), "the next day cannot start before the shift ends")
	summary.queue_free()

	var long_icon := DesktopIcon.new()
	long_icon.setup("assessment_checklist.txt", "file", Color.WHITE, 34)
	add_child(long_icon)
	await get_tree().process_frame
	var caption := ""
	for node in long_icon.find_children("*", "Label", true, false):
		caption = (node as Label).text
	# A file name has no spaces, so the break has to fall on a separator: either
	# the first line ends in "_" or the whole caption ends in an ellipsis.
	var first_line := caption.split("\n")[0]
	_check(first_line.ends_with("_") or caption.ends_with("…"), "a long desktop caption breaks at a separator, not mid-word")
	_check(caption.contains("checklist"), "the caption keeps the readable part of the name")
	_check(long_icon.tooltip_text == "assessment_checklist.txt", "the full name stays available on the tooltip")
	long_icon.queue_free()

	print("FAILS=" + str(fails))
	get_tree().quit()
