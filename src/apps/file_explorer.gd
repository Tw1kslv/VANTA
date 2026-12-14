class_name FileExplorer
extends Control

const SIDE_W := 200.0
# One hover wash for every interactive row, so files, folders, breadcrumbs and
# the sidebar all answer the mouse the same way.
const HOVER := Color(1, 1, 1, 0.12)
const PRESSED := Color(1, 1, 1, 0.2)

var initial_path := "/"

var _path := "/"
var _history: Array = []
var _index := -1

var _grid: GridContainer
var _crumbs: HBoxContainer
var _back: Button
var _fwd: Button
var _up: Button
var _count: Label
var _search: LineEdit

var _empty_bin: Button
var _selected_path := ""
# Multi-select is a list of paths, with the last clicked path kept separately
# so the context menu and Ctrl+C always have one item to act on.
var _selection: Array = []
var _anchor := ""
var _visible: Array = []
var _item_nodes: Dictionary = {}
var _empty: Label
var _error := ""

var _menu: PopupMenu
var _menu_actions: Array = []
# The Network view is a mode, not a path: a share is opened through the
# permission engine before a single filename is read.
var _network := false
var _share := ""
var _share_sub := ""

func _ready() -> void:
	OSState.files_changed.connect(_on_files_changed)
	_build()
	_navigate(initial_path if initial_path != "" else "/", true)

func _on_files_changed(path: String) -> void:
	if path == _path:
		_refresh()

func _build() -> void:
	var root := VBoxContainer.new()
	add_child(root)
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.add_theme_constant_override("separation", 0)
	var bar := PanelContainer.new()
	bar.add_theme_stylebox_override("panel", Ui.box(Color(0.088, 0.094, 0.112), 0, Color(1, 1, 1, 0.05)))
	root.add_child(bar)
	var bm := MarginContainer.new()
	bm.add_theme_constant_override("margin_left", 10)
	bm.add_theme_constant_override("margin_right", 10)
	bm.add_theme_constant_override("margin_top", 8)
	bm.add_theme_constant_override("margin_bottom", 8)
	bar.add_child(bm)
	var brow := HBoxContainer.new()
	brow.add_theme_constant_override("separation", 6)
	bm.add_child(brow)
	_back = _nav("chev_left", "Back")
	_back.pressed.connect(_go.bind(-1))
	brow.add_child(_back)
	_fwd = _nav("chev_right", "Forward")
	_fwd.pressed.connect(_go.bind(1))
	brow.add_child(_fwd)
	_up = _nav("chev_up", "Up")
	_up.pressed.connect(_go_up)
	brow.add_child(_up)
	var new_folder := _nav("folder", "New folder")
	new_folder.pressed.connect(_new_folder)
	brow.add_child(new_folder)
	var new_file := _nav("file", "New text file")
	new_file.pressed.connect(_new_text_file)
	brow.add_child(new_file)
	_empty_bin = _nav("bin", "Empty the Recycle Bin")
	_empty_bin.visible = false
	_empty_bin.pressed.connect(_empty_bin_ask)
	brow.add_child(_empty_bin)
	var addr := PanelContainer.new()
	addr.add_theme_stylebox_override("panel", Ui.box(Color(1, 1, 1, 0.05), 8))
	addr.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	brow.add_child(addr)
	var am := MarginContainer.new()
	am.add_theme_constant_override("margin_left", 10)
	am.add_theme_constant_override("margin_right", 10)
	am.add_theme_constant_override("margin_top", 2)
	am.add_theme_constant_override("margin_bottom", 2)
	addr.add_child(am)
	_crumbs = HBoxContainer.new()
	_crumbs.add_theme_constant_override("separation", 4)
	am.add_child(_crumbs)
	_search = LineEdit.new()
	_search.placeholder_text = Loc.t("explorer.search", "Search")
	_search.custom_minimum_size = Vector2(220, 30)
	_search.add_theme_font_size_override("font_size", 12)
	_search.add_theme_stylebox_override("normal", Ui.box(Color(1, 1, 1, 0.06), 8, Color(1, 1, 1, 0.09)))
	_search.add_theme_stylebox_override("focus", Ui.box(Color(1, 1, 1, 0.08), 8, Ui.ACCENT))
	_search.text_changed.connect(_on_search)
	brow.add_child(_search)
	var body := HBoxContainer.new()
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.add_theme_constant_override("separation", 0)
	root.add_child(body)
	var side := PanelContainer.new()
	side.add_theme_stylebox_override("panel", Ui.box(Color(0.085, 0.092, 0.112), 0))
	side.custom_minimum_size = Vector2(SIDE_W, 0)
	body.add_child(side)
	var sm := MarginContainer.new()
	sm.add_theme_constant_override("margin_left", 12)
	sm.add_theme_constant_override("margin_right", 8)
	sm.add_theme_constant_override("margin_top", 12)
	side.add_child(sm)
	var sv := VBoxContainer.new()
	sv.add_theme_constant_override("separation", 2)
	sm.add_child(sv)
	sv.add_child(Ui.label(Loc.t("explorer.quick_access", "Quick Access"), 11, Ui.TEXT_FAINT))
	sv.add_child(Ui.gap(4))
	sv.add_child(_side_row("Desktop", "monitor", "/Desktop"))
	sv.add_child(_side_row("Documents", "notes", "/Documents"))
	sv.add_child(_side_row("Downloads", "folder", "/Downloads"))
	sv.add_child(_side_row("Pictures", "image", "/Pictures"))
	sv.add_child(_side_row("Music", "volume", "/Music"))
	sv.add_child(_side_row("Videos", "file", "/Videos"))
	sv.add_child(Ui.gap(10))
	sv.add_child(Ui.label(Loc.t("explorer.this_pc", "This PC"), 11, Ui.TEXT_FAINT))
	sv.add_child(Ui.gap(4))
	sv.add_child(_side_row("Local Disk (C:)", "monitor", "/"))
	sv.add_child(Ui.gap(10))
	sv.add_child(Ui.label(Loc.t("explorer.network", "Network"), 11, Ui.TEXT_FAINT))
	sv.add_child(Ui.gap(4))
	sv.add_child(_network_row("All shares", "wifi", ""))
	for raw in OSState.share_rows():
		sv.add_child(_network_row(String((raw as Dictionary)["unc"]), "folder", String((raw as Dictionary)["unc"])))
	var scroll := ScrollContainer.new()
	scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	body.add_child(scroll)
	var cm := MarginContainer.new()
	cm.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	cm.add_theme_constant_override("margin_left", 14)
	cm.add_theme_constant_override("margin_right", 14)
	cm.add_theme_constant_override("margin_top", 12)
	cm.add_theme_constant_override("margin_bottom", 12)
	scroll.add_child(cm)
	_grid = GridContainer.new()
	_grid.columns = 7
	_grid.add_theme_constant_override("h_separation", 2)
	_grid.add_theme_constant_override("v_separation", 2)
	# The grid fills the pane so a click on empty space lands on it, not on the
	# scroll margin: that click is what clears the selection.
	_grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_grid.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_grid.gui_input.connect(_on_grid_input)
	cm.add_child(_grid)
	_empty = Ui.label("", 12, Ui.TEXT_DIM)
	_empty.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_empty.custom_minimum_size = Vector2(0, 40)
	_empty.visible = false
	cm.add_child(_empty)
	var status := PanelContainer.new()
	status.add_theme_stylebox_override("panel", Ui.box(Color(0.085, 0.092, 0.112), 0, Color(1, 1, 1, 0.05)))
	root.add_child(status)
	var stm := MarginContainer.new()
	stm.add_theme_constant_override("margin_left", 12)
	stm.add_theme_constant_override("margin_right", 12)
	stm.add_theme_constant_override("margin_top", 4)
	stm.add_theme_constant_override("margin_bottom", 4)
	status.add_child(stm)
	_count = Ui.label("", 11, Ui.TEXT_DIM)
	stm.add_child(_count)
	_menu = PopupMenu.new()
	_menu.add_theme_font_override("font", Ui.font())
	_menu.add_theme_font_size_override("font_size", 12)
	_menu.add_theme_stylebox_override("panel", Ui.box(Color(0.075, 0.081, 0.099, 0.985), 8, Color(1, 1, 1, 0.1), 1, 24))
	_menu.add_theme_stylebox_override("hover", Ui.box(Color(1, 1, 1, 0.1), 6))
	_menu.id_pressed.connect(_on_menu_pressed)
	add_child(_menu)

