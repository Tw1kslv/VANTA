class_name PhotosApp
extends Control

const BG := Color("#0d1017")
const LINE := Color("#2b3140")
const DIM := Color("#a6adbb")

var initial_path := ""

var _grid: GridContainer
var _preview: TextureRect
var _title: Label
var _details: Label
var _caption: Label
var _favorite: Button
var _count: Label
var _selected := ""

static var _thumbs: Dictionary = {}

func _ready() -> void:
	OSState.files_changed.connect(_on_files_changed)
	var bg := ColorRect.new()
	bg.color = BG
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(bg)
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var root := VBoxContainer.new()
	add_child(root)
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.add_theme_constant_override("separation", 0)
	root.add_child(CyberUi.header("Photos", "VANTA Photos · /Pictures on this workstation", "image", Color("#ff9ad5")))
	var body := HBoxContainer.new()
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.add_theme_constant_override("separation", 0)
	root.add_child(body)
	body.add_child(_library())
	body.add_child(_panel())
	var drop := DropTarget.new()
	drop.setup("Drop an image from /Pictures to open it")
	drop.dropped.connect(_on_file_dropped)
	add_child(drop)
	_selected = initial_path
	_refresh()

func _on_files_changed(path: String) -> void:
	if path == "/Pictures" or path == "/":
		_refresh()

func _library() -> Control:
	var side := PanelContainer.new()
	side.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var margin := MarginContainer.new()
	margin.add_theme_constant_override("margin_left", 12)
	margin.add_theme_constant_override("margin_right", 12)
	margin.add_theme_constant_override("margin_top", 10)
	margin.add_theme_constant_override("margin_bottom", 10)
	side.add_child(margin)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 8)
	margin.add_child(v)
	_count = Ui.label("", 11, Ui.TEXT_FAINT)
	v.add_child(_count)
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	v.add_child(scroll)
	_grid = GridContainer.new()
	_grid.columns = 3
	_grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_grid.add_theme_constant_override("h_separation", 8)
	_grid.add_theme_constant_override("v_separation", 8)
	scroll.add_child(_grid)
	return side

func _panel() -> Control:
	var side := PanelContainer.new()
	side.add_theme_stylebox_override("panel", Ui.box(Color(0.085, 0.092, 0.112), 0, Color(1, 1, 1, 0.05)))
	side.custom_minimum_size = Vector2(340, 0)
	var margin := MarginContainer.new()
	margin.add_theme_constant_override("margin_left", 14)
	margin.add_theme_constant_override("margin_right", 14)
	margin.add_theme_constant_override("margin_top", 12)
	margin.add_theme_constant_override("margin_bottom", 12)
	side.add_child(margin)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 8)
	margin.add_child(v)
	_preview = TextureRect.new()
	_preview.custom_minimum_size = Vector2(0, 190)
	_preview.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_preview.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	v.add_child(_preview)
	_title = Ui.label("", 14, Ui.TEXT)
	_title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v.add_child(_title)
	_details = Ui.label("", 10, DIM)
	_details.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v.add_child(_details)
	_caption = Ui.label("", 11, Ui.TEXT_DIM)
	_caption.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v.add_child(_caption)
	var fill := Control.new()
	fill.size_flags_vertical = Control.SIZE_EXPAND_FILL
	fill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_child(fill)
	var actions := HBoxContainer.new()
	actions.add_theme_constant_override("separation", 8)
	v.add_child(actions)
	_favorite = CyberUi.action_button("Favorite", Color("#ff9ad5"))
	_favorite.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_favorite.pressed.connect(_on_favorite)
	actions.add_child(_favorite)
	var open := CyberUi.action_button("Show in folder", Color("#8b9dff"))
	open.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	open.pressed.connect(_on_show_in_folder)
	actions.add_child(open)
	return side

func _refresh() -> void:
	var photos := OSState.photos()
	_count.text = "%d photo%s in /Pictures" % [photos.size(), "" if photos.size() == 1 else "s"]
	for c in _grid.get_children():
		_grid.remove_child(c)
		c.queue_free()
	var still := false
	for photo in photos:
		var path := String(photo["path"])
		if path == _selected:
			still = true
		_grid.add_child(_tile(photo))
	if not still:
		_selected = String(photos[0]["path"]) if not photos.is_empty() else ""
	_show_selected(photos)

