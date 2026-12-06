class_name CalendarFlyout
extends Control

# The clock flyout: a month grid with the simulated date marked, plus the shift
# summary. It belongs to the shell so it sits above the taskbar, not inside it.

const WEEKDAYS := ["M", "T", "W", "T", "F", "S", "S"]
const MONTHS := ["January", "February", "March", "April", "May", "June", "July", "August", "September", "October", "November", "December"]
const MONTH_DAYS := [31, 28, 31, 30, 31, 30, 31, 31, 30, 31, 30, 31]

var _panel: PanelContainer = null
var _month_label: Label = null
var _grid: GridContainer = null
var _footer: Label = null
var _month := 1
var _year := 2026

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	z_index = 520
	var shade := ColorRect.new()
	shade.color = Color(0, 0, 0, 0.001)
	shade.mouse_filter = Control.MOUSE_FILTER_STOP
	shade.gui_input.connect(_on_shade_input)
	add_child(shade)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_panel = PanelContainer.new()
	_panel.add_theme_stylebox_override("panel", Ui.floating(Color(0.078, 0.084, 0.103, 0.985), 12, Color(1, 1, 1, 0.13), 34))
	_panel.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(_panel)
	var margin := MarginContainer.new()
	margin.add_theme_constant_override("margin_left", 14)
	margin.add_theme_constant_override("margin_right", 14)
	margin.add_theme_constant_override("margin_top", 12)
	margin.add_theme_constant_override("margin_bottom", 12)
	margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_panel.add_child(margin)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 8)
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	margin.add_child(v)
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 4)
	head.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_child(head)
	var back := _arrow("chev_left")
	back.pressed.connect(_step.bind(-1))
	head.add_child(back)
	_month_label = Ui.strong("", 13, Ui.TEXT)
	_month_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_month_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_month_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	head.add_child(_month_label)
	var next := _arrow("chev_right")
	next.pressed.connect(_step.bind(1))
	head.add_child(next)
	var week := GridContainer.new()
	week.columns = 7
	week.add_theme_constant_override("h_separation", 2)
	week.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_child(week)
	for name in WEEKDAYS:
		var l := Ui.label(name, 9, Ui.TEXT_FAINT)
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.custom_minimum_size = Vector2(32, 0)
		l.mouse_filter = Control.MOUSE_FILTER_IGNORE
		week.add_child(l)
	_grid = GridContainer.new()
	_grid.columns = 7
	_grid.add_theme_constant_override("h_separation", 2)
	_grid.add_theme_constant_override("v_separation", 2)
	_grid.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_child(_grid)
	var rule := ColorRect.new()
	rule.color = Color(1, 1, 1, 0.08)
	rule.custom_minimum_size = Vector2(0, 1)
	rule.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_child(rule)
	_footer = Ui.label("", 10, Ui.TEXT_DIM)
	_footer.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_footer.custom_minimum_size = Vector2(246, 0)
	_footer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_child(_footer)
	visible = false
	_sync()

func _arrow(kind: String) -> Button:
	var b := Button.new()
	b.flat = false
	b.focus_mode = Control.FOCUS_NONE
	b.custom_minimum_size = Vector2(24, 24)
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	b.add_theme_stylebox_override("normal", StyleBoxEmpty.new())
	b.add_theme_stylebox_override("hover", Ui.box(Color(1, 1, 1, 0.1), 5))
	b.add_theme_stylebox_override("pressed", Ui.box(Color(1, 1, 1, 0.16), 5))
	b.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	var icon := UiIcon.new(kind, 12, Ui.TEXT_DIM)
	icon.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	b.add_child(icon)
	return b

func open(anchor: Control, host: Control) -> void:
	if host == null or anchor == null:
		return
	if _panel == null:
		return
	var now := OSState.sim_datetime()
	_year = int(now["year"])
	_month = int(now["month"])
	_sync()
	visible = true
	_panel.reset_size()
	var need := _panel.get_combined_minimum_size()
	var right := anchor.get_global_rect().position.x + anchor.size.x - host.get_global_rect().position.x
	var bottom := anchor.get_global_rect().position.y - host.get_global_rect().position.y - 10.0
	_panel.position = Vector2(clampf(right - need.x, 6.0, maxf(size.x - need.x - 6.0, 6.0)), maxf(bottom - need.y, 6.0))
	_panel.size = need
	Ui.fade(self, true, 0.98, 1.0)

func close() -> void:
	if _panel != null:
		Ui.fade(self, false, 0.98, 1.0)

func _step(delta: int) -> void:
	_month += delta
	if _month < 1:
		_month = 12
		_year -= 1
	elif _month > 12:
		_month = 1
		_year += 1
	_sync()

func _sync() -> void:
	var now := OSState.sim_datetime()
	var today := int(now["day"]) if int(now["month"]) == _month and int(now["year"]) == _year else -1
	_month_label.text = MONTHS[_month - 1] + " " + str(_year)
	for c in _grid.get_children():
		_grid.remove_child(c)
		c.queue_free()
	var days: int = int(MONTH_DAYS[_month - 1])
	if _month == 2 and (_year % 4 == 0 and (_year % 100 != 0 or _year % 400 == 0)):
		days = 29
	# Monday-first grid: 0 = Monday.
	var first := _weekday_of_first()
	for i in range(first):
		_grid.add_child(_day_cell("", 0))
	for d in range(1, days + 1):
		_grid.add_child(_day_cell(str(d), d if d == today else 0))
	_footer.text = _shift_text()

func _weekday_of_first() -> int:
	var stamp := Time.get_unix_time_from_datetime_dict({"year": _year, "month": _month, "day": 1, "hour": 0, "minute": 0, "second": 0})
	var info := Time.get_datetime_dict_from_unix_time(stamp)
	var weekday := int(info.get("weekday", 0))
	# Godot: 0 = Sunday. Shift to Monday-first.
	return (weekday + 6) % 7

func _day_cell(text: String, today: int) -> Control:
	var p := PanelContainer.new()
	p.custom_minimum_size = Vector2(32, 26)
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if today > 0:
		p.add_theme_stylebox_override("panel", Ui.box(Ui.ACCENT, 6))
		var label := Ui.label(text, 10, Color("#0a0d13"))
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		label.mouse_filter = Control.MOUSE_FILTER_IGNORE
		p.add_child(label)
	else:
		p.add_theme_stylebox_override("panel", Ui.box(Color(0, 0, 0, 0), 6))
		if text != "":
			var label := Ui.label(text, 10, Ui.TEXT_DIM)
			label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
			label.mouse_filter = Control.MOUSE_FILTER_IGNORE
			p.add_child(label)
	return p

func _shift_text() -> String:
	if OSState.shift_over():
		return "Shift over · next sign-in starts a new day"
	return "Shift ends in " + OSState.shift_remaining_text() + " · " + OSState.sim_date_text()

func _on_shade_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed:
		close()

func _input(event: InputEvent) -> void:
	if not visible:
		return
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_ESCAPE:
		close()
		get_viewport().set_input_as_handled()
