class_name CaseFileApp
extends Control

# The Case File is a reading of the session, not a second machine: the overview,
# the timeline, the evidence register and the hypotheses all come from OSState.
# A hypothesis is the one thing the player writes, and it is saved.

const BG := Color("#0d1017")
const CARD := Color("#161a24")
const LINE := Color("#2b3140")
const DIM := Color("#a6adbb")

const TABS := [["overview", "Overview"], ["timeline", "Timeline"], ["evidence", "Evidence"], ["graph", "Graph"], ["forensics", "Forensics"], ["hypotheses", "Hypotheses"]]
const SOURCES := ["All", "Event log", "Alert", "Evidence", "Packet", "Mail"]

var _tab := "overview"
var _source := "All"
var _body: VBoxContainer
var _tab_buttons: Dictionary = {}
var _note_input: LineEdit
var _add_button: Button

func _ready() -> void:
	OSState.evidence_changed.connect(_on_changed)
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
	root.add_child(_tab_bar())
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	root.add_child(scroll)
	var pad := MarginContainer.new()
	pad.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	pad.size_flags_vertical = Control.SIZE_EXPAND_FILL
	pad.add_theme_constant_override("margin_left", 14)
	pad.add_theme_constant_override("margin_right", 14)
	pad.add_theme_constant_override("margin_top", 12)
	pad.add_theme_constant_override("margin_bottom", 14)
	scroll.add_child(pad)
	_body = VBoxContainer.new()
	_body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_body.add_theme_constant_override("separation", 10)
	pad.add_child(_body)
	_refresh()

func _header() -> Control:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", Ui.box(Color("#12151e"), 0, LINE))
	var m := MarginContainer.new()
	m.add_theme_constant_override("margin_left", 14)
	m.add_theme_constant_override("margin_right", 14)
	m.add_theme_constant_override("margin_top", 9)
	m.add_theme_constant_override("margin_bottom", 9)
	p.add_child(m)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	m.add_child(row)
	row.add_child(UiIcon.new("shield", 14, Ui.ACCENT))
	row.add_child(Ui.label(Loc.t("casefile.title", "Case File"), 14, Ui.TEXT))
	var overview := OSState.case_overview()
	var fill := Control.new()
	fill.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	fill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(fill)
	row.add_child(Ui.pill(String(overview["id"]) + " · " + String(overview["status"]), Ui.ACCENT))
	return p

func _tab_bar() -> Control:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", Ui.box(Color("#11141c"), 0, LINE))
	var m := MarginContainer.new()
	m.add_theme_constant_override("margin_left", 10)
	m.add_theme_constant_override("margin_right", 10)
	m.add_theme_constant_override("margin_top", 7)
	m.add_theme_constant_override("margin_bottom", 7)
	p.add_child(m)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 6)
	m.add_child(row)
	for raw in TABS:
		var entry: Array = raw
		var id := String(entry[0])
		var b := _tab_button(id)
		row.add_child(b)
	return p

func _tab_button(id: String) -> Button:
	if _tab_buttons.has(id):
		return _tab_buttons[id]
	var b := Button.new()
	b.text = ""
	for raw in TABS:
		if String((raw as Array)[0]) == id:
			b.text = Loc.t("casefile.tab." + id, String((raw as Array)[1]))
	b.focus_mode = Control.FOCUS_NONE
	b.custom_minimum_size = Vector2(0, 28)
	b.add_theme_font_size_override("font_size", 11)
	b.set_meta("tab", id)
	b.pressed.connect(_set_tab.bind(id))
	_paint_tab(b, id == _tab)
	_tab_buttons[id] = b
	return b

func _paint_tab(b: Button, selected: bool) -> void:
	var tint := Color(Ui.ACCENT.r, Ui.ACCENT.g, Ui.ACCENT.b, 0.18) if selected else Color(1, 1, 1, 0.04)
	b.add_theme_stylebox_override("normal", Ui.box(tint, 6))
	b.add_theme_stylebox_override("hover", Ui.box(Color(1, 1, 1, 0.1), 6))
	b.add_theme_stylebox_override("pressed", Ui.box(Color(1, 1, 1, 0.14), 6))
	b.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	b.add_theme_color_override("font_color", Ui.TEXT if selected else DIM)

