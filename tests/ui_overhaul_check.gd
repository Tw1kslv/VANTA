extends Node

var fails := 0

func _check(ok: bool, label: String) -> void:
	print(("PASS " if ok else "FAIL ") + label)
	if not ok:
		fails += 1

func _find_grid(node: Node):
	if node is GridContainer:
		return node
	for c in node.get_children():
		var hit = _find_grid(c)
		if hit != null:
			return hit
	return null

func _ready() -> void:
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
	var overlay := false
	var underline := false
	for node in main.running_box.get_children():
		if not (node is Button):
			continue
		var b := node as Button
		if b.text != "":
			labelled = true
		var normal := b.get_theme_stylebox("normal")
		if normal is StyleBoxFlat and (normal as StyleBoxFlat).bg_color.a >= 0.1:
			overlay = true
		for mark in b.find_children("*", "Panel", true, false):
			if absf((mark as Control).offset_top + 7.0) < 0.1:
				underline = true
	_check(not labelled, "taskbar icons carry no app text")
	_check(overlay and underline, "taskbar spotlights focus and underlines background apps")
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
	var ratios := {}
	for node in soc_app.find_children("*", "ColorRect", true, false):
		var bar := node as ColorRect
		if bar.get_parent() is Panel and bar.anchor_right > 0.0 and bar.anchor_right < 1.0:
			ratios[snappedf(bar.anchor_right, 0.01)] = true
	_check(ratios.size() >= 4, "country bars are proportional")
	soc_app.queue_free()
	var tw = main.windows.open("terminal")
	if tw != null:
		tw.content.run("ls")
		await get_tree().process_frame
		var painted: Array = tw.content._log.get_children()
		_check(painted.size() > 0 and painted[painted.size() - 1] is RichTextLabel, "terminal colours its output")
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
	main._set_start(false)
	await get_tree().process_frame
	_check(main.power_menu != null and main.power_menu.item_count == 5, "power menu offers lock, sleep, sign out and shut down")
	_check(main.power_menu.get_item_text(0) == "Lock" and main.power_menu.get_item_text(4) == "Shut down", "power menu labels")
	main._set_start(true)
	await get_tree().process_frame
	main._on_power()
	await get_tree().process_frame
	_check(main.start_menu.visible and main._start_open, "power button keeps the start menu open")
	_check(main.power_menu.visible, "power button opens the flyout")
	main._on_power()
	await get_tree().process_frame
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
	print("FAILS=" + str(fails))
	get_tree().quit()
