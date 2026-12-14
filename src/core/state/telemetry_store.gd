class_name TelemetryStore
extends RefCounted
## Owns the event log and the detection rules that read it, plus the pack's
## conditional events. The rules themselves stay in OSState, because evaluating
## them touches alerts and mail; only the data and its save slice live here.

var event_log: Array = []
var event_seq := 0
var detection_rules: Array = []
var incident_events: Array = []
var events_ready := false
var events_busy := false

func reset() -> void:
	event_log = []
	event_seq = 0
	detection_rules = []
	incident_events = []
	events_ready = false
	events_busy = false

func save_slice() -> Dictionary:
	return {
		"events": event_log.duplicate(true),
		"event_seq": event_seq,
		"detection": detection_rules.duplicate(true),
		"incident_events": incident_events.duplicate(true),
	}

func apply_slice(data: Dictionary) -> void:
	var saved_detection = data.get("detection")
	if typeof(saved_detection) == TYPE_ARRAY and not (saved_detection as Array).is_empty():
		var rules: Array = []
		for raw in (saved_detection as Array):
			if typeof(raw) == TYPE_DICTIONARY:
				rules.append((raw as Dictionary).duplicate(true))
		if not rules.is_empty():
			detection_rules = rules
	var ev_log = data.get("events")
	if typeof(ev_log) == TYPE_ARRAY:
		var saved_events: Array = []
		for raw in ev_log:
			if typeof(raw) != TYPE_DICTIONARY:
				continue
			saved_events.append((raw as Dictionary).duplicate(true))
		event_log = saved_events
		event_seq = maxi(int(data.get("event_seq", event_log.size())), event_log.size())

## The pack owns the event list; the save owns which events already ran. The
## caller rebuilds the pack's list and then passes the fired ids here, so a pack
## that gained an event after the save still carries it.
func restore_fired(fired_ids: Dictionary) -> void:
	for raw in incident_events:
		var event: Dictionary = raw
		if fired_ids.has(String(event.get("id", ""))):
			event["fired"] = true

func fired_ids_from_save(data: Dictionary) -> Dictionary:
	var fired: Dictionary = {}
	var saved_pack_events = data.get("incident_events")
	if typeof(saved_pack_events) != TYPE_ARRAY:
		return fired
	for raw in (saved_pack_events as Array):
		if typeof(raw) == TYPE_DICTIONARY:
			var saved_event: Dictionary = raw
			if bool(saved_event.get("fired", false)):
				fired[String(saved_event.get("id", ""))] = true
	return fired