func _set_tab(id: String) -> void:
	_tab = id
	for key in _tab_buttons.keys():
		_paint_tab(_tab_buttons[key], String(key) == id)
	_refresh()

func _set_source(source: String) -> void:
	_source = source
	_refresh()

func _on_changed() -> void:
	_refresh.call_deferred()

func _clear() -> void:
	_note_input = null
	_add_button = null
	for child in _body.get_children():
		_body.remove_child(child)
		child.queue_free()

func _refresh() -> void:
	if _body == null:
		return
	_clear()
	match _tab:
		"timeline":
			_build_timeline()
		"evidence":
			_build_evidence()
		"graph":
			_build_graph()
		"forensics":
			_build_forensics()
		"hypotheses":
			_build_hypotheses()
		_:
			_build_overview()

func _card() -> Array:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", Ui.box(CARD, 10, LINE))
	var m := MarginContainer.new()
	m.add_theme_constant_override("margin_left", 14)
	m.add_theme_constant_override("margin_right", 14)
	m.add_theme_constant_override("margin_top", 12)
	m.add_theme_constant_override("margin_bottom", 12)
	p.add_child(m)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 6)
	m.add_child(v)
	return [p, v]

func _row(label: String, value: String) -> Control:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	var key := Ui.label(label, 10, DIM)
	key.custom_minimum_size = Vector2(84, 0)
	row.add_child(key)
	var text := Ui.label(value, 11, Ui.TEXT)
	text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(text)
	return row

func _build_overview() -> void:
	var overview := OSState.case_overview()
	var cards := _card()
	_body.add_child(cards[0])
	var v: VBoxContainer = cards[1]
	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 8)
	v.add_child(top)
	var title := Ui.label(String(overview["client"]) + " · " + String(overview["title"]), 15, Ui.TEXT)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(title)
	top.add_child(Ui.pill(String(overview["severity"]), Ui.DANGER if String(overview["severity"]) == "Critical" else DIM))
	top.add_child(Ui.pill(String(overview["status"]), Ui.OK if String(overview["status"]) != "Open" else Ui.ACCENT))
	v.add_child(_row("Case", String(overview["id"])))
	v.add_child(_row("Analyst", String(overview["analyst"])))
	v.add_child(_row("Lead", String(overview["lead"]) + " · deadline " + String(overview["deadline"])))
	v.add_child(_row("Scope", String(overview["scope"])))
	var brief := Ui.label(String(overview["brief"]), 11, Ui.TEXT_DIM)
	brief.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v.add_child(Ui.gap(2))
	v.add_child(brief)

	var indicators := _card()
	_body.add_child(indicators[0])
	var iv: VBoxContainer = indicators[1]
	iv.add_child(Ui.label("INDICATORS", 9, DIM))
	var wrap := HFlowContainer.new()
	wrap.add_theme_constant_override("h_separation", 6)
	wrap.add_theme_constant_override("v_separation", 6)
	iv.add_child(wrap)
	for raw in overview["indicators"]:
		wrap.add_child(Ui.pill(String(raw), Ui.DANGER))

	var estate := _card()
	_body.add_child(estate[0])
	var ev: VBoxContainer = estate[1]
	ev.add_child(Ui.label("HOSTS AND ACCOUNTS", 9, DIM))
	for raw in overview["hosts"]:
		var h: Dictionary = raw
		ev.add_child(_row(String(h["name"]), String(h["ip"]) + " · " + String(h["role"])))
	var who := Ui.label("Signed-in and enabled accounts: " + ", ".join(PackedStringArray(overview["accounts"])), 10, DIM)
	who.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	ev.add_child(who)

