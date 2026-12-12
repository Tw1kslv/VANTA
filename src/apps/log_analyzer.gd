class_name LogAnalyzerApp
extends Control

const BG := Color("#0d1017")
const LINE := Color("#2b3140")
const DIM := Color("#a6adbb")

var _source := "All"
var _search := ""
var _selected := 0
# A .log file opened from File Explorer arrives here with its path.
var log_path := ""
# A pivot from SOC Sentinel or a search result arrives as a starting query.
var initial_filter := ""

func _ready() -> void:
	OSState._build_cyber()
	if initial_filter != "":
		_search = initial_filter
	_build()

func _build() -> void:
	for c in get_children():
		remove_child(c)
		c.queue_free()
	var events := OSState.filtered_events(_source, _search)
	if not _valid(events) and not events.is_empty():
		_selected = 0
	var bg := ColorRect.new()
	bg.color = BG
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(bg)
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var root := VBoxContainer.new()
	add_child(root)
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.add_theme_constant_override("separation", 0)
	var subtitle := "VANTA LogScope · Windows events and application logs"
	if log_path != "":
		subtitle = "VANTA LogScope · " + log_path.get_file() + " · " + str(OSState.event_log.size()) + " events"
	root.add_child(CyberUi.header("Log Analyzer", subtitle, "notes", Color("#cbd1dc")))
	var pad := MarginContainer.new()
	pad.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	pad.size_flags_vertical = Control.SIZE_EXPAND_FILL
	pad.add_theme_constant_override("margin_left", 14)
	pad.add_theme_constant_override("margin_right", 14)
	pad.add_theme_constant_override("margin_top", 12)
	pad.add_theme_constant_override("margin_bottom", 12)
	root.add_child(pad)
	var v := VBoxContainer.new()
	v.size_flags_vertical = Control.SIZE_EXPAND_FILL
	v.add_theme_constant_override("separation", 10)
	pad.add_child(v)
	v.add_child(_kpi_row())
	v.add_child(_toolbar())
	v.add_child(_table_card(events))
	v.add_child(_detail_card(events))

func _valid(events: Array) -> bool:
	return _selected >= 0 and _selected < events.size()

func _kpi_row() -> Control:
	var counts := OSState.event_counts()
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	var defs := [
		["TOTAL EVENTS", str(int(counts["total"])), Ui.ACCENT],
		["WARNINGS", str(int(counts["warning"])), Color("#ffa94d")],
		["ERRORS", str(int(counts["error"])), Ui.DANGER],
		["CRITICAL", str(int(counts["critical"])), Ui.DANGER],
	]
	for d in defs:
		var p := CyberUi.card(LINE)
		p.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(p)
		var inner := CyberUi.inner(p, 14)
		inner.add_child(Ui.label(String(d[0]), 9, DIM))
		inner.add_child(Ui.label(String(d[1]), 23, Ui.TEXT))
		inner.add_child(Ui.label("matched events", 9, d[2]))
	return row

func _toolbar() -> Control:
	var p := CyberUi.card(LINE)
	var v := CyberUi.inner(p, 12)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 6)
	v.add_child(row)
	for source in ["All", "Security", "System", "Application", "Firewall", "EDR"]:
		var active: bool = String(source) == _source
		var b := Button.new()
		b.text = source
		b.focus_mode = Control.FOCUS_NONE
		b.custom_minimum_size = Vector2(0, 26)
		b.add_theme_font_size_override("font_size", 10)
		b.add_theme_color_override("font_color", Ui.ACCENT if active else DIM)
		var bg := Color(Ui.ACCENT.r, Ui.ACCENT.g, Ui.ACCENT.b, 0.16) if active else Color(1, 1, 1, 0.05)
		b.add_theme_stylebox_override("normal", Ui.box(bg, 6))
		b.add_theme_stylebox_override("hover", Ui.box(Color(1, 1, 1, 0.1), 6))
		b.add_theme_stylebox_override("pressed", Ui.box(Color(1, 1, 1, 0.16), 6))
		b.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
		b.pressed.connect(_pick_source.bind(source))
		row.add_child(b)
	var field := LineEdit.new()
	field.text = _search
	field.placeholder_text = "Search messages, users, event ids"
	field.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	field.custom_minimum_size = Vector2(180, 26)
	field.add_theme_font_size_override("font_size", 11)
	field.add_theme_color_override("font_color", Ui.TEXT)
	field.add_theme_color_override("caret_color", Ui.ACCENT)
	field.add_theme_stylebox_override("normal", Ui.box(Color(1, 1, 1, 0.05), 6, Color(1, 1, 1, 0.09)))
	field.add_theme_stylebox_override("focus", Ui.box(Color(1, 1, 1, 0.07), 6, Ui.ACCENT))
	field.text_submitted.connect(_apply_search)
	row.add_child(field)
	var apply := CyberUi.action_button("Apply", Ui.ACCENT)
	apply.custom_minimum_size = Vector2(66, 26)
	apply.pressed.connect(_apply_from.bind(field))
	row.add_child(apply)
	return p

