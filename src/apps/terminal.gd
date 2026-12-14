class_name TerminalApp
extends Control

const HEAD := Color("#0b1220")
const PROMPT := Color("#5cd79a")
const ERR := Color("#ff8080")
const WARN := Color("#ffc25c")
const OUT := Color("#e6e9f0")
const FAINT := Color("#858c9b")
const PATH := Color("#6fb2ff")
const HASH := Color("#b197fc")

var cwd := "/"

var _remote_ip := ""
var _remote_user := ""
# sudo runs one command as root; the flag is set only around that call.
var _remote_elevated := false
var _remote_cwd := "/"

var _log: VBoxContainer
var _scroll: ScrollContainer
var _entry: LineEdit
# A command another app asked this shell to hold, ready to run.
var initial_input := ""
var _prompt_label: Label
var _history: Array = []
var _history_at := -1

# Tabs keep a local shell available while another is SSH'd into a host. Each
# tab owns its directory, remote session and history; the output is shared.
var _tabs: Array = [{"cwd": "/", "remote_ip": "", "remote_user": "", "remote_cwd": "/", "history": []}]
var _tab := 0
var _tab_row: HBoxContainer

const HELP := [
	["help", "Show this command list"],
	["explain <command>", "Explain what a command does and what it changes"],
	["cd <path>", "Change the working directory"],
	["pwd", "Print the working directory"],
	["ls [path]", "List a directory"],
	["cat <file>", "Print a file"],
	["echo <text>", "Print text (supports > and >>)"],
	["mkdir <path>", "Create a directory and any missing parents"],
	["touch <file>", "Create an empty file"],
	["rm <path>", "Delete a file or directory"],
	["mv <src> <dst>", "Move or rename an item"],
	["cp <src> <dst>", "Copy an item into a directory"],
	["tree [path]", "Show a directory tree"],
	["find <name>", "Search the tree below the current directory"],
			["findstr <text> [file]", "Filter piped text or search a file"],
		["base64 [-d|-e] <text>", "Decode or encode base64 (pipe friendly)"],
		["hex [-d|-e] <text>", "Decode or encode hex bytes"],
		["crack <file>", "Audit a user:hash dump against a short wordlist"],
	["open <path>", "Open a file or folder on the desktop"],
	["whoami", "Show the current user and group membership"],
	["reg query|set|delete", "Read and write registry values"],
	["hostname", "Show the machine name"],
	["ssh <user>@<host>", "Open a shell on a discovered machine"],
	["connect <host>", "Alias for ssh"],
	["ipconfig", "Show the network configuration"],
	["hosts [filter]", "List machines discovered on the network"],
	["nslookup <name>", "Resolve a hostname"],
	["net use|share|view", "Map a share, publish one or list the network"],
	["date", "Show the current date and time"],
	["env [name]", "Show environment variables"],
	["set <name>=<value>", "Set an environment variable"],
	["history", "Show the command history"],
	["ping <host>", "Probe a host"],
	["tasklist", "List running processes"],
	["taskkill /PID <pid>", "End an application process"],
	["notes [list|open <id>|new <title>]", "Work with the Notes app"],
	["calc <expression>", "Evaluate an expression with Calculator"],
	["photos [list|open <name>]", "Work with the Photos app"],
	["archive list|new|entries|extract|delete", "Manage ZIP archives (Archive Manager)"],
	["zip <folder> [name]", "Shortcut for archive new"],
	["unzip <file> [target]", "Shortcut for archive extract"],
	["exit", "Close this terminal"],
]

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	gui_input.connect(_on_root_input)
	var root := VBoxContainer.new()
	add_child(root)
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.add_theme_constant_override("separation", 0)
	root.add_child(_header())
	var body := MarginContainer.new()
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.add_theme_constant_override("margin_left", 14)
	body.add_theme_constant_override("margin_right", 10)
	body.add_theme_constant_override("margin_top", 10)
	body.add_theme_constant_override("margin_bottom", 10)
	root.add_child(body)
	var v := VBoxContainer.new()
	v.size_flags_vertical = Control.SIZE_EXPAND_FILL
	v.add_theme_constant_override("separation", 6)
	body.add_child(v)
	_scroll = ScrollContainer.new()
	_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_scroll.mouse_filter = Control.MOUSE_FILTER_PASS
	v.add_child(_scroll)
	_log = VBoxContainer.new()
	_log.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_log.add_theme_constant_override("separation", 2)
	_log.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_scroll.add_child(_log)
	v.add_child(_input_row())
	var drop := DropTarget.new()
	drop.setup("Drop a file to insert its path")
	drop.dropped.connect(_on_file_dropped)
	add_child(drop)
	_boot()
	if initial_input != "":
		_entry.text = initial_input
		_entry.caret_column = initial_input.length()
	_entry.call_deferred("grab_focus")

func _header() -> Control:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", Ui.box(HEAD, 0, Color(1, 1, 1, 0.05)))
	var m := MarginContainer.new()
	m.add_theme_constant_override("margin_left", 12)
	m.add_theme_constant_override("margin_right", 12)
	m.add_theme_constant_override("margin_top", 8)
	m.add_theme_constant_override("margin_bottom", 8)
	p.add_child(m)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 2)
	m.add_child(column)
	_tab_row = HBoxContainer.new()
	_tab_row.add_theme_constant_override("separation", 4)
	column.add_child(_tab_row)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	column.add_child(row)
	row.add_child(UiIcon.new("terminal", 13, Ui.ACCENT))
	var l := Ui.label("PowerShell", 12, Ui.TEXT)
	l.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(l)
	var fill := Control.new()
	fill.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	fill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(fill)
	row.add_child(Ui.label("VANTA\\" + OSState.username, 10, FAINT))
	if _tab_row != null:
		_refresh_tabs()
	return p

func _input_row() -> Control:
	# A terminal prompt is the tail of the output buffer, not a boxed web-chat
	# input: no capsule, just a hairline above the active line.
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 4)
	var rule := ColorRect.new()
	rule.color = Color(1, 1, 1, 0.06)
	rule.custom_minimum_size = Vector2(0, 1)
	column.add_child(rule)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	column.add_child(row)
	_prompt_label = Ui.label(_prompt_text(), 12, PROMPT)
	_prompt_label.add_theme_font_override("font", Ui.mono())
	_prompt_label.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(_prompt_label)
	_entry = LineEdit.new()
	_entry.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_entry.add_theme_font_override("font", Ui.mono())
	_entry.add_theme_font_size_override("font_size", 12)
	_entry.add_theme_color_override("font_color", OUT)
	_entry.add_theme_color_override("caret_color", Ui.ACCENT)
	_entry.add_theme_constant_override("caret_width", 2)
	_entry.add_theme_stylebox_override("normal", StyleBoxEmpty.new())
	_entry.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	_entry.text_submitted.connect(_on_submit)
	_entry.gui_input.connect(_on_input_key)
	row.add_child(_entry)
	return column

func _refresh_tabs() -> void:
	if _tab_row == null:
		return
	for c in _tab_row.get_children():
		_tab_row.remove_child(c)
		c.queue_free()
	for i in range(_tabs.size()):
		var entry: Dictionary = _tabs[i]
		var remote := String(entry["remote_ip"])
		var label_text := "Shell " + str(i + 1)
		if remote != "":
			label_text = String(OSState.host_by_ip(remote).get("hostname", remote))
		var b := Ui.flat_button(label_text, 10)
		b.focus_mode = Control.FOCUS_NONE
		b.tooltip_text = "Local shell" if remote == "" else "Remote shell on " + remote
		b.add_theme_color_override("font_color", Ui.ACCENT if i == _tab else FAINT)
		b.add_theme_stylebox_override("normal", Ui.box(Color(Ui.ACCENT.r, Ui.ACCENT.g, Ui.ACCENT.b, 0.14) if i == _tab else Color(0, 0, 0, 0), 5))
		b.pressed.connect(_switch_tab.bind(i))
		_tab_row.add_child(b)
	var add := Ui.flat_button("+", 11)
	add.focus_mode = Control.FOCUS_NONE
	add.tooltip_text = "Open another shell tab"
	add.pressed.connect(_new_tab)
	_tab_row.add_child(add)

func _store_tab() -> void:
	_tabs[_tab] = {"cwd": cwd, "remote_ip": _remote_ip, "remote_user": _remote_user, "remote_cwd": _remote_cwd, "history": _history.duplicate()}

func _switch_tab(index: int) -> void:
	if index == _tab or index < 0 or index >= _tabs.size():
		return
	_store_tab()
	_tab = index
	var entry: Dictionary = _tabs[_tab]
	cwd = String(entry["cwd"])
	_remote_ip = String(entry["remote_ip"])
	_remote_user = String(entry["remote_user"])
	_remote_cwd = String(entry["remote_cwd"])
	_history = (entry["history"] as Array).duplicate()
	_history_at = _history.size()
	_clear_log()
	_update_prompt()
	_refresh_tabs()
	_emit_text("Shell " + str(_tab + 1) + (" · local" if _remote_ip == "" else " · remote on " + _remote_ip), FAINT)
	_emit_text("", FAINT)
	_scroll_to_end()
	_entry.grab_focus()

func _new_tab() -> void:
	if _tabs.size() >= 4:
		OSState.notify("Four shell tabs are open. Close one before opening another.")
		return
	_store_tab()
	_tabs.append({"cwd": "/", "remote_ip": "", "remote_user": "", "remote_cwd": "/", "history": []})
	_switch_tab(_tabs.size() - 1)

func _boot() -> void:
	if _history.is_empty() and not OSState.terminal_history.is_empty():
		_history = OSState.terminal_history.duplicate()
		_history_at = _history.size()
	_emit_text("Windows PowerShell", FAINT)
	_emit_text("Copyright (C) VANTA Corporation. All rights reserved.", FAINT)
	_emit_text("", FAINT)
	_emit_text("Session started on " + OSState.machine_name + " · " + OSState.user_role, FAINT)
	_emit_text("Type 'help' to see the commands this shell supports.", FAINT)
	_emit_text("", FAINT)

func _on_root_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		_entry.grab_focus()

