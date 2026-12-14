class_name ReportApp
extends Control

const BG := Color("#0d1017")
const LINE := Color("#2b3140")
const DIM := Color("#a6adbb")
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
		"capture":
			return "image"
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
	root.add_child(CyberUi.header(Loc.t("report.title", "Assessment Report"), Loc.t("report.brand", "VANTA ReportForge") + " · " + String(OSState.mission["id"]) + " · " + String(OSState.mission["client"]), "notes", GOOD))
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
	OSState.report_write_document()
	v.add_child(_mission_card(req))
	v.add_child(_document_card())
	v.add_child(_checklist_card(req))
	v.add_child(_evidence_card())
	var bundle := _bundle_card()
	if bundle != null:
		v.add_child(bundle)
	if bool(req["submitted"]):
		v.add_child(_review_card())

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
	# The case chain is invisible state unless an app shows it, so this is where
	# a player sees which of the four tools is still missing.
	var case_now := OSState.case_progress()
	pills.add_child(Ui.pill("Case %d of %d tools" % [int(case_now["done"]), int(case_now["total"])], Ui.OK if bool(case_now["complete"]) else Ui.WARN))
	pills.add_child(Ui.pill("Lead " + String(OSState.mission["lead"]), DIM))
	if bool(req["submitted"]):
		v.add_child(Ui.label("Delivered. The report is with the client lead.", 11, Ui.OK))
	return p

func _document_card() -> Control:
	var p := CyberUi.card(LINE)
	var v := CyberUi.inner(p, 14)
	var path := OSState.report_path()
	var node := OSState.resolve(path)
	var content := String(node.get("content", ""))
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 8)
	v.add_child(head)
	var title := Ui.label("Report document", 12, Ui.TEXT)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(title)
	head.add_child(Ui.pill(_bytes_text(content.to_utf8_buffer().size()), Ui.ACCENT))
	var req := OSState.report_requirements()
	var status := "Draft"
	if bool(req["submitted"]):
		status = "Submitted"
	elif bool(req["summary"]) and bool(req["findings_done"]):
		status = "Final"
	var meta := Ui.label(path + "  ·  " + status, 9, DIM)
	meta.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	v.add_child(meta)
	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(0, 168)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	v.add_child(scroll)
	var preview := Ui.label(_first_lines(content, 40), 9, Ui.TEXT_DIM)
	preview.add_theme_font_override("font", Ui.mono())
	preview.autowrap_mode = TextServer.AUTOWRAP_OFF
	preview.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(preview)
	var buttons := HBoxContainer.new()
	buttons.add_theme_constant_override("separation", 8)
	v.add_child(buttons)
	var open_doc := CyberUi.action_button("Open document", Color("#8b9dff"))
	open_doc.custom_minimum_size = Vector2(0, 30)
	open_doc.pressed.connect(_open_path.bind(path))
	buttons.add_child(open_doc)
	var open_folder := Ui.flat_button("Show in File Explorer", 11)
	open_folder.custom_minimum_size = Vector2(0, 30)
	open_folder.pressed.connect(_open_path.bind(OSState.client_folder()))
	buttons.add_child(open_folder)
	return p

# The review is the difference between "the boxes were ticked" and "the work
# holds up". It reads the delivered state, so it cannot be gamed by wording.
func _review_card() -> Control:
	var review := OSState.report_review_saved()
	if review.is_empty():
		review = OSState.report_review()
	var p := CyberUi.card(LINE)
	var v := CyberUi.inner(p, 14)
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 8)
	v.add_child(head)
	var title := Ui.label("Quality review", 12, Ui.TEXT)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(title)
	var score := int(review.get("score", 0))
	var tone := Ui.OK if score >= 75 else (Ui.WARN if score >= 55 else Ui.DANGER)
	head.add_child(Ui.pill(str(score) + " / 100 · " + String(review.get("grade", "Weak")), tone))
	for raw in (review.get("checks", []) as Array):
		var check: Dictionary = raw
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 8)
		v.add_child(row)
		var mark := Ui.icon("check" if bool(check["ok"]) else "dot", 10, Ui.OK if bool(check["ok"]) else Ui.WARN)
		mark.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		row.add_child(mark)
		var label := Ui.label(String(check["label"]), 10, Ui.TEXT if bool(check["ok"]) else Ui.TEXT_DIM)
		label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(label)
		row.add_child(Ui.label(String(check["detail"]), 9, DIM))
	var gaps: Array = review.get("gaps", [])
	if not gaps.is_empty():
		v.add_child(Ui.label("Next time: " + ", ".join(PackedStringArray(gaps)) + ".", 9, DIM))
	return p

