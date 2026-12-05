class_name SnapFlyout
extends Control

# The Windows 11 snap layout picker: hovering the maximize button offers the
# half and quarter layouts. It is drawn as part of the shell so the window's own
# clipped frame never cuts it off.

class Tile extends Control:
	var zone := ""
	var hovered := false

	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_STOP
		mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		mouse_entered.connect(_on_hover.bind(true))
		mouse_exited.connect(_on_hover.bind(false))

	func _on_hover(on: bool) -> void:
		hovered = on
		queue_redraw()

	func _draw() -> void:
		var frame := Ui.box(Color(1, 1, 1, 0.09 if hovered else 0.05), 5, Color(Ui.ACCENT.r, Ui.ACCENT.g, Ui.ACCENT.b, 0.8) if hovered else Color(1, 1, 1, 0.12))
		frame.draw(get_canvas_item(), Rect2(Vector2.ZERO, size))
		var inner := Rect2(Vector2(4, 4), size - Vector2(8, 8))
		if inner.size.x <= 0.0 or inner.size.y <= 0.0:
			return
		var region := Rect2(inner)
		match zone:
			"left":
				region.size.x *= 0.5
			"right":
				region.position.x += inner.size.x * 0.5
				region.size.x *= 0.5
			"tl":
				region.size *= Vector2(0.5, 0.5)
			"tr":
				region.position.x += inner.size.x * 0.5
				region.size *= Vector2(0.5, 0.5)
			"bl":
				region.position.y += inner.size.y * 0.5
				region.size *= Vector2(0.5, 0.5)
			"br":
				region.position += inner.size * 0.5
				region.size *= Vector2(0.5, 0.5)
		var wash := Color(Ui.ACCENT.r, Ui.ACCENT.g, Ui.ACCENT.b, 0.55 if hovered else 0.3)
		Ui.box(wash, 3).draw(get_canvas_item(), region)

const ZONES := ["left", "right", "tl", "tr", "bl", "br"]

var _panel: PanelContainer = null
var _win = null
var _anchor: Control = null
var _show_timer: Timer = null
var _hide_timer: Timer = null
var _picked := Callable()

func attach(host: Control, anchor: Control, win, on_pick: Callable) -> void:
	if host == null or anchor == null or not is_inside_tree():
		return
	_win = win
	_anchor = anchor
	_picked = on_pick
	if _panel == null:
		_build()

func _build() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	# Above the window band (which tops out at 90) but below dialogs.
	z_index = 480
	var shade := ColorRect.new()
	shade.color = Color(0, 0, 0, 0.001)
	shade.mouse_filter = Control.MOUSE_FILTER_STOP
	shade.gui_input.connect(_on_shade_input)
	add_child(shade)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_panel = PanelContainer.new()
	_panel.add_theme_stylebox_override("panel", Ui.floating(Color(0.078, 0.084, 0.103, 0.985), 10, Color(1, 1, 1, 0.13), 28))
	_panel.mouse_filter = Control.MOUSE_FILTER_STOP
	_panel.mouse_entered.connect(cancel_hide)
	visible = false
	add_child(_panel)
	var margin := MarginContainer.new()
	margin.add_theme_constant_override("margin_left", 8)
	margin.add_theme_constant_override("margin_right", 8)
	margin.add_theme_constant_override("margin_top", 8)
	margin.add_theme_constant_override("margin_bottom", 8)
	margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_panel.add_child(margin)
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 6)
	grid.add_theme_constant_override("v_separation", 6)
	grid.mouse_filter = Control.MOUSE_FILTER_IGNORE
	margin.add_child(grid)
	for zone in ZONES:
		var tile := Tile.new()
		tile.zone = zone
		tile.custom_minimum_size = Vector2(88, 52)
		tile.gui_input.connect(_on_tile_input.bind(zone))
		grid.add_child(tile)
	_show_timer = Timer.new()
	_show_timer.wait_time = 0.38
	_show_timer.one_shot = true
	_show_timer.timeout.connect(_show_now)
	add_child(_show_timer)
	_hide_timer = Timer.new()
	_hide_timer.wait_time = 0.32
	_hide_timer.one_shot = true
	_hide_timer.timeout.connect(_hide_now)
	add_child(_hide_timer)

func arm_show() -> void:
	if _panel == null:
		_build()
	_hide_timer.stop()
	_show_timer.start()

func disarm() -> void:
	if _show_timer == null:
		return
	_show_timer.stop()
	arm_hide()

func arm_hide() -> void:
	if _hide_timer == null or not visible:
		return
	_hide_timer.start()

func cancel_hide() -> void:
	if _hide_timer != null:
		_hide_timer.stop()

func _show_now() -> void:
	if _panel == null or _anchor == null or not is_instance_valid(_anchor) or _win == null or not is_instance_valid(_win):
		return
	if _hide_timer != null:
		_hide_timer.stop()
	visible = true
	_panel.reset_size()
	var need := _panel.get_combined_minimum_size()
	var at := _anchor.get_global_rect().position - get_global_rect().position
	var x := at.x + _anchor.size.x - need.x
	x = clampf(x, 6.0, maxf(size.x - need.x - 6.0, 6.0))
	var y := at.y + _anchor.size.y + 4.0
	y = clampf(y, 6.0, maxf(size.y - need.y - 6.0, 6.0))
	_panel.position = Vector2(x, y)
	_panel.size = need
	Ui.fade(self, true, 0.98, 0.0)

func _hide_now() -> void:
	if _panel == null:
		return
	_show_timer.stop()
	_hide_timer.stop()
	Ui.fade(self, false, 0.98, 0.0)

func close_now() -> void:
	_show_timer.stop()
	_hide_timer.stop()
	visible = false

func _on_tile_input(event: InputEvent, zone: String) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		close_now()
		if _picked.is_valid():
			_picked.call(zone)

func _on_shade_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed:
		close_now()

func _input(event: InputEvent) -> void:
	if not visible:
		return
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_ESCAPE:
		close_now()
		get_viewport().set_input_as_handled()
