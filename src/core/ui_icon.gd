class_name UiIcon
extends Control

# Every glyph is drawn in a unit square with filled, rounded shapes (drawn
# through StyleBoxFlat so the corners are anti-aliased). Thin line art read as
# broken at 15 px, so bodies are solid and details are cut out of them.
var kind := "folder"
var tint := Color("#ffc65c")
var hole := Color("#131c2e")

var _unit := 0.0

func _init(icon_kind: String = "folder", pixel: int = 20, icon_tint: Color = Color("#ffc65c")) -> void:
	kind = icon_kind
	tint = icon_tint
	custom_minimum_size = Vector2(pixel, pixel)
	mouse_filter = Control.MOUSE_FILTER_IGNORE

func _draw() -> void:
	var s := minf(size.x, size.y)
	if s <= 0.0:
		return
	_unit = s
	var o := (size - Vector2(s, s)) * 0.5
	var c := o + Vector2(s, s) * 0.5
	# Strokes land on whole pixels so 16 px glyphs stay legible instead of
	# smearing across two device pixels.
	var lw := maxf(1.0, roundf(s * 0.1))
	match kind:
		"folder":
			_fill(o, 0.04, 0.18, 0.44, 0.17, tint, 0.05)
			_fill(o, 0.02, 0.3, 0.96, 0.54, tint, 0.09)
			_fill(o, 0.09, 0.35, 0.82, 0.05, Color(1, 1, 1, 0.28), 0.025)
		"shield":
			draw_colored_polygon(PackedVector2Array([
				o + Vector2(s * 0.5, s * 0.04),
				o + Vector2(s * 0.94, s * 0.19),
				o + Vector2(s * 0.89, s * 0.6),
				o + Vector2(s * 0.5, s * 0.96),
				o + Vector2(s * 0.11, s * 0.6),
				o + Vector2(s * 0.06, s * 0.19),
			]), tint)
			_line(o, Vector2(0.34, 0.47), Vector2(0.45, 0.59), hole, 0.11)
			_line(o, Vector2(0.45, 0.59), Vector2(0.68, 0.36), hole, 0.11)
		"gear":
			var teeth := 8
			var pts := PackedVector2Array()
			var step := TAU / float(teeth * 4)
			for i in range(teeth * 4):
				var ang := step * float(i)
				var r := s * (0.47 if (i % 4) < 2 else 0.36)
				pts.append(c + Vector2(cos(ang), sin(ang)) * r)
			draw_colored_polygon(pts, tint)
			draw_circle(c, s * 0.16, hole)
		"monitor":
			_fill(o, 0.05, 0.1, 0.9, 0.58, tint, 0.08)
			_fill(o, 0.12, 0.17, 0.76, 0.44, hole, 0.05)
			_fill(o, 0.43, 0.67, 0.14, 0.14, tint, 0.03)
			_fill(o, 0.26, 0.8, 0.48, 0.1, tint, 0.04)
		"bin":
			_fill(o, 0.37, 0.04, 0.26, 0.09, tint, 0.04)
			_fill(o, 0.2, 0.14, 0.6, 0.1, tint, 0.04)
			_fill(o, 0.26, 0.28, 0.48, 0.66, Color(tint, 0.92), 0.08)
			_line(o, Vector2(0.42, 0.38), Vector2(0.42, 0.82), hole, 0.08)
			_line(o, Vector2(0.58, 0.38), Vector2(0.58, 0.82), hole, 0.08)
		"terminal":
			_fill(o, 0.03, 0.09, 0.94, 0.82, Color(tint, 0.2), 0.14)
			_line(o, Vector2(0.2, 0.37), Vector2(0.35, 0.5), tint, 0.11)
			_line(o, Vector2(0.2, 0.63), Vector2(0.35, 0.5), tint, 0.11)
			_line(o, Vector2(0.46, 0.63), Vector2(0.72, 0.63), tint, 0.11)
		"file":
			_page(o, tint)
		"notes":
			_page(o, tint)
			_line(o, Vector2(0.3, 0.44), Vector2(0.7, 0.44), tint, 0.08)
			_line(o, Vector2(0.3, 0.58), Vector2(0.7, 0.58), tint, 0.08)
			_line(o, Vector2(0.3, 0.72), Vector2(0.55, 0.72), tint, 0.08)
		"report":
			_page(o, tint)
			_fill(o, 0.3, 0.56, 0.11, 0.24, tint, 0.03)
			_fill(o, 0.45, 0.42, 0.11, 0.38, tint, 0.03)
			_fill(o, 0.6, 0.5, 0.11, 0.3, tint, 0.03)
		"calendar":
			_fill(o, 0.1, 0.14, 0.8, 0.74, Color(tint, 0.2), 0.12)
			_frame(o, 0.1, 0.14, 0.8, 0.74, tint, 0.12)
			_fill(o, 0.1, 0.14, 0.8, 0.2, tint, 0.12)
			# Six day dots become mud below 24 px; the calendar's header still
			# reads at 16 px without them.
			if s >= 24.0:
				for i in range(3):
					for j in range(2):
						_fill(o, 0.22 + 0.22 * float(i), 0.46 + 0.2 * float(j), 0.1, 0.1, tint, 0.03)
		"code":
			draw_polyline(PackedVector2Array([
				o + Vector2(s * 0.34, s * 0.2),
				o + Vector2(s * 0.1, s * 0.5),
				o + Vector2(s * 0.34, s * 0.8),
			]), tint, lw * 1.2, true)
			draw_polyline(PackedVector2Array([
				o + Vector2(s * 0.66, s * 0.2),
				o + Vector2(s * 0.9, s * 0.5),
				o + Vector2(s * 0.66, s * 0.8),
			]), tint, lw * 1.2, true)
			_line(o, Vector2(0.58, 0.18), Vector2(0.42, 0.82), tint, 0.1)
		"archive":
			_fill(o, 0.08, 0.3, 0.84, 0.6, Color(tint, 0.3), 0.08)
			_fill(o, 0.04, 0.15, 0.92, 0.16, tint, 0.05)
			_fill(o, 0.36, 0.53, 0.28, 0.11, tint, 0.04)
		"portal":
			_fill(o, 0.04, 0.06, 0.92, 0.12, tint, 0.05)
			for i in range(3):
				_fill(o, 0.1 + 0.28 * float(i), 0.18, 0.16, 0.58, Color(tint, 0.9), 0.03)
			_fill(o, 0.04, 0.82, 0.92, 0.12, tint, 0.05)
		"image":
			_fill(o, 0.04, 0.12, 0.92, 0.76, Color(tint, 0.24), 0.1)
			_frame(o, 0.04, 0.12, 0.92, 0.76, tint, 0.1)
			draw_circle(o + Vector2(s * 0.3, s * 0.34), s * 0.09, tint)
			draw_colored_polygon(PackedVector2Array([
				o + Vector2(s * 0.16, s * 0.82),
				o + Vector2(s * 0.44, s * 0.52),
				o + Vector2(s * 0.64, s * 0.74),
				o + Vector2(s * 0.74, s * 0.62),
				o + Vector2(s * 0.88, s * 0.82),
			]), tint)
		"mail":
			_fill(o, 0.05, 0.22, 0.9, 0.58, Color(tint, 0.26), 0.11)
			_frame(o, 0.05, 0.22, 0.9, 0.58, Color(tint, 0.85), 0.11)
			draw_polyline(PackedVector2Array([
				o + Vector2(s * 0.1, s * 0.27),
				o + Vector2(s * 0.5, s * 0.55),
				o + Vector2(s * 0.9, s * 0.27),
			]), tint, lw, true)
		"browser":
			draw_arc(c, s * 0.43, 0.0, TAU, 44, tint, lw * 1.15, true)
			_line(o, Vector2(0.07, 0.5), Vector2(0.93, 0.5), tint, 0.09)
			draw_polyline(_ellipse(c, 0.17, 0.43, -PI * 0.5, PI * 0.5, 18), tint, lw, true)
			draw_polyline(_ellipse(c, 0.17, 0.43, PI * 0.5, PI * 1.5, 18), tint, lw, true)
		"activity":
			draw_polyline(PackedVector2Array([
				o + Vector2(s * 0.04, s * 0.56),
				o + Vector2(s * 0.26, s * 0.56),
				o + Vector2(s * 0.38, s * 0.24),
				o + Vector2(s * 0.54, s * 0.76),
				o + Vector2(s * 0.66, s * 0.44),
				o + Vector2(s * 0.96, s * 0.44),
			]), tint, lw * 1.2, true)
		"bug":
			_fill(o, 0.31, 0.3, 0.38, 0.46, tint, 0.19)
			draw_circle(o + Vector2(s * 0.5, s * 0.22), s * 0.13, tint)
			_line(o, Vector2(0.42, 0.13), Vector2(0.31, 0.02), tint, 0.09)
			_line(o, Vector2(0.58, 0.13), Vector2(0.69, 0.02), tint, 0.09)
			# Three pairs of legs collide at 16 px, so small sizes keep one pair.
			var legs := 3 if s >= 22.0 else 1
			for i in range(legs):
				var y := 0.4 + 0.16 * float(i)
				_line(o, Vector2(0.31, y), Vector2(0.13, y - 0.03), tint, 0.09)
				_line(o, Vector2(0.69, y), Vector2(0.87, y - 0.03), tint, 0.09)
		"hash":
			_line(o, Vector2(0.34, 0.08), Vector2(0.26, 0.92), tint, 0.11)
			_line(o, Vector2(0.68, 0.08), Vector2(0.6, 0.92), tint, 0.11)
			_line(o, Vector2(0.08, 0.36), Vector2(0.92, 0.36), tint, 0.11)
			_line(o, Vector2(0.08, 0.64), Vector2(0.92, 0.64), tint, 0.11)
		"dot":
			draw_circle(c, s * 0.3, tint)
		"grid":
			for i in range(2):
				for j in range(2):
					_fill(o, 0.1 + 0.46 * float(j), 0.1 + 0.46 * float(i), 0.34, 0.34, tint, 0.06)
		"bell":
			draw_arc(c + Vector2(0, s * 0.04), s * 0.32, PI, TAU, 30, tint, lw * 1.4, true)
			_line(o, Vector2(0.18, 0.54), Vector2(0.18, 0.74), tint, 0.11)
			_line(o, Vector2(0.82, 0.54), Vector2(0.82, 0.74), tint, 0.11)
			_fill(o, 0.16, 0.72, 0.68, 0.1, tint, 0.04)
			draw_circle(o + Vector2(s * 0.5, s * 0.9), s * 0.07, tint)
		"user":
			draw_circle(c + Vector2(0, -s * 0.16), s * 0.18, tint)
			draw_arc(c + Vector2(0, s * 0.5), s * 0.37, PI, TAU, 30, tint, lw * 2.6, true)
		"search":
			draw_arc(c + Vector2(-s * 0.07, -s * 0.07), s * 0.28, 0.0, TAU, 30, tint, lw * 1.2, true)
			_line(o, Vector2(0.63, 0.63), Vector2(0.91, 0.91), tint, 0.13)
		"power":
			draw_arc(c, s * 0.34, -PI * 0.55, PI * 1.55, 30, tint, lw * 1.2, true)
			_line(o, Vector2(0.5, 0.06), Vector2(0.5, 0.44), tint, 0.12)
		"clock":
			draw_arc(c, s * 0.43, 0.0, TAU, 40, tint, lw * 1.1, true)
			_line(o, Vector2(0.5, 0.5), Vector2(0.5, 0.24), tint, 0.09)
			_line(o, Vector2(0.5, 0.5), Vector2(0.68, 0.6), tint, 0.09)
			draw_circle(c, s * 0.05, tint)
		"wifi":
			draw_arc(c + Vector2(0, s * 0.4), s * 0.86, PI * 1.24, PI * 1.76, 26, tint, lw * 1.15, true)
			draw_arc(c + Vector2(0, s * 0.4), s * 0.56, PI * 1.24, PI * 1.76, 26, tint, lw * 1.15, true)
			draw_arc(c + Vector2(0, s * 0.4), s * 0.27, PI * 1.24, PI * 1.76, 26, tint, lw * 1.15, true)
			draw_circle(o + Vector2(s * 0.5, s * 0.86), s * 0.09, tint)
		"volume":
			draw_colored_polygon(PackedVector2Array([
				o + Vector2(s * 0.32, s * 0.38),
				o + Vector2(s * 0.54, s * 0.16),
				o + Vector2(s * 0.54, s * 0.84),
				o + Vector2(s * 0.32, s * 0.62),
			]), tint)
			_fill(o, 0.1, 0.4, 0.22, 0.2, tint, 0.03)
			draw_arc(o + Vector2(s * 0.56, s * 0.5), s * 0.2, -0.75, 0.75, 18, tint, lw, true)
			draw_arc(o + Vector2(s * 0.56, s * 0.5), s * 0.36, -0.75, 0.75, 18, tint, lw, true)
		"battery":
			_frame(o, 0.04, 0.28, 0.77, 0.44, tint, 0.1)
			_fill(o, 0.84, 0.4, 0.11, 0.2, tint, 0.03)
			_fill(o, 0.13, 0.36, 0.42, 0.28, tint, 0.05)
		"wifi_off":
			# Same arcs, cut through with the classic diagonal so a lost link is
			# obvious at 15 px without relying on colour alone.
			draw_arc(c + Vector2(0, s * 0.4), s * 0.86, PI * 1.24, PI * 1.76, 26, Color(tint, 0.35), lw * 1.15, true)
			draw_arc(c + Vector2(0, s * 0.4), s * 0.56, PI * 1.24, PI * 1.76, 26, Color(tint, 0.35), lw * 1.15, true)
			draw_arc(c + Vector2(0, s * 0.4), s * 0.27, PI * 1.24, PI * 1.76, 26, Color(tint, 0.35), lw * 1.15, true)
			draw_circle(o + Vector2(s * 0.5, s * 0.86), s * 0.09, Color(tint, 0.35))
			_line(o, Vector2(0.12, 0.12), Vector2(0.88, 0.88), tint, 0.12)
		"volume_off":
			draw_colored_polygon(PackedVector2Array([
				o + Vector2(s * 0.28, s * 0.38),
				o + Vector2(s * 0.5, s * 0.16),
				o + Vector2(s * 0.5, s * 0.84),
				o + Vector2(s * 0.28, s * 0.62),
			]), tint)
			_fill(o, 0.06, 0.4, 0.2, 0.2, tint, 0.03)
			_line(o, Vector2(0.66, 0.36), Vector2(0.9, 0.64), tint, 0.11)
			_line(o, Vector2(0.9, 0.36), Vector2(0.66, 0.64), tint, 0.11)
		"pin":
			_line(o, Vector2(0.36, 0.62), Vector2(0.64, 0.34), tint, 0.14)
			_line(o, Vector2(0.36, 0.62), Vector2(0.24, 0.76), tint, 0.14)
			draw_circle(o + Vector2(s * 0.72, s * 0.28), s * 0.15, tint)
		"min":
			_line(o, Vector2(0.22, 0.5), Vector2(0.78, 0.5), tint, 0.13)
		"max":
			_frame(o, 0.24, 0.24, 0.52, 0.52, tint, 0.04, 0.11)
		"close":
			_line(o, Vector2(0.26, 0.26), Vector2(0.74, 0.74), tint, 0.13)
			_line(o, Vector2(0.74, 0.26), Vector2(0.26, 0.74), tint, 0.13)
		"grip":
			var right := (size.x - o.x) / s
			var bottom := (size.y - o.y) / s
			for i in range(3):
				var d := 0.22 + 0.18 * float(i)
				_line(o, Vector2(right - d, bottom - 0.12), Vector2(right - 0.12, bottom - d), tint, 0.09)
		"chev_left":
			draw_polyline(PackedVector2Array([c + Vector2(s * 0.14, -s * 0.26), c + Vector2(-s * 0.12, 0), c + Vector2(s * 0.14, s * 0.26)]), tint, lw * 1.2, true)
		"chev_right":
			draw_polyline(PackedVector2Array([c + Vector2(-s * 0.14, -s * 0.26), c + Vector2(s * 0.12, 0), c + Vector2(-s * 0.14, s * 0.26)]), tint, lw * 1.2, true)
		"chev_up":
			draw_polyline(PackedVector2Array([c + Vector2(-s * 0.26, s * 0.12), c, c + Vector2(s * 0.26, s * 0.12)]), tint, lw * 1.2, true)
		"chev_down":
			draw_polyline(PackedVector2Array([c + Vector2(-s * 0.26, -s * 0.12), c, c + Vector2(s * 0.26, -s * 0.12)]), tint, lw * 1.2, true)
		"more":
			for i in range(3):
				draw_circle(o + Vector2(s * (0.24 + 0.26 * float(i)), s * 0.5), s * 0.09, tint)
		"check":
			draw_polyline(PackedVector2Array([
				o + Vector2(s * 0.18, s * 0.52),
				o + Vector2(s * 0.42, s * 0.76),
				o + Vector2(s * 0.84, s * 0.26),
			]), tint, lw * 1.3, true)
		"windows":
			for i in range(2):
				for j in range(2):
					_fill(o, 0.06 + 0.48 * float(j), 0.08 + 0.46 * float(i), 0.4, 0.4, tint, 0.05)
		"chat":
			_fill(o, 0.04, 0.1, 0.62, 0.42, tint, 0.14)
			draw_colored_polygon(PackedVector2Array([
				o + Vector2(s * 0.14, s * 0.44),
				o + Vector2(s * 0.28, s * 0.44),
				o + Vector2(s * 0.14, s * 0.6),
			]), tint)
			_fill(o, 0.4, 0.44, 0.56, 0.4, Color(tint, 0.9), 0.14)
			_frame(o, 0.4, 0.44, 0.56, 0.4, hole, 0.14, 0.05)
		_:
			_fill(o, 0.1, 0.1, 0.8, 0.8, tint, 0.12)