func _bundle_card() -> Control:
	var bundle := OSState.report_bundle()
	if bundle == "":
		return null
	var p := CyberUi.card(LINE)
	var v := CyberUi.inner(p, 14)
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 8)
	v.add_child(head)
	var title := Ui.label("Delivery bundle", 12, Ui.TEXT)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(title)
	head.add_child(Ui.pill(bundle, Ui.OK))
	v.add_child(Ui.label("%s  ·  delivered to %s" % [_bytes_text(OSState.archive_size(bundle)), String(OSState.mission["lead"])], 9, DIM))
	for entry in OSState.archive_entries(bundle):
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 8)
		v.add_child(row)
		var icon := UiIcon.new("bin" if bool(entry["dir"]) else "file", 12, Ui.TEXT_DIM)
		icon.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		row.add_child(icon)
		var name_label := Ui.label(String(entry["name"]), 10, Ui.TEXT_DIM)
		name_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		name_label.add_theme_font_override("font", Ui.mono())
		row.add_child(name_label)
		row.add_child(Ui.label("" if bool(entry["dir"]) else _bytes_text(int(entry["bytes"])), 9, DIM))
	var open_bundle := CyberUi.action_button("Open in Archive Manager", Color("#c8b48a"))
	open_bundle.custom_minimum_size = Vector2(0, 30)
	open_bundle.pressed.connect(_open_bundle.bind(bundle))
	v.add_child(open_bundle)
	return p

func _open_path(path: String) -> void:
	var layer = get_tree().get_first_node_in_group("window_layer")
	if layer == null:
		return
	if OSState.resolve(path).is_empty():
		OSState.notify("That path is gone from the file system.")
		return
	if OSState.resolve(path)["type"] == "folder":
		layer.open("explorer", {"path": path})
	else:
		layer.open("viewer", {"path": path})

func _open_bundle(bundle: String) -> void:
	var layer = get_tree().get_first_node_in_group("window_layer")
	if layer == null:
		return
	layer.open("archive", {"archive": bundle})

func _first_lines(text: String, limit: int) -> String:
	var lines := text.split("\n")
	var out: Array = []
	for i in range(mini(lines.size(), limit)):
		out.append(String(lines[i]))
	var joined := "\n".join(PackedStringArray(out))
	if lines.size() > limit:
		joined += "\n…"
	return joined

func _bytes_text(bytes: int) -> String:
	if bytes < 1024:
		return "%d B" % bytes
	if bytes < 1024 * 1024:
		return "%.1f KB" % (float(bytes) / 1024.0)
	return "%.1f MB" % (float(bytes) / (1024.0 * 1024.0))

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

func _capture_screen() -> void:
	OSState.notify(OSState.capture_screen(self, "Assessment Report"))

func _evidence_card() -> Control:
	var p := CyberUi.card(LINE)
	var v := CyberUi.inner(p, 14)
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 8)
	v.add_child(head)
	var title := Ui.label("Evidence", 12, Ui.TEXT)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(title)
	var capture := CyberUi.action_button("  Capture screen  ", Ui.ACCENT)
	capture.custom_minimum_size = Vector2(0, 26)
	capture.tooltip_text = "Save what is on screen into the evidence list"
	capture.pressed.connect(_capture_screen)
	head.add_child(capture)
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