func _on_input_key(event: InputEvent) -> void:
	if not (event is InputEventKey):
		return
	var key := event as InputEventKey
	if not key.pressed:
		return
	# Mechanical key feedback, quiet enough to sit under typing.
	if key.keycode != KEY_ENTER and key.unicode >= 32:
		Audio.play("click")
	match key.keycode:
		KEY_TAB:
			_entry.accept_event()
			_complete()
		KEY_UP:
			_entry.accept_event()
			_step_history(-1)
		KEY_DOWN:
			_entry.accept_event()
			_step_history(1)
		KEY_L:
			if key.ctrl_pressed:
				_entry.accept_event()
				_clear_log()

func _on_submit(text: String) -> void:
	_entry.clear()
	_write_command(text)
	var cmd := text.strip_edges()
	if cmd != "":
		_history.append(cmd)
		_history_at = _history.size()
		# History survives the window and the session, like a real shell's.
		OSState.terminal_history.append(cmd)
		while OSState.terminal_history.size() > 50:
			OSState.terminal_history.pop_front()
		_execute(cmd)
		OSState.induction_step("terminal")
	_update_prompt()
	_scroll_to_end()

func run(command: String) -> void:
	_on_submit(command)

func _on_file_dropped(path: String) -> void:
	if _entry == null or not is_instance_valid(_entry):
		return
	var insert := path
	if insert.contains(" "):
		insert = "\"" + insert + "\""
	_entry.text = insert
	_entry.caret_column = insert.length()
	_entry.grab_focus()

func _execute(line: String) -> void:
	var stages := line.split("|", true)
	var piped: Array = []
	for i in range(stages.size()):
		var seg := String(stages[i]).strip_edges()
		if seg == "":
			continue
		var redir := _redirect(seg)
		var result := _run(String(redir["cmd"]), piped)
		var err := String(result["err"])
		if err != "":
			_emit_text(err, ERR)
			# A bell is how a shell says no.
			Audio.play("bell")
			continue
		var out: Array = result["out"]
		var mode := String(redir["mode"])
		if mode != "":
			var remote := _remote_ip != ""
			var target := _remote_path(String(redir["path"])) if remote else _to_vfs(String(redir["path"]))
			var text := ""
			for l in out:
				text += String(l) + "\n"
			text = text.trim_suffix("\n")
			if mode == "append":
				var node := OSState.remote_resolve(_remote_ip, target) if remote else OSState.resolve(target)
				if not node.is_empty() and node["type"] == "file":
					var old := String(node["content"]).trim_suffix("\n")
					text = text if old == "" else old + "\n" + text
			var written := OSState.remote_write_file(_remote_ip, target, text, _remote_account()) if remote else OSState.write_file(target, text)
			if not written:
				_emit_text("Cannot write to '%s'." % (_remote_path(String(redir["path"])) if remote else _display(target)), ERR)
		elif i == stages.size() - 1:
			for l in out:
				_emit_text(String(l), OUT)
		piped = out

func _redirect(seg: String) -> Dictionary:
	var quote := false
	for i in range(seg.length()):
		var c := seg.substr(i, 1)
		if c == "\"":
			quote = not quote
			continue
		if not quote and c == ">":
			var append := false
			var start := i + 1
			if i + 1 < seg.length() and seg.substr(i + 1, 1) == ">":
				append = true
				start = i + 2
			return {"cmd": seg.substr(0, i).strip_edges(), "mode": "append" if append else "write", "path": seg.substr(start).strip_edges()}
	return {"cmd": seg, "mode": "", "path": ""}

func _run(stage: String, piped: Array) -> Dictionary:
	var tokens := _tokens(stage)
	if tokens.is_empty():
		return {"out": [], "err": ""}
	var name := String(tokens[0]).to_lower()
	var args: Array = []
	for i in range(1, tokens.size()):
		args.append(String(tokens[i]))
	if _remote_ip != "":
		return _run_remote(name, args, piped)
	match name:
		"help", "?":
			if not args.is_empty():
				return {"out": _explain_lines(String(args[0])), "err": ""}
			return {"out": _help_lines(), "err": ""}
		"explain", "man":
			return {"out": _explain_lines(String(args[0]) if not args.is_empty() else ""), "err": ""}
		"clear", "cls":
			_clear_log()
			return {"out": [], "err": ""}
		"pwd", "cd":
			if args.is_empty():
				return {"out": [_display(cwd)], "err": ""}
			return _cd(args)
		"ls", "dir", "gci", "get-childitem", "ll":
			return _ls(args)
		"cat", "type", "gc", "get-content":
			return _cat(args)
		"echo", "write-output":
			return _echo(args, piped)
		"mkdir", "md":
			return _mkdir(args)
		"touch", "ni":
			return _touch(args)
		"rm", "del", "erase", "remove-item":
			return _rm(args)
		"mv", "move", "ren", "rename", "move-item":
			return _mv(args)
		"cp", "copy", "copy-item":
			return _cp(args)
		"tree":
			return _tree(args)
		"find":
			return _find(args)
		"findstr", "grep", "select-string":
			return _findstr(args, piped)
		"open", "start", "invoke-item":
			return _open(args)
		"base64":
			return _base64(args, piped)
		"hex":
			return _hex(args, piped)
		"crack", "audit":
			return _crack(args)
		"whoami":
			var groups: Array = OSState.groups_for_account(OSState.session_user())
			return {"out": [OSState.domain + "\\" + OSState.session_user(), ("Administrator · " if OSState.is_admin_account(OSState.session_user()) else "Standard user · ") + ", ".join(PackedStringArray(groups))], "err": ""}
		"reg":
			return _reg(args)
		"hostname":
			return {"out": [OSState.machine_name], "err": ""}
		"ssh", "connect":
			return _ssh(args)
		"ipconfig":
			return {"out": _ipconfig(), "err": ""}
		"hosts":
			return _hosts(args)
		"nslookup", "resolve-dnsname":
			return _nslookup(args)
		"net":
			return _net(args)
		"date", "get-date":
			return {"out": [_date_text()], "err": ""}
		"env", "get-childitem-env":
			return _env(args)
		"set":
			return _set_var(args)
		"history", "h":
			return _history_lines()
		"ping", "test-connection":
			return _ping(args)
		"tasklist", "ps", "get-process":
			return {"out": _tasklist(), "err": ""}
		"taskkill", "stop-process":
			return _taskkill(args)
		"notes", "note":
			return _notes(args)
		"calc":
			return _calc(args)
		"photos", "pictures":
			return _photos(args)
		"archive":
			return _archive(args)
		"zip":
			return _archive(["new"] + args)
		"unzip":
			return _archive(["extract"] + args)
		"exit":
			_close_window()
			return {"out": [], "err": ""}
	return {"out": [], "err": "'%s' is not recognized as a command. Type 'help' for the supported list." % String(tokens[0])}

# Command explanations live in the learning catalog so the terminal and the
# Learning Guide cannot disagree about what a command does.
func _explain_lines(name: String) -> Array:
	if name.strip_edges() == "":
		var list: Array = ["Explain a command: explain <command>", ""]
		list.append("  " + ", ".join(PackedStringArray(LearningCatalog.command_names())))
		return list
	var text := LearningCatalog.command_help(name)
	if text == "":
		return ["No explanation for '" + name + "'. Type 'explain' to list the commands with one."]
	return ["explain " + name.to_lower(), "", text]

func _help_lines() -> Array:
	var out: Array = ["Supported commands:", ""]
	for row in HELP:
		out.append("  " + String(row[0]).rpad(26) + " " + String(row[1]))
	out.append("")
	out.append("Pipelines (|) and redirection (> or >>) are supported.")
	return out

func _cd(args: Array) -> Dictionary:
	var target := _to_vfs(String(args[0])) if args.size() > 0 else "/"
	var node := OSState.resolve(target)
	if node.is_empty():
		return {"out": [], "err": "Cannot find path '%s' because it does not exist." % _display(target)}
	if node["type"] != "folder":
		return {"out": [], "err": "'%s' is a file, not a directory." % _display(target)}
	cwd = target
	return {"out": [], "err": ""}

func _ls(args: Array) -> Dictionary:
	var target := cwd
	for a in args:
		var arg := String(a)
		if arg.begins_with("-"):
			continue
		target = _to_vfs(arg)
	var node := OSState.resolve(target)
	if node.is_empty():
		return {"out": [], "err": "Cannot find path '%s' because it does not exist." % _display(target)}
	if node["type"] != "folder":
		return _cat([String(node["path"])])
	var out: Array = ["", "    Directory: " + _display(target), "", "Mode   LastWriteTime        Length Name", "----   -------------        ------ ----"]
	var items := OSState.children_of(target)
	for item in items:
		var is_dir: bool = item["type"] == "folder"
		var mode := "d----" if is_dir else "-a---"
		var size := "" if is_dir else str(String(item["content"]).length())
		out.append("%s  %s  %6s  %s" % [mode, _stamp(), size, String(item["name"])])
	if items.is_empty():
		out.append("")
	out.append("")
	return {"out": out, "err": ""}

func _cat(args: Array) -> Dictionary:
	if args.is_empty():
		return {"out": [], "err": "cat: a file path is required."}
	var path := _to_vfs(String(args[0]))
	var node := OSState.resolve(path)
	if node.is_empty():
		return {"out": [], "err": "Cannot find path '%s' because it does not exist." % _display(path)}
	if node["type"] != "file":
		return {"out": [], "err": "'%s' is a directory." % _display(path)}
	var text := OSState.read_file(path)
	var denial := OSState.consume_denial()
	if denial != "":
		return {"out": [], "err": denial}
	return {"out": _lines_of(text), "err": ""}

# A decoder turns the base64 in the packet capture and the encoded PowerShell
# in the event log from flavour text into something a player can read.
func _base64(args: Array, piped: Array) -> Dictionary:
	var mode := "decode"
	var parts: Array = []
	for a in args:
		var arg := String(a)
		if arg == "-d" or arg == "--decode":
			mode = "decode"
			continue
		if arg == "-e" or arg == "--encode":
			mode = "encode"
			continue
		parts.append(arg)
	var text := " ".join(PackedStringArray(parts))
	if text == "":
		text = "\n".join(PackedStringArray(piped))
	if text == "":
		return {"out": ["Usage: base64 [-d|-e] <text>", "  -d decodes, -e encodes. Piped text works: cat file | base64 -d"], "err": ""}
	if mode == "encode":
		return {"out": [Marshalls.utf8_to_base64(text)], "err": ""}
	var decoded := Marshalls.base64_to_utf8(text)
	if decoded == "":
		return {"out": [], "err": "base64: the input is not valid base64."}
	return {"out": _lines_of(decoded), "err": ""}

