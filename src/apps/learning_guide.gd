class_name LearningGuideApp
extends Control

# The Learning Guide reads the same state Normal Mode runs on. It never unlocks
# anything and it never performs an operation for the player: it explains what
# exists, what a step is waiting for, and why it matters.

const BG := Color("#0d1017")
const SIDE := Color("#0a111e")
const LINE := Color("#2b3140")
const DIM := Color("#a6adbb")
const GREEN := Color("#5cd79a")
const SIDE_W := 306.0

var _view := "lesson"
var _lesson := ""
var _why_open := false
var _behind_open := false
var _improve_open := false
var _signature := ""
var _side: VBoxContainer
var _main: VBoxContainer
var _timer: Timer

func _ready() -> void:
	_lesson = OSState.learning_active()
	var bg := ColorRect.new()
	bg.color = BG
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(bg)
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var root := VBoxContainer.new()
	add_child(root)
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.add_theme_constant_override("separation", 0)
	root.add_child(CyberUi.header("Learning Guide", "The same machine, explained while you work", "grid", GREEN))
	var row := HBoxContainer.new()
	row.size_flags_vertical = Control.SIZE_EXPAND_FILL
	row.add_theme_constant_override("separation", 0)
	root.add_child(row)
	var side_panel := PanelContainer.new()
	side_panel.custom_minimum_size = Vector2(SIDE_W, 0)
	side_panel.add_theme_stylebox_override("panel", Ui.box(SIDE, 0, Color(1, 1, 1, 0.06)))
	row.add_child(side_panel)
	var side_pad := MarginContainer.new()
	side_pad.add_theme_constant_override("margin_left", 12)
	side_pad.add_theme_constant_override("margin_right", 12)
	side_pad.add_theme_constant_override("margin_top", 12)
	side_pad.add_theme_constant_override("margin_bottom", 12)
	side_panel.add_child(side_pad)
	var side_scroll := ScrollContainer.new()
	side_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	side_pad.add_child(side_scroll)
	_side = VBoxContainer.new()
	_side.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_side.add_theme_constant_override("separation", 6)
	side_scroll.add_child(_side)
	var scroll := ScrollContainer.new()
	scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	row.add_child(scroll)
	var pad := MarginContainer.new()
	pad.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	pad.add_theme_constant_override("margin_left", 18)
	pad.add_theme_constant_override("margin_right", 18)
	pad.add_theme_constant_override("margin_top", 14)
	pad.add_theme_constant_override("margin_bottom", 18)
	scroll.add_child(pad)
	_main = VBoxContainer.new()
	_main.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_main.add_theme_constant_override("separation", 10)
	pad.add_child(_main)
	_timer = Timer.new()
	_timer.wait_time = 0.5
	_timer.autostart = true
	_timer.timeout.connect(_tick)
	add_child(_timer)
	_signature = _state_signature()
	_rebuild()

func _tick() -> void:
	if not is_visible_in_tree():
		return
	OSState.learning_sync()
	var now := _state_signature()
	if now != _signature:
		_signature = now
		_rebuild()

func _state_signature() -> String:
	var parts: Array = []
	for raw in OSState.learning_lessons():
		var lesson: Dictionary = raw
		parts.append("%s|%d|%d|%s" % [String(lesson["id"]), (lesson["done_steps"] as Array).size(), int(lesson["hints"]), str(bool(lesson["complete"]))])
	parts.append(OSState.session_user())
	parts.append(str(OSState.denial_count))
	parts.append(str(_view))
	parts.append(str(_why_open))
	parts.append(str(_behind_open))
	parts.append(str(_improve_open))
	parts.append(OSState.learning_assessment_lesson())
	parts.append(str(OSState.learning_assessment_active()))
	return ";".join(PackedStringArray(parts))

func _clear(node: Node) -> void:
	for child in node.get_children():
		node.remove_child(child)
		child.queue_free()

func _rebuild() -> void:
	if _side == null or _main == null:
		return
	_clear(_side)
	_clear(_main)
	_build_side()
	match _view:
		"glossary":
			_build_glossary()
		"commands":
			_build_commands()
		"apps":
			_build_apps()
		_:
			_build_lesson()

