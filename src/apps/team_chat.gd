class_name TeamChatApp
extends Control

const SIDE := Color("#0a0c11")
const CARD := Color("#161a24")
const LINE := Color("#2b3140")
const DIM := Color("#a6adbb")

const REPLIES := {
	"acme-assessment": ["Priya Nair", "Good. Keep it inside the agreed ranges and log anything unusual."],
	"soc-general": ["Dana Okafor", "Thanks — I'll pick that up when I'm back on shift."],
	"random": ["Owen Grant", "Bold words for someone who scheduled the 6am lab."],
}

var _channel := "acme-assessment"
var _channel_box: VBoxContainer
var _messages: VBoxContainer
var _scroll: ScrollContainer
var _entry: LineEdit

func _ready() -> void:
	OSState._build_company()
	var root := HBoxContainer.new()
	add_child(root)
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.add_theme_constant_override("separation", 0)
	var side := PanelContainer.new()
	side.add_theme_stylebox_override("panel", Ui.box(SIDE, 0, Color(1, 1, 1, 0.05)))
	side.custom_minimum_size = Vector2(226, 0)
	root.add_child(side)
	var sm := MarginContainer.new()
	sm.add_theme_constant_override("margin_left", 10)
	sm.add_theme_constant_override("margin_right", 8)
	sm.add_theme_constant_override("margin_top", 12)
	side.add_child(sm)
	var sv := VBoxContainer.new()
	sv.add_theme_constant_override("separation", 4)
	sm.add_child(sv)
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 8)
	sv.add_child(head)
	head.add_child(UiIcon.new("notes", 14, Ui.ACCENT))
	head.add_child(Ui.label(OSState.company, 12, Ui.TEXT))
	sv.add_child(Ui.label("Team chat", 10, Ui.TEXT_FAINT))
	sv.add_child(Ui.gap(6))
	_channel_box = VBoxContainer.new()
	_channel_box.add_theme_constant_override("separation", 2)
	sv.add_child(_channel_box)
	var fill := Control.new()
	fill.size_flags_vertical = Control.SIZE_EXPAND_FILL
	sv.add_child(fill)
	sv.add_child(Ui.label("Internal only. Assessment data stays in the sandbox.", 9, Ui.TEXT_FAINT))
	var right := VBoxContainer.new()
	right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	root.add_child(right)
	right.add_child(_channel_header())
	var msg_margin := MarginContainer.new()
	msg_margin.size_flags_vertical = Control.SIZE_EXPAND_FILL
	msg_margin.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	msg_margin.add_theme_constant_override("margin_left", 14)
	msg_margin.add_theme_constant_override("margin_right", 14)
	msg_margin.add_theme_constant_override("margin_top", 10)
	right.add_child(msg_margin)
	_scroll = ScrollContainer.new()
	_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	msg_margin.add_child(_scroll)
	_messages = VBoxContainer.new()
	_messages.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_messages.add_theme_constant_override("separation", 8)
	_scroll.add_child(_messages)
	right.add_child(_input_row())
	_refresh_channels()
	_refresh_messages()

func _channel_header() -> Control:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", Ui.box(Color("#12151e"), 0, LINE))
	var m := MarginContainer.new()
	m.add_theme_constant_override("margin_left", 14)
	m.add_theme_constant_override("margin_right", 14)
	m.add_theme_constant_override("margin_top", 9)
	m.add_theme_constant_override("margin_bottom", 9)
	p.add_child(m)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	m.add_child(row)
	row.add_child(Ui.label("#" + _channel, 13, Ui.TEXT))
	var fill := Control.new()
	fill.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(fill)
	row.add_child(Ui.pill(str(OSState.employees.size() + 1) + " members", DIM))
	return p

