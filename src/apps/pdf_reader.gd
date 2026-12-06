class_name PdfReaderApp
extends Control

# The simulated file system stores a PDF as its text layer, so pages are split
# on the form feed a real print stream uses between them.
const PAGE_BREAK := "\f"
const INK := Color("#22252b")
const INK_DIM := Color("#5c6069")
const PAPER := Color("#f4f1e9")
const PAPER_EDGE := Color("#d9d4c6")
const HIGHLIGHT := Color("#ffe08a")
const ZOOM_STEPS := [0.75, 1.0, 1.25, 1.5, 2.0]

var file_path := ""

var _page := 0
var _pages: Array = []
var _title := ""
var _zoom := 1.0
var _query := ""
var _matches: Array = []
var _match_at := -1

var _body: VBoxContainer
var _sidebar: VBoxContainer
var _page_label: Label
var _zoom_label: Label
var _match_label: Label
var _bookmark_button: Button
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
	var split := HBoxContainer.new()
	split.size_flags_vertical = Control.SIZE_EXPAND_FILL
	split.add_theme_constant_override("separation", 0)
	root.add_child(split)
	split.add_child(_build_sidebar())
	var scroll := ScrollContainer.new()
	scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	split.add_child(scroll)
	var pad := MarginContainer.new()
	pad.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	pad.add_theme_constant_override("margin_left", 22)
	pad.add_theme_constant_override("margin_right", 22)
	pad.add_theme_constant_override("margin_top", 16)
	pad.add_theme_constant_override("margin_bottom", 24)
	scroll.add_child(pad)
	_body = VBoxContainer.new()
	_body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_body.add_theme_constant_override("separation", 0)
	pad.add_child(_body)
	_load_document()
	_refresh_sidebar()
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
	_page_label.custom_minimum_size = Vector2(86, 0)
	row.add_child(_page_label)
	row.add_child(_divider())
	row.add_child(_zoom_button("−", -1))
	_zoom_label = Ui.label("100%", 10, Ui.TEXT_DIM)
	_zoom_label.custom_minimum_size = Vector2(42, 0)
	_zoom_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	row.add_child(_zoom_label)
	row.add_child(_zoom_button("＋", 1))
	var search := LineEdit.new()
	search.placeholder_text = "Search this document"
	search.custom_minimum_size = Vector2(190, 28)
	search.clear_button_enabled = true
	search.add_theme_font_size_override("font_size", 11)
	search.add_theme_stylebox_override("normal", Ui.box(Color(1, 1, 1, 0.06), 7, Color(1, 1, 1, 0.09)))
	search.add_theme_stylebox_override("focus", Ui.box(Color(1, 1, 1, 0.09), 7, Ui.ACCENT))
	search.text_changed.connect(_on_search)
	search.text_submitted.connect(func(_text: String) -> void: _next_match(1))
	row.add_child(search)
	_match_label = Ui.label("", 10, Ui.TEXT_FAINT)
	_match_label.custom_minimum_size = Vector2(72, 0)
	row.add_child(_match_label)
	var fill := Control.new()
	fill.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	fill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(fill)
	_bookmark_button = CyberUi.action_button("Bookmark", Ui.WARN)
	_bookmark_button.custom_minimum_size = Vector2(0, 28)
	_bookmark_button.tooltip_text = "Remember this page in the sidebar"
	_bookmark_button.pressed.connect(_toggle_bookmark)
	row.add_child(_bookmark_button)
	var print_button := CyberUi.action_button("Print", Ui.ACCENT)
	print_button.custom_minimum_size = Vector2(0, 28)
	print_button.pressed.connect(_print_document)
	row.add_child(print_button)
	return p

func _divider() -> Control:
	var line := ColorRect.new()
	line.color = Color("#2b3140")
	line.custom_minimum_size = Vector2(1, 22)
	return line

func _zoom_button(text: String, step: int) -> Button:
	var b := CyberUi.action_button(" " + text + " ", Ui.TEXT)
	b.custom_minimum_size = Vector2(28, 28)
	b.pressed.connect(_zoom_by.bind(step))
	return b

func _build_sidebar() -> Control:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", Ui.box(Color("#0a0c11"), 0, Color("#2b3140")))
	p.custom_minimum_size = Vector2(244, 0)
	var m := MarginContainer.new()
	m.add_theme_constant_override("margin_left", 14)
	m.add_theme_constant_override("margin_right", 12)
	m.add_theme_constant_override("margin_top", 14)
	m.add_theme_constant_override("margin_bottom", 12)
	p.add_child(m)
	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	m.add_child(scroll)
	_sidebar = VBoxContainer.new()
	_sidebar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_sidebar.add_theme_constant_override("separation", 3)
	scroll.add_child(_sidebar)
	return p

