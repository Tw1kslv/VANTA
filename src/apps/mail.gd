class_name MailApp
extends Control

const SIDE := Color("#0a0c11")
const CARD := Color("#161a24")
const LINE := Color("#2b3140")
const DIM := Color("#a6adbb")

var _selected := ""
var _list: VBoxContainer
var _reader: VBoxContainer
var _count_label: Label
var _compose_open := false
var _compose_to := ""
var _compose_subject := ""
var _compose_body := ""
var _compose_to_edit: LineEdit = null
var _compose_subject_edit: LineEdit = null
var _compose_body_edit: TextEdit = null

func _ready() -> void:
	OSState._build_company()
	var root := HBoxContainer.new()
	add_child(root)
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.add_theme_constant_override("separation", 0)
	var side := PanelContainer.new()
	side.add_theme_stylebox_override("panel", Ui.box(SIDE, 0, Color(1, 1, 1, 0.05)))
	side.custom_minimum_size = Vector2(360, 0)
	root.add_child(side)
	var sv := VBoxContainer.new()
	sv.add_theme_constant_override("separation", 0)
	side.add_child(sv)
	sv.add_child(_header())
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	sv.add_child(scroll)
	var m := MarginContainer.new()
	m.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	m.add_theme_constant_override("margin_left", 8)
	m.add_theme_constant_override("margin_right", 8)
	m.add_theme_constant_override("margin_top", 8)
	scroll.add_child(m)
	_list = VBoxContainer.new()
	_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_list.add_theme_constant_override("separation", 2)
	m.add_child(_list)
	var foot := MarginContainer.new()
	foot.add_theme_constant_override("margin_left", 14)
	foot.add_theme_constant_override("margin_right", 14)
	foot.add_theme_constant_override("margin_top", 6)
	foot.add_theme_constant_override("margin_bottom", 8)
	sv.add_child(foot)
	foot.add_child(Ui.label("simulated mailbox · " + OSState.email, 10, Ui.TEXT_FAINT))
	var right := VBoxContainer.new()
	right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	root.add_child(right)
	var rscroll := ScrollContainer.new()
	rscroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	rscroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rscroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	right.add_child(rscroll)
	var rm := MarginContainer.new()
	rm.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rm.add_theme_constant_override("margin_left", 20)
	rm.add_theme_constant_override("margin_right", 20)
	rm.add_theme_constant_override("margin_top", 16)
	rm.add_theme_constant_override("margin_bottom", 16)
	rscroll.add_child(rm)
	_reader = VBoxContainer.new()
	_reader.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_reader.add_theme_constant_override("separation", 8)
	rm.add_child(_reader)
	if not OSState.mail.is_empty():
		_selected = String(OSState.mail[0]["id"])
	_refresh_list()
	_refresh_reader()

func _header() -> Control:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", Ui.box(Color("#12151e"), 0, Color(1, 1, 1, 0.05)))
	var m := MarginContainer.new()
	m.add_theme_constant_override("margin_left", 14)
	m.add_theme_constant_override("margin_right", 14)
	m.add_theme_constant_override("margin_top", 9)
	m.add_theme_constant_override("margin_bottom", 9)
	p.add_child(m)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	m.add_child(row)
	var l := Ui.label("Mail", 14, Ui.TEXT)
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(l)
	_count_label = Ui.label("", 10, DIM)
	row.add_child(_count_label)
	return p

func _refresh_list() -> void:
	for c in _list.get_children():
		_list.remove_child(c)
		c.queue_free()
	var unread := 0
	for item in OSState.mail:
		var id := String(item["id"])
		if bool(item["unread"]):
			unread += 1
		_list.add_child(_row(item, id == _selected))
	if _count_label != null:
		_count_label.text = "%d unread" % unread

