class_name ArchiveManagerApp
extends Control

const BG := Color("#0d1017")
const LINE := Color("#2b3140")
const DIM := Color("#a6adbb")

var _list: VBoxContainer
var _entries: VBoxContainer
var _name: LineEdit
var _source: OptionButton
var _target: OptionButton
var _status: Label
var _title: Label
var _count: Label
var _remove: Button
var _extract: Button
var _selected := ""
var initial_archive := ""

func _ready() -> void:
	OSState.files_changed.connect(_on_files_changed)
	var bg := ColorRect.new()
	bg.color = BG
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(bg)
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var root := VBoxContainer.new()
	add_child(root)
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.add_theme_constant_override("separation", 0)
	root.add_child(CyberUi.header("Archive Manager", "VANTA Archive · real ZIP files in your profile", "bin", Color("#c8b48a")))
	var body := HBoxContainer.new()
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.add_theme_constant_override("separation", 0)
	root.add_child(body)
	body.add_child(_sidebar())
	body.add_child(_detail())
	var drop := DropTarget.new()
	drop.setup("Drop a file or folder to pack a new ZIP")
	drop.dropped.connect(_on_file_dropped)
	add_child(drop)
	_refresh_folders()
	_refresh()
	if initial_archive != "":
		_select(initial_archive)

func _on_files_changed(path: String) -> void:
	if path == "/":
		_refresh_folders()
	_refresh()

func _sidebar() -> Control:
	var side := PanelContainer.new()
	side.add_theme_stylebox_override("panel", Ui.box(Color(0.085, 0.092, 0.112), 0, Color(1, 1, 1, 0.05)))
	side.custom_minimum_size = Vector2(300, 0)
	var margin := MarginContainer.new()
	margin.add_theme_constant_override("margin_left", 10)
	margin.add_theme_constant_override("margin_right", 10)
	margin.add_theme_constant_override("margin_top", 10)
	margin.add_theme_constant_override("margin_bottom", 10)
	side.add_child(margin)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 8)
	margin.add_child(v)
	v.add_child(Ui.label("Archives on this workstation", 11, Ui.TEXT_FAINT))
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	v.add_child(scroll)
	_list = VBoxContainer.new()
	_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_list.add_theme_constant_override("separation", 4)
	scroll.add_child(_list)
	v.add_child(Ui.label("New archive", 11, Ui.TEXT_FAINT))
	_name = LineEdit.new()
	_name.placeholder_text = "Archive name"
	_name.custom_minimum_size = Vector2(0, 30)
	_name.add_theme_font_size_override("font_size", 12)
	_name.add_theme_stylebox_override("normal", Ui.box(Color(1, 1, 1, 0.06), 8, Color(1, 1, 1, 0.09)))
	_name.add_theme_stylebox_override("focus", Ui.box(Color(1, 1, 1, 0.08), 8, Ui.ACCENT))
	v.add_child(_name)
	_source = _dropdown()
	v.add_child(_source)
	var create := CyberUi.action_button("Create ZIP from folder", Color("#c8b48a"))
	create.pressed.connect(_on_create)
	v.add_child(create)
	return side

func _detail() -> Control:
	var v := VBoxContainer.new()
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var margin := MarginContainer.new()
	margin.size_flags_vertical = Control.SIZE_EXPAND_FILL
	margin.add_theme_constant_override("margin_left", 16)
	margin.add_theme_constant_override("margin_right", 16)
	margin.add_theme_constant_override("margin_top", 12)
	margin.add_theme_constant_override("margin_bottom", 12)
	v.add_child(margin)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 8)
	margin.add_child(col)
	_title = Ui.label("", 14, Ui.TEXT)
	col.add_child(_title)
	_count = Ui.label("", 10, DIM)
	col.add_child(_count)
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 8)
	col.add_child(head)
	head.add_child(CyberUi.table_label("Name", 0, 11, Ui.TEXT_FAINT))
	head.add_child(CyberUi.table_label("Size", 90, 11, Ui.TEXT_FAINT))
	head.add_child(CyberUi.table_label("Type", 70, 11, Ui.TEXT_FAINT))
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	col.add_child(scroll)
	_entries = VBoxContainer.new()
	_entries.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_entries.add_theme_constant_override("separation", 2)
	scroll.add_child(_entries)
	var actions := HBoxContainer.new()
	actions.add_theme_constant_override("separation", 8)
	col.add_child(actions)
	actions.add_child(Ui.label("Extract into", 11, Ui.TEXT_DIM))
	_target = _dropdown()
	_target.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	actions.add_child(_target)
	_extract = CyberUi.action_button("Extract", Color("#5cd79a"))
	_extract.pressed.connect(_on_extract)
	actions.add_child(_extract)
	_remove = CyberUi.action_button("Delete archive", Color("#ff6b6b"))
	_remove.pressed.connect(_on_delete)
	actions.add_child(_remove)
	_status = Ui.label("ZIP files are written to and read from the workstation profile.", 10, DIM)
	col.add_child(_status)
	return v