func _build_side() -> void:
	var overall := OSState.learning_overall()
	_side.add_child(Ui.label("Lessons", 13, Ui.TEXT))
	_side.add_child(Ui.dim("%d of %d complete · %d of %d steps" % [int(overall["lessons_done"]), int(overall["lessons"]), int(overall["steps"]), int(overall["total_steps"])], 10))
	_side.add_child(Ui.gap(4))
	for raw in OSState.learning_lessons():
		var lesson: Dictionary = raw
		var id := String(lesson["id"])
		var button := Button.new()
		button.flat = false
		button.focus_mode = Control.FOCUS_NONE
		button.custom_minimum_size = Vector2(0, 52)
		button.tooltip_text = String(lesson["summary"])
		var selected := id == _lesson and _view == "lesson"
		var fill := Color(1, 1, 1, 0.09) if selected else Color(1, 1, 1, 0.035)
		var edge := Color(GREEN.r, GREEN.g, GREEN.b, 0.55) if selected else Color(1, 1, 1, 0.06)
		button.add_theme_stylebox_override("normal", Ui.box(fill, 8, edge))
		button.add_theme_stylebox_override("hover", Ui.box(Color(1, 1, 1, 0.1), 8, Color(GREEN.r, GREEN.g, GREEN.b, 0.4)))
		button.add_theme_stylebox_override("pressed", Ui.box(Color(1, 1, 1, 0.12), 8, GREEN))
		button.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
		button.pressed.connect(_on_lesson_pressed.bind(id))
		var margin := MarginContainer.new()
		margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
		margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		margin.add_theme_constant_override("margin_left", 10)
		margin.add_theme_constant_override("margin_right", 10)
		margin.add_theme_constant_override("margin_top", 6)
		margin.add_theme_constant_override("margin_bottom", 6)
		button.add_child(margin)
		var v := VBoxContainer.new()
		v.mouse_filter = Control.MOUSE_FILTER_IGNORE
		v.add_theme_constant_override("separation", 2)
		margin.add_child(v)
		var head := HBoxContainer.new()
		head.mouse_filter = Control.MOUSE_FILTER_IGNORE
		head.add_theme_constant_override("separation", 6)
		v.add_child(head)
		var mark := Ui.label("✓", 11, GREEN) if bool(lesson["complete"]) else Ui.label("·", 11, Ui.TEXT_FAINT)
		mark.mouse_filter = Control.MOUSE_FILTER_IGNORE
		head.add_child(mark)
		var title := Ui.label(String(lesson["title"]), 11, Ui.TEXT)
		title.mouse_filter = Control.MOUSE_FILTER_IGNORE
		title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		head.add_child(title)
		var meta := "%d/%d steps · %s" % [(lesson["done_steps"] as Array).size(), int(lesson["total_steps"]), String(lesson["app"])]
		var sub := Ui.label(meta, 9, Ui.TEXT_FAINT)
		sub.mouse_filter = Control.MOUSE_FILTER_IGNORE
		v.add_child(sub)
		_side.add_child(button)
	_side.add_child(Ui.gap(8))
	_side.add_child(Ui.label("Reference", 13, Ui.TEXT))
	_side.add_child(Ui.gap(2))
	_side.add_child(_view_button("Glossary", "glossary", "Definitions of the terms in play"))
	_side.add_child(_view_button("Command explanations", "commands", "What each shell command does"))
	_side.add_child(_view_button("Application explanations", "apps", "What each tool is for"))
	_side.add_child(Ui.gap(8))
	_side.add_child(Ui.dim(LearningCatalog.HINT_PENALTY_NOTE, 9))

func _view_button(text: String, view: String, hint: String) -> Button:
	var button := Button.new()
	button.flat = false
	button.focus_mode = Control.FOCUS_NONE
	button.custom_minimum_size = Vector2(0, 40)
	button.add_theme_stylebox_override("normal", Ui.box(Color(1, 1, 1, 0.08 if _view == view else 0.03), 8, Color(1, 1, 1, 0.06)))
	button.add_theme_stylebox_override("hover", Ui.box(Color(1, 1, 1, 0.1), 8, Color(1, 1, 1, 0.12)))
	button.add_theme_stylebox_override("pressed", Ui.box(Color(1, 1, 1, 0.12), 8, GREEN))
	button.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	button.pressed.connect(_on_view_pressed.bind(view))
	var margin := MarginContainer.new()
	margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	margin.add_theme_constant_override("margin_left", 10)
	margin.add_theme_constant_override("margin_top", 5)
	margin.add_theme_constant_override("margin_bottom", 5)
	button.add_child(margin)
	var v := VBoxContainer.new()
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_theme_constant_override("separation", 1)
	margin.add_child(v)
	var title := Ui.label(text, 11, Ui.TEXT)
	title.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_child(title)
	var sub := Ui.label(hint, 9, Ui.TEXT_FAINT)
	sub.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_child(sub)
	return button