func _hex(args: Array, piped: Array) -> Dictionary:
	var mode := "decode"
	var parts: Array = []
	for a in args:
		var arg := String(a)
		if arg == "-d" or arg == "--decode":
			mode = "decode"
			continue
		if arg == "-e" or arg == "--encode":
			mode = "encode"
			continue
		parts.append(arg)
	var text := " ".join(PackedStringArray(parts))
	if text == "":
		text = "\n".join(PackedStringArray(piped))
	if text == "":
		return {"out": ["Usage: hex [-d|-e] <text>"], "err": ""}
	if mode == "encode":
		return {"out": [text.to_utf8_buffer().hex_encode()], "err": ""}
	var clean := text.replace(" ", "").replace("\n", "").replace("0x", "")
	if clean.length() % 2 != 0:
		return {"out": [], "err": "hex: the input has an odd number of digits."}
	var bytes := PackedByteArray()
	for i in range(0, clean.length(), 2):
		var pair := clean.substr(i, 2)
		if not pair.is_valid_hex_number():
			return {"out": [], "err": "hex: '%s' is not a hex pair." % pair}
		bytes.append(pair.hex_to_int())
	return {"out": _lines_of(bytes.get_string_from_utf8()), "err": ""}

func _crack(args: Array) -> Dictionary:
	if args.is_empty():
		return {"out": ["Usage: crack <file>", "Tries a short wordlist against MD5, SHA-1 and SHA-256 hashes in user:hash lines."], "err": ""}
	var path := _to_vfs(String(args[0]))
	var node := OSState.resolve(path)
	if node.is_empty() or node["type"] != "file":
		return {"out": [], "err": "crack: cannot read '%s'." % _display(path)}
	var found: Array = []
	var recovered: Array = []
	var tried := 0
	for line in String(node["content"]).split("\n"):
		var text := String(line).strip_edges()
		if text == "" or text.begins_with("#"):
			continue
		var parts := text.split(":", true)
		var label := String(parts[0]) if parts.size() > 1 else "hash"
		var digest := String(parts[1]) if parts.size() > 1 else text
		tried += 1
		var word := OSState.crack_digest(digest)
		if word != "":
			found.append("%-12s %s  recovered: %s" % [label, digest.substr(0, 12) + "…", word])
			recovered.append(label)
	if found.is_empty():
		return {"out": ["Tried %d hash(es) against %d words. No match." % [tried, OSState.CRACK_WORDS.size()]], "err": ""}
	OSState.log_event("Security", 1102, "Warning", OSState.machine_name, "Password audit recovered " + str(recovered.size()) + " weak secret(s) from " + path + ".")
	OSState.collect_evidence("t5", 0, "finding", "Weak passwords in the application dump", "Recovered " + ", ".join(PackedStringArray(recovered)) + " from " + path + ".", "Terminal")
	var out: Array = ["Password audit · " + str(tried) + " hash(es), " + str(found.size()) + " recovered", ""]
	out.append_array(found)
	return {"out": out, "err": ""}

func _reg(args: Array) -> Dictionary:
	if args.is_empty():
		return {"out": ["reg query <key>", "reg set <key> <name> <data> [String|DWORD]", "reg delete <key> <name>"], "err": ""}
	var action := String(args[0]).to_lower()
	if action == "query":
		if args.size() < 2:
			return {"out": [], "err": "reg query needs a key path."}
		var key := String(args[1])
		var values := OSState.registry_values(key)
		if values.is_empty():
			return {"out": [], "err": "The registry key '%s' was not found." % key}
		var out: Array = ["", key, ""]
		var names: Array = values.keys()
		names.sort()
		for raw in names:
			var entry: Dictionary = values[raw]
			out.append("    %s    %s    %s" % [String(raw), String(entry.get("type", "String")), String(entry.get("data", ""))])
		out.append("")
		return {"out": out, "err": ""}
	if action == "set":
		if args.size() < 4:
			return {"out": [], "err": "reg set needs a key, a value name and data."}
		var kind := String(args[4]) if args.size() > 4 else "String"
		var error := OSState.registry_set(String(args[1]), String(args[2]), kind, String(args[3]))
		if error != "":
			return {"out": [], "err": error}
		return {"out": ["The operation completed successfully."], "err": ""}
	if action == "delete":
		if args.size() < 3:
			return {"out": [], "err": "reg delete needs a key and a value name."}
		var error := OSState.registry_delete(String(args[1]), String(args[2]))
		if error != "":
			return {"out": [], "err": error}
		return {"out": ["The operation completed successfully."], "err": ""}
	return {"out": [], "err": "reg: unknown action '%s'." % action}

func _echo(args: Array, piped: Array) -> Dictionary:
	if args.is_empty():
		return {"out": piped.duplicate(), "err": ""}
	var text := ""
	for i in range(args.size()):
		if i > 0:
			text += " "
		text += String(args[i])
	return {"out": [text], "err": ""}

func _mkdir(args: Array) -> Dictionary:
	if args.is_empty():
		return {"out": [], "err": "mkdir: a path is required."}
	for a in args:
		var path := _to_vfs(String(a))
		if not OSState.resolve(path).is_empty():
			return {"out": [], "err": "An item named '%s' already exists." % _display(path)}
		if not _ensure_dir(path):
			return {"out": [], "err": OSState.consume_denial() if OSState.last_denial != "" else "Cannot create '%s'." % _display(path)}
	return {"out": [], "err": ""}

func _touch(args: Array) -> Dictionary:
	if args.is_empty():
		return {"out": [], "err": "touch: a file path is required."}
	for a in args:
		var path := _to_vfs(String(a))
		if String(path).ends_with("/"):
			return {"out": [], "err": "Path '%s' looks like a directory." % _display(path)}
		var node := OSState.resolve(path)
		if not node.is_empty():
			if node["type"] == "folder":
				return {"out": [], "err": "'%s' is a directory." % _display(path)}
			continue
		if not OSState.write_file(path, ""):
			return {"out": [], "err": OSState.consume_denial() if OSState.last_denial != "" else "Cannot create '%s'." % _display(path)}
	return {"out": [], "err": ""}

func _rm(args: Array) -> Dictionary:
	if args.is_empty():
		return {"out": [], "err": "rm: a path is required."}
	for a in args:
		var path := _to_vfs(String(a))
		var node := OSState.resolve(path)
		if node.is_empty():
			return {"out": [], "err": "Cannot find path '%s' because it does not exist." % _display(path)}
		if path == "/":
			return {"out": [], "err": "Refusing to delete the root of the file system."}
		if not OSState.delete_item(path):
			return {"out": [], "err": OSState.consume_denial() if OSState.last_denial != "" else "Cannot delete '%s'." % _display(path)}
	return {"out": [], "err": ""}

func _mv(args: Array) -> Dictionary:
	if args.size() < 2:
		return {"out": [], "err": "mv: usage: mv <source> <destination>"}
	var src := _to_vfs(String(args[0]))
	var node := OSState.resolve(src)
	if node.is_empty():
		return {"out": [], "err": "Cannot find path '%s' because it does not exist." % _display(src)}
	var raw := String(args[1])
	var dest_folder := _to_vfs(raw)
	var dest_node := OSState.resolve(dest_folder)
	var target := dest_folder
	if not dest_node.is_empty() and dest_node["type"] == "folder":
		target = (dest_folder if dest_folder == "/" else dest_folder + "/") + String(node["name"])
	elif raw.ends_with("/") or raw.ends_with("\\"):
		return {"out": [], "err": "Cannot find path '%s' because it does not exist." % _display(dest_folder)}
	if target == src:
		return {"out": [], "err": ""}
	var existing := OSState.resolve(target)
	if not existing.is_empty():
		return {"out": [], "err": "An item named '%s' already exists." % _display(target)}
	if not OSState.move_item(src, target):
		return {"out": [], "err": OSState.consume_denial() if OSState.last_denial != "" else "Cannot move '%s'." % _display(src)}
	return {"out": [], "err": ""}

func _cp(args: Array) -> Dictionary:
	if args.size() < 2:
		return {"out": [], "err": "cp: usage: cp <source> <destination directory>"}
	var src := _to_vfs(String(args[0]))
	var node := OSState.resolve(src)
	if node.is_empty():
		return {"out": [], "err": "Cannot find path '%s' because it does not exist." % _display(src)}
	var dest := _to_vfs(String(args[1]))
	var dest_node := OSState.resolve(dest)
	if dest_node.is_empty() or dest_node["type"] != "folder":
		return {"out": [], "err": "Destination '%s' is not a directory." % _display(dest)}
	if not OSState.copy_item(src, dest):
		return {"out": [], "err": OSState.consume_denial() if OSState.last_denial != "" else "Cannot copy '%s'." % _display(src)}
	return {"out": [], "err": ""}

func _tree(args: Array) -> Dictionary:
	var target := cwd
	if args.size() > 0:
		target = _to_vfs(String(args[0]))
	var node := OSState.resolve(target)
	if node.is_empty():
		return {"out": [], "err": "Cannot find path '%s' because it does not exist." % _display(target)}
	var out: Array = [_display(target)]
	_tree_into(out, target, 0)
	return {"out": out, "err": ""}

func _tree_into(out: Array, path: String, depth: int) -> void:
	for item in OSState.children_of(path):
		var pad := "    ".repeat(depth)
		if item["type"] == "folder":
			out.append(pad + "+-- " + String(item["name"]))
			_tree_into(out, String(item["path"]), depth + 1)
		else:
			out.append(pad + "|-- " + String(item["name"]))

func _find(args: Array) -> Dictionary:
	if args.is_empty():
		return {"out": [], "err": "find: a name fragment is required."}
	var needle := String(args[0]).to_lower()
	var out: Array = []
	_find_into(out, cwd, needle)
	if out.is_empty():
		out.append("No items matching '%s' below %s." % [needle, _display(cwd)])
	return {"out": out, "err": ""}

