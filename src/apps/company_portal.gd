class_name CompanyPortalApp
extends Control

const BG := Color("#0a1120")
const CARD := Color("#0f1828")
const LINE := Color("#1d2a41")
const DIM := Color("#8494b0")

var _content: VBoxContainer

func _ready() -> void:
	OSState._build_mission()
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
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	root.add_child(scroll)
	var m := MarginContainer.new()
	m.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	m.add_theme_constant_override("margin_left", 16)
	m.add_theme_constant_override("margin_right", 16)
	m.add_theme_constant_override("margin_top", 14)
	m.add_theme_constant_override("margin_bottom", 14)
	scroll.add_child(m)
	_content = VBoxContainer.new()
	_content.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_content.add_theme_constant_override("separation", 10)
	m.add_child(_content)
	_build()

func _header() -> Control:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", Ui.box(Color("#0b1322"), 0, LINE))
	var m := MarginContainer.new()
	m.add_theme_constant_override("margin_left", 16)
	m.add_theme_constant_override("margin_right", 16)
	m.add_theme_constant_override("margin_top", 9)
	m.add_theme_constant_override("margin_bottom", 9)
	p.add_child(m)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	m.add_child(row)
	row.add_child(UiIcon.new("shield", 16, Ui.ACCENT))
	row.add_child(Ui.label(OSState.company, 14, Ui.TEXT))
	var fill := Control.new()
	fill.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	fill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(fill)
	row.add_child(Ui.pill("Employee portal", DIM))
	return p

func _panel(parent: Container, title: String) -> VBoxContainer:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", Ui.box(CARD, 10, LINE))
	p.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	parent.add_child(p)
	var m := MarginContainer.new()
	m.add_theme_constant_override("margin_left", 14)
	m.add_theme_constant_override("margin_right", 14)
	m.add_theme_constant_override("margin_top", 12)
	m.add_theme_constant_override("margin_bottom", 12)
	p.add_child(m)
	var v := VBoxContainer.new()
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.add_theme_constant_override("separation", 8)
	m.add_child(v)
	if title != "":
		v.add_child(Ui.label(title, 12, Ui.TEXT))
	return v

func _build() -> void:
	_profile_card(_content)
	var columns := HBoxContainer.new()
	columns.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	columns.add_theme_constant_override("separation", 10)
	_content.add_child(columns)
	var left := VBoxContainer.new()
	left.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	left.add_theme_constant_override("separation", 10)
	columns.add_child(left)
	var right := VBoxContainer.new()
	right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right.add_theme_constant_override("separation", 10)
	columns.add_child(right)
	_assignment_card(left)
	_announcements_card(right)
	_performance_card(left)
	_directory_card(right)

func _profile_card(parent: Container) -> void:
	var v := _panel(parent, "")
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	v.add_child(row)
	row.add_child(UiIcon.new("user", 46, Ui.ACCENT))
	var who := VBoxContainer.new()
	who.add_theme_constant_override("separation", 1)
	row.add_child(who)
	who.add_child(Ui.label(OSState.user_name, 16, Ui.TEXT))
	who.add_child(Ui.label(OSState.user_role + " · " + OSState.company, 11, Ui.TEXT_DIM))
	who.add_child(Ui.label(OSState.email + " · badge VSA-0421", 10, Ui.TEXT_FAINT))
	var fill := Control.new()
	fill.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(fill)
	var stats := HBoxContainer.new()
	stats.add_theme_constant_override("separation", 8)
	row.add_child(stats)
	stats.add_child(Ui.pill(str(OSState.unread_mail()) + " unread mail", Ui.ACCENT))
	stats.add_child(Ui.pill(String(OSState.performance["rating"]), Ui.OK))

