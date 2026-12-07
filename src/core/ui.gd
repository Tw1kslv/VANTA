class_name Ui
extends RefCounted

# Neutral graphite surfaces. One hue is reserved per role so selection,
# status and per-app branding never read as the same thing.
const TEXT := Color("#eceff5")
const TEXT_DIM := Color("#b6bdcb")
const TEXT_FAINT := Color("#8b93a5")
# Interactive: selection, active tab, focus ring, links.
const ACCENT := Color("#8b9dff")
# Surfaces, bottom to top.
const DEEP := Color("#0a0c11")
const BG := Color("#0d1017")
const PANEL := Color("#151923")
const PANEL_SOFT := Color("#1d222d")
const LINE := Color("#2b3140")
const STROKE := Color("#353b4a")
# Status. Never used as decoration.
const OK := Color("#5cd79a")
const INFO := Color("#6fb2ff")
const WARN := Color("#ffc25c")
const DANGER := Color("#ff6b6b")
const SEVERITY := {
	"Critical": Color("#ff5f5f"),
	"High": Color("#ff9d4d"),
	"Medium": Color("#f0c65c"),
	"Low": Color("#6fb2ff"),
}
const SERIES := [Color("#8b9dff"), Color("#5cd79a"), Color("#ffc25c"), Color("#ff7a7a"), Color("#b78cff"), Color("#4cc9f0")]

# True while the last input came from the keyboard: focus rings are only drawn
# then, so a mouse click never leaves a ring behind.
static var keyboard_nav := true

static var _wallpaper: Texture2D = null
static var _ui_font: Font = null
static var _mono_font: Font = null
static var _bold_font: Font = null

static func font() -> Font:
	if _ui_font == null:
		var f := SystemFont.new()
		f.font_names = PackedStringArray(["Segoe UI Variable Text", "Segoe UI", "Inter", "Noto Sans", "DejaVu Sans"])
		_ui_font = f
	return _ui_font

static func mono() -> Font:
	if _mono_font == null:
		var f := SystemFont.new()
		f.font_names = PackedStringArray(["Cascadia Mono", "Consolas", "JetBrains Mono", "DejaVu Sans Mono"])
		_mono_font = f
	return _mono_font

# Titles and section headers use a heavier weight than body copy.
static func bold_font() -> Font:
	if _bold_font == null:
		var fv := FontVariation.new()
		fv.base_font = font()
		fv.variation_embolden = 0.55
		_bold_font = fv
	return _bold_font

static func box(bg: Color, radius: int = 10, border: Color = Color(0, 0, 0, 0), border_width: int = 1, shadow: int = 0) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.set_corner_radius_all(radius)
	sb.anti_aliasing = true
	if border.a > 0.0:
		sb.border_color = border
		sb.set_border_width_all(border_width)
	if shadow > 0:
		sb.shadow_color = Color(0, 0, 0, 0.5)
		sb.shadow_size = shadow
		sb.shadow_offset = Vector2(0, 10)
	return sb

static func theme() -> Theme:
	var t := Theme.new()
	t.default_font = font()
	t.default_font_size = 15
	t.set_stylebox("panel", "Panel", box(PANEL, 10, STROKE))
	t.set_stylebox("panel", "PanelContainer", box(PANEL, 10, STROKE))
	t.set_color("font_color", "Label", TEXT)
	# Accessibility: high contrast strengthens the shell surfaces and body text
	# where the interface already draws them, without changing the app palettes.
	if OSState.high_contrast:
		t.set_color("font_color", "Label", Color.WHITE)
		t.set_stylebox("panel", "Panel", box(PANEL, 10, Color(1, 1, 1, 0.45), 2))
		t.set_stylebox("panel", "PanelContainer", box(PANEL, 10, Color(1, 1, 1, 0.45), 2))
	t.set_constant("separation", "HBoxContainer", 8)
	t.set_constant("separation", "VBoxContainer", 8)
	_theme_scrollbars(t)
	_theme_tooltips(t)
	return t

