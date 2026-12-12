class_name HashCalculatorApp
extends Control

const BG := Color("#0d1017")
const LINE := Color("#2b3140")
const DIM := Color("#a6adbb")

var _text: TextEdit
var _file_path: LineEdit
var _values: Dictionary = {}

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
	root.add_child(CyberUi.header("Hash Calculator", "VANTA HashCalc · MD5, SHA-1 and SHA-256", "hash", Color("#b197fc")))
	# Full-width text fields read like a web page; cap the form column instead.
	var center := CenteredWidth.new()
	center.setup(900.0)
	center.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	center.size_flags_vertical = Control.SIZE_EXPAND_FILL
	root.add_child(center)
	var pad := MarginContainer.new()
	pad.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	pad.size_flags_vertical = Control.SIZE_EXPAND_FILL
	pad.add_theme_constant_override("margin_left", 14)
	pad.add_theme_constant_override("margin_right", 14)
	pad.add_theme_constant_override("margin_top", 12)
	pad.add_theme_constant_override("margin_bottom", 12)
	center.add_child(pad)
	var v := VBoxContainer.new()
	v.size_flags_vertical = Control.SIZE_EXPAND_FILL
	v.add_theme_constant_override("separation", 10)
	pad.add_child(v)
	v.add_child(_input_card())
	v.add_child(_results_card())
	v.add_child(_file_card())
	var fill := Control.new()
	fill.size_flags_vertical = Control.SIZE_EXPAND_FILL
	fill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_child(fill)

func _input_card() -> Control:
	var p := CyberUi.card(LINE)
	var v := CyberUi.inner(p, 14)
	v.add_child(Ui.label("Input text", 12, Ui.TEXT))
	_text = TextEdit.new()
	_text.custom_minimum_size = Vector2(0, 92)
	_text.text = "ACME assessment evidence"
	_text.add_theme_font_override("font", Ui.mono())
	_text.add_theme_font_size_override("font_size", 11)
	_text.add_theme_color_override("font_color", Ui.TEXT)
	_text.add_theme_color_override("caret_color", Ui.ACCENT)
	_text.add_theme_stylebox_override("normal", Ui.box(Color(1, 1, 1, 0.05), 6, Color(1, 1, 1, 0.09)))
	_text.add_theme_stylebox_override("focus", Ui.box(Color(1, 1, 1, 0.07), 6, Ui.ACCENT))
	v.add_child(_text)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	v.add_child(row)
	var calc := CyberUi.action_button("Calculate hashes", Color("#b197fc"))
	calc.pressed.connect(_calculate_text)
	row.add_child(calc)
	var clear := Ui.flat_button("Clear", 11)
	clear.pressed.connect(_clear_text)
	row.add_child(clear)
	var note := Ui.label("Hashes are computed over the UTF-8 bytes of the text.", 9, DIM)
	note.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	note.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(note)
	return p

func _clear_text() -> void:
	_text.text = ""
	for key in _values.keys():
		var label: Label = _values[key]
		label.text = "—"

func _results_card() -> Control:
	var p := CyberUi.card(LINE)
	var v := CyberUi.inner(p, 14)
	v.add_child(Ui.label("Digests", 12, Ui.TEXT))
	_values.clear()
	for algo in ["MD5", "SHA-1", "SHA-256"]:
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 8)
		v.add_child(row)
		var name := Ui.label(algo, 10, DIM)
		name.custom_minimum_size = Vector2(64, 0)
		row.add_child(name)
		var value := CyberUi.mono_label("—", 10, Ui.TEXT)
		value.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		value.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		row.add_child(value)
		_values[algo] = value
		var copy := CyberUi.action_button("Copy", Ui.ACCENT)
		copy.custom_minimum_size = Vector2(58, 24)
		copy.pressed.connect(_copy.bind(algo))
		row.add_child(copy)
	var note := Ui.label("Copy sends the digest to the clipboard.", 9, DIM)
	v.add_child(note)
	return p

func _file_card() -> Control:
	var p := CyberUi.card(LINE)
	var v := CyberUi.inner(p, 14)
	var head := HBoxContainer.new()
	v.add_child(head)
	var title := Ui.strong("Hash a file", 13, Ui.TEXT)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(title)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	v.add_child(row)
	_file_path = LineEdit.new()
	_file_path.text = OSState.client_folder() + "/credentials_backup.csv"
	_file_path.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_file_path.add_theme_font_override("font", Ui.mono())
	_file_path.add_theme_font_size_override("font_size", 11)
	_file_path.add_theme_color_override("font_color", Ui.TEXT)
	_file_path.add_theme_color_override("caret_color", Ui.ACCENT)
	_file_path.add_theme_stylebox_override("normal", Ui.box(Color(1, 1, 1, 0.05), 6, Color(1, 1, 1, 0.09)))
	_file_path.add_theme_stylebox_override("focus", Ui.box(Color(1, 1, 1, 0.07), 6, Ui.ACCENT))
	row.add_child(_file_path)
	var calc := CyberUi.action_button("Hash file", Color("#b197fc"))
	calc.pressed.connect(_calculate_file)
	row.add_child(calc)
	return p

func _calculate_text() -> void:
	_update(_text.text, "text")

func _calculate_file() -> void:
	var path := _file_path.text.strip_edges()
	var content := OSState.read_file(path)
	if content == "":
		OSState.notify("Cannot read '" + path + "'. Check the path in File Explorer.")
		return
	_update(content, path.get_file())
	OSState.notify("Hashed " + path.get_file() + " · " + str(content.length()) + " bytes")

func _update(source: String, label: String) -> void:
	if source == "":
		OSState.notify("Enter some text or pick a file first.")
		return
	var md5: Label = _values["MD5"]
	var sha1: Label = _values["SHA-1"]
	var sha256: Label = _values["SHA-256"]
	md5.text = _hash(source, HashingContext.HASH_MD5)
	sha1.text = _hash(source, HashingContext.HASH_SHA1)
	sha256.text = _hash(source, HashingContext.HASH_SHA256)
	OSState.collect_evidence("t6", 0, "hash", "Artifact hashed: " + label, "MD5, SHA-1 and SHA-256 computed for " + label + ".", "Hash Calculator")
	# The case chain counts a hash only when the artefact is the one the alert
	# named; hashing a random file is not correlation.
	OSState.note_hash_checked(label)
	OSState.notify("Computed MD5, SHA-1 and SHA-256 for " + label + ".")

func _hash(source: String, algo: HashingContext.HashType) -> String:
	var ctx := HashingContext.new()
	ctx.start(algo)
	ctx.update(source.to_utf8_buffer())
	return ctx.finish().hex_encode()

func _copy(algo: String) -> void:
	var label: Label = _values[algo]
	if label.text == "—" or label.text == "":
		OSState.notify("Calculate the hashes before copying.")
		return
	DisplayServer.clipboard_set(label.text)
	OSState.notify(algo + " digest copied to the clipboard.")
