class_name BrowserApp
extends Control

const BG := Color("#0d1017")
const SIDE := Color("#0a0c11")
const LINE := Color("#2b3140")
const DIM := Color("#a6adbb")

var initial_page := ""
# A local page is addressed as file:///path, the way a desktop browser opens a
# saved .html file without going near a server.
var initial_file := ""

const FILE_PREFIX := "file://"

var _page_key := "acme/home"
var _history: Array = []
var _future: Array = []
var _address: LineEdit
var _page_box: VBoxContainer
var _status: Label
var _back_button: Button
var _forward_button: Button
var _downloads_box: VBoxContainer

# Bookmarks and history are browser-local, the way a real browser keeps them.
var _bookmarks: Array = ["acme/home", "intranet/kb", "intranet/policies"]
var _visited: Array = []
var _downloads: Array = []
var _console_note := ""
var _console_output := ""
var _search_query := ""
var _search_results: Array = []
# The inspector is the raw view of the request the browser made. It is part of
# the browser rather than a separate app, so a page and its request pair sit
# side by side.
var _inspector := false
var _reply_header := "X-VANTA-Assessment: authorised"
var _tomcat_user := ""
var _tomcat_secret := ""

func _ready() -> void:
	OSState._build_web()
	if initial_file != "" and not OSState.resolve(initial_file).is_empty():
		_page_key = FILE_PREFIX + initial_file
	elif initial_page != "" and not OSState.web_page(initial_page).is_empty():
		_page_key = initial_page
	_build()
	_render()

func _build() -> void:
	var bg := ColorRect.new()
	bg.color = BG
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(bg)
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var root := VBoxContainer.new()
	add_child(root)
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.add_theme_constant_override("separation", 0)
	root.add_child(CyberUi.header("Browser", "VANTA Edge · " + str(OSState.web_pages.size()) + " pages", "browser", Ui.ACCENT))
	root.add_child(_nav_bar())
	var body := HBoxContainer.new()
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.add_theme_constant_override("separation", 0)
	root.add_child(body)
	body.add_child(_sidebar())
	var scroll := ScrollContainer.new()
	scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	body.add_child(scroll)
	var pad := MarginContainer.new()
	pad.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	pad.add_theme_constant_override("margin_left", 22)
	pad.add_theme_constant_override("margin_right", 22)
	pad.add_theme_constant_override("margin_top", 18)
	pad.add_theme_constant_override("margin_bottom", 20)
	scroll.add_child(pad)
	_page_box = VBoxContainer.new()
	_page_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_page_box.add_theme_constant_override("separation", 10)
	pad.add_child(_page_box)
	var footer := PanelContainer.new()
	footer.add_theme_stylebox_override("panel", Ui.box(Color("#12151e"), 0, LINE))
	root.add_child(footer)
	var fm := MarginContainer.new()
	fm.add_theme_constant_override("margin_left", 14)
	fm.add_theme_constant_override("margin_right", 14)
	fm.add_theme_constant_override("margin_top", 4)
	fm.add_theme_constant_override("margin_bottom", 4)
	footer.add_child(fm)
	_status = Ui.label("", 9, DIM)
	fm.add_child(_status)

func _nav_bar() -> Control:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", Ui.box(Color("#0c1424"), 0, LINE))
	var m := MarginContainer.new()
	m.add_theme_constant_override("margin_left", 10)
	m.add_theme_constant_override("margin_right", 12)
	m.add_theme_constant_override("margin_top", 7)
	m.add_theme_constant_override("margin_bottom", 7)
	p.add_child(m)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 6)
	m.add_child(row)
	_back_button = _nav_button("chev_left", _go_back)
	row.add_child(_back_button)
	_forward_button = _nav_button("chev_right", _go_forward)
	row.add_child(_forward_button)
	row.add_child(_nav_button("monitor", _go_home))
	_address = LineEdit.new()
	_address.custom_minimum_size = Vector2(0, 30)
	_address.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_address.placeholder_text = "Type an address, e.g. acme.example or intranet.vanta.local/kb"
	_address.add_theme_font_size_override("font_size", 12)
	_address.add_theme_stylebox_override("normal", Ui.box(Color(1, 1, 1, 0.06), 8, Color(1, 1, 1, 0.08)))
	_address.add_theme_stylebox_override("focus", Ui.box(Color(1, 1, 1, 0.09), 8, Ui.ACCENT))
	_address.text_submitted.connect(_on_address)
	row.add_child(_address)
	var inspect := CyberUi.action_button("Inspect", Color("#ffc65c"))
	inspect.custom_minimum_size = Vector2(70, 30)
	inspect.tooltip_text = "Show the raw request and response for this page"
	inspect.pressed.connect(_toggle_inspector)
	row.add_child(inspect)
	var go := CyberUi.action_button("Go", Ui.ACCENT)
	go.custom_minimum_size = Vector2(58, 30)
	go.pressed.connect(_submit_address)
	row.add_child(go)
	return p