func _on_lesson_pressed(id: String) -> void:
	_lesson = id
	_view = "lesson"
	_why_open = false
	OSState.learning_start_lesson(id)
	_signature = _state_signature()
	_rebuild()

func _on_view_pressed(view: String) -> void:
	_view = view
	_signature = _state_signature()
	_rebuild()

func _on_start_assessment(lesson_id: String) -> void:
	_lesson = lesson_id
	_view = "lesson"
	_why_open = false
	if OSState.learning_start_assessment(lesson_id):
		_signature = ""
		_rebuild()

func _on_finish_assessment() -> void:
	OSState.learning_finish_assessment()
	_signature = ""
	_rebuild()

func _lesson_data() -> Dictionary:
	for raw in OSState.learning_lessons():
		var lesson: Dictionary = raw
		if String(lesson["id"]) == _lesson:
			return lesson
	return {}

func _build_lesson() -> void:
	var lesson := _lesson_data()
	if lesson.is_empty():
		_main.add_child(CyberUi.empty("grid", "No lesson selected", "Pick a lesson on the left to begin."))
		return
	var id := String(lesson["id"])
	var steps: Array = lesson["steps"]
	var done: Array = lesson["done_steps"]
	var assessing := OSState.learning_assessment_active() and OSState.learning_assessment_lesson() == id
	_main.add_child(Ui.label(String(lesson["title"]), 20, Ui.TEXT))
	var pills := HBoxContainer.new()
	pills.add_theme_constant_override("separation", 8)
	_main.add_child(pills)
	pills.add_child(Ui.pill(String(lesson["app"]), Ui.ACCENT))
	pills.add_child(Ui.pill(str(int(lesson["minutes"])) + " min", Ui.TEXT_DIM))
	pills.add_child(Ui.pill("%d%% complete" % int(lesson["percent"]), GREEN if bool(lesson["complete"]) else Ui.WARN))
	if assessing:
		pills.add_child(Ui.pill("ASSESSMENT · no guide", Ui.WARN))
	var scored := OSState.learning_assessment_result(id)
	if not scored.is_empty():
		pills.add_child(Ui.pill("best assessment %d%%" % int(scored.get("best", 0)), GREEN))
	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	spacer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pills.add_child(spacer)
	if assessing:
		var finish := Ui.flat_button("Finish assessment", 10)
		finish.tooltip_text = "Score this attempt now. Unfinished steps count as missed."
		finish.pressed.connect(_on_finish_assessment)
		pills.add_child(finish)
	else:
		var assess := Ui.flat_button("Take an assessment", 10)
		assess.tooltip_text = "Run this lesson with the guide closed: no step detail and no hints. The score is recorded."
		assess.pressed.connect(_on_start_assessment.bind(id))
		pills.add_child(assess)
		var restart := Ui.flat_button("Restart lesson", 10)
		restart.tooltip_text = "Put the machine back the way it was when this lesson began and start the steps again."
		restart.pressed.connect(_on_restart_pressed.bind(id))
		pills.add_child(restart)
	var summary := Ui.dim(String(lesson["summary"]), 11)
	summary.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_main.add_child(summary)
	var objectives := CyberUi.card(LINE)
	var ov := CyberUi.inner(objectives, 14)
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 8)
	ov.add_child(head)
	var obj_title := Ui.label("What you're learning", 12, Ui.TEXT)
	obj_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(obj_title)
	var why := Ui.flat_button("Hide the why" if _why_open else "Why am I doing this?", 10)
	why.tooltip_text = "Optional context. Skip it if you already understand the concept."
	why.pressed.connect(_on_why_pressed)
	head.add_child(why)
	for raw in lesson["learn"]:
		ov.add_child(_bullet(String(raw), GREEN))
	if _why_open:
		ov.add_child(Ui.gap(4))
		var why_text := Ui.label(String(lesson["why"]), 10, DIM)
		why_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		ov.add_child(why_text)
	_main.add_child(objectives)
	_main.add_child(Ui.gap(2))
	_main.add_child(Ui.label("Steps", 14, Ui.TEXT))
	var current := -1
	for i in range(steps.size()):
		if not done.has(i):
			current = i
			break
	for i in range(steps.size()):
		var step: Dictionary = steps[i]
		_main.add_child(_step_card(id, i, step, bool(done.has(i)), i == current))
	if bool(lesson["complete"]):
		_main.add_child(_after_action(id, lesson))
	elif assessing:
		_main.add_child(Ui.gap(2))
		_main.add_child(Ui.dim("Assessment in progress. Work the steps from memory: the guide will not describe the next action or offer hints until the attempt is scored.", 10))
	else:
		_main.add_child(Ui.gap(2))
		_main.add_child(Ui.dim("The guide checks this machine's real state. A step ticks itself when the action has actually happened.", 9))

