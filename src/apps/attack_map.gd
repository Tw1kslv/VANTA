class_name AttackMap
extends Control

# A live threat-feed map: node dots on a faint grid, curved glowing arcs between
# them, and a packet travelling along every arc.
var _nodes: Array = []
var _links: Array = []
var _phase := 0.0

func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	# The glow around nodes and arcs must never spill past the map's edges.
	clip_contents = true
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

func _ready() -> void:
	set_process(true)

func _process(delta: float) -> void:
	_phase = fmod(_phase + delta * 0.22, 1.0)
	queue_redraw()

func _arc(a: Vector2, b: Vector2) -> PackedVector2Array:
	var mid := (a + b) * 0.5
	var dir := b - a
	var normal := Vector2(-dir.y, dir.x).normalized() * (dir.length() * 0.22)
	var ctrl := mid + normal
	# Keep the control point inside the panel: a curve bulging past the card
	# edge is what made the map look broken along its borders.
	var inset := Vector2(10, 10)
	ctrl = ctrl.clamp(inset, (size - inset).max(inset))
	var pts := PackedVector2Array()
	for i in range(19):
		var t := float(i) / 18.0
		var one := 1.0 - t
		# Quadratic Bezier: curved arcs read as network traffic, not wiring.
		pts.append(one * one * a + 2.0 * one * t * ctrl + t * t * b)
	return pts

func _draw() -> void:
	var grid := Color(1, 1, 1, 0.035)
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
		var from: Vector2 = a["p"] * size
		var to: Vector2 = b["p"] * size
		var pts := _arc(from, to)
		# Three passes fake a glow: wide halo, mid body, bright core.
		draw_polyline(pts, Color(1.0, 0.38, 0.38, 0.06), 4.2, true)
		draw_polyline(pts, Color(1.0, 0.42, 0.42, 0.18), 2.0, true)
		draw_polyline(pts, Color(1.0, 0.66, 0.6, 0.55), 1.0, true)
		# A packet rides each arc so the feed reads as live.
		var at := fposmod(_phase + float(link[0]) * 0.13, 1.0)
		var spark: Vector2 = pts[clampi(int(at * 18.0), 0, 18)]
		draw_circle(spark, 3.4, Color(1.0, 0.5, 0.45, 0.18))
		draw_circle(spark, 1.7, Color(1.0, 0.8, 0.74, 0.92))
	for n in _nodes:
		var pos: Vector2 = n["p"] * size
		var hot: bool = n["hot"]
		var col := Color("#ff6b6b") if hot else Color("#8b9dff")
		draw_circle(pos, 7.0 if hot else 4.0, Color(col.r, col.g, col.b, 0.14))
		draw_circle(pos, 2.6 if hot else 1.8, col)
