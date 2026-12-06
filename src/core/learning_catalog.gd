class_name LearningCatalog
extends RefCounted

# Learning Mode is not a different simulation: every lesson below is checked
# against the same OS state and the same permission engine that Normal Mode
# runs. This file loads the teaching material from content/ and defines the
# lookups; it holds no lesson text of its own, so writers can edit a lesson
# without touching code.
#
# content/lessons.json    lessons: objectives, steps, hints, after-action notes
# content/glossary.json   terms the simulation actually uses
# content/commands.json   shell command help
# content/apps.json       what each application is for
#
# tools/validate_content.tscn checks the files: required fields, at most four
# objectives, known check ids, hints on every step, real app references.

const DATA_DIR := "res://content"

const HINT_PENALTY_NOTE := "Each hint you reveal is recorded in the after-action report. That is not a punishment: knowing when to ask is part of the skill."

static var _lessons: Array = []
static var _glossary: Array = []
static var _commands: Dictionary = {}
static var _apps: Array = []

static func _load(file: String, fallback):
	var path := DATA_DIR + "/" + file + ".json"
	if not FileAccess.file_exists(path):
		push_error("Learning content is missing: " + path)
		return fallback
	var parsed = JSON.parse_string(FileAccess.get_file_as_string(path))
	if parsed == null:
		push_error("Learning content is not valid JSON: " + path)
		return fallback
	return parsed

# Failures return empty collections rather than the old hard-coded copy: the
# files are the source of truth, and a missing file must be visible in tests.
static func lessons() -> Array:
	if _lessons.is_empty():
		_lessons = _load("lessons", [])
	return _lessons

static func glossary() -> Array:
	if _glossary.is_empty():
		_glossary = _load("glossary", [])
	return _glossary

static func commands() -> Dictionary:
	if _commands.is_empty():
		_commands = _load("commands", {})
	return _commands

static func apps() -> Array:
	if _apps.is_empty():
		_apps = _load("apps", [])
	return _apps

static func lesson(id: String) -> Dictionary:
	for raw in lessons():
		var entry: Dictionary = raw
		if String(entry.get("id", "")) == id:
			return entry
	return {}

static func lesson_ids() -> Array:
	var out: Array = []
	for raw in lessons():
		out.append(String((raw as Dictionary).get("id", "")))
	return out

static func step_count(id: String) -> int:
	return (lesson(id).get("steps", []) as Array).size()

static func command_help(name: String) -> String:
	var key := name.strip_edges().to_lower()
	return String(commands().get(key, ""))

static func command_names() -> Array:
	var out: Array = []
	for key in commands().keys():
		out.append(String(key))
	out.sort()
	return out

static func glossary_match(query: String) -> Array:
	var needle := query.strip_edges().to_lower()
	var out: Array = []
	for raw in glossary():
		var entry: Dictionary = raw
		if needle == "" or String(entry.get("term", "")).to_lower().contains(needle) or String(entry.get("text", "")).to_lower().contains(needle):
			out.append(entry)
	return out

# Lessons name an app the way a person would ("Computer Management, Users"),
# while the shell launches by id. The nudge and the reference pages both need
# the mapping, so it lives here instead of in either of them.
static func app_id_for_label(label: String) -> String:
	var first := label.get_slice(",", 0).strip_edges()
	for raw in apps():
		var entry: Dictionary = raw
		if String(entry.get("name", "")) == first:
			return String(entry.get("id", ""))
	match first:
		"Task Manager":
			return "taskmgr"
		"Computer Management":
			return "compmgmt"
		"File Explorer":
			return "explorer"
		"Remote Desktop":
			return "rdp"
	return ""

static func app_explanation(app_id: String) -> Dictionary:
	for raw in apps():
		var entry: Dictionary = raw
		if String(entry.get("id", "")) == app_id:
			return entry
	return {}
