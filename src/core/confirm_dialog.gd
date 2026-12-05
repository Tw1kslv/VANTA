class_name ConfirmDialog
extends Control

signal answered(ok: bool)

var _confirm_button: Button
var _cancel_button: Button
var _done := false

static func ask(context: Node, title: String, message: String, confirm_text: String = "Continue", danger: bool = false) -> ConfirmDialog:
	if context == null or not context.is_inside_tree():
		return null
	var host: Control = null
	var layered: Node = context.get_tree().get_first_node_in_group("window_layer")
	if layered is Control:
		host = layered
	elif context is Control:
		host = context
	if host == null:
		return null
	# Any open shell flyout would sit over the prompt and swallow the click on
	# its buttons, so close them before the prompt appears.
	ShellMenu.close_all(context.get_tree())
	var dialog := ConfirmDialog.new()
	dialog.build(title, message, confirm_text, danger)
	host.add_child(dialog)
	dialog.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dialog.z_index = 4096
	# Input picking walks siblings backwards, so the prompt must be last.
	host.move_child(dialog, host.get_child_count() - 1)
	return dialog

func build(title: String, message: String, confirm_text: String, danger: bool) -> void:
	add_to_group("modal")
	mouse_filter = Control.MOUSE_FILTER_STOP
	z_index = 4096
	var shade := ColorRect.new()
	shade.color = Color(0.024, 0.027, 0.034, 0.6)
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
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
	var body := Ui.label(message, 12, Ui.TEXT_DIM)
	body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	body.custom_minimum_size = Vector2(386, 0)
	v.add_child(body)
	v.add_child(Ui.gap(4))
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_END
	row.add_theme_constant_override("separation", 8)
	v.add_child(row)
	_cancel_button = Ui.flat_button("Cancel", 12)
	_cancel_button.custom_minimum_size = Vector2(92, 32)
	_cancel_button.pressed.connect(_cancel)
	row.add_child(_cancel_button)
	_confirm_button = Button.new()
	_confirm_button.text = confirm_text
	_confirm_button.focus_mode = Control.FOCUS_ALL
	_confirm_button.custom_minimum_size = Vector2(116, 32)
	_confirm_button.add_theme_font_size_override("font_size", 12)
	var tint := Ui.DANGER if danger else Ui.ACCENT
	_confirm_button.add_theme_stylebox_override("normal", Ui.box(Color(tint.r, tint.g, tint.b, 0.2), 7, Color(tint.r, tint.g, tint.b, 0.5)))
	_confirm_button.add_theme_stylebox_override("hover", Ui.box(Color(tint.r, tint.g, tint.b, 0.3), 7, tint))
	_confirm_button.add_theme_stylebox_override("pressed", Ui.box(Color(tint.r, tint.g, tint.b, 0.4), 7, tint))
	_confirm_button.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	_confirm_button.pressed.connect(_confirm)
	row.add_child(_confirm_button)
	_confirm_button.grab_focus.call_deferred()

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_ESCAPE:
		_cancel()
		get_viewport().set_input_as_handled()

func _confirm() -> void:
	_close(true)

func _cancel() -> void:
	_close(false)

func _close(ok: bool) -> void:
	if _done:
		return
	_done = true
	answered.emit(ok)
	queue_free()
