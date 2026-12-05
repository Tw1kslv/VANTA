class_name DropTarget
extends Control

signal dropped(path: String)

var hint := "Drop a file here"

var _armed := false

func setup(text: String) -> void:
	hint = text
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

func _notification(what: int) -> void:
	if what == NOTIFICATION_DRAG_BEGIN:
		var data = get_viewport().gui_get_drag_data()
		_armed = DragPayload.is_file(data)
		mouse_filter = Control.MOUSE_FILTER_STOP if _armed else Control.MOUSE_FILTER_IGNORE
		queue_redraw()
	elif what == NOTIFICATION_DRAG_END:
		if _armed:
			_armed = false
			mouse_filter = Control.MOUSE_FILTER_IGNORE
			queue_redraw()

func _can_drop_data(_at: Vector2, data: Variant) -> bool:
	return DragPayload.is_file(data)

func _drop_data(_at: Vector2, data: Variant) -> void:
	var path := DragPayload.path_from(data)
	if path == "":
		return
	_armed = false
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	queue_redraw()
	dropped.emit(path)

func _draw() -> void:
	if not _armed:
		return
	var edge := Color(Ui.ACCENT.r, Ui.ACCENT.g, Ui.ACCENT.b, 0.85)
	draw_rect(Rect2(Vector2(3, 3), size - Vector2(6, 6)), edge, false, 2.0)
	var tint := Color(Ui.ACCENT.r, Ui.ACCENT.g, Ui.ACCENT.b, 0.9)
	draw_string(Ui.font(), Vector2(18, size.y - 18), hint, HORIZONTAL_ALIGNMENT_LEFT, -1, 12, tint)