func _refresh_channels() -> void:
	for c in _channel_box.get_children():
		_channel_box.remove_child(c)
		c.queue_free()
	for key in OSState.chat_channels.keys():
		var name := String(key)
		var active := name == _channel
		var b := Button.new()
		b.flat = false
		b.focus_mode = Control.FOCUS_NONE
		b.custom_minimum_size = Vector2(0, 30)
		b.text = "# " + name
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.add_theme_font_size_override("font_size", 11)
		b.add_theme_color_override("font_color", Ui.TEXT if active else DIM)
		b.add_theme_stylebox_override("normal", Ui.box(Color(Ui.ACCENT.r, Ui.ACCENT.g, Ui.ACCENT.b, 0.15) if active else Color(0, 0, 0, 0), 6))
		b.add_theme_stylebox_override("hover", Ui.box(Color(1, 1, 1, 0.07), 6))
		b.add_theme_stylebox_override("pressed", Ui.box(Color(1, 1, 1, 0.12), 6))
		b.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
		b.pressed.connect(_select_channel.bind(name))
		_channel_box.add_child(b)

func _select_channel(name: String) -> void:
	_channel = name
	_refresh_channels()
	_refresh_messages()
	if _entry != null:
		_entry.grab_focus()

func _refresh_messages() -> void:
	for c in _messages.get_children():
		_messages.remove_child(c)
		c.queue_free()
	for line in OSState.chat_lines(_channel):
		var from := String(line["from"])
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 8)
		_messages.add_child(row)
		row.add_child(UiIcon.new("user", 20, Ui.ACCENT if from == "You" else DIM))
		var v := VBoxContainer.new()
		v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		v.add_theme_constant_override("separation", 0)
		row.add_child(v)
		var head := HBoxContainer.new()
		head.add_theme_constant_override("separation", 8)
		v.add_child(head)
		head.add_child(Ui.label(from, 11, Ui.TEXT))
		head.add_child(Ui.label(String(line["when"]), 9, Ui.TEXT_FAINT))
		var text := Ui.label(String(line["text"]), 11, Ui.TEXT_DIM)
		text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		v.add_child(text)
	_scroll.scroll_vertical = int(_scroll.get_v_scroll_bar().max_value)

func _input_row() -> Control:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", Ui.box(Color(1, 1, 1, 0.04), 0, Color(1, 1, 1, 0.06)))
	var m := MarginContainer.new()
	m.add_theme_constant_override("margin_left", 14)
	m.add_theme_constant_override("margin_right", 14)
	m.add_theme_constant_override("margin_top", 8)
	m.add_theme_constant_override("margin_bottom", 8)
	p.add_child(m)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	m.add_child(row)
	row.add_child(Ui.pill("#" + _channel, DIM))
	_entry = LineEdit.new()
	_entry.placeholder_text = "Message #" + _channel
	_entry.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_entry.add_theme_font_size_override("font_size", 12)
	_entry.add_theme_stylebox_override("normal", Ui.box(Color(1, 1, 1, 0.06), 8, Color(1, 1, 1, 0.09)))
	_entry.add_theme_stylebox_override("focus", Ui.box(Color(1, 1, 1, 0.08), 8, Ui.ACCENT))
	_entry.text_submitted.connect(_on_send)
	row.add_child(_entry)
	var send := Ui.flat_button("Send", 11)
	send.pressed.connect(_send_current)
	row.add_child(send)
	return p

func _on_send(text: String) -> void:
	_entry.clear()
	Send(text)

func _send_current() -> void:
	Send(_entry.text)

func Send(text: String) -> void:
	var clean := text.strip_edges()
	if clean == "":
		return
	var reply_channel := _channel
	OSState.send_chat(reply_channel, clean)
	_refresh_messages()
	if REPLIES.has(reply_channel):
		var reply: Array = REPLIES[reply_channel]
		var timer := get_tree().create_timer(1.4)
		timer.timeout.connect(_reply_from.bind(reply_channel, String(reply[0]), String(reply[1])))

func _reply_from(channel: String, name: String, text: String) -> void:
	if not is_instance_valid(self):
		return
	OSState.send_chat(channel, text, name)
	if channel == _channel:
		_refresh_messages()