func _bullet(text: String, color: Color) -> Control:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	var mark := Ui.label("•", 11, color)
	mark.custom_minimum_size = Vector2(8, 0)
	row.add_child(mark)
	var label := Ui.label(text, 10, DIM)
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(label)
	return row

func _step_card(lesson_id: String, index: int, step: Dictionary, done: bool, current: bool) -> Control:
	var panel := CyberUi.card(Color(GREEN.r, GREEN.g, GREEN.b, 0.3) if current else LINE)
	var v := CyberUi.inner(panel, 12)
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 8)
	v.add_child(head)
	var badge := Ui.pill("DONE" if done else ("NOW" if current else "LATER"), GREEN if done else (Ui.WARN if current else Ui.TEXT_FAINT))
	head.add_child(badge)
	var title := Ui.label(String(step["title"]), 12, Ui.TEXT if done or current else DIM)
	title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(title)
	# Only the step the player is on shows its instructions. Completed and later
	# steps stay a single row, so the next action is never ambiguous.
	if not current:
		return panel
	# Assessment mode withholds the instruction and the hints: the step title is
	# the whole prompt, which is what makes the attempt evidence of recall.
	if OSState.learning_assessment_active():
		var hidden := Ui.label("No step detail during an assessment. Use the tool named in the lesson and the state on screen.", 10, Ui.TEXT_FAINT)
		hidden.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		v.add_child(hidden)
		return panel
	var detail := Ui.label(String(step["detail"]), 10, DIM)
	detail.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v.add_child(detail)
	var hints := OSState.learning_hints_for(lesson_id, index)
	var revealed := OSState.learning_hint_level(lesson_id, index)
	for h in range(mini(revealed, hints.size())):
		var hint := Ui.label("Hint %d · %s" % [h + 1, String(hints[h])], 10, Ui.WARN)
		hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		v.add_child(hint)
	var footer := HBoxContainer.new()
	footer.add_theme_constant_override("separation", 8)
	v.add_child(footer)
	var more := Ui.flat_button("Show a hint" if revealed == 0 else "Another hint", 10)
	more.custom_minimum_size = Vector2(128, 28)
	more.disabled = revealed >= hints.size()
	more.pressed.connect(_on_hint_pressed.bind(lesson_id, index))
	footer.add_child(more)
	var count := Ui.label("%d of %d revealed" % [mini(revealed, hints.size()), hints.size()], 9, Ui.TEXT_FAINT)
	footer.add_child(count)
	# A step that has been open for a while is usually a "where do I click"
	# problem, not a concept problem, so offer the app this lesson lives in.
	var idle := OSState.learning_step_idle_minutes(lesson_id)
	if idle >= 6:
		var app_label := String(LearningCatalog.lesson(lesson_id).get("app", ""))
		var app_id := LearningCatalog.app_id_for_label(app_label)
		if app_id != "":
			var nudge := HBoxContainer.new()
			nudge.add_theme_constant_override("separation", 8)
			var text := Ui.label("This step has been open for %d minutes. Stuck on where it happens?" % idle, 10, Ui.WARN)
			text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			nudge.add_child(text)
			var go := Ui.flat_button("Open " + app_label.get_slice(",", 0), 10)
			go.pressed.connect(_open_app.bind(app_id))
			nudge.add_child(go)
			v.add_child(nudge)
	return panel

