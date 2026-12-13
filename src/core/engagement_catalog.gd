class_name EngagementCatalog
extends RefCounted

# An engagement pack is the framing (client, title, lead, deadline, scope and
# the brief) plus an optional scenario file. The machine, its lessons and the
# evidence rules are shared, so a new scenario costs JSON rather than a second
# simulation.

const DATA_DIR := "res://content"
const SCENARIO_DIR := "res://content/engagements"

# A scenario is written once and read on every machine, so the values that
# belong to the player are tokens: the workstation, its address, the analyst
# and the domain are filled in when the pack loads.
const TOKENS := ["local_ip", "machine_name", "machine_host", "user_name", "username", "domain"]

static var _packs: Array = []
static var _scenarios: Dictionary = {}
# A custom pack lives in user://engagements and carries its scenario in the
# same file, so an instructor can add a mission without rebuilding the game.
static var _custom: Dictionary = {}
static var _custom_scenarios: Dictionary = {}
static var _custom_errors: Array = []
static var _custom_loaded := false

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
	_load_custom_dir()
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

# --- Career tracks -------------------------------------------------------
# A pack names the career tracks it belongs to. The tracks are how the same
# machine serves four jobs: a SOC analyst should not open on a pentest report.
static func tracks(id: String) -> Array:
	var entry := pack(id)
	var list: Array = entry.get("tracks", [])
	return list

static func packs_for_track(track: String) -> Array:
	var out: Array = []
	for raw in packs():
		var entry: Dictionary = raw
		if (entry.get("tracks", []) as Array).has(track):
			out.append(entry)
	return out

# The pack a new engagement opens on for a track. `avoid` lets the hand-over
# skip the pack the player just delivered, so the next day is different work.
static func pack_for_track(track: String, avoid: String = "") -> String:
	for raw in packs_for_track(track):
		var id := String((raw as Dictionary).get("id", ""))
		if id != "" and id != avoid:
			return id
	# A track with a single pack must still move on after it is delivered,
	# so any other pack beats opening the same day again.
	for raw in packs():
		var other := String((raw as Dictionary).get("id", ""))
		if other != "" and other != avoid:
			return other
	return default_id()

# How the engagement is won. A report pack closes when the report is filed; an
# incident pack closes on containment, with no document to hand over.
static func victory(id: String) -> String:
	return String(pack(id).get("victory", "report"))

# --- Scenario data -------------------------------------------------------
# `content/engagements/<id>.json` holds the hosts, alerts, findings, packets,
# people, mail, tasks and chat for one pack. The file is optional: a pack
# without one (or an old save that names an unknown pack) keeps the seeded
# build in os_state.gd, so a session always lands in a playable machine.

static func scenario_path(id: String) -> String:
	return SCENARIO_DIR + "/" + id + ".json"

static func has_scenario(id: String) -> bool:
	if id != "" and _custom_scenarios.has(id):
		return true
	return id != "" and FileAccess.file_exists(scenario_path(id))

# --- Custom packs ---------------------------------------------------------
# The import reads one file, checks the fields the mission actually uses and
# keeps the messages, so the menu can show why a pack was refused instead of
# failing on a blank screen.
static func custom_dir() -> String:
	return "user://engagements"

static func import_custom(path: String) -> Dictionary:
	var errors: Array = []
	if not FileAccess.file_exists(path):
		return {"ok": false, "errors": ["No file at " + path]}
	var parsed = JSON.parse_string(FileAccess.get_file_as_string(path))
	if typeof(parsed) != TYPE_DICTIONARY:
		return {"ok": false, "errors": ["The file is not a JSON object."]}
	var data: Dictionary = parsed
	var framing: Dictionary = data.get("pack", data)
	for field in ["id", "name", "client", "title", "lead", "deadline", "scope", "brief"]:
		if String(framing.get(field, "")).strip_edges() == "":
			errors.append("Missing field: " + field)
	var id := String(framing.get("id", ""))
	if id == "" or id.contains(" "):
		errors.append("The id must not be empty or contain spaces.")
	if not pack(id).is_empty():
		errors.append("A pack with the id " + id + " already exists.")
	var victory := String(framing.get("victory", "report"))
	if victory != "report" and victory != "incident":
		errors.append("victory must be report or incident.")
	if (framing.get("tracks", []) as Array).is_empty():
		errors.append("The pack must name at least one career track.")
	var scenario: Dictionary = data.get("scenario", data.get("engagement", {}))
	if scenario.is_empty():
		errors.append("A custom pack must carry a scenario object.")
	else:
		if (scenario.get("hosts", []) as Array).size() < 1:
			errors.append("The scenario needs at least one host.")
		if (scenario.get("tasks", []) as Array).is_empty():
			errors.append("The scenario needs at least one task.")
		if (scenario.get("mail", []) as Array).is_empty():
			errors.append("The scenario needs at least one mail message.")
	if not errors.is_empty():
		_custom_errors = errors
		return {"ok": false, "errors": errors}
	var entry := framing.duplicate(true)
	entry["custom"] = true
	_custom[id] = entry
	_custom_scenarios[id] = scenario.duplicate(true)
	_packs.append(entry)
	return {"ok": true, "errors": [], "id": id}

