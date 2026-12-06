class_name AlertDialog
extends Control

# A small, consistent system dialog for messages that are not questions:
# permission denials, blocked actions, warnings. It looks like ConfirmDialog but
# carries one acknowledgement button, so the shell never has to fake a
# confirmation to say "that needs an administrator".
signal acknowledged

var _ok_button: Button
var _done := false

static func show_message(context: Node, title: String, message: String, tint: Color = Color("#ffc25c"), icon_kind: String = "shield") -> AlertDialog:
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
	ShellMenu.close_all(context.get_tree())
	var dialog := AlertDialog.new()
	dialog.build(title, message, tint, icon_kind)
	host.add_child(dialog)
	dialog.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dialog.z_index = 4096
	host.move_child(dialog, host.get_child_count() - 1)
	return dialog

static func permission(context: Node, action: String, detail: String = "") -> AlertDialog:
	var body := "Administrator privileges are required to " + action + "."
	if detail != "":
		body += " " + detail
	return show_message(context, "Permission required", body, Color("#ffc25c"), "shield")

func build(title: String, message: String, tint: Color, icon_kind: String) -> void:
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
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 10)
	v.add_child(head)
	head.add_child(UiIcon.new(icon_kind, 20, tint))
	var heading := Ui.label(title, 15, Ui.TEXT)
	heading.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	heading.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	head.add_child(heading)
	var body := Ui.label(message, 12, Ui.TEXT_DIM)
	body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	body.custom_minimum_size = Vector2(386, 0)
	v.add_child(body)
	v.add_child(Ui.gap(4))
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_END
	v.add_child(row)
	_ok_button = Button.new()
	_ok_button.text = "OK"
	_ok_button.focus_mode = Control.FOCUS_ALL
	_ok_button.custom_minimum_size = Vector2(104, 32)
	_ok_button.add_theme_font_size_override("font_size", 12)
	_ok_button.add_theme_stylebox_override("normal", Ui.box(Color(tint.r, tint.g, tint.b, 0.2), 7, Color(tint.r, tint.g, tint.b, 0.5)))
	_ok_button.add_theme_stylebox_override("hover", Ui.box(Color(tint.r, tint.g, tint.b, 0.3), 7, tint))
	_ok_button.add_theme_stylebox_override("pressed", Ui.box(Color(tint.r, tint.g, tint.b, 0.4), 7, tint))
	_ok_button.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	_ok_button.pressed.connect(_close)
	row.add_child(_ok_button)
	_ok_button.grab_focus.call_deferred()

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and (event.keycode == KEY_ESCAPE or event.keycode == KEY_ENTER):
		_close()
		get_viewport().set_input_as_handled()

func _close() -> void:
	if _done:
		return
	_done = true
	acknowledged.emit()
	queue_free()
