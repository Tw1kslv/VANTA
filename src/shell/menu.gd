extends Control

const PREFS := "user://prefs.cfg"
const ROLES := ["Penetration Tester", "SOC Analyst", "Red Team Operator", "Threat Hunter"]

var body: VBoxContainer
var continue_button: Button

var _name_edit: LineEdit = null
var _role_pick: OptionButton = null
var _fullscreen := false
var _prefs_name := ""
var _prefs_role := "Penetration Tester"
var _prefs_mode := "normal"
var _mode_pick := ""
var _engagement_pick := ""
var _error := ""
var _pack_preview: VBoxContainer = null
var _import_note := ""

func _ready() -> void:
	get_tree().auto_accept_quit = false
	theme = Ui.theme()
	_load_prefs()
	_build()
	show_page("main")

func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST:
		get_tree().quit()

func _build() -> void:
	var bg := TextureRect.new()
	bg.texture = Ui.wallpaper()
	bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	bg.stretch_mode = TextureRect.STRETCH_SCALE
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(bg)
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var shade := ColorRect.new()
	shade.color = Color(0.024, 0.027, 0.034, 0.45)
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(shade)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var m := MarginContainer.new()
	add_child(m)
	m.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	m.add_theme_constant_override("margin_left", 90)
	m.add_theme_constant_override("margin_right", 90)
	m.add_theme_constant_override("margin_top", 70)
	m.add_theme_constant_override("margin_bottom", 54)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 70)
	m.add_child(row)
	var left := VBoxContainer.new()
	left.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	left.add_theme_constant_override("separation", 10)
	row.add_child(left)
	var brand := HBoxContainer.new()
	brand.add_theme_constant_override("separation", 16)
	left.add_child(brand)
	brand.add_child(UiIcon.new("windows", 46, Ui.ACCENT))
	brand.add_child(Ui.label("VANTA", 58, Ui.TEXT))
	left.add_child(Ui.label("An operating system that happens to be a game.", 16, Ui.TEXT_DIM))
	left.add_child(Ui.gap(12))
	var badges := HBoxContainer.new()
	badges.add_theme_constant_override("separation", 8)
	left.add_child(badges)
	badges.add_child(Ui.pill(OSState.os_name, Ui.ACCENT))
	badges.add_child(Ui.pill("Realistic cyber range", Ui.OK))
	badges.add_child(Ui.pill(OSState.company, Ui.TEXT_DIM))
	left.add_child(Ui.gap(18))
	var blurb := Ui.dim("One workstation, one engagement, one career. Scope, evidence and reporting all run inside the simulation, and every promotion is earned with real work.", 12)
	blurb.custom_minimum_size = Vector2(560, 0)
	left.add_child(blurb)
	var fill := Control.new()
	fill.size_flags_vertical = Control.SIZE_EXPAND_FILL
	fill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	left.add_child(fill)
	left.add_child(Ui.label(OSState.os_name + "  ·  " + OSState.os_build + "  ·  " + OSState.company, 10, Ui.TEXT_FAINT))
	var right := VBoxContainer.new()
	# Wider than before: every session button sits in this column, and the
	# subtitles need the room to stay on one or two lines.
	right.custom_minimum_size = Vector2(470, 0)
	right.add_theme_constant_override("separation", 10)
	row.add_child(right)
	body = right

func show_page(page: String) -> void:
	_name_edit = null
	_role_pick = null
	continue_button = null
	for c in body.get_children():
		body.remove_child(c)
		c.queue_free()
	match page:
		"new":
			_page_new()
		"options":
			_page_options()
		_:
			_page_main()

