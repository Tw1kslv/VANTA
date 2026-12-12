class_name TextViewer
extends Control

var file_path := ""
# A new text file opens here for writing; saved notes open read-only.
var editable := false

var _edit: TextEdit
var _saved_text := ""

func _ready() -> void:
	var v := VBoxContainer.new()
	add_child(v)
	v.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	v.add_theme_constant_override("separation", 0)
	var head := MarginContainer.new()
	head.add_theme_constant_override("margin_left", 16)
	head.add_theme_constant_override("margin_right", 16)
	head.add_theme_constant_override("margin_top", 12)
	head.add_theme_constant_override("margin_bottom", 10)
	v.add_child(head)
	var hv := VBoxContainer.new()
	hv.add_theme_constant_override("separation", 2)
	head.add_child(hv)
	var title_row := HBoxContainer.new()
	title_row.add_theme_constant_override("separation", 10)
	hv.add_child(title_row)
	var title := Ui.label(file_path.get_file(), 14, Ui.TEXT)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title_row.add_child(title)
	if editable:
		var save := CyberUi.action_button("  Save  ", Ui.OK)
		save.custom_minimum_size = Vector2(0, 26)
		save.pressed.connect(_save)
		title_row.add_child(save)
	hv.add_child(Ui.label(file_path, 11, Ui.TEXT_FAINT))
	_edit = TextEdit.new()
	if editable:
		_edit.editable = true
		_edit.gui_input.connect(_on_input)
	else:
		_edit.editable = false
	_saved_text = OSState.read_file(file_path)
	_edit.text = _saved_text
	_edit.add_theme_font_override("font", Ui.mono())
	_edit.add_theme_font_size_override("font_size", 12)
	_edit.add_theme_color_override("font_color", Ui.TEXT)
	_edit.add_theme_stylebox_override("normal", Ui.box(Color(0.06, 0.064, 0.076), 0))
	_edit.size_flags_vertical = Control.SIZE_EXPAND_FILL
	v.add_child(_edit)

func _on_input(event: InputEvent) -> void:
	if not editable or not (event is InputEventKey):
		return
	var key := event as InputEventKey
	if key.pressed and key.ctrl_pressed and key.keycode == KEY_S:
		_save()
		accept_event()

func _save() -> void:
	if _edit == null:
		return
	if _edit.text == _saved_text:
		OSState.notify("No changes to save.")
		return
	if not OSState.write_file(file_path, _edit.text):
		var reason := OSState.consume_denial()
		OSState.notify(reason if reason != "" else "That file could not be written.")
		return
	_saved_text = _edit.text
	OSState.save_if_changed()
	OSState.notify("Saved " + file_path.get_file() + ".")
