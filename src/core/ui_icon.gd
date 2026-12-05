class_name UiIcon
extends Control

var kind := "folder"
var tint := Color("#ffc65c")
var hole := Color("#131c2e")

func _init(icon_kind: String = "folder", pixel: int = 20, icon_tint: Color = Color("#ffc65c")) -> void:
	kind = icon_kind
	tint = icon_tint
	custom_minimum_size = Vector2(pixel, pixel)
	mouse_filter = Control.MOUSE_FILTER_IGNORE

func _draw() -> void:
	var s := minf(size.x, size.y)
	if s <= 0.0:
		return
	var o := (size - Vector2(s, s)) * 0.5
	var lw := maxf(1.5, s * 0.09)
	var c := o + Vector2(s, s) * 0.5
	match kind:
		"folder":
			draw_rect(Rect2(o.x + s * 0.02, o.y + s * 0.22, s * 0.44, s * 0.14), tint)
			draw_rect(Rect2(o.x + s * 0.02, o.y + s * 0.33, s * 0.96, s * 0.5), tint)
			draw_rect(Rect2(o.x + s * 0.02, o.y + s * 0.33, s * 0.96, s * 0.09), Color(1, 1, 1, 0.22))
		"shield":
			draw_colored_polygon(PackedVector2Array([
				o + Vector2(s * 0.5, s * 0.03),
				o + Vector2(s * 0.95, s * 0.19),
				o + Vector2(s * 0.9, s * 0.62),
				o + Vector2(s * 0.5, s * 0.97),
				o + Vector2(s * 0.1, s * 0.62),
				o + Vector2(s * 0.05, s * 0.19),
			]), tint)
		"gear":
			for i in range(8):
				var a := TAU * float(i) / 8.0
				draw_circle(c + Vector2(cos(a), sin(a)) * s * 0.3, s * 0.13, tint)
			draw_circle(c, s * 0.33, tint)
			draw_circle(c, s * 0.13, hole)
		"monitor":
			draw_rect(Rect2(o.x + s * 0.06, o.y + s * 0.12, s * 0.88, s * 0.56), tint)
			draw_rect(Rect2(o.x + s * 0.12, o.y + s * 0.18, s * 0.76, s * 0.44), hole)
			draw_rect(Rect2(o.x + s * 0.43, o.y + s * 0.68, s * 0.14, s * 0.12), tint)
			draw_rect(Rect2(o.x + s * 0.26, o.y + s * 0.79, s * 0.48, s * 0.1), tint)
		"bin":
			draw_rect(Rect2(o.x + s * 0.2, o.y + s * 0.16, s * 0.6, s * 0.1), tint)
			draw_rect(Rect2(o.x + s * 0.38, o.y + s * 0.06, s * 0.24, s * 0.08), tint)
			draw_rect(Rect2(o.x + s * 0.26, o.y + s * 0.3, s * 0.48, s * 0.6), Color(tint.r, tint.g, tint.b, 0.7))
			draw_line(Vector2(o.x + s * 0.4, o.y + s * 0.42), Vector2(o.x + s * 0.4, o.y + s * 0.78), hole, lw)
			draw_line(Vector2(o.x + s * 0.6, o.y + s * 0.42), Vector2(o.x + s * 0.6, o.y + s * 0.78), hole, lw)
		"terminal":
			draw_rect(Rect2(o.x + s * 0.03, o.y + s * 0.1, s * 0.94, s * 0.8), Color(tint.r, tint.g, tint.b, 0.18))
			draw_line(Vector2(o.x + s * 0.18, o.y + s * 0.36), Vector2(o.x + s * 0.36, o.y + s * 0.5), tint, lw)
			draw_line(Vector2(o.x + s * 0.18, o.y + s * 0.64), Vector2(o.x + s * 0.36, o.y + s * 0.5), tint, lw)
			draw_line(Vector2(o.x + s * 0.46, o.y + s * 0.64), Vector2(o.x + s * 0.72, o.y + s * 0.64), tint, lw)
		"file":
			draw_rect(Rect2(o.x + s * 0.16, o.y + s * 0.03, s * 0.68, s * 0.94), Color(tint.r, tint.g, tint.b, 0.26), false, lw * 0.9)
			draw_colored_polygon(PackedVector2Array([
				o + Vector2(s * 0.6, s * 0.03),
				o + Vector2(s * 0.84, s * 0.27),
				o + Vector2(s * 0.6, s * 0.27),
			]), tint)
		"notes":
			draw_rect(Rect2(o.x + s * 0.16, o.y + s * 0.03, s * 0.68, s * 0.94), Color(tint.r, tint.g, tint.b, 0.26))
			draw_colored_polygon(PackedVector2Array([
				o + Vector2(s * 0.6, s * 0.03),
				o + Vector2(s * 0.84, s * 0.27),
				o + Vector2(s * 0.6, s * 0.27),
			]), Color(tint.r, tint.g, tint.b, 0.55))
			for i in range(3):
				var y := o.y + s * (0.45 + 0.15 * float(i))
				draw_line(Vector2(o.x + s * 0.28, y), Vector2(o.x + s * 0.72, y), tint, lw)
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
			draw_line(Vector2(o.x + s * 0.58, o.y + s * 0.18), Vector2(o.x + s * 0.42, o.y + s * 0.82), tint, lw * 1.2)
		"archive":
			draw_rect(Rect2(o.x + s * 0.08, o.y + s * 0.3, s * 0.84, s * 0.6), Color(tint.r, tint.g, tint.b, 0.28))
			draw_rect(Rect2(o.x + s * 0.04, o.y + s * 0.16, s * 0.92, s * 0.15), tint)
			draw_rect(Rect2(o.x + s * 0.36, o.y + s * 0.54, s * 0.28, s * 0.1), tint)
		"portal":
			draw_colored_polygon(PackedVector2Array([
				o + Vector2(s * 0.5, s * 0.06),
				o + Vector2(s * 0.94, s * 0.28),
				o + Vector2(s * 0.06, s * 0.28),
			]), tint)
			for i in range(3):
				draw_rect(Rect2(o.x + s * (0.16 + 0.28 * float(i)), o.y + s * 0.37, s * 0.14, s * 0.44), Color(tint.r, tint.g, tint.b, 0.85))
			draw_rect(Rect2(o.x + s * 0.06, o.y + s * 0.84, s * 0.88, s * 0.1), tint)
		"image":
			draw_rect(Rect2(o.x + s * 0.06, o.y + s * 0.14, s * 0.88, s * 0.72), Color(tint.r, tint.g, tint.b, 0.2))
			draw_circle(o + Vector2(s * 0.32, s * 0.36), s * 0.09, tint)
			draw_colored_polygon(PackedVector2Array([
				o + Vector2(s * 0.14, s * 0.82),
				o + Vector2(s * 0.46, s * 0.5),
				o + Vector2(s * 0.7, s * 0.82),
			]), tint)
		"calc":
			draw_rect(Rect2(o.x + s * 0.1, o.y + s * 0.1, s * 0.8, s * 0.8), Color(tint.r, tint.g, tint.b, 0.2))
			for i in range(3):
				for j in range(3):
					draw_rect(Rect2(o.x + s * (0.02 + 0.34 * float(j)), o.y + s * (0.26 + 0.24 * float(i)), s * 0.12, s * 0.1), tint)
		"mail":
			draw_rect(Rect2(o.x + s * 0.06, o.y + s * 0.24, s * 0.88, s * 0.54), Color(tint.r, tint.g, tint.b, 0.2))
			draw_polyline(PackedVector2Array([
				o + Vector2(s * 0.1, s * 0.28),
				o + Vector2(s * 0.5, s * 0.56),
				o + Vector2(s * 0.9, s * 0.28),
			]), tint, lw, true)
		"browser":
			draw_arc(c, s * 0.42, 0.0, TAU, 40, tint, lw * 1.4, true)
			draw_arc(c, s * 0.42, -2.1, -1.05, 24, tint, lw, true)
			draw_arc(c, s * 0.42, 1.05, 2.1, 24, tint, lw, true)
			draw_line(Vector2(c.x, c.y - s * 0.42), Vector2(c.x, c.y + s * 0.42), tint, lw)
		"activity":
			draw_polyline(PackedVector2Array([
				o + Vector2(s * 0.04, s * 0.56),
				o + Vector2(s * 0.26, s * 0.56),
				o + Vector2(s * 0.38, s * 0.26),
				o + Vector2(s * 0.54, s * 0.74),
				o + Vector2(s * 0.66, s * 0.45),
				o + Vector2(s * 0.96, s * 0.45),
			]), tint, lw * 1.2, true)
		"bug":
			draw_circle(c + Vector2(0, s * 0.06), s * 0.22, tint)
			draw_line(Vector2(c.x, c.y - s * 0.16), Vector2(c.x, c.y - s * 0.38), tint, lw * 1.3)
			for i in range(3):
				var y := c.y + s * (-0.12 + 0.16 * float(i))
				draw_line(Vector2(c.x - s * 0.19, y), Vector2(c.x - s * 0.4, y - s * 0.08), tint, lw)
				draw_line(Vector2(c.x + s * 0.19, y), Vector2(c.x + s * 0.4, y - s * 0.08), tint, lw)
		"hash":
			draw_line(Vector2(o.x + s * 0.34, o.y + s * 0.08), Vector2(o.x + s * 0.24, o.y + s * 0.92), tint, lw * 1.3)
			draw_line(Vector2(o.x + s * 0.68, o.y + s * 0.08), Vector2(o.x + s * 0.58, o.y + s * 0.92), tint, lw * 1.3)
			draw_line(Vector2(o.x + s * 0.1, o.y + s * 0.38), Vector2(o.x + s * 0.9, o.y + s * 0.38), tint, lw * 1.3)
			draw_line(Vector2(o.x + s * 0.1, o.y + s * 0.64), Vector2(o.x + s * 0.9, o.y + s * 0.64), tint, lw * 1.3)
		"dot":
			draw_circle(c, s * 0.28, tint)
		"grid":
			for i in range(2):
				for j in range(2):
					draw_rect(Rect2(o.x + s * (0.12 + 0.44 * float(j)), o.y + s * (0.12 + 0.44 * float(i)), s * 0.28, s * 0.28), tint)
		"bell":
			draw_arc(c + Vector2(0, s * 0.02), s * 0.3, PI, TAU, 24, tint, lw * 1.4, true)
			draw_line(Vector2(c.x - s * 0.3, c.y + s * 0.02), Vector2(c.x - s * 0.34, c.y + s * 0.24), tint, lw)
			draw_line(Vector2(c.x + s * 0.3, c.y + s * 0.02), Vector2(c.x + s * 0.34, c.y + s * 0.24), tint, lw)
			draw_line(Vector2(c.x - s * 0.36, c.y + s * 0.24), Vector2(c.x + s * 0.36, c.y + s * 0.24), tint, lw)
			draw_circle(c + Vector2(0, s * 0.34), s * 0.06, tint)
		"user":
			draw_circle(c + Vector2(0, -s * 0.14), s * 0.17, tint)
			draw_arc(c + Vector2(0, s * 0.42), s * 0.32, PI, TAU, 24, tint, lw * 1.6, true)
		"search":
			draw_arc(c + Vector2(-s * 0.08, -s * 0.08), s * 0.28, 0.0, TAU, 28, tint, lw, true)
			draw_line(c + Vector2(s * 0.14, s * 0.14), c + Vector2(s * 0.38, s * 0.38), tint, lw)
		"power":
			draw_arc(c, s * 0.32, -PI * 0.4, PI * 1.4, 28, tint, lw, true)
			draw_line(Vector2(c.x, c.y - s * 0.44), Vector2(c.x, c.y - s * 0.06), tint, lw)
		"clock":
			draw_arc(c, s * 0.42, 0.0, TAU, 32, tint, lw, true)
			draw_line(c, c + Vector2(0, -s * 0.24), tint, lw)
			draw_line(c, c + Vector2(s * 0.16, s * 0.08), tint, lw)
		"wifi":
			for i in range(3):
				draw_arc(c + Vector2(0, s * 0.3), s * (0.16 + 0.13 * float(i)), PI * 1.15, PI * 1.85, 20, tint, lw, true)
			draw_circle(c + Vector2(0, s * 0.28), s * 0.06, tint)
		"volume":
			draw_colored_polygon(PackedVector2Array([
				o + Vector2(s * 0.12, s * 0.4),
				o + Vector2(s * 0.3, s * 0.4),
				o + Vector2(s * 0.48, s * 0.2),
				o + Vector2(s * 0.48, s * 0.8),
				o + Vector2(s * 0.3, s * 0.6),
				o + Vector2(s * 0.12, s * 0.6),
			]), tint)
			draw_arc(c + Vector2(s * 0.06, s * 0.5), s * 0.24, -0.7, 0.7, 18, tint, lw, true)
		"battery":
			draw_rect(Rect2(o.x + s * 0.04, o.y + s * 0.3, s * 0.8, s * 0.4), tint)
			draw_rect(Rect2(o.x + s * 0.86, o.y + s * 0.42, s * 0.08, s * 0.16), tint)
			draw_rect(Rect2(o.x + s * 0.1, o.y + s * 0.36, s * 0.5, s * 0.28), hole)
		"pin":
			draw_line(o + Vector2(s * 0.36, s * 0.62), o + Vector2(s * 0.64, s * 0.34), tint, lw * 1.4)
			draw_line(o + Vector2(s * 0.36, s * 0.62), o + Vector2(s * 0.24, s * 0.76), tint, lw * 1.4)
			draw_circle(o + Vector2(s * 0.72, s * 0.28), s * 0.15, tint)
		"min":
			draw_line(Vector2(c.x - s * 0.28, c.y), Vector2(c.x + s * 0.28, c.y), tint, lw * 1.3)
		"max":
			draw_rect(Rect2(c.x - s * 0.26, c.y - s * 0.26, s * 0.52, s * 0.52), tint, false, lw)
		"close":
			draw_line(Vector2(c.x - s * 0.24, c.y - s * 0.24), Vector2(c.x + s * 0.24, c.y + s * 0.24), tint, lw * 1.3)
			draw_line(Vector2(c.x + s * 0.24, c.y - s * 0.24), Vector2(c.x - s * 0.24, c.y + s * 0.24), tint, lw * 1.3)
		"grip":
			for i in range(3):
				var d := s * (0.22 + 0.18 * float(i))
				draw_line(Vector2(size.x - d, size.y - s * 0.12), Vector2(size.x - s * 0.12, size.y - d), tint, lw)
		"chev_left":
			draw_polyline(PackedVector2Array([c + Vector2(s * 0.14, -s * 0.26), c + Vector2(-s * 0.12, 0), c + Vector2(s * 0.14, s * 0.26)]), tint, lw * 1.2, true)
		"chev_right":
			draw_polyline(PackedVector2Array([c + Vector2(-s * 0.14, -s * 0.26), c + Vector2(s * 0.12, 0), c + Vector2(-s * 0.14, s * 0.26)]), tint, lw * 1.2, true)
		"chev_up":
			draw_polyline(PackedVector2Array([c + Vector2(-s * 0.26, s * 0.12), c, c + Vector2(s * 0.26, s * 0.12)]), tint, lw * 1.2, true)
		"windows":
			for i in range(2):
				for j in range(2):
					draw_rect(Rect2(o.x + s * (0.08 + 0.46 * float(j)), o.y + s * (0.1 + 0.44 * float(i)), s * 0.36, s * 0.36), tint)
		_:
			draw_rect(Rect2(o.x + s * 0.1, o.y + s * 0.1, s * 0.8, s * 0.8), tint)