func _page_main() -> void:
	body.add_child(Ui.label(Loc.t("menu.session", "Session"), 18, Ui.TEXT))
	body.add_child(Ui.gap(2))
	# A save that cannot be read is reported here rather than silently replaced
	# by a fresh career.
	if _error != "":
		var warn := Ui.label(_error, 11, Ui.DANGER)
		warn.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		warn.custom_minimum_size = Vector2(470, 0)
		body.add_child(warn)
		body.add_child(Ui.gap(4))
	# Each mode keeps its own save, so the menu continues one explicitly rather
	# than guessing which experiment the player meant.
	var any_save := false
	for raw in OSState.GAME_MODES:
		var mode := String(raw)
		var info := OSState.save_info(mode)
		if info.is_empty():
			var problem := OSState.save_problem(mode)
			if problem != "":
				var warn := Ui.label(problem, 10, Ui.WARN)
				warn.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
				warn.custom_minimum_size = Vector2(470, 0)
				body.add_child(warn)
			continue
		any_save = true
		var subtitle := "%s · rank %d · saved %s" % [String(info.get("name", "")), int(info.get("rank", 1)), String(info.get("saved_at", ""))]
		if bool(info.get("upgraded", false)):
			subtitle += " · upgrade on load"
		var button := _big_button("Continue · " + OSState.mode_label(mode), OSState.mode_tagline(mode) + " — " + subtitle)
		button.pressed.connect(_on_continue.bind(mode))
		body.add_child(button)
	if not any_save:
		continue_button = _big_button(Loc.t("menu.continue", "Continue"), Loc.t("menu.no_save", "No saved session yet — start a new one."))
		continue_button.disabled = true
		body.add_child(continue_button)
	var new_button := _big_button(Loc.t("menu.new_session", "New session"), "Pick a mode, an analyst and a fresh engagement.")
	new_button.pressed.connect(show_page.bind("new"))
	body.add_child(new_button)
	var options := _big_button(Loc.t("menu.options", "Game options"), "Window mode and how the client runs.")
	options.pressed.connect(show_page.bind("options"))
	body.add_child(options)
	var quit := _big_button(Loc.t("menu.quit", "Quit"), "Close VANTA.")
	quit.pressed.connect(_on_quit)
	body.add_child(quit)

