class_name AttackMap
extends Control

# The map is the network, not a drawing of one: a segment becomes a column, a
# host sits in its own segment, and a line exists only where the route table
# says it does. Undiscovered hosts stay unknown until a scan reaches them, and
# a spark rides a line only when a real packet travelled it.

signal host_picked(ip: String)

const UP := Color(1.0, 0.42, 0.42, 0.18)
const UP_CORE := Color(1.0, 0.66, 0.6, 0.55)
const DIM_LINE := Color(0.62, 0.66, 0.75, 0.16)
const JUMP_LINE := Color(1.0, 0.72, 0.35, 0.45)
const DOWN_LINE := Color(0.72, 0.58, 0.98, 0.45)
const BLOCKED_LINE := Color(1.0, 0.34, 0.34, 0.45)

var _nodes: Array = []
var _links: Array = []
var _link_kinds: Array = []
var _topology: Dictionary = {}
var _phase := 0.0
var _since_refresh := 0.0
var _selected := ""

func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	# The glow around nodes and arcs must never spill past the map's edges.
	clip_contents = true
	focus_mode = Control.FOCUS_CLICK
	custom_minimum_size = Vector2(0, 190)
	tooltip_text = "Click a host to see what it is and what you can do with it."

func _ready() -> void:
	set_process(true)
	OSState.evidence_changed.connect(_reload)
	OSState.event_log_changed.connect(_reload)
	_reload()

func _reload() -> void:
	_topology = OSState.topology()
	_layout()
	queue_redraw()

func _process(delta: float) -> void:
	# Containment and traffic change under the map, so it re-reads the state
	# instead of showing the moment it was built.
	_since_refresh += delta
	if _since_refresh >= 2.5:
		_since_refresh = 0.0
		_reload()
	if OSState.reduce_motion:
		return
	_phase = fmod(_phase + delta * 0.22, 1.0)
	queue_redraw()

func _threat_ips() -> Dictionary:
	var out: Dictionary = {}
	for raw in OSState.alerts:
		var alert: Dictionary = raw
		if String(alert.get("status", "")) == "Closed":
			continue
		var severity := String(alert.get("severity", ""))
		if severity != "Critical" and severity != "High":
			continue
		out[String(alert.get("source", ""))] = true
		out[String(alert.get("destination", ""))] = true
	return out

func _layout() -> void:
	_nodes = []
	_links = []
	_link_kinds = []
	var segments: Array = _topology.get("segments", [])
	var count := maxi(segments.size(), 1)
	var threats := _threat_ips()
	for i in range(segments.size()):
		var seg: Dictionary = segments[i]
		var cidr := String(seg.get("cidr", ""))
		var center := (float(i) + 0.5) / float(count)
		var anchor := String(seg.get("router_ip", ""))
		var anchor_label := String(seg.get("router", ""))
		if anchor == "":
			anchor = String(seg.get("gateway", ""))
			anchor_label = anchor
		var head := _nodes.size()
		_nodes.append({
			"ip": anchor,
			"label": anchor_label,
			"p": Vector2(center, 0.22),
			"hot": false,
			"kind": "router",
			"state": "jump" if String(seg.get("reach", "")) != "" else "up",
			"title": String(seg.get("name", cidr)),
			"sub": cidr,
		})
		var rows: Array = seg.get("hosts", [])
		var span := maxf(float(rows.size() - 1), 1.0)
		for j in range(rows.size()):
			var host: Dictionary = rows[j]
			var ip := String(host.get("ip", ""))
			var discovered := bool(host.get("discovered", false))
			var y := 0.40 + (float(j) / span) * 0.52
			var drift := 0.0
			if rows.size() > 3 and j % 2 == 1:
				drift = 0.035
			var node_state := "up"
			if bool(host.get("isolated", false)):
				node_state = "isolated"
			elif bool(host.get("blocked", false)):
				node_state = "blocked"
			elif not discovered:
				node_state = "unknown"
			var hot := discovered and (threats.has(ip) or node_state != "up")
			_nodes.append({
				"ip": ip,
				"label": String(host.get("hostname", ip)) if discovered else "?",
				"p": Vector2(clampf(center + drift, 0.06, 0.94), clampf(y, 0.36, 0.94)),
				"hot": hot,
				"kind": "host",
				"state": node_state,
				"title": String(host.get("role", "")) if discovered else "Undiscovered host",
				"sub": cidr,
			})
			_links.append([head, _nodes.size() - 1])
			_link_kinds.append(node_state)
	# Router to router, and jump links, come straight from the topology.
	for raw in (_topology.get("links", []) as Array):
		var link: Dictionary = raw
		if String(link.get("kind", "")) == "host":
			continue
		var from_index := _index_of_ip(String(link.get("from", "")))
		var to_index := _index_of_ip(String(link.get("to", "")))
		if from_index < 0 or to_index < 0:
			continue
		_links.append([from_index, to_index])
		_link_kinds.append(String(link.get("state", "up")))