func _nav(kind: String, tip: String) -> Button:
	var b := Button.new()
	b.flat = false
	b.focus_mode = Control.FOCUS_NONE
	b.tooltip_text = tip
	b.custom_minimum_size = Vector2(32, 30)
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	b.add_theme_stylebox_override("normal", StyleBoxEmpty.new())
	b.add_theme_stylebox_override("hover", Ui.box(HOVER, 7))
	b.add_theme_stylebox_override("pressed", Ui.box(PRESSED, 7))
	b.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	var ic := UiIcon.new(kind, 14, Ui.TEXT_DIM)
	ic.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	b.add_child(ic)
	return b

func _side_row(text: String, kind: String, path: String) -> Button:
	var b := Button.new()
	b.flat = false
	b.focus_mode = Control.FOCUS_NONE
	b.custom_minimum_size = Vector2(0, 30)
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	b.add_theme_stylebox_override("normal", StyleBoxEmpty.new())
	b.add_theme_stylebox_override("hover", Ui.box(HOVER, 7))
	b.add_theme_stylebox_override("pressed", Ui.box(PRESSED, 7))
	b.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	var row := HBoxContainer.new()
	b.add_child(row)
	row.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	row.offset_left = 8
	row.offset_right = -8
	row.add_theme_constant_override("separation", 8)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(UiIcon.new(kind, 14, Ui.TEXT_DIM))
	var l := Ui.label(text, 12, Ui.TEXT_DIM)
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(l)
	b.pressed.connect(_navigate.bind(path, true))
	b.set_drag_forwarding(Callable(), _can_drop_into.bind(path), _drop_into_path.bind(path))
	return b

