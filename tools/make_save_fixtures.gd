extends Node

# Writes the old-format save files the golden path loads. They are generated
# from a real session and then stripped back to the shape each version had, so
# the migration test does not depend on a hand-written dictionary that could
# drift from the payload.
#
#   godot --headless --path . res://tools/make_save_fixtures.tscn
#
# Run this only when the payload shape changes; commit the output.

const OUT := "res://tests/fixtures"

func _ready() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT))
	OSState.discard_save()
	OSState.session_ready = false
	OSState.start_session({"name": "Fixture Analyst", "role": "SOC Analyst", "mode": "normal", "engagement": ""})
	OSState.collect_evidence("t3", 2, "file", "Fixture evidence", "Written by the fixture generator.", "Terminal")
	OSState.save_game()
	var full: Dictionary = OSState._payload()

	var v4: Dictionary = full.duplicate(true)
	v4["version"] = 4
	v4.erase("report_review")
	v4.erase("case")
	v4.erase("terminal")
	v4.erase("onboarding")
	v4.erase("engagement")
	var v4_settings: Dictionary = v4["settings"]
	v4_settings.erase("sound_enabled")
	v4_settings.erase("reduce_motion")
	v4_settings.erase("high_contrast")
	var v4_learning: Dictionary = v4["learning"]
	v4_learning.erase("assessments")
	v4_learning.erase("assessment")
	_write("save_v4.txt", v4)

	var v3: Dictionary = v4.duplicate(true)
	v3["version"] = 3
	v3.erase("objectives")
	v3.erase("reviewed")
	_write("save_v3.txt", v3)

	OSState.discard_save()
	print("FIXTURES_WRITTEN")
	get_tree().quit(0)

func _write(name: String, data: Dictionary) -> void:
	var path := OUT + "/" + name
	var f := FileAccess.open(path, FileAccess.WRITE)
	if f == null:
		push_error("Cannot write " + path)
		return
	f.store_string(var_to_str(data))
	f.close()
	print("WROTE %s %d bytes" % [path, FileAccess.get_file_as_bytes(path).size()])