func _pick_source(source: String) -> void:
	_source = source
	_selected = 0
	if source != "All":
		OSState.collect_evidence("t6", 1, "log", "Log source filtered: " + source, "Events narrowed to the " + source + " source.", "Log Analyzer")
	_build()

func _apply_from(field: LineEdit) -> void:
	_apply_search(field.text)

func _apply_search(text: String) -> void:
	_search = text.strip_edges()
	_selected = 0
	if _search != "":
		OSState.collect_evidence("t6", 1, "log", "Log filter applied", "Events filtered for \"" + _search + "\".", "Log Analyzer")
	_build()

func _table_card(events: Array) -> Control:
	var p := CyberUi.card(LINE)
	p.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var v := CyberUi.inner(p, 12)
	var head := HBoxContainer.new()
	v.add_child(head)
	var title := Ui.label("Events · " + _source, 12, Ui.TEXT)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(title)
	head.add_child(Ui.pill(str(events.size()) + " shown", DIM))
	v.add_child(_table_header())
	for i in range(events.size()):
		v.add_child(_event_row(i, events))
	if events.is_empty():
		v.add_child(CyberUi.empty("notes", "No events match the current filter.", "Clear the source or search filter to see the full log."))
	var fill := Control.new()
	fill.size_flags_vertical = Control.SIZE_EXPAND_FILL
	fill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_child(fill)
	return p

func _table_header() -> Control:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	row.add_child(CyberUi.table_label("TIME", 82, 9, DIM))
	row.add_child(CyberUi.table_label("SOURCE", 82, 9, DIM))
	row.add_child(CyberUi.table_label("EVENT", 64, 9, DIM))
	row.add_child(CyberUi.table_label("LEVEL", 76, 9, DIM))
	row.add_child(CyberUi.table_label("COMPUTER", 118, 9, DIM))
	row.add_child(CyberUi.table_label("MESSAGE", 0, 9, DIM))
	return row

func _event_row(index: int, events: Array) -> Button:
	var event: Dictionary = events[index]
	var level := String(event["level"])
	var b := CyberUi.selected_row_button(28) if index == _selected else CyberUi.row_button(28)
	var row := CyberUi.row_content(b)
	row.add_child(CyberUi.table_label(String(event["time"]), 82, 10, DIM))
	row.add_child(CyberUi.table_label(String(event["source"]), 82, 10, DIM))
	row.add_child(CyberUi.table_label(str(int(event["event_id"])), 64, 10, DIM))
	row.add_child(CyberUi.table_label(level, 76, 10, CyberUi.level_color(level)))
	row.add_child(CyberUi.table_label(String(event["computer"]), 118, 10, Ui.TEXT))
	row.add_child(CyberUi.table_label(String(event["message"]), 0, 10, Ui.TEXT))
	b.pressed.connect(_pick_event.bind(index))
	return b

func _pick_event(index: int) -> void:
	_selected = index
	_build()

func _detail_card(events: Array) -> Control:
	var p := CyberUi.card(LINE)
	p.custom_minimum_size = Vector2(0, 140)
	var v := CyberUi.inner(p, 14)
	if events.is_empty():
		v.add_child(Ui.label("Select an event to read it in full.", 10, DIM))
		return p
	var event: Dictionary = events[clampi(_selected, 0, events.size() - 1)]
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 8)
	v.add_child(head)
	var title := Ui.label("Event " + str(int(event["event_id"])) + " · " + String(event["source"]), 12, Ui.TEXT)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(title)
	head.add_child(Ui.pill(String(event["level"]), CyberUi.level_color(String(event["level"]))))
	head.add_child(Ui.pill(String(event["computer"]), DIM))
	var body := Ui.label(String(event["message"]), 11, Ui.TEXT)
	body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.add_child(body)
	var fill := Control.new()
	fill.size_flags_vertical = Control.SIZE_EXPAND_FILL
	fill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_child(fill)
	return p
