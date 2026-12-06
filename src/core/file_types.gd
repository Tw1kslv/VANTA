class_name FileTypes
extends RefCounted

# One table decides how a file looks and what opens it, so File Explorer, Start
# search and the shell all agree about a .pcap or a .csv.
const ICONS := {
	"txt": ["notes", "#b2b9c8"],
	"log": ["notes", "#9fb0c8"],
	"md": ["notes", "#8b9dff"],
	"csv": ["grid", "#5cd79a"],
	"json": ["code", "#ffc25c"],
	"xml": ["code", "#ffc25c"],
	"html": ["browser", "#62c8ff"],
	"htm": ["browser", "#62c8ff"],
	"png": ["image", "#ff9ad5"],
	"jpg": ["image", "#ff9ad5"],
	"jpeg": ["image", "#ff9ad5"],
	"zip": ["archive", "#c8b48a"],
	"pcap": ["activity", "#7fd4a8"],
	"pcapng": ["activity", "#7fd4a8"],
	"pdf": ["file", "#ff9f6e"],
	"sh": ["terminal", "#cbd1dc"],
	"ps1": ["terminal", "#cbd1dc"],
}

# Extension -> application that handles it unless the user picks another.
const DEFAULTS := {
	"txt": "viewer",
	"log": "viewer",
	"md": "viewer",
	"csv": "viewer",
	"json": "viewer",
	"xml": "viewer",
	"html": "browser",
	"htm": "browser",
	"png": "photos",
	"jpg": "photos",
	"jpeg": "photos",
	"zip": "archive",
	"pcap": "packets",
	"pcapng": "packets",
	"pdf": "pdf",
	"sh": "terminal",
	"ps1": "terminal",
}

# Applications that can be chosen for a type in Open With.
const HANDLERS := {
	"txt": ["viewer", "logs"],
	"log": ["viewer", "logs"],
	"md": ["viewer", "notes"],
	"csv": ["viewer"],
	"json": ["viewer"],
	"xml": ["viewer"],
	"html": ["browser", "viewer"],
	"htm": ["browser", "viewer"],
	"png": ["photos", "viewer"],
	"jpg": ["photos", "viewer"],
	"jpeg": ["photos", "viewer"],
	"zip": ["archive"],
	"pcap": ["packets", "viewer"],
	"pcapng": ["packets", "viewer"],
	"pdf": ["pdf", "viewer"],
	"sh": ["viewer", "terminal"],
	"ps1": ["viewer", "terminal"],
}

# Applications WindowLayer's dispatcher actually knows how to open a path
# with; a handler outside this list would be a dead entry in Open with.
const OPENERS := ["viewer", "photos", "archive", "packets", "logs", "notes", "calc", "terminal", "pdf", "browser"]

static func opener_supported(app_id: String) -> bool:
	return OPENERS.has(app_id)

# Every extension that has a default and at least one handler, so the tables
# cannot drift apart.
static func extensions() -> Array:
	var out: Array = []
	for ext in DEFAULTS.keys():
		out.append(String(ext))
	return out

static func extension(name: String) -> String:
	return name.get_extension().to_lower()

static func icon(name: String) -> Array:
	var ext := extension(name)
	if ICONS.has(ext):
		return ICONS[ext]
	return ["file", "#b2b9c8"]

static func default_app(ext: String) -> String:
	var key := ext.to_lower()
	return String(DEFAULTS.get(key, "viewer"))

static func handlers(ext: String) -> Array:
	var key := ext.to_lower()
	var out: Array = []
	for id in HANDLERS.get(key, ["viewer"]):
		out.append(String(id))
	return out

# Human name for the type, used by Properties and Default apps.
static func type_name(ext: String) -> String:
	var key := ext.to_lower()
	match key:
		"":
			return "File"
		"txt", "log":
			return "Text document"
		"md":
			return "Markdown document"
		"json":
			return "JSON document"
		"csv":
			return "CSV spreadsheet"
		"zip":
			return "ZIP archive"
		"pcap", "pcapng":
			return "Packet capture"
		"png", "jpg", "jpeg":
			return "Image " + key.to_upper()
		"html", "htm":
			return "Web page"
		"pdf":
			return "PDF document"
		"sh":
			return "Shell script"
		"ps1":
			return "PowerShell script"
	return key.to_upper() + " file"