func _navigate(path: String, record: bool) -> void:
	_network = false
	_share = ""
	_share_sub = ""
	var node := OSState.resolve(path)
	if node.is_empty() or node["type"] != "folder":
		_error = Loc.t("explorer.open_failed", "That location cannot be opened.") + " " + path
		OSState.notify(_error)
		_refresh()
		return
	_error = ""
	_clear_selection()
	_path = path
	if record:
		_history = _history.slice(0, _index + 1)
		_history.append(path)
		_index = _history.size() - 1
	if _search != null:
		_search.text = ""
	_refresh()

func _go(dir: int) -> void:
	var next_index := _index + dir
	if next_index < 0 or next_index >= _history.size():
		return
	_index = next_index
	_path = String(_history[_index])
	_refresh()

func _go_up() -> void:
	if _share != "":
		if _share_sub == "":
			_open_network()
			return
		var cut := _share_sub.rfind("/")
		_share_sub = "" if cut < 0 else _share_sub.substr(0, cut)
		_refresh()
		return
	if _network:
		_navigate("/", true)
		return
	if _path == "/":
		return
	_navigate(OSState.parent_path(_path), true)

func _on_search(_text: String) -> void:
	_refresh()

# A share entry in the sidebar names the server and the share together, which
# is what a player needs to type into net use as well.
func _network_row(text: String, kind: String, unc: String) -> Button:
	var b := Button.new()
	b.flat = false
	b.focus_mode = Control.FOCUS_NONE
	b.custom_minimum_size = Vector2(0, 30)
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	b.add_theme_stylebox_override("normal", StyleBoxEmpty.new())
	b.add_theme_stylebox_override("hover", Ui.box(HOVER, 7))
	b.add_theme_stylebox_override("pressed", Ui.box(PRESSED, 7))
	b.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	b.tooltip_text = text
	var row := HBoxContainer.new()
	b.add_child(row)
	row.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	row.offset_left = 8
	row.offset_right = -8
	row.add_theme_constant_override("separation", 8)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(UiIcon.new(kind, 14, Ui.TEXT_DIM))
	var l := Ui.label(text, 11, Ui.TEXT_DIM)
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	l.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(l)
	if unc == "":
		b.pressed.connect(_open_network)
	else:
		b.pressed.connect(_open_share.bind(unc))
	return b

func _open_network() -> void:
	_network = true
	_share = ""
	_share_sub = ""
	_refresh()

func _open_share(unc: String) -> void:
	_network = true
	_share = unc
	_share_sub = ""
	_refresh()

func _refresh() -> void:
	if _network or _share != "":
		_refresh_network()
		return
	_back.disabled = _index <= 0
	_fwd.disabled = _index >= _history.size() - 1
	_up.disabled = _path == "/"
	if _empty_bin != null:
		_empty_bin.visible = _path == OSState.BIN_PATH
		var parked := OSState.bin_count()
		_empty_bin.tooltip_text = "Empty the Recycle Bin (%d item%s)" % [parked, "" if parked == 1 else "s"]
		_empty_bin.disabled = parked == 0
	_build_crumbs()
	for c in _grid.get_children():
		_grid.remove_child(c)
		c.queue_free()
	var query := ""
	if _search != null:
		query = _search.text.strip_edges().to_lower()
	_visible = []
	_item_nodes = {}
	var shown := 0
	for item in OSState.children_of(_path):
		if query != "" and not String(item["name"]).to_lower().contains(query):
			continue
		_grid.add_child(_item_button(item))
		_visible.append(String(item["path"]))
		_item_nodes[String(item["path"])] = item
		shown += 1
	_prune_selection()
	_show_empty(query, shown)
	_count.text = _count_text(shown)

func _refresh_network() -> void:
	_back.disabled = true
	_fwd.disabled = true
	_up.disabled = false
	if _empty_bin != null:
		_empty_bin.visible = false
	_build_crumbs()
	for c in _grid.get_children():
		_grid.remove_child(c)
		c.queue_free()
	var query := ""
	if _search != null:
		query = _search.text.strip_edges().to_lower()
	if _share == "":
		_count.text = "Network · " + str(OSState.share_rows().size()) + " shares"
		_visible = []
		_item_nodes = {}
		for raw in OSState.share_rows():
			var share: Dictionary = raw
			if query != "" and not String(share["unc"]).to_lower().contains(query):
				continue
			_grid.add_child(_share_button(share))
		return
	var access := OSState.share_effective(_share)
	if not bool(access.get("allowed", false)):
		# A refused share says why; the folder listing is never shown.
		_count.text = String(access.get("reason", "Access is denied."))
		OSState.last_denial = String(access.get("reason", "Access is denied."))
		return
	var base_path := String(access.get("path", ""))
	var full := base_path if _share_sub == "" else base_path + "/" + _share_sub
	var shown := 0
	for item in OSState.children_of(full):
		if query != "" and not String(item["name"]).to_lower().contains(query):
			continue
		_grid.add_child(_item_button(item))
		shown += 1
	_count.text = "%d item%s · %s permission · %s" % [shown, "" if shown == 1 else "s", String(access.get("share_level", "Read")), String(access.get("filesystem", "Read"))]