func _build_timeline() -> void:
	var filters := HBoxContainer.new()
	filters.add_theme_constant_override("separation", 6)
	_body.add_child(filters)
	for raw in SOURCES:
		var name := String(raw)
		var b := Button.new()
		b.text = name
		b.focus_mode = Control.FOCUS_NONE
		b.custom_minimum_size = Vector2(0, 26)
		b.add_theme_font_size_override("font_size", 10)
		b.set_meta("source", name)
		b.pressed.connect(_set_source.bind(name))
		var on := name == _source
		b.add_theme_stylebox_override("normal", Ui.box(Color(Ui.ACCENT.r, Ui.ACCENT.g, Ui.ACCENT.b, 0.18) if on else Color(1, 1, 1, 0.04), 6))
		b.add_theme_stylebox_override("hover", Ui.box(Color(1, 1, 1, 0.1), 6))
		b.add_theme_stylebox_override("pressed", Ui.box(Color(1, 1, 1, 0.14), 6))
		b.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
		b.add_theme_color_override("font_color", Ui.TEXT if on else DIM)
		filters.add_child(b)
	var rows := OSState.case_timeline(_source)
	_body.add_child(Ui.label("%d EVENTS · newest first" % rows.size(), 9, DIM))
	if rows.is_empty():
		_body.add_child(Ui.dim("Nothing recorded for this source yet. Use the tools that write it.", 11))
	for raw in rows:
		var row: Dictionary = raw
		var parts := _card()
		_body.add_child(parts[0])
		var v: VBoxContainer = parts[1]
		var head := HBoxContainer.new()
		head.add_theme_constant_override("separation", 8)
		v.add_child(head)
		head.add_child(Ui.pill(String(row["when"]), DIM))
		head.add_child(Ui.pill(String(row["source"]), Ui.ACCENT))
		var title := Ui.label(String(row["title"]), 11, Ui.TEXT)
		title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		v.add_child(title)
		var detail := Ui.label(String(row["detail"]), 10, Ui.TEXT_DIM)
		detail.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		v.add_child(detail)

func _build_evidence() -> void:
	var rows := OSState.case_evidence_register()
	var hashed := 0
	for raw in rows:
		if String((raw as Dictionary)["integrity"]) == "Hashed":
			hashed += 1
	_body.add_child(Ui.label("EVIDENCE REGISTER · %d ITEMS · %d HASHED" % [rows.size(), hashed], 9, DIM))
	if rows.is_empty():
		_body.add_child(Ui.dim("No evidence yet. Collect it with the tools, then register it here.", 11))
		return
	var table := _card()
	_body.add_child(table[0])
	var v: VBoxContainer = table[1]
	for raw in rows:
		var row: Dictionary = raw
		var line := HBoxContainer.new()
		line.add_theme_constant_override("separation", 8)
		v.add_child(line)
		var icon := UiIcon.new(_evidence_icon(String(row["kind"])), 12, Ui.ACCENT)
		icon.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		line.add_child(icon)
		var ident := Ui.label(String(row["id"]), 10, DIM)
		ident.custom_minimum_size = Vector2(48, 0)
		line.add_child(ident)
		var title := Ui.label(String(row["title"]), 11, Ui.TEXT)
		title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		line.add_child(title)
		line.add_child(Ui.pill(String(row["integrity"]), Ui.OK if String(row["integrity"]) == "Hashed" else DIM))
		var meta := Ui.label("%s · %s · %s · case %s" % [String(row["source"]), String(row["when"]), String(row["task"]).to_upper(), String(row["case"])], 9, DIM)
		meta.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		v.add_child(meta)
		var detail := Ui.label(String(row["detail"]), 10, Ui.TEXT_DIM)
		detail.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		v.add_child(detail)
		v.add_child(Ui.gap(4))