static func custom_errors() -> Array:
	return _custom_errors.duplicate()

# Packs saved in user://engagements are loaded at startup, so a mission that
# was imported yesterday is still in the list today.
static func _load_custom_dir() -> void:
	if _custom_loaded:
		return
	_custom_loaded = true
	DirAccess.make_dir_recursive_absolute(custom_dir())
	var dir := DirAccess.open(custom_dir())
	if dir == null:
		return
	for file in dir.get_files():
		if not file.ends_with(".json"):
			continue
		import_custom(custom_dir() + "/" + file)

static func scenario(id: String) -> Dictionary:
	var raw := _raw(id)
	if raw.is_empty():
		return {}
	# Callers own the copy: sending mail or moving a task must not edit the
	# cached pack, or the next session would start with this session's edits.
	return _expand(raw.duplicate(true))

# A field with no player token in it, read before the profile exists. The
# client folder is needed while the file tree is built, so it must not depend
# on token expansion.
static func raw_value(id: String, key: String, fallback: Variant) -> Variant:
	var raw := _raw(id)
	return raw[key] if raw.has(key) else fallback

static func _raw(id: String) -> Dictionary:
	if _custom_scenarios.has(id):
		return _custom_scenarios[id]
	if not has_scenario(id):
		return {}
	if not _scenarios.has(id):
		var parsed = JSON.parse_string(FileAccess.get_file_as_string(scenario_path(id)))
		if typeof(parsed) != TYPE_DICTIONARY:
			push_error("Engagement scenario is not a JSON object: " + scenario_path(id))
			return {}
		_scenarios[id] = parsed
	return _scenarios[id]

static func scenario_ids() -> Array:
	var out: Array = []
	for raw in packs():
		out.append(String((raw as Dictionary).get("id", "")))
	return out

static func _token_value(name: String) -> String:
	match name:
		"local_ip":
			return OSState.local_ip
		"machine_name":
			return OSState.machine_name
		"machine_host":
			return OSState.machine_name.to_lower()
		"user_name":
			return OSState.user_name
		"username":
			return OSState.username
		"domain":
			return OSState.domain
	return ""

static func _expand(value: Variant) -> Variant:
	if typeof(value) == TYPE_STRING:
		var text := String(value)
		for name in TOKENS:
			text = text.replace("{%s}" % name, _token_value(String(name)))
		return text
	if typeof(value) == TYPE_ARRAY:
		var list: Array = []
		for item in (value as Array):
			list.append(_expand(item))
		return list
	if typeof(value) == TYPE_DICTIONARY:
		var out: Dictionary = {}
		for key in (value as Dictionary).keys():
			out[key] = _expand((value as Dictionary)[key])
		return out
	return value

# A token that is not in TOKENS would reach the player as "{foo}", so the
# validator asks the raw file instead of the expanded copy.
static func unknown_tokens(id: String) -> Array:
	var found: Dictionary = {}
	if not has_scenario(id):
		return []
	var text := FileAccess.get_file_as_string(scenario_path(id))
	var pattern := RegEx.create_from_string("\\{([a-z_]+)\\}")
	for hit in pattern.search_all(text):
		var name := hit.get_string(1)
		if not TOKENS.has(name):
			found[name] = true
	return found.keys()
