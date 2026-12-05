class_name TextViewer
extends Control

var file_path := ""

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
	hv.add_child(Ui.label(file_path.get_file(), 14, Ui.TEXT))
	hv.add_child(Ui.label(file_path, 11, Ui.TEXT_FAINT))
	var text := TextEdit.new()
	text.editable = false
	text.text = OSState.read_file(file_path)
	text.add_theme_font_override("font", Ui.mono())
	text.add_theme_font_size_override("font_size", 12)
	text.add_theme_color_override("font_color", Ui.TEXT)
	text.add_theme_stylebox_override("normal", Ui.box(Color(0.06, 0.064, 0.076), 0))
	text.size_flags_vertical = Control.SIZE_EXPAND_FILL
	v.add_child(text)