# Read-only on purpose: the report mirrors what the machine already holds. It
# offers no buttons that change state, so evidence is collected in the tools
# and only read here.
func _build_forensics() -> void:
	var report := OSState.forensics_report()
	_body.add_child(Ui.label("READ-ONLY · collected from the machine, never written here", 9, DIM))

	var browser := _card()
	_body.add_child(browser[0])
	var bv: VBoxContainer = browser[1]
	var history: Array = report["browser"]
	bv.add_child(Ui.label("BROWSER HISTORY · %d PAGES" % history.size(), 9, DIM))
	if history.is_empty():
		bv.add_child(Ui.dim("No page has been opened in the Browser yet.", 10))
	for raw in history:
		var row: Dictionary = raw
		var line := HBoxContainer.new()
		line.add_theme_constant_override("separation", 8)
		line.add_child(Ui.pill(String(row.get("kind", "page")), Ui.ACCENT))
		var title := Ui.label(String(row.get("title", "")), 10, Ui.TEXT)
		title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		title.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		line.add_child(title)
		line.add_child(Ui.label(String(row.get("when", "")), 9, DIM))
		bv.add_child(line)

	var usb := _card()
	_body.add_child(usb[0])
	var uv: VBoxContainer = usb[1]
	var devices: Array = report["usb"]
	uv.add_child(Ui.label("USB HISTORY · %d EVENTS" % devices.size(), 9, DIM))
	if devices.is_empty():
		uv.add_child(Ui.dim("No removable device has been seen on this machine.", 10))
	for raw in devices:
		var row: Dictionary = raw
		uv.add_child(_row(String(row.get("device", "")), "%s · %s · %s · %s" % [String(row.get("action", "")), String(row.get("path", "")), String(row.get("user", "")), String(row.get("when", ""))]))

	var deleted := _card()
	_body.add_child(deleted[0])
	var dv: VBoxContainer = deleted[1]
	var gone: Array = report["deleted"]
	dv.add_child(Ui.label("DELETED FILES · %d" % gone.size(), 9, DIM))
	if gone.is_empty():
		dv.add_child(Ui.dim("Nothing has been deleted this shift.", 10))
	for raw in gone:
		var row: Dictionary = raw
		dv.add_child(_row(String(row.get("name", "")), "%s · %s bytes · %s · %s" % [String(row.get("path", "")), str(int(row.get("size", 0))), String(row.get("by", "")), String(row.get("when", ""))]))

	var linux := _card()
	_body.add_child(linux[0])
	var lv: VBoxContainer = linux[1]
	var hosts: Array = report["linux"]
	lv.add_child(Ui.label("LINUX HOSTS · %d" % hosts.size(), 9, DIM))
	if hosts.is_empty():
		lv.add_child(Ui.dim("Open a remote shell on a Linux host to add it here.", 10))
	for raw in hosts:
		var h: Dictionary = raw
		lv.add_child(_row(String(h.get("hostname", "")), "%s · %d shadow accounts · %d cron jobs · %d keys · %d auth lines" % [String(h.get("ip", "")), int(h.get("accounts", 0)), int(h.get("cron", 0)), (h.get("keys", []) as Array).size(), int(h.get("auth", 0))]))

	var images := _card()
	_body.add_child(images[0])
	var iv: VBoxContainer = images[1]
	var files: Array = report["images"]
	iv.add_child(Ui.label("COLLECTED FILES · %d" % files.size(), 9, DIM))
	if files.is_empty():
		iv.add_child(Ui.dim("Hash a file or record a finding to add it here.", 10))
	for raw in files:
		var row: Dictionary = raw
		iv.add_child(_row(String(row.get("name", "")), String(row.get("hash", "")) + " · " + String(row.get("when", ""))))

func _evidence_icon(kind: String) -> String:
	match kind:
		"file":
			return "file"
		"hash":
			return "hash"
		"finding":
			return "bug"
		"packet":
			return "activity"
		"log":
			return "notes"
	return "notes"

