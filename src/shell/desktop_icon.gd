class_name DesktopIcon
extends Control

signal activated
signal moved(cell: Vector2i)
signal context_menu(at: Vector2)

const CELL := Vector2(104, 108)

var label_text := ""
var icon_kind := "folder"
var icon_tint := Color("#ffc65c")
var icon_px := 34
var cell := Vector2i(0, 0)

var _hovered := false
var _selected := false
var _dragging := false
var _press_at := Vector2.ZERO

func setup(text: String, kind: String, tint: Color, pixel: int = 34) -> void:
	label_text = text
	icon_kind = kind
	icon_tint = tint
	icon_px = pixel
	custom_minimum_size = CELL
	size = CELL
	# A long file name used to wrap mid-word ("assessment_checkli / st.txt").
	# The caption is shortened at a word boundary and the full name is here.
	tooltip_text = text
	add_to_group("desktop_icons")
	mouse_filter = Control.MOUSE_FILTER_STOP
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	_rebuild()
	mouse_entered.connect(_on_hover.bind(true))
	mouse_exited.connect(_on_hover.bind(false))

# The icon is rebuilt when the desktop switches between small, medium and large,
# so the glyph and the label size follow the setting.
func set_icon_size(pixel: int) -> void:
	if pixel == icon_px:
		return
	icon_px = pixel
	_rebuild()

func _rebuild() -> void:
	for c in get_children():
		remove_child(c)
		c.queue_free()
	var v := VBoxContainer.new()
	add_child(v)
	v.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	v.offset_left = 4
	v.offset_right = -4
	v.offset_top = 6
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	v.add_theme_constant_override("separation", 4)
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var ic := UiIcon.new(icon_kind, icon_px, icon_tint)
	ic.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	v.add_child(ic)
	var label_size := 12 if icon_px >= 40 else (11 if icon_px >= 30 else 10)
	var l := Ui.label(_caption_text(), label_size, Ui.TEXT)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	# Autowrap plus an overrun mode collapses a Label to a 1 px-high strip (Godot
	# gives up on the wrap height when it also has to trim), which made every
	# desktop shortcut draw its glyph with no caption at all.
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_child(l)

# Two short lines at most. A file name has no spaces, so an ellipsis alone still
# let the font wrap inside a word ("assessment_chec / klist…"): break at an
# underscore or hyphen instead, and only fall back to an ellipsis when the name
# has no separator to break at.
func _caption_text() -> String:
	if label_text.length() <= 22:
		return label_text
	var cut := label_text.substr(0, 21)
	var space := cut.rfind(" ")
	if space > 8:
		return cut.substr(0, space).rstrip(" ._-") + "…"
	for mark in ["_", "-"]:
		var at := cut.rfind(mark)
		if at > 6 and at < label_text.length() - 1:
			var tail := label_text.substr(at + 1)
			if tail.length() > 16:
				tail = tail.substr(0, 15).rstrip(" ._-") + "…"
			return label_text.substr(0, at + 1) + "\n" + tail
	return cut.rstrip(" ._-") + "…"

func place(at_cell: Vector2i) -> void:
	cell = at_cell
	position = Vector2(at_cell) * CELL

func _on_hover(on: bool) -> void:
	_hovered = on
	queue_redraw()

func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_RIGHT and mb.pressed:
			get_tree().call_group("desktop_icons", "clear_selection")
			_selected = true
			queue_redraw()
			context_menu.emit(get_global_mouse_position())
			get_viewport().set_input_as_handled()
			return
		if mb.button_index == MOUSE_BUTTON_LEFT:
			if mb.pressed:
				# Godot reports the double click on the press, never on the release.
				# Checking it in the release branch below was why no desktop icon
				# could open anything.
				if mb.double_click:
					activated.emit()
					_dragging = false
					clear_selection()
					get_viewport().set_input_as_handled()
					return
				get_tree().call_group("desktop_icons", "clear_selection")
				_selected = true
				queue_redraw()
				_press_at = get_global_mouse_position()
				_dragging = false
				return
			# A release ends a drag: snap onto the grid and let the desktop save it.
			if _dragging:
				release_drag()
			return
	if event is InputEventMouseMotion and (event as InputEventMouseMotion).button_mask & MOUSE_BUTTON_MASK_LEFT != 0:
		if not _selected:
			return
		var motion := event as InputEventMouseMotion
		if not _dragging and get_global_mouse_position().distance_to(_press_at) > 5.0:
			_dragging = true
		if _dragging:
			position += motion.relative
			# Snap the free position onto the desktop grid as the pointer moves.
			var target := Vector2i(roundi(position.x / CELL.x), roundi(position.y / CELL.y))
			cell = Vector2i(maxi(target.x, 0), maxi(target.y, 0))
			get_viewport().set_input_as_handled()

func _notification(what: int) -> void:
	if what == NOTIFICATION_MOUSE_EXIT and _dragging:
		return

func release_drag() -> void:
	if not _dragging:
		return
	_dragging = false
	# Snap to the nearest free grid cell instead of leaving the icon between
	# columns, then report the cell so the desktop can persist it.
	var bounds := Vector2(100000.0, 100000.0)
	if get_parent() is Control:
		bounds = (get_parent() as Control).size - size
	cell = Vector2i(
		clampi(cell.x, 0, maxi(0, int(bounds.x / CELL.x))),
		clampi(cell.y, 0, maxi(0, int(bounds.y / CELL.y)))
	)
	place(cell)
	moved.emit(cell)

func clear_selection() -> void:
	if _selected:
		_selected = false
		queue_redraw()

# The desktop's selection box sets this from the outside; it is the same state
# a single click sets, so both gestures look identical.
func set_selected(on: bool) -> void:
	if _selected == on:
		return
	_selected = on
	queue_redraw()

func is_selected() -> bool:
	return _selected

func _draw() -> void:
	if not (_hovered or _selected):
		return
	var rect := Rect2(Vector2.ZERO, size)
	if _selected:
		# Selection gets the interactive accent, not a plain white wash.
		var picked := Ui.box(Color(Ui.ACCENT.r, Ui.ACCENT.g, Ui.ACCENT.b, 0.18), 6, Color(Ui.ACCENT.r, Ui.ACCENT.g, Ui.ACCENT.b, 0.5), 1)
		picked.draw(get_canvas_item(), rect)
	else:
		Ui.box(Color(1, 1, 1, 0.1), 6).draw(get_canvas_item(), rect)
