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
	_check(main.power_menu != null and main.power_menu.item_count == 5, "power menu offers lock, sleep, sign out and shut down")
	_check(main.power_menu.get_item_text(0) == "Lock" and main.power_menu.get_item_text(4) == "Shut down", "power menu labels")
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
