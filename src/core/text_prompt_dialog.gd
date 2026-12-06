class_name TextPromptDialog
extends Control

signal answered(text: String)

static var _active = null

var _entry: LineEdit
var _done := false

static func ask_secret(context: Node, title: String, label: String, confirm_text: String = "Sign in") -> TextPromptDialog:
	var dialog := ask(context, title, label, "", confirm_text)
	if dialog != null and is_instance_valid(dialog._entry):
		dialog._entry.secret = true
	return dialog

static func ask(context: Node, title: String, label: String, initial: String, confirm_text: String = "OK") -> TextPromptDialog:
	if context == null or not context.is_inside_tree():
		return null
	if _active != null and is_instance_valid(_active):
		return null
	var host: Control = null
	var layered: Node = context.get_tree().get_first_node_in_group("window_layer")
	if layered is Control:
		host = layered
	elif context is Control:
		host = context
	if host == null:
		return null
	var dialog := TextPromptDialog.new()
	dialog.build(title, label, initial, confirm_text)
	host.add_child(dialog)
	dialog.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dialog.z_index = 4096
	_active = dialog
	return dialog

func build(title: String, label: String, initial: String, confirm_text: String) -> void:
	add_to_group("modal")
	mouse_filter = Control.MOUSE_FILTER_STOP
	var shade := ColorRect.new()
	shade.color = Color(0.024, 0.027, 0.034, 0.6)
	shade.mouse_filter = Control.MOUSE_FILTER_STOP
	shade.gui_input.connect(_on_shade_input)
	add_child(shade)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var center := CenterContainer.new()
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(center)
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", Ui.box(Color("#1a1e29"), 12, Color(1, 1, 1, 0.1), 1, 36))
	panel.custom_minimum_size = Vector2(430, 0)
	center.add_child(panel)
	var margin := MarginContainer.new()
	margin.add_theme_constant_override("margin_left", 22)
	margin.add_theme_constant_override("margin_right", 22)
	margin.add_theme_constant_override("margin_top", 18)
	margin.add_theme_constant_override("margin_bottom", 16)
	panel.add_child(margin)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 8)
	margin.add_child(v)
	v.add_child(Ui.label(title, 15, Ui.TEXT))
	var caption := Ui.label(label, 12, Ui.TEXT_DIM)
	caption.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v.add_child(caption)
	_entry = LineEdit.new()
	_entry.text = initial
	_entry.custom_minimum_size = Vector2(386, 32)
	_entry.add_theme_font_size_override("font_size", 12)
	_entry.add_theme_stylebox_override("normal", Ui.box(Color(1, 1, 1, 0.07), 7, Color(1, 1, 1, 0.1)))
	_entry.add_theme_stylebox_override("focus", Ui.box(Color(1, 1, 1, 0.09), 7, Ui.ACCENT))
	_entry.text_submitted.connect(_on_submitted)
	v.add_child(_entry)
	v.add_child(Ui.gap(4))
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_END
	row.add_theme_constant_override("separation", 8)
	v.add_child(row)
	var cancel := Ui.flat_button("Cancel", 12)
	cancel.custom_minimum_size = Vector2(92, 32)
	cancel.pressed.connect(_cancel)
	row.add_child(cancel)
	var ok := Button.new()
	ok.text = confirm_text
	ok.focus_mode = Control.FOCUS_ALL
	ok.custom_minimum_size = Vector2(116, 32)
	ok.add_theme_font_size_override("font_size", 12)
	ok.add_theme_stylebox_override("normal", Ui.box(Color(Ui.ACCENT.r, Ui.ACCENT.g, Ui.ACCENT.b, 0.2), 7, Color(Ui.ACCENT.r, Ui.ACCENT.g, Ui.ACCENT.b, 0.5)))
	ok.add_theme_stylebox_override("hover", Ui.box(Color(Ui.ACCENT.r, Ui.ACCENT.g, Ui.ACCENT.b, 0.3), 7, Ui.ACCENT))
	ok.add_theme_stylebox_override("pressed", Ui.box(Color(Ui.ACCENT.r, Ui.ACCENT.g, Ui.ACCENT.b, 0.4), 7, Ui.ACCENT))
	ok.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	ok.pressed.connect(_confirm)
	row.add_child(ok)
	_entry.grab_focus.call_deferred()
	_entry.select_all.call_deferred()

func _on_submitted(_text: String) -> void:
	_confirm()

func _on_shade_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		_cancel()

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_ESCAPE:
		_cancel()
		get_viewport().set_input_as_handled()

func _confirm() -> void:
	_close(_entry.text if is_instance_valid(_entry) else "")

func _cancel() -> void:
	_close("")

func _close(text: String) -> void:
	if _done:
		return
	_done = true
	if _active == self:
		_active = null
	answered.emit(text)
	queue_free()
