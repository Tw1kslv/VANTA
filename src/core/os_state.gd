extends Node

signal files_changed(path: String)
signal toast(message: String)

var user_name := "Alex Johnson"
var user_role := "Security Analyst · Tier 1"
var company := "VANTA Security"
var product := "SOC Sentinel"
var machine_name := "WKS-ANALYST-07"
var os_name := "VANTA OS 4.7.2"
var os_build := "Build 26200.4471"
var email := "alex.johnson@vanta.security"
var username := "a.johnson"
var local_ip := "10.20.4.17"
var subnet_mask := "255.255.255.0"
var gateway := "10.20.4.1"
var dns_servers := "10.20.0.10, 10.20.0.11"
var domain := "vanta.local"

var env_vars: Dictionary = {}

var volume := 64
var brightness := 80
var night_light := false
var notifications := true
var display_scale := "100%"

var startup_disabled: Dictionary = {}
var system_processes: Array = []
var services: Array = []

var apps: Array = []
var placeholder_apps: Array = []

var _root: Dictionary = {}

func notify(message: String) -> void:
	toast.emit(message)

func _ready() -> void:
	_build_apps()
	_build_env()
	_build_processes()
	_build_filesystem()

func _build_env() -> void:
	env_vars = {
		"COMPUTERNAME": machine_name,
		"USERNAME": username,
		"USERDOMAIN": "VANTA",
		"USERPROFILE": "C:\\Users\\" + user_name,
		"OS": "Windows_NT",
		"PROCESSOR_ARCHITECTURE": "AMD64",
		"NUMBER_OF_PROCESSORS": "16",
		"TEMP": "C:\\Users\\" + user_name + "\\AppData\\Local\\Temp",
		"PATH": "C:\\Windows\\System32;C:\\Windows;C:\\Windows\\System32\\WindowsPowerShell\\v1.0;",
		"PSModulePath": "C:\\Users\\" + user_name + "\\Documents\\WindowsPowerShell\\Modules",
	}

func _build_apps() -> void:
	apps = [
		{"id": "explorer", "name": "File Explorer", "icon": "folder", "tint": Color("#ffc65c"), "size": Vector2i(1040, 660)},
		{"id": "terminal", "name": "Terminal", "icon": "terminal", "tint": Color("#c3cee6"), "size": Vector2i(920, 560)},
		{"id": "taskmgr", "name": "Task Manager", "icon": "monitor", "tint": Color("#7fd4a8"), "size": Vector2i(960, 640)},
		{"id": "soc", "name": "SOC Sentinel", "icon": "shield", "tint": Color("#5ec8ff"), "size": Vector2i(1260, 780)},
		{"id": "settings", "name": "Settings", "icon": "gear", "tint": Color("#a7b4d2"), "size": Vector2i(940, 640)},
	]
	placeholder_apps = [
		{"id": "notes", "name": "Notes", "icon": "notes", "tint": Color("#ffd98a")},
		{"id": "mail", "name": "Mail", "icon": "mail", "tint": Color("#8ab4ff")},
		{"id": "browser", "name": "Browser", "icon": "browser", "tint": Color("#5ec8ff")},
		{"id": "calc", "name": "Calculator", "icon": "calc", "tint": Color("#9fb2d6")},
		{"id": "photos", "name": "Photos", "icon": "image", "tint": Color("#ff9ad5")},
		{"id": "archive", "name": "Archive Manager", "icon": "bin", "tint": Color("#c8b48a")},
	]

