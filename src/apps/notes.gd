class_name NotesApp
extends Control

const BG := Color("#0d1017")
const LINE := Color("#2b3140")
const DIM := Color("#a6adbb")

var _list: VBoxContainer
var _title: LineEdit
var _body: TextEdit
var _status: Label
var initial_note := ""
# A text file opened from File Explorer becomes a new note with its contents.
var initial_file := ""

var _current := ""
var _loading := false
var _save_timer: Timer

func _ready() -> void:
	var bg := ColorRect.new()
	bg.color = BG
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(bg)
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var root := VBoxContainer.new()
	add_child(root)
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.add_theme_constant_override("separation", 0)
	root.add_child(CyberUi.header("Notes", "VANTA Notes · saved on this workstation", "notes", Color("#ffd98a")))
	var body := HBoxContainer.new()
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.add_theme_constant_override("separation", 0)
	root.add_child(body)
	body.add_child(_sidebar())
	body.add_child(_editor())
	_save_timer = Timer.new()
	_save_timer.one_shot = true
	_save_timer.wait_time = 0.8
	_save_timer.timeout.connect(_flush)
	add_child(_save_timer)
	var drop := DropTarget.new()
	drop.setup("Drop a text file to insert its contents")
	drop.dropped.connect(_on_file_dropped)
	add_child(drop)
	if initial_file != "":
		var id := OSState.new_note()
		var content := OSState.read_file(initial_file)
		if id != "":
			OSState.update_note(id, initial_file.get_file(), content)
			_select(id)
	elif initial_note != "" and not OSState.note_by_id(initial_note).is_empty():
		_select(initial_note)
	else:
		_select(_first_id())

func _notification(what: int) -> void:
	if what == NOTIFICATION_EXIT_TREE:
		_flush()

func _first_id() -> String:
	if OSState.notes.is_empty():
		return ""
	return String(OSState.notes[0]["id"])

func _sidebar() -> Control:
	var side := PanelContainer.new()
	side.add_theme_stylebox_override("panel", Ui.box(Color(0.085, 0.092, 0.112), 0, Color(1, 1, 1, 0.05)))
	side.custom_minimum_size = Vector2(280, 0)
	var margin := MarginContainer.new()
	margin.add_theme_constant_override("margin_left", 10)
	margin.add_theme_constant_override("margin_right", 10)
	margin.add_theme_constant_override("margin_top", 10)
	margin.add_theme_constant_override("margin_bottom", 10)
	side.add_child(margin)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 8)
	margin.add_child(v)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 6)
	v.add_child(row)
	var hint := Ui.label("All notes", 11, Ui.TEXT_FAINT)
	hint.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(hint)
	var add := CyberUi.action_button("+ New", Color("#ffd98a"))
	add.pressed.connect(_on_new)
	row.add_child(add)
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	v.add_child(scroll)
	_list = VBoxContainer.new()
	_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_list.add_theme_constant_override("separation", 4)
	scroll.add_child(_list)
	return side

func _editor() -> Control:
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
	_title = LineEdit.new()
	_title.placeholder_text = "Note title"
	_title.custom_minimum_size = Vector2(0, 34)
	_title.add_theme_font_size_override("font_size", 15)
	_title.add_theme_color_override("font_color", Ui.TEXT)
	_title.add_theme_stylebox_override("normal", Ui.box(Color(1, 1, 1, 0.05), 8, Color(1, 1, 1, 0.09)))
	_title.add_theme_stylebox_override("focus", Ui.box(Color(1, 1, 1, 0.07), 8, Ui.ACCENT))
	_title.text_changed.connect(_on_text_changed)
	col.add_child(_title)
	_body = TextEdit.new()
	_body.placeholder_text = "Write your notes here. Everything saves as you type."
	_body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_body.add_theme_font_override("font", Ui.mono())
	_body.add_theme_font_size_override("font_size", 12)
	_body.add_theme_color_override("font_color", Ui.TEXT)
	_body.add_theme_color_override("caret_color", Ui.ACCENT)
	_body.add_theme_stylebox_override("normal", Ui.box(Color(1, 1, 1, 0.04), 8, Color(1, 1, 1, 0.08)))
	_body.add_theme_stylebox_override("focus", Ui.box(Color(1, 1, 1, 0.06), 8, Ui.ACCENT))
	_body.text_changed.connect(_on_text_changed)
	col.add_child(_body)
	var foot := HBoxContainer.new()
	foot.add_theme_constant_override("separation", 8)
	col.add_child(foot)
	_status = Ui.label("", 10, DIM)
	_status.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	foot.add_child(_status)
	var remove := Ui.flat_button("Delete note", 11)
	remove.pressed.connect(_on_delete)
	foot.add_child(remove)
	return v