# Stock Godot scrollbars are bright grey slabs; these are thin rounded pills
# that stay inside the graphite surfaces they scroll.
static func _theme_scrollbars(t: Theme) -> void:
	for raw in ["VScrollBar", "HScrollBar"]:
		var type := String(raw)
		var vertical: bool = type == "VScrollBar"
		var track := box(Color(1, 1, 1, 0.045), 4)
		var grabber := box(Color(1, 1, 1, 0.2), 4)
		var hot := box(Color(1, 1, 1, 0.32), 4)
		var held := box(Color(ACCENT.r, ACCENT.g, ACCENT.b, 0.6), 4)
		for sb in [track, grabber, hot, held]:
			if vertical:
				sb.content_margin_left = 3
				sb.content_margin_right = 3
				sb.content_margin_top = 1
				sb.content_margin_bottom = 1
			else:
				sb.content_margin_top = 3
				sb.content_margin_bottom = 3
				sb.content_margin_left = 1
				sb.content_margin_right = 1
		t.set_stylebox("scroll", type, track)
		t.set_stylebox("grabber", type, grabber)
		t.set_stylebox("grabber_highlight", type, hot)
		t.set_stylebox("grabber_pressed", type, held)
		t.set_icon("increment", type, null)
		t.set_icon("decrement", type, null)

static func _theme_tooltips(t: Theme) -> void:
	var panel := box(Color(0.086, 0.094, 0.118, 0.98), 7, Color(1, 1, 1, 0.13))
	panel.content_margin_left = 9
	panel.content_margin_right = 9
	panel.content_margin_top = 5
	panel.content_margin_bottom = 5
	panel.shadow_color = Color(0, 0, 0, 0.5)
	panel.shadow_size = 12
	panel.shadow_offset = Vector2(0, 4)
	t.set_stylebox("panel", "TooltipPanel", panel)
	t.set_color("font_color", "TooltipLabel", TEXT)
	t.set_font("font", "TooltipLabel", font())
	t.set_font_size("font_size", "TooltipLabel", 11)

# Keyboard focus ring: transparent centre, accent outline. Swapped in only when
# the focus arrives from the keyboard.
static func ring(radius: int = 8) -> StyleBoxFlat:
	return box(Color(0, 0, 0, 0), radius, Color(ACCENT.r, ACCENT.g, ACCENT.b, 0.85), 2)

static func focus_ring(b: Button, radius: int = 8) -> void:
	if b == null:
		return
	b.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	b.focus_entered.connect(_on_focus_entered.bind(b, radius))
	b.focus_exited.connect(_on_focus_exited.bind(b))

static func _on_focus_entered(b: Button, radius: int) -> void:
	if keyboard_nav and is_instance_valid(b):
		b.add_theme_stylebox_override("focus", ring(radius))

static func _on_focus_exited(b: Button) -> void:
	if is_instance_valid(b):
		b.add_theme_stylebox_override("focus", StyleBoxEmpty.new())

# Shell motion: a short fade, plus a small scale from the anchor edge so panels
# grow out of the taskbar the way Windows' own flyouts do.
static func fade(c: Control, on: bool, from_scale: float = 0.97, origin: float = -1.0) -> void:
	if c == null or not is_instance_valid(c):
		return
	if c.has_meta("fade"):
		var old = c.get_meta("fade")
		if old is Tween and old.is_valid():
			old.kill()
	# Reduce motion: the same surfaces appear and disappear, instantly.
	if OSState.reduce_motion:
		c.visible = on
		c.modulate.a = 1.0
		c.scale = Vector2.ONE
		return
	if not on and not c.visible:
		return
	var tween := c.create_tween()
	c.set_meta("fade", tween)
	tween.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	if on:
		c.visible = true
		c.modulate.a = 0.0
		c.scale = Vector2(from_scale, from_scale)
		if origin >= 0.0:
			c.pivot_offset = Vector2(c.size.x * 0.5, c.size.y * origin)
		tween.tween_property(c, "modulate:a", 1.0, 0.12)
		tween.parallel().tween_property(c, "scale", Vector2.ONE, 0.16)
	else:
		tween.tween_property(c, "modulate:a", 0.0, 0.08)
		tween.parallel().tween_property(c, "scale", Vector2(from_scale, from_scale), 0.08)
		tween.tween_callback(_finish_fade.bind(c, on))

static func _finish_fade(c: Control, on: bool) -> void:
	if not is_instance_valid(c) or on:
		return
	c.visible = false
	c.scale = Vector2.ONE
	c.modulate.a = 1.0

