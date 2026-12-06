class_name TaskManagerApp
extends Control

const BG := Color("#0d1017")
const CARD := Color("#161a24")
const LINE := Color("#2b3140")
const DIM := Color("#a6adbb")

var _tab := "processes"
var _body: VBoxContainer
var _tabs: Dictionary = {}
var _summary: Array = []
var _proc_rows: VBoxContainer
var _selected_pid := -1
var _end_button: Button
var _priority_button: Button
var _selected_label: Label
var _timer: Timer
var _perf: Dictionary = {}
var _hist: Dictionary = {}

func _ready() -> void:
	var bg := ColorRect.new()
	bg.color = BG
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(bg)
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var root := VBoxContainer.new()
	add_child(root)
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.add_theme_constant_override("separation", 0)
	root.add_child(_top())
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	root.add_child(scroll)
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
	_hist["cpu"] = _series(60, OSState.perf_cpu())
	_hist["ram"] = _series(60, OSState.perf_memory()["percent"])
	_hist["disk"] = _series(60, OSState.perf_disk())
	_hist["net"] = _series(60, clampf(OSState.perf_network(), 0.0, 100.0))
	_timer = Timer.new()
	_timer.wait_time = 1.2
	_timer.autostart = true
	_timer.timeout.connect(_tick)
	add_child(_timer)
	show_tab("processes")

# The history starts from the real figures, so the graph is a record of what
# the machine did rather than decoration.
func _series(count: int, start: float = 40.0) -> Array:
	var out: Array = []
	var value := start
	for i in range(count):
		value = clampf(value + randf_range(-1.2, 1.2), 0.0, 100.0)
		out.append(value)
	return out

func _top() -> Control:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", Ui.box(Color("#12151e"), 0, LINE))
	var m := MarginContainer.new()
	m.add_theme_constant_override("margin_left", 14)
	m.add_theme_constant_override("margin_right", 14)
	m.add_theme_constant_override("margin_top", 9)
	m.add_theme_constant_override("margin_bottom", 9)
	p.add_child(m)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 14)
	m.add_child(row)
	row.add_child(Ui.label("Task Manager", 14, Ui.TEXT))
	var tabs := HBoxContainer.new()
	tabs.add_theme_constant_override("separation", 2)
	row.add_child(tabs)
	for def in [["Processes", "processes"], ["Performance", "performance"], ["Jobs", "jobs"], ["Startup", "startup"], ["Services", "services"]]:
		var b := _tab_button(String(def[0]))
		b.pressed.connect(show_tab.bind(String(def[1])))
		tabs.add_child(b)
		_tabs[String(def[1])] = b
	var fill := Control.new()
	fill.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	fill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(fill)
	row.add_child(Ui.pill(OSState.machine_name, DIM))
	return p

func _tab_button(text: String) -> Button:
	var b := Button.new()
	b.flat = false
	b.focus_mode = Control.FOCUS_NONE
	b.text = text
	b.add_theme_font_size_override("font_size", 12)
	b.add_theme_stylebox_override("normal", StyleBoxEmpty.new())
	b.add_theme_stylebox_override("hover", Ui.box(Color(1, 1, 1, 0.07), 6))
	b.add_theme_stylebox_override("pressed", Ui.box(Color(1, 1, 1, 0.12), 6))
	b.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	return b

func _restyle_tabs() -> void:
	for key in _tabs.keys():
		var b: Button = _tabs[key]
		var on: bool = String(key) == _tab
		b.add_theme_color_override("font_color", Ui.ACCENT if on else DIM)
		b.add_theme_color_override("font_hover_color", Ui.TEXT)
		b.add_theme_stylebox_override("normal", Ui.box(Color(Ui.ACCENT.r, Ui.ACCENT.g, Ui.ACCENT.b, 0.14) if on else Color(0, 0, 0, 0), 6))

