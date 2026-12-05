class_name NotificationCenter
extends Panel

const DIM := Color("#a6adbb")

var _list: VBoxContainer
var _jobs_box: VBoxContainer
var _jobs_title: HBoxContainer
var _count: Label
var _clear: Button
var _hint: Label
var _timer: Timer

var _job_rows: Dictionary = {}

func _ready() -> void:
	add_to_group("focus_blocker")
	add_theme_stylebox_override("panel", Ui.floating(Color(0.078, 0.084, 0.103, 0.96), 14, Color(1, 1, 1, 0.11), 46))
	mouse_filter = Control.MOUSE_FILTER_STOP
	var margin := MarginContainer.new()
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	margin.add_theme_constant_override("margin_left", 16)
	margin.add_theme_constant_override("margin_right", 16)
	margin.add_theme_constant_override("margin_top", 14)
	margin.add_theme_constant_override("margin_bottom", 14)
	add_child(margin)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 10)
	margin.add_child(v)
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 8)
	v.add_child(head)
	head.add_child(Ui.strong("Notifications", 14, Ui.TEXT))
	_count = Ui.label("", 10, DIM)
	_count.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_count.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	head.add_child(_count)
	_clear = Ui.flat_button("Clear all", 11)
	_clear.pressed.connect(_on_clear)
	head.add_child(_clear)
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	v.add_child(scroll)
	_list = VBoxContainer.new()
	_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_list.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_list.add_theme_constant_override("separation", 4)
	scroll.add_child(_list)
	var jobs_head := HBoxContainer.new()
	jobs_head.add_theme_constant_override("separation", 8)
	v.add_child(jobs_head)
	jobs_head.add_child(Ui.label("Background jobs", 11, Ui.TEXT_DIM))
	var jobs_fill := Control.new()
	jobs_fill.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	jobs_fill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	jobs_head.add_child(jobs_fill)
	var taskmgr := Ui.flat_button("Open Task Manager", 10)
	taskmgr.pressed.connect(_open_task_manager)
	jobs_head.add_child(taskmgr)
	_jobs_box = VBoxContainer.new()
	_jobs_box.add_theme_constant_override("separation", 6)
	v.add_child(_jobs_box)
	_hint = Ui.label("", 9, Ui.TEXT_FAINT)
	_hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v.add_child(_hint)
	OSState.notifications_changed.connect(_refresh)
	OSState.jobs_changed.connect(_refresh_jobs)
	_timer = Timer.new()
	_timer.wait_time = 0.25
	_timer.autostart = true
	_timer.timeout.connect(_tick)
	add_child(_timer)
	visible = false
	_refresh()

func _on_clear() -> void:
	OSState.clear_notifications()

func _refresh() -> void:
	if _list == null or not is_instance_valid(_list):
		return
	for c in _list.get_children():
		_list.remove_child(c)
		c.queue_free()
	var total := OSState.notification_log.size()
	_count.text = "%d unread" % OSState.unread_notifications if OSState.unread_notifications > 0 else ("%d logged" % total if total > 0 else "")
	_clear.disabled = total == 0
	if total == 0:
		_list.add_child(Ui.label("No notifications yet.", 11, Ui.TEXT_DIM))
		_list.add_child(Ui.label("Alerts, messages and finished background jobs collect here.", 10, Ui.TEXT_FAINT))
	else:
		for raw in OSState.notification_log:
			if typeof(raw) != TYPE_DICTIONARY:
				continue
			_list.add_child(_notification_row(raw as Dictionary))
	_refresh_jobs()
	_hint.text = "History is kept for this session." if OSState.notifications else "Banners are off in Quick settings · history is still recorded."
	if visible and OSState.unread_notifications > 0:
		OSState.mark_notifications_read.call_deferred()