func _page_new() -> void:
	body.add_child(Ui.label("New session", 18, Ui.TEXT))
	body.add_child(Ui.label("This name becomes the account the simulation runs as.", 11, Ui.TEXT_DIM))
	body.add_child(Ui.gap(6))
	var name_row := HBoxContainer.new()
	name_row.add_theme_constant_override("separation", 12)
	body.add_child(name_row)
	var label := Ui.label(Loc.t("menu.analyst_name", "Analyst name"), 11, Ui.TEXT_DIM)
	label.custom_minimum_size = Vector2(112, 0)
	name_row.add_child(label)
	_name_edit = LineEdit.new()
	_name_edit.text = _prefs_name if _prefs_name != "" else "Alex Johnson"
	_name_edit.placeholder_text = "Full name"
	_name_edit.custom_minimum_size = Vector2(0, 34)
	_name_edit.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_name_edit.add_theme_font_size_override("font_size", 12)
	_name_edit.add_theme_stylebox_override("normal", Ui.box(Color(1, 1, 1, 0.07), 8, Color(1, 1, 1, 0.1)))
	_name_edit.add_theme_stylebox_override("focus", Ui.box(Color(1, 1, 1, 0.09), 8, Ui.ACCENT))
	_name_edit.text_submitted.connect(_on_name_submitted)
	name_row.add_child(_name_edit)
	var role_row := HBoxContainer.new()
	role_row.add_theme_constant_override("separation", 12)
	body.add_child(role_row)
	var rlabel := Ui.label(Loc.t("menu.career_track", "Career track"), 11, Ui.TEXT_DIM)
	rlabel.custom_minimum_size = Vector2(112, 0)
	role_row.add_child(rlabel)
	_role_pick = OptionButton.new()
	_role_pick.focus_mode = Control.FOCUS_NONE
	_role_pick.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_role_pick.custom_minimum_size = Vector2(0, 34)
	_role_pick.add_theme_font_size_override("font_size", 12)
	_role_pick.add_theme_stylebox_override("normal", Ui.box(Color(1, 1, 1, 0.07), 8, Color(1, 1, 1, 0.1)))
	_role_pick.add_theme_stylebox_override("hover", Ui.box(Color(1, 1, 1, 0.1), 8, Color(1, 1, 1, 0.14)))
	_role_pick.add_theme_stylebox_override("pressed", Ui.box(Color(1, 1, 1, 0.12), 8, Ui.ACCENT))
	_role_pick.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	var selected := 0
	for i in range(ROLES.size()):
		_role_pick.add_item(ROLES[i])
		if ROLES[i] == _prefs_role:
			selected = i
	_role_pick.selected = selected
	role_row.add_child(_role_pick)
	body.add_child(Ui.gap(6))
	body.add_child(Ui.label(Loc.t("menu.play_mode", "Play mode"), 11, Ui.TEXT_DIM))
	if _mode_pick == "":
		_mode_pick = _prefs_mode
	var mode_row := HBoxContainer.new()
	mode_row.add_theme_constant_override("separation", 6)
	body.add_child(mode_row)
	for raw in OSState.GAME_MODES:
		mode_row.add_child(_mode_button(String(raw)))
	var mode_note := Ui.label(OSState.mode_description(_mode_pick), 10, Ui.TEXT_FAINT)
	mode_note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	mode_note.custom_minimum_size = Vector2(470, 0)
	body.add_child(mode_note)
	body.add_child(Ui.gap(6))
	body.add_child(Ui.label(Loc.t("menu.engagement", "Engagement"), 11, Ui.TEXT_DIM))
	if _engagement_pick == "":
		_engagement_pick = EngagementCatalog.default_id()
	var eng_row := HBoxContainer.new()
	eng_row.add_theme_constant_override("separation", 12)
	body.add_child(eng_row)
	var elabel := Ui.label("Pack", 11, Ui.TEXT_DIM)
	elabel.custom_minimum_size = Vector2(112, 0)
	eng_row.add_child(elabel)
	var eng := OptionButton.new()
	eng.focus_mode = Control.FOCUS_NONE
	eng.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	eng.custom_minimum_size = Vector2(0, 34)
	eng.add_theme_font_size_override("font_size", 12)
	eng.add_theme_stylebox_override("normal", Ui.box(Color(1, 1, 1, 0.07), 8, Color(1, 1, 1, 0.1)))
	eng.add_theme_stylebox_override("hover", Ui.box(Color(1, 1, 1, 0.1), 8, Color(1, 1, 1, 0.14)))
	eng.add_theme_stylebox_override("pressed", Ui.box(Color(1, 1, 1, 0.12), 8, Ui.ACCENT))
	eng.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	var chosen := 0
	var index := 0
	for raw_pack in EngagementCatalog.packs():
		var pack: Dictionary = raw_pack
		eng.add_item(String(pack.get("name", pack.get("title", "Engagement"))))
		if String(pack.get("id", "")) == _engagement_pick:
			chosen = index
		index += 1
	eng.selected = chosen
	eng.item_selected.connect(_on_engagement_picked)
	eng_row.add_child(eng)
	# The preview card answers the question the dropdown cannot: what kind of
	# day is this, and how long will it take?
	_pack_preview = VBoxContainer.new()
	_pack_preview.add_theme_constant_override("separation", 4)
	body.add_child(_pack_preview)
	_fill_pack_preview()
	var import_row := HBoxContainer.new()
	import_row.add_theme_constant_override("separation", 8)
	body.add_child(import_row)
	var import_button := Ui.flat_button("Load custom engagement JSON", 11)
	import_button.pressed.connect(_open_import_dialog)
	import_row.add_child(import_button)
	if _import_note != "":
		var note := Ui.label(_import_note, 10, Ui.OK if _import_note.begins_with("Loaded") else Ui.DANGER)
		note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		note.custom_minimum_size = Vector2(250, 0)
		import_row.add_child(note)
	body.add_child(Ui.gap(6))
	var start := _action_button(Loc.t("menu.start", "Start session"))
	start.pressed.connect(_on_start_session)
	body.add_child(start)
	var back := Ui.flat_button(Loc.t("menu.back", "Back"), 12)
	back.pressed.connect(show_page.bind("main"))
	body.add_child(back)