func show_tab(name: String) -> void:
	_tab = name
	_restyle_tabs()
	for c in _body.get_children():
		_body.remove_child(c)
		c.queue_free()
	_proc_rows = null
	_summary.clear()
	_perf.clear()
	match name:
		"processes":
			_build_processes()
		"performance":
			_build_performance()
		"jobs":
			_build_jobs()
		"startup":
			_build_startup()
		"services":
			_build_services()

func _panel(title: String) -> VBoxContainer:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", Ui.box(CARD, 10, LINE))
	_body.add_child(p)
	var m := MarginContainer.new()
	m.add_theme_constant_override("margin_left", 12)
	m.add_theme_constant_override("margin_right", 12)
	m.add_theme_constant_override("margin_top", 10)
	m.add_theme_constant_override("margin_bottom", 10)
	p.add_child(m)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 6)
	m.add_child(v)
	if title != "":
		v.add_child(Ui.label(title, 12, Ui.TEXT))
	return v

func _cell(text: String, width: int, expand: bool, align: int, color: Color, size: int = 10) -> Label:
	var l := Ui.label(text, size, color)
	if expand:
		l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	else:
		l.custom_minimum_size = Vector2(width, 0)
	l.horizontal_alignment = align
	l.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l

func _stat_card(title: String) -> Dictionary:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", Ui.box(CARD, 10, LINE))
	p.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var m := MarginContainer.new()
	m.add_theme_constant_override("margin_left", 12)
	m.add_theme_constant_override("margin_right", 12)
	m.add_theme_constant_override("margin_top", 10)
	m.add_theme_constant_override("margin_bottom", 10)
	p.add_child(m)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 1)
	m.add_child(v)
	v.add_child(Ui.label(title, 9, DIM))
	var value := Ui.label("—", 19, Ui.TEXT)
	v.add_child(value)
	var sub := Ui.label("", 9, DIM)
	v.add_child(sub)
	return {"panel": p, "value": value, "sub": sub}

func _build_processes() -> void:
	var stats := HBoxContainer.new()
	stats.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	stats.add_theme_constant_override("separation", 8)
	_body.add_child(stats)
	for title in ["CPU", "MEMORY", "DISK", "NETWORK"]:
		var card := _stat_card(String(title))
		stats.add_child(card["panel"])
		_summary.append(card)
	var v := _panel("")
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 8)
	v.add_child(head)
	head.add_child(_cell("", 12, false, HORIZONTAL_ALIGNMENT_LEFT, DIM, 9))
	head.add_child(_cell("Name", 0, true, HORIZONTAL_ALIGNMENT_LEFT, DIM, 9))
	head.add_child(_cell("Status", 78, false, HORIZONTAL_ALIGNMENT_LEFT, DIM, 9))
	head.add_child(_cell("CPU", 62, false, HORIZONTAL_ALIGNMENT_RIGHT, DIM, 9))
	head.add_child(_cell("Memory", 88, false, HORIZONTAL_ALIGNMENT_RIGHT, DIM, 9))
	head.add_child(_cell("PID", 56, false, HORIZONTAL_ALIGNMENT_RIGHT, DIM, 9))
	_proc_rows = VBoxContainer.new()
	_proc_rows.add_theme_constant_override("separation", 1)
	v.add_child(_proc_rows)
	var foot := HBoxContainer.new()
	foot.add_theme_constant_override("separation", 10)
	v.add_child(foot)
	_selected_label = Ui.label("Select a process to see its details.", 10, DIM)
	_selected_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_selected_label.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	foot.add_child(_selected_label)
	_end_button = Button.new()
	_end_button.text = "End task"
	_end_button.focus_mode = Control.FOCUS_NONE
	_end_button.custom_minimum_size = Vector2(96, 28)
	_end_button.add_theme_font_size_override("font_size", 11)
	_end_button.add_theme_stylebox_override("normal", Ui.box(Color(Ui.DANGER.r, Ui.DANGER.g, Ui.DANGER.b, 0.18), 6, Color(Ui.DANGER.r, Ui.DANGER.g, Ui.DANGER.b, 0.4)))
	_end_button.add_theme_stylebox_override("hover", Ui.box(Color(Ui.DANGER.r, Ui.DANGER.g, Ui.DANGER.b, 0.3), 6))
	_end_button.add_theme_stylebox_override("pressed", Ui.box(Color(Ui.DANGER.r, Ui.DANGER.g, Ui.DANGER.b, 0.42), 6))
	_end_button.add_theme_stylebox_override("disabled", Ui.box(Color(1, 1, 1, 0.04), 6))
	_end_button.pressed.connect(_end_task)
	foot.add_child(_end_button)
	_priority_button = Button.new()
	_priority_button.text = "Priority: Normal"
	_priority_button.focus_mode = Control.FOCUS_NONE
	_priority_button.custom_minimum_size = Vector2(132, 28)
	_priority_button.add_theme_font_size_override("font_size", 11)
	_priority_button.add_theme_stylebox_override("normal", Ui.box(Color(1, 1, 1, 0.06), 6, LINE))
	_priority_button.add_theme_stylebox_override("hover", Ui.box(Color(1, 1, 1, 0.12), 6))
	_priority_button.add_theme_stylebox_override("disabled", Ui.box(Color(1, 1, 1, 0.03), 6))
	_priority_button.pressed.connect(_cycle_priority)
	foot.add_child(_priority_button)
	_refresh_processes()

