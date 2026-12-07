class_name CareerApp
extends Control

const BG := Color("#0d1017")
const CARD := Color("#161a24")
const LINE := Color("#2b3140")
const DIM := Color("#a6adbb")
const GOLD := Color("#ffd98a")

func _ready() -> void:
	OSState._build_career()
	OSState.career_changed.connect(_on_changed)
	OSState.evidence_changed.connect(_on_changed)
	_build()

func _on_changed() -> void:
	if is_inside_tree():
		_build.call_deferred()

func _build() -> void:
	for c in get_children():
		remove_child(c)
		c.queue_free()
	var bg := ColorRect.new()
	bg.color = BG
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(bg)
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var path := OSState.career_path()
	var root := VBoxContainer.new()
	add_child(root)
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.add_theme_constant_override("separation", 0)
	root.add_child(CyberUi.header("Career", "VANTA People · " + String(path["team"]) + " · " + String(path["name"]), "user", GOLD))
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	root.add_child(scroll)
	# A career page is a form, not a dashboard: cap the column so the rows keep
	# a readable line length on a maximized window.
	var center := CenteredWidth.new()
	center.setup(1000.0)
	center.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(center)
	var pad := MarginContainer.new()
	pad.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	pad.add_theme_constant_override("margin_left", 14)
	pad.add_theme_constant_override("margin_right", 14)
	pad.add_theme_constant_override("margin_top", 12)
	pad.add_theme_constant_override("margin_bottom", 14)
	center.add_child(pad)
	var v := VBoxContainer.new()
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.add_theme_constant_override("separation", 10)
	pad.add_child(v)
	v.add_child(_identity_card(path))
	var columns := HBoxContainer.new()
	columns.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	columns.add_theme_constant_override("separation", 10)
	v.add_child(columns)
	var left := VBoxContainer.new()
	left.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	left.add_theme_constant_override("separation", 10)
	columns.add_child(left)
	var right := VBoxContainer.new()
	right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right.add_theme_constant_override("separation", 10)
	columns.add_child(right)
	_reputation_card(left)
	_competencies_card(left)
	_certifications_card(left)
	_ladder_card(right, path)
	_paths_card(right, path)
	_reviews_card(right)

func _identity_card(path: Dictionary) -> Control:
	var p := CyberUi.card(LINE)
	var v := CyberUi.inner(p, 14)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	v.add_child(row)
	row.add_child(UiIcon.new("user", 46, GOLD))
	var who := VBoxContainer.new()
	who.add_theme_constant_override("separation", 1)
	who.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(who)
	who.add_child(Ui.label(OSState.user_name, 16, Ui.TEXT))
	who.add_child(Ui.label(OSState.career_title() + " · " + String(path["name"]), 11, Ui.TEXT_DIM))
	who.add_child(Ui.label("Badge " + String(OSState.career["badge"]) + " · joined " + String(OSState.career["started"]) + " · VANTA Security", 9, Ui.TEXT_FAINT))
	var stats := HBoxContainer.new()
	stats.add_theme_constant_override("separation", 6)
	row.add_child(stats)
	stats.add_child(Ui.pill(OSState.career_salary_text() + " / year", Ui.OK))
	stats.add_child(Ui.pill(str(int(OSState.career["delivered"])) + " delivered", Ui.ACCENT))
	stats.add_child(Ui.pill(str(OSState.certification_count()) + " certifications", GOLD))
	stats.add_child(Ui.pill("score " + str(OSState.career_score()), Ui.TEXT_DIM))
	return p

func _reputation_card(parent: Container) -> void:
	var p := CyberUi.card(LINE)
	var v := CyberUi.inner(p, 14)
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 8)
	v.add_child(head)
	var title := Ui.label("Reputation", 12, Ui.TEXT)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(title)
	head.add_child(Ui.pill("live from your work", DIM))
	var rep := OSState.career_reputation()
	var dims := [
		["Technical ability", "technical", "Evidence, findings and tool coverage", Ui.ACCENT],
		["Investigation", "investigation", "Mission objectives completed", Ui.OK],
		["Accuracy", "accuracy", "Findings reviewed against the total", Color("#f7ce63")],
		["Reporting", "reporting", "Report steps filed", Ui.OK],
		["Communication", "communication", "Tasks, chat and delivery", Color("#b197fc")],
		["Scope discipline", "scope", "Breaches logged against the engagement", Color("#ff9f6e")],
	]
	for d in dims:
		var value := int(rep[String(d[1])])
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 8)
		v.add_child(row)
		var label := Ui.label(String(d[0]), 10, Ui.TEXT)
		label.custom_minimum_size = Vector2(124, 0)
		row.add_child(label)
		var track := PanelContainer.new()
		track.add_theme_stylebox_override("panel", Ui.box(Color(1, 1, 1, 0.07), 3))
		track.custom_minimum_size = Vector2(0, 6)
		track.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		track.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		row.add_child(track)
		var bar := ColorRect.new()
		bar.color = d[3]
		bar.anchor_right = float(value) / 100.0
		bar.anchor_bottom = 1.0
		track.add_child(bar)
		var number := Ui.label(str(value), 10, Ui.TEXT_DIM)
		number.custom_minimum_size = Vector2(28, 0)
		number.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		row.add_child(number)
		var hint := Ui.label(String(d[2]), 8, Ui.TEXT_FAINT)
		hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		hint.custom_minimum_size = Vector2(124, 0)
		v.add_child(hint)
	return