func _share_button(share: Dictionary) -> Button:
	var unc := String(share["unc"])
	var b := Button.new()
	b.flat = false
	b.focus_mode = Control.FOCUS_NONE
	b.custom_minimum_size = Vector2(150, 96)
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	b.add_theme_stylebox_override("normal", StyleBoxEmpty.new())
	b.add_theme_stylebox_override("hover", Ui.box(HOVER, 8, Color(1, 1, 1, 0.18)))
	b.add_theme_stylebox_override("pressed", Ui.box(PRESSED, 8))
	b.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	var access: Dictionary = share.get("access", {})
	var allowed := bool(access.get("allowed", false))
	b.tooltip_text = String(share.get("comment", "")) if allowed else String(access.get("reason", "Access is denied."))
	var v := VBoxContainer.new()
	b.add_child(v)
	v.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	v.add_theme_constant_override("separation", 4)
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var ic := UiIcon.new("wifi", 26, Ui.ACCENT if allowed else Ui.TEXT_DIM)
	ic.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	v.add_child(ic)
	var l := Ui.label(String(share.get("name", "")), 11, Ui.TEXT if allowed else Ui.TEXT_DIM)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_child(l)
	var subtitle := String(share.get("host", "")) + " · " + (String(access.get("share_level", "Read")) if allowed else "No access")
	var s := Ui.label(subtitle, 9, Ui.TEXT_FAINT)
	s.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	s.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_child(s)
	b.pressed.connect(_open_share.bind(unc))
	return b

func _build_crumbs() -> void:
	for c in _crumbs.get_children():
		_crumbs.remove_child(c)
		c.queue_free()
	if _network or _share != "":
		var net := Ui.flat_button("Network", 12)
		net.custom_minimum_size = Vector2(0, 26)
		net.focus_mode = Control.FOCUS_NONE
		net.pressed.connect(_open_network)
		_crumbs.add_child(net)
		if _share != "":
			_crumbs.add_child(Ui.label("›", 12, Ui.TEXT_FAINT))
			_crumbs.add_child(Ui.label(_share, 12, Ui.TEXT))
			if _share_sub != "":
				_crumbs.add_child(Ui.label("›" + _share_sub, 12, Ui.TEXT_DIM))
		return
	_crumbs.add_child(_crumb("This PC", "/"))
	var acc := ""
	for part in _path.trim_prefix("/").split("/", false):
		acc += "/" + part
		_crumbs.add_child(Ui.label("›", 12, Ui.TEXT_FAINT))
		_crumbs.add_child(_crumb(part, acc))

func _crumb(text: String, path: String) -> Button:
	var b := Ui.flat_button(text, 12)
	b.custom_minimum_size = Vector2(0, 26)
	b.add_theme_stylebox_override("hover", Ui.box(HOVER, 6))
	b.add_theme_stylebox_override("pressed", Ui.box(PRESSED, 6))
	b.pressed.connect(_navigate.bind(path, true))
	return b

func _item_button(node: Dictionary) -> Button:
	var b := Button.new()
	b.flat = false
	b.focus_mode = Control.FOCUS_NONE
	b.custom_minimum_size = Vector2(104, 94)
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	var chosen := _selection.has(String(node["path"]))
	b.add_theme_stylebox_override("normal", Ui.box(Color(Ui.ACCENT.r, Ui.ACCENT.g, Ui.ACCENT.b, 0.16), 8) if chosen else StyleBoxEmpty.new())
	b.add_theme_stylebox_override("hover", Ui.box(HOVER, 8, Color(1, 1, 1, 0.18)))
	b.add_theme_stylebox_override("pressed", Ui.box(PRESSED, 8))
	b.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	var v := VBoxContainer.new()
	b.add_child(v)
	v.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	v.add_theme_constant_override("separation", 6)
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var is_folder: bool = node["type"] == "folder"
	var icon := _file_icon(String(node["name"]) if not is_folder else "")
	var ic := UiIcon.new(icon[0], 30, icon[1])
	ic.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	v.add_child(ic)
	var l := Ui.label(String(node["name"]), 10, Ui.TEXT)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_child(l)
	if OSState.is_bin_path(String(node["path"])):
		b.tooltip_text = "Originally " + OSState.bin_origin(node) + " · deleted " + OSState.bin_deleted(node)
	b.pressed.connect(_activate.bind(node))
	b.gui_input.connect(_on_item_input.bind(node))
	b.set_drag_forwarding(_drag_item.bind(node), _can_drop_item.bind(node), _drop_item.bind(node))
	return b

func _drag_item(_at: Vector2, node: Dictionary) -> Variant:
	var icon: Array = _file_icon(String(node["name"]) if String(node["type"]) == "file" else "")
	set_drag_preview(DragPayload.preview(String(node["name"]), String(icon[0]), icon[1]))
	return DragPayload.make(String(node["path"]))