func _nav_button(kind: String, callback: Callable) -> Button:
	var b := Button.new()
	b.flat = false
	b.focus_mode = Control.FOCUS_NONE
	b.custom_minimum_size = Vector2(30, 30)
	b.add_theme_stylebox_override("normal", Ui.box(Color(1, 1, 1, 0.04), 7))
	b.add_theme_stylebox_override("hover", Ui.box(Color(1, 1, 1, 0.1), 7))
	b.add_theme_stylebox_override("pressed", Ui.box(Color(1, 1, 1, 0.16), 7))
	b.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	var icon := UiIcon.new(kind, 14, Ui.TEXT_DIM)
	icon.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	b.add_child(icon)
	b.pressed.connect(callback)
	return b

func _sidebar() -> Control:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", Ui.box(SIDE, 0, LINE))
	p.custom_minimum_size = Vector2(238, 0)
	var m := MarginContainer.new()
	m.add_theme_constant_override("margin_left", 12)
	m.add_theme_constant_override("margin_right", 12)
	m.add_theme_constant_override("margin_top", 14)
	m.add_theme_constant_override("margin_bottom", 12)
	p.add_child(m)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 5)
	m.add_child(v)
	v.add_child(Ui.label("SITES", 9, DIM))
	for site in OSState.web_sites:
		v.add_child(_site_row(site))
	v.add_child(Ui.gap(8))
	v.add_child(Ui.label("BOOKMARKS", 9, DIM))
	for key in _bookmarks:
		var page := OSState.web_page(String(key))
		if page.is_empty():
			continue
		var b := CyberUi.row_button(24)
		var row := CyberUi.row_content(b)
		row.add_child(UiIcon.new("pin", 9, DIM))
		var l := Ui.label(String(page["title"]), 10, DIM)
		l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		l.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		l.mouse_filter = Control.MOUSE_FILTER_IGNORE
		row.add_child(l)
		b.pressed.connect(_navigate.bind(String(key)))
		v.add_child(b)
	v.add_child(Ui.gap(8))
	v.add_child(Ui.label("DOWNLOADS", 9, DIM))
	_downloads_box = VBoxContainer.new()
	_downloads_box.add_theme_constant_override("separation", 2)
	v.add_child(_downloads_box)
	_refresh_downloads()
	v.add_child(Ui.gap(8))
	v.add_child(Ui.label("HISTORY", 9, DIM))
	var hist := VBoxContainer.new()
	hist.add_theme_constant_override("separation", 2)
	v.add_child(hist)
	_refresh_history(hist)
	var fill := Control.new()
	fill.size_flags_vertical = Control.SIZE_EXPAND_FILL
	fill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_child(fill)
	v.add_child(Ui.label("STUDY CREDITS", 9, DIM))
	var credits := Ui.label(str(OSState.study_count()) + " of " + str(OSState.STUDY_CREDIT_TOTAL) + " articles studied", 10, Ui.TEXT)
	v.add_child(credits)
	var note := Ui.label("Articles count toward certification exams in the Career app.", 8, Ui.TEXT_FAINT)
	note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v.add_child(note)
	return p

func _site_row(site: Dictionary) -> Button:
	var b := CyberUi.row_button(40)
	var row := CyberUi.row_content(b)
	row.add_child(UiIcon.new(String(site["icon"]), 14, Color(site["tint"])))
	var text := VBoxContainer.new()
	text.add_theme_constant_override("separation", -2)
	text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	text.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(text)
	var name_label := Ui.label(String(site["name"]), 10, Ui.TEXT)
	name_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	text.add_child(name_label)
	var url_label := CyberUi.mono_label(String(site["url"]), 8, Ui.TEXT_FAINT)
	url_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	text.add_child(url_label)
	b.pressed.connect(_navigate.bind(String(site["home"])))
	return b

