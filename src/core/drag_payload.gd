class_name DragPayload
extends RefCounted

const TYPE_KEY := "vanta_type"
const TYPE_FILE := "file"

static func make(path: String) -> Dictionary:
	return {TYPE_KEY: TYPE_FILE, "path": path}

static func path_from(data: Variant) -> String:
	if typeof(data) != TYPE_DICTIONARY:
		return ""
	var d: Dictionary = data
	if String(d.get(TYPE_KEY, "")) != TYPE_FILE:
		return ""
	return String(d.get("path", ""))

static func is_file(data: Variant) -> bool:
	return path_from(data) != ""

static func preview(name: String, kind: String, tint: Color) -> Control:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", Ui.box(Color(0.09, 0.097, 0.117, 0.97), 8, Ui.STROKE))
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.modulate.a = 0.94
	var m := MarginContainer.new()
	m.add_theme_constant_override("margin_left", 10)
	m.add_theme_constant_override("margin_right", 12)
	m.add_theme_constant_override("margin_top", 7)
	m.add_theme_constant_override("margin_bottom", 7)
	m.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.add_child(m)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	m.add_child(row)
	row.add_child(UiIcon.new(kind, 16, tint))
	var label := Ui.label(name, 11, Ui.TEXT)
	label.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(label)
	return p
