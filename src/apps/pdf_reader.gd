class_name PdfReaderApp
extends Control

# The simulated file system stores a PDF as its text layer, so pages are split
# on the form feed a real print stream uses between them.
const PAGE_BREAK := "\f"
const INK := Color("#22252b")
const INK_DIM := Color("#5c6069")
const PAPER := Color("#f4f1e9")
const PAPER_EDGE := Color("#d9d4c6")

var file_path := ""

var _page := 0
var _pages: Array = []
var _title := ""
var _body: VBoxContainer
var _page_label: Label
var _prev: Button
var _next: Button

func _ready() -> void:
	var bg := ColorRect.new()
	bg.color = Color("#0d1017")
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(bg)
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var root := VBoxContainer.new()
	add_child(root)
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.add_theme_constant_override("separation", 0)
	root.add_child(CyberUi.header("PDF Reader", _display_name() + " · " + file_path, "file", Color("#ff9f6e")))
	root.add_child(_toolbar())
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	root.add_child(scroll)
	var pad := MarginContainer.new()
	pad.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	pad.add_theme_constant_override("margin_left", 26)
	pad.add_theme_constant_override("margin_right", 26)
	pad.add_theme_constant_override("margin_top", 18)
	pad.add_theme_constant_override("margin_bottom", 24)
	scroll.add_child(pad)
	_body = VBoxContainer.new()
	_body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_body.add_theme_constant_override("separation", 0)
	pad.add_child(_body)
	_load_document()
	_show_page()

func _display_name() -> String:
	var clean := file_path.get_file().get_basename().replace("_", " ").replace("-", " ").strip_edges()
	if clean == "":
		return "Document"
	return clean.capitalize()

func _toolbar() -> Control:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", Ui.box(Color("#12151e"), 0, Color("#2b3140")))
	var m := MarginContainer.new()
	m.add_theme_constant_override("margin_left", 14)
	m.add_theme_constant_override("margin_right", 14)
	m.add_theme_constant_override("margin_top", 7)
	m.add_theme_constant_override("margin_bottom", 7)
	p.add_child(m)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	m.add_child(row)
	_prev = CyberUi.action_button("  ‹  ", Ui.TEXT_DIM)
	_prev.tooltip_text = "Previous page"
	_prev.custom_minimum_size = Vector2(40, 28)
	_prev.pressed.connect(_turn.bind(-1))
	row.add_child(_prev)
	_next = CyberUi.action_button("  ›  ", Ui.TEXT_DIM)
	_next.tooltip_text = "Next page"
	_next.custom_minimum_size = Vector2(40, 28)
	_next.pressed.connect(_turn.bind(1))
	row.add_child(_next)
	_page_label = Ui.label("", 11, Ui.TEXT_DIM)
	row.add_child(_page_label)
	var fill := Control.new()
	fill.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	fill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(fill)
	row.add_child(Ui.pill("Text layer", Color("#ff9f6e")))
	return p

func _load_document() -> void:
	_pages = []
	var content := OSState.read_file(file_path)
	if content.strip_edges() == "":
		return
	for raw in content.split(PAGE_BREAK):
		if raw.strip_edges() != "":
			_pages.append(raw.strip_edges())
	if _pages.is_empty():
		return
	# A familiar document heading comes from the first line of the first page.
	var first_line := String(_pages[0]).split("\n")[0].strip_edges()
	_title = first_line.trim_prefix("#").strip_edges()

func _turn(step: int) -> void:
	var target := clampi(_page + step, 0, maxi(_pages.size() - 1, 0))
	if target == _page:
		return
	_page = target
	_show_page()

func _show_page() -> void:
	if _body == null:
		return
	for c in _body.get_children():
		_body.remove_child(c)
		c.queue_free()
	if _pages.is_empty():
		_body.add_child(Ui.label("This document could not be opened.", 13, Ui.TEXT))
		_body.add_child(Ui.label(file_path, 11, Ui.TEXT_FAINT))
		if _page_label != null:
			_page_label.text = "No pages"
		return
	var total := _pages.size()
	_page = clampi(_page, 0, total - 1)
	_page_label.text = "Page %d of %d" % [_page + 1, total]
	_prev.disabled = _page == 0
	_next.disabled = _page == total - 1
	# The paper sits in a fixed-width column so a wide window looks like a reader
	# rather than a wall of text.
	var column := MarginContainer.new()
	column.add_theme_constant_override("margin_left", 0)
	column.add_theme_constant_override("margin_right", 0)
	_body.add_child(column)
	var paper := PanelContainer.new()
	paper.add_theme_stylebox_override("panel", Ui.box(PAPER, 4, PAPER_EDGE))
	paper.custom_minimum_size = Vector2(0, 620)
	column.add_child(paper)
	var pad := MarginContainer.new()
	pad.add_theme_constant_override("margin_left", 46)
	pad.add_theme_constant_override("margin_right", 46)
	pad.add_theme_constant_override("margin_top", 40)
	pad.add_theme_constant_override("margin_bottom", 30)
	paper.add_child(pad)
	var page_box := VBoxContainer.new()
	page_box.add_theme_constant_override("separation", 10)
	pad.add_child(page_box)
	if _page == 0 and _title != "":
		var heading := Ui.label(_title, 20, INK)
		heading.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		page_box.add_child(heading)
		var rule := ColorRect.new()
		rule.color = Color("#c9c3b3")
		rule.custom_minimum_size = Vector2(0, 1)
		page_box.add_child(rule)
		page_box.add_child(Ui.gap(4))
	for line in _page_lines(String(_pages[_page])):
		page_box.add_child(_line_label(line))
	var fill := Control.new()
	fill.size_flags_vertical = Control.SIZE_EXPAND_FILL
	fill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	page_box.add_child(fill)
	var footer := Ui.label("%s · page %d of %d" % [_display_name(), _page + 1, total], 9, INK_DIM)
	footer.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	page_box.add_child(footer)

func _page_lines(text: String) -> Array:
	var out: Array = []
	for raw in text.split("\n"):
		var line := String(raw).strip_edges()
		if line == "":
			# Blank lines separate paragraphs; the spacing is drawn instead.
			if not out.is_empty() and String(out[-1]) != "":
				out.append("")
			continue
		out.append(line)
	while not out.is_empty() and String(out[-1]) == "":
		out.pop_back()
	return out

func _line_label(line: String) -> Control:
	if line == "":
		return Ui.gap(6)
	if line.begins_with("#"):
		var heading := Ui.label(line.trim_prefix("#").strip_edges(), 15, INK)
		heading.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		return heading
	if line.begins_with("- ") or line.begins_with("• "):
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 8)
		var dot := Ui.label("•", 12, INK_DIM)
		row.add_child(dot)
		var body := Ui.label(line.substr(2).strip_edges(), 12, INK)
		body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(body)
		return row
	var body := Ui.label(line, 12, INK)
	body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return body