func _after_action(lesson_id: String, lesson: Dictionary) -> Control:
	var report := OSState.learning_report(lesson_id)
	var panel := CyberUi.card(Color(GREEN.r, GREEN.g, GREEN.b, 0.45))
	var v := CyberUi.inner(panel, 14)
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 8)
	v.add_child(head)
	head.add_child(Ui.pill("AFTER-ACTION REPORT", GREEN))
	var fill := Control.new()
	fill.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	fill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	head.add_child(fill)
	if not report.is_empty():
		head.add_child(Ui.label(String(report.get("at", "")), 9, Ui.TEXT_FAINT))
	var title := Ui.label("What you accomplished", 13, Ui.TEXT)
	title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v.add_child(title)
	var summary := Ui.label(String(lesson["summary"]), 10, DIM)
	summary.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v.add_child(summary)
	if not report.is_empty():
		var used := Ui.label("%d steps completed · %d hints · %d recorded denials" % [int(report.get("steps", 0)), int(report.get("hints", 0)), int(report.get("denials", 0))], 10, GREEN)
		used.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		v.add_child(used)
	v.add_child(Ui.gap(6))
	v.add_child(_section("What happened behind the scenes", lesson["behind"], Ui.INFO, _behind_open, "behind"))
	v.add_child(_section("What you could improve", lesson["improve"], Ui.WARN, _improve_open, "improve"))
	if not report.is_empty():
		var notes: Array = report.get("notes", [])
		if not notes.is_empty():
			v.add_child(Ui.gap(4))
			v.add_child(Ui.label("On this attempt", 12, Ui.TEXT))
			for raw in notes:
				v.add_child(_bullet(String(raw), DIM))
	return panel

# The completion result stays in view; the longer explanations open on request.
func _section(title: String, items: Array, color: Color, open: bool, key: String) -> Control:
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 4)
	var button := Button.new()
	button.flat = false
	button.focus_mode = Control.FOCUS_NONE
	button.alignment = HORIZONTAL_ALIGNMENT_LEFT
	button.custom_minimum_size = Vector2(0, 30)
	button.text = ("▾ " if open else "▸ ") + title + ("  (%d)" % items.size())
	button.tooltip_text = "Hide this section" if open else "Show this section"
	button.add_theme_font_size_override("font_size", 12)
	button.add_theme_color_override("font_color", Ui.TEXT)
	button.add_theme_stylebox_override("normal", Ui.box(Color(1, 1, 1, 0.035), 7, Color(1, 1, 1, 0.06)))
	button.add_theme_stylebox_override("hover", Ui.box(Color(1, 1, 1, 0.08), 7, Color(1, 1, 1, 0.14)))
	button.add_theme_stylebox_override("pressed", Ui.box(Color(1, 1, 1, 0.1), 7, color))
	button.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	button.pressed.connect(_on_section_pressed.bind(key))
	box.add_child(button)
	if open:
		for raw in items:
			box.add_child(_bullet(String(raw), color))
	return box

func _on_section_pressed(key: String) -> void:
	if key == "behind":
		_behind_open = not _behind_open
	else:
		_improve_open = not _improve_open
	_signature = _state_signature()
	_rebuild()

func _on_restart_pressed(lesson_id: String) -> void:
	var prompt := ConfirmDialog.ask(self, "Restart this lesson?", "The machine goes back to how it was when the lesson began, and this lesson's steps and hints start again. Other lessons, their reports and your career progress are kept.", "Restart lesson")
	if prompt == null:
		return
	prompt.answered.connect(func(ok: bool) -> void:
		if not ok:
			return
		if OSState.learning_restart(lesson_id):
			_why_open = false
			_signature = _state_signature()
			_rebuild())

func _on_why_pressed() -> void:
	_why_open = not _why_open
	_signature = _state_signature()
	_rebuild()

func _on_hint_pressed(lesson_id: String, index: int) -> void:
	OSState.learning_reveal_hint(lesson_id, index)
	_signature = _state_signature()
	_rebuild()

