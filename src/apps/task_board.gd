class_name TaskBoardApp
extends Control

const BG := Color("#0a1120")
const CARD := Color("#0f1828")
const LINE := Color("#1d2a41")
const DIM := Color("#8494b0")

var _selected := "t1"
var _list: VBoxContainer
var _detail: VBoxContainer
var _progress_label: Label
var _progress_bar: ColorRect

func _ready() -> void:
	OSState._build_company()
	var bg := ColorRect.new()
	bg.color = BG
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(bg)
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var root := VBoxContainer.new()
	add_child(root)
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.add_theme_constant_override("separation", 0)
	root.add_child(_header())
	var body_margin := MarginContainer.new()
	body_margin.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body_margin.add_theme_constant_override("margin_left", 14)
	body_margin.add_theme_constant_override("margin_right", 14)
	body_margin.add_theme_constant_override("margin_top", 12)
	body_margin.add_theme_constant_override("margin_bottom", 12)
	root.add_child(body_margin)
	var body := VBoxContainer.new()
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.add_theme_constant_override("separation", 10)
	body_margin.add_child(body)
	body.add_child(_project_card())
	var mid := HBoxContainer.new()
	mid.size_flags_vertical = Control.SIZE_EXPAND_FILL
	mid.add_theme_constant_override("separation", 10)
	body.add_child(mid)
	var left := PanelContainer.new()
	left.add_theme_stylebox_override("panel", Ui.box(CARD, 10, LINE))
	left.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	mid.add_child(left)
	var lm := MarginContainer.new()
	lm.add_theme_constant_override("margin_left", 10)
	lm.add_theme_constant_override("margin_right", 10)
	lm.add_theme_constant_override("margin_top", 10)
	lm.add_theme_constant_override("margin_bottom", 10)
	left.add_child(lm)
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	lm.add_child(scroll)
	_list = VBoxContainer.new()
	_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_list.add_theme_constant_override("separation", 2)
	scroll.add_child(_list)
	var right := PanelContainer.new()
	right.add_theme_stylebox_override("panel", Ui.box(CARD, 10, LINE))
	right.custom_minimum_size = Vector2(360, 0)
	mid.add_child(right)
	var rm := MarginContainer.new()
	rm.add_theme_constant_override("margin_left", 14)
	rm.add_theme_constant_override("margin_right", 14)
	rm.add_theme_constant_override("margin_top", 12)
	rm.add_theme_constant_override("margin_bottom", 12)
	right.add_child(rm)
	var rscroll := ScrollContainer.new()
	rscroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	rscroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	rm.add_child(rscroll)
	_detail = VBoxContainer.new()
	_detail.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_detail.add_theme_constant_override("separation", 8)
	rscroll.add_child(_detail)
	_refresh()

func _header() -> Control:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", Ui.box(Color("#0b1322"), 0, LINE))
	var m := MarginContainer.new()
	m.add_theme_constant_override("margin_left", 14)
	m.add_theme_constant_override("margin_right", 14)
	m.add_theme_constant_override("margin_top", 9)
	m.add_theme_constant_override("margin_bottom", 9)
	p.add_child(m)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	m.add_child(row)
	row.add_child(UiIcon.new("notes", 14, Ui.ACCENT))
	row.add_child(Ui.label("Task Board", 14, Ui.TEXT))
	var fill := Control.new()
	fill.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	fill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(fill)
	row.add_child(Ui.pill(OSState.company, DIM))
	return p

func _status_color(status: String) -> Color:
	match status:
		"Completed":
			return Ui.OK
		"In progress":
			return Ui.ACCENT
	return DIM

func _project_card() -> Control:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", Ui.box(CARD, 10, LINE))
	var m := MarginContainer.new()
	m.add_theme_constant_override("margin_left", 14)
	m.add_theme_constant_override("margin_right", 14)
	m.add_theme_constant_override("margin_top", 12)
	m.add_theme_constant_override("margin_bottom", 12)
	p.add_child(m)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 4)
	m.add_child(v)
	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 10)
	v.add_child(top)
	var title := Ui.label(String(OSState.project["client"]) + " · " + String(OSState.project["title"]), 14, Ui.TEXT)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(title)
	top.add_child(Ui.pill(String(OSState.project["id"]) + " · " + String(OSState.project["difficulty"]), Ui.ACCENT))
	var meta := Ui.label("Lead " + String(OSState.project["lead"]) + " · deadline " + String(OSState.project["deadline"]) + " · scope: " + String(OSState.project["scope"]), 10, DIM)
	meta.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v.add_child(meta)
	var track := PanelContainer.new()
	track.add_theme_stylebox_override("panel", Ui.box(Color(1, 1, 1, 0.07), 3))
	track.custom_minimum_size = Vector2(0, 6)
	v.add_child(track)
	_progress_bar = ColorRect.new()
	_progress_bar.color = Ui.OK
	_progress_bar.anchor_right = OSState.task_progress()
	_progress_bar.anchor_bottom = 1.0
	track.add_child(_progress_bar)
	_progress_label = Ui.label("", 10, DIM)
	v.add_child(_progress_label)
	return p