func _page_options() -> void:
	body.add_child(Ui.label("Game options", 18, Ui.TEXT))
	body.add_child(Ui.label("Settings for the client itself, not for the simulated workstation.", 11, Ui.TEXT_DIM))
	body.add_child(Ui.gap(6))
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", Ui.box(Color("#151923"), 10, Ui.STROKE))
	body.add_child(panel)
	var m := MarginContainer.new()
	m.add_theme_constant_override("margin_left", 16)
	m.add_theme_constant_override("margin_right", 16)
	m.add_theme_constant_override("margin_top", 14)
	m.add_theme_constant_override("margin_bottom", 14)
	panel.add_child(m)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 8)
	m.add_child(v)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	v.add_child(row)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 0)
	box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(box)
	box.add_child(Ui.label("Fullscreen", 11, Ui.TEXT))
	box.add_child(Ui.label("Fill the display while playing", 10, Ui.TEXT_FAINT))
	var check := CheckButton.new()
	check.button_pressed = _fullscreen
	check.focus_mode = Control.FOCUS_NONE
	check.toggled.connect(_on_fullscreen)
	row.add_child(check)
	v.add_child(Ui.dim("Display scale, brightness, night light and notifications live in the Settings app inside the simulation.", 10))
	body.add_child(Ui.gap(4))
	var back := Ui.flat_button(Loc.t("menu.back", "Back"), 12)
	back.pressed.connect(show_page.bind("main"))
	body.add_child(back)

# Mode cards: the description is the whole point, so the button carries a
# selected state rather than being a plain radio row.
func _mode_button(mode: String) -> Button:
	var selected := mode == _mode_pick
	var b := Button.new()
	# A flat button never draws its normal stylebox, which is what made the
	# chosen mode look identical to the other two.
	b.flat = false
	b.name = "ModeCard_" + mode
	b.focus_mode = Control.FOCUS_NONE
	b.custom_minimum_size = Vector2(126, 58)
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var tint := Color(Ui.ACCENT.r, Ui.ACCENT.g, Ui.ACCENT.b, 0.26 if selected else 0.05)
	var edge := Ui.ACCENT if selected else Color(1, 1, 1, 0.1)
	b.add_theme_stylebox_override("normal", Ui.box(tint, 9, edge, 2 if selected else 1))
	b.add_theme_stylebox_override("hover", Ui.box(Color(Ui.ACCENT.r, Ui.ACCENT.g, Ui.ACCENT.b, 0.28), 9, Ui.ACCENT))
	b.add_theme_stylebox_override("pressed", Ui.box(Color(Ui.ACCENT.r, Ui.ACCENT.g, Ui.ACCENT.b, 0.34), 9, Ui.ACCENT))
	b.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	b.pressed.connect(_on_mode_pressed.bind(mode))
	var margin := MarginContainer.new()
	margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	margin.add_theme_constant_override("margin_left", 10)
	margin.add_theme_constant_override("margin_right", 10)
	margin.add_theme_constant_override("margin_top", 8)
	margin.add_theme_constant_override("margin_bottom", 8)
	b.add_child(margin)
	var v := VBoxContainer.new()
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	v.add_theme_constant_override("separation", 2)
	margin.add_child(v)
	var title := Ui.label(OSState.mode_label(mode), 12, Ui.ACCENT if selected else Ui.TEXT)
	title.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_child(title)
	var sub := Ui.label(OSState.mode_tagline(mode), 9, Ui.TEXT_DIM)
	sub.mouse_filter = Control.MOUSE_FILTER_IGNORE
	sub.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v.add_child(sub)
	return b

func _on_mode_pressed(mode: String) -> void:
	_mode_pick = mode
	show_page("new")

func _big_button(title: String, subtitle: String) -> Button:
	var b := Button.new()
	b.flat = false
	b.focus_mode = Control.FOCUS_NONE
	b.custom_minimum_size = Vector2(0, 84)
	b.add_theme_stylebox_override("normal", Ui.box(Color(1, 1, 1, 0.05), 10, Color(1, 1, 1, 0.08)))
	b.add_theme_stylebox_override("hover", Ui.box(Color(1, 1, 1, 0.1), 10, Color(1, 1, 1, 0.18)))
	b.add_theme_stylebox_override("pressed", Ui.box(Color(1, 1, 1, 0.14), 10, Ui.ACCENT))
	b.add_theme_stylebox_override("disabled", Ui.box(Color(1, 1, 1, 0.025), 10, Color(1, 1, 1, 0.04)))
	b.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	var m := MarginContainer.new()
	m.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(m)
	m.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	m.add_theme_constant_override("margin_left", 18)
	m.add_theme_constant_override("margin_right", 18)
	m.add_theme_constant_override("margin_top", 13)
	m.add_theme_constant_override("margin_bottom", 13)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 4)
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	m.add_child(v)
	var t := Ui.label(title, 14, Ui.TEXT)
	t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_child(t)
	var s := Ui.label(subtitle, 11, Ui.TEXT_DIM)
	s.mouse_filter = Control.MOUSE_FILTER_IGNORE
	# The save subtitle carries a name, a rank and a timestamp. It used to run
	# past the window edge as one line, so it wraps inside the card now.
	s.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	s.max_lines_visible = 2
	v.add_child(s)
	return b