func _meta_row(key: String, value: String) -> void:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	_sidebar.add_child(row)
	var k := Ui.label(key, 9, Ui.TEXT_FAINT)
	k.custom_minimum_size = Vector2(56, 0)
	row.add_child(k)
	var v := Ui.label(value, 9, Ui.TEXT_DIM)
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	row.add_child(v)

func _refresh_sidebar() -> void:
	if _sidebar == null:
		return
	for c in _sidebar.get_children():
		_sidebar.remove_child(c)
		c.queue_free()
	_sidebar.add_child(Ui.label("DOCUMENT", 9, Ui.TEXT_FAINT))
	_meta_row("Title", _title if _title != "" else _display_name())
	_meta_row("File", file_path.get_file())
	_meta_row("Pages", str(_pages.size()))
	var content := OSState.read_file(file_path)
	_meta_row("Size", "%d KB" % int(maxf(1.0, float(content.to_utf8_buffer().size()) / 1024.0)))
	_meta_row("Producer", "VANTA Document Engine 2.4")
	_meta_row("Location", OSState.parent_path(file_path))
	_sidebar.add_child(Ui.gap(10))
	_sidebar.add_child(Ui.label("BOOKMARKS", 9, Ui.TEXT_FAINT))
	var pages := OSState.pdf_bookmark_pages(file_path)
	if pages.is_empty():
		_sidebar.add_child(Ui.label("No bookmarks yet. Use Bookmark to keep a page.", 9, Ui.TEXT_FAINT))
	else:
		for raw in pages:
			var page := int(raw)
			var b := CyberUi.row_button(24)
			var row := CyberUi.row_content(b)
			row.add_child(UiIcon.new("pin", 9, Ui.WARN))
			var l := Ui.label("Page %d" % (page + 1), 10, Ui.TEXT_DIM)
			l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			l.mouse_filter = Control.MOUSE_FILTER_IGNORE
			row.add_child(l)
			b.pressed.connect(_go_to.bind(page))
			_sidebar.add_child(b)
	if not _matches.is_empty():
		_sidebar.add_child(Ui.gap(10))
		_sidebar.add_child(Ui.label("SEARCH HITS", 9, Ui.TEXT_FAINT))
		var shown := 0
		for raw in _matches:
			if shown >= 8:
				break
			var hit: Dictionary = raw
			var b := CyberUi.row_button(24)
			var row := CyberUi.row_content(b)
			row.add_child(UiIcon.new("search", 9, Ui.ACCENT))
			var l := Ui.label("Page %d · %s" % [int(hit["page"]) + 1, String(hit["text"])], 9, Ui.TEXT_DIM)
			l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			l.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
			l.mouse_filter = Control.MOUSE_FILTER_IGNORE
			row.add_child(l)
			b.pressed.connect(_go_to.bind(int(hit["page"])))
			_sidebar.add_child(b)
			shown += 1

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

func _zoom_by(step: int) -> void:
	var at := ZOOM_STEPS.find(_zoom)
	if at < 0:
		at = 1
	var next := clampi(at + step, 0, ZOOM_STEPS.size() - 1)
	if is_equal_approx(float(ZOOM_STEPS[next]), _zoom):
		return
	_zoom = float(ZOOM_STEPS[next])
	_zoom_label.text = "%d%%" % int(round(_zoom * 100.0))
	_show_page()

func _go_to(page: int) -> void:
	if _pages.is_empty():
		return
	var target := clampi(page, 0, _pages.size() - 1)
	if target == _page:
		return
	_page = target
	_show_page()

func _turn(step: int) -> void:
	_go_to(_page + step)

func _on_search(text: String) -> void:
	_query = text.strip_edges()
	_matches = []
	_match_at = -1
	if _query != "":
		var needle := _query.to_lower()
		for page in range(_pages.size()):
			var lines := _page_lines(String(_pages[page]))
			for line_at in range(lines.size()):
				if String(lines[line_at]).to_lower().contains(needle):
					_matches.append({"page": page, "line": line_at, "text": String(lines[line_at])})
	_match_label.text = "" if _matches.is_empty() else "1 of %d" % _matches.size()
	_refresh_sidebar()
	if _matches.is_empty():
		_show_page()
		return
	_match_at = 0
	_page = int(_matches[0]["page"])
	_show_page()