func _find_into(out: Array, path: String, needle: String) -> void:
	for item in OSState.children_of(path):
		if String(item["name"]).to_lower().contains(needle):
			out.append(_display(String(item["path"])))
		if item["type"] == "folder":
			_find_into(out, String(item["path"]), needle)

func _findstr(args: Array, piped: Array) -> Dictionary:
	if args.is_empty():
		return {"out": [], "err": "findstr: a search text is required."}
	var needle := String(args[0]).to_lower()
	var lines: Array = piped
	if args.size() > 1:
		var node := OSState.resolve(_to_vfs(String(args[1])))
		if node.is_empty() or node["type"] != "file":
			return {"out": [], "err": "Cannot find file '%s'." % _display(_to_vfs(String(args[1])))}
		lines = _lines_of(String(node["content"]))
	var out: Array = []
	for l in lines:
		if String(l).to_lower().contains(needle):
			out.append(String(l))
	return {"out": out, "err": ""}

func _open(args: Array) -> Dictionary:
	if args.is_empty():
		return {"out": [], "err": "open: a path is required."}
	var path := _to_vfs(String(args[0]))
	var node := OSState.resolve(path)
	if node.is_empty():
		return {"out": [], "err": "Cannot find path '%s' because it does not exist." % _display(path)}
	var layer = get_tree().get_first_node_in_group("window_layer")
	if layer == null:
		return {"out": [], "err": "No desktop is available."}
	if node["type"] == "folder":
		layer.open("explorer", {"path": path})
	else:
		layer.open("viewer", {"path": path})
	return {"out": [], "err": ""}

func _ipconfig() -> Array:
	return [
		"",
		"Windows IP Configuration",
		"",
		"Ethernet adapter Ethernet:",
		"",
		"   Connection-specific DNS Suffix  . : " + OSState.domain,
		"   IPv4 Address. . . . . . . . . . . : " + OSState.local_ip,
		"   Subnet Mask . . . . . . . . . . . : " + OSState.subnet_mask,
		"   Default Gateway . . . . . . . . . : " + OSState.gateway,
		"",
		"   DNS Servers . . . . . . . . . . . : " + OSState.dns_servers.replace(", ", "\n                                       "),
		"",
	]

func _env(args: Array) -> Dictionary:
	var filter := String(args[0]).to_lower() if args.size() > 0 else ""
	var keys: Array = OSState.env_vars.keys()
	keys.sort()
	var out: Array = []
	for k in keys:
		if filter != "" and not String(k).to_lower().contains(filter):
			continue
		out.append("%s=%s" % [String(k), String(OSState.env_vars[k])])
	return {"out": out, "err": ""}

func _set_var(args: Array) -> Dictionary:
	if args.is_empty():
		return {"out": [], "err": "set: usage: set NAME=value"}
	var text := ""
	for i in range(args.size()):
		if i > 0:
			text += " "
		text += String(args[i])
	var idx := text.find("=")
	if idx <= 0:
		return {"out": [], "err": "set: usage: set NAME=value"}
	var key := text.substr(0, idx).strip_edges()
	OSState.env_vars[key] = text.substr(idx + 1)
	return {"out": [], "err": ""}

func _history_lines() -> Dictionary:
	var out: Array = []
	for i in range(_history.size()):
		out.append("%4d  %s" % [i + 1, String(_history[i])])
	if out.is_empty():
		out.append("No commands have been run yet.")
	return {"out": out, "err": ""}

func _ping(args: Array) -> Dictionary:
	if args.is_empty():
		return {"out": [], "err": "ping: a host is required."}
	var query := String(args[0])
	var target := OSState.resolve_host(query)
	if target.is_empty():
		var out: Array = ["", "Pinging %s with 32 bytes of data:" % query]
		for i in range(4):
			out.append("Request timed out.")
		out.append("")
		out.append("Ping statistics for %s:" % query)
		out.append("    Packets: Sent = 4, Received = 0, Lost = 4 (100% loss)")
		out.append("")
		return {"out": out, "err": ""}
	var ip := String(target["ip"])
	var name := String(target["hostname"])
	if OSState.is_host_isolated(name) or OSState.is_ip_blocked(ip):
		OSState.record_traffic(OSState.local_ip, ip, "ICMP", "Echo (ping) request · no reply (contained)", 0, 0, "")
		var lost: Array = ["", "Pinging %s [%s] with 32 bytes of data:" % [name, ip]]
		for i in range(4):
			lost.append("Request timed out.")
		lost.append("")
		lost.append("Ping statistics for %s:" % ip)
		lost.append("    Packets: Sent = 4, Received = 0, Lost = 4 (100% loss)")
		lost.append("")
		return {"out": lost, "err": ""}
	var base := int(target["latency"])
	var ttl := int(target["ttl"])
	# The command the player ran is the traffic Packet Analyzer sees.
	for seq in [1, 2]:
		OSState.record_traffic(OSState.local_ip, ip, "ICMP", "Echo (ping) request  id=0x0012, seq=%d/256, ttl=64" % seq, 0, 0, "")
		OSState.record_traffic(ip, OSState.local_ip, "ICMP", "Echo (ping) reply    id=0x0012, seq=%d/256, ttl=%d" % [seq, ttl], 0, 0, "")
	var out2: Array = ["", "Pinging %s [%s] with 32 bytes of data:" % [name, ip]]
	for step in [1, 2, 1, 3]:
		out2.append("Reply from %s: bytes=32 time=%dms TTL=%d" % [ip, base + int(step), ttl])
	out2.append("")
	out2.append("Ping statistics for %s:" % ip)
	out2.append("    Packets: Sent = 4, Received = 4, Lost = 0 (0% loss)")
	out2.append("")
	return {"out": out2, "err": ""}

func _hosts(args: Array) -> Dictionary:
	var filter := String(args[0]).to_lower() if args.size() > 0 else ""
	var out: Array = ["", "Discovered machines (VANTA discovery cache)", ""]
	out.append("%-13s %-16s %-23s %-24s %s" % ["IP", "HOSTNAME", "ROLE", "OS", "OPEN PORTS"])
	for h in OSState.hosts:
		var line := String(h["ip"]) + " " + String(h["hostname"]) + " " + String(h["role"]) + " " + String(h["os"])
		if filter != "" and not line.to_lower().contains(filter):
			continue
		out.append("%-13s %-16s %-23s %-24s %s" % [String(h["ip"]), String(h["hostname"]), String(h["role"]), String(h["os"]), OSState.port_summary(String(h["ip"]))])
	out.append("")
	return {"out": out, "err": ""}

# net is the shell's view of the domain: map a share, publish one, list what
# the file server offers. Mapping asks the same permission engine Explorer uses.
func _net(args: Array) -> Dictionary:
	if args.is_empty() or String(args[0]).to_lower() == "help":
		return {"out": ["", "net use                        list mapped drives and sessions", "net use Z: \\\\fs-01\\Finance     map a share to a drive letter", "net use Z: /delete             disconnect a drive", "net share                      list published shares", "net share Name=/Shares/Path /grant:Finance,change", "net share Name /delete         remove a share", "net view                       list the servers that publish shares", ""], "err": ""}
	var verb := String(args[0]).to_lower()
	var rest: Array = args.slice(1)
	if verb == "use":
		return _net_use(rest)
	if verb == "share":
		return _net_share(rest)
	if verb == "view":
		return _net_view()
	return {"out": [], "err": "net: unknown command '" + verb + "'. Try net use or net share."}

func _net_use(args: Array) -> Dictionary:
	if args.is_empty():
		var out: Array = ["", "New connections will be remembered.", "", "Status       Local     Remote", "-----------------------------------------------------------"]
		if OSState.drive_mappings.is_empty():
			out.append("             (no mapped drives)")
		for raw in OSState.drive_mappings:
			var drive: Dictionary = raw
			out.append("OK           " + String(drive["letter"]).rpad(11) + String(drive["unc"]))
		out.append("")
		for raw in OSState.share_session_rows():
			var session: Dictionary = raw
			out.append("Session " + String(session.get("id", "")) + " · " + String(session.get("unc", "")) + " · " + String(session.get("user", "")) + " since " + String(session.get("opened", "")))
		out.append("")
		return {"out": out, "err": ""}
	if String(args[0]).to_lower() == "/delete" or String(args[0]).to_lower() == "-delete":
		if args.size() < 2:
			return {"out": [], "err": "net use: name the drive to disconnect, like net use Z: /delete"}
		if OSState.unmap_drive(String(args[1])):
			return {"out": ["Drive " + String(args[1]).to_upper() + " disconnected."], "err": ""}
		return {"out": [], "err": "net use: no drive " + String(args[1]).to_upper() + " is mapped."}
	var letter := ""
	var unc := String(args[0]).strip_edges()
	if args.size() >= 2:
		letter = unc
		unc = String(args[1]).strip_edges()
	if not unc.contains("\\"):
		return {"out": [], "err": "net use: a share looks like \\\\fs-01\\Finance"}
	if letter == "":
		var access := OSState.share_effective(unc)
		if not bool(access.get("allowed", false)):
			return {"out": [], "err": String(access.get("reason", "Access is denied."))}
		return {"out": [unc + " is open · share " + String(access.get("share_level", "Read")) + " · folder " + String(access.get("filesystem", "Read"))], "err": ""}
	var message := OSState.map_drive(letter, unc)
	if message != "":
		return {"out": [], "err": message}
	return {"out": ["Drive " + letter.to_upper() + " mapped to " + unc + "."], "err": ""}