func _build_glossary() -> void:
	_main.add_child(Ui.label("Glossary", 20, Ui.TEXT))
	_main.add_child(Ui.dim("The terms this machine actually uses, in the sense the simulation enforces.", 11))
	var search := LineEdit.new()
	search.placeholder_text = "Filter terms or definitions"
	search.custom_minimum_size = Vector2(0, 32)
	search.add_theme_font_size_override("font_size", 11)
	search.add_theme_stylebox_override("normal", Ui.box(Color(1, 1, 1, 0.06), 7, Color(1, 1, 1, 0.1)))
	search.add_theme_stylebox_override("focus", Ui.box(Color(1, 1, 1, 0.08), 7, GREEN))
	_main.add_child(search)
	var results := VBoxContainer.new()
	results.add_theme_constant_override("separation", 6)
	_main.add_child(results)
	search.text_changed.connect(func(text: String) -> void: _fill_glossary(results, text))
	_fill_glossary(results, "")

func _fill_glossary(results: VBoxContainer, query: String) -> void:
	_clear(results)
	for raw in LearningCatalog.glossary_match(query):
		var entry: Dictionary = raw
		var panel := CyberUi.card(LINE)
		var v := CyberUi.inner(panel, 12)
		var head := HBoxContainer.new()
		head.add_theme_constant_override("separation", 8)
		v.add_child(head)
		var term := Ui.label(String(entry["term"]), 12, Ui.TEXT)
		term.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		head.add_child(term)
		var lesson_id := String(entry.get("lesson", ""))
		if lesson_id != "":
			var go := Ui.flat_button("Lesson", 9)
			go.tooltip_text = "Open the lesson that uses this term"
			go.pressed.connect(_on_lesson_pressed.bind(lesson_id))
			head.add_child(go)
		var text := Ui.label(String(entry["text"]), 10, DIM)
		text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		v.add_child(text)
		results.add_child(panel)
	if results.get_child_count() == 0:
		results.add_child(CyberUi.empty("notes", "No matching term", "Try a broader word, such as 'permission' or 'process'."))

func _build_commands() -> void:
	_main.add_child(Ui.label("Command explanations", 20, Ui.TEXT))
	_main.add_child(Ui.dim("What each command does, what its arguments are, and what it changes. The terminal accepts explain <command> as well.", 11))
	for raw in LearningCatalog.command_names():
		var name := String(raw)
		var panel := CyberUi.card(LINE)
		var v := CyberUi.inner(panel, 12)
		var head := HBoxContainer.new()
		head.add_theme_constant_override("separation", 8)
		v.add_child(head)
		var cmd := CyberUi.mono_label(name, 12, GREEN)
		cmd.custom_minimum_size = Vector2(96, 0)
		head.add_child(cmd)
		var text := Ui.label(LearningCatalog.command_help(name), 10, DIM)
		text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		head.add_child(text)
		_main.add_child(panel)

func _build_apps() -> void:
	_main.add_child(Ui.label("Application explanations", 20, Ui.TEXT))
	_main.add_child(Ui.dim("What each tool is for, and the moment it becomes the right tool.", 11))
	for raw in LearningCatalog.apps():
		var entry: Dictionary = raw
		var panel := CyberUi.card(LINE)
		var v := CyberUi.inner(panel, 12)
		var head := HBoxContainer.new()
		head.add_theme_constant_override("separation", 8)
		v.add_child(head)
		var app_id := String(entry.get("id", ""))
		var app_meta := OSState._app_by_id(app_id)
		head.add_child(Ui.icon(String(app_meta.get("icon", "grid")), 14, GREEN))
		var name := Ui.label(String(entry["name"]), 12, Ui.TEXT)
		name.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		head.add_child(name)
		var installed := not OSState._app_by_id(app_id).is_empty()
		if installed:
			var open := Ui.flat_button("Open", 9)
			open.pressed.connect(_open_app.bind(app_id))
			head.add_child(open)
		var use := Ui.label(String(entry["use"]), 10, DIM)
		use.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		v.add_child(use)
		var when := Ui.label("When: " + String(entry["when"]), 10, Ui.TEXT_FAINT)
		when.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		v.add_child(when)
		_main.add_child(panel)

func _open_app(app_id: String) -> void:
	var layer = get_tree().get_first_node_in_group("window_layer")
	if layer != null and layer.has_method("open"):
		layer.call("open", app_id)
