class_name Sparkline
extends Control

var values := PackedFloat32Array()
var tint := Color("#5ec8ff")

func _init(data: Array = [], color: Color = Color("#5ec8ff")) -> void:
	tint = color
	values = PackedFloat32Array()
	for v in data:
		values.append(float(v))
	mouse_filter = Control.MOUSE_FILTER_IGNORE

func _draw() -> void:
	if values.size() < 2 or size.x <= 4.0 or size.y <= 4.0:
		return
	var lo := values[0]
	var hi := values[0]
	for v in values:
		lo = minf(lo, v)
		hi = maxf(hi, v)
	var span := maxf(0.0001, hi - lo)
	var pad := 2.0
	var pts := PackedVector2Array()
	for i in range(values.size()):
		var x := pad + (size.x - pad * 2.0) * float(i) / float(values.size() - 1)
		var y := size.y - pad - (size.y - pad * 2.0) * (values[i] - lo) / span
		pts.append(Vector2(x, y))
	var fill := pts.duplicate()
	fill.append(Vector2(size.x - pad, size.y))
	fill.append(Vector2(pad, size.y))
	draw_colored_polygon(fill, Color(tint.r, tint.g, tint.b, 0.14))
	draw_polyline(pts, tint, 1.8, true)