func _refresh_downloads() -> void:
	if _downloads_box == null:
		return
	for c in _downloads_box.get_children():
		_downloads_box.remove_child(c)
		c.queue_free()
	if _downloads.is_empty():
		_downloads_box.add_child(Ui.label("Nothing downloaded yet.", 9, Ui.TEXT_FAINT))
		return
	for raw in _downloads:
		var entry: Dictionary = raw
		var b := CyberUi.row_button(24)
		var row := CyberUi.row_content(b)
		row.add_child(UiIcon.new("file", 9, Ui.OK))
		var l := Ui.label(String(entry["name"]), 10, DIM)
		l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		l.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		l.mouse_filter = Control.MOUSE_FILTER_IGNORE
		row.add_child(l)
		b.tooltip_text = String(entry["path"])
		b.pressed.connect(_open_download.bind(String(entry["path"])))
		_downloads_box.add_child(b)

func _refresh_history(box: VBoxContainer) -> void:
	for c in box.get_children():
		box.remove_child(c)
		c.queue_free()
	if _visited.is_empty():
		box.add_child(Ui.label("Pages you open appear here.", 9, Ui.TEXT_FAINT))
		return
	var shown := 0
	for key in _visited:
		if shown >= 4:
			break
		var label_text := ""
		if String(key).begins_with(FILE_PREFIX):
			label_text = String(key).trim_prefix(FILE_PREFIX).get_file()
		else:
			var page := OSState.web_page(String(key))
			if page.is_empty():
				continue
			label_text = String(page["title"])
		var b := CyberUi.row_button(22)
		var row := CyberUi.row_content(b)
		row.add_child(UiIcon.new("clock", 9, Ui.TEXT_FAINT))
		var l := Ui.label(label_text, 9, Ui.TEXT_FAINT)
		l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		l.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		l.mouse_filter = Control.MOUSE_FILTER_IGNORE
		row.add_child(l)
		b.pressed.connect(_navigate.bind(String(key)))
		box.add_child(b)
		shown += 1

func _open_download(path: String) -> void:
	var layer = get_tree().get_first_node_in_group("window_layer")
	if layer == null:
		return
	layer.open_file(path)

# Any page can hand out a file; the download lands in the simulated Downloads
# folder and appears in this list.
func _download(key: String) -> void:
	var page := OSState.web_page(key)
	if page.is_empty():
		return
	var name := String(page["title"]).to_lower().replace(" ", "_").replace("/", "-") + ".txt"
	var body := String(page["title"]) + "\n" + String(OSState.web_site(String(page["site"])).get("url", "")) + String(page["path"]) + "\n\n"
	for block in page["blocks"]:
		body += String((block as Dictionary).get("text", (block as Dictionary).get("v", ""))) + "\n"
	var path := OSState.download_file(name, body, String(OSState.web_site(String(page["site"])).get("url", "")))
	if path == "":
		return
	_downloads.push_front({"name": name, "path": path})
	_refresh_downloads()
	OSState.note_activity(0.8, 9.0, 14.0, "browser")

func _render() -> void:
	if _page_box == null:
		return
	for c in _page_box.get_children():
		_page_box.remove_child(c)
		c.queue_free()
	if _inspector:
		_render_inspector()
		return
	if _page_key.begins_with(FILE_PREFIX):
		_render_local(_page_key.trim_prefix(FILE_PREFIX))
		return
	if _page_key.begins_with("search:"):
		_render_search()
		return
	if _page_key == "acme/manager/html" or _page_key == "acme/script" or _page_key == "invoices/secure/pay":
		_render_console()
		return
	var page := OSState.web_page(_page_key)
	if page.is_empty():
		_page_box.add_child(Ui.label("Page not found", 16, Ui.TEXT))
		_page_box.add_child(Ui.label("That address does not resolve.", 10, DIM))
		return
	var site := OSState.web_site(String(page["site"]))
	var url := "http://" + String(site.get("url", "")) + String(page["path"])
	_address.text = url
	_remember_visit()
	_sync_nav()
	_status.text = String(site.get("tag", "")) + " · " + url + " · " + str(OSState.study_count()) + "/" + str(OSState.STUDY_CREDIT_TOTAL) + " articles studied"
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 8)
	_page_box.add_child(head)
	var title := Ui.label(String(page["title"]), 20, Ui.TEXT)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	head.add_child(title)
	head.add_child(Ui.pill(String(page["tag"]), Ui.ACCENT))
	var star := CyberUi.action_button("  Save  ", Ui.WARN)
	star.custom_minimum_size = Vector2(0, 26)
	star.tooltip_text = "Download this page to the Downloads folder"
	star.pressed.connect(_download.bind(_page_key))
	head.add_child(star)
	_page_box.add_child(CyberUi.mono_label(url, 9, DIM))
	var divider := ColorRect.new()
	divider.color = LINE
	divider.custom_minimum_size = Vector2(0, 1)
	_page_box.add_child(divider)
	for block in page["blocks"]:
		_page_box.add_child(_block(block))
	if String(page["study"]) != "":
		_page_box.add_child(_study_card(String(page["study"])))
	if not page["links"].is_empty():
		_page_box.add_child(Ui.gap(4))
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 6)
		_page_box.add_child(row)
		for link in page["links"]:
			var b := CyberUi.action_button(String(link["label"]), Ui.ACCENT)
			b.pressed.connect(_navigate.bind(String(link["to"])))
			row.add_child(b)