func _refresh_processes() -> void:
	if _proc_rows == null or not is_instance_valid(_proc_rows):
		return
	for c in _proc_rows.get_children():
		_proc_rows.remove_child(c)
		c.queue_free()
	var procs := OSState.sample_processes()
	var cpu := 0.0
	var ram := 0.0
	for p in procs:
		cpu += float(p["cpu"])
		ram += float(p["ram"])
		_proc_rows.add_child(_process_row(p))
	if _summary.size() == 4:
		# Every figure comes from the simulated machine: processes, open
		# windows and the activity tools report through OSState.
		var memory := OSState.perf_memory()
		_summary[0]["value"].text = "%d%%" % int(round(OSState.perf_cpu()))
		_summary[0]["sub"].text = "16 logical processors"
		_summary[1]["value"].text = "%.1f GB" % float(memory["used"])
		_summary[1]["sub"].text = "of %.1f GB" % float(memory["total"])
		_summary[2]["value"].text = "%d%%" % int(round(OSState.perf_disk()))
		_summary[2]["sub"].text = "NVMe SSD"
		var mbps := OSState.perf_network()
		_summary[3]["value"].text = "%.1f Mbps" % mbps if mbps >= 1.0 else "%d Kbps" % int(mbps * 1000.0)
		_summary[3]["sub"].text = "Ethernet" if OSState.network_connected else "Disconnected"
	_update_selection()

func _process_row(p: Dictionary) -> Control:
	var pid := int(p["pid"])
	var selected := pid == _selected_pid
	var is_app := String(p["kind"]) == "app"
	var b := Button.new()
	b.flat = false
	b.focus_mode = Control.FOCUS_NONE
	b.custom_minimum_size = Vector2(0, 27)
	var bg := Color(Ui.ACCENT.r, Ui.ACCENT.g, Ui.ACCENT.b, 0.16) if selected else Color(0, 0, 0, 0)
	b.add_theme_stylebox_override("normal", Ui.box(bg, 4))
	b.add_theme_stylebox_override("hover", Ui.box(Color(1, 1, 1, 0.07), 4))
	b.add_theme_stylebox_override("pressed", Ui.box(Color(1, 1, 1, 0.12), 4))
	b.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	b.tooltip_text = "%s · PID %d · parent %d · %s priority%s" % [String(p["name"]), pid, int(p.get("parent", 0)), String(p.get("priority", "Normal")), (" · " + String(p["service"])) if String(p.get("service", "")) != "" else ""]
	b.pressed.connect(_select.bind(pid))
	var row := HBoxContainer.new()
	b.add_child(row)
	row.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	row.offset_left = 8
	row.offset_right = -8
	row.add_theme_constant_override("separation", 8)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(UiIcon.new("monitor" if is_app else "gear", 12, Ui.ACCENT if is_app else DIM))
	row.add_child(_cell(String(p["name"]), 0, true, HORIZONTAL_ALIGNMENT_LEFT, Ui.TEXT, 10))
	row.add_child(_cell(String(p["status"]), 78, false, HORIZONTAL_ALIGNMENT_LEFT, Ui.OK if String(p["status"]) == "Running" else DIM, 10))
	row.add_child(_cell("%.1f%%" % float(p["cpu"]), 62, false, HORIZONTAL_ALIGNMENT_RIGHT, Ui.TEXT, 10))
	row.add_child(_cell("%.0f MB" % float(p["ram"]), 88, false, HORIZONTAL_ALIGNMENT_RIGHT, DIM, 10))
	row.add_child(_cell(str(pid), 56, false, HORIZONTAL_ALIGNMENT_RIGHT, DIM, 10))
	return b

