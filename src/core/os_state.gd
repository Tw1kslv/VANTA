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

var apps: Array = []
var placeholder_apps: Array = []

var _root: Dictionary = {}

func notify(message: String) -> void:
	toast.emit(message)

func _ready() -> void:
	_build_apps()
	_build_filesystem()

func _build_apps() -> void:
	apps = [
		{"id": "explorer", "name": "File Explorer", "icon": "folder", "tint": Color("#ffc65c"), "size": Vector2i(1040, 660)},
		{"id": "soc", "name": "SOC Sentinel", "icon": "shield", "tint": Color("#5ec8ff"), "size": Vector2i(1260, 780)},
		{"id": "settings", "name": "Settings", "icon": "gear", "tint": Color("#a7b4d2"), "size": Vector2i(940, 640)},
	]
	placeholder_apps = [
		{"id": "terminal", "name": "Terminal", "icon": "terminal", "tint": Color("#c3cee6")},
		{"id": "notes", "name": "Notes", "icon": "notes", "tint": Color("#ffd98a")},
		{"id": "mail", "name": "Mail", "icon": "mail", "tint": Color("#8ab4ff")},
		{"id": "browser", "name": "Browser", "icon": "browser", "tint": Color("#5ec8ff")},
		{"id": "calc", "name": "Calculator", "icon": "calc", "tint": Color("#9fb2d6")},
		{"id": "photos", "name": "Photos", "icon": "image", "tint": Color("#ff9ad5")},
		{"id": "taskmgr", "name": "Task Manager", "icon": "monitor", "tint": Color("#7fd4a8")},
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
