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
# The reader shows either the selected message or the mailbox itself. The
# mailbox is where the rule and the OAuth consent are actually removed, so a
# BEC case is not only a scanner probe.
var _tab := "inbox"
var _tab_row: HBoxContainer = null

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
	foot.add_child(Ui.label(OSState.email, 10, Ui.TEXT_FAINT))
	var right := VBoxContainer.new()
	right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	root.add_child(right)
	right.add_child(_tab_bar())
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
	b.flat = false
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

func _tab_bar() -> Control:
	_tab_row = HBoxContainer.new()
	_tab_row.add_theme_constant_override("separation", 6)
	_fill_tabs()
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", Ui.box(Color("#12151e"), 0, Color(1, 1, 1, 0.05)))
	var m := MarginContainer.new()
	m.add_theme_constant_override("margin_left", 20)
	m.add_theme_constant_override("margin_right", 20)
	m.add_theme_constant_override("margin_top", 8)
	m.add_theme_constant_override("margin_bottom", 8)
	p.add_child(m)
	m.add_child(_tab_row)
	return p

func _fill_tabs() -> void:
	if _tab_row == null:
		return
	for c in _tab_row.get_children():
		_tab_row.remove_child(c)
		c.queue_free()
	for raw in [["inbox", "Inbox"], ["mailbox", "Mailbox rules & consents"]]:
		var id := String(raw[0])
		var b := Ui.flat_button(String(raw[1]), 11)
		b.custom_minimum_size = Vector2(0, 26)
		b.focus_mode = Control.FOCUS_NONE
		if id == _tab:
			b.add_theme_color_override("font_color", Ui.ACCENT)
			b.add_theme_stylebox_override("normal", Ui.box(Color(Ui.ACCENT.r, Ui.ACCENT.g, Ui.ACCENT.b, 0.16), 6))
		else:
			b.add_theme_color_override("font_color", Ui.TEXT_DIM)
		b.pressed.connect(_set_tab.bind(id))
		_tab_row.add_child(b)

func _set_tab(id: String) -> void:
	_tab = id
	_fill_tabs()
	_refresh_reader()

func _refresh_reader() -> void:
	for c in _reader.get_children():
		_reader.remove_child(c)
		c.queue_free()
	if _tab == "mailbox":
		_reader_mailbox()
		return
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

# The mailbox view. It reads and writes OSState, so removing the rule is the
# same act a real analyst performs in OWA, and the objective closes from it.
func _reader_mailbox() -> void:
	_reader.add_child(Ui.label("Mailbox rules & consents", 18, Ui.TEXT))
	if not OSState.mailbox_has_case():
		_reader.add_child(Ui.label("This engagement has no managed mailbox. A pack that carries a mailbox block fills this view with its rules and consents.", 11, DIM))
		return
	var state := OSState.mailbox_state()
	_reader.add_child(Ui.label(String(state["address"]), 11, Ui.TEXT_FAINT))
	_reader.add_child(Ui.gap(6))
	_reader.add_child(Ui.label("FORWARDING RULES", 9, DIM))
	var rules: Array = state["rules"]
	if rules.is_empty():
		_reader.add_child(Ui.label("No forwarding rules on this mailbox.", 11, DIM))
	for raw in rules:
		_reader.add_child(_rule_card(raw))
	_reader.add_child(Ui.gap(8))
	_reader.add_child(Ui.label("OAUTH CONSENTS", 9, DIM))
	var consents: Array = state["consents"]
	if consents.is_empty():
		_reader.add_child(Ui.label("No third-party consents on this tenant.", 11, DIM))
	for raw in consents:
		_reader.add_child(_consent_card(raw))

func _rule_card(rule: Dictionary) -> Control:
	var deleted := bool(rule.get("deleted", false))
	var lines: Array = [
		"Condition: " + String(rule.get("condition", "")),
		"Action: " + String(rule.get("action", "")),
		"Created: " + String(rule.get("created", "")),
	]
	return _mailbox_card(String(rule.get("name", "Rule")), "Forwarding rule · " + String(rule.get("id", "")), lines, "Removed " + String(rule.get("removed_at", "")) if deleted else "Active", "Preserve text and remove rule", _delete_rule.bind(String(rule.get("id", ""))), deleted)