func _build_hypotheses() -> void:
	_body.add_child(Ui.dim("Write what you think happened. Confirm or reject it only when the evidence supports the answer.", 10))
	var input_row := HBoxContainer.new()
	input_row.add_theme_constant_override("separation", 8)
	_body.add_child(input_row)
	_note_input = LineEdit.new()
	_note_input.placeholder_text = "e.g. The beacon started after the invoice mail was opened"
	_note_input.custom_minimum_size = Vector2(0, 30)
	_note_input.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_note_input.add_theme_font_size_override("font_size", 11)
	_note_input.add_theme_stylebox_override("normal", Ui.box(Color(1, 1, 1, 0.05), 6, Color(1, 1, 1, 0.09)))
	_note_input.add_theme_stylebox_override("focus", Ui.box(Color(1, 1, 1, 0.07), 6, Color(Ui.ACCENT.r, Ui.ACCENT.g, Ui.ACCENT.b, 0.6)))
	_note_input.add_theme_color_override("font_color", Ui.TEXT)
	_note_input.add_theme_color_override("caret_color", Ui.ACCENT)
	_note_input.text_submitted.connect(_on_note_submitted)
	input_row.add_child(_note_input)
	_add_button = Button.new()
	_add_button.text = "Add"
	_add_button.focus_mode = Control.FOCUS_NONE
	_add_button.custom_minimum_size = Vector2(64, 30)
	_add_button.add_theme_font_size_override("font_size", 11)
	_add_button.add_theme_stylebox_override("normal", Ui.box(Color(Ui.ACCENT.r, Ui.ACCENT.g, Ui.ACCENT.b, 0.18), 6, Color(Ui.ACCENT.r, Ui.ACCENT.g, Ui.ACCENT.b, 0.38)))
	_add_button.add_theme_stylebox_override("hover", Ui.box(Color(Ui.ACCENT.r, Ui.ACCENT.g, Ui.ACCENT.b, 0.3), 6))
	_add_button.add_theme_stylebox_override("pressed", Ui.box(Color(Ui.ACCENT.r, Ui.ACCENT.g, Ui.ACCENT.b, 0.42), 6))
	_add_button.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	_add_button.pressed.connect(_on_note_added)
	input_row.add_child(_add_button)

	var notes := OSState.case_hypotheses()
	_body.add_child(Ui.label("%d HYPOTHESES" % notes.size(), 9, DIM))
	if notes.is_empty():
		_body.add_child(Ui.dim("No hypotheses yet. An open question is the start of an investigation.", 11))
	for raw in notes:
		var note: Dictionary = raw
		var parts := _card()
		_body.add_child(parts[0])
		var v: VBoxContainer = parts[1]
		var head := HBoxContainer.new()
		head.add_theme_constant_override("separation", 8)
		v.add_child(head)
		var ident := Ui.label(String(note["id"]), 10, DIM)
		ident.custom_minimum_size = Vector2(44, 0)
		head.add_child(ident)
		var text := Ui.label(String(note["text"]), 12, Ui.TEXT)
		text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		head.add_child(text)
		head.add_child(Ui.pill(String(note["status"]), _status_color(String(note["status"]))))
		var linked: Array = note["evidence"]
		var evidence := Ui.label("Evidence: " + (", ".join(PackedStringArray(linked)) if not linked.is_empty() else "none yet") + " · " + String(note["when"]) + " · " + String(note["by"]), 9, DIM)
		evidence.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		v.add_child(evidence)
		var actions := HBoxContainer.new()
		actions.add_theme_constant_override("separation", 6)
		v.add_child(actions)
		if String(note["status"]) != "Confirmed":
			actions.add_child(_note_action("Confirm", "Confirmed", String(note["id"])))
		if String(note["status"]) != "Rejected":
			actions.add_child(_note_action("Reject", "Rejected", String(note["id"])))
		if String(note["status"]) != "Open":
			actions.add_child(_note_action("Reopen", "Open", String(note["id"])))
		# Any collected evidence can be cited, not only the newest item: a checker
		# list next to each hypothesis is the point of the workspace.
		var choices: Array = []
		for raw_ev in OSState.case_evidence_register():
			var ev: Dictionary = raw_ev
			if linked.has(String(ev["id"])):
				continue
			choices.append(ev)
		var picker := OptionButton.new()
		picker.focus_mode = Control.FOCUS_NONE
		picker.custom_minimum_size = Vector2(190, 26)
		picker.add_theme_font_size_override("font_size", 10)
		if choices.is_empty():
			picker.add_item("No evidence left to cite")
			picker.disabled = true
		else:
			for raw_ev in choices:
				var ev: Dictionary = raw_ev
				picker.add_item(String(ev["id"]) + " · " + String(ev["title"]).left(30))
			picker.item_selected.connect(_on_evidence_picked.bind(String(note["id"]), choices))
		actions.add_child(picker)