# A saved page renders from its own markup, so a local file is shown as a page
# rather than as source text.
func _render_local(path: String) -> void:
	var url := FILE_PREFIX + path
	_address.text = url
	_remember_visit()
	_sync_nav()
	var doc := _parse_local_html(OSState.read_file(path))
	var blocks: Array = doc["blocks"]
	var title := String(doc["title"])
	if title.strip_edges() == "":
		title = path.get_file()
	_status.text = "Local file · " + url
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 8)
	_page_box.add_child(head)
	var title_label := Ui.label(title, 20, Ui.TEXT)
	title_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	head.add_child(title_label)
	head.add_child(Ui.pill("Local file", Color("#ffc65c")))
	_page_box.add_child(CyberUi.mono_label(url, 9, DIM))
	var divider := ColorRect.new()
	divider.color = LINE
	divider.custom_minimum_size = Vector2(0, 1)
	_page_box.add_child(divider)
	if blocks.is_empty():
		_page_box.add_child(Ui.label("This page has no readable content.", 11, DIM))
		return
	for block in blocks:
		_page_box.add_child(_block(block))

# --- Interactive pages ---------------------------------------------------
# A lure and an exposed console are places the player does something, not
# pages they read. Each action writes to the simulated machine.
func _render_console() -> void:
	var page := OSState.web_page(_page_key)
	var site := OSState.web_site(String(page.get("site", "acme")))
	var url := "http://" + String(site.get("url", "")) + String(page.get("path", "/"))
	if _page_key == "acme/manager/html":
		url = "http://acme.example:8080/manager/html"
	if _page_key == "acme/script":
		url = "http://acme.example:8080/script"
	_address.text = url
	_remember_visit()
	_sync_nav()
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 8)
	_page_box.add_child(head)
	var title := Ui.label(String(page["title"]), 20, Ui.TEXT)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	head.add_child(title)
	head.add_child(Ui.pill(String(page["tag"]), Color("#ff9f6e")))
	_page_box.add_child(CyberUi.mono_label(url, 9, DIM))
	var divider := ColorRect.new()
	divider.color = LINE
	divider.custom_minimum_size = Vector2(0, 1)
	_page_box.add_child(divider)
	if _page_key == "acme/manager/html":
		_tomcat_page()
	elif _page_key == "acme/script":
		_jenkins_page()
	else:
		_lure_page()

func _note_block() -> void:
	if _console_note == "":
		return
	var n := Ui.label(_console_note, 10, Ui.TEXT)
	n.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_page_box.add_child(n)

func _tomcat_page() -> void:
	var card := CyberUi.card(LINE)
	var v := CyberUi.inner(card, 14)
	v.add_child(Ui.label("Manager sign-in", 13, Ui.TEXT))
	v.add_child(Ui.label("Restricted to roles manager-gui and manager-script.", 9, DIM))
	var form := HBoxContainer.new()
	form.add_theme_constant_override("separation", 6)
	v.add_child(form)
	var user := LineEdit.new()
	user.placeholder_text = "Username"
	user.text = _tomcat_user
	user.custom_minimum_size = Vector2(150, 30)
	form.add_child(user)
	var secret := LineEdit.new()
	secret.placeholder_text = "Password"
	secret.secret = true
	secret.text = _tomcat_secret
	secret.custom_minimum_size = Vector2(150, 30)
	form.add_child(secret)
	var button := CyberUi.action_button("Sign in", Ui.ACCENT)
	button.pressed.connect(_tomcat_login.bind(user, secret))
	form.add_child(button)
	_page_box.add_child(card)
	_note_block()
	_page_box.add_child(Ui.label("Server info  Apache Tomcat/10.1.24  ·  JVM 21.0.4  ·  apps: manager, ROOT, booking", 9, DIM))

