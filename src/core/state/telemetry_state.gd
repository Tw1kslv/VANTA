class_name TelemetryState
extends RefCounted

# Event shaping. The log stays in OSState; this module only builds the row and
# ranks the levels, so every writer produces the same fields.

static func event(time: String, source: String, event_id: int, level: String, computer: String, message: String) -> Dictionary:
	return {"time": time, "source": source, "event_id": event_id, "level": level, "computer": computer, "message": message}

static func severity_weight(level: String) -> int:
	match level.to_lower():
		"critical":
			return 3
		"error":
			return 2
		"warning":
			return 1
	return 0
