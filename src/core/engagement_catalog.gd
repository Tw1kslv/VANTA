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
		# A pack that imports but cannot be played is worse than a refusal: the
	# scenario's own joins are checked here, not at session start.
	errors.append_array(validate_scenario(scenario, framing))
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

# The joins a scenario must satisfy: a route points at a real host, a probe's
# evidence points at a real finding and a real objective, and a host's subnet
# is one the pack declares. These are the failures that would otherwise show up
# as an empty map or an objective that cannot be earned.
static func validate_scenario(scenario: Dictionary, framing: Dictionary) -> Array:
	var errors: Array = []
	var host_ips: Dictionary = {}
	var host_names: Dictionary = {}
	for raw in (scenario.get("hosts", []) as Array):
		var host: Dictionary = raw
		var host_ip := String(host.get("ip", ""))
		var host_name := String(host.get("hostname", ""))
		if host_name.strip_edges() == "":
			errors.append("A host has no hostname.")
		elif host_names.has(host_name):
			errors.append("Two hosts share the hostname " + host_name + ".")
		host_names[host_name] = true
		if host_ip == "" or (not host_ip.contains("{") and not OSState.valid_ipv4(host_ip)):
			errors.append("Host " + host_name + " has no valid address.")
		elif host_ips.has(host_ip):
			errors.append("Two hosts share the address " + host_ip + ".")
		host_ips[host_ip] = true
	var networks: Dictionary = {}
	for raw in (scenario.get("networks", []) as Array):
		var net: Dictionary = raw
		var cidr := String(net.get("cidr", ""))
		if cidr == "" or not cidr.contains("/"):
			errors.append("A network has no CIDR range.")
			continue
		if networks.has(cidr):
			errors.append("Two networks share the range " + cidr + ".")
		networks[cidr] = true
		if not OSState.valid_ipv4(String(net.get("gateway", ""))):
			errors.append("Network " + cidr + " has no valid gateway.")
	for raw in (scenario.get("hosts", []) as Array):
		var host: Dictionary = raw
		var subnet := String(host.get("subnet", ""))
		if subnet != "" and not networks.is_empty() and not networks.has(subnet):
			errors.append("Host " + String(host.get("hostname", "")) + " sits on an undeclared range " + subnet + ".")
	# Routes: only the ones a pack states. A route to an unknown host can never
	# be reached, so it is refused at import.
	for raw in (scenario.get("routes", []) as Array):
		var route: Dictionary = raw
		var target := String(route.get("host", ""))
		if not host_names.has(target) and not host_ips.has(target):
			errors.append("A route names an unknown host: " + (target if target != "" else "(empty)"))
		var network := String(route.get("network", ""))
		if network == "" or not network.contains("/"):
			errors.append("A route has no network range.")
	# Tasks and their objectives: every task needs 1-4 objectives, and the probe
	# evidence must point at one that exists.
	var tasks: Dictionary = {}
	for raw in (scenario.get("tasks", []) as Array):
		var task: Dictionary = raw
		var task_id := String(task.get("id", ""))
		if task_id == "":
			errors.append("A task has no id.")
			continue
		if tasks.has(task_id):
			errors.append("Two tasks share the id " + task_id + ".")
		var objectives: Array = task.get("objectives", [])
		if objectives.is_empty() or objectives.size() > 4:
			errors.append("Task " + task_id + " needs 1-4 objectives.")
		for objective in objectives:
			if String(objective).strip_edges() == "":
				errors.append("Task " + task_id + " has an empty objective.")
		tasks[task_id] = objectives.size()
	var evidence: Dictionary = scenario.get("vuln_evidence", {})
	for finding_id in evidence.keys():
		var slot: Array = evidence[finding_id]
		if slot.size() != 2:
			errors.append("Evidence for " + String(finding_id) + " must name one task and one objective.")
			continue
		var task_ref := String(slot[0])
		if not tasks.has(task_ref):
			errors.append("Evidence for " + String(finding_id) + " names an unknown task " + task_ref + ".")
		elif int(slot[1]) < 0 or int(slot[1]) >= int(tasks[task_ref]):
			errors.append("Evidence for " + String(finding_id) + " points at objective " + str(int(slot[1])) + " of " + task_ref + ", which does not exist.")
	var victory := String(framing.get("victory", "report"))
	if victory == "incident":
		var incident: Dictionary = scenario.get("incident", {})
		var steps: Dictionary = incident.get("steps", {})
		if steps.is_empty():
			errors.append("An incident pack must state its incident.steps.")
		for raw_step in steps.keys():
			var slot: Array = steps[raw_step]
			if slot.size() != 2 or not tasks.has(String(slot[0])):
				errors.append("Incident step " + String(raw_step) + " names an unknown task.")
			elif int(slot[1]) < 0 or int(slot[1]) >= int(tasks[String(slot[0])]):
				errors.append("Incident step " + String(raw_step) + " points at an objective that does not exist.")
	return errors

# A short reading of the world a pack seeds, so the menu can show what the
# player is about to open instead of only the framing.
static func world_summary(id: String) -> Dictionary:
	var data := scenario(id)
	if data.is_empty():
		return {"hosts": 0, "networks": 0, "tasks": 0, "alerts": 0, "probes": 0, "ranges": []}
	var ranges: Array = []
	for raw in (data.get("networks", []) as Array):
		ranges.append(String((raw as Dictionary).get("cidr", "")))
	return {
		"hosts": (data.get("hosts", []) as Array).size(),
		"networks": (data.get("networks", []) as Array).size(),
		"tasks": (data.get("tasks", []) as Array).size(),
		"alerts": (data.get("alerts", []) as Array).size(),
		"probes": (data.get("vuln_probes", {}) as Dictionary).size(),
		"ranges": ranges,
	}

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