func _tomcat_login(user: LineEdit, secret: LineEdit) -> void:
	_tomcat_user = user.text
	_tomcat_secret = secret.text
	OSState.record_traffic(OSState.local_ip, "10.20.4.31", "HTTP", "GET /manager/html · Basic " + _tomcat_user + ":***", 0, 8080)
	if _tomcat_user == "admin" and _tomcat_secret == "changeme":
		_console_note = "Signed in as admin with the default password. The manager can deploy a WAR file, which runs code as the service account."
		OSState.log_event("Application", 4001, "Warning", "acme-app-01", "Tomcat manager accepted the default credentials for admin (manager-gui).", true)
		OSState.collect_evidence("t5", 0, "finding", "Default credentials on 10.20.4.31", "admin:changeme accepted by the Tomcat manager at /manager/html.", "Browser")
	else:
		_console_note = "401 Unauthorized · that login was refused."
		OSState.log_event("Application", 4002, "Information", "acme-app-01", "Tomcat manager refused a sign-in for " + (_tomcat_user if _tomcat_user != "" else "an empty user") + ".")
	_render()

func _jenkins_page() -> void:
	var card := CyberUi.card(LINE)
	var v := CyberUi.inner(card, 14)
	v.add_child(Ui.label("Jenkins 2.452 · security disabled", 13, Ui.TEXT))
	v.add_child(Ui.label("Anyone who can reach this page can run Groovy on the controller.", 10, DIM))
	var script := TextEdit.new()
	script.text = "println 'whoami'"
	script.custom_minimum_size = Vector2(0, 84)
	script.add_theme_font_override("font", Ui.mono())
	script.add_theme_font_size_override("font_size", 11)
	v.add_child(script)
	var button := CyberUi.action_button("Run script", Ui.DANGER)
	button.pressed.connect(_jenkins_run.bind(script))
	v.add_child(button)
	_page_box.add_child(card)
	_note_block()
	if _console_output != "":
		var out := CyberUi.card(LINE)
		var ov := CyberUi.inner(out, 12)
		ov.add_child(Ui.label("Console output", 9, DIM))
		ov.add_child(CyberUi.mono_label(_console_output, 10, Color("#9fe3c0")))
		_page_box.add_child(out)

func _jenkins_run(script: TextEdit) -> void:
	var text := script.text.strip_edges()
	_console_output = "jenkins@acme-ci-01:~$ " + text + "\n"
	if text.contains("whoami"):
		_console_output += "jenkins\n"
	elif text.contains("id"):
		_console_output += "uid=998(jenkins) gid=998(jenkins) groups=998(jenkins),27(sudo)\n"
	elif text.contains("cat") or text.contains("sh"):
		_console_output += "Command accepted; the controller returns no output for this script.\n"
	else:
		_console_output += "Result: true\n"
	OSState.record_traffic(OSState.local_ip, "10.20.4.35", "HTTP", "POST /scriptText · Groovy console", 0, 8080)
	OSState.collect_evidence("t4", 1, "finding", "Unauthenticated Jenkins console", "Groovy ran on acme-ci-01 as the jenkins account without authentication.", "Browser")
	OSState.log_event("Application", 4003, "Critical", "acme-ci-01", "Groovy was executed through the unauthenticated Jenkins script console.", true)
	_render()

func _lure_page() -> void:
	var card := CyberUi.card(LINE)
	var v := CyberUi.inner(card, 14)
	v.add_child(Ui.label("Sign in to view invoice #88213", 13, Ui.TEXT))
	v.add_child(Ui.label("This domain is not an ACME property. Credentials typed here are harvested.", 9, Color("#ff6b6b")))
	var form := HBoxContainer.new()
	form.add_theme_constant_override("separation", 6)
	v.add_child(form)
	var user := LineEdit.new()
	user.placeholder_text = "Email"
	user.custom_minimum_size = Vector2(180, 30)
	form.add_child(user)
	var button := CyberUi.action_button("Sign in", Color("#ff6b6b"))
	button.pressed.connect(_lure_submit.bind(user))
	form.add_child(button)
	_page_box.add_child(card)
	_note_block()