func _next_match(step: int) -> void:
	if _matches.is_empty():
		return
	_match_at = (_match_at + step) % _matches.size()
	if _match_at < 0:
		_match_at += _matches.size()
	_match_label.text = "%d of %d" % [_match_at + 1, _matches.size()]
	_page = int(_matches[_match_at]["page"])
	_show_page()

func _toggle_bookmark() -> void:
	if _pages.is_empty():
		return
	var on := OSState.toggle_pdf_bookmark(file_path, _page)
	OSState.notify("Page %d %s." % [_page + 1, "bookmarked" if on else "removed from bookmarks"])
	_refresh_sidebar()
	_show_page()

func _print_document() -> void:
	if _pages.is_empty():
		return
	var dialog := ConfirmDialog.ask(self, "Print", "Send %d page%s to Vanta PDF Printer?" % [_pages.size(), "" if _pages.size() == 1 else "s"], "Print", false)
	if dialog != null:
		dialog.answered.connect(_print_confirmed)

func _print_confirmed(ok: bool) -> void:
	if not ok:
		return
	OSState.note_activity(2.0, 8.0, 0.0, "pdf")
	OSState.push_notification("Print", "%s · %d pages queued on Vanta PDF Printer." % [_display_name(), _pages.size()], "Print")
	OSState.notify("Print job queued on Vanta PDF Printer.")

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
	if _bookmark_button != null:
		var marked := OSState.is_pdf_bookmarked(file_path, _page)
		_bookmark_button.text = "Bookmarked" if marked else "Bookmark"
		_bookmark_button.add_theme_color_override("font_color", Ui.WARN if marked else Ui.TEXT_DIM)
	var paper := PanelContainer.new()
	paper.add_theme_stylebox_override("panel", Ui.box(PAPER, 4, PAPER_EDGE))
	paper.custom_minimum_size = Vector2(0, 620.0 * _zoom)
	_body.add_child(paper)
	var pad := MarginContainer.new()
	pad.add_theme_constant_override("margin_left", int(46.0 * _zoom))
	pad.add_theme_constant_override("margin_right", int(46.0 * _zoom))
	pad.add_theme_constant_override("margin_top", int(40.0 * _zoom))
	pad.add_theme_constant_override("margin_bottom", int(28.0 * _zoom))
	paper.add_child(pad)
	var page_box := VBoxContainer.new()
	page_box.add_theme_constant_override("separation", int(10.0 * _zoom))
	pad.add_child(page_box)
	if _page == 0 and _title != "":
		var heading := Ui.label(_title, int(20.0 * _zoom), INK)
		heading.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		page_box.add_child(heading)
		var rule := ColorRect.new()
		rule.color = Color("#c9c3b3")
		rule.custom_minimum_size = Vector2(0, 1)
		page_box.add_child(rule)
		page_box.add_child(Ui.gap(4))
	var lines := _page_lines(String(_pages[_page]))
	for line_at in range(lines.size()):
		page_box.add_child(_line_label(String(lines[line_at]), _is_hit(line_at)))
	var fill := Control.new()
	fill.size_flags_vertical = Control.SIZE_EXPAND_FILL
	fill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	page_box.add_child(fill)
	var footer := Ui.label("%s · page %d of %d" % [_display_name(), _page + 1, total], int(9.0 * _zoom), INK_DIM)
	footer.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	page_box.add_child(footer)

func _is_hit(line_at: int) -> bool:
	if _query == "":
		return false
	for raw in _matches:
		var hit: Dictionary = raw
		if int(hit["page"]) == _page and int(hit["line"]) == line_at:
			return true
	return false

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

func _line_label(line: String, hit: bool) -> Control:
	if line == "":
		return Ui.gap(6.0 * _zoom)
	var control: Control = null
	if line.begins_with("#"):
		var heading := Ui.label(line.trim_prefix("#").strip_edges(), int(15.0 * _zoom), INK)
		heading.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		control = heading
	elif line.begins_with("- ") or line.begins_with("• "):
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 8)
		row.add_child(Ui.label("•", int(12.0 * _zoom), INK_DIM))
		var body := Ui.label(line.substr(2).strip_edges(), int(12.0 * _zoom), INK)
		body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(body)
		control = row
	else:
		var body := Ui.label(line, int(12.0 * _zoom), INK)
		body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		control = body
	if hit:
		# Search hits get a marker behind the line, the way a reader shows them.
		var marker := PanelContainer.new()
		marker.add_theme_stylebox_override("panel", Ui.box(HIGHLIGHT, 3))
		var m := MarginContainer.new()
		m.add_theme_constant_override("margin_left", 4)
		m.add_theme_constant_override("margin_right", 4)
		marker.add_child(m)
		m.add_child(control)
		return marker
	return control