func _status_color(status: String) -> Color:
	match status:
		"Confirmed":
			return Ui.OK
		"Rejected":
			return Ui.DANGER
	return Ui.ACCENT

func _note_action(text: String, next: String, id: String) -> Button:
	var b := Button.new()
	b.text = text
	b.focus_mode = Control.FOCUS_NONE
	b.custom_minimum_size = Vector2(0, 26)
	b.add_theme_font_size_override("font_size", 10)
	b.add_theme_stylebox_override("normal", Ui.box(Color(1, 1, 1, 0.05), 6))
	b.add_theme_stylebox_override("hover", Ui.box(Color(1, 1, 1, 0.1), 6))
	b.add_theme_stylebox_override("pressed", Ui.box(Color(1, 1, 1, 0.14), 6))
	b.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	b.set_meta("hypothesis_id", id)
	b.set_meta("hypothesis_action", next)
	b.pressed.connect(_on_status.bind(id, next))
	return b

func _hypothesis_action(next: String) -> Button:
	for raw in _body.find_children("*", "Button", true, false):
		var b := raw as Button
		if b.has_meta("hypothesis_action") and String(b.get_meta("hypothesis_action")) == next:
			return b
	return null

func _on_note_submitted(_text: String) -> void:
	_on_note_added()

func _on_note_added() -> void:
	if _note_input == null:
		return
	var row := OSState.case_add_hypothesis(_note_input.text)
	if row.is_empty():
		OSState.notify("Write the hypothesis first.")
		return
	OSState.notify("Hypothesis " + String(row["id"]) + " recorded.")
	_refresh()

func _on_status(id: String, next: String) -> void:
	if OSState.case_set_hypothesis(id, next):
		OSState.notify(id + " → " + next)
	_refresh()

func _on_evidence_picked(index: int, id: String, choices: Array) -> void:
	if index < 0 or index >= choices.size():
		return
	var ev: Dictionary = choices[index]
	if OSState.case_link_evidence(id, String(ev["id"])):
		OSState.notify(id + " cites " + String(ev["id"]) + ".")
	_refresh()

# The chain is a reading of the session: the indicator from the case, the host
# the alert queue names, the account that host reports, and the evidence the
# player has already collected. A missing step says so instead of inventing it.
func _chain_nodes() -> Array:
	var overview := OSState.case_overview()
	var indicators: Array = overview["indicators"]
	var indicator := ""
	for raw in indicators:
		var text := String(raw)
		if text.contains("."):
			indicator = text
			break
	if indicator == "" and not indicators.is_empty():
		indicator = String(indicators[0])
	var host_ip := ""
	var host_name := ""
	for raw in OSState.alerts:
		var alert: Dictionary = raw
		var candidate := String(alert.get("destination", ""))
		var host := OSState.host_by_ip(candidate)
		if host.is_empty():
			continue
		if host_ip == "" or String(alert.get("severity", "")) == "Critical":
			host_ip = candidate
			host_name = String(host.get("hostname", candidate))
	var account := ""
	if host_ip != "":
		var users: Array = OSState.host_by_ip(host_ip).get("users", [])
		if not users.is_empty():
			account = String(users[0])
	if account == "" and not (overview["accounts"] as Array).is_empty():
		account = String((overview["accounts"] as Array)[0])
	var evidence_id := ""
	var evidence_title := ""
	for raw in OSState.case_evidence_register():
		var ev: Dictionary = raw
		if String(ev.get("case", "")) != "" and evidence_id == "":
			evidence_id = String(ev["id"])
			evidence_title = String(ev["title"])
	if evidence_id == "":
		evidence_id = OSState.case_latest_evidence_id()
	return [
		{"kind": "Indicator", "value": indicator if indicator != "" else "none recorded", "sub": "case indicator", "tint": Ui.DANGER},
		{"kind": "Host", "value": host_name if host_name != "" else "no host yet", "sub": host_ip, "tint": Ui.WARN},
		{"kind": "Account", "value": account if account != "" else "no account yet", "sub": "signed in on the host", "tint": Ui.INFO},
		{"kind": "Evidence", "value": evidence_id if evidence_id != "" else "none yet", "sub": evidence_title, "tint": Ui.OK},
	]