func _action_button(text: String) -> Button:
	var b := Button.new()
	b.text = text
	b.focus_mode = Control.FOCUS_NONE
	b.custom_minimum_size = Vector2(0, 40)
	b.add_theme_font_size_override("font_size", 13)
	b.add_theme_stylebox_override("normal", Ui.box(Color(Ui.ACCENT.r, Ui.ACCENT.g, Ui.ACCENT.b, 0.18), 8, Color(Ui.ACCENT.r, Ui.ACCENT.g, Ui.ACCENT.b, 0.45)))
	b.add_theme_stylebox_override("hover", Ui.box(Color(Ui.ACCENT.r, Ui.ACCENT.g, Ui.ACCENT.b, 0.28), 8, Ui.ACCENT))
	b.add_theme_stylebox_override("pressed", Ui.box(Color(Ui.ACCENT.r, Ui.ACCENT.g, Ui.ACCENT.b, 0.36), 8, Ui.ACCENT))
	b.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	return b

func _on_continue(mode: String) -> void:
	var target := OSState.normalize_mode(mode)
	OSState.session_ready = false
	OSState.game_mode = target
	if not OSState.load_game():
		# Never trade a career for a fresh start without saying so. The save is
		# left on disk and the menu explains what happened.
		_error = OSState.save_issue if OSState.save_issue != "" else "That session could not be loaded. Its files have been left untouched."
		show_page("main")
		return
	_error = ""
	get_tree().change_scene_to_file("res://src/main.tscn")

func _on_engagement_picked(index: int) -> void:
	var list := EngagementCatalog.packs()
	if index >= 0 and index < list.size():
		_engagement_pick = String((list[index] as Dictionary).get("id", ""))
	_fill_pack_preview()

func _fill_pack_preview() -> void:
	if _pack_preview == null:
		return
	for c in _pack_preview.get_children():
		_pack_preview.remove_child(c)
		c.queue_free()
	var pack := EngagementCatalog.pack(_engagement_pick)
	if pack.is_empty():
		return
	var card := PanelContainer.new()
	card.add_theme_stylebox_override("panel", Ui.box(Color("#151923"), 9, Ui.STROKE))
	_pack_preview.add_child(card)
	var m := MarginContainer.new()
	m.add_theme_constant_override("margin_left", 12)
	m.add_theme_constant_override("margin_right", 12)
	m.add_theme_constant_override("margin_top", 9)
	m.add_theme_constant_override("margin_bottom", 9)
	card.add_child(m)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 3)
	m.add_child(v)
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 6)
	v.add_child(head)
	var title := Ui.label(String(pack.get("client", pack.get("name", ""))), 12, Ui.TEXT)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(title)
	head.add_child(Ui.pill(String(pack.get("difficulty", "Intermediate")), Ui.WARN))
	var tracks: Array = pack.get("tracks", [])
	var blue := tracks.has("blue") or tracks.has("threat")
	var red := tracks.has("pentest") or tracks.has("redteam")
	var badge := "Mixed track"
	if blue and not red:
		badge = "Blue team"
	elif red and not blue:
		badge = "Offensive"
	var which := "Incident response" if String(pack.get("victory", "report")) == "incident" else "Assessment report"
	v.add_child(Ui.label(badge + " · " + which, 10, Ui.ACCENT))
	v.add_child(Ui.label("Lead " + String(pack.get("lead", "")) + " · about " + str(int(pack.get("shift_hours", 8))) + " hours", 10, Ui.TEXT_DIM))
	var brief := Ui.label(String(pack.get("brief", "")), 10, Ui.TEXT_FAINT)
	brief.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	brief.custom_minimum_size = Vector2(470, 0)
	v.add_child(brief)
	# The seeded world, not only the framing: what the player opens is the
	# estate, its ranges and the work attached to it.
	var world := EngagementCatalog.world_summary(_engagement_pick)
	var ranges: Array = world["ranges"]
	var where := " · ".join(PackedStringArray(ranges.slice(0, 2))) if not ranges.is_empty() else "no declared range"
	var seeded := Ui.label("World: %d hosts · %d networks · %d tasks · %d alerts · %d probes" % [int(world["hosts"]), int(world["networks"]), int(world["tasks"]), int(world["alerts"]), int(world["probes"])], 9, Ui.TEXT_FAINT)
	v.add_child(seeded)
	var ranges_label := Ui.label(where, 9, Ui.TEXT_FAINT)
	ranges_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v.add_child(ranges_label)