func _dropdown() -> OptionButton:
	var o := OptionButton.new()
	o.custom_minimum_size = Vector2(0, 30)
	o.add_theme_font_size_override("font_size", 11)
	o.add_theme_color_override("font_color", Ui.TEXT)
	o.add_theme_stylebox_override("normal", Ui.box(Color(1, 1, 1, 0.06), 6, Color(1, 1, 1, 0.09)))
	o.add_theme_stylebox_override("hover", Ui.box(Color(1, 1, 1, 0.1), 6))
	o.add_theme_stylebox_override("pressed", Ui.box(Color(1, 1, 1, 0.14), 6))
	o.add_theme_stylebox_override("focus", Ui.box(Color(1, 1, 1, 0.06), 6, Ui.ACCENT))
	return o

func _refresh_folders() -> void:
	if _source == null or _target == null:
		return
	var folders := OSState.all_folders()
	folders.erase("/Recycle Bin")
	_fill(_source, folders)
	_fill(_target, folders)
	if _target.item_count > 0:
		_target.select(0)
		for i in range(_target.item_count):
			if _target.get_item_text(i) == OSState.client_folder() + "/evidence":
				_target.select(i)
				break

func _fill(dropdown: OptionButton, folders: Array) -> void:
	var keep := dropdown.selected
	var keep_text := dropdown.get_item_text(keep) if keep >= 0 else ""
	dropdown.clear()
	for folder in folders:
		dropdown.add_item(String(folder))
	for i in range(dropdown.item_count):
		if dropdown.get_item_text(i) == keep_text:
			dropdown.select(i)
			return

func _refresh() -> void:
	var files := OSState.archive_paths()
	for c in _list.get_children():
		_list.remove_child(c)
		c.queue_free()
	if files.is_empty():
		_list.add_child(Ui.label("No archives yet.", 10, DIM))
	var still := false
	for file in files:
		var name := String(file)
		if name == _selected:
			still = true
		var b := CyberUi.selected_row_button(36) if name == _selected else CyberUi.row_button(36)
		var row := CyberUi.row_content(b)
		row.add_child(UiIcon.new("bin", 14, Color("#c8b48a")))
		var l := Ui.label(name, 11, Ui.TEXT)
		l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		l.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		l.mouse_filter = Control.MOUSE_FILTER_IGNORE
		row.add_child(l)
		row.add_child(Ui.label(_bytes_text(OSState.archive_size(name)), 10, DIM))
		b.pressed.connect(_select.bind(name))
		_list.add_child(b)
	if not still:
		_selected = String(files[0]) if not files.is_empty() else ""
	_show_selected()

func _show_selected() -> void:
	for c in _entries.get_children():
		_entries.remove_child(c)
		c.queue_free()
	_remove.disabled = _selected == ""
	_extract.disabled = _selected == ""
	if _selected == "":
		_title.text = "No archive selected"
		_count.text = "Create a ZIP from a folder on the left to get started."
		return
	var entries := OSState.archive_entries(_selected)
	_title.text = _selected
	_count.text = "%d entr%s · %s" % [entries.size(), "y" if entries.size() == 1 else "ies", _bytes_text(OSState.archive_size(_selected))]
	_extract.disabled = entries.is_empty()
	for entry in entries:
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 8)
		_entries.add_child(row)
		var name := String(entry["name"])
		var l := CyberUi.table_label(name, 0, 11, Ui.TEXT if not bool(entry["dir"]) else Ui.ACCENT)
		l.add_theme_font_override("font", Ui.mono())
		row.add_child(l)
		row.add_child(CyberUi.table_label("" if bool(entry["dir"]) else _bytes_text(int(entry["bytes"])), 90, 10, DIM))
		row.add_child(CyberUi.table_label("folder" if bool(entry["dir"]) else name.get_extension(), 70, 10, DIM))

func _on_file_dropped(path: String) -> void:
	var message := OSState.create_archive_of(path)
	_status.text = message
	if message.begins_with("Created"):
		_selected = message.substr(8).split(" with ")[0]
		_refresh()
	OSState.notify(message)

func _select(file: String) -> void:
	_selected = file
	_refresh()

func _on_create() -> void:
	var folder := "/"
	if _source.item_count > 0 and _source.selected >= 0:
		folder = _source.get_item_text(_source.selected)
	var message := OSState.create_archive(_name.text, folder)
	_status.text = message
	if message.begins_with("Created"):
		_name.text = ""
		_selected = message.substr(8).split(" with ")[0]
		_refresh()
		OSState.notify(message)

func _on_extract() -> void:
	if _selected == "":
		return
	var target := "/"
	if _target.item_count > 0 and _target.selected >= 0:
		target = _target.get_item_text(_target.selected)
	var message := OSState.extract_archive(_selected, target)
	_status.text = message
	OSState.notify(message)

func _on_delete() -> void:
	if _selected == "":
		return
	var name := _selected
	if OSState.delete_archive(name):
		_status.text = "Deleted " + name
		_selected = ""
		_refresh()
		OSState.notify("Deleted " + name)

func _bytes_text(bytes: int) -> String:
	if bytes < 1024:
		return "%d B" % bytes
	if bytes < 1024 * 1024:
		return "%.1f KB" % (float(bytes) / 1024.0)
	return "%.1f MB" % (float(bytes) / (1024.0 * 1024.0))
