class_name DesktopIcon
extends Control

signal activated

var label_text := ""
var icon_kind := "folder"
var icon_tint := Color("#ffc65c")

var _hovered := false
var _selected := false

func setup(text: String, kind: String, tint: Color) -> void:
	label_text = text
	icon_kind = kind
	icon_tint = tint
	custom_minimum_size = Vector2(96, 96)
	add_to_group("desktop_icons")
	mouse_filter = Control.MOUSE_FILTER_STOP
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	var v := VBoxContainer.new()
	add_child(v)
	v.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	v.offset_left = 6
	v.offset_right = -6
	v.offset_top = 8
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	v.add_theme_constant_override("separation", 4)
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var ic := UiIcon.new(kind, 34, tint)
	ic.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	v.add_child(ic)
	var l := Ui.label(text, 13, Ui.TEXT)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_child(l)
	mouse_entered.connect(_on_hover.bind(true))
	mouse_exited.connect(_on_hover.bind(false))

func _on_hover(on: bool) -> void:
	_hovered = on
	queue_redraw()

func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
		get_tree().call_group("desktop_icons", "clear_selection")
		_selected = true
		queue_redraw()
		if event.double_click:
			activated.emit()
			clear_selection()

func clear_selection() -> void:
	if _selected:
		_selected = false
		queue_redraw()

func _draw() -> void:
	if not (_hovered or _selected):
		return
	var rect := Rect2(Vector2.ZERO, size)
	if _selected:
		# Selection gets the interactive accent, not a plain white wash.
		var picked := Ui.box(Color(Ui.ACCENT.r, Ui.ACCENT.g, Ui.ACCENT.b, 0.18), 6, Color(Ui.ACCENT.r, Ui.ACCENT.g, Ui.ACCENT.b, 0.5), 1)
		picked.draw(get_canvas_item(), rect)
	else:
		Ui.box(Color(1, 1, 1, 0.1), 6).draw(get_canvas_item(), rect)