# A competency is not a separate progression bar: it is a second reading of
# evidence, findings, alerts and lessons the player already produced.
func _competencies_card(parent: Container) -> void:
	var p := CyberUi.card(LINE)
	var v := CyberUi.inner(p, 14)
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 8)
	v.add_child(head)
	var title := Ui.label("Competencies", 12, Ui.TEXT)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(title)
	var top := OSState.strongest_competency()
	head.add_child(Ui.pill("strongest · " + String(top.get("label", "—")), Ui.ACCENT))
	for raw in OSState.competency_profile():
		var entry: Dictionary = raw
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 8)
		v.add_child(row)
		var label := Ui.label(String(entry["label"]), 10, Ui.TEXT)
		label.custom_minimum_size = Vector2(150, 0)
		row.add_child(label)
		var track := PanelContainer.new()
		track.add_theme_stylebox_override("panel", Ui.box(Color(1, 1, 1, 0.07), 3))
		track.custom_minimum_size = Vector2(0, 6)
		track.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		track.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		row.add_child(track)
		var bar := ColorRect.new()
		bar.color = GOLD if String(entry["id"]) == "reporting" else Ui.ACCENT
		bar.anchor_right = float(int(entry["value"])) / 100.0
		bar.anchor_bottom = 1.0
		track.add_child(bar)
		var number := Ui.label(str(int(entry["value"])), 10, Ui.TEXT_DIM)
		number.custom_minimum_size = Vector2(28, 0)
		number.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		row.add_child(number)
		var hint := Ui.label(String(entry["hint"]), 8, Ui.TEXT_FAINT)
		hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		hint.custom_minimum_size = Vector2(150, 0)
		v.add_child(hint)
	v.add_child(Ui.gap(2))
	v.add_child(Ui.label("ROLE FIT", 9, DIM))
	for track in OSState.career_paths:
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 8)
		v.add_child(row)
		var name_label := Ui.label(String(track["name"]), 10, Ui.TEXT if String(track["id"]) == String(OSState.career_path()["id"]) else Ui.TEXT_DIM)
		name_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(name_label)
		var fit := OSState.role_fit(String(track["id"]))
		row.add_child(Ui.pill(str(fit) + "%", Ui.OK if fit >= 70 else (Ui.WARN if fit >= 40 else Ui.TEXT_FAINT)))

func _ladder_card(parent: Container, path: Dictionary) -> void:
	var p := CyberUi.card(LINE)
	var v := CyberUi.inner(p, 14)
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 8)
	v.add_child(head)
	var title := Ui.label("Promotion ladder", 12, Ui.TEXT)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(title)
	head.add_child(Ui.pill("score " + str(OSState.career_score()) + " / 100", Ui.ACCENT))
	var ladder: Array = path["ladder"]
	var rank := int(OSState.career["rank"])
	for i in range(ladder.size()):
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 8)
		row.custom_minimum_size = Vector2(0, 22)
		v.add_child(row)
		var color := Ui.OK if i < rank else (Ui.ACCENT if i == rank else Ui.TEXT_FAINT)
		var dot := UiIcon.new("dot", 8, color)
		dot.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		row.add_child(dot)
		var name_label := Ui.label(String(ladder[i]), 10, Ui.TEXT if i <= rank else Ui.TEXT_DIM)
		name_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(name_label)
		var state := "Passed" if i < rank else ("Current" if i == rank else "Ahead")
		row.add_child(Ui.pill(state, color))
	v.add_child(Ui.gap(2))
	var reqs := OSState.career_requirements()
	if reqs.is_empty():
		v.add_child(Ui.label("You are at the top of this ladder. The next step is a different track.", 10, Ui.TEXT_DIM))
		return
	v.add_child(Ui.label("NEXT REVIEW REQUIRES", 9, DIM))
	for r in reqs:
		var met := bool(r["met"])
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 8)
		v.add_child(row)
		var icon := UiIcon.new("dot", 7, Ui.OK if met else Ui.TEXT_FAINT)
		icon.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		row.add_child(icon)
		row.add_child(Ui.label(String(r["text"]), 10, Ui.TEXT if met else Ui.TEXT_DIM))
	var button := CyberUi.action_button("Request promotion review", Ui.OK if OSState.can_promote() else DIM)
	button.disabled = not OSState.can_promote()
	button.pressed.connect(_promote)
	v.add_child(button)