func _lure_submit(user: LineEdit) -> void:
	var who := user.text.strip_edges()
	_console_note = "The page accepted the form and posted it to update-checker.example. Nothing is shown back, which is what a credential harvester does."
	OSState.log_event("Proxy", 7001, "Warning", OSState.machine_name, "HTTP POST to acme-invoices.example from " + (who if who != "" else OSState.email) + " carried a password field.", true)
	OSState.record_traffic(OSState.local_ip, "185.220.101.45", "TLS", "Client Hello (SNI: update-checker.example)", 0, 443)
	_render()

func _remember_visit() -> void:
	if _visited.is_empty() or String(_visited[0]) != _page_key:
		_visited.push_front(_page_key)
		if _visited.size() > 12:
			_visited.pop_back()
		OSState.note_activity(0.4, 1.0, 6.0, "browser")
	# The forensics view reads the state's list, not this window's list, so a
	# page opened in any browser window is on the record.
	OSState.note_web_visit(_page_key)

func _sync_nav() -> void:
	_back_button.disabled = _history.is_empty()
	_forward_button.disabled = _future.is_empty()

# The tags a saved page actually uses are turned into the same blocks the web
# renderer already draws: headings, paragraphs and list items.
func _parse_local_html(html: String) -> Dictionary:
	var body := html
	body = _drop_element(body, "script")
	body = _drop_element(body, "style")
	var title := ""
	var open_at := body.find("<title>")
	if open_at >= 0:
		var close_at := body.find("</title>", open_at)
		if close_at > open_at:
			title = _plain_text(body.substr(open_at + 7, close_at - open_at - 7))
	body = _drop_element(body, "title")
	body = _drop_element(body, "head")
	var blocks: Array = []
	var kind := "p"
	var buffer := ""
	var i := 0
	while i < body.length():
		var lt := body.find("<", i)
		if lt < 0:
			buffer += body.substr(i)
			break
		buffer += body.substr(i, lt - i)
		var gt := body.find(">", lt)
		if gt < 0:
			break
		var tag := body.substr(lt + 1, gt - lt - 1).strip_edges()
		i = gt + 1
		if tag == "" or tag.begins_with("!") or tag.begins_with("?"):
			continue
		var closing := tag.begins_with("/")
		var name := tag.trim_prefix("/").split(" ")[0].trim_suffix("/").to_lower()
		match name:
			"h1", "h2", "h3", "h4", "h5":
				_push_block(blocks, buffer, kind)
				buffer = ""
				kind = "p" if closing else "h"
			"li":
				_push_block(blocks, buffer, kind if not closing else "li")
				buffer = ""
				kind = "p" if closing else "li"
			"p", "div", "br", "tr", "td", "section", "article", "header", "footer", "ul", "ol", "body":
				_push_block(blocks, buffer, kind)
				buffer = ""
				kind = "p"
	_push_block(blocks, buffer, kind)
	return {"title": title, "blocks": blocks}

func _push_block(blocks: Array, raw: String, kind: String) -> void:
	var text := _plain_text(raw)
	if text == "":
		return
	blocks.append({"t": kind, "text": text})

func _plain_text(raw: String) -> String:
	var out := raw.replace("&nbsp;", " ").replace("&amp;", "&").replace("&lt;", "<").replace("&gt;", ">").replace("&quot;", "\"").replace("&#39;", "'")
	out = out.replace("\n", " ").replace("\t", " ").replace("\r", " ")
	while out.contains("  "):
		out = out.replace("  ", " ")
	return out.strip_edges()

func _drop_element(body: String, tag: String) -> String:
	var re := RegEx.new()
	if re.compile("(?is)<" + tag + "[^>]*>.*?</" + tag + ">") != OK:
		return body
	return re.sub(body, "", true)