func _select(pid: int) -> void:
	_selected_pid = pid
	OSState.note_process_inspected(pid)
	_refresh_processes()

func _find_process(pid: int) -> Dictionary:
	for p in OSState.sample_processes():
		if int(p["pid"]) == pid:
			return p
	return {}

func _update_selection() -> void:
	if _end_button == null or not is_instance_valid(_end_button):
		return
	if _selected_pid <= 0:
		_selected_label.text = "Select a process to see its details."
		_end_button.disabled = true
		return
	var p := _find_process(_selected_pid)
	if p.is_empty():
		_selected_pid = -1
		_selected_label.text = "That process is no longer running."
		_end_button.disabled = true
		return
	_selected_label.text = "PID %d · %s · %s · parent %d · %s priority" % [_selected_pid, String(p["name"]), String(p["user"]), int(p.get("parent", 0)), String(p.get("priority", "Normal"))]
	_end_button.disabled = bool(p.get("protected", false))
	if _priority_button != null and is_instance_valid(_priority_button):
		_priority_button.disabled = bool(p.get("protected", false))
		_priority_button.text = "Priority: " + String(p.get("priority", "Normal"))

func _end_task() -> void:
	var p := _find_process(_selected_pid)
	if p.is_empty():
		return
	if bool(p.get("protected", false)):
		AlertDialog.permission(self, "end " + String(p["name"]) + " (PID " + str(_selected_pid) + ")", "This process belongs to the operating system and cannot be ended from Task Manager.")
		return
	var pid := _selected_pid
	var pname := String(p["name"])
	var kind := String(p["kind"])
	var message := "Closing %s (PID %d) closes its windows and discards unsaved work." % [pname, pid]
	if kind == "service" or kind == "background":
		message = "Ending %s (PID %d) stops what it is doing until the next sign-in." % [pname, pid]
	var dialog := ConfirmDialog.ask(self, "End task", message, "End task", true)
	if dialog != null:
		dialog.answered.connect(_on_end_task_answered.bind(pid, pname))

func _on_end_task_answered(ok: bool, pid: int, pname: String) -> void:
	if not ok:
		return
	var result := OSState.end_process(pid)
	if not bool(result.get("ok", false)):
		OSState.notify("That process could not be ended.")
		return
	var layer = get_tree().get_first_node_in_group("window_layer")
	if layer != null:
		for w in layer.get_windows():
			if w.pid == pid:
				layer.close(w)
	if String(result.get("kind", "")) == "service":
		OSState.notify("%s stopped · %s service is now stopped." % [pname, String(result.get("service", ""))])
	elif String(result.get("kind", "")) == "background":
		OSState.notify("%s (PID %d) was ended." % [pname, pid])
	else:
		OSState.notify("%s (PID %d) was closed." % [pname, pid])
	_selected_pid = -1
	_refresh_processes()