func _net_share(args: Array) -> Dictionary:
	if args.is_empty():
		var out: Array = ["", "Share name   Server        Permission   Group           Path", "--------------------------------------------------------------"]
		for raw in OSState.share_rows():
			var share: Dictionary = raw
			out.append("%-12s %-13s %-12s %-15s %s" % [String(share["name"]), String(share["host"]), String(share["level"]), String(share["group"]), String(share["path"])])
		out.append("")
		return {"out": out, "err": ""}
	var spec := String(args[0]).strip_edges()
	if spec.to_lower() == "/delete" or spec.to_lower() == "-delete" or String(args.back()).to_lower() == "/delete":
		var name := spec if spec.to_lower() != "/delete" else (String(args[1]) if args.size() > 1 else "")
		if name == "":
			return {"out": [], "err": "net share: name the share to remove."}
		var removed := OSState.delete_share(name)
		if removed != "":
			return {"out": [], "err": removed}
		return {"out": ["Share " + name + " removed."], "err": ""}
	var eq := spec.find("=")
	if eq < 1:
		return {"out": [], "err": "net share: use net share Name=\\Shares\\Path /grant:Group,level"}
	var share_name := spec.substr(0, eq).strip_edges()
	var share_path := spec.substr(eq + 1).strip_edges()
	var group := "Domain Users"
	var level := "Read"
	for raw in args.slice(1):
		var text := String(raw)
		if text.begins_with("/grant:"):
			var grant := text.substr(7).split(",")
			if grant.size() > 0 and String(grant[0]) != "":
				group = String(grant[0])
			if grant.size() > 1 and String(grant[1]) != "":
				level = String(grant[1]).capitalize()
	var server := String(OSState._file_server_host().get("hostname", "fs-01"))
	var message := OSState.create_share(server, share_name, share_path, group, level)
	if message != "":
		return {"out": [], "err": message}
	return {"out": ["Share " + share_name + " published on " + server + " for " + group + " with " + level + " permission."], "err": ""}

func _net_view() -> Dictionary:
	var seen: Dictionary = {}
	var out: Array = ["", "Servers that publish shares", ""]
	for raw in OSState.share_rows():
		var share: Dictionary = raw
		var host_name := String(share.get("host", ""))
		if not seen.has(host_name):
			seen[host_name] = true
			out.append("\\\\" + host_name)
		out.append("    " + String(share.get("name", "")) + "  ·  " + String(share.get("comment", "")))
	out.append("")
	return {"out": out, "err": ""}

# The answer comes from the zone table, not from the asset list: a stale A
# record resolves to the wrong address on purpose, and an address query is
# answered from the host it belongs to.
func _nslookup(args: Array) -> Dictionary:
	if args.is_empty():
		return {"out": [], "err": "nslookup: a name or address is required."}
	var record_type := "A"
	var query := ""
	for raw in args:
		var text := String(raw)
		if text.begins_with("-type="):
			record_type = text.substr(6).to_upper()
		elif text.begins_with("-querytype="):
			record_type = text.substr(11).to_upper()
		elif text == "-type" or text == "-querytype":
			continue
		elif query == "":
			query = text
	if query == "":
		return {"out": [], "err": "nslookup: a name or address is required."}
	var servers := OSState.dns_servers.split(",", false)
	var dns := String(servers[0]).strip_edges()
	var out: Array = ["", "Server:  " + dns, "Address:  " + dns, "", "Non-authoritative answer:"]
	var by_ip := OSState.host_by_ip(query)
	if not by_ip.is_empty() and record_type == "A":
		OSState.record_traffic(OSState.local_ip, dns, "DNS", "Standard query PTR " + query, 51000, 53, "0x0100")
		OSState.record_traffic(dns, OSState.local_ip, "DNS", "Standard query response PTR " + String(by_ip["fqdn"]), 53, 51000, "0x8180")
		out.append("Name:    " + String(by_ip["fqdn"]))
		out.append("Address:  " + String(by_ip["ip"]))
		out.append("Aliases:  " + String(by_ip["hostname"]))
		out.append("")
		return {"out": out, "err": ""}
	OSState.record_traffic(OSState.local_ip, dns, "DNS", "Standard query " + record_type + " " + query, 51000, 53, "0x0100")
	if not OSState.DNS_TYPES.has(record_type):
		OSState.record_traffic(dns, OSState.local_ip, "DNS", "Standard query response FORMERR " + query, 53, 51000, "0x8181")
		out.append("*** " + dns + " can't answer " + query + ": type " + record_type + " is not served")
		out.append("")
		return {"out": out, "err": ""}
	var record := OSState.dns_lookup(query, record_type)
	if record.is_empty():
		OSState.record_traffic(dns, OSState.local_ip, "DNS", "Standard query response NXDOMAIN " + query, 53, 51000, "0x8183")
		out.append("*** " + dns + " can't find " + query + ": NXDOMAIN")
		out.append("")
		return {"out": out, "err": ""}
	var value := String(record.get("value", ""))
	OSState.record_traffic(dns, OSState.local_ip, "DNS", "Standard query response " + record_type + " " + value, 53, 51000, "0x8180")
	out.append("Name:    " + String(record.get("query", query)))
	match record_type:
		"CNAME":
			out.append("Canonical name: " + value)
		"MX":
			out.append("MX preference = " + str(int(record.get("priority", 10))) + ", mail exchanger = " + value)
		"TXT":
			out.append("Text:     " + value)
		_:
			out.append("Address:  " + value)
			out.append("Aliases:  " + String(record.get("name", "")))
	out.append("")
	return {"out": out, "err": ""}

func _tasklist() -> Array:
	var out: Array = ["", "Image Name                      PID   Status      CPU     Mem (MB)", "=============================== ===== =========== ====== =========="]
	for p in OSState.sample_processes():
		out.append("%-31s %5d %-11s %5.1f%% %9.0f" % [String(p["name"]), int(p["pid"]), String(p["status"]), float(p["cpu"]), float(p["ram"])])
	out.append("")
	return out

func _taskkill(args: Array) -> Dictionary:
	var pid := -1
	for i in range(args.size()):
		var a := String(args[i]).to_upper()
		if a == "/PID" and i + 1 < args.size():
			pid = int(args[i + 1])
		elif a == "/F":
			continue
		elif pid < 0 and a.is_valid_int():
			pid = int(a)
	if pid < 0:
		return {"out": [], "err": "taskkill: usage: taskkill /PID <pid>"}
	var layer = get_tree().get_first_node_in_group("window_layer")
	if layer != null:
		for w in layer.get_windows():
			if int(w.pid) == pid:
				layer.close(w)
				return {"out": ["SUCCESS: Sent termination signal to the process with PID %d." % pid], "err": ""}
	return {"out": [], "err": "ERROR: The process with PID %d could not be terminated. It is a protected system process or no longer running." % pid}

func _ssh(args: Array) -> Dictionary:
	return _ssh_from("", args)

# A segmented network is reached one hop at a time: the first call starts from
# the workstation, a call from a remote shell starts from that host.
func _ssh_from(source_ip: String, args: Array) -> Dictionary:
	if _remote_ip != "" and source_ip == "":
		return {"out": [], "err": "Already connected to %s. Type 'exit' to disconnect." % _remote_ip}
	if args.is_empty():
		return {"out": [], "err": "ssh: usage: ssh <user>@<host>"}
	var target := String(args[0]).strip_edges()
	var user := ""
	var at := target.find("@")
	if at > 0:
		user = target.substr(0, at)
		target = target.substr(at + 1)
	var host := OSState.resolve_host(target)
	if host.is_empty():
		return {"out": [], "err": "ssh: Could not resolve hostname %s: Name or service not known" % target}
	var from_ip := source_ip if source_ip != "" else OSState.local_ip
	var route := OSState.route_problem(from_ip, String(host["ip"]))
	if route != "":
		return {"out": [], "err": "ssh: " + route}
	if OSState.is_host_isolated(String(host["hostname"])) or OSState.is_ip_blocked(String(host["ip"])):
		OSState.record_traffic(from_ip, String(host["ip"]), "TCP", "SYN to 22 · no answer (contained)", 0, 22, "0x0002")
		return {"out": [], "err": "ssh: connect to host %s port 22: Connection timed out" % String(host["ip"])}
	if OSState.open_ports(String(host["ip"])).is_empty():
		return {"out": [], "err": "ssh: connect to host %s port 22: Connection refused" % String(host["ip"])}
	OSState.record_traffic(from_ip, String(host["ip"]), "TCP", "SYN to 22 · ssh session requested", 0, 22, "0x0002")
	var users: Array = host["users"]
	if user == "":
		user = String(users[0]) if not users.is_empty() else "user"
	if not users.has(user):
		return {"out": [], "err": "%s@%s: Permission denied (publickey,password)." % [user, String(host["hostname"])]}
	_remote_ip = String(host["ip"])
	_remote_user = user
	OSState.record_traffic(String(host["ip"]), OSState.local_ip, "SSH", "Server banner · " + String(host["os"]) + " · session accepted for " + user, 22, 0, "0x0018")
	var session := OSState.remote_session(_remote_ip)
	_remote_cwd = String(session.get("cwd", "/"))
	session["user"] = user
	return {"out": [
		"Connecting to %s (%s)..." % [String(host["hostname"]), _remote_ip],
		"Warning: Permanently added '%s' (ED25519) to the list of known hosts." % _remote_ip,
		"",
		"Welcome to " + String(host["os"]),
		"Remote shell on " + String(host["hostname"]) + " as " + user + ". Type 'help' for commands, 'exit' to disconnect.",
		"",
	], "err": ""}

func _run_remote(name: String, args: Array, piped: Array) -> Dictionary:
	match name:
		"exit", "logout", "disconnect":
			var closed := _remote_ip
			_remote_ip = ""
			_remote_user = ""
			_remote_cwd = "/"
			return {"out": ["Connection to %s closed." % closed], "err": ""}
		"clear", "cls":
			_clear_log()
			return {"out": [], "err": ""}
		"help", "?":
			return {"out": _remote_help_lines(), "err": ""}
		"pwd":
			return {"out": [_remote_cwd], "err": ""}
		"cd":
			return _remote_cd(args)
		"ls", "dir", "ll", "gci", "get-childitem":
			return _remote_ls(args)
		"cat", "type", "gc", "get-content":
			return _remote_cat(args)
		"mkdir", "md":
			return _remote_mkdir(args)
		"touch", "ni":
			return _remote_touch(args)
		"rm", "del", "erase", "remove-item":
			return _remote_rm(args)
		"mv", "move", "ren", "rename":
			return _remote_mv(args)
		"cp", "copy":
			return _remote_cp(args)
		"tree":
			return _remote_tree(args)
		"find":
			return _remote_find(args)
		"findstr", "grep", "select-string":
			return _remote_findstr(args, piped)
		"whoami":
			return {"out": [_remote_user], "err": ""}
		"hostname":
			return {"out": [String(OSState.host_by_ip(_remote_ip).get("hostname", _remote_ip))], "err": ""}
		"uname":
			return {"out": [String(OSState.host_by_ip(_remote_ip).get("os", "unknown"))], "err": ""}
		"users", "who":
			return _remote_users()
		"last":
			return _remote_last()
		"services", "ports", "netstat":
			return _remote_services()
		"chmod":
			return _remote_chmod(args)
		"chown":
			return _remote_chown(args)
		"sudo":
			return _remote_sudo(args)
		"journalctl":
			return _remote_journalctl(args)
		"cron", "crontab":
			return _remote_cron()
		"crack":
			return _remote_crack(args)
		"ps", "tasklist":
			return _remote_ps()
		"echo":
			return _echo(args, piped)
		"history", "h":
			return _history_lines()
		"date", "get-date":
			return {"out": [_date_text()], "err": ""}
		"ssh", "connect":
			var hop := _ssh_from(_remote_ip, args)
			if String(hop.get("err", "")) == "":
				hop["out"] = ["Pivot from the previous session."] + (hop["out"] as Array)
			return hop
		"open", "start":
			return {"out": [], "err": "open: '%s' is on a remote machine. Use 'cat' to read it." % _remote_cwd}
	return {"out": [], "err": "'%s' is not recognized in a remote shell. Type 'help' for the supported list." % name}