func _can_drop_item(_at: Vector2, data: Variant, node: Dictionary) -> bool:
	if String(node["type"]) != "folder":
		return false
	var path := DragPayload.path_from(data)
	return path != "" and path != String(node["path"]) and String(node["path"]) != "/Recycle Bin"

func _drop_item(_at: Vector2, data: Variant, node: Dictionary) -> void:
	_drop_into(DragPayload.path_from(data), String(node["path"]), String(node["name"]))

func _can_drop_into(_at: Vector2, data: Variant, path: String) -> bool:
	return DragPayload.path_from(data) != "" and path != "/Recycle Bin"

func _drop_into_path(_at: Vector2, data: Variant, path: String) -> void:
	var node := OSState.resolve(path)
	_drop_into(DragPayload.path_from(data), path, String(node.get("name", path.get_file())))

func _drop_into(path: String, folder: String, folder_name: String) -> void:
	if path == "":
		return
	if path == folder or folder.begins_with(path + "/"):
		OSState.notify("A folder can't be moved inside itself.")
		return
	if OSState.parent_path(path) == folder:
		return
	var name := path.get_file()
	var target := ("/" if folder == "/" else folder + "/") + name
	if OSState.move_item(path, target):
		OSState.notify("Moved " + name + " into " + folder_name + ".")
		OSState.save_if_changed()
		_refresh()
	else:
		OSState.notify("Couldn't move " + name + " there. That folder already has one.")

# Selection follows the desktop convention: a plain click chooses one item,
# Ctrl adds or removes one, and Shift takes the run between the anchor and the
# item. The anchor is the last plain or Ctrl choice.
func _select_only(path: String) -> void:
	_selection = [path]
	_selected_path = path
	_anchor = path

func _select_toggle(path: String) -> void:
	if _selection.has(path):
		_selection.erase(path)
		if _selected_path == path:
			_selected_path = String(_selection[0]) if not _selection.is_empty() else ""
	else:
		_selection.append(path)
		_selected_path = path
	_anchor = path

func _select_range(path: String) -> void:
	var from := _visible.find(_anchor)
	var to := _visible.find(path)
	if from < 0 or to < 0:
		_select_only(path)
		return
	_selection = []
	var low := mini(from, to)
	var high := maxi(from, to)
	for i in range(low, high + 1):
		_selection.append(String(_visible[i]))
	_selected_path = path

func _clear_selection() -> void:
	_selection = []
	_selected_path = ""
	_anchor = ""

# A left click on the empty part of the list drops the selection, the way
# Explorer does. The item buttons stop their own events, so this only runs for
# the background.
func _on_grid_input(event: InputEvent) -> void:
	if not (event is InputEventMouseButton):
		return
	var mb := event as InputEventMouseButton
	if mb.button_index != MOUSE_BUTTON_LEFT or not mb.pressed:
		return
	if _selection.is_empty() and _error == "":
		return
	_clear_selection()
	call_deferred("_refresh")

func _prune_selection() -> void:
	var kept: Array = []
	for path in _selection:
		if _visible.has(String(path)):
			kept.append(String(path))
	_selection = kept
	if not _selection.has(_selected_path):
		_selected_path = String(_selection[0]) if not _selection.is_empty() else ""
	if not _visible.has(_anchor):
		_anchor = _selected_path

func _count_text(shown: int) -> String:
	if not _selection.is_empty():
		return Loc.t("explorer.selected", "selected") + ": " + str(_selection.size()) + " · " + str(shown) + " " + Loc.t("explorer.items", "items")
	return str(shown) + " " + Loc.t("explorer.items", "items")

func _show_empty(query: String, shown: int) -> void:
	if _empty == null:
		return
	if _error != "":
		_empty.text = _error
		_empty.visible = true
		return
	if shown > 0:
		_empty.visible = false
		return
	_empty.text = Loc.t("explorer.empty_search", "No items match your search.") if query != "" else Loc.t("explorer.empty", "This folder is empty.")
	_empty.visible = true

func _on_item_input(event: InputEvent, node: Dictionary) -> void:
	if not (event is InputEventMouseButton) or not event.pressed:
		return
	var mouse := event as InputEventMouseButton
	var path := String(node["path"])
	if mouse.button_index == MOUSE_BUTTON_RIGHT:
		# A right click on an item that is part of the selection keeps the set,
		# so a menu action can act on all of it.
		if not _selection.has(path):
			_select_only(path)
		call_deferred("_refresh")
		_open_context(node)
	elif mouse.button_index == MOUSE_BUTTON_LEFT:
		if mouse.shift_pressed and _anchor != "":
			_select_range(path)
		elif mouse.ctrl_pressed or mouse.meta_pressed:
			_select_toggle(path)
		else:
			_select_only(path)
		# A deferred repaint does not free the button whose event is still being
		# delivered, which is what broke the Task Board once.
		call_deferred("_refresh")