static func label(text: String, size: int = 15, color: Color = TEXT) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	return l

static func strong(text: String, size: int = 15, color: Color = TEXT) -> Label:
	var l := label(text, size, color)
	l.add_theme_font_override("font", bold_font())
	return l

# Deep, soft elevation for floating shell surfaces (start menu, panels, menus).
static func floating(bg: Color, radius: int = 14, border: Color = Color(1, 1, 1, 0.1), shadow: int = 44) -> StyleBoxFlat:
	var sb := box(bg, radius, border, 1, 0)
	sb.shadow_color = Color(0, 0, 0, 0.68)
	sb.shadow_size = shadow
	sb.shadow_offset = Vector2(0, 18)
	return sb

static func dim(text: String, size: int = 12) -> Label:
	return label(text, size, TEXT_DIM)

static func icon(kind: String, px: int = 20, tint: Color = TEXT) -> UiIcon:
	return UiIcon.new(kind, px, tint)

static func gap(height: float) -> Control:
	var c := Control.new()
	c.custom_minimum_size = Vector2(0, height)
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return c

static func flat_button(text: String, size: int = 13) -> Button:
	var b := Button.new()
	b.text = text
	b.flat = false
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	b.focus_mode = Control.FOCUS_ALL
	b.add_theme_font_size_override("font_size", size)
	b.add_theme_color_override("font_color", TEXT_DIM)
	b.add_theme_color_override("font_hover_color", TEXT)
	b.add_theme_stylebox_override("normal", StyleBoxEmpty.new())
	b.add_theme_stylebox_override("hover", box(Color(1, 1, 1, 0.08), 8))
	b.add_theme_stylebox_override("pressed", box(Color(1, 1, 1, 0.14), 8))
	b.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	return b

static func pill(text: String, color: Color) -> Control:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", box(Color(color.r, color.g, color.b, 0.16), 6))
	p.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	var m := MarginContainer.new()
	m.add_theme_constant_override("margin_left", 8)
	m.add_theme_constant_override("margin_right", 8)
	m.add_theme_constant_override("margin_top", 2)
	m.add_theme_constant_override("margin_bottom", 2)
	m.add_child(label(text, 10, color))
	p.add_child(m)
	return p

static func wallpaper() -> Texture2D:
	if _wallpaper != null:
		return _wallpaper
	var w := 320
	var h := 180
	var img := Image.create_empty(w, h, false, Image.FORMAT_RGB8)
	for y in range(h):
		var v := float(y) / float(h - 1)
		var row := Color("#090b10").lerp(Color("#171d29"), smoothstep(0.0, 1.0, v))
		for x in range(w):
			img.set_pixel(x, y, row)
	# Richer, higher-contrast bloom field so translucent surfaces read as glass.
	var blooms := [
		[Vector2(0.64, 0.44), 0.46, Color("#2b2352")],
		[Vector2(0.28, 0.76), 0.44, Color("#0f333a")],
		[Vector2(0.48, 0.24), 0.34, Color("#3a2a1a")],
		[Vector2(0.86, 0.80), 0.30, Color("#1b2233")],
		[Vector2(0.14, 0.20), 0.34, Color("#1b2a4e")],
		[Vector2(0.74, 0.90), 0.30, Color("#40213c")],
	]
	for b in blooms:
		var center: Vector2 = b[0]
		var radius: float = b[1]
		var col: Color = b[2]
		for y in range(h):
			for x in range(w):
				var uv := Vector2(float(x) / float(w), float(y) / float(h))
				var d := uv.distance_to(center) / radius
				if d < 1.0:
					var a := pow(1.0 - d, 1.7) * 0.62
					img.set_pixel(x, y, img.get_pixel(x, y).lerp(col, a))
	# Vignette keeps the centre brighter and the taskbar edges calmer.
	for y in range(h):
		for x in range(w):
			var edge := maxf(absf(float(x) / float(w) - 0.5), absf(float(y) / float(h) - 0.5))
			var darken := smoothstep(0.34, 0.78, edge) * 0.38
			if darken > 0.0:
				img.set_pixel(x, y, img.get_pixel(x, y).darkened(darken))
	img.resize(1920, 1080, Image.INTERPOLATE_CUBIC)
	_wallpaper = ImageTexture.create_from_image(img)
	return _wallpaper