func _consent_card(consent: Dictionary) -> Control:
	var revoked := bool(consent.get("revoked", false))
	var scopes: Array = consent.get("scopes", [])
	var lines: Array = [
		"Publisher: " + String(consent.get("publisher", "")),
		"Scopes: " + ", ".join(PackedStringArray(scopes)),
		"Granted: " + String(consent.get("granted", "")),
	]
	return _mailbox_card(String(consent.get("app", "App")), "OAuth consent · " + String(consent.get("id", "")), lines, "Revoked " + String(consent.get("revoked_at", "")) if revoked else "Granted", "Revoke consent", _revoke_consent.bind(String(consent.get("id", ""))), revoked)

func _mailbox_card(title: String, subtitle: String, lines: Array, status: String, action_label: String, action: Callable, done: bool) -> Control:
	var card := PanelContainer.new()
	card.add_theme_stylebox_override("panel", Ui.box(CARD, 10, LINE))
	var m := MarginContainer.new()
	m.add_theme_constant_override("margin_left", 14)
	m.add_theme_constant_override("margin_right", 14)
	m.add_theme_constant_override("margin_top", 10)
	m.add_theme_constant_override("margin_bottom", 10)
	card.add_child(m)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 4)
	m.add_child(v)
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 8)
	v.add_child(head)
	var t := Ui.label(title, 13, Ui.TEXT)
	t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	t.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	head.add_child(t)
	head.add_child(Ui.pill(status, Ui.TEXT_FAINT if done else Ui.OK))
	v.add_child(Ui.label(subtitle, 9, DIM))
	for line in lines:
		var l := Ui.label(String(line), 11, Ui.TEXT_DIM)
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		v.add_child(l)
	var b := Ui.flat_button(action_label if not done else "Done", 11)
	b.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	b.focus_mode = Control.FOCUS_NONE
	b.disabled = done
	b.pressed.connect(action)
	v.add_child(b)
	return card

func _delete_rule(id: String) -> void:
	OSState.notify(OSState.mailbox_delete_rule(id))
	_refresh_reader()

func _revoke_consent(id: String) -> void:
	OSState.notify(OSState.mailbox_revoke_consent(id))
	_refresh_reader()

# Attachments open through the shared file associations, and a copy is saved
# into Downloads the first time, the way a mail client saves an attachment.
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
	if String(node["type"]) == "folder":
		layer.open("explorer", {"path": path})
		return
	if not OSState.resolve("/Downloads/" + path.get_file()).is_empty():
		layer.open_file(path)
		return
	var saved := OSState.download_file(path.get_file(), OSState.read_file(path), "Mail")
	if saved != "":
		layer.open_file(saved)
	else:
		layer.open_file(path)

func _open_compose(to_address: String = "", subject: String = "") -> void:
	_compose_open = true
	_compose_to = to_address
	_compose_subject = subject
	_compose_body = ""
	_refresh_reader()

func _cancel_compose() -> void:
	_compose_open = false
	_compose_to = ""
	_compose_subject = ""
	_compose_body = ""
	_refresh_reader()

func _on_compose_to(text: String) -> void:
	_compose_to = text

func _on_compose_subject(text: String) -> void:
	_compose_subject = text

func _on_compose_body() -> void:
	if _compose_body_edit != null:
		_compose_body = _compose_body_edit.text

func _send_compose() -> void:
	var to := _compose_to.strip_edges()
	if _compose_to_edit != null:
		to = _compose_to_edit.text.strip_edges()
	var subject := _compose_subject.strip_edges()
	if _compose_subject_edit != null:
		subject = _compose_subject_edit.text.strip_edges()
	var body := _compose_body
	if _compose_body_edit != null:
		body = _compose_body_edit.text
	if to == "" or body.strip_edges() == "":
		OSState.notify("A message needs a recipient and a body.")
		return
	if not OSState.send_mail(to, subject, body):
		OSState.notify("The message could not be sent.")
		return
	_compose_open = false
	_compose_to = ""
	_compose_subject = ""
	_compose_body = ""
	if not OSState.mail.is_empty():
		_selected = String(OSState.mail[0]["id"])
	_refresh_list()
	_refresh_reader()