func _assignment_card(parent: Container) -> void:
	var v := _panel(parent, "Current assignment")
	var title := Ui.label(String(OSState.project["client"]) + " · " + String(OSState.project["title"]), 13, Ui.TEXT)
	title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v.add_child(title)
	var meta := HBoxContainer.new()
	meta.add_theme_constant_override("separation", 6)
	v.add_child(meta)
	meta.add_child(Ui.pill(String(OSState.project["id"]), DIM))
	meta.add_child(Ui.pill(String(OSState.project["difficulty"]), Ui.ACCENT))
	meta.add_child(Ui.pill("due " + String(OSState.project["deadline"]), DIM))
	var track := PanelContainer.new()
	track.add_theme_stylebox_override("panel", Ui.box(Color(1, 1, 1, 0.07), 3))
	track.custom_minimum_size = Vector2(0, 6)
	v.add_child(track)
	var bar := ColorRect.new()
	bar.color = Ui.OK
	bar.anchor_right = OSState.mission_progress()
	bar.anchor_bottom = 1.0
	track.add_child(bar)
	var counts := OSState.mission_counts()
	v.add_child(Ui.label("%d%% of objectives complete · %d of %d backed by evidence" % [int(OSState.mission_progress() * 100.0), int(counts["done"]), int(counts["total"])], 10, DIM))
	var evidence := HBoxContainer.new()
	evidence.add_theme_constant_override("separation", 6)
	v.add_child(evidence)
	evidence.add_child(Ui.pill(str(int(counts["evidence"])) + " evidence items", DIM))
	evidence.add_child(Ui.pill("%d of %d findings reviewed" % [OSState.reviewed_count(), OSState.vulnerabilities.size()], DIM))
	var actions := HBoxContainer.new()
	actions.add_theme_constant_override("separation", 8)
	v.add_child(actions)
	actions.add_child(_button("Open task board", _open.bind("taskboard")))
	actions.add_child(_button("Open report", _open.bind("report")))

func _button(text: String, callback: Callable) -> Button:
	var b := Button.new()
	b.text = text
	b.focus_mode = Control.FOCUS_NONE
	b.custom_minimum_size = Vector2(0, 28)
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.add_theme_font_size_override("font_size", 11)
	b.add_theme_stylebox_override("normal", Ui.box(Color(Ui.ACCENT.r, Ui.ACCENT.g, Ui.ACCENT.b, 0.16), 6, Color(Ui.ACCENT.r, Ui.ACCENT.g, Ui.ACCENT.b, 0.36)))
	b.add_theme_stylebox_override("hover", Ui.box(Color(Ui.ACCENT.r, Ui.ACCENT.g, Ui.ACCENT.b, 0.28), 6))
	b.add_theme_stylebox_override("pressed", Ui.box(Color(Ui.ACCENT.r, Ui.ACCENT.g, Ui.ACCENT.b, 0.4), 6))
	b.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	b.pressed.connect(callback)
	return b

func _open(app_id: String) -> void:
	var layer = get_tree().get_first_node_in_group("window_layer")
	if layer != null:
		layer.open(app_id)

func _announcements_card(parent: Container) -> void:
	var v := _panel(parent, "Announcements")
	for a in OSState.announcements:
		v.add_child(Ui.label(String(a["title"]), 12, Ui.TEXT))
		v.add_child(Ui.label(String(a["author"]) + " · " + String(a["when"]), 9, Ui.TEXT_FAINT))
		var body := Ui.label(String(a["body"]), 10, Ui.TEXT_DIM)
		body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		v.add_child(body)
		v.add_child(Ui.gap(4))

func _performance_card(parent: Container) -> void:
	var v := _panel(parent, "Performance")
	var rows := [
		["Review rating", String(OSState.performance["rating"])],
		["Assessments delivered", str(int(OSState.performance["completed"]))],
		["Delivered on time", str(int(OSState.performance["on_time"])) + "%"],
		["Current streak", String(OSState.performance["streak"])],
		["Latest review", String(OSState.performance["reviews"])],
	]
	for r in rows:
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 10)
		v.add_child(row)
		var k := Ui.label(String(r[0]), 11, Ui.TEXT_DIM)
		k.custom_minimum_size = Vector2(170, 0)
		row.add_child(k)
		var value := Ui.label(String(r[1]), 11, Ui.TEXT)
		value.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		value.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		row.add_child(value)

func _directory_card(parent: Container) -> void:
	var v := _panel(parent, "Team directory")
	var people: Array = OSState.employees.duplicate()
	people.append({"name": OSState.user_name, "role": OSState.user_role, "team": "Offensive Security", "status": "Online"})
	for person in people:
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 8)
		v.add_child(row)
		row.add_child(UiIcon.new("user", 16, DIM))
		var who := VBoxContainer.new()
		who.add_theme_constant_override("separation", -2)
		who.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(who)
		who.add_child(Ui.label(String(person["name"]) + " · " + String(person["role"]), 10, Ui.TEXT))
		who.add_child(Ui.label(String(person["team"]), 9, Ui.TEXT_FAINT))
		var status := String(person["status"])
		var color := Ui.OK if status == "Online" else DIM
		var dot := UiIcon.new("dot", 7, color)
		dot.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		row.add_child(dot)
		var l := Ui.label(status, 9, color)
		l.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		row.add_child(l)
