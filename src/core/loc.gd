class_name Loc
extends RefCounted

# Translation readiness, not translation: every string that belongs to the
# chrome goes through this table with its English text as the fallback, so a
# translator can add content/strings.<locale>.json without touching a scene.
# Content/lessons.json stays authored prose and is translated separately.

const DATA_DIR := "res://content"
const DEFAULT_LOCALE := "en"

# The keys the interface cannot do without. tools/validate_content.tscn fails
# when one of them is missing from the English table, which is the only table
# that ships.
const REQUIRED := [
	"app.title",
	"menu.session",
	"menu.new_session",
	"menu.continue",
	"menu.options",
	"menu.quit",
	"menu.analyst_name",
	"menu.career_track",
	"menu.play_mode",
	"menu.engagement",
	"menu.start",
	"menu.back",
	"mode.normal",
	"mode.learning",
	"mode.sandbox",
	"settings.accessibility",
	"settings.sound",
	"explorer.search",
	"explorer.quick_access",
	"explorer.this_pc",
	"explorer.network",
	"explorer.empty",
	"explorer.empty_search",
	"explorer.items",
	"explorer.selected",
	"explorer.open_failed",
	"soc.title",
	"soc.subtitle",
	"soc.view.overview",
	"soc.view.monitor",
	"soc.view.search",
	"soc.view.alerts",
	"soc.view.rules",
	"soc.view.incidents",
	"soc.view.playbooks",
	"soc.view.vulnscan",
	"soc.view.report",
	"casefile.title",
	"casefile.tab.overview",
	"casefile.tab.timeline",
	"casefile.tab.evidence",
	"casefile.tab.graph",
	"casefile.tab.forensics",
	"casefile.tab.hypotheses",
	"computer.title",
	"report.title",
	"report.brand",
]

static var _table: Dictionary = {}
static var _loaded := false
static var _locale := DEFAULT_LOCALE

# The shipping build only reads English. The switch exists so the pseudo-locale
# stress check can prove the layout survives longer words before a translator
# ever sees the table.
static func set_locale(name: String) -> void:
	if name == _locale:
		return
	_locale = name
	_loaded = false
	_table = {}

static func locale() -> String:
	return _locale

static func table() -> Dictionary:
	if _loaded:
		return _table
	_loaded = true
	var path := DATA_DIR + "/strings." + _locale + ".json"
	if not FileAccess.file_exists(path):
		push_error("String table is missing: " + path)
		return _table
	var parsed = JSON.parse_string(FileAccess.get_file_as_string(path))
	if typeof(parsed) != TYPE_DICTIONARY:
		push_error("String table is not a JSON object: " + path)
		return _table
	_table = parsed
	return _table

# A missing key returns the caller's English text, so a missing translation
# degrades to untranslated copy instead of showing a key on screen.
static func t(key: String, fallback: String = "") -> String:
	var value = table().get(key, null)
	if typeof(value) == TYPE_STRING:
		return String(value)
	return fallback if fallback != "" else key

static func has(key: String) -> bool:
	return typeof(table().get(key, null)) == TYPE_STRING

static func missing(keys: Array) -> Array:
	var out: Array = []
	for raw in keys:
		if not has(String(raw)):
			out.append(String(raw))
	return out