func _remote_path(raw: String) -> String:
	var text := raw.strip_edges().trim_prefix("\"").trim_suffix("\"")
	if text == "":
		return _remote_cwd
	var plain := text.replace("\\", "/")
	if plain.begins_with("~"):
		plain = "/home/" + _remote_user + plain.substr(1)
	if plain.begins_with("/"):
		return _normalize(plain)
	return _normalize(_remote_cwd + "/" + plain)

func _remote_cd(args: Array) -> Dictionary:
	var target := "/home/" + _remote_user if args.is_empty() else _remote_path(String(args[0]))
	var node := OSState.remote_resolve(_remote_ip, target)
	if node.is_empty():
		return {"out": [], "err": "cd: %s: No such file or directory" % target}
	if node["type"] != "folder":
		return {"out": [], "err": "cd: %s: Not a directory" % target}
	_remote_cwd = target
	var session := OSState.remote_session(_remote_ip)
	session["cwd"] = target
	return {"out": [], "err": ""}

func _remote_ls(args: Array) -> Dictionary:
	var target := _remote_cwd
	for a in args:
		var arg := String(a)
		if arg.begins_with("-"):
			continue
		target = _remote_path(arg)
	var node := OSState.remote_resolve(_remote_ip, target)
	if node.is_empty():
		return {"out": [], "err": "ls: cannot access '%s': No such file or directory" % target}
	if node["type"] != "folder":
		return _remote_cat([target])
	var out: Array = []
	for item in OSState.remote_children_of(_remote_ip, target):
		var is_dir: bool = item["type"] == "folder"
		var path := String(item["path"])
		var size := "-" if is_dir else str(String(item["content"]).length())
		var owner := OSState.remote_owner(_remote_ip, path)
		out.append("%s %-8s %6s  %s" % [_mode_text(OSState.remote_mode(_remote_ip, path), is_dir), owner, size, String(item["name"])])
	if out.is_empty():
		out.append("")
	return {"out": out, "err": ""}

# Octal modes are stored as digits; ls prints the same string a real host
# prints, so a changed mode is visible at a glance.
func _mode_text(mode: String, is_dir: bool) -> String:
	var digits := mode.strip_edges()
	while digits.length() < 3:
		digits = "0" + digits
	var out := "d" if is_dir else "-"
	for i in range(digits.length() - 3, digits.length()):
		var value := int(digits.substr(i, 1))
		out += ("r" if value & 4 else "-") + ("w" if value & 2 else "-") + ("x" if value & 1 else "-")
	return out

func _remote_chmod(args: Array) -> Dictionary:
	if args.size() < 2:
		return {"out": [], "err": "chmod: usage: chmod <mode> <path>"}
	var error := OSState.remote_chmod(_remote_ip, _remote_path(String(args[1])), String(args[0]))
	if error != "":
		return {"out": [], "err": error}
	return {"out": [], "err": ""}

func _remote_chown(args: Array) -> Dictionary:
	if args.size() < 2:
		return {"out": [], "err": "chown: usage: chown <owner> <path>"}
	var error := OSState.remote_chown(_remote_ip, _remote_path(String(args[1])), String(args[0]))
	if error != "":
		return {"out": [], "err": error}
	return {"out": [], "err": ""}

# sudo is a policy check, not a password prompt: the account either holds the
# right in /etc/sudoers or the attempt is refused and logged.
func _remote_sudo(args: Array) -> Dictionary:
	if args.is_empty():
		return {"out": [], "err": "sudo: usage: sudo <command>"}
	var account := _remote_user if _remote_user != "" else OSState.session_user()
	var check := OSState.remote_sudo_check(_remote_ip, account)
	var host := OSState.host_by_ip(_remote_ip)
	if not bool(check["allowed"]):
		OSState.log_event("Security", 4625, "Warning", String(host.get("hostname", _remote_ip)), "sudo refused for " + account + ": not in the sudoers file.")
		return {"out": [], "err": "sudo: " + String(check["reason"])}
	var inner := String(args[0]).to_lower()
	if inner == "sudo":
		return {"out": [], "err": "sudo: nested sudo is refused."}
	OSState.log_event("Security", 4672, "Information", String(host.get("hostname", _remote_ip)), "sudo granted to " + account + " for '" + inner + "'.")
	# The elevated call is the only place the mode digits are bypassed.
	_remote_elevated = true
	var result := _run_remote(inner, args.slice(1), [])
	_remote_elevated = false
	return result

# The account the next command runs as. sudo answers root; anything else is
# the connected account.
func _remote_account() -> String:
	if _remote_elevated:
		return "root"
	return _remote_user if _remote_user != "" else OSState.session_user()

func _remote_journalctl(args: Array) -> Dictionary:
	var unit := ""
	var limit := 20
	for i in range(args.size()):
		var arg := String(args[i])
		if arg == "-u" and i + 1 < args.size():
			unit = String(args[i + 1])
		elif arg == "-n" and i + 1 < args.size():
			limit = int(String(args[i + 1]))
		elif not arg.begins_with("-"):
			unit = arg
	var lines := OSState.remote_journal(_remote_ip, unit, limit)
	if lines.is_empty():
		return {"out": ["-- No journal entries for '" + (unit if unit != "" else "all units") + "' --"], "err": ""}
	if unit != "":
		lines.push_front("-- Journal entries for " + unit + " --")
	return {"out": lines, "err": ""}

func _remote_cron() -> Dictionary:
	var rows := OSState.remote_cron_rows(_remote_ip)
	var out: Array = ["SCHEDULE                                   SOURCE"]
	for raw in rows:
		var row: Dictionary = raw
		out.append("%-42s %s" % [String(row["schedule"]), String(row["file"])])
	if rows.is_empty():
		out.append("No cron jobs are installed on this host.")
	return {"out": out, "err": ""}

func _remote_crack(args: Array) -> Dictionary:
	if args.is_empty():
		return {"out": [], "err": "crack: usage: crack <file>"}
	var path := _remote_path(String(args[0]))
	var node := OSState.remote_resolve(_remote_ip, path)
	if node.is_empty() or node["type"] != "file":
		return {"out": [], "err": "crack: cannot read '%s'." % path}
	var found: Array = []
	var tried := 0
	for raw_line in String(node["content"]).split("\n"):
		var line := String(raw_line).strip_edges()
		if line == "" or line.begins_with("#"):
			continue
		var parts := line.split(":", true)
		if parts.size() < 2:
			continue
		tried += 1
		var word := OSState.crack_digest(String(parts[1]))
		if word != "":
			found.append("%-10s %s…  recovered: %s" % [String(parts[0]), String(parts[1]).substr(0, 12), word])
	if found.is_empty():
		return {"out": ["Tried %d hash(es) against %d words. No match." % [tried, OSState.CRACK_WORDS.size()]], "err": ""}
	var host := OSState.host_by_ip(_remote_ip)
	OSState.log_event("Security", 1102, "Warning", String(host.get("hostname", _remote_ip)), "Password audit on " + path + " recovered " + str(found.size()) + " weak secret(s).")
	OSState.collect_evidence("t5", 0, "finding", "Weak passwords on " + String(host.get("hostname", _remote_ip)), "Recovered " + str(found.size()) + " account password(s) from " + path + ".", "Terminal")
	var out: Array = ["Password audit · " + str(tried) + " hash(es), " + str(found.size()) + " recovered", ""]
	out.append_array(found)
	return {"out": out, "err": ""}

func _remote_cat(args: Array) -> Dictionary:
	if args.is_empty():
		return {"out": [], "err": "cat: a file path is required."}
	var path := _remote_path(String(args[0]))
	var node := OSState.remote_resolve(_remote_ip, path)
	if node.is_empty():
		return {"out": [], "err": "cat: %s: No such file or directory" % path}
	if node["type"] != "file":
		return {"out": [], "err": "cat: %s: Is a directory" % path}
	var gate := OSState.remote_access(_remote_ip, path, _remote_account(), false)
	if not bool(gate["allowed"]):
		return {"out": [], "err": "cat: %s: %s" % [path, String(gate["reason"])]}
	return {"out": _lines_of(String(node["content"])), "err": ""}

func _remote_mkdir(args: Array) -> Dictionary:
	if args.is_empty():
		return {"out": [], "err": "mkdir: a directory name is required."}
	for a in args:
		var path := _remote_path(String(a))
		if not OSState.remote_make_folder(_remote_ip, path):
			return {"out": [], "err": "mkdir: cannot create directory '%s': File exists or the parent is missing." % path}
	return {"out": [], "err": ""}

func _remote_touch(args: Array) -> Dictionary:
	if args.is_empty():
		return {"out": [], "err": "touch: a file name is required."}
	for a in args:
		var path := _remote_path(String(a))
		if OSState.remote_resolve(_remote_ip, path).is_empty():
			if not OSState.remote_write_file(_remote_ip, path, "", _remote_account()):
				return {"out": [], "err": "touch: cannot touch '%s': No such file or directory" % path}
	return {"out": [], "err": ""}

