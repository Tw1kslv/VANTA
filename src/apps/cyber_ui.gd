class_name CyberUi
extends RefCounted

const LINE := Color("#1d2a41")
const CARD := Color("#0f1828")
const DIM := Color("#8494b0")

static func header(title: String, subtitle: String, icon_kind: String, tint: Color) -> Control:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", Ui.box(Color("#0b1322"), 0, LINE))
	var m := MarginContainer.new()
	m.add_theme_constant_override("margin_left", 16)
	m.add_theme_constant_override("margin_right", 16)
	m.add_theme_constant_override("margin_top", 10)
	m.add_theme_constant_override("margin_bottom", 10)
	p.add_child(m)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	m.add_child(row)
	row.add_child(UiIcon.new(icon_kind, 20, tint))
	var who := VBoxContainer.new()
	who.add_theme_constant_override("separation", -3)
	row.add_child(who)
	who.add_child(Ui.label(title, 14, Ui.TEXT))
	who.add_child(Ui.label(subtitle, 9, DIM))
	var fill := Control.new()
	fill.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	fill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(fill)
	row.add_child(Ui.pill("Simulated", DIM))
	return p

static func card(line: Color = LINE) -> PanelContainer:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", Ui.box(CARD, 10, line))
	return p

static func inner(panel: PanelContainer, pad: int = 14) -> VBoxContainer:
	var m := MarginContainer.new()
	m.add_theme_constant_override("margin_left", pad)
	m.add_theme_constant_override("margin_right", pad)
	m.add_theme_constant_override("margin_top", 12)
	m.add_theme_constant_override("margin_bottom", 12)
	panel.add_child(m)
	var v := VBoxContainer.new()
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.add_theme_constant_override("separation", 8)
	m.add_child(v)
	return v

static func mono_label(text: String, size: int = 11, color: Color = Ui.TEXT) -> Label:
	var l := Ui.label(text, size, color)
	l.add_theme_font_override("font", Ui.mono())
	return l

static func severity_color(text: String) -> Color:
	match text:
		"Critical":
			return Ui.DANGER
		"High":
			return Color("#ffa94d")
		"Medium":
			return Color("#f7ce63")
		"Low":
			return Ui.ACCENT
	return DIM

static func level_color(text: String) -> Color:
	match text:
		"Critical", "Error":
			return Ui.DANGER
		"Warning":
			return Color("#ffa94d")
		"Information", "Info":
			return Ui.ACCENT
	return DIM

static func action_button(text: String, tint: Color) -> Button:
	var b := Button.new()
	b.text = text
	b.focus_mode = Control.FOCUS_NONE
	b.custom_minimum_size = Vector2(0, 30)
	b.add_theme_font_size_override("font_size", 11)
	b.add_theme_color_override("font_color", tint)
	b.add_theme_color_override("font_hover_color", Ui.TEXT)
	b.add_theme_stylebox_override("normal", Ui.box(Color(tint.r, tint.g, tint.b, 0.16), 6, Color(tint.r, tint.g, tint.b, 0.36)))
	b.add_theme_stylebox_override("hover", Ui.box(Color(tint.r, tint.g, tint.b, 0.28), 6))
	b.add_theme_stylebox_override("pressed", Ui.box(Color(tint.r, tint.g, tint.b, 0.4), 6))
	b.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	return b

static func table_label(text: String, width: int, size: int, color: Color) -> Label:
	var l := Ui.label(text, size, color)
	l.custom_minimum_size = Vector2(width, 0)
	l.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	if width == 0:
		l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return l

static func row_button(height: int = 28) -> Button:
	var b := Button.new()
	b.flat = true
	b.focus_mode = Control.FOCUS_NONE
	b.custom_minimum_size = Vector2(0, height)
	b.add_theme_stylebox_override("normal", Ui.box(Color(0, 0, 0, 0), 5))
	b.add_theme_stylebox_override("hover", Ui.box(Color(1, 1, 1, 0.06), 5))
	b.add_theme_stylebox_override("pressed", Ui.box(Color(1, 1, 1, 0.11), 5))
	b.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	return b

static func selected_row_button(height: int = 28) -> Button:
	var b := row_button(height)
	b.add_theme_stylebox_override("normal", Ui.box(Color(Ui.ACCENT.r, Ui.ACCENT.g, Ui.ACCENT.b, 0.14), 5))
	return b

static func row_content(button: Button) -> HBoxContainer:
	var row := HBoxContainer.new()
	button.add_child(row)
	row.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	row.offset_left = 6
	row.offset_right = -6
	row.add_theme_constant_override("separation", 8)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return row