func _refresh_list() -> void:
	for c in _list.get_children():
		_list.remove_child(c)
		c.queue_free()
	for note in OSState.notes:
		var id := String(note["id"])
		var b := CyberUi.selected_row_button(48) if id == _current else CyberUi.row_button(48)
		var row := CyberUi.row_content(b)
		var col := VBoxContainer.new()
		col.add_theme_constant_override("separation", -2)
		col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		col.mouse_filter = Control.MOUSE_FILTER_IGNORE
		row.add_child(col)
		var title := Ui.label(String(note["title"]), 11, Ui.TEXT)
		title.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		title.mouse_filter = Control.MOUSE_FILTER_IGNORE
		col.add_child(title)
		var preview := String(note["body"]).strip_edges().replace("\n", " ")
		if preview == "":
			preview = "Empty note"
		var sub := Ui.label(preview, 9, Ui.TEXT_FAINT)
		sub.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		sub.mouse_filter = Control.MOUSE_FILTER_IGNORE
		col.add_child(sub)
		var when := Ui.label(String(note["updated"]), 9, DIM)
		when.mouse_filter = Control.MOUSE_FILTER_IGNORE
		row.add_child(when)
		b.pressed.connect(_select.bind(id))
		_list.add_child(b)

func _select(id: String) -> void:
	_current = id
	var note := OSState.note_by_id(id)
	_loading = true
	_title.text = String(note.get("title", ""))
	_body.text = String(note.get("body", ""))
	_title.editable = not note.is_empty()
	_body.editable = not note.is_empty()
	_loading = false
	if note.is_empty():
		_status.text = "No notes yet · press New to start one"
	else:
		_status.text = "Edited " + String(note["updated"]) + " · saved automatically"
	_refresh_list()

func _on_file_dropped(path: String) -> void:
	if _current == "" or _body == null or not is_instance_valid(_body):
		return
	var ext := path.get_extension().to_lower()
	var insert := ""
	if ext in ["txt", "md", "log", "json", "csv", "conf", "xml", "yaml", "yml"]:
		insert = OSState.read_file(path)
	else:
		insert = "[" + path + "]"
	if insert == "":
		OSState.notify("That file is empty.")
		return
	_body.insert_text_at_caret(insert)
	_body.grab_focus()
	_on_text_changed()

func _on_new() -> void:
	var id := OSState.new_note()
	OSState.save_if_changed()
	_select(id)
	_title.grab_focus()

func _on_delete() -> void:
	if _current == "":
		return
	OSState.delete_note(_current)
	OSState.save_if_changed()
	_select(_first_id())

func _on_text_changed() -> void:
	if _loading or _current == "":
		return
	OSState.update_note(_current, _title.text, _body.text)
	var note := OSState.note_by_id(_current)
	_status.text = "Edited " + String(note.get("updated", "")) + " · saving soon"
	_refresh_list()
	_save_timer.start()

func _flush() -> void:
	if not OSState.session_ready:
		return
	OSState.save_if_changed()
	if _current != "":
		var note := OSState.note_by_id(_current)
		if not note.is_empty():
			_status.text = "Edited " + String(note["updated"]) + " · saved"