func _remote_rm(args: Array) -> Dictionary:
	var paths: Array = []
	for a in args:
		if not String(a).begins_with("-"):
			paths.append(_remote_path(String(a)))
	if paths.is_empty():
		return {"out": [], "err": "rm: a file or folder path is required."}
	for p in paths:
		var error := OSState.remote_delete(_remote_ip, String(p))
		if error != "":
			return {"out": [], "err": error}
	return {"out": [], "err": ""}

func _remote_mv(args: Array) -> Dictionary:
	if args.size() < 2:
		return {"out": [], "err": "mv: usage: mv <source> <target>"}
	var error := OSState.remote_move(_remote_ip, _remote_path(String(args[0])), _remote_path(String(args[1])))
	if error != "":
		return {"out": [], "err": error}
	return {"out": [], "err": ""}

func _remote_cp(args: Array) -> Dictionary:
	if args.size() < 2:
		return {"out": [], "err": "cp: usage: cp <source> <target>"}
	var error := OSState.remote_copy(_remote_ip, _remote_path(String(args[0])), _remote_path(String(args[1])))
	if error != "":
		return {"out": [], "err": error}
	return {"out": [], "err": ""}

func _remote_tree(args: Array) -> Dictionary:
	var target := _remote_cwd
	if args.size() > 0:
		target = _remote_path(String(args[0]))
	var node := OSState.remote_resolve(_remote_ip, target)
	if node.is_empty():
		return {"out": [], "err": "tree: %s: No such file or directory" % target}
	var out: Array = [target]
	_remote_tree_into(out, target, 0)
	return {"out": out, "err": ""}

func _remote_tree_into(out: Array, path: String, depth: int) -> void:
	for item in OSState.remote_children_of(_remote_ip, path):
		var pad := "    ".repeat(depth)
		if item["type"] == "folder":
			out.append(pad + "+-- " + String(item["name"]))
			_remote_tree_into(out, String(item["path"]), depth + 1)
		else:
			out.append(pad + "|-- " + String(item["name"]))

func _remote_find(args: Array) -> Dictionary:
	if args.is_empty():
		return {"out": [], "err": "find: a name fragment is required."}
	var needle := String(args[0]).to_lower()
	var out: Array = []
	_remote_find_into(out, _remote_cwd, needle)
	if out.is_empty():
		out.append("No items matching '%s' below %s." % [needle, _remote_cwd])
	return {"out": out, "err": ""}

func _remote_find_into(out: Array, path: String, needle: String) -> void:
	for item in OSState.remote_children_of(_remote_ip, path):
		if String(item["name"]).to_lower().contains(needle):
			out.append(String(item["path"]))
		if item["type"] == "folder":
			_remote_find_into(out, String(item["path"]), needle)

func _remote_findstr(args: Array, piped: Array) -> Dictionary:
	if args.is_empty():
		return {"out": [], "err": "findstr: a search text is required."}
	var needle := String(args[0]).to_lower()
	var lines: Array = piped
	if args.size() > 1:
		var path := _remote_path(String(args[1]))
		var node := OSState.remote_resolve(_remote_ip, path)
		if node.is_empty() or node["type"] != "file":
			return {"out": [], "err": "findstr: cannot read '%s'." % path}
		lines = _lines_of(String(node["content"]))
	var out: Array = []
	for l in lines:
		if String(l).to_lower().contains(needle):
			out.append(String(l))
	return {"out": out, "err": ""}

func _remote_users() -> Dictionary:
	var out: Array = ["USER       UID    HOME                        SHELL"]
	for line in OSState.remote_read_file(_remote_ip, "/etc/passwd").split("\n"):
		var parts := String(line).split(":", true)
		if parts.size() < 7:
			continue
		out.append("%-10s %-6s %-27s %s" % [String(parts[0]), String(parts[2]), String(parts[5]), String(parts[6])])
	return {"out": out, "err": ""}

func _remote_last() -> Dictionary:
	var host := OSState.host_by_ip(_remote_ip)
	var out: Array = ["Recent sensor events for " + String(host.get("hostname", _remote_ip)), ""]
	var count := 0
	for a in OSState.alerts:
		if String(a["destination"]) == _remote_ip or String(a["source"]) == _remote_ip:
			out.append("%s  %-30s %-9s %s -> %s" % [String(a["time"]), String(a["title"]), String(a["severity"]), String(a["source"]), String(a["destination"])])
			count += 1
			if count >= 6:
				break
	if count == 0:
		out.append("No sessions recorded.")
	return {"out": out, "err": ""}

func _remote_services() -> Dictionary:
	var host := OSState.host_by_ip(_remote_ip)
	var out: Array = ["PORT     PROTO  STATE     SERVICE   VERSION"]
	for p in host["ports"]:
		out.append("%-8s %-6s %-9s %-9s %s" % [str(p["port"]), String(p["protocol"]), String(p["state"]), String(p["service"]), String(p["version"])])
	return {"out": out, "err": ""}

func _remote_ps() -> Dictionary:
	var host := OSState.host_by_ip(_remote_ip)
	var out: Array = ["PID    USER     COMMAND"]
	var pid := 400
	for p in host["ports"]:
		if String(p["state"]) != "open":
			continue
		pid += 7
		var daemon := String(p["service"])
		if daemon == "ssh":
			daemon = "sshd"
		elif daemon in ["http", "https", "http-alt", "https-alt"]:
			daemon = "nginx"
		elif daemon == "mysql":
			daemon = "mysqld"
		elif daemon == "ftp":
			daemon = "ftpd"
		elif daemon == "smtp" or daemon == "submission":
			daemon = "postfix"
		out.append("%-6d %-8s %s --daemon" % [pid, _remote_user, daemon])
	return {"out": out, "err": ""}

func _remote_help_lines() -> Array:
	return [
		"Remote shell commands:",
		"",
		"  pwd                       Print the remote working directory",
		"  cd <path>                 Change directory on the remote machine",
		"  ls [path]                 List a remote directory",
		"  cat <file>                Print a remote file",
		"  tree [path]               Show a remote directory tree",
		"  find <name>               Search below the remote directory",
		"  findstr <text> [file]      Filter piped text or search a remote file",
		"  whoami / hostname         Show the remote account and machine",
		"  users                     List accounts from /etc/passwd",
		"  last                      Show recent sensor events on this host",
		"  services                  List exposed services and versions",
		"  ps                        List service processes",
		"  chmod <mode> <path>       Change a remote mode, e.g. chmod 640 /etc/shadow",
		"  chown <owner> <path>      Change a remote owner",
		"  sudo <command>            Run a command after the sudoers policy check",
		"  journalctl [-u unit]      Read the systemd journal",
		"  cron                      List cron.d jobs on the host",
		"  crack <file>              Try the wordlist against user:hash lines",
		"  uname                     Show the remote operating system",
		"  echo <text>               Print text (supports > and >>)",
		"  mkdir <dir>               Create a directory on the remote machine",
		"  touch <file>              Create an empty remote file",
		"  rm [-r] <path>            Delete a remote file or folder",
		"  mv <source> <target>      Move or rename a remote item",
		"  cp <source> <target>      Copy a remote file",
		"  exit                      Return to the local workstation",
	]

func _notes(args: Array) -> Dictionary:
	var sub := "list" if args.is_empty() else String(args[0]).to_lower()
	if sub == "open":
		if args.size() < 2:
			return {"out": [], "err": "Usage: notes open <id>"}
		var id := String(args[1]).to_lower()
		var note := OSState.note_by_id(id)
		if note.is_empty():
			return {"out": [], "err": "No note with id '%s'." % id}
		var layer = get_tree().get_first_node_in_group("window_layer")
		if layer == null:
			return {"out": [], "err": "No desktop is available."}
		layer.open("notes", {"note": id})
		return {"out": ["Opened " + String(note["title"]) + "."], "err": ""}
	if sub == "new":
		var id := OSState.new_note()
		var title := ""
		if args.size() > 1:
			title = " ".join(PackedStringArray(args.slice(1)))
			OSState.update_note(id, title, "")
		OSState.save_if_changed()
		var note := OSState.note_by_id(id)
		return {"out": ["Created " + id + " · " + String(note.get("title", ""))], "err": ""}
	if sub != "list":
		return {"out": [], "err": "Usage: notes [list|open <id>|new <title>]"}
	if OSState.notes.is_empty():
		return {"out": ["No notes yet. Try 'notes new <title>'."], "err": ""}
	var out: Array = []
	for note in OSState.notes:
		out.append(String(note["id"]).rpad(7) + String(note["updated"]).rpad(7) + " " + String(note["title"]))
	return {"out": out, "err": ""}

func _calc(args: Array) -> Dictionary:
	if args.is_empty():
		return {"out": [], "err": "Usage: calc <expression>"}
	var expr := " ".join(PackedStringArray(args))
	var outcome := CalculatorApp.evaluate(expr)
	if not bool(outcome[0]):
		return {"out": [], "err": String(outcome[1])}
	var value := String(outcome[1])
	OSState.calc_history.push_front(expr + "  =  " + value)
	while OSState.calc_history.size() > 12:
		OSState.calc_history.pop_back()
	OSState.save_if_changed()
	return {"out": [value], "err": ""}

func _photos(args: Array) -> Dictionary:
	var sub := "list" if args.is_empty() else String(args[0]).to_lower()
	if sub == "open":
		if args.size() < 2:
			return {"out": [], "err": "Usage: photos open <name>"}
		var needle := " ".join(PackedStringArray(args.slice(1))).to_lower()
		for photo in OSState.photos():
			var name := String(photo["name"])
			if name.to_lower() == needle or String(photo["path"]).to_lower() == needle:
				var layer = get_tree().get_first_node_in_group("window_layer")
				if layer == null:
					return {"out": [], "err": "No desktop is available."}
				layer.open("photos", {"path": String(photo["path"])})
				return {"out": ["Opened " + name + "."], "err": ""}
		return {"out": [], "err": "No picture named '%s'." % needle}
	if sub != "list":
		return {"out": [], "err": "Usage: photos [list|open <name>]"}
	var out: Array = []
	for photo in OSState.photos():
		out.append(String(photo["name"]).rpad(22) + String(photo["taken"]).rpad(18) + " " + String(photo.get("caption", "")))
	if out.is_empty():
		out.append("No pictures in /Pictures.")
	return {"out": out, "err": ""}