func _compose_field(placeholder: String, value: String) -> LineEdit:
	var e := LineEdit.new()
	e.placeholder_text = placeholder
	e.text = value
	e.custom_minimum_size = Vector2(0, 30)
	e.add_theme_font_size_override("font_size", 11)
	e.add_theme_color_override("font_color", Ui.TEXT)
	e.add_theme_color_override("caret_color", Ui.ACCENT)
	e.add_theme_stylebox_override("normal", Ui.box(Color(1, 1, 1, 0.05), 8, Color(1, 1, 1, 0.09)))
	e.add_theme_stylebox_override("focus", Ui.box(Color(1, 1, 1, 0.07), 8, Ui.ACCENT))
	return e

func _compose_card() -> Control:
	var card := PanelContainer.new()
	card.add_theme_stylebox_override("panel", Ui.box(CARD, 10, LINE))
	var m := MarginContainer.new()
	m.add_theme_constant_override("margin_left", 14)
	m.add_theme_constant_override("margin_right", 14)
	m.add_theme_constant_override("margin_top", 12)
	m.add_theme_constant_override("margin_bottom", 12)
	card.add_child(m)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 6)
	m.add_child(v)
	v.add_child(Ui.label("NEW MESSAGE", 9, DIM))
	_compose_to_edit = _compose_field("To: name@vanta.security", _compose_to)
	_compose_to_edit.text_changed.connect(_on_compose_to)
	v.add_child(_compose_to_edit)
	_compose_subject_edit = _compose_field("Subject", _compose_subject)
	_compose_subject_edit.text_changed.connect(_on_compose_subject)
	v.add_child(_compose_subject_edit)
	_compose_body_edit = TextEdit.new()
	_compose_body_edit.placeholder_text = "Write the message. It is delivered inside the simulation."
	_compose_body_edit.custom_minimum_size = Vector2(0, 120)
	_compose_body_edit.text = _compose_body
	_compose_body_edit.add_theme_font_override("font", Ui.font())
	_compose_body_edit.add_theme_font_size_override("font_size", 12)
	_compose_body_edit.add_theme_color_override("font_color", Ui.TEXT)
	_compose_body_edit.add_theme_color_override("caret_color", Ui.ACCENT)
	_compose_body_edit.add_theme_stylebox_override("normal", Ui.box(Color(1, 1, 1, 0.04), 8, Color(1, 1, 1, 0.08)))
	_compose_body_edit.add_theme_stylebox_override("focus", Ui.box(Color(1, 1, 1, 0.06), 8, Ui.ACCENT))
	_compose_body_edit.text_changed.connect(_on_compose_body)
	v.add_child(_compose_body_edit)
	var actions := HBoxContainer.new()
	actions.add_theme_constant_override("separation", 8)
	v.add_child(actions)
	var send := Button.new()
	send.text = "Send"
	send.focus_mode = Control.FOCUS_NONE
	send.custom_minimum_size = Vector2(88, 30)
	send.add_theme_font_size_override("font_size", 11)
	send.add_theme_color_override("font_color", Ui.DEEP)
	send.add_theme_stylebox_override("normal", Ui.box(Ui.ACCENT, 8))
	send.add_theme_stylebox_override("hover", Ui.box(Ui.ACCENT.lightened(0.12), 8))
	send.add_theme_stylebox_override("pressed", Ui.box(Ui.ACCENT.darkened(0.12), 8))
	send.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	send.pressed.connect(_send_compose)
	actions.add_child(send)
	var cancel := Ui.flat_button("Discard", 11)
	cancel.pressed.connect(_cancel_compose)
	actions.add_child(cancel)
	return card