func _open_import_dialog() -> void:
	DirAccess.make_dir_recursive_absolute(EngagementCatalog.custom_dir())
	var dialog := FileDialog.new()
	dialog.file_mode = FileDialog.FILE_MODE_OPEN_FILE
	dialog.access = FileDialog.ACCESS_USERDATA
	dialog.use_native_dialog = false
	dialog.filters = PackedStringArray(["*.json ; Engagement pack"])
	dialog.current_dir = EngagementCatalog.custom_dir()
	dialog.title = "Load custom engagement JSON"
	dialog.size = Vector2i(720, 460)
	add_child(dialog)
	dialog.file_selected.connect(_on_import_file)
	dialog.popup_centered()

func _on_import_file(path: String) -> void:
	var result := EngagementCatalog.import_custom(path)
	if not bool(result.get("ok", false)):
		var errors: Array = result.get("errors", [])
		if errors.is_empty():
			_import_note = "Refused."
		else:
			_import_note = "Refused: " + String(errors[0])
		show_page("new")
		return
	_engagement_pick = String(result.get("id", ""))
	_import_note = "Loaded " + _engagement_pick + "."
	show_page("new")

func _on_start_session() -> void:
	var name_text := "Alex Johnson"
	if _name_edit != null:
		name_text = _name_edit.text.strip_edges()
	if name_text == "":
		name_text = "Alex Johnson"
	var role := "Penetration Tester"
	if _role_pick != null and _role_pick.selected >= 0 and _role_pick.selected < ROLES.size():
		role = ROLES[_role_pick.selected]
	_prefs_name = name_text
	_prefs_role = role
	_prefs_mode = OSState.normalize_mode(_mode_pick)
	_save_prefs()
	OSState.discard_save(_prefs_mode)
	OSState.start_session({"name": name_text, "role": role, "mode": _prefs_mode, "engagement": _engagement_pick})
	get_tree().change_scene_to_file("res://src/main.tscn")

func _on_name_submitted(_text: String) -> void:
	_on_start_session()

func _on_quit() -> void:
	get_tree().quit()

func _load_prefs() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(PREFS) != OK:
		return
	_fullscreen = bool(cfg.get_value("display", "fullscreen", false))
	_prefs_name = String(cfg.get_value("profile", "name", ""))
	_prefs_role = String(cfg.get_value("profile", "role", "Penetration Tester"))
	_prefs_mode = OSState.normalize_mode(String(cfg.get_value("profile", "mode", "normal")))
	_apply_fullscreen()

func _save_prefs() -> void:
	var cfg := ConfigFile.new()
	cfg.set_value("display", "fullscreen", _fullscreen)
	cfg.set_value("profile", "name", _prefs_name)
	cfg.set_value("profile", "role", _prefs_role)
	cfg.set_value("profile", "mode", _prefs_mode)
	cfg.save(PREFS)

func _apply_fullscreen() -> void:
	var w := get_window()
	if w == null:
		return
	w.mode = Window.MODE_FULLSCREEN if _fullscreen else Window.MODE_WINDOWED

func _on_fullscreen(on: bool) -> void:
	_fullscreen = on
	_apply_fullscreen()
	_save_prefs()