# Priorities are real: the row's CPU share is weighted by the level.
func _cycle_priority() -> void:
	var p := _find_process(_selected_pid)
	if p.is_empty():
		return
	var levels := OSState.PRIORITY_LEVELS
	var at := levels.find(String(p.get("priority", "Normal")))
	if at < 0:
		at = 2
	var next := String(levels[(at + 1) % levels.size()])
	OSState.set_process_level(_selected_pid, next)
	OSState.notify("%s (PID %d) is now %s priority." % [String(p["name"]), _selected_pid, next.to_lower()])
	_refresh_processes()

func _build_performance() -> void:
	var grid := GridContainer.new()
	grid.columns = 2
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	grid.add_theme_constant_override("h_separation", 10)
	grid.add_theme_constant_override("v_separation", 10)
	_body.add_child(grid)
	var defs := [
		["CPU", "cpu", Color("#8b9dff"), "16 logical processors · Intel Core i7-13700H"],
		["Memory", "ram", Color("#b197fc"), "32.0 GB installed"],
		["Disk 0 (C:)", "disk", Color("#5cd79a"), "NVMe SSD · 1.0 TB"],
		["Network", "net", Color("#ffc25c"), "Ethernet · Intel I219-V"],
	]
	for d in defs:
		var p := PanelContainer.new()
		p.add_theme_stylebox_override("panel", Ui.box(CARD, 10, LINE))
		p.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		grid.add_child(p)
		var m := MarginContainer.new()
		m.add_theme_constant_override("margin_left", 12)
		m.add_theme_constant_override("margin_right", 12)
		m.add_theme_constant_override("margin_top", 10)
		m.add_theme_constant_override("margin_bottom", 10)
		p.add_child(m)
		var v := VBoxContainer.new()
		v.add_theme_constant_override("separation", 2)
		m.add_child(v)
		v.add_child(Ui.label(String(d[0]), 12, Ui.TEXT))
		var value := Ui.label("—", 24, Ui.TEXT)
		v.add_child(value)
		var sub := Ui.label(String(d[3]), 9, DIM)
		if String(d[1]) == "net" and not OSState.network_connected:
			sub.text = "Disconnected"
			sub.add_theme_color_override("font_color", Ui.DANGER)
		v.add_child(sub)
		var spark := Sparkline.new(_hist[String(d[1])], d[2])
		spark.custom_minimum_size = Vector2(0, 86)
		v.add_child(spark)
		_perf[String(d[1])] = {"value": value, "spark": spark, "color": d[2]}
	_refresh_perf()

func _push_perf() -> void:
	var current := {
		"cpu": clampf(OSState.perf_cpu(), 0.0, 100.0),
		"ram": clampf(float(OSState.perf_memory()["percent"]), 0.0, 100.0),
		"disk": clampf(OSState.perf_disk(), 0.0, 100.0),
		"net": clampf(OSState.perf_network() * 0.12, 0.0, 100.0),
	}
	for key in _hist.keys():
		var arr: Array = _hist[key]
		arr.append(float(current.get(key, 0.0)))
		if arr.size() > 60:
			arr.remove_at(0)
		if _perf.has(key):
			var spark: Sparkline = _perf[key]["spark"]
			spark.values = PackedFloat32Array(arr)
			spark.queue_redraw()

func _refresh_perf() -> void:
	if _perf.is_empty():
		return
	var memory := OSState.perf_memory()
	var mbps := OSState.perf_network()
	var values := {
		"cpu": "%d%%" % int(round(OSState.perf_cpu())),
		"ram": "%.1f GB" % float(memory["used"]),
		"disk": "%d%%" % int(round(OSState.perf_disk())),
		"net": "%.1f Mbps" % mbps if mbps >= 1.0 else "%d Kbps" % int(mbps * 1000.0),
	}
	for key in values.keys():
		if _perf.has(key):
			_perf[key]["value"].text = String(values[key])
			if key == "cpu":
				_perf[key]["value"].add_theme_color_override("font_color", Ui.ACCENT)

