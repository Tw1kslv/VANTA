class_name EngagementCatalog
extends RefCounted

# An engagement pack is framing only: client, title, lead, deadline, scope and
# the brief. The machine, its lessons and the evidence rules are shared, so a
# second pack costs a JSON file rather than a second simulation.

const DATA_DIR := "res://content"

static var _packs: Array = []

static func packs() -> Array:
	if not _packs.is_empty():
		return _packs
	var path := DATA_DIR + "/engagements.json"
	if not FileAccess.file_exists(path):
		push_error("Engagement content is missing: " + path)
		return []
	var parsed = JSON.parse_string(FileAccess.get_file_as_string(path))
	if typeof(parsed) != TYPE_ARRAY:
		push_error("Engagement content is not a JSON array: " + path)
		return []
	_packs = parsed
	return _packs

static func default_id() -> String:
	var list := packs()
	if list.is_empty():
		return ""
	return String((list[0] as Dictionary).get("id", ""))

static func resolve_id(id: String) -> String:
	if id != "" and not pack(id).is_empty():
		return id
	return default_id()

static func pack(id: String) -> Dictionary:
	var list := packs()
	if list.is_empty():
		return {}
	if id == "":
		return list[0]
	for raw in list:
		var entry: Dictionary = raw
		if String(entry.get("id", "")) == id:
			return entry
	return {}

# The pack after this one, wrapping around. Used when a delivered engagement
# closes and the next day opens a new one.
static func next_id(id: String) -> String:
	var list := packs()
	if list.is_empty():
		return ""
	var at := -1
	for i in range(list.size()):
		if String((list[i] as Dictionary).get("id", "")) == id:
			at = i
			break
	if at < 0:
		return default_id()
	return String((list[(at + 1) % list.size()] as Dictionary).get("id", ""))

static func label(id: String) -> String:
	var entry := pack(id)
	return String(entry.get("name", entry.get("title", id)))