func _build_filesystem() -> void:
	_root = {"name": "This PC", "type": "folder", "path": "/", "children": {}, "content": ""}
	_add_folder(_root, "Desktop")
	_add_folder(_root, "Documents")
	_add_folder(_root, "Downloads")
	_add_folder(_root, "Pictures")
	_add_folder(_root, "Music")
	_add_folder(_root, "Videos")
	_add_folder(_root, "Recycle Bin")
	var docs := resolve("/Documents")
	var clients := _add_folder(docs, "Clients")
	var acme := _add_folder(clients, "ACME")
	_add_file(acme, "scope_of_work.txt", """CLIENT: ACME Corporation
ENGAGEMENT: External Network Security Assessment
REFERENCE: VANTA-2026-0417

AUTHORIZED TESTING WINDOW
  2026-12-08 09:00  ->  2026-12-11 18:00 (local)

IN SCOPE
  - Public-facing web applications owned by ACME
  - External IP ranges listed in appendix_a.txt

OUT OF SCOPE
  - Third-party hosting providers
  - Denial of service testing of any kind
  - Social engineering of ACME staff

CONTACT
  - Client lead: priya.nair@acme.example
  - Escalation: soc@vanta.security

All testing must stay inside the simulation. Stop and report if a
system is outside the agreed scope.
""")
	_add_file(acme, "network_scan.txt", """VANTA network scan :: 2026-12-09 14:22
target subnet 10.20.4.0/24

PORT     STATE   SERVICE    VERSION
22/tcp   open    ssh        OpenSSH 9.6
80/tcp   open    http       nginx 1.26.2
443/tcp  open    https      nginx 1.26.2
445/tcp  filtered smb        -
3306/tcp open    mysql      8.4.3
8080/tcp open    http-alt   Apache Tomcat 10.1

notes
  - 10.20.4.31 exposes an admin panel on 8080
  - 10.20.4.44 responds to 443 with a default certificate
""")
	_add_file(acme, "credentials_backup.csv", """user,service,password,notes
svc_backup,ssh,Winter-Sunrise-42,service account
j.hale,vpn,Hale2026!,last rotation 41 days ago
admin,tomcat,changeme,default credentials left in place
""")
	_add_file(acme, "observations.md", """# ACME assessment - working notes

- 10.20.4.31 admin console is reachable from the assessment desk
- Tomcat manager page still uses a default password
- Certificate on 10.20.4.44 expires in 12 days
- Next step: confirm whether the admin console is in scope

Reminder: collect a screenshot and the request/response pair as evidence.
""")
	_add_folder(acme, "evidence")
	_add_file(resolve("/Desktop"), "assessment_checklist.md", """# Engagement checklist

- [x] Review authorized scope
- [x] Collect public information
- [ ] Network discovery
- [ ] Service analysis
- [ ] Vulnerability review
- [ ] Collect evidence
- [ ] Write the report
""")
	_add_file(resolve("/Downloads"), "suspicious_activity.log", """2026-12-07T10:28:33Z  auth    brute force attempt from 203.0.113.45
2026-12-07T10:31:12Z  web     malformed request to /admin/login
2026-12-07T10:39:05Z  dns     query to known phishing domain
2026-12-07T10:44:17Z  edr     unsigned binary blocked on WKS-ANALYST-07
""")

func resolve(path: String) -> Dictionary:
	if path == "" or path == "/":
		return _root
	var node: Dictionary = _root
	for part in path.trim_prefix("/").split("/", false):
		if node["type"] != "folder":
			return {}
		var kids: Dictionary = node["children"]
		var key := part.to_lower()
		if not kids.has(key):
			return {}
		node = kids[key]
	return node

func children_of(path: String) -> Array:
	var node := resolve(path)
	if node.is_empty() or node["type"] != "folder":
		return []
	var kids: Dictionary = node["children"]
	var out: Array = kids.values()
	out.sort_custom(_sort_items)
	return out

func _sort_items(a: Dictionary, b: Dictionary) -> bool:
	if a["type"] != b["type"]:
		return a["type"] == "folder"
	return String(a["name"]).to_lower() < String(b["name"]).to_lower()

func read_file(path: String) -> String:
	var node := resolve(path)
	if node.is_empty() or node["type"] != "file":
		return ""
	return node["content"]

func parent_path(path: String) -> String:
	var trimmed := path.trim_suffix("/")
	var idx := trimmed.rfind("/")
	if idx <= 0:
		return "/"
	return trimmed.substr(0, idx)

func make_folder(parent: String, name: String) -> bool:
	var node := resolve(parent)
	var clean := name.strip_edges()
	if node.is_empty() or node["type"] != "folder" or clean == "":
		return false
	var kids: Dictionary = node["children"]
	if kids.has(clean.to_lower()):
		return false
	_add_folder(node, clean)
	files_changed.emit(parent)
	return true

func delete_item(path: String) -> bool:
	var parent := resolve(parent_path(path))
	var target := resolve(path)
	if parent.is_empty() or target.is_empty():
		return false
	parent["children"].erase(String(target["name"]).to_lower())
	files_changed.emit(parent_path(path))
	return true