func _block(block: Dictionary) -> Control:
	match String(block["t"]):
		"h":
			var h := Ui.label(String(block["text"]), 16, Ui.TEXT)
			h.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			return h
		"li":
			var row := HBoxContainer.new()
			row.add_theme_constant_override("separation", 8)
			var dot := UiIcon.new("dot", 6, Ui.ACCENT)
			dot.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			row.add_child(dot)
			var l := Ui.label(String(block["text"]), 11, Ui.TEXT_DIM)
			l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			row.add_child(l)
			return row
		"kv":
			var row := HBoxContainer.new()
			row.add_theme_constant_override("separation", 10)
			var k := Ui.label(String(block["k"]), 10, Ui.TEXT_FAINT)
			k.custom_minimum_size = Vector2(160, 0)
			row.add_child(k)
			var value := Ui.label(String(block["v"]), 10, Ui.TEXT)
			value.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			row.add_child(value)
			return row
		"code":
			var p := PanelContainer.new()
			p.add_theme_stylebox_override("panel", Ui.box(Color("#060b15"), 8, LINE))
			var m := MarginContainer.new()
			m.add_theme_constant_override("margin_left", 12)
			m.add_theme_constant_override("margin_right", 12)
			m.add_theme_constant_override("margin_top", 8)
			m.add_theme_constant_override("margin_bottom", 8)
			p.add_child(m)
			m.add_child(CyberUi.mono_label(String(block["text"]), 10, Color("#9fe3c0")))
			return p
	var body := Ui.label(String(block.get("text", "")), 11, DIM)
	body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return body

func _study_card(id: String) -> Control:
	var p := CyberUi.card(LINE)
	var v := CyberUi.inner(p, 12)
	var topic: Dictionary = OSState.study_topics.get(id, {})
	var studied := bool(topic.get("studied", false))
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 8)
	v.add_child(head)
	var title := Ui.label("Professional development", 11, Ui.TEXT)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(title)
	head.add_child(Ui.pill(String(topic.get("area", "Knowledge base")), Color("#b197fc")))
	if studied:
		v.add_child(Ui.label("Studied and recorded against your career record.", 10, Ui.OK))
	else:
		v.add_child(Ui.label("Studying this article records it on your career record and opens the related certification exams.", 10, DIM))
		var button := CyberUi.action_button("Study this article", Ui.OK)
		button.custom_minimum_size = Vector2(150, 28)
		button.pressed.connect(_study.bind(id))
		v.add_child(button)
	return p

func _study(id: String) -> void:
	OSState.study_topic(id)
	_render()

func _page_exists(key: String) -> bool:
	if key.begins_with(FILE_PREFIX):
		return not OSState.resolve(key.trim_prefix(FILE_PREFIX)).is_empty()
	return not OSState.web_page(key).is_empty()

func _toggle_inspector() -> void:
	_inspector = not _inspector
	_render()

# The body of the inspector: request line, headers, cookies, the response the
# simulated site returns, and a header the player can change and replay.
func _render_inspector() -> void:
	var page := OSState.web_page(_page_key)
	var site := OSState.web_site(String(page.get("site", "")))
	var host := String(site.get("url", "local"))
	var path := String(page.get("path", "/"))
	var url := "http://" + host + path
	_address.text = url
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 8)
	_page_box.add_child(head)
	var title := Ui.label("Request inspector", 20, Ui.TEXT)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(title)
	head.add_child(Ui.pill("Proxy", Color("#ffc65c")))
	_page_box.add_child(CyberUi.mono_label(url, 9, DIM))
	var request := CyberUi.card(LINE)
	var rv := CyberUi.inner(request, 12)
	rv.add_child(Ui.label("Request", 10, DIM))
	rv.add_child(CyberUi.mono_label("GET " + path + " HTTP/1.1\nHost: " + host + "\nUser-Agent: VANTA-Edge/120\nAccept: text/html,application/xhtml+xml\nAccept-Language: en-GB\nCookie: vanta_session=" + OSState.session_user() + "; theme=" + ("hc" if OSState.high_contrast else "dark") + "\n" + _reply_header + "\n", 10, Color("#9fe3c0")))
	_page_box.add_child(request)
	var response := CyberUi.card(LINE)
	var sv := CyberUi.inner(response, 12)
	sv.add_child(Ui.label("Response", 10, DIM))
	var body := ""
	for block in page.get("blocks", []):
		body += String((block as Dictionary).get("text", (block as Dictionary).get("v", ""))) + "\n"
	if body == "":
		body = "(no body)"
	sv.add_child(CyberUi.mono_label("HTTP/1.1 200 OK\nServer: " + host + "\nContent-Type: text/html; charset=utf-8\nContent-Length: " + str(body.length()) + "\nSet-Cookie: vanta_session=active; HttpOnly\nX-Frame-Options: DENY\n\n" + body.substr(0, 700), 10, Color("#9fe3c0")))
	_page_box.add_child(response)
	var replay := CyberUi.card(LINE)
	var pv := CyberUi.inner(replay, 12)
	pv.add_child(Ui.label("Replay with a changed header", 10, DIM))
	var field := LineEdit.new()
	field.text = _reply_header
	field.custom_minimum_size = Vector2(0, 30)
	field.add_theme_font_override("font", Ui.mono())
	field.add_theme_font_size_override("font_size", 10)
	pv.add_child(field)
	var send := CyberUi.action_button("Send request", Color("#ffc65c"))
	send.pressed.connect(_replay.bind(field, url))
	pv.add_child(send)
	_page_box.add_child(replay)

