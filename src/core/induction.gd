class_name Induction
extends Control

signal launch_app(app_id: String)
signal dismissed

var _steps: VBoxContainer
var _progress: Label
var _title: Label
var _sub: Label
var _footer: Button
var _skip: Button

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var card := Panel.new()
	card.add_theme_stylebox_override("panel", Ui.box(Color(0.075, 0.081, 0.099, 0.985), 14, Color(1, 1, 1, 0.1), 1, 30))
	card.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(card)
	card.anchor_left = 1.0
	card.anchor_right = 1.0
	card.anchor_top = 0.0
	card.anchor_bottom = 0.0
	card.offset_left = -418
	card.offset_right = -16
	card.offset_top = 96
	card.offset_bottom = 624
	var margin := MarginContainer.new()
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	margin.add_theme_constant_override("margin_left", 18)
	margin.add_theme_constant_override("margin_right", 18)
	margin.add_theme_constant_override("margin_top", 16)
	margin.add_theme_constant_override("margin_bottom", 16)
	card.add_child(margin)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 10)
	margin.add_child(v)
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 8)
	v.add_child(head)
	head.add_child(Ui.pill("FIRST DAY", Ui.ACCENT))
	var fill := Control.new()
	fill.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	fill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	head.add_child(fill)
	var close := Ui.flat_button("", 12)
	close.custom_minimum_size = Vector2(26, 22)
	var close_glyph := Ui.icon("close", 12, Ui.TEXT_DIM)
	close_glyph.mouse_filter = Control.MOUSE_FILTER_IGNORE
	close.add_child(close_glyph)
	close.pressed.connect(_on_skip)
	head.add_child(close)
	_title = Ui.label("Welcome to your first shift", 17, Ui.TEXT)
	_title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v.add_child(_title)
	_sub = Ui.label("", 11, Ui.TEXT_DIM)
	_sub.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v.add_child(_sub)
	_progress = Ui.label("", 10, Ui.TEXT_FAINT)
	v.add_child(_progress)
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	v.add_child(scroll)
	_steps = VBoxContainer.new()
	_steps.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_steps.add_theme_constant_override("separation", 6)
	scroll.add_child(_steps)
	var foot := HBoxContainer.new()
	foot.add_theme_constant_override("separation", 8)
	v.add_child(foot)
	_footer = Ui.flat_button("", 11)
	_footer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_footer.custom_minimum_size = Vector2(0, 32)
	_footer.pressed.connect(_on_footer)
	foot.add_child(_footer)
	_skip = Ui.flat_button("Explore on my own", 10)
	_skip.custom_minimum_size = Vector2(150, 32)
	_skip.pressed.connect(_on_skip)
	foot.add_child(_skip)
	OSState.induction_changed.connect(_refresh)
	visible = false
	_refresh()

func show_induction() -> void:
	visible = true
	_refresh()

# "Continue working" is always a real action. It used to be disabled until every
# step was ticked, so the most obvious button on the card did nothing at all.
func _on_footer() -> void:
	OSState.dismiss_induction()
	visible = false
	dismissed.emit()

func _on_skip() -> void:
	OSState.dismiss_induction()
	visible = false
	dismissed.emit()

func _refresh() -> void:
	if _steps == null or not is_instance_valid(_steps):
		return
	for c in _steps.get_children():
		_steps.remove_child(c)
		c.queue_free()
	var done := OSState.induction_progress()
	var total := OSState.induction_total()
	_progress.text = "%d of %d steps complete" % [done, total]
	if OSState.induction_done:
		_sub.text = "Induction complete. You know where the work lives on this workstation."
		_footer.text = "Start working"
		_footer.add_theme_color_override("font_color", Ui.OK)
		_skip.text = "Close"
		_title.text = "First shift ready"
	else:
		_sub.text = "Five quick steps. Do them in any order, then the desk is yours."
		_footer.text = "Continue working"
		_footer.add_theme_color_override("font_color", Ui.TEXT_DIM)
		_skip.text = "Explore on my own"
	for step in OSState.INDUCTION_STEPS:
		var key := String(step["key"])
		var is_done: bool = OSState.induction_steps.has(key)
		_steps.add_child(_step_row(step, is_done))

func _step_row(step: Dictionary, is_done: bool) -> Control:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", Ui.box(Color(Ui.OK.r, Ui.OK.g, Ui.OK.b, 0.08) if is_done else Color(1, 1, 1, 0.04), 8, Color(Ui.OK.r, Ui.OK.g, Ui.OK.b, 0.28) if is_done else Color(1, 1, 1, 0.05)))
	var m := MarginContainer.new()
	m.add_theme_constant_override("margin_left", 10)
	m.add_theme_constant_override("margin_right", 10)
	m.add_theme_constant_override("margin_top", 8)
	m.add_theme_constant_override("margin_bottom", 8)
	p.add_child(m)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 9)
	m.add_child(row)
	var mark := UiIcon.new("dot", 11, Ui.OK if is_done else Ui.TEXT_FAINT)
	mark.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	row.add_child(mark)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 1)
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(col)
	var title := Ui.label(String(step["title"]), 11, Ui.TEXT_DIM if is_done else Ui.TEXT)
	title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	col.add_child(title)
	var hint := Ui.label(String(step["hint"]), 10, Ui.TEXT_FAINT)
	hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	col.add_child(hint)
	var go := Ui.flat_button("Done" if is_done else "Go", 10)
	go.custom_minimum_size = Vector2(52, 26)
	go.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	go.disabled = is_done
	go.pressed.connect(_on_go.bind(String(step["app"])))
	row.add_child(go)
	return p

func _on_go(app_id: String) -> void:
	launch_app.emit(app_id)