func _notification_row(note: Dictionary) -> Control:
	var source := String(note.get("source", ""))
	var is_job := source == "Background jobs"
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", Ui.box(Color(1, 1, 1, 0.04), 8, Color(1, 1, 1, 0.05)))
	var m := MarginContainer.new()
	m.add_theme_constant_override("margin_left", 10)
	m.add_theme_constant_override("margin_right", 10)
	m.add_theme_constant_override("margin_top", 8)
	m.add_theme_constant_override("margin_bottom", 8)
	p.add_child(m)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 9)
	m.add_child(row)
	var ic := UiIcon.new("activity" if is_job else "bell", 15, Ui.OK if is_job else Ui.ACCENT)
	ic.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	row.add_child(ic)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 1)
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(col)
	var title := String(note.get("title", ""))
	if title != "":
		var t := Ui.label(title, 11, Ui.TEXT)
		t.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		col.add_child(t)
	var body := Ui.label(String(note.get("body", "")), 10, Ui.TEXT_DIM if title != "" else Ui.TEXT)
	body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	col.add_child(body)
	var meta := Ui.label(_meta_text(note), 9, Ui.TEXT_FAINT)
	col.add_child(meta)
	# Notifications are actionable: each one can be dismissed from the list,
	# and background jobs keep their Stop/Clear row above.
	if not is_job:
		var dismiss := Ui.flat_button("Dismiss", 9)
		dismiss.custom_minimum_size = Vector2(58, 22)
		dismiss.tooltip_text = "Remove this notification"
		dismiss.pressed.connect(_dismiss.bind(int(note.get("id", 0))))
		row.add_child(dismiss)
	return p

func _dismiss(id: int) -> void:
	if id == 0:
		return
	OSState.dismiss_notification(id)

func _meta_text(note: Dictionary) -> String:
	var source := String(note.get("source", ""))
	if source == "":
		source = "VANTA OS"
	return source + " · " + String(note.get("when", ""))

func _refresh_jobs() -> void:
	if _jobs_box == null or not is_instance_valid(_jobs_box):
		return
	for c in _jobs_box.get_children():
		_jobs_box.remove_child(c)
		c.queue_free()
	_job_rows = {}
	if OSState.jobs.is_empty():
		_jobs_box.add_child(Ui.label("No jobs running. Start one from Task Manager.", 10, Ui.TEXT_FAINT))
		return
	for raw in OSState.jobs:
		if typeof(raw) != TYPE_DICTIONARY:
			continue
		var job: Dictionary = raw
		var running := String(job.get("status", "")) == "Running"
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 8)
		_jobs_box.add_child(row)
		var col := VBoxContainer.new()
		col.add_theme_constant_override("separation", 2)
		col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(col)
		col.add_child(Ui.label(String(job.get("title", "Job")), 10, Ui.TEXT if running else Ui.TEXT_DIM))
		var bar := ProgressBar.new()
		bar.custom_minimum_size = Vector2(0, 6)
		bar.show_percentage = false
		bar.max_value = 100.0
		bar.value = OSState.job_progress(job) * 100.0
		bar.add_theme_stylebox_override("background", Ui.box(Color(1, 1, 1, 0.08), 3))
		bar.add_theme_stylebox_override("fill", Ui.box(Ui.ACCENT if running else Ui.OK, 3))
		col.add_child(bar)
		var status := Ui.label(_job_status_text(job), 9, Ui.TEXT_FAINT)
		row.add_child(status)
		var cancel := Ui.flat_button("Stop" if running else "Clear", 9)
		cancel.custom_minimum_size = Vector2(38, 20)
		if running:
			cancel.pressed.connect(_cancel_job.bind(String(job.get("id", ""))))
		else:
			cancel.pressed.connect(_clear_job.bind(String(job.get("id", ""))))
		row.add_child(cancel)
		_job_rows[String(job.get("id", ""))] = {"bar": bar, "status": status, "cancel": cancel}

func _job_status_text(job: Dictionary) -> String:
	var bar := OSState.job_progress(job)
	match String(job.get("status", "")):
		"Running":
			var left := maxf(float(job.get("duration", 1.0)) - float(job.get("elapsed", 0.0)), 0.0)
			return "%d%% · %s left" % [int(bar * 100.0), OSState.duration_text(left)]
		"Cancelled":
			return "Stopped"
		_:
			return "Complete"

func _tick() -> void:
	if not visible:
		return
	if OSState.jobs.is_empty():
		return
	for raw in OSState.jobs:
		if typeof(raw) != TYPE_DICTIONARY:
			continue
		var job: Dictionary = raw
		var id := String(job.get("id", ""))
		if not _job_rows.has(id):
			continue
		var row: Dictionary = _job_rows[id]
		var bar: ProgressBar = row["bar"]
		var status: Label = row["status"]
		if not is_instance_valid(bar):
			continue
		bar.value = OSState.job_progress(job) * 100.0
		status.text = _job_status_text(job)

func _cancel_job(id: String) -> void:
	OSState.cancel_job(id)
	_refresh_jobs()

func _clear_job(id: String) -> void:
	OSState.clear_job(id)

func _open_task_manager() -> void:
	var layer = get_tree().get_first_node_in_group("window_layer")
	if layer == null:
		return
	layer.open("taskmgr")
