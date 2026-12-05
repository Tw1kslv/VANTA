class_name Sparkline
extends Control

var values := PackedFloat32Array()
var tint := Color("#8b9dff")

func _init(data: Array = [], color: Color = Color("#8b9dff")) -> void:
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
	# The area under the trend fades out towards the baseline so the line pops.
	var fill := PackedVector2Array()
	var colors := PackedColorArray()
	for p in pts:
		fill.append(p)
		colors.append(Color(tint.r, tint.g, tint.b, 0.36))
	for i in range(pts.size() - 1, -1, -1):
		fill.append(Vector2(pts[i].x, size.y))
		colors.append(Color(tint.r, tint.g, tint.b, 0.0))
	draw_polygon(fill, colors)
	draw_polyline(pts, Color(tint.r, tint.g, tint.b, 0.18), 4.2, true)
	draw_polyline(pts, tint, 1.8, true)