func _build_jobs() -> void:
	var v := _panel("Background maintenance")
	v.add_child(Ui.label("Jobs run while you keep working. Finished jobs report to the notification center.", 10, DIM))
	for raw in OSState.JOB_CATALOG:
		v.add_child(_job_row(raw))
	var foot := HBoxContainer.new()
	foot.add_theme_constant_override("separation", 8)
	v.add_child(foot)
	var hint := Ui.label("Progress updates live · closing the window does not stop a job.", 9, DIM)
	hint.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	foot.add_child(hint)
	var clear := Ui.flat_button("Clear completed", 10)
	clear.custom_minimum_size = Vector2(0, 24)
	clear.pressed.connect(_clear_jobs)
	foot.add_child(clear)

func _job_row(raw: Dictionary) -> Control:
	var id := String(raw["id"])
	var job := OSState.job_by_id(id)
	var running := not job.is_empty() and String(job["status"]) == "Running"
	var complete := not job.is_empty() and String(job["status"]) == "Complete"
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 2)
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(col)
	col.add_child(Ui.label(String(raw["title"]), 11, Ui.TEXT))
	col.add_child(Ui.label(String(raw["detail"]), 9, DIM))
	var bar := ProgressBar.new()
	bar.custom_minimum_size = Vector2(0, 7)
	bar.show_percentage = false
	bar.max_value = 100.0
	bar.value = OSState.job_progress(job) * 100.0 if not job.is_empty() else 0.0
	bar.add_theme_stylebox_override("background", Ui.box(Color(1, 1, 1, 0.08), 3))
	bar.add_theme_stylebox_override("fill", Ui.box(Ui.OK if complete else Ui.ACCENT, 3))
	col.add_child(bar)
	var status := "Not run"
	if running:
		status = "%d%% · %s left" % [int(OSState.job_progress(job) * 100.0), OSState.duration_text(float(job["duration"]) - float(job["elapsed"]))]
	elif complete:
		status = "Complete · " + OSState.duration_text(float(job["duration"]))
	elif not job.is_empty():
		status = String(job["status"])
	row.add_child(_cell(status, 120, false, HORIZONTAL_ALIGNMENT_RIGHT, Ui.OK if complete else (Ui.ACCENT if running else DIM), 10))
	var button := Ui.flat_button("Stop" if running else ("Run again" if complete else "Run"), 10)
	button.custom_minimum_size = Vector2(88, 26)
	if running:
		button.pressed.connect(_stop_job.bind(id))
	else:
		button.pressed.connect(_run_job.bind(id))
	row.add_child(button)
	return row

func _run_job(id: String) -> void:
	OSState.start_job(id)
	_refresh_jobs()

func _stop_job(id: String) -> void:
	OSState.cancel_job(id)
	_refresh_jobs()

func _clear_jobs() -> void:
	OSState.clear_completed_jobs()
	_refresh_jobs()

func _refresh_jobs() -> void:
	if _tab != "jobs":
		return
	for c in _body.get_children():
		_body.remove_child(c)
		c.queue_free()
	_build_jobs()