func _tile(photo: Dictionary) -> Button:
	var path := String(photo["path"])
	var b := Button.new()
	b.flat = false
	b.focus_mode = Control.FOCUS_NONE
	b.custom_minimum_size = Vector2(0, 132)
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var lit := path == _selected
	b.add_theme_stylebox_override("normal", Ui.box(Color(1, 1, 1, 0.08 if lit else 0.04), 8, Color(1, 1, 1, 0.18) if lit else Color(1, 1, 1, 0.06)))
	b.add_theme_stylebox_override("hover", Ui.box(Color(1, 1, 1, 0.1), 8))
	b.add_theme_stylebox_override("pressed", Ui.box(Color(1, 1, 1, 0.16), 8))
	b.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	var v := VBoxContainer.new()
	b.add_child(v)
	v.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	v.offset_left = 4
	v.offset_right = -4
	v.offset_top = 4
	v.offset_bottom = -4
	v.add_theme_constant_override("separation", 4)
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var thumb := TextureRect.new()
	thumb.texture = _thumb_texture(path)
	thumb.custom_minimum_size = Vector2(0, 100)
	thumb.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	thumb.stretch_mode = TextureRect.STRETCH_SCALE
	thumb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_child(thumb)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 4)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_child(row)
	var l := Ui.label(String(photo["name"]), 9, Ui.TEXT)
	l.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(l)
	if bool(photo["favorite"]):
		var star := Ui.label("★", 10, Color("#ffd98a"))
		star.mouse_filter = Control.MOUSE_FILTER_IGNORE
		row.add_child(star)
	b.pressed.connect(_select.bind(path))
	return b

func _show_selected(photos: Array) -> void:
	var photo: Dictionary = {}
	for p in photos:
		if String(p["path"]) == _selected:
			photo = p
			break
	if photo.is_empty():
		_preview.texture = null
		_title.text = "No photos yet"
		_details.text = "/Pictures is empty on this workstation."
		_caption.text = ""
		_favorite.disabled = true
		return
	_favorite.disabled = false
	_preview.texture = _thumb_texture(String(photo["path"]))
	_title.text = String(photo["name"])
	_details.text = "Taken %s\nCamera %s\nLocation %s\n%s · %s" % [
		String(photo["taken"]),
		String(photo["camera"]),
		String(photo["location"]),
		String(photo["path"]),
		_bytes_text(int(photo["bytes"])),
	]
	_caption.text = String(photo["caption"])
	_favorite.text = "Remove favorite" if bool(photo["favorite"]) else "Favorite"

func _on_file_dropped(path: String) -> void:
	var ext := path.get_extension().to_lower()
	if ext not in ["png", "jpg", "jpeg"]:
		OSState.notify("Photos only accepts images.")
		return
	if not path.begins_with("/Pictures/"):
		OSState.notify("That image is outside /Pictures. Move it there with File Explorer first.")
		return
	_selected = path
	_refresh()

func _select(path: String) -> void:
	_selected = path
	_refresh()

func _on_favorite() -> void:
	if _selected == "":
		return
	var photo: Dictionary = {}
	for p in OSState.photos():
		if String(p["path"]) == _selected:
			photo = p
			break
	if photo.is_empty():
		return
	OSState.set_photo_favorite(_selected, not bool(photo["favorite"]))
	OSState.save_if_changed()
	_refresh()

func _on_show_in_folder() -> void:
	if _selected == "":
		return
	var layer = get_tree().get_first_node_in_group("window_layer")
	if layer != null:
		layer.open("explorer", {"path": "/Pictures"})

func _bytes_text(bytes: int) -> String:
	if bytes < 1024:
		return "%d B" % bytes
	if bytes < 1024 * 1024:
		return "%.1f KB" % (float(bytes) / 1024.0)
	return "%.1f MB" % (float(bytes) / (1024.0 * 1024.0))

static func _thumb_texture(path: String) -> ImageTexture:
	if _thumbs.has(path):
		return _thumbs[path]
	var w := 176
	var h := 110
	var seed := absi(path.hash())
	var top := Color.from_hsv(float(seed % 360) / 360.0, 0.48, 0.6)
	var bottom := Color.from_hsv(float((seed / 7) % 360) / 360.0, 0.62, 0.18)
	var img := Image.create_empty(w, h, false, Image.FORMAT_RGB8)
	for y in range(h):
		var t := float(y) / float(h - 1)
		var row := top.lerp(bottom, t)
		for x in range(w):
			var dx := float(x) / float(w) - 0.62
			var dy := float(y) / float(h) - 0.42
			var glow := 0.6 * exp(-(dx * dx + dy * dy) * 11.0)
			img.set_pixel(x, y, row.lightened(clampf(glow, 0.0, 0.8)))
	var tex := ImageTexture.create_from_image(img)
	_thumbs[path] = tex
	return tex
