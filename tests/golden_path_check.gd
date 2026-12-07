extends Node

# One shift, end to end, through the same state calls the applications use.
# The UI harness proves the shell; this proves a career can be worked, saved,
# upgraded and resumed without a human clicking anything.
#
#   godot --headless --path . res://tests/golden_path_check.tscn

var fails := 0

func _check(ok: bool, label: String) -> void:
	print(("PASS " if ok else "FAIL ") + label)
	if not ok:
		fails += 1

func _write_save(mode: String, data: Dictionary) -> void:
	var f := FileAccess.open(OSState.save_path_for(mode), FileAccess.WRITE)
	f.store_string(var_to_str(data))
	f.close()

func _ready() -> void:
	OSState.discard_save()
	OSState.session_ready = false
	OSState.start_session({"name": "Alex Johnson", "role": "Penetration Tester", "mode": "normal", "engagement": ""})
	_check(OSState.is_normal(), "session starts in normal mode")
	_check(String(OSState.mission["id"]) != "", "engagement has an id")
	_check(OSState.engagement_id != "", "an engagement pack resolved")
	# The engagement is seeded with the previous pass's work, not with a finished
	# delivery: the mission must still be open.
	_check(not OSState.mission_complete(), "a new engagement still has work to do")

	# The first-ten-minutes checklist is computed from real state, so the seeded
	# evidence already ticks one row. It must not be complete at the start.
	_check(int(OSState.onboarding_progress()["total"]) == 4, "onboarding lists four steps")
	_check(not bool(OSState.onboarding_progress()["complete"]), "onboarding is not already complete")
	OSState.note_app_opened("mail")
	OSState.note_app_opened("learning")
	_check(OSState.onboarding_step_done("brief"), "onboarding notices opened mail")
	_check(OSState.onboarding_step_done("guide"), "onboarding notices the learning guide")

	# Work every objective the way an application would record it, then file the
	# report. t7 objective 2 is the submission itself.
	for raw_task in OSState.tasks:
		var task: Dictionary = raw_task
		var tid := String(task["id"])
		var objectives: Array = task["objectives"]
		for i in range(objectives.size()):
			if tid == "t7" and i == 2:
				continue
			OSState._record(tid, i, "file", "Evidence for " + String(objectives[i]), "Collected while working " + tid + ".", "Terminal", "just now")
		if tid != "t7":
			_check(OSState.can_complete(tid), "objectives complete for " + tid)
	_check(OSState.onboarding_step_done("evidence"), "onboarding notices evidence")
	_check(OSState.report_submit(), "the report submits end to end")
	_check(bool(OSState._report_submitted), "submitted report is recorded")
	_check(OSState.evidence.size() > 0, "the engagement produced evidence")
	_check(OSState.mission_progress() >= 0.999, "every objective is done")
	_check(OSState.onboarding_progress()["complete"], "onboarding completes from real work")

	# Competencies and role fit read the same state.
	var profile := OSState.competency_profile()
	_check(profile.size() == OSState.COMPETENCY_DEFS.size(), "competency profile is complete")
	var any_positive := false
	for raw in profile:
		var entry: Dictionary = raw
		_check(int(entry["value"]) >= 0 and int(entry["value"]) <= 100, "competency bounded: " + String(entry["id"]))
		if int(entry["value"]) > 0:
			any_positive = true
	_check(any_positive, "competencies moved with the work")
	_check(OSState.role_fit("pentest") > 0, "role fit is computed")
	_check(OSState.career_score() > 0, "career score reacts to delivered work")

	# Save, replace the session, load the career back.
	_check(OSState.save_game(), "save writes")
	var saved_score := OSState.career_score()
	var saved_evidence := OSState.evidence.size()
	OSState.start_session({"name": "Someone Else", "role": "SOC Analyst", "mode": "normal"})
	_check(OSState.evidence.size() < saved_evidence, "a fresh session drops the old evidence")
	OSState.game_mode = "normal"
	OSState.session_ready = false
	_check(OSState.load_game(), "save loads back")
	_check(OSState.evidence.size() == saved_evidence, "evidence survives a reload")
	_check(OSState.career_score() == saved_score, "career score survives a reload")
	_check(OSState.resumed, "a loaded session is marked as resumed")

	# Assessment mode: the same lesson, scored without hints.
	OSState.game_mode = "learning"
	var lesson_id := "process_investigation"
	_check(OSState.learning_start_assessment(lesson_id), "an assessment starts")
	_check(OSState.learning_assessment_active(), "assessment state is active")
	OSState.learning_cancel_assessment()
	_check(not OSState.learning_assessment_active(), "an assessment can be cancelled")
	OSState.game_mode = "normal"

	# A v4 save must open, not vanish.
	var v4: Dictionary = OSState._payload()
	v4["version"] = 4
	var v4_settings: Dictionary = v4["settings"]
	v4_settings.erase("reduce_motion")
	v4_settings.erase("high_contrast")
	v4_settings.erase("sound_enabled")
	var v4_learning: Dictionary = v4["learning"]
	v4_learning.erase("assessments")
	v4_learning.erase("assessment")
	v4.erase("onboarding")
	v4.erase("engagement")
	_write_save("normal", v4)
	OSState.session_ready = false
	_check(OSState.load_game(), "a v4 save opens")
	_check(OSState.save_upgraded_from == 4, "the upgrade is reported")
	_check(OSState.has_save(), "the upgraded save is readable")
	_check(OSState.competency_profile().size() > 0, "an upgraded save still has a live profile")

	# A save from a newer build is refused with a reason, and left on disk.
	var future: Dictionary = OSState._payload()
	future["version"] = 99
	_write_save("normal", future)
	OSState.session_ready = false
	_check(not OSState.load_game(), "a newer save is refused")
	_check(OSState.save_issue != "", "the refusal explains itself")
	_check(OSState.has_save(), "the refused save is not deleted")

	# The shift reaches its boundary.
	OSState.session_ready = true
	for i in range(481):
		OSState.tick_shift(OSState.SHIFT_SECONDS_PER_MINUTE)
	_check(OSState.shift_over(), "the shift reaches its end")

	OSState.discard_save()
	print("GOLDEN_FAILS=%d" % fails)
	get_tree().quit(0 if fails == 0 else 1)