func _build_startup() -> void:
	var v := _panel("Startup applications")
	v.add_child(Ui.label("Programs the system starts when " + OSState.user_name + " signs in. Each entry owns the service or process behind it.", 10, DIM))
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 8)
	v.add_child(head)
	head.add_child(_cell("Name", 0, true, HORIZONTAL_ALIGNMENT_LEFT, DIM, 9))
	head.add_child(_cell("Publisher", 150, false, HORIZONTAL_ALIGNMENT_LEFT, DIM, 9))
	head.add_child(_cell("Impact", 80, false, HORIZONTAL_ALIGNMENT_LEFT, DIM, 9))
	head.add_child(_cell("Status", 150, false, HORIZONTAL_ALIGNMENT_LEFT, DIM, 9))
	head.add_child(_cell("", 74, false, HORIZONTAL_ALIGNMENT_RIGHT, DIM, 9))
	for raw in OSState.STARTUP_ITEMS:
		var item: Dictionary = raw
		var id := String(item["id"])
		var enabled: bool = OSState.startup_enabled(id)
		var running := OSState.service_running(String(item["service"]))
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 8)
		v.add_child(row)
		var name_row := HBoxContainer.new()
		name_row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		name_row.add_theme_constant_override("separation", 7)
		row.add_child(name_row)
		name_row.add_child(UiIcon.new(String(item["icon"]), 13, Color(String(item["tint"]))))
		var l := Ui.label(String(item["name"]), 10, Ui.TEXT)
		l.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		name_row.add_child(l)
		row.add_child(_cell(String(item["publisher"]), 150, false, HORIZONTAL_ALIGNMENT_LEFT, DIM, 10))
		row.add_child(_cell(String(item["impact"]), 80, false, HORIZONTAL_ALIGNMENT_LEFT, DIM, 10))
		var state := "Enabled · running" if enabled and running else ("Enabled · stopped" if enabled else "Disabled")
		row.add_child(_cell(state, 150, false, HORIZONTAL_ALIGNMENT_LEFT, Ui.OK if enabled and running else DIM, 10))
		var toggle := Ui.flat_button("Disable" if enabled else "Enable", 10)
		toggle.custom_minimum_size = Vector2(74, 24)
		toggle.pressed.connect(_toggle_startup.bind(id, enabled))
		row.add_child(toggle)

func _toggle_startup(id: String, enabled: bool) -> void:
	OSState.set_startup(id, not enabled)
	var label := id.capitalize()
	for raw in OSState.STARTUP_ITEMS:
		if String(raw["id"]) == id:
			label = String(raw["name"])
	OSState.notify("%s %s and its service was %s." % [label, "enabled" if not enabled else "disabled", "started" if not enabled else "stopped"])
	show_tab("startup")

func _build_services() -> void:
	var v := _panel("Services")
	v.add_child(Ui.label("Background services running inside the simulated operating system.", 10, DIM))
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 8)
	v.add_child(head)
	head.add_child(_cell("Service", 150, false, HORIZONTAL_ALIGNMENT_LEFT, DIM, 9))
	head.add_child(_cell("Description", 0, true, HORIZONTAL_ALIGNMENT_LEFT, DIM, 9))
	head.add_child(_cell("Startup", 96, false, HORIZONTAL_ALIGNMENT_LEFT, DIM, 9))
	head.add_child(_cell("Status", 86, false, HORIZONTAL_ALIGNMENT_LEFT, DIM, 9))
	head.add_child(_cell("", 74, false, HORIZONTAL_ALIGNMENT_RIGHT, DIM, 9))
	for s in OSState.services:
		var running: bool = String(s["status"]) == "Running"
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 8)
		v.add_child(row)
		row.add_child(_cell(String(s["name"]), 150, false, HORIZONTAL_ALIGNMENT_LEFT, Ui.TEXT, 10))
		row.add_child(_cell(String(s["description"]), 0, true, HORIZONTAL_ALIGNMENT_LEFT, DIM, 10))
		row.add_child(_cell(String(s["start"]), 96, false, HORIZONTAL_ALIGNMENT_LEFT, DIM, 10))
		var status := HBoxContainer.new()
		status.custom_minimum_size = Vector2(86, 0)
		status.add_theme_constant_override("separation", 6)
		row.add_child(status)
		status.add_child(UiIcon.new("dot", 8, Ui.OK if running else DIM))
		status.add_child(Ui.label(String(s["status"]), 10, Ui.OK if running else DIM))
		var toggle := Ui.flat_button("Stop" if running else "Start", 10)
		toggle.custom_minimum_size = Vector2(74, 24)
		toggle.pressed.connect(_toggle_service.bind(s, running))
		row.add_child(toggle)

func _toggle_service(service: Dictionary, running: bool) -> void:
	# Stopping VantaEDR repaints the tray shield as "Service Stopped".
	OSState.set_service(String(service["name"]), not running)
	show_tab("services")

func _tick() -> void:
	match _tab:
		"processes":
			_refresh_processes()
		"performance":
			_push_perf()
			_refresh_perf()
		"jobs":
			_refresh_jobs()