func _refresh() -> void:
	var counts := OSState.task_counts()
	if _progress_label != null:
		_progress_label.text = "%d%% complete · %d pending · %d in progress · %d done" % [int(OSState.task_progress() * 100.0), int(counts.get("Pending", 0)), int(counts.get("In progress", 0)), int(counts.get("Completed", 0))]
	if _progress_bar != null:
		_progress_bar.anchor_right = OSState.task_progress()
	for c in _list.get_children():
		_list.remove_child(c)
		c.queue_free()
	var last := ""
	for task in OSState.tasks:
		var status := String(task["status"])
		if status != last:
			last = status
			_list.add_child(Ui.gap(4))
			var label := Ui.label(status.to_upper() + "  ·  " + str(int(counts.get(status, 0))), 9, _status_color(status))
			_list.add_child(label)
		_list.add_child(_row(task))
	_refresh_detail()

func _row(task: Dictionary) -> Button:
	var id := String(task["id"])
	var selected := id == _selected
	var b := Button.new()
	b.flat = true
	b.focus_mode = Control.FOCUS_NONE
	b.custom_minimum_size = Vector2(0, 40)
	b.add_theme_stylebox_override("normal", Ui.box(Color(Ui.ACCENT.r, Ui.ACCENT.g, Ui.ACCENT.b, 0.15) if selected else Color(0, 0, 0, 0), 6))
	b.add_theme_stylebox_override("hover", Ui.box(Color(1, 1, 1, 0.07), 6))
	b.add_theme_stylebox_override("pressed", Ui.box(Color(1, 1, 1, 0.12), 6))
	b.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	b.pressed.connect(_select.bind(id))
	var row := HBoxContainer.new()
	b.add_child(row)
	row.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	row.offset_left = 10
	row.offset_right = -10
	row.add_theme_constant_override("separation", 8)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var dot := UiIcon.new("dot", 8, _status_color(String(task["status"])))
	dot.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(dot)
	var l := Ui.label(String(task["title"]), 11, Ui.TEXT)
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	l.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(l)
	var due := Ui.label(String(task["due"]), 10, DIM)
	due.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(due)
	row.add_child(Ui.pill(String(task["priority"]), Ui.DANGER if String(task["priority"]) == "Critical" else DIM))
	return b

func _select(id: String) -> void:
	_selected = id
	_refresh()

func _refresh_detail() -> void:
	for c in _detail.get_children():
		_detail.remove_child(c)
		c.queue_free()
	var task := {}
	for t in OSState.tasks:
		if String(t["id"]) == _selected:
			task = t
	if task.is_empty():
		_detail.add_child(Ui.label("Select a task", 12, DIM))
		return
	_detail.add_child(Ui.label(String(task["title"]), 16, Ui.TEXT))
	var meta := HBoxContainer.new()
	meta.add_theme_constant_override("separation", 6)
	_detail.add_child(meta)
	meta.add_child(Ui.pill(String(task["status"]), _status_color(String(task["status"]))))
	meta.add_child(Ui.pill(String(task["priority"]), Ui.DANGER if String(task["priority"]) == "Critical" else DIM))
	meta.add_child(Ui.pill("due " + String(task["due"]), DIM))
	var detail := Ui.label(String(task["detail"]), 11, Ui.TEXT_DIM)
	detail.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	detail.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_detail.add_child(detail)
	_detail.add_child(Ui.gap(2))
	_detail.add_child(Ui.label("OBJECTIVES", 9, DIM))
	var objectives: Array = task["objectives"]
	for o in objectives:
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 7)
		_detail.add_child(row)
		row.add_child(UiIcon.new("chev_right" if String(task["status"]) != "Completed" else "dot", 10, _status_color(String(task["status"]))))
		var l := Ui.label(String(o), 11, Ui.TEXT_DIM)
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(l)
	_detail.add_child(Ui.gap(4))
	var actions := HBoxContainer.new()
	actions.add_theme_constant_override("separation", 8)
	_detail.add_child(actions)
	if String(task["status"]) == "Pending":
		actions.add_child(_action("Start work", "In progress"))
	if String(task["status"]) != "Completed":
		actions.add_child(_action("Mark complete", "Completed"))
	else:
		actions.add_child(_action("Reopen", "Pending"))
	_detail.add_child(Ui.dim("Progress is shared with the company portal.", 10))

func _action(text: String, status: String) -> Button:
	var b := Button.new()
	b.text = text
	b.focus_mode = Control.FOCUS_NONE
	b.custom_minimum_size = Vector2(0, 30)
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.add_theme_font_size_override("font_size", 11)
	b.add_theme_stylebox_override("normal", Ui.box(Color(Ui.ACCENT.r, Ui.ACCENT.g, Ui.ACCENT.b, 0.18), 6, Color(Ui.ACCENT.r, Ui.ACCENT.g, Ui.ACCENT.b, 0.38)))
	b.add_theme_stylebox_override("hover", Ui.box(Color(Ui.ACCENT.r, Ui.ACCENT.g, Ui.ACCENT.b, 0.3), 6))
	b.add_theme_stylebox_override("pressed", Ui.box(Color(Ui.ACCENT.r, Ui.ACCENT.g, Ui.ACCENT.b, 0.42), 6))
	b.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	b.pressed.connect(_set_status.bind(status))
	return b

func _set_status(status: String) -> void:
	for t in OSState.tasks:
		if String(t["id"]) == _selected:
			t["status"] = status
			OSState.notify("%s → %s" % [String(t["title"]), status])
	_refresh()