# Ctrl+C, Ctrl+X and Ctrl+V work on the item last clicked, the same selection
# the context menu acts on.
func _unhandled_key_input(event: InputEvent) -> void:
	if not (event is InputEventKey) or not event.pressed:
		return
	# Typing in the search field belongs to the field, not to the grid.
	var focus := get_viewport().gui_get_focus_owner()
	if focus is LineEdit or focus is TextEdit:
		return
	var key := event as InputEventKey
	if key.ctrl_pressed or key.meta_pressed:
		match key.keycode:
			KEY_C:
				if not _selection.is_empty():
					OSState.notify(OSState.clip_files(_selection.duplicate(), false))
					accept_event()
			KEY_X:
				if not _selection.is_empty():
					OSState.notify(OSState.clip_files(_selection.duplicate(), true))
					accept_event()
			KEY_V:
				if not OSState.file_clipboard.is_empty():
					var message := OSState.paste_files(_path)
					OSState.notify(message)
					OSState.save_if_changed()
					_refresh()
					accept_event()
			KEY_A:
				_selection = _visible.duplicate()
				_selected_path = String(_visible[0]) if not _visible.is_empty() else ""
				_refresh()
				accept_event()
		return
	match key.keycode:
		KEY_DOWN:
			_move_selection(1)
			accept_event()
		KEY_UP:
			_move_selection(-1)
			accept_event()
		KEY_HOME:
			_select_index(0)
			accept_event()
		KEY_END:
			_select_index(_visible.size() - 1)
			accept_event()
		KEY_ENTER, KEY_KP_ENTER:
			_open_selected()
			accept_event()
		KEY_DELETE:
			_delete_selected()
			accept_event()
		KEY_ESCAPE:
			_clear_selection()
			_refresh()
			accept_event()

func _select_index(index: int) -> void:
	if _visible.is_empty():
		return
	var at := clampi(index, 0, _visible.size() - 1)
	_select_only(String(_visible[at]))
	_refresh()

func _move_selection(step: int) -> void:
	if _visible.is_empty():
		return
	var at := _visible.find(_selected_path)
	if at < 0:
		at = 0 if step > 0 else _visible.size() - 1
	else:
		at = clampi(at + step, 0, _visible.size() - 1)
	_select_only(String(_visible[at]))
	_refresh()

func _open_selected() -> void:
	if _selected_path == "":
		return
	var node: Dictionary = _item_nodes.get(_selected_path, {})
	if not node.is_empty():
		_activate(node)

func _delete_selected() -> void:
	if _selected_path == "":
		return
	var node: Dictionary = _item_nodes.get(_selected_path, {})
	if not node.is_empty():
		_delete(node)

func _clip(node: Dictionary, cut: bool) -> void:
	OSState.notify(OSState.clip_files([String(node["path"])], cut))
	_selected_path = String(node["path"])
	_refresh()

func _paste_here(node: Dictionary) -> void:
	var message := OSState.paste_files(String(node["path"]))
	OSState.notify(message)
	if message.begins_with("Moved") or message.begins_with("Copied"):
		OSState.save_if_changed()
	_refresh()

func _new_text_file() -> void:
	var dialog := TextPromptDialog.ask(self, "New text file", "Name the file. It opens in the editor once it exists.", "notes.txt", "Create")
	if dialog != null:
		dialog.answered.connect(_new_text_confirmed)

func _new_text_confirmed(text: String) -> void:
	var result := OSState.create_text_file(_path, text, "")
	if OSState.resolve(result).is_empty():
		OSState.notify(result)
		return
	OSState.notify("Created " + result.get_file() + ".")
	OSState.save_if_changed()
	_refresh()
	var layer = get_tree().get_first_node_in_group("window_layer")
	if layer != null:
		layer.open("viewer", {"path": result, "edit": true})