func _page(o: Vector2, color: Color) -> void:
	_fill(o, 0.16, 0.03, 0.68, 0.94, Color(color, 0.22), 0.11)
	_frame(o, 0.16, 0.03, 0.68, 0.94, Color(color, 0.8), 0.11)

func _fill(o: Vector2, x: float, y: float, w: float, h: float, color: Color, radius: float = 0.0) -> void:
	var u := _unit
	var sb := StyleBoxFlat.new()
	sb.bg_color = color
	sb.set_corner_radius_all(maxi(1, int(round(radius * u))))
	sb.anti_aliasing = true
	sb.corner_detail = 6
	# Snap to the pixel grid and keep at least one pixel: a 0.8 px rule at 16 px
	# would otherwise disappear or blur into its neighbour.
	var at := (o + Vector2(x, y) * u).round()
	var extent := Vector2(maxf(1.0, roundf(w * u)), maxf(1.0, roundf(h * u)))
	sb.draw(get_canvas_item(), Rect2(at, extent))

func _frame(o: Vector2, x: float, y: float, w: float, h: float, color: Color, radius: float, width: float = 0.085) -> void:
	var u := _unit
	var sb := StyleBoxFlat.new()
	sb.draw_center = false
	sb.bg_color = Color(0, 0, 0, 0)
	sb.border_color = color
	sb.set_border_width_all(maxi(1, int(round(width * u))))
	sb.set_corner_radius_all(maxi(2, int(round(radius * u))))
	sb.anti_aliasing = true
	sb.corner_detail = 6
	sb.draw(get_canvas_item(), Rect2(o + Vector2(x, y) * u, Vector2(w, h) * u))

func _line(o: Vector2, a: Vector2, b: Vector2, color: Color, width: float) -> void:
	var u := _unit
	draw_line((o + a * u).round(), (o + b * u).round(), color, maxf(1.0, roundf(width * u)), true)

func _ellipse(c: Vector2, rx: float, ry: float, from: float, to: float, steps: int) -> PackedVector2Array:
	var u := _unit
	var pts := PackedVector2Array()
	for i in range(steps + 1):
		var a := lerpf(from, to, float(i) / float(steps))
		pts.append(c + Vector2(cos(a) * rx, sin(a) * ry) * u)
	return pts