# Replaying writes a real request to the capture, so the packets and the proxy
# log agree about what the player sent.
func _replay(field: LineEdit, url: String):
	_reply_header = field.text.strip_edges()
	var page := OSState.web_page(_page_key)
	var site := OSState.web_site(String(page.get("site", "")))
	var host := String(site.get("url", ""))
	OSState.record_traffic(OSState.local_ip, host, "HTTP", "GET " + String(page.get("path", "/")) + " · " + _reply_header, 0, 80)
	OSState.log_event("Proxy", 7002, "Information", OSState.machine_name, "Replayed a request to " + url + " with the header " + _reply_header + ".")
	OSState.notify("Request sent · the header is in the proxy log.")
	_render()

func _navigate(key: String) -> void:
	if key == "" or key == _page_key:
		return
	_inspector = false
	_console_note = ""
	_console_output = ""
	if _page_exists(_page_key):
		_history.append(_page_key)
	_future.clear()
	_page_key = key
	_render()

func _go_back() -> void:
	if _history.is_empty():
		return
	_future.push_front(_page_key)
	_page_key = String(_history.pop_back())
	_render()

func _go_forward() -> void:
	if _future.is_empty():
		return
	_history.append(_page_key)
	_page_key = String(_future.pop_front())
	_render()

func _go_home() -> void:
	_navigate("acme/home")

func _on_address(text: String) -> void:
	var raw := text.strip_edges().replace(":8080", "").replace(":8090", "")
	var local := ""
	if raw.begins_with(FILE_PREFIX):
		local = raw.trim_prefix(FILE_PREFIX)
	elif raw.begins_with("/"):
		local = raw
	elif raw.get_extension().to_lower() == "html" or raw.get_extension().to_lower() == "htm":
		local = "/" + raw
	if local != "":
		if OSState.resolve(local).is_empty():
			OSState.notify("That file is no longer on disk.")
			return
		_navigate(FILE_PREFIX + local)
		return
	var key := OSState.web_resolve(raw)
	if key == "":
		var hits := OSState.web_search(raw)
		if hits.is_empty():
			OSState.notify("That address does not resolve and the search found nothing.")
			return
		_search_query = raw
		_search_results = hits
		_navigate("search:" + raw)
		return
	_navigate(key)

# A search is a page too: it lists the pages that carry the name, and every
# row opens the page it names.
func _render_search() -> void:
	_address.text = "search:" + _search_query
	_sync_nav()
	_status.text = "Search results · " + str(_search_results.size()) + " pages · " + _search_query
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 8)
	_page_box.add_child(head)
	var title := Ui.label("Results for " + _search_query, 20, Ui.TEXT)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	head.add_child(title)
	head.add_child(Ui.pill("Search", Ui.ACCENT))
	_page_box.add_child(Ui.label("%d pages mention this. Open each one and look for the same username or domain." % _search_results.size(), 10, DIM))
	for raw in _search_results:
		var hit: Dictionary = raw
		var card := CyberUi.card(LINE)
		var v := CyberUi.inner(card, 12)
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 8)
		v.add_child(row)
		var row_title := Ui.label(String(hit["title"]), 13, Ui.TEXT)
		row_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row_title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		row.add_child(row_title)
		row.add_child(Ui.pill(String(hit["tag"]), Ui.ACCENT))
		v.add_child(CyberUi.mono_label(String(hit["url"]), 9, DIM))
		var open := CyberUi.action_button("Open page", Ui.ACCENT)
		open.pressed.connect(_navigate.bind(String(hit["key"])))
		v.add_child(open)
		_page_box.add_child(card)

func _submit_address() -> void:
	if _address != null:
		_on_address(_address.text)
