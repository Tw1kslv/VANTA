class_name ShiftSummary
extends Control

signal closed

# Shown once, after the shift-end sign-in. It answers the question the old
# ending left open: what did this shift actually produce?
func setup() -> void:
	add_to_group("modal")
	mouse_filter = Control.MOUSE_FILTER_STOP
	z_index = 900
	var shade := ColorRect.new()
	shade.color = Color(0.024, 0.027, 0.034, 0.84)
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(shade)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var center := CenterContainer.new()
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(center)
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var card := PanelContainer.new()
	card.add_theme_stylebox_override("panel", Ui.floating(Color(0.075, 0.081, 0.099, 0.985), 14, Color(1, 1, 1, 0.12), 34))
	card.custom_minimum_size = Vector2(640, 0)
	center.add_child(card)
	var margin := MarginContainer.new()
	margin.add_theme_constant_override("margin_left", 26)
	margin.add_theme_constant_override("margin_right", 26)
	margin.add_theme_constant_override("margin_top", 22)
	margin.add_theme_constant_override("margin_bottom", 22)
	card.add_child(margin)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 8)
	margin.add_child(v)
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 8)
	v.add_child(head)
	head.add_child(Ui.pill("END OF SHIFT", Ui.WARN))
	head.add_child(Ui.pill(OSState.mode_label(), Ui.ACCENT))
	v.add_child(Ui.label("Day " + str(OSState.shift_day) + " is over", 22, Ui.TEXT))
	var counts := OSState.mission_counts()
	var closed := int(counts["done"])
	var total := int(counts["total"])
	var line := "You closed %d of %d objectives and logged %d evidence items." % [closed, total, OSState.evidence.size()]
	v.add_child(Ui.label(line, 12, Ui.TEXT_DIM))
	var tasks := OSState.task_counts()
	v.add_child(Ui.label("%d of %d tasks are complete. The rest wait for tomorrow." % [int(tasks["Completed"]), OSState.tasks.size()], 11, Ui.TEXT_DIM))
	var career := OSState.career
	var delivered := int(career.get("delivered", 0))
	v.add_child(Ui.label("%s · %d assessments delivered so far" % [OSState.career_title(), delivered], 11, Ui.TEXT_DIM))
	v.add_child(Ui.gap(4))
	var open_tasks: Array = []
	for raw in OSState.tasks:
		var task: Dictionary = raw
		if String(task["status"]) != "Completed":
			open_tasks.append(task)
	if open_tasks.is_empty():
		v.add_child(Ui.label("Nothing is left open on the board.", 11, Ui.OK))
	else:
		v.add_child(Ui.label("LEFT OPEN", 9, Ui.TEXT_FAINT))
		for raw in open_tasks.slice(0, 4):
			var task: Dictionary = raw
			var row := HBoxContainer.new()
			row.add_theme_constant_override("separation", 8)
			v.add_child(row)
			var mark := Ui.icon("dot", 8, Ui.WARN)
			mark.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
			row.add_child(mark)
			var text := Ui.label(String(task["title"]), 11, Ui.TEXT_DIM)
			text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			row.add_child(text)
			row.add_child(Ui.label(String(task["status"]), 9, Ui.TEXT_FAINT))
	v.add_child(Ui.gap(6))
	var leave := Ui.flat_button("Return to the launcher", 12)
	leave.custom_minimum_size = Vector2(0, 34)
	leave.pressed.connect(_leave)
	v.add_child(leave)

func _leave() -> void:
	closed.emit()