func write_file(path: String, content: String) -> bool:
	var name := path.get_file()
	var parent := resolve(parent_path(path))
	if name == "" or parent.is_empty() or parent["type"] != "folder":
		return false
	var kids: Dictionary = parent["children"]
	var key := name.to_lower()
	if kids.has(key):
		var node: Dictionary = kids[key]
		if node["type"] != "file":
			return false
		node["content"] = content
	else:
		_add_file(parent, name, content)
	files_changed.emit(parent_path(path))
	return true

func rename_item(path: String, new_name: String) -> bool:
	var clean := new_name.strip_edges()
	if clean == "" or clean.contains("/") or clean.contains("\\"):
		return false
	var parent := resolve(parent_path(path))
	var target := resolve(path)
	if parent.is_empty() or target.is_empty() or parent["type"] != "folder":
		return false
	var kids: Dictionary = parent["children"]
	var old_key := String(target["name"]).to_lower()
	var new_key := clean.to_lower()
	if new_key != old_key and kids.has(new_key):
		return false
	kids.erase(old_key)
	target["name"] = clean
	target["path"] = _join(String(parent["path"]), clean)
	_repath(target)
	kids[new_key] = target
	files_changed.emit(String(parent["path"]))
	return true

func move_item(path: String, target_path: String) -> bool:
	var src := resolve(path)
	var old_parent := resolve(parent_path(path))
	var new_parent := resolve(parent_path(target_path))
	var new_name := target_path.get_file()
	if src.is_empty() or old_parent.is_empty() or new_parent.is_empty() or new_name == "":
		return false
	if new_parent["type"] != "folder":
		return false
	var kids: Dictionary = new_parent["children"]
	var key := new_name.to_lower()
	if kids.has(key):
		return false
	old_parent["children"].erase(String(src["name"]).to_lower())
	src["name"] = new_name
	src["path"] = target_path
	_repath(src)
	kids[key] = src
	files_changed.emit(parent_path(path))
	if parent_path(path) != parent_path(target_path):
		files_changed.emit(parent_path(target_path))
	return true

func copy_item(path: String, dest_folder: String) -> bool:
	var src := resolve(path)
	var dest := resolve(dest_folder)
	if src.is_empty() or dest.is_empty() or dest["type"] != "folder":
		return false
	var kids: Dictionary = dest["children"]
	var name := String(src["name"])
	var key := name.to_lower()
	if kids.has(key):
		name = name + " - Copy"
		key = name.to_lower()
		if kids.has(key):
			return false
	var clone: Dictionary = src.duplicate(true)
	clone["name"] = name
	clone["path"] = _join(String(dest["path"]), name)
	_repath(clone)
	kids[key] = clone
	files_changed.emit(dest_folder)
	return true

func _repath(node: Dictionary) -> void:
	var kids: Dictionary = node["children"]
	for key in kids.keys():
		var child: Dictionary = kids[key]
		child["path"] = _join(String(node["path"]), String(child["name"]))
		_repath(child)

func _join(base: String, name: String) -> String:
	return (base if base == "/" else base + "/") + name

func _add_folder(parent: Dictionary, name: String) -> Dictionary:
	var path := _child_path(parent, name)
	var node := {"name": name, "type": "folder", "path": path, "children": {}, "content": ""}
	parent["children"][name.to_lower()] = node
	return node

func _add_file(parent: Dictionary, name: String, content: String) -> Dictionary:
	var path := _child_path(parent, name)
	var node := {"name": name, "type": "file", "path": path, "children": {}, "content": content}
	parent["children"][name.to_lower()] = node
	return node

func _child_path(parent: Dictionary, name: String) -> String:
	var base: String = parent["path"]
	return (base if base == "/" else base + "/") + name