func _row(item: Dictionary, active: bool) -> Button:
	var b := Button.new()
	b.flat = true
	b.focus_mode = Control.FOCUS_NONE
	b.custom_minimum_size = Vector2(0, 62)
	b.add_theme_stylebox_override("normal", Ui.box(Color(Ui.ACCENT.r, Ui.ACCENT.g, Ui.ACCENT.b, 0.14) if active else Color(0, 0, 0, 0), 6))
	b.add_theme_stylebox_override("hover", Ui.box(Color(1, 1, 1, 0.07), 6))
	b.add_theme_stylebox_override("pressed", Ui.box(Color(1, 1, 1, 0.12), 6))
	b.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	b.pressed.connect(_select.bind(String(item["id"])))
	var m := MarginContainer.new()
	b.add_child(m)
	m.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	m.add_theme_constant_override("margin_left", 8)
	m.add_theme_constant_override("margin_right", 8)
	m.add_theme_constant_override("margin_top", 4)
	m.add_theme_constant_override("margin_bottom", 4)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 2)
	m.add_child(v)
	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 6)
	v.add_child(top)
	if bool(item["unread"]):
		var dot := ColorRect.new()
		dot.color = Ui.ACCENT
		dot.custom_minimum_size = Vector2(6, 6)
		dot.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		top.add_child(dot)
	var from := Ui.label(String(item["from"]), 11, Ui.TEXT if bool(item["unread"]) else Ui.TEXT_DIM)
	from.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	from.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	from.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top.add_child(from)
	var when := Ui.label(String(item["when"]), 9, Ui.TEXT_FAINT)
	when.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top.add_child(when)
	var subject := Ui.label(String(item["subject"]), 11, Ui.TEXT if bool(item["unread"]) else Ui.TEXT_DIM)
	subject.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	subject.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_child(subject)
	var preview := Ui.label(String(item["body"]).split("\n")[0], 10, Ui.TEXT_FAINT)
	preview.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	preview.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_child(preview)
	return b

func _select(id: String) -> void:
	_selected = id
	for item in OSState.mail:
		if String(item["id"]) == id:
			item["unread"] = false
	_refresh_list()
	_refresh_reader()

func _refresh_reader() -> void:
	for c in _reader.get_children():
		_reader.remove_child(c)
		c.queue_free()
	var message := {}
	for item in OSState.mail:
		if String(item["id"]) == _selected:
			message = item
	if message.is_empty():
		_reader.add_child(Ui.label("Select a message", 14, DIM))
		return
	_reader.add_child(Ui.label(String(message["subject"]), 18, Ui.TEXT))
	var mail_actions := HBoxContainer.new()
	mail_actions.add_theme_constant_override("separation", 8)
	_reader.add_child(mail_actions)
	var new_message := Ui.flat_button("New message", 11)
	new_message.pressed.connect(_open_compose.bind("", ""))
	mail_actions.add_child(new_message)
	if String(message["from"]).find("(you)") < 0:
		var reply := Ui.flat_button("Reply", 11)
		reply.pressed.connect(_open_compose.bind(String(message["address"]), "Re: " + String(message["subject"])))
		mail_actions.add_child(reply)
	var meta := HBoxContainer.new()
	meta.add_theme_constant_override("separation", 8)
	_reader.add_child(meta)
	meta.add_child(UiIcon.new("user", 22, Ui.ACCENT))
	var who := VBoxContainer.new()
	who.add_theme_constant_override("separation", -2)
	meta.add_child(who)
	who.add_child(Ui.label(String(message["from"]) + "  <" + String(message["address"]) + ">", 11, Ui.TEXT))
	who.add_child(Ui.label("to " + OSState.email + " · " + String(message["when"]), 10, Ui.TEXT_FAINT))
	_reader.add_child(Ui.gap(6))
	var body := Ui.label(String(message["body"]), 12, Ui.TEXT)
	body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_reader.add_child(body)
	var attachments: Array = message["attachments"]
	if not attachments.is_empty():
		_reader.add_child(Ui.gap(6))
		_reader.add_child(Ui.label("ATTACHMENTS", 9, DIM))
		for a in attachments:
			var path := String(a["path"])
			var b := Ui.flat_button("  " + String(a["name"]), 12)
			b.custom_minimum_size = Vector2(0, 30)
			b.pressed.connect(_open_attachment.bind(path))
			_reader.add_child(b)
	if _compose_open:
		_reader.add_child(_compose_card())

func _open_attachment(path: String) -> void:
	var layer = get_tree().get_first_node_in_group("window_layer")
	if path.begins_with("archive://"):
		var bundle := path.trim_prefix("archive://")
		if layer != null:
			layer.open("archive", {"archive": bundle})
		else:
			OSState.notify("No desktop is available.")
		return
	var node := OSState.resolve(path)
	if node.is_empty():
		OSState.notify("That attachment is no longer in the file system.")
		return
	if layer == null:
		return
	if node["type"] == "folder":
		layer.open("explorer", {"path": path})
	else:
		layer.open("viewer", {"path": path})