func _open_context(node: Dictionary) -> void:
	if _menu == null:
		return
	_menu.clear()
	_menu_actions = []
	_menu.add_item("Open", _menu_action(_activate.bind(node)))
	if node["type"] == "file":
		var ext := String(node["name"]).get_extension().to_lower()
		var current := OSState.file_default(ext)
		var choices := _open_with_apps(String(node["name"]), current)
		if choices.size() > 1:
			# Opening a file this once is a separate gesture from reassigning the
			# extension, so the two live in their own lists.
			_menu.add_item("Open with", -2)
			_menu.set_item_disabled(_menu.item_count - 1, true)
			for app in choices:
				_menu.add_item("   " + String(app["name"]), _menu_action(_open_with.bind(node, String(app["id"]))))
			_menu.add_item("Always open with", -2)
			_menu.set_item_disabled(_menu.item_count - 1, true)
			for app in choices:
				var label := String(app["name"])
				if String(app["id"]) == current:
					label += "  (current)"
				_menu.add_item("   " + label, _menu_action(_always_open_with.bind(node, String(app["id"]))))
	_menu.add_separator()
	if OSState.is_bin_path(String(node["path"])):
		# Items in the bin keep their original location, so the only actions
		# that matter are putting them back or throwing them away for good.
		_menu.add_item("Restore", _menu_action(_restore.bind(node)))
		_menu.add_item("Delete permanently", _menu_action(_delete_permanent.bind(node)))
		_menu.add_separator()
		_menu.add_item("Properties", _menu_action(_show_properties.bind(node)))
		_popup_menu()
		return
	_menu.add_item("Copy path", _menu_action(_copy_path.bind(node)))
	_menu.add_item("Copy contents" if node["type"] == "file" else "Copy name", _menu_action(_copy_contents.bind(node)))
	_menu.add_separator()
	_menu.add_item("Copy", _menu_action(_clip.bind(node, false)))
	_menu.add_item("Cut", _menu_action(_clip.bind(node, true)))
	if node["type"] == "folder" and not OSState.file_clipboard.is_empty():
		_menu.add_item("Paste into this folder", _menu_action(_paste_here.bind(node)))
	_menu.add_separator()
	_menu.add_item("Add to archive", _menu_action(_add_to_archive.bind(node)))
	_menu.add_separator()
	_menu.add_item("Rename", _menu_action(_rename.bind(node)))
	_menu.add_item("Delete", _menu_action(_delete.bind(node)))
	_menu.add_separator()
	_menu.add_item("Properties", _menu_action(_show_properties.bind(node)))
	_popup_menu()

func _popup_menu() -> void:
	var need := maxf(_menu.get_contents_minimum_size().y, 24.0 * float(maxi(_menu.item_count, 1)))
	var mp := get_global_mouse_position()
	_menu.popup(Rect2i(Vector2i(int(mp.x), int(mp.y)), Vector2i(236, int(need))))

func _menu_action(action: Callable) -> int:
	_menu_actions.append(action)
	return _menu_actions.size() - 1

func _on_menu_pressed(id: int) -> void:
	if id < 0 or id >= _menu_actions.size():
		return
	var action: Callable = _menu_actions[id]
	action.call()

func _open_with_apps(name: String, current: String) -> Array:
	var out: Array = []
	for id in FileTypes.handlers(name.get_extension().to_lower()):
		if id == "viewer":
			out.append({"id": "viewer", "name": "Text Viewer"})
			continue
		var app: Dictionary = OSState._app_by_id(id)
		if not app.is_empty():
			out.append({"id": id, "name": String(app["name"])})
	if out.is_empty():
		out.append({"id": "viewer", "name": "Text Viewer"})
	if current != "" and not out.is_empty() and String(out[0]["id"]) != current:
		for app in out:
			if String(app["id"]) == current:
				out.erase(app)
				out.push_front(app)
				break
	return out

# Open with: this file, this time. The extension keeps its default.
func _open_with(node: Dictionary, app_id: String) -> void:
	var layer = get_tree().get_first_node_in_group("window_layer")
	if layer == null:
		return
	layer.open_file_with(String(node["path"]), app_id)

# Always open with: the extension itself changes hands.
func _always_open_with(node: Dictionary, app_id: String) -> void:
	var layer = get_tree().get_first_node_in_group("window_layer")
	if layer == null:
		return
	var ext := String(node["name"]).get_extension().to_lower()
	OSState.set_file_default(ext, app_id)
	var label := "Text Viewer"
	for app in _open_with_apps(String(node["name"]), app_id):
		if String(app["id"]) == app_id:
			label = String(app["name"])
	OSState.notify("." + ext + " files now open with " + label + ".")
	layer.open_file_with(String(node["path"]), app_id)

func _copy_path(node: Dictionary) -> void:
	OSState.copy_text(String(node["path"]))
	OSState.notify("Copied the path.")

func _copy_contents(node: Dictionary) -> void:
	if String(node["type"]) == "file":
		OSState.copy_text(OSState.read_file(String(node["path"])))
		OSState.notify("Copied the file contents.")
		return
	OSState.copy_text(String(node["name"]))
	OSState.notify("Copied the name.")

func _add_to_archive(node: Dictionary) -> void:
	var message := OSState.create_archive_of(String(node["path"]))
	OSState.notify(message)
	if message.begins_with("Created"):
		OSState.save_if_changed()

func _show_properties(node: Dictionary) -> void:
	PropertiesDialog.ask(self, node)

func _new_folder() -> void:
	var parent := OSState.resolve(_path)
	if parent.is_empty() or String(parent["type"]) != "folder":
		return
	var name := _unique_name(parent, "New folder")
	if not OSState.make_folder(_path, name):
		var reason := OSState.consume_denial()
		if reason != "":
			AlertDialog.permission(self, "create a folder in " + _path, reason)
		else:
			OSState.notify("The folder could not be created here.")
		return
	OSState.notify("Created " + name + ".")
	OSState.save_if_changed()
	_refresh()

func _unique_name(parent: Dictionary, base: String) -> String:
	var kids: Dictionary = parent["children"]
	var name := base
	var index := 1
	while kids.has(name.to_lower()):
		index += 1
		name = base + " (" + str(index) + ")"
	return name

