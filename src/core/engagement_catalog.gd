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
	return id != "" and FileAccess.file_exists(scenario_path(id))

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
