class_name PropertiesDialog
extends Control

var _done := false

static var _active = null

static func ask(context: Node, node: Dictionary) -> PropertiesDialog:
	if context == null or not context.is_inside_tree() or node.is_empty():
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
	var dialog := PropertiesDialog.new()
	_active = dialog
	dialog.build(node)
	host.add_child(dialog)
	dialog.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dialog.z_index = 4096
	return dialog

func build(node: Dictionary) -> void:
	add_to_group("modal")
	mouse_filter = Control.MOUSE_FILTER_STOP
	z_index = 4096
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
	panel.custom_minimum_size = Vector2(470, 0)
	center.add_child(panel)
	var margin := MarginContainer.new()
	margin.add_theme_constant_override("margin_left", 22)
	margin.add_theme_constant_override("margin_right", 22)
	margin.add_theme_constant_override("margin_top", 16)
	margin.add_theme_constant_override("margin_bottom", 16)
	panel.add_child(margin)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 8)
	margin.add_child(v)
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 10)
	v.add_child(head)
	var is_folder: bool = String(node.get("type", "file")) == "folder"
	var icon := UiIcon.new("folder" if is_folder else "file", 18, Color("#ffc65c") if is_folder else Color("#b2b9c8"))
	icon.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	head.add_child(icon)
	var title := Ui.label(String(node.get("name", "Item")) + " Properties", 14, Ui.TEXT)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	head.add_child(title)
	v.add_child(Ui.gap(2))
	_row(v, "Type", "File folder" if is_folder else _type_text(String(node.get("name", "")), String(node.get("path", ""))))
	_row(v, "Location", OSState.parent_path(String(node.get("path", "/"))))
	# Items parked in the Recycle Bin remember where they came from.
	if String(node.get("origin", "")) != "":
		_row(v, "Original location", String(node["origin"]))
		_row(v, "Deleted", String(node.get("deleted", "Unknown")))
	_row(v, "Size", _size_text(node, is_folder))
	if is_folder:
		_row(v, "Contains", _contains_text(String(node.get("path", "/"))))
	else:
		var content := String(node.get("content", ""))
		if content.is_empty():
			_row(v, "Contains", "Empty file")
		else:
			_row(v, "Contains", str(content.split("\n").size()) + " lines · " + str(content.to_utf8_buffer().size()) + " bytes")
	var meta: Dictionary = OSState.PHOTO_META.get(String(node.get("name", "")), {})
	if not meta.is_empty():
		_row(v, "Taken", String(meta.get("taken", "Unknown")))
		_row(v, "Camera", String(meta.get("camera", "Unknown")))
		_row(v, "Captured at", String(meta.get("location", "")))
		if String(meta.get("caption", "")) != "":
			_row(v, "Caption", String(meta.get("caption", "")))
	if not is_folder and not String(node.get("content", "")).strip_edges().is_empty():
		v.add_child(Ui.gap(2))
		v.add_child(Ui.label("PREVIEW", 9, Ui.TEXT_FAINT))
		var preview_panel := PanelContainer.new()
		preview_panel.add_theme_stylebox_override("panel", Ui.box(Color(0, 0, 0, 0.22), 8, Color(1, 1, 1, 0.06)))
		v.add_child(preview_panel)
		var pm := MarginContainer.new()
		pm.add_theme_constant_override("margin_left", 10)
		pm.add_theme_constant_override("margin_right", 10)
		pm.add_theme_constant_override("margin_top", 8)
		pm.add_theme_constant_override("margin_bottom", 8)
		preview_panel.add_child(pm)
		var preview := Ui.label(_first_lines(String(node.get("content", "")), 8), 10, Ui.TEXT_DIM)
		preview.add_theme_font_override("font", Ui.mono())
		preview.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		preview.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		pm.add_child(preview)
	v.add_child(Ui.gap(4))
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_END
	v.add_child(row)
	var ok := Button.new()
	ok.text = "OK"
	ok.focus_mode = Control.FOCUS_ALL
	ok.custom_minimum_size = Vector2(100, 32)
	ok.add_theme_font_size_override("font_size", 12)
	ok.add_theme_stylebox_override("normal", Ui.box(Color(Ui.ACCENT.r, Ui.ACCENT.g, Ui.ACCENT.b, 0.2), 7, Color(Ui.ACCENT.r, Ui.ACCENT.g, Ui.ACCENT.b, 0.5)))
	ok.add_theme_stylebox_override("hover", Ui.box(Color(Ui.ACCENT.r, Ui.ACCENT.g, Ui.ACCENT.b, 0.3), 7, Ui.ACCENT))
	ok.add_theme_stylebox_override("pressed", Ui.box(Color(Ui.ACCENT.r, Ui.ACCENT.g, Ui.ACCENT.b, 0.4), 7, Ui.ACCENT))
	ok.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	ok.pressed.connect(_close)
	row.add_child(ok)
	ok.grab_focus.call_deferred()

func _row(parent: VBoxContainer, key: String, value: String) -> void:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	parent.add_child(row)
	var k := Ui.label(key, 11, Ui.TEXT_FAINT)
	k.custom_minimum_size = Vector2(96, 0)
	row.add_child(k)
	var text := Ui.label(value, 11, Ui.TEXT_DIM)
	text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	row.add_child(text)

func _type_text(name: String, path: String) -> String:
	var node := OSState.resolve(path)
	var ext := name.get_extension().to_lower()
	if ext == "":
		return "File"
	if ext == "md":
		return "Markdown document"
	if ext == "txt" or ext == "log":
		return "Text document"
	if ext == "json":
		return "JSON document"
	if ext == "csv":
		return "CSV spreadsheet"
	if ext == "zip":
		return "ZIP archive"
	if ext in ["png", "jpg", "jpeg"]:
		return "Image " + ext.to_upper()
	if not node.is_empty():
		return ext.to_upper() + " document"
	return ext.to_upper() + " file"

func _size_text(node: Dictionary, is_folder: bool) -> String:
	if is_folder:
		return str(OSState.file_count(String(node.get("path", "/")))) + " files"
	var bytes := String(node.get("content", "")).to_utf8_buffer().size()
	return _bytes_text(bytes)

func _contains_text(path: String) -> String:
	var count := OSState.children_of(path).size()
	return str(count) + " item" + ("" if count == 1 else "s")

func _bytes_text(bytes: int) -> String:
	if bytes < 1024:
		return "%d bytes" % bytes
	if bytes < 1024 * 1024:
		return "%.1f KB (%d bytes)" % [float(bytes) / 1024.0, bytes]
	return "%.1f MB (%d bytes)" % [float(bytes) / (1024.0 * 1024.0), bytes]

func _first_lines(text: String, limit: int) -> String:
	var lines := text.split("\n")
	var out: Array = []
	for i in range(mini(lines.size(), limit)):
		out.append(String(lines[i]))
	var joined := "\n".join(PackedStringArray(out))
	if lines.size() > limit:
		joined += "\n…"
	return joined

func _on_shade_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		_close()

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_ESCAPE:
		_close()
		get_viewport().set_input_as_handled()

func _close() -> void:
	if _done:
		return
	_done = true
	if _active == self:
		_active = null
	queue_free()