func _promote() -> void:
	OSState.promote()

func _certifications_card(parent: Container) -> void:
	var p := CyberUi.card(LINE)
	var v := CyberUi.inner(p, 14)
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 8)
	v.add_child(head)
	var title := Ui.label("Certifications", 12, Ui.TEXT)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(title)
	head.add_child(Ui.pill(str(OSState.certification_count()) + " of " + str(OSState.certifications.size()) + " earned", GOLD))
	for cert in OSState.certifications:
		var status: Dictionary = OSState.cert_status(cert)
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 8)
		v.add_child(row)
		var name_label := Ui.label(String(cert["name"]), 11, Ui.TEXT if bool(status["earned"]) else Ui.TEXT_DIM)
		name_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		name_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		row.add_child(name_label)
		row.add_child(Ui.pill(String(cert["short"]), Ui.OK if bool(status["earned"]) else DIM))
		if bool(status["earned"]):
			v.add_child(Ui.label("Earned " + String(cert["earned"]) + " · " + String(cert["note"]), 9, Ui.OK))
			continue
		v.add_child(Ui.label("Knowledge base %d/%d · %d/%d evidence · %d/%d findings reviewed" % [int(status["topics"]), int(status["topics_total"]), int(status["evidence"]), int(status["evidence_needed"]), int(status["reviewed"]), int(status["reviewed_needed"])], 9, DIM))
		var actions := HBoxContainer.new()
		actions.add_theme_constant_override("separation", 6)
		v.add_child(actions)
		actions.add_child(CyberUi.action_button("Open knowledge base", Ui.ACCENT))
		var study_button: Button = actions.get_child(0)
		study_button.pressed.connect(_open_knowledge_base)
		var exam := CyberUi.action_button("Take exam", Ui.OK if bool(status["ready"]) else DIM)
		exam.disabled = not bool(status["ready"])
		exam.pressed.connect(_exam.bind(String(cert["id"])))
		actions.add_child(exam)
		v.add_child(Ui.gap(2))

func _exam(id: String) -> void:
	OSState.take_cert_exam(id)

func _open_knowledge_base() -> void:
	var layer = get_tree().get_first_node_in_group("window_layer")
	if layer != null:
		layer.open("browser", {"page": "intranet/kb"})

func _paths_card(parent: Container, current: Dictionary) -> void:
	var p := CyberUi.card(LINE)
	var v := CyberUi.inner(p, 14)
	v.add_child(Ui.label("Career tracks", 12, Ui.TEXT))
	v.add_child(Ui.label("A transfer moves you to another ladder at its first rank. Certifications and delivery history carry over.", 9, DIM))
	for track in OSState.career_paths:
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 8)
		v.add_child(row)
		var icon := UiIcon.new(String(track["icon"]), 14, Color(track["tint"]))
		icon.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		row.add_child(icon)
		var text := VBoxContainer.new()
		text.add_theme_constant_override("separation", -1)
		text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(text)
		var name_row := HBoxContainer.new()
		name_row.add_theme_constant_override("separation", 6)
		text.add_child(name_row)
		name_row.add_child(Ui.label(String(track["name"]) + " · " + String(track["team"]), 10, Ui.TEXT))
		name_row.add_child(Ui.pill("fit " + str(OSState.role_fit(String(track["id"]))) + "%", Ui.TEXT_FAINT))
		var summary := Ui.label(String(track["summary"]), 8, Ui.TEXT_FAINT)
		summary.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		text.add_child(summary)
		if String(track["id"]) == String(current["id"]):
			row.add_child(Ui.pill("Current", Ui.ACCENT))
		else:
			var transfer := CyberUi.action_button("Transfer", Ui.TEXT_DIM)
			transfer.custom_minimum_size = Vector2(72, 0)
			transfer.pressed.connect(_transfer.bind(String(track["id"])))
			row.add_child(transfer)

func _transfer(id: String) -> void:
	OSState.choose_path(id)

func _reviews_card(parent: Container) -> void:
	var p := CyberUi.card(LINE)
	var v := CyberUi.inner(p, 14)
	v.add_child(Ui.label("Career record", 12, Ui.TEXT))
	for entry in OSState.career_history():
		var row := VBoxContainer.new()
		row.add_theme_constant_override("separation", -1)
		v.add_child(row)
		row.add_child(Ui.label(String(entry["title"]), 10, Ui.TEXT))
		row.add_child(Ui.label(String(entry["date"]), 9, Ui.TEXT_FAINT))
		var detail := Ui.label(String(entry["detail"]), 9, DIM)
		detail.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		row.add_child(detail)
		v.add_child(Ui.gap(3))