func _rename(node: Dictionary) -> void:
	var dialog := TextPromptDialog.ask(self, "Rename", "Enter a new name for " + String(node["name"]) + ".", String(node["name"]), "Rename")
	if dialog != null:
		dialog.answered.connect(_rename_to.bind(node))

func _rename_to(text: String, node: Dictionary) -> void:
	var clean := text.strip_edges()
	if clean == "" or clean == String(node["name"]):
		return
	var path := String(node["path"])
	if not OSState.rename_item(path, clean):
		var reason := OSState.consume_denial()
		if reason != "":
			AlertDialog.permission(self, "rename " + String(node["name"]), reason)
		else:
			OSState.notify("That name is already used in this folder, or is not valid.")
		return
	OSState.notify("Renamed " + String(node["name"]) + " to " + clean + ".")
	if _path == path or _path.begins_with(path + "/"):
		_navigate(OSState.parent_path(path), true)
	OSState.save_if_changed()
	_refresh()

func _delete(node: Dictionary) -> void:
	# The system folders cannot be deleted from Explorer at all.
	if String(node["path"]) == "/" or String(node["path"]) == "/Recycle Bin":
		AlertDialog.permission(self, "delete " + String(node["name"]), "This folder belongs to the operating system and is protected.")
		return
	var dialog := ConfirmDialog.ask(self, "Delete " + String(node["name"]), "Move " + String(node["name"]) + " to the Recycle Bin?" + (" Everything inside it goes with it." if String(node["type"]) == "folder" else " You can restore it from there."), "Delete", true)
	if dialog != null:
		dialog.answered.connect(_delete_confirmed.bind(node))

func _delete_confirmed(ok: bool, node: Dictionary) -> void:
	if not ok:
		return
	var bin_path := OSState.recycle_item(String(node["path"]))
	if bin_path == "":
		var reason := OSState.consume_denial()
		if reason != "":
			AlertDialog.permission(self, "delete " + String(node["name"]), reason)
		else:
			OSState.notify("That item is already gone.")
		return
	OSState.notify("Moved " + String(node["name"]) + " to the Recycle Bin.")
	OSState.save_if_changed()
	_refresh()

func _restore(node: Dictionary) -> void:
	var restored := OSState.restore_item(String(node["path"]))
	if restored == "":
		OSState.notify("That item could not be restored.")
		return
	OSState.notify("Restored " + String(node["name"]) + " to " + OSState.parent_path(restored) + ".")
	OSState.save_if_changed()
	_refresh()

func _delete_permanent(node: Dictionary) -> void:
	var dialog := ConfirmDialog.ask(self, "Delete permanently", "Permanently delete " + String(node["name"]) + "? This cannot be undone.", "Delete", true)
	if dialog != null:
		dialog.answered.connect(_delete_permanent_confirmed.bind(node))

func _delete_permanent_confirmed(ok: bool, node: Dictionary) -> void:
	if not ok:
		return
	if not OSState.delete_item(String(node["path"])):
		var reason := OSState.consume_denial()
		if reason != "":
			AlertDialog.permission(self, "delete " + String(node["name"]), reason)
		else:
			OSState.notify("That item is already gone.")
		return
	OSState.notify("Permanently deleted " + String(node["name"]) + ".")
	OSState.save_if_changed()
	_refresh()

func _empty_bin_ask() -> void:
	var count := OSState.bin_count()
	if count == 0:
		OSState.notify("The Recycle Bin is already empty.")
		return
	var dialog := ConfirmDialog.ask(self, "Empty Recycle Bin", "Permanently delete %d item%s? This cannot be undone." % [count, "" if count == 1 else "s"], "Empty", true)
	if dialog != null:
		dialog.answered.connect(_empty_bin_confirmed)

func _empty_bin_confirmed(ok: bool) -> void:
	if not ok:
		return
	var removed := OSState.empty_bin()
	OSState.save_if_changed()
	OSState.notify("Recycle Bin emptied · %d item%s deleted." % [removed, "" if removed == 1 else "s"])
	_refresh()

func _file_icon(name: String) -> Array:
	if name == "":
		return ["folder", Color("#ffc65c")]
	var kind: Array = FileTypes.icon(name)
	return [String(kind[0]), Color(String(kind[1]))]

func _activate(node: Dictionary) -> void:
	if _share != "":
		# Inside a share, a folder is a step inside the share, not a VFS jump.
		var base_path := String(OSState.share_effective(_share).get("path", ""))
		if node["type"] == "folder":
			_share_sub = String(node["path"]).trim_prefix(base_path + "/")
			_refresh()
			return
		var layer = get_tree().get_first_node_in_group("window_layer")
		if layer != null:
			OSState.note_file_opened(String(node["path"]))
			layer.open_file(String(node["path"]))
		return
	if node["type"] == "folder":
		_navigate(String(node["path"]), true)
		return
	var layer = get_tree().get_first_node_in_group("window_layer")
	if layer == null:
		return
	OSState.note_file_opened(String(node["path"]))
	layer.open_file(String(node["path"]))
