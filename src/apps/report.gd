class_name ReportApp
extends Control

const BG := Color("#0a1120")
const LINE := Color("#1d2a41")
const DIM := Color("#8494b0")
const GOOD := Color("#5cd79a")

func _ready() -> void:
	OSState._build_mission()
	OSState.evidence_changed.connect(_on_evidence_changed)
	_build()

func _on_evidence_changed() -> void:
	_build.call_deferred()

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
	return "notes"

func _build() -> void:
	for c in get_children():
		remove_child(c)
		c.queue_free()
	var bg := ColorRect.new()
	bg.color = BG
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(bg)
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var root := VBoxContainer.new()
	add_child(root)
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.add_theme_constant_override("separation", 0)
	root.add_child(CyberUi.header("Assessment Report", "VANTA ReportForge · " + String(OSState.mission["id"]) + " · " + String(OSState.mission["client"]), "notes", GOOD))
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	root.add_child(scroll)
	var pad := MarginContainer.new()
	pad.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	pad.add_theme_constant_override("margin_left", 14)
	pad.add_theme_constant_override("margin_right", 14)
	pad.add_theme_constant_override("margin_top", 12)
	pad.add_theme_constant_override("margin_bottom", 14)
	scroll.add_child(pad)
	var v := VBoxContainer.new()
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.add_theme_constant_override("separation", 10)
	pad.add_child(v)
	var req := OSState.report_requirements()
	v.add_child(_mission_card(req))
	v.add_child(_checklist_card(req))
	v.add_child(_evidence_card())

func _mission_card(req: Dictionary) -> Control:
	var p := CyberUi.card(LINE)
	var v := CyberUi.inner(p, 14)
	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 10)
	v.add_child(top)
	var title := Ui.label(String(OSState.mission["title"]), 14, Ui.TEXT)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(title)
	top.add_child(Ui.pill(String(OSState.mission["id"]), Ui.ACCENT))
	top.add_child(Ui.pill("due " + String(OSState.mission["deadline"]), DIM))
	var brief := Ui.label(String(OSState.mission["brief"]), 10, DIM)
	brief.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	brief.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.add_child(brief)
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
	var pills := HBoxContainer.new()
	pills.add_theme_constant_override("separation", 6)
	v.add_child(pills)
	pills.add_child(Ui.pill(str(int(req["evidence"])) + " / " + str(int(req["evidence_needed"])) + " evidence", Ui.ACCENT))
	pills.add_child(Ui.pill("%d of %d findings reviewed" % [int(req["reviewed"]), int(req["findings"])], DIM))
	pills.add_child(Ui.pill("Lead " + String(OSState.mission["lead"]), DIM))
	if bool(req["submitted"]):
		v.add_child(Ui.label("Delivered. The report is with the client lead.", 11, Ui.OK))
	return p

func _checklist_card(req: Dictionary) -> Control:
	var p := CyberUi.card(LINE)
	var v := CyberUi.inner(p, 14)
	v.add_child(Ui.label("REPORT CHECKLIST", 9, DIM))
	_step(v, 1, "Export the evidence summary", "t6", 2, "Write the appendix from the evidence collected so far.", req, OSState.report_export)
	_step(v, 2, "Write the executive summary", "t7", 0, "Needs " + str(int(req["evidence_needed"])) + " pieces of evidence before it can be written.", req, OSState.report_write_summary)
	_step(v, 3, "Document each finding", "t7", 1, "Every finding on the ACME hosts has to be reviewed in VulnScope first.", req, OSState.report_document_findings)
	_step(v, 4, "Submit the report to the client lead", "t7", 2, "Finish the remaining assessment tasks before submitting.", req, OSState.report_submit)
	return p

func _step(v: VBoxContainer, number: int, title: String, task: String, index: int, hint: String, req: Dictionary, callback: Callable) -> void:
	var done := OSState.objective_done(task, index)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	v.add_child(row)
	var badge := Ui.pill("STEP " + str(number), Ui.OK if done else DIM)
	badge.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(badge)
	var text := VBoxContainer.new()
	text.add_theme_constant_override("separation", -2)
	text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(text)
	text.add_child(Ui.label(title, 12, Ui.TEXT if done else Ui.TEXT_DIM))
	text.add_child(Ui.label(hint, 9, DIM))
	var button := Button.new()
	button.text = "Filed" if done else "Run"
	button.focus_mode = Control.FOCUS_NONE
	button.disabled = done or bool(req["submitted"])
	button.custom_minimum_size = Vector2(84, 28)
	button.add_theme_font_size_override("font_size", 11)
	button.add_theme_color_override("font_color", Ui.OK if done else Ui.ACCENT)
	button.add_theme_color_override("font_hover_color", Ui.TEXT)
	button.add_theme_stylebox_override("normal", Ui.box(Color(GOOD.r, GOOD.g, GOOD.b, 0.14), 6, Color(GOOD.r, GOOD.g, GOOD.b, 0.34)))
	button.add_theme_stylebox_override("hover", Ui.box(Color(GOOD.r, GOOD.g, GOOD.b, 0.26), 6))
	button.add_theme_stylebox_override("pressed", Ui.box(Color(GOOD.r, GOOD.g, GOOD.b, 0.38), 6))
	button.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	button.pressed.connect(callback)
	row.add_child(button)

func _evidence_card() -> Control:
	var p := CyberUi.card(LINE)
	var v := CyberUi.inner(p, 14)
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 8)
	v.add_child(head)
	var title := Ui.label("Evidence", 12, Ui.TEXT)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(title)
	head.add_child(Ui.pill(str(OSState.evidence.size()) + " items", Ui.ACCENT))
	if OSState.evidence.is_empty():
		v.add_child(Ui.label("Nothing collected yet. Every tool on this workstation can produce evidence.", 10, DIM))
		return p
	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(0, 230)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	v.add_child(scroll)
	var list := VBoxContainer.new()
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list.add_theme_constant_override("separation", 4)
	scroll.add_child(list)
	var items: Array = OSState.evidence.duplicate()
	items.reverse()
	for e in items:
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 8)
		list.add_child(row)
		var icon := UiIcon.new(_evidence_icon(String(e["kind"])), 13, Ui.ACCENT)
		icon.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		row.add_child(icon)
		var col := VBoxContainer.new()
		col.add_theme_constant_override("separation", -2)
		col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(col)
		col.add_child(Ui.label(String(e["title"]), 10, Ui.TEXT))
		col.add_child(Ui.label(String(e["id"]) + " · " + String(e["source"]) + " · " + String(e["when"]), 9, DIM))
	return p