func _index_of_ip(ip: String) -> int:
	if ip == "":
		return -1
	for i in range(_nodes.size()):
		var node: Dictionary = _nodes[i]
		if String(node["ip"]) == ip:
			return i
	return -1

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

func _traffic() -> Dictionary:
	var out: Dictionary = {}
	for raw in OSState.packet_capture.slice(maxi(OSState.packet_capture.size() - 60, 0)):
		var packet: Dictionary = raw
		var key := String(packet.get("src", "")) + ">" + String(packet.get("dst", ""))
		out[key] = int(out.get(key, 0)) + 1
	return out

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
	var font := ThemeDB.fallback_font
	# Segment headings sit above their column so a range is readable at a glance.
	for raw in (_topology.get("segments", []) as Array):
		var seg: Dictionary = raw
		var cidr := String(seg.get("cidr", ""))
		var column := _column_center(cidr)
		var text := String(seg.get("name", cidr)) + " · " + cidr
		if font != null:
			draw_string(font, Vector2(clampf(column * size.x - 60.0, 4.0, maxf(size.x - 130.0, 4.0)), 12.0), text, HORIZONTAL_ALIGNMENT_LEFT, 124.0, 9, Color(0.65, 0.7, 0.8, 0.75))
	var traffic := _traffic()
	for i in range(_links.size()):
		var link: Array = _links[i]
		var a: Dictionary = _nodes[link[0]]
		var b: Dictionary = _nodes[link[1]]
		var from: Vector2 = a["p"] * size
		var to: Vector2 = b["p"] * size
		var pts := _arc(from, to)
		var kind := String(_link_kinds[i]) if i < _link_kinds.size() else "up"
		match kind:
			"unknown":
				draw_polyline(pts, DIM_LINE, 1.0, true)
			"isolated":
				draw_polyline(pts, DOWN_LINE, 1.4, true)
			"blocked":
				draw_polyline(pts, BLOCKED_LINE, 1.4, true)
			"jump":
				draw_polyline(pts, JUMP_LINE, 1.2, true)
			_:
				# Three passes fake a glow: wide halo, mid body, bright core.
				draw_polyline(pts, UP, 4.2, true)
				draw_polyline(pts, Color(1.0, 0.42, 0.42, 0.18), 2.0, true)
				draw_polyline(pts, UP_CORE, 1.0, true)
		if kind == "up" and not OSState.reduce_motion:
			var forward := String(a["ip"]) + ">" + String(b["ip"])
			var backward := String(b["ip"]) + ">" + String(a["ip"])
			var rides := traffic.has(forward) or traffic.has(backward)
			if rides:
				# A packet rides the line only when the capture recorded it.
				var at := fposmod(_phase + float(link[0]) * 0.13, 1.0)
				var spark: Vector2 = pts[clampi(int(at * 18.0), 0, 18)]
				draw_circle(spark, 3.4, Color(1.0, 0.5, 0.45, 0.18))
				draw_circle(spark, 1.7, Color(1.0, 0.8, 0.74, 0.92))
	for node in _nodes:
		var pos: Vector2 = node["p"] * size
		var kind := String(node["kind"])
		var state := String(node["state"])
		var col := Color("#8b9dff")
		var radius := 2.6 if kind == "router" else 1.8
		var halo := 7.0 if kind == "router" else 4.0
		match state:
			"unknown":
				col = Color(0.55, 0.6, 0.7, 0.5)
			"isolated":
				col = Color("#b197fc")
			"blocked":
				col = Color("#ff6b6b")
			"jump":
				col = Color("#ffa94d")
			_:
				col = Color("#ff6b6b") if bool(node["hot"]) else Color("#8b9dff")
		if state == "unknown":
			# A hollow ring reads as "not seen yet"; a filled dot would lie.
			draw_arc(pos, 3.4, 0.0, TAU, 16, col, 1.0, true)
		else:
			draw_circle(pos, halo, Color(col.r, col.g, col.b, 0.14))
			draw_circle(pos, radius, col)
		if String(node["ip"]) == _selected:
			draw_arc(pos, 9.0, 0.0, TAU, 24, Color(1.0, 0.85, 0.55, 0.9), 1.4, true)

func _column_center(cidr: String) -> float:
	var segments: Array = _topology.get("segments", [])
	var count := maxi(segments.size(), 1)
	for i in range(segments.size()):
		if String((segments[i] as Dictionary).get("cidr", "")) == cidr:
			return (float(i) + 0.5) / float(count)
	return 0.5

func _gui_input(event: InputEvent) -> void:
	if not (event is InputEventMouseButton):
		return
	var click := event as InputEventMouseButton
	if not click.pressed or click.button_index != MOUSE_BUTTON_LEFT:
		return
	var picked := ""
	var best := 18.0
	for node in _nodes:
		var pos: Vector2 = node["p"] * size
		var distance := pos.distance_to(click.position)
		if distance < best and String(node["ip"]) != "":
			best = distance
			picked = String(node["ip"])
	if picked == "":
		return
	_selected = picked
	queue_redraw()
	host_picked.emit(picked)
	accept_event()