func _build_processes() -> void:
	system_processes = [
		{"pid": 4, "name": "System", "status": "Running", "cpu": 0.2, "ram": 24.0, "user": "SYSTEM", "kind": "system", "path": "C:\\Windows\\System32\\ntoskrnl.exe"},
		{"pid": 108, "name": "Registry", "status": "Running", "cpu": 0.1, "ram": 12.0, "user": "SYSTEM", "kind": "system", "path": "C:\\Windows\\System32\\ntoskrnl.exe"},
		{"pid": 412, "name": "smss.exe", "status": "Running", "cpu": 0.0, "ram": 2.0, "user": "SYSTEM", "kind": "system", "path": "C:\\Windows\\System32\\smss.exe"},
		{"pid": 720, "name": "svchost.exe (NetworkService)", "status": "Running", "cpu": 0.4, "ram": 78.0, "user": "NETWORK SERVICE", "kind": "system", "path": "C:\\Windows\\System32\\svchost.exe"},
		{"pid": 816, "name": "explorer.exe", "status": "Running", "cpu": 1.1, "ram": 182.0, "user": username, "kind": "shell", "path": "C:\\Windows\\explorer.exe"},
		{"pid": 1120, "name": "dwm.exe", "status": "Running", "cpu": 0.7, "ram": 96.0, "user": username, "kind": "system", "path": "C:\\Windows\\System32\\dwm.exe"},
		{"pid": 1440, "name": "MsMpEng.exe", "status": "Running", "cpu": 1.6, "ram": 240.0, "user": "SYSTEM", "kind": "service", "path": "C:\\ProgramData\\Microsoft\\Windows Defender\\MsMpEng.exe"},
		{"pid": 2088, "name": "VANTA-Agent.exe", "status": "Running", "cpu": 2.2, "ram": 214.0, "user": "SYSTEM", "kind": "service", "path": "C:\\Program Files\\VANTA\\Agent\\VANTA-Agent.exe"},
		{"pid": 3320, "name": "SearchIndexer.exe", "status": "Running", "cpu": 0.3, "ram": 68.0, "user": "SYSTEM", "kind": "service", "path": "C:\\Windows\\System32\\SearchIndexer.exe"},
	]
	services = [
		{"name": "Audiosrv", "description": "Windows Audio", "start": "Automatic", "status": "Running"},
		{"name": "BFE", "description": "Base Filtering Engine", "start": "Automatic", "status": "Running"},
		{"name": "Dhcp", "description": "DHCP Client", "start": "Automatic", "status": "Running"},
		{"name": "Dnscache", "description": "DNS Client", "start": "Automatic", "status": "Running"},
		{"name": "MpsSvc", "description": "Windows Defender Firewall", "start": "Automatic", "status": "Running"},
		{"name": "VantaEDR", "description": "VANTA Endpoint Sensor", "start": "Automatic", "status": "Running"},
		{"name": "SamSs", "description": "Security Accounts Manager", "start": "Automatic", "status": "Running"},
		{"name": "Spooler", "description": "Print Spooler", "start": "Automatic", "status": "Stopped"},
		{"name": "wuauserv", "description": "Windows Update", "start": "Manual", "status": "Stopped"},
	]

func sample_processes() -> Array:
	var out: Array = []
	for p in system_processes:
		var q: Dictionary = p.duplicate()
		q["cpu"] = maxf(0.0, float(q["cpu"]) + randf_range(-0.1, 0.1))
		out.append(q)
	var layer = null
	if is_inside_tree():
		layer = get_tree().get_first_node_in_group("window_layer")
	if layer != null:
		for w in layer.get_windows():
			if not is_instance_valid(w):
				continue
			var app := _app_by_id(String(w.app_id))
			var tint := Color("#5ec8ff")
			var icon := "monitor"
			if not app.is_empty():
				tint = app["tint"]
				icon = String(app["icon"])
			out.append({
				"pid": w.pid,
				"name": String(w.app_name) + ".exe",
				"status": "Running",
				"cpu": randf_range(0.4, 4.2),
				"ram": randf_range(64.0, 268.0),
				"user": username,
				"kind": "app",
				"path": "C:\\Program Files\\VANTA\\" + String(w.app_name) + ".exe",
				"icon": icon,
				"tint": tint,
			})
	return out

func _app_by_id(app_id: String) -> Dictionary:
	for a in apps:
		if String(a["id"]) == app_id:
			return a
	return {}

func startup_enabled(id: String) -> bool:
	return not startup_disabled.has(id)

func set_startup(id: String, enabled: bool) -> void:
	if enabled:
		startup_disabled.erase(id)
	else:
		startup_disabled[id] = true

func disk_usage_bytes(path: String = "/") -> int:
	var node := resolve(path)
	if node.is_empty():
		return 0
	if node["type"] == "file":
		return String(node["content"]).length()
	var total := 0
	for child in node["children"].values():
		total += disk_usage_bytes(String(child["path"]))
	return total

func file_count(path: String = "/") -> int:
	var node := resolve(path)
	if node.is_empty():
		return 0
	if node["type"] == "file":
		return 1
	var total := 0
	for child in node["children"].values():
		total += file_count(String(child["path"]))
	return total