func _archive(args: Array) -> Dictionary:
	var sub := "list"
	var rest: Array = []
	if not args.is_empty():
		sub = String(args[0]).to_lower()
		rest = args.slice(1)
	match sub:
		"list":
			var files := OSState.archive_paths()
			if files.is_empty():
				return {"out": ["No archives yet. Try 'archive new <folder>'."], "err": ""}
			var out: Array = []
			for file in files:
				out.append(String(file).rpad(38) + _bytes_text(OSState.archive_size(String(file))))
			return {"out": out, "err": ""}
		"new":
			if rest.is_empty():
				return {"out": [], "err": "Usage: archive new <folder> [name]"}
			var message := OSState.create_archive(String(rest[1]) if rest.size() > 1 else "", String(rest[0]))
			if message.begins_with("Created"):
				return {"out": [message], "err": ""}
			return {"out": [], "err": message}
		"entries":
			if rest.is_empty():
				return {"out": [], "err": "Usage: archive entries <file>"}
			var entries := OSState.archive_entries(String(rest[0]))
			if entries.is_empty():
				return {"out": [], "err": "No archive named '%s'." % String(rest[0])}
			var out: Array = []
			for entry in entries:
				out.append(String(entry["name"]) + ("" if bool(entry["dir"]) else "   " + _bytes_text(int(entry["bytes"]))))
			return {"out": out, "err": ""}
		"extract":
			if rest.is_empty():
				return {"out": [], "err": "Usage: archive extract <file> [target]"}
			var target := String(rest[1]) if rest.size() > 1 else cwd
			var message := OSState.extract_archive(String(rest[0]), _to_vfs(target))
			if message.begins_with("Extracted"):
				return {"out": [message], "err": ""}
			return {"out": [], "err": message}
		"delete":
			if rest.is_empty():
				return {"out": [], "err": "Usage: archive delete <file>"}
			if OSState.delete_archive(String(rest[0])):
				return {"out": ["Deleted " + String(rest[0]) + "."], "err": ""}
			return {"out": [], "err": "No archive named '%s'." % String(rest[0])}
	return {"out": [], "err": "Unknown archive action. Try list, new, entries, extract or delete."}

func _bytes_text(bytes: int) -> String:
	if bytes < 1024:
		return "%d B" % bytes
	if bytes < 1024 * 1024:
		return "%.1f KB" % (float(bytes) / 1024.0)
	return "%.1f MB" % (float(bytes) / (1024.0 * 1024.0))

func _close_window() -> void:
	var node := get_parent()
	while node != null and not (node is VantaWindow):
		node = node.get_parent()
	if node is VantaWindow and node.layer != null:
		node.closed.emit(node)

func _ensure_dir(path: String) -> bool:
	var acc := ""
	for part in path.split("/", false):
		acc += "/" + String(part)
		if OSState.resolve(acc).is_empty():
			if not OSState.make_folder(OSState.parent_path(acc), String(part)):
				return false
	return true

func _lines_of(text: String) -> Array:
	var out: Array = []
	for line in text.split("\n"):
		out.append(String(line))
	while out.size() > 0 and String(out[out.size() - 1]) == "":
		out.remove_at(out.size() - 1)
	return out

func _tokens(text: String) -> Array:
	var out: Array = []
	var current := ""
	var quote := false
	for i in range(text.length()):
		var c := text.substr(i, 1)
		if c == "\"":
			quote = not quote
			continue
		if not quote and (c == " " or c == "\t"):
			if current != "":
				out.append(current)
				current = ""
			continue
		current += c
	if current != "":
		out.append(current)
	return out

func _to_vfs(raw: String) -> String:
	var text := raw.strip_edges().trim_prefix("\"").trim_suffix("\"")
	if text == "":
		return cwd
	var slashed := text.replace("/", "\\")
	var home := ("C:\\Users\\" + OSState.user_name).to_lower()
	if slashed.to_lower().begins_with(home):
		var rest := slashed.substr(home.length())
		if rest == "":
			return "/"
		return _normalize(rest)
	var plain := text.replace("\\", "/")
	if plain.to_lower().begins_with("c:"):
		plain = plain.substr(2)
		if plain == "":
			return "/"
		return _normalize(plain)
	if plain.begins_with("/"):
		return _normalize(plain)
	return _normalize(cwd + "/" + plain)

func _normalize(path: String) -> String:
	var parts: Array = []
	for part in path.replace("\\", "/").split("/", false):
		var p := String(part)
		if p == ".":
			continue
		if p == "..":
			if parts.size() > 0:
				parts.remove_at(parts.size() - 1)
			continue
		parts.append(p)
	var out := ""
	for p in parts:
		out += "/" + String(p)
	return out if out != "" else "/"

func _display(path: String) -> String:
	if path == "/":
		return "C:\\Users\\" + OSState.user_name
	return "C:\\Users\\" + OSState.user_name + path.replace("/", "\\")

func _prompt_text() -> String:
	if _remote_ip != "":
		return _remote_user + "@" + String(OSState.host_by_ip(_remote_ip).get("hostname", _remote_ip)) + ":" + _remote_cwd + "$ "
	return "PS " + _display(cwd) + ">"

func _stamp() -> String:
	return OSState.sim_long_stamp()

func _date_text() -> String:
	return OSState.sim_date_text() + " " + OSState.sim_seconds_text()

func _step_history(dir: int) -> void:
	if _history.is_empty():
		return
	_history_at = clampi(_history_at + dir, 0, _history.size())
	if _history_at >= _history.size():
		_entry.text = ""
	else:
		_entry.text = String(_history[_history_at])
	_entry.caret_column = _entry.text.length()

func _complete() -> void:
	var text := _entry.text
	var at := text.length()
	var cut := text.rfind(" ")
	var head := text.substr(0, cut + 1)
	var word := text.substr(cut + 1)
	var options: Array = []
	if cut < 0:
		for row in HELP:
			options.append(String(row[0]).split(" ")[0])
	else:
		var base := cwd
		var items: Array = []
		if _remote_ip != "":
			base = _remote_path(head.strip_edges()) if head.strip_edges() != "" else _remote_cwd
			items = OSState.remote_children_of(_remote_ip, base)
		else:
			base = _to_vfs(head.strip_edges()) if head.strip_edges() != "" else cwd
			items = OSState.children_of(base)
		for item in items:
			options.append(String(item["name"]))
	var matches: Array = []
	for option in options:
		if String(option).to_lower().begins_with(word.to_lower()):
			matches.append(String(option))
	if matches.is_empty():
		return
	if matches.size() == 1:
		_entry.text = head + String(matches[0]) + ("" if cut < 0 else " ")
		_entry.caret_column = _entry.text.length()
		return
	_emit_text("  " + "   ".join(PackedStringArray(matches)), FAINT)
	_scroll_to_end()
	_entry.caret_column = at

func _write_command(text: String) -> void:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_log.add_child(row)
	var prompt := Ui.label(_prompt_text(), 12, PROMPT)
	prompt.add_theme_font_override("font", Ui.mono())
	prompt.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(prompt)
	var cmd := RichTextLabel.new()
	cmd.bbcode_enabled = true
	cmd.fit_content = true
	cmd.scroll_active = false
	cmd.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	cmd.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cmd.add_theme_font_override("normal_font", Ui.mono())
	cmd.add_theme_font_size_override("normal_font_size", 12)
	cmd.text = _command_bb(text)
	row.add_child(cmd)

func _emit_text(text: String, color: Color) -> void:
	var l := RichTextLabel.new()
	l.bbcode_enabled = true
	l.fit_content = true
	l.scroll_active = false
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	l.add_theme_font_override("normal_font", Ui.mono())
	l.add_theme_font_size_override("normal_font_size", 12)
	if color == OUT:
		# Normal output gets syntax colouring: errors, warnings, results and
		# paths each read differently at a glance.
		var rows := text.split("\n")
		var painted := ""
		for i in range(rows.size()):
			if i > 0:
				painted += "\n"
			painted += _ansi_line(String(rows[i]))
		l.text = painted
	else:
		l.text = _tint(text, color)
	_log.add_child(l)

func _tint(text: String, color: Color) -> String:
	return "[color=#" + color.to_html(false) + "]" + _escape(text) + "[/color]"

func _escape(text: String) -> String:
	return text.replace("[", "[lb]")

func _ansi_line(text: String) -> String:
	var lower := text.to_lower()
	if lower.contains("error") or lower.contains("cannot") or lower.contains("denied") or lower.contains("refused") or lower.contains("timed out") or lower.contains("nxdomain") or lower.contains("not recognized") or lower.contains("no such"):
		return _tint(text, ERR)
	if lower.contains("warning"):
		return _tint(text, WARN)
	if lower.contains("success") or lower.contains("operational") or lower.contains("reply from") or lower.contains("0% loss") or lower.contains("connected") or lower.contains("welcome"):
		return _tint(text, PROMPT)
	var parts := text.split(" ", true)
	var out := ""
	for i in range(parts.size()):
		var word := String(parts[i])
		var tint := ""
		if word == "d----":
			tint = "#5cd79a"
		elif word == "-a---":
			tint = "#8b93a5"
		elif word.contains("/") or word.contains("\\") or word.begins_with("C:"):
			tint = "#" + PATH.to_html(false)
		elif word.length() >= 16 and word.is_valid_hex_number():
			tint = "#" + HASH.to_html(false)
		if i > 0:
			out += " "
		if tint == "":
			out += _escape(word)
		else:
			out += "[color=" + tint + "]" + _escape(word) + "[/color]"
	return out

func _command_bb(text: String) -> String:
	var at := text.find(" ")
	var head := text if at < 0 else text.substr(0, at)
	var rest := "" if at < 0 else text.substr(at + 1)
	var out := "[color=#dbe2ef]" + _escape(head) + "[/color]"
	if rest != "":
		out += " [color=#9aa3b4]" + _escape(rest) + "[/color]"
	return out

func _clear_log() -> void:
	for c in _log.get_children():
		_log.remove_child(c)
		c.queue_free()

func _update_prompt() -> void:
	if _prompt_label != null:
		_prompt_label.text = _prompt_text()

func _scroll_to_end() -> void:
	await get_tree().process_frame
	if _scroll != null:
		_scroll.scroll_vertical = int(_scroll.get_v_scroll_bar().max_value)