func _build_graph() -> void:
	_body.add_child(Ui.dim("One reading of the case: the indicator that started it, the host it reached, the account it used and the evidence that proves it. A missing step stays empty until the work records it.", 10))
	var card := _card()
	_body.add_child(card[0])
	var v: VBoxContainer = card[1]
	v.add_child(Ui.label("ATTACK CHAIN", 9, DIM))
	var graph := ChainGraph.new()
	graph.nodes = _chain_nodes()
	v.add_child(graph)
	var listed := _card()
	_body.add_child(listed[0])
	var lv: VBoxContainer = listed[1]
	lv.add_child(Ui.label("EVIDENCE ON THE CHAIN", 9, DIM))
	var cited := 0
	for raw in OSState.case_evidence_register():
		var ev: Dictionary = raw
		if String(ev.get("case", "")) == "":
			continue
		cited += 1
		lv.add_child(_row(String(ev["id"]), String(ev["title"]) + " · " + String(ev["source"])))
	if cited == 0:
		lv.add_child(Ui.dim("No evidence is tied to the case yet. Hash a file, confirm a finding or correlate the case.", 10))

# Four boxes and three arrows. Drawn in code like every other icon in the
# shell, so the view needs no asset and no third-party graph library.
class ChainGraph:
	extends Control

	var nodes: Array = []

	func _init() -> void:
		custom_minimum_size = Vector2(0, 128)
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		if nodes.is_empty():
			return
		var box := Vector2(158, 66)
		var gap := 30.0
		var total := float(nodes.size()) * box.x + float(nodes.size() - 1) * gap
		var x := maxf(0.0, (size.x - total) / 2.0)
		var y := 18.0
		for i in range(nodes.size()):
			var entry: Dictionary = nodes[i]
			var tint: Color = entry.get("tint", Ui.ACCENT)
			var rect := Rect2(Vector2(x, y), box)
			Ui.box(Color(1, 1, 1, 0.04), 9, Color(tint.r, tint.g, tint.b, 0.5), 1).draw(get_canvas_item(), rect)
			draw_string(Ui.font(), Vector2(x + 10, y + 18), String(entry["kind"]).to_upper(), HORIZONTAL_ALIGNMENT_LEFT, -1, 8, Color(tint.r, tint.g, tint.b, 0.9))
			draw_string(Ui.font(), Vector2(x + 10, y + 40), _short(String(entry["value"]), 20), HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Ui.TEXT)
			draw_string(Ui.font(), Vector2(x + 10, y + 56), _short(String(entry.get("sub", "")), 25), HORIZONTAL_ALIGNMENT_LEFT, -1, 8, Ui.TEXT_FAINT)
			if i < nodes.size() - 1:
				var from := Vector2(x + box.x + 4, y + box.y / 2.0)
				var to := Vector2(x + box.x + gap - 5, y + box.y / 2.0)
				var line := Color(Ui.ACCENT.r, Ui.ACCENT.g, Ui.ACCENT.b, 0.55)
				draw_line(from, to, line, 1.5)
				draw_line(to, to + Vector2(-5, -3.5), line, 1.5)
				draw_line(to, to + Vector2(-5, 3.5), line, 1.5)
			x += box.x + gap

	func _short(text: String, limit: int) -> String:
		return text if text.length() <= limit else text.substr(0, limit - 1) + "…"
