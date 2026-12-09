extends Node

# A budget with numbers, not a feeling. The shell builds the whole machine on
# first use, so a regression here is felt as a slow desktop, not as a failed
# assertion. The limits are generous on purpose: they catch a change that makes
# startup ten times slower, not normal machine-to-machine variation.
#
#   godot --headless --path . res://tools/perf_check.tscn

const SESSION_BUDGET_MS := 3000
const MISSION_BUDGET_MS := 800
const CONTENT_BUDGET_MS := 500

var fails := 0

func _check(ok: bool, label: String) -> void:
	print(("PASS " if ok else "FAIL ") + label)
	if not ok:
		fails += 1

func _ready() -> void:
	OSState.discard_save()
	OSState.session_ready = false
	var t0 := Time.get_ticks_msec()
	OSState.start_session({"name": "Perf Check", "role": "SOC Analyst", "mode": "normal", "engagement": ""})
	var session_ms := Time.get_ticks_msec() - t0
	print("PERF session_ms=%d" % session_ms)
	_check(session_ms < SESSION_BUDGET_MS, "session build under %d ms" % SESSION_BUDGET_MS)

	t0 = Time.get_ticks_msec()
	OSState._build_mission()
	var mission_ms := Time.get_ticks_msec() - t0
	print("PERF mission_ms=%d" % mission_ms)
	_check(mission_ms < MISSION_BUDGET_MS, "mission build under %d ms" % MISSION_BUDGET_MS)

	t0 = Time.get_ticks_msec()
	var lessons := LearningCatalog.lessons()
	var content_ms := Time.get_ticks_msec() - t0
	print("PERF content_ms=%d lessons=%d" % [content_ms, lessons.size()])
	_check(content_ms < CONTENT_BUDGET_MS, "content load under %d ms" % CONTENT_BUDGET_MS)

	t0 = Time.get_ticks_msec()
	OSState.save_game()
	var save_ms := Time.get_ticks_msec() - t0
	print("PERF save_ms=%d" % save_ms)
	_check(save_ms < 1500, "save under 1500 ms")

	OSState.discard_save()
	print("PERF_FAILS=%d" % fails)
	get_tree().quit(0 if fails == 0 else 1)
