class_name AttackMap
extends Control

var _nodes: Array = []
var _links: Array = []

func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var rng := RandomNumberGenerator.new()
	rng.seed = 20261204
	for i in range(26):
		_nodes.append({
			"p": Vector2(rng.randf_range(0.06, 0.94), rng.randf_range(0.12, 0.88)),
			"hot": rng.randf() > 0.62,
		})
	for i in range(12):
		var a := rng.randi_range(0, _nodes.size() - 1)
		var b := rng.randi_range(0, _nodes.size() - 1)
		if a != b:
			_links.append([a, b])

func _draw() -> void:
	var grid := Color(1, 1, 1, 0.04)
	var x := 0.0
	while x < size.x:
		draw_line(Vector2(x, 0), Vector2(x, size.y), grid)
		x += 28.0
	var y := 0.0
	while y < size.y:
		draw_line(Vector2(0, y), Vector2(size.x, y), grid)
		y += 28.0
	for link in _links:
		var a: Dictionary = _nodes[link[0]]
		var b: Dictionary = _nodes[link[1]]
		draw_line(a["p"] * size, b["p"] * size, Color(1.0, 0.42, 0.42, 0.22), 1.0, true)
	for n in _nodes:
		var pos: Vector2 = n["p"] * size
		var hot: bool = n["hot"]
		var col := Color("#ff6b6b") if hot else Color("#8b9dff")
		draw_circle(pos, 7.0 if hot else 4.0, Color(col.r, col.g, col.b, 0.14))
		draw_circle(pos, 2.6 if hot else 1.8, col)
