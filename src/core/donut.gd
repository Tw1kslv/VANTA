class_name DonutChart
extends Control

var segments: Array = []
var center_value := ""
var center_caption := ""
var _font: Font = null

func _init(segs: Array = [], value: String = "", caption: String = "") -> void:
	segments = segs
	center_value = value
	center_caption = caption
	_font = Ui.font()
	mouse_filter = Control.MOUSE_FILTER_IGNORE

func _draw() -> void:
	var total := 0.0
	for s in segments:
		total += float(s["value"])
	if total <= 0.0:
		return
	var c := size * 0.5
	var r := minf(size.x, size.y) * 0.4
	var width := maxf(8.0, r * 0.36)
	var angle := -PI * 0.5
	for s in segments:
		var sweep := TAU * float(s["value"]) / total
		draw_arc(c, r, angle + 0.03, angle + sweep - 0.03, 48, s["color"], width, true)
		angle += sweep
	if center_value != "":
		draw_string(_font, Vector2(0, c.y + 8), center_value, HORIZONTAL_ALIGNMENT_CENTER, size.x, 22, Ui.TEXT)
	if center_caption != "":
		draw_string(_font, Vector2(0, c.y + 26), center_caption, HORIZONTAL_ALIGNMENT_CENTER, size.x, 10, Ui.TEXT_DIM)
