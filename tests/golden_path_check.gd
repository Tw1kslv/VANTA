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
	# The case chain: four tools, one finding. It starts open and only the
	# fourth tool writes the objective.
	_check(not OSState.case_complete(), "the case starts open")
	OSState.note_app_opened("soc")
	OSState.filtered_events("All", "185.220.101.45")
	OSState.packets_matching("185.220.101.45")
	_check(not OSState.case_complete(), "three tools do not close the case")
	OSState.note_hash_checked("invoice_88213.pdf.exe")
	_check(OSState.case_complete(), "four tools close the case")
	_check(OSState.objective_done("t5", 3), "the case writes its objective")
	_check(OSState.onboarding_step_done("evidence"), "onboarding notices evidence")

	# --- Case File ----------------------------------------------------------
	# The overview, the timeline and the register read the session; only the
	# hypotheses are new state, and they are saved with it.
	var case_rows := OSState.case_timeline()
	_check(case_rows.size() > 4, "the case timeline merges the session's sources")
	var ordered := true
	var last_order := 99999
	var seen_sources: Dictionary = {}
	for raw in case_rows:
		var row: Dictionary = raw
		if int(row["order"]) > last_order:
			ordered = false
		last_order = int(row["order"])
		seen_sources[String(row["source"])] = true
	_check(ordered, "the timeline runs newest first")
	_check(seen_sources.size() >= 2, "the timeline joins more than one source")
	var alert_only := OSState.case_timeline("Alert")
	var alert_ok := not alert_only.is_empty()
	for raw in alert_only:
		if String((raw as Dictionary)["source"]) != "Alert":
			alert_ok = false
	_check(alert_ok, "the timeline filters by source")
	var register := OSState.case_evidence_register()
	_check(not register.is_empty(), "the evidence register lists the session's evidence")
	var register_ok := true
	for raw in register:
		var row: Dictionary = raw
		if String(row["id"]) == "" or String(row["case"]) == "" or String(row["integrity"]) == "":
			register_ok = false
	_check(register_ok, "every evidence row carries an id, a case and an integrity state")
	var overview := OSState.case_overview()
	_check(String(overview["id"]) != "" and String(overview["client"]) != "", "the case overview names the case and the client")
	_check(not (overview["hosts"] as Array).is_empty(), "the case overview lists the estate")
	_check(OSState.case_add_hypothesis("  ").is_empty(), "an empty hypothesis is refused")
	var hypothesis := OSState.case_add_hypothesis("The beacon came from the invoice lure")
	_check(not hypothesis.is_empty(), "a hypothesis can be recorded")
	_check(String(hypothesis["status"]) == "Open", "a new hypothesis starts open")
	var hypothesis_id := String(hypothesis["id"])
	_check(not OSState.case_set_hypothesis(hypothesis_id, "Maybe"), "an unknown hypothesis status is refused")
	_check(OSState.case_set_hypothesis(hypothesis_id, "Confirmed"), "a hypothesis can be confirmed")
	var latest_evidence := OSState.case_latest_evidence_id()
	_check(latest_evidence != "", "the register can name the latest evidence")
	_check(OSState.case_link_evidence(hypothesis_id, latest_evidence), "evidence can be linked to a hypothesis")
	_check(not OSState.case_link_evidence(hypothesis_id, "EV-999"), "unknown evidence is not linked")
	_check(OSState.report_submit(), "the report submits end to end")
	_check(bool(OSState._report_submitted), "submitted report is recorded")
	_check(OSState.evidence.size() > 0, "the engagement produced evidence")
	_check(OSState.mission_progress() >= 0.999, "every objective is done")
	_check(OSState.onboarding_progress()["complete"], "onboarding completes from real work")

	# The report review reads the delivered work, not the wording.
	var review := OSState.report_review()
	_check(int(review["score"]) >= 75, "a complete delivery scores well")
	_check(String(review["grade"]) != "Weak", "a complete delivery is not graded weak")
	_check((review["checks"] as Array).size() >= 6, "the review lists its checks")
	_check(not OSState.report_review_saved().is_empty(), "the submitted review is kept")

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
	var reloaded_notes := OSState.case_hypotheses()
	_check(reloaded_notes.size() == 1, "hypotheses survive a reload")
	if not reloaded_notes.is_empty():
		var reloaded: Dictionary = reloaded_notes[0]
		_check(String(reloaded["status"]) == "Confirmed", "a hypothesis keeps its status")
		_check((reloaded["evidence"] as Array).has(latest_evidence), "a hypothesis keeps the evidence it cites")

	# Format 7: triage, containment and validation are part of the session.
	var queued: Dictionary = OSState.alert_rows("New", "")[0]
	var queued_id := String(queued["id"])
	OSState.triage_alert(queued_id, "Investigating", "analyst")
	OSState.contain("ip", "198.51.100.77")
	_check(OSState.is_ip_blocked("198.51.100.77"), "a block is session state")
	_check(OSState.save_game(), "the SOC surface saves")
	OSState.session_ready = false
	_check(OSState.load_game(), "a format 7 save loads")
	_check(int(OSState._payload()["version"]) == 14, "the save format is 14")
	_check(OSState.is_ip_blocked("198.51.100.77"), "a blocked address survives a reload")
	_check(String(OSState.alert_by_id(queued_id)["status"]) == "Investigating", "triage survives a reload")

	# Format 8 adds the Case File's hypotheses. A format 7 save opens with none,
	# and keeps everything it already had.
	var v7: Dictionary = OSState._payload()
	v7["version"] = 7
	v7.erase("casefile")
	_write_save("normal", v7)
	OSState.session_ready = false
	_check(OSState.load_game(), "a format 7 save opens")
	_check(OSState.save_upgraded_from == 7, "the format 7 upgrade is reported")
	_check(OSState.case_hypotheses().is_empty(), "an upgraded save starts with no hypotheses")
	_check(OSState.is_ip_blocked("198.51.100.77"), "an upgraded save keeps its containment")

	# Format 9 adds discovery. A range a scan reached survives a reload; a
	# format 8 save opens with no client range scanned yet.
	_check(not OSState.is_discovered("10.20.8.10"), "the client range starts unknown")
	_check(OSState.discover_subnet("10.20.8.0/24") >= 1, "a scan finds the client range")
	_check(OSState.is_discovered("10.20.8.10"), "discovery makes a client host known")
	_check(OSState.save_game(), "the session with discovery saves")
	OSState.session_ready = false
	_check(OSState.load_game(), "the save with discovery loads")
	_check(OSState.is_discovered("10.20.8.10"), "discovery survives a reload")
	var v8: Dictionary = OSState._payload()
	v8["version"] = 8
	v8.erase("topology")
	_write_save("normal", v8)
	OSState.session_ready = false
	_check(OSState.load_game(), "a format 8 save opens")
	_check(OSState.save_upgraded_from == 8, "the format 8 upgrade is reported")
	_check(not OSState.is_discovered("10.20.8.10"), "an upgraded save starts with no scanned range")
	_check(OSState.is_ip_blocked("198.51.100.77"), "a format 8 save keeps its containment")

	# The domain is the permission engine's other half: a share is gated by the
	# domain group that owns it, then by the folder ACL, then by policy.
	var finance_unc := ""
	var public_unc := ""
	for raw in OSState.share_rows():
		var row: Dictionary = raw
		if String(row["name"]) == "Finance":
			finance_unc = String(row["unc"])
		if String(row["name"]) == "Public":
			public_unc = String(row["unc"])
	_check(finance_unc == "\\\\fs-01\\Finance", "the file server publishes its Finance share")
	_check(public_unc != "", "the file server publishes its Public share")
	_check(OSState.domain_groups_for("r.okada").has("Finance"), "domain membership is transitive")
	_check(OSState.domain_groups_for("r.okada").has("Domain Users"), "a parent group is inherited")
	var insider := OSState.share_effective(finance_unc, "r.okada")
	_check(bool(insider.get("allowed", false)), "a member of the owning group opens the share")
	_check(String(insider.get("share_level", "")) == "Change" and String(insider.get("filesystem", "")) != "None", "share and folder permission are reported separately")
	var outsider := OSState.share_effective(finance_unc, "helpdesk")
	_check(not bool(outsider.get("allowed", true)), "an account outside the group is refused")
	_check(String(outsider.get("reason", "")).contains("Finance"), "the refusal names the owning group")
	_check(OSState.read_share_file(finance_unc, "payroll_2026.csv", "r.okada").contains("r.okada"), "a member reads a file inside the share")
	OSState.last_denial = ""
	_check(OSState.read_share_file(finance_unc, "payroll_2026.csv", "helpdesk") == "", "an outsider reads nothing")
	_check(OSState.last_denial.contains("Finance"), "the read refusal explains itself")
	# Joining the group moves access on every share that group owns.
	_check(OSState.add_domain_member("Finance", OSState.session_user()) == "", "the analyst can join a domain group")
	_check(bool(OSState.share_effective(finance_unc).get("allowed", false)), "the new member opens the share")
	# The folder ACL is a second gate under the share permission.
	var share_path := String(OSState.share_effective(finance_unc).get("path", ""))
	_check(OSState.set_acl_entry(share_path, "Finance", "Read", false), "a folder deny entry is written")
	var denied := OSState.share_effective(finance_unc, "r.okada")
	_check(not bool(denied.get("allowed", true)) and String(denied.get("reason", "")).contains("ACL"), "the folder ACL refuses under an allowed share")
	_check(String(denied.get("share_level", "")) == "Change", "the share permission itself is unchanged")
	OSState.remove_acl_entry(share_path, "Finance")
	# A policy linked to the server OU reaches every joined server.
	var policy_servers := OSState.policy_hosts("Share access restriction")
	_check(policy_servers.size() >= 2, "one policy applies to more than one server")
	_check(OSState.set_group_policy_enabled("Share access restriction", true), "the share policy can be enabled")
	var restricted := OSState.share_effective(public_unc, "helpdesk")
	_check(not bool(restricted.get("allowed", true)) and String(restricted.get("reason", "")).contains("Group Policy"), "an enabled policy refuses the share with its reason")
	OSState.set_group_policy_enabled("Share access restriction", false)
	_check(bool(OSState.share_effective(public_unc, "helpdesk").get("allowed", false)), "disabling the policy restores the share")
	# A mapped drive is session state.
	_check(OSState.map_drive("Z:", finance_unc) == "", "a share maps to a drive letter")
	_check(OSState.share_sessions.size() == 1, "the mapping opens a session")
	_check(OSState.save_game(), "the mapped drive saves")
	OSState.session_ready = false
	_check(OSState.load_game(), "the save with a drive mapping loads")
	_check(OSState.drive_mappings.size() == 1 and OSState.share_sessions.size() == 1, "the drive and its session survive a reload")
	_check(OSState.unmap_drive("Z:"), "a drive can be disconnected")

	# Format 9 saves open with the seeded domain and nothing mapped.
	var v9: Dictionary = OSState._payload()
	v9["version"] = 9
	v9.erase("domain")
	_write_save("normal", v9)
	OSState.session_ready = false
	_check(OSState.load_game(), "a format 9 save opens")
	_check(OSState.save_upgraded_from == 9, "the format 9 upgrade is reported")
	_check(not OSState.shares.is_empty(), "an upgraded save still has its domain")
	_check(OSState.drive_mappings.is_empty(), "an upgraded save starts with no mapped drive")

	# The campaign runs on the clock, not on a script.
	var campaign_minutes := OSState.shift_minutes
	OSState.shift_minutes = 125.0
	OSState.advance_campaign()
	_check(bool(OSState.campaign.get("sent", false)), "the lure arrives at 11:00")
	OSState.shift_minutes = 215.0
	OSState.advance_campaign()
	_check(bool(OSState.campaign.get("clicked", false)), "an unhandled lure is opened at 12:30")
	_check(int(OSState.event_log[0]["event_id"]) == 4688, "the click spawns a process event")
	OSState.campaign = {}
	OSState.shift_minutes = campaign_minutes
	OSState.collect_evidence("t4", -1, "finding", "Harness finding", "No digest yet", "Harness")
	_check(OSState.has_hash_evidence() or bool(OSState.campaign.get("hash_nudge", false)), "the team asks for a digest when a finding has none")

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

	# Checked-in old-format saves: the same bytes on every machine, so the
	# upgrade path is proven against a file, not only a dictionary built here.
	for fixture in [["res://tests/fixtures/save_v3.txt", 3], ["res://tests/fixtures/save_v4.txt", 4]]:
		var path := String(fixture[0])
		var from := int(fixture[1])
		_check(FileAccess.file_exists(path), "fixture exists: " + path)
		if not FileAccess.file_exists(path):
			continue
		var parsed_fixture = str_to_var(FileAccess.get_file_as_string(path))
		_check(typeof(parsed_fixture) == TYPE_DICTIONARY, "fixture parses: " + path)
		if typeof(parsed_fixture) != TYPE_DICTIONARY:
			continue
		var fixture_data: Dictionary = parsed_fixture
		_check(int(fixture_data["version"]) == from, "fixture is format %d" % from)
		_write_save("normal", fixture_data)
		OSState.session_ready = false
		_check(OSState.load_game(), "fixture opens: format %d" % from)
		_check(OSState.save_upgraded_from == from, "fixture upgrade reported: format %d" % from)
		_check(OSState.evidence.size() > 0, "fixture keeps its evidence: format %d" % from)
		_check(OSState.career_score() > 0, "fixture keeps its career: format %d" % from)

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

	# The day advances only when the player asks for it, and a delivered
	# engagement hands over to the other pack with open work.
	var day_before := OSState.shift_day
	var pack_before := OSState.engagement_id
	OSState.save_game()
	OSState.session_ready = false
	_check(OSState.load_game(), "a finished shift loads")
	_check(OSState.shift_day == day_before, "loading does not advance the day")
	_check(OSState.shift_over(), "the loaded shift is still over")
	_check(OSState.begin_next_day(), "the next day starts on request")
	_check(OSState.shift_day == day_before + 1, "the day advanced once")
	_check(not OSState.shift_over(), "the new day has a full clock")
	_check(OSState.engagement_id == pack_before, "an open engagement continues on the next day")
	# A delivered engagement closes and the next day opens the other pack. The
	# fixture session is not delivered, so mark it delivered for this branch.
	OSState._report_submitted = true
	OSState.shift_minutes = float(OSState.SHIFT_LENGTH_MIN)
	_check(OSState.begin_next_day(), "the day after a delivery starts")
	_check(OSState.engagement_id != pack_before, "a delivered engagement hands over to the next pack")
	_check(not OSState.mission_complete(), "the new engagement has open work")

	# Engagement packs carry their own scenario now. The loader must find a file
	# per pack, fill in the player tokens, and keep the two briefs apart, or the
	# hand-over would read as a copy of the same day.
	var pack_ids := EngagementCatalog.scenario_ids()
	_check(pack_ids.size() >= 2, "every pack is listed for the scenario loader")
	var first_mail := ""
	var second_mail := ""
	for i in range(pack_ids.size()):
		var pid := String(pack_ids[i])
		_check(EngagementCatalog.has_scenario(pid), "pack has a scenario file: " + pid)
		var data := EngagementCatalog.scenario(pid)
		_check(not data.is_empty(), "scenario loads: " + pid)
		var mail_rows: Array = data.get("mail", [])
		_check(not mail_rows.is_empty(), "scenario carries mail: " + pid)
		if not mail_rows.is_empty():
			var body := String((mail_rows[0] as Dictionary).get("body", ""))
			_check(not body.contains("{"), "scenario tokens are filled in: " + pid)
			if i == 0:
				first_mail = body
			elif i == 1:
				second_mail = body
	_check(first_mail != second_mail, "the two packs mail different briefs")
	_check(EngagementCatalog.scenario("NO-SUCH-PACK").is_empty(), "an unknown pack has no scenario")

	OSState.discard_save()
	# The loader only matters if a session actually opens on the pack's data.
	OSState.start_session({"engagement": "VANTA-2026-0433", "seed": 0})
	_check(OSState.engagement_id == "VANTA-2026-0433", "a session opens on the named pack")
	_check(OSState.project["title"] == "Internal Exposure Review", "the pack framing reaches the mission")
	_check(String(OSState.mail[0]["subject"]).contains("Internal review"), "the pack's own mail reaches the session")
	_check(String(OSState.host_by_ip("10.20.4.31")["hostname"]) == "acme-app-01", "the pack's hosts are the ones in play")
	_check(OSState.vulnerabilities.size() == 8, "the pack's findings are the ones in play")
	# Probes, the case, the client folder and the campaign timeline are pack
	# data, not literals in os_state.gd.
	var pack_scenario := EngagementCatalog.scenario("VANTA-2026-0433")
	_check(not (pack_scenario.get("vuln_probes", {}) as Dictionary).is_empty(), "the pack carries its validation probes")
	_check(not OSState.vuln_probe("VANTA-001").is_empty(), "a finding probe is read from the pack")
	_check(OSState.client_folder() == String(pack_scenario.get("client_folder", "")), "the client folder comes from the pack")
	_check(OSState.report_path().begins_with(OSState.client_folder() + "/"), "the report is written in the pack's client folder")
	_check(OSState.case_indicators().size() >= 4, "the pack carries its case indicators")
	_check(OSState.campaign_plan().has("lure"), "the pack carries the campaign lure")

	# Scan profiles: a full scan finds a high port and is loud, a decoder and a
	# password audit turn the encoded strings into answers, and a remote desktop
	# summarises the operating system it is actually running.
	_check(not OSState.hidden_services("10.20.4.31").is_empty(), "the pack hides high ports for the full scan")
	var ports_before := OSState.open_ports("10.20.4.31").size()
	OSState.reveal_services("10.20.4.31")
	_check(OSState.open_ports("10.20.4.31").size() == ports_before + 1, "a full scan reveals a hidden high port")
	var alerts_before := OSState.alerts.size()
	OSState.raise_aggressive_scan("10.20.4.0/24")
	_check(OSState.alerts.size() == alerts_before + 1, "an aggressive scan raises a SOC alert")
	_check(OSState.crack_digest("057ba03d6c44104863dc7361fe4578965d1887360f90a0895882e58a6248fc86") == "changeme", "the password audit recovers a weak secret")
	_check(not OSState.remote_system_summary("10.20.4.31").is_empty(), "a remote desktop has an OS summary")
	# Chat replies read the machine, so a named host or address gets a real
	# answer instead of the same line on every channel.
	_check(String(OSState.chat_reply("acme-assessment", "Is 10.20.4.31 still exposed?").get("text", "")).contains("acme-app-01"), "chat answers a host address from state")
	_check(String(OSState.chat_reply("acme-assessment", "CVE-2024-1234 on the wiki").get("name", "")) == "Yuki Tanaka", "chat answers a CVE with intel")
	_check(not String(OSState.chat_reply("random", "morning").get("text", "")).is_empty(), "chat still answers a plain message")

	# SSH remediation parity: the remote tree takes the same write verbs as the
	# local one, so a finding can be fixed over the wire.
	var remote := "10.20.4.31"
	_check(OSState.remote_make_folder(remote, "/tmp/vanta-check"), "a remote folder can be created")
	_check(OSState.remote_write_file(remote, "/tmp/vanta-check/notes.txt", "patched"), "a remote file can be written")
	_check(OSState.remote_read_file(remote, "/tmp/vanta-check/notes.txt") == "patched", "the written remote file reads back")
	_check(OSState.remote_copy(remote, "/tmp/vanta-check/notes.txt", "/tmp/vanta-check/copy.txt") == "", "a remote file can be copied")
	_check(OSState.remote_move(remote, "/tmp/vanta-check/copy.txt", "/tmp/vanta-check/moved.txt") == "", "a remote file can be moved")
	_check(	OSState.remote_delete(remote, "/tmp/vanta-check") == "", "a remote folder can be removed")
	_check(OSState.remote_resolve(remote, "/tmp/vanta-check").is_empty(), "the removed remote folder is gone")

	# Career-track packs: a track picks the pack it belongs to, and an incident
	# pack closes on containment instead of a report.
	_check(not EngagementCatalog.packs_for_track("blue").is_empty(), "the blue track has a pack")
	var incident_id := EngagementCatalog.pack_for_track("blue")
	_check(EngagementCatalog.victory(incident_id) == "incident", "the blue track opens the incident pack")
	_check(EngagementCatalog.victory("VANTA-2026-0417") == "report", "an assessment pack still closes on a report")
	_check(EngagementCatalog.pack_for_track("blue", incident_id) != incident_id, "a delivered pack hands over to another one")
	OSState.discard_save()
	OSState.session_ready = false
	OSState.start_session({"name": "Dana Reyes", "role": "SOC Analyst", "mode": "normal", "engagement": ""})
	_check(OSState.engagement_id == incident_id, "a SOC analyst opens on the incident pack")
	_check(OSState.career["path"] == "blue", "the session keeps the chosen track")
	_check(OSState.is_incident(), "the incident pack is marked as an incident")
	_check(not OSState.mission_complete(), "the incident starts open")
	_check(not OSState.report_submit(), "an incident pack refuses the report path")
	_check(OSState.tasks.size() >= 5, "the incident pack carries its own tasks")
	_check(OSState.open_alert_count() > 0, "the incident queue starts with open alerts")
	_check(not OSState.objective_done("t1", 0), "the queue objective starts open")
	OSState.note_app_opened("soc")
	_check(OSState.objective_done("t1", 0), "reading the queue earns its objective")
	for raw_alert in OSState.alerts.duplicate():
		OSState.triage_alert(String((raw_alert as Dictionary)["id"]), "Closed")
	_check(OSState.open_alert_count() == 0, "the queue can be cleared")
	_check(OSState.objective_done("t1", 1), "closing an alert earns its objective")
	_check(OSState.contain("ip", "185.220.101.45").contains("blocked"), "the callback address is blocked")
	_check(OSState.objective_done("t2", 0), "blocking the address earns its objective")
	_check(not OSState.mission_complete(), "the incident stays open while the host is live")
	_check(OSState.contain("host", "acme-app-01").contains("isolated"), "the beacon host is isolated")
	_check(OSState.objective_done("t3", 0), "isolating the host earns its objective")
	OSState.toggle_scheduled_task("telemetry", false)
	_check(OSState.objective_done("t3", 1), "removing the persistence earns its objective")
	_check(OSState.incident_contained(), "containment holds when the queue, the host and the persistence agree")
	OSState.note_app_opened("soc")
	OSState.filtered_events("All", "185.220.101.45")
	OSState.packets_matching("185.220.101.45")
	OSState.note_hash_checked("invoice_88213.pdf.exe")
	_check(OSState.objective_done("t4", 0), "the case chain earns the correlation objective")
	_check(OSState.objective_done("t5", 0), "containment writes the handover")
	_check(OSState.mission_complete(), "the incident closes on containment")
	_check(OSState.engagement_won(), "a contained incident counts as delivered")

	# A second world: the fintech pack must land its own files, hosts, pages
	# and segmentation, with no ACME document in the client folder.
	OSState.discard_save()
	OSState.session_ready = false
	OSState.start_session({"name": "Rae Okafor", "role": "Penetration Tester", "mode": "normal", "engagement": "VANTA-2026-0478"})
	_check(OSState.engagement_id == "VANTA-2026-0478", "a named pack opens that pack")
	_check(OSState.client_folder() == "/Documents/Clients/Meridian", "the fintech pack moves the client folder")
	var mer_scope := OSState.read_file("/Documents/Clients/Meridian/scope_of_work.txt")
	_check(mer_scope.contains("Meridian Pay"), "the client folder holds the pack's own scope document")
	_check(not mer_scope.contains("ACME"), "the fintech scope does not carry ACME's text")
	_check(OSState.hosts.size() >= 7, "the fintech pack brings its own estate")
	_check(OSState.tasks.size() == 7, "the report pack carries seven tasks")
	_check(OSState.vulnerabilities.size() == 4, "the fintech pack carries its own findings")
	_check(not OSState.web_page("meridian/home").is_empty(), "the pack adds its own web page")
	_check(not OSState.web_site("meridian").is_empty(), "the pack adds its own site")
	_check(OSState.ip_in_cidr("10.50.99.10", "10.50.99.0/24"), "a /24 match is exact")
	_check(not OSState.ip_in_cidr("10.50.4.10", "10.50.99.0/24"), "a neighbour range does not match")
	_check(OSState.route_problem("10.20.4.17", "10.50.99.10") != "", "the staging range is not routed from the desk")
	_check(OSState.route_problem("10.50.4.20", "10.50.99.10") == "", "the app host is the way into staging")
	# Phase 2: the map is the network. Segments, discovery, route tables and
	# DNS are state the terminal and the map read from the same place.
	var topo: Dictionary = OSState.topology()
	_check((topo["segments"] as Array).size() >= 3, "the topology lists every segment")
	_check((topo["links"] as Array).size() > 0, "the topology links its hosts")
	var staging: Dictionary = {}
	for raw in (topo["segments"] as Array):
		if String((raw as Dictionary)["cidr"]) == "10.50.99.0/24":
			staging = raw
	_check(not staging.is_empty(), "the staging range is its own segment")
	_check(int(staging.get("unknown", 0)) >= 1, "a range no scan reached starts unknown")
	_check(not OSState.is_discovered("10.50.99.10"), "the staging database is unknown before discovery")
	_check(OSState.discover_subnet("10.50.99.0/24") >= 1, "a scan reveals the staging host")
	_check(OSState.is_discovered("10.50.99.10"), "the staging database is known after discovery")
	_check(OSState.discover_subnet("10.50.99.0/24") == 0, "a second scan finds nothing new")
	var table := OSState.route_table("mer-gw-01")
	_check(table.size() >= 2, "a router carries a route table")
	var jump_row := false
	for raw in table:
		if String((raw as Dictionary)["network"]) == "10.50.99.0/24":
			jump_row = String((raw as Dictionary)["via"]) == "mer-app-01"
	_check(jump_row, "the staging route names its jump host")
	_check(String(OSState.route_choice("10.50.4.20", "10.50.99.10")["problem"]) == "", "the app host's table carries the staging route")
	_check(String(OSState.route_choice("10.20.4.17", "10.50.99.10")["problem"]) != "", "the desk table has no route into staging")
	var internal := OSState.dns_lookup("mer-app-01")
	_check(String(internal.get("value", "")) == "10.50.4.20", "the internal zone answers a host name")
	_check(OSState.dns_lookup("missing-host").is_empty(), "an unknown name has no record")
	var probe := OSState.validate_vuln("VANTA-203")
	_check(bool(probe.get("ok", false)), "a staged finding validates from the app host")
	_check(bool(OSState.confirm_vuln("VANTA-203").get("ok", false)), "a validated staged finding is confirmed")

	# A second report world and a fix written over SSH: the scanner reads the
	# remediated status, not a second progress track.
	OSState.discard_save()
	OSState.session_ready = false
	OSState.start_session({"name": "Rae Okafor", "role": "Penetration Tester", "mode": "normal", "engagement": "VANTA-2026-0417"})
	_check(OSState.read_file("/Documents/Clients/ACME/scope_of_work.txt").contains("VANTA-2026-0417"), "the assessment pack still opens its own files")
	OSState.remote_write_file("10.20.4.31", "/opt/tomcat/conf/tomcat-users.xml", "<tomcat-users>\n</tomcat-users>\n")
	_check(String(OSState.vuln_by_id("VANTA-001").get("status", "")) == "Remediated", "removing the default account remediates the finding")
	_check(OSState.reviewed_vulns.has("VANTA-001"), "the remediated finding is reviewed")

	# Healthcare incident: a third estate, its own client folder and a
	# containment win that does not depend on ACME host names.
	OSState.discard_save()
	OSState.session_ready = false
	OSState.start_session({"name": "Rae Okafor", "role": "SOC Analyst", "mode": "normal", "engagement": "VANTA-2026-0462"})
	_check(OSState.is_incident(), "the clinic pack is an incident")
	_check(OSState.client_folder() == "/Documents/Clients/Northgate", "the clinic pack moves the client folder")
	_check(not OSState.resolve("/Documents/Clients/Northgate/ransomware_notes.md").is_empty(), "the clinic file set is seeded")
	_check(OSState.hosts.size() >= 7, "the clinic pack brings its own estate")
	OSState.triage_alert("AL-01", "Closed")
	OSState.triage_alert("AL-02", "Closed")
	OSState.triage_alert("AL-03", "Closed")
	OSState.triage_alert("AL-04", "Closed")
	OSState.triage_alert("AL-05", "Closed")
	OSState.contain("ip", "45.155.205.233")
	OSState.contain("host", "recv-03")
	OSState.toggle_scheduled_task("telemetry", false)
	# The ransomware pack starts with an encrypted share, so containment alone is
	# not the win: the restorable copy is.
	_check(not OSState.incident_contained(), "the clinic stays open while the share is encrypted")
	_check(OSState.read_file("/Shares/PatientAdmin/patients_2026.csv").contains("encrypted"), "the locked share is unreadable")
	_check(OSState.encrypted_paths.size() == 2, "both patient files are locked")
	var patient_jobs := OSState.backup_rows()
	_check(not patient_jobs.is_empty(), "the clinic has a backup job")
	var clinic_job: Dictionary = patient_jobs[0]
	_check(int(clinic_job["rpo_minutes"]) > 0 and int(clinic_job["rto_minutes"]) > 0, "the job states its RPO and RTO")
	var summary := OSState.backup_summary()
	_check(int(summary["versions"]) >= 2, "the job keeps more than one version")
	_check(String(summary["status"]) == "At risk", "the backup view reports the encrypted share")
	var clinic_versions := OSState.backup_versions(String(clinic_job["id"]))
	_check(OSState.verify_backup(String(clinic_job["id"])).contains("verified"), "an integrity check passes")
	_check(OSState.send_backup_offsite(String(clinic_job["id"])).contains("off-site"), "a version can be copied off site")
	var clean_version := String((clinic_versions[0] as Dictionary)["id"])
	_check(OSState.restore_backup(clean_version).contains("Restored"), "a clean version restores the share")
	_check(OSState.encrypted_paths.is_empty(), "no file stays encrypted after a restore")
	_check(OSState.read_file("/Shares/PatientAdmin/patients_2026.csv").contains("NG-1001"), "the restored file reads its real content")
	_check(OSState.objective_done("t6", 0), "the restore earns its objective")
	_check(OSState.incident_contained(), "the clinic incident closes on containment and a restore")
	_check(OSState.save_game(), "the restored session saves")
	OSState.session_ready = false
	_check(OSState.load_game(), "the restored session loads")
	_check(OSState.encrypted_paths.is_empty() and OSState.incident_contained(), "a reload does not re-encrypt the restored share")

	# The insider pack carries a DNS zone with a stale record. The answer is the
	# record, not the asset list, so the wrong address is visible in nslookup.
	OSState.discard_save()
	OSState.session_ready = false
	OSState.start_session({"name": "Rae Okafor", "role": "SOC Analyst", "mode": "normal", "engagement": "VANTA-2026-0485"})
	var stale := OSState.dns_lookup("files.halden.example")
	_check(String(stale.get("value", "")) == "192.168.50.99", "a stale A record answers with its own address")
	_check(String(OSState.host_by_name("hal-fs-01").get("ip", "")) == "192.168.50.20", "the real file server sits elsewhere")
	var mx := OSState.dns_lookup("halden.example", "MX")
	_check(String(mx.get("type", "")) == "MX" and String(mx.get("value", "")) == "mail.halden.example", "an MX record resolves")
	var txt := OSState.dns_lookup("halden.example", "TXT")
	_check(String(txt.get("type", "")) == "TXT" and String(txt.get("value", "")).contains("spf1"), "a TXT record resolves")
	var alias := OSState.dns_lookup("portal.halden.example", "A")
	_check(String(alias.get("value", "")) == "192.168.50.60", "a CNAME chain reaches its address")

	# --- Detection rules and conditional events ------------------------------
	# A rule is tested against events the session actually appended, so the
	# seeded log cannot fire it. Two failures stay quiet; the third fires once.
	OSState.discard_save()
	OSState.session_ready = false
	OSState.start_session({"name": "Rae Okafor", "role": "SOC Analyst", "mode": "normal", "engagement": "VANTA-2026-0462"})
	var rule_rows := OSState.detection_rule_rows()
	_check(rule_rows.size() >= 3, "the SOC ships detection rules")
	var logon_rule := OSState.detection_rule("dr-logon")
	_check(not logon_rule.is_empty() and bool(logon_rule["enabled"]), "the logon rule starts enabled")
	_check(OSState.set_detection_rule("dr-logon", {"threshold": 3}), "a rule threshold can be edited")
	_check(not OSState.set_detection_rule("dr-logon", {"severity": "Urgent"}), "an unknown severity is refused")
	var alerts_before_rule := OSState.alerts.size()
	OSState.log_event("Security", 4625, "Warning", OSState.machine_name, "Harness failed sign-in one.")
	OSState.log_event("Security", 4625, "Warning", OSState.machine_name, "Harness failed sign-in two.")
	_check(not bool(OSState.detection_rule("dr-logon")["fired"]), "two failures stay below the threshold")
	OSState.log_event("Security", 4625, "Warning", OSState.machine_name, "Harness failed sign-in three.")
	_check(bool(OSState.detection_rule("dr-logon")["fired"]), "the third failure fires the rule")
	_check(OSState.alerts.size() == alerts_before_rule + 1, "the rule appends one alert")
	_check(String(OSState.alert_rows("All", "Detection: Failed logon spike")[0]["severity"]) == "High", "the alert carries the rule severity")
	_check(OSState.test_detection_rule("dr-logon") >= 3, "a rule test counts the matching log entries")
	# A disabled rule counts nothing and raises nothing.
	OSState.set_detection_rule("dr-logon", {"enabled": false})
	OSState.rearm_detection_rule("dr-logon")
	var quiet_before := OSState.alerts.size()
	OSState.log_event("Security", 4625, "Warning", OSState.machine_name, "Harness failed sign-in four.")
	_check(OSState.alerts.size() == quiet_before and not bool(OSState.detection_rule("dr-logon")["fired"]), "a disabled rule stays silent")
	OSState.set_detection_rule("dr-logon", {"enabled": true})
	# The pack event waits for the clock and only fires while alerts are open.
	var clinic_mail := OSState.mail.size()
	OSState.shift_minutes = 241.0
	_check(OSState.evaluate_incident_events("time", {}) >= 1, "the clinic follow-up event fires on the clock")
	_check(OSState.conditional_event_fired("northgate-followup"), "the clinic event is marked as fired")
	_check(OSState.mail.size() == clinic_mail + 1, "the event delivers its mail")
	_check(OSState.evaluate_incident_events("time", {}) == 0, "a fired event does not run twice")

	# The second wave: leaving recv-03 live past minute 150 lets the payload
	# reach the clinical notes. Isolating the host first prevents it.
	OSState.discard_save()
	OSState.session_ready = false
	OSState.start_session({"name": "Rae Okafor", "role": "SOC Analyst", "mode": "normal", "engagement": "VANTA-2026-0462"})
	_check(not OSState.read_file("/Shares/ClinicalNotes/clinical_notes_week.csv").contains("encrypted"), "the clinical notes start readable")
	OSState.shift_minutes = 149.0
	_check(OSState.evaluate_incident_events("time", {}) == 0, "the second wave waits for its minute")
	var wave_alerts := OSState.alerts.size()
	OSState.shift_minutes = 150.0
	_check(OSState.evaluate_incident_events("time", {}) >= 1, "the second wave fires after minute 150")
	_check(OSState.read_file("/Shares/ClinicalNotes/clinical_notes_week.csv").contains("encrypted"), "the payload reaches the second share")
	_check(OSState.encrypted_paths.size() == 4, "both shares are locked")
	_check(OSState.alerts.size() == wave_alerts + 1, "the second wave raises an alert")

	OSState.discard_save()
	OSState.session_ready = false
	OSState.start_session({"name": "Rae Okafor", "role": "SOC Analyst", "mode": "normal", "engagement": "VANTA-2026-0462"})
	OSState.contain("host", "recv-03")
	OSState.shift_minutes = 150.0
	OSState.evaluate_incident_events("time", {})
	_check(not OSState.read_file("/Shares/ClinicalNotes/clinical_notes_week.csv").contains("encrypted"), "isolating the host prevents the second wave")

	# The mailbox is state: the Kestrel rule and consent are removed from the
	# Mail app and the objective closes from that action, not from a probe.
	OSState.discard_save()
	OSState.session_ready = false
	OSState.start_session({"name": "Rae Okafor", "role": "SOC Analyst", "mode": "normal", "engagement": "VANTA-2026-0446"})
	var mailbox := OSState.mailbox_state()
	_check(OSState.mailbox_has_case(), "the BEC pack carries a mailbox")
	_check((mailbox["rules"] as Array).size() == 1 and (mailbox["consents"] as Array).size() == 1, "the mailbox has one rule and one consent")
	var rule_id := String(((mailbox["rules"] as Array)[0] as Dictionary)["id"])
	var consent_id := String(((mailbox["consents"] as Array)[0] as Dictionary)["id"])
	_check(OSState.mailbox_delete_rule(rule_id).contains("removed"), "the forwarding rule can be removed")
	_check(OSState.objective_done("t3", 0), "removing the rule closes its objective")
	_check(OSState.mailbox_delete_rule(rule_id).contains("already"), "a removed rule cannot be removed twice")
	_check(OSState.mailbox_revoke_consent(consent_id).contains("revoked"), "the OAuth consent can be revoked")
	_check(OSState.objective_done("t4", 0), "revoking the consent closes its objective")
	# Item 11: one round trip now crosses all four state owners. Each one is
	# changed through the public API, saved and read back through the same API.
	OSState.log_event("Endpoint", 9001, "Info", OSState.machine_name, "Round-trip marker written before the save.")
	_check(OSState.set_account_enabled("svc_backup", false), "an account can be disabled for the round trip")
	var triaged_id := String((OSState.alerts[0] as Dictionary)["id"])
	_check(OSState.triage_alert(triaged_id, "Investigating"), "an alert can be triaged for the round trip")
	var events_before := OSState.event_log.size()
	var round_trip_payload := OSState._payload()
	_check(round_trip_payload.has("accounts") and round_trip_payload.has("soc") and round_trip_payload.has("events") and round_trip_payload.has("mailbox"), "the save carries the identity, network, telemetry and mailbox slices")
	_check(OSState.save_game(), "the mailbox state saves")
	OSState.session_ready = false
	_check(OSState.load_game(), "the mailbox save loads")
	var reloaded_mailbox := OSState.mailbox_state()
	_check(bool(((reloaded_mailbox["rules"] as Array)[0] as Dictionary).get("deleted", false)), "a removed rule stays removed after a reload")
	_check(bool(((reloaded_mailbox["consents"] as Array)[0] as Dictionary).get("revoked", false)), "a revoked consent stays revoked after a reload")
	_check(not bool(OSState.account_by_name("svc_backup").get("enabled", true)), "a disabled account survives the round trip")
	_check(String(OSState.alert_status.get(triaged_id, "")) == "Investigating", "a triaged alert survives the round trip")
	_check(OSState.event_log.size() == events_before, "the event log survives the round trip")
	_check(not OSState.domain_groups.is_empty() and not OSState.shares.is_empty(), "the domain slice survives the round trip")

	# A second world: isolating the insider host answers with its own event.
	OSState.discard_save()
	OSState.session_ready = false
	OSState.start_session({"name": "Rae Okafor", "role": "SOC Analyst", "mode": "normal", "engagement": "VANTA-2026-0485"})
	_check(not OSState.conditional_event_fired("halden-beacon-stopped"), "an untouched event starts unfired")
	var halden_mail := OSState.mail.size()
	_check(OSState.contain("host", "ws-042").contains("isolated"), "the insider host is isolated")
	_check(OSState.conditional_event_fired("halden-beacon-stopped"), "isolating the host fires the stop event")
	_check(OSState.mail.size() == halden_mail + 1, "the stop event delivers its mail")
	_check(OSState.contain("host", "ws-042").contains("already"), "a second isolation is refused, so the event cannot repeat")
	# Format 11 keeps the rules the analyst tuned and the events that already ran.
	_check(OSState.set_detection_rule("dr-c2", {"threshold": 2}), "a rule can be retuned")
	_check(OSState.save_game(), "the detection state saves")
	OSState.session_ready = false
	_check(OSState.load_game(), "the detection save loads")
	_check(int(OSState._payload()["version"]) == 14, "the save format is 14")
	_check(int(OSState.detection_rule("dr-c2")["threshold"]) == 2, "a tuned threshold survives a reload")
	_check(OSState.conditional_event_fired("halden-beacon-stopped"), "a fired event stays fired after a reload")
	_check(OSState.is_host_isolated("ws-042"), "the isolation that fired it survives too")
	# A format 10 save opens with the seeded rules and the pack's event, unfired.
	var v10: Dictionary = OSState._payload()
	v10["version"] = 10
	v10.erase("detection")
	v10.erase("incident_events")
	_write_save("normal", v10)
	OSState.session_ready = false
	_check(OSState.load_game(), "a format 10 save opens")
	_check(OSState.save_upgraded_from == 10, "the format 10 upgrade is reported")
	_check(OSState.detection_rule_rows().size() >= 3, "an upgraded save seeds the detection rules")
	_check(not OSState.conditional_event_fired("halden-beacon-stopped"), "an upgraded save starts with the pack event unfired")
	_check(not OSState.shares.is_empty(), "an upgraded save keeps its domain")

	# --- Cloud console -------------------------------------------------------
	OSState.discard_save()
	OSState.session_ready = false
	OSState.start_session({"name": "Rae Okafor", "role": "Penetration Tester", "mode": "normal", "engagement": "VANTA-2026-0489"})
	_check(OSState.has_cloud_account(), "the cloud pack carries an account")
	var cloud_assets := OSState.cloud_assets()
	_check(String(cloud_assets["account"]) == "meridian-staging", "the console names the staging account")
	_check((cloud_assets["buckets"] as Array).size() == 3, "the account lists its buckets")
	var cloud_findings := OSState.cloud_findings()
	var finding_keys: Array = []
	for raw in cloud_findings:
		finding_keys.append(String((raw as Dictionary)["key"]))
	_check(finding_keys.has("bucket:meridian-payroll-exports"), "the public bucket is a finding")
	_check(finding_keys.has("key:ci-deploy-key"), "the broad key is a finding")
	_check(finding_keys.has("user:deploy-bot"), "the admin without MFA is a finding")
	_check(OSState.cloud_fix("bucket", "meridian-payroll-exports").contains("removed"), "a public bucket can be closed")
	_check(OSState.cloud_fix("key", "ci-deploy-key").contains("rotated"), "a broad key can be rotated")
	_check(OSState.cloud_fix("user", "deploy-bot").contains("MFA"), "an admin can be made to use MFA")
	_check(OSState.cloud_fix("vm", "mer-cloud-api-01").contains("removed"), "a public staging address can be removed")
	var after_fix := OSState.cloud_findings()
	_check(after_fix.is_empty(), "every described finding is closed")
	_check(String(OSState.cloud_audit_rows(1)[0].get("action", "")).contains("vm:"), "a fix writes an audit entry")
	_check(OSState.cloud_fix("bucket", "NO-SUCH-BUCKET") != "", "an unknown asset is refused with a message")
	_check(OSState.save_game(), "the cloud fixes save")
	OSState.session_ready = false
	_check(OSState.load_game(), "the cloud save loads")
	_check(OSState.cloud_findings().is_empty(), "the fixes survive a reload")

	# A format 11 save opens with the pack's backup job and cloud account, and
	# no fixes applied.
	var v11: Dictionary = OSState._payload()
	v11["version"] = 11
	v11.erase("backup")
	v11.erase("cloud")
	_write_save("normal", v11)
	OSState.session_ready = false
	_check(OSState.load_game(), "a format 11 save opens")
	_check(OSState.save_upgraded_from == 11, "the format 11 upgrade is reported")
	_check(int(OSState._payload()["version"]) == 14, "the save format is 14")
	_check(not OSState.cloud_findings().is_empty(), "an upgraded save starts with the pack's open findings")
	_check(OSState.backup_rows().size() >= 1, "an upgraded save still has a backup job")

	# --- Shared internet -----------------------------------------------------
	# A name found in one place leads to the others: the search index, the paste,
	# the code host, the company page and the profile name the same person.
	OSState.discard_save()
	OSState.session_ready = false
	OSState.start_session({"name": "Rae Okafor", "role": "OSINT Analyst", "mode": "normal", "engagement": "VANTA-2026-0489"})
	var search := OSState.web_search("m.torres")
	var search_keys: Array = []
	for raw in search:
		search_keys.append(String((raw as Dictionary)["key"]))
	_check(search_keys.has("devhub/u/mtorres"), "a search finds the profile")
	_check(search_keys.has("pastebin/raw/8f2a"), "the same search finds the paste")
	_check(search_keys.has("acme/team"), "the same search finds the company page")
	_check(OSState.web_search("pasteshelf").size() >= 2, "the search reaches the paste site")
	_check(OSState.web_search("no-such-name-anywhere").is_empty(), "an unknown search returns nothing")
	var paste := OSState.web_page("pastebin/raw/8f2a")
	_check(String(paste.get("user", "")) == "m.torres", "the paste names its author")
	var profile_page := OSState.web_page("devhub/u/mtorres")
	_check(String(profile_page.get("domain", "")) == "devhub.example", "the profile names its domain")
	var team := OSState.web_page("acme/team")
	_check(String(team.get("domain", "")) == "acme.example", "the company page names its domain")
	var internet := OSState._load_internet_json()
	var broken_links := 0
	for raw_page in internet.get("pages", []):
		for raw_link in (raw_page as Dictionary).get("links", []):
			if OSState.web_page(String((raw_link as Dictionary).get("to", ""))).is_empty():
				broken_links += 1
	_check(broken_links == 0, "every internet link resolves")

	# --- Linux depth ---------------------------------------------------------
	var linux_ip := ""
	for raw_host in OSState.hosts:
		var host: Dictionary = raw_host
		var host_os := String(host.get("os", "")).to_lower()
		if not (host_os.contains("linux") or host_os.contains("ubuntu") or host_os.contains("debian")):
			continue
		for raw_port in host.get("ports", []):
			if int((raw_port as Dictionary).get("port", 0)) == 22:
				linux_ip = String(host["ip"])
				break
		if linux_ip != "":
			break
	if linux_ip == "":
		for raw_host in OSState.hosts:
			var fallback_os := String((raw_host as Dictionary).get("os", "")).to_lower()
			if fallback_os.contains("linux") or fallback_os.contains("ubuntu") or fallback_os.contains("debian"):
				linux_ip = String((raw_host as Dictionary)["ip"])
				break
	_check(linux_ip != "", "a Linux host is in the estate")
	if linux_ip != "":
		var shadow := OSState.remote_shadow_rows(linux_ip)
		_check(shadow.size() >= 2, "the Linux host keeps shadow hashes")
		var hash_kinds: Dictionary = {}
		for raw in shadow:
			hash_kinds[String((raw as Dictionary)["kind"])] = true
		_check(hash_kinds.has("MD5") and hash_kinds.has("SHA-1") and hash_kinds.has("SHA-256"), "shadow uses all three digests")
		var audit := OSState.remote_crack_shadow(linux_ip)
		_check((audit["found"] as Array).size() >= 1, "a weak shadow password is recovered")
		var users: Array = OSState.host_by_ip(linux_ip)["users"]
		_check(bool(OSState.remote_sudo_check(linux_ip, String(users[0]))["allowed"]), "the admin account holds sudo")
		if users.size() > 1:
			_check(not bool(OSState.remote_sudo_check(linux_ip, String(users[1]))["allowed"]), "a standard account is refused sudo")
		_check(OSState.remote_chmod(linux_ip, "/tmp", "700") == "", "chmod accepts an octal mode")
		_check(OSState.remote_mode(linux_ip, "/tmp") == "700", "chmod changes the mode")
		_check(OSState.remote_chmod(linux_ip, "/tmp", "9999") != "", "chmod refuses a bad mode")
		_check(OSState.remote_chown(linux_ip, "/tmp", "backup") == "", "chown accepts an owner")
		_check(OSState.remote_owner(linux_ip, "/tmp") == "backup", "chown changes the owner")
		# The mode digits decide a read: shadow is 640 root, so the account that
		# owns the box cannot read it until it uses sudo.
		_check(OSState.remote_mode(linux_ip, "/etc/shadow") == "640", "shadow is mode 640")
		var shadow_gate := OSState.remote_access(linux_ip, "/etc/shadow", String(users[0]), false)
		_check(not bool(shadow_gate["allowed"]) and String(shadow_gate["reason"]).contains("Permission denied"), "a non-root account is refused /etc/shadow")
		_check(bool(OSState.remote_access(linux_ip, "/etc/shadow", "root", false)["allowed"]), "root bypasses the mode digits")
		_check(not OSState.remote_write_file(linux_ip, "/etc/sudoers", "# harness\n", "harness-other"), "a write to a root-owned file is refused for another account")
		_check(OSState.remote_write_file(linux_ip, "/etc/sudoers", OSState.remote_read_file(linux_ip, "/etc/sudoers"), String(users[0])), "the owner may rewrite its own file")
		var journal := OSState.remote_journal(linux_ip, "telemetry", 20)
		var stopped := false
		for raw in journal:
			if String(raw).contains("Stopped telemetry-agent"):
				stopped = true
		_check(stopped, "journalctl shows the service stopping")
		_check(not OSState.remote_cron_rows(linux_ip).is_empty(), "cron lists a job")
		_check(not OSState.remote_authorized_keys(linux_ip, String(users[0])).is_empty(), "authorized_keys lists the deploy key")

	# --- PowerShell channel and the forensics view ---------------------------
	_check(OSState.event_sources().has("PowerShell"), "the Event Viewer has a PowerShell channel")
	var ps_events := OSState.filtered_events("PowerShell", "")
	_check(ps_events.size() >= 2, "the PowerShell channel has entries")
	OSState.note_web_visit("devhub/u/mtorres")
	var report := OSState.forensics_report()
	_check(bool(report["read_only"]), "the forensics report is read-only")
	_check((report["browser"] as Array).size() >= 1, "the report lists the browser history")
	_check((report["usb"] as Array).size() >= 1, "the report lists the USB history")
	var deleted_before := (report["deleted"] as Array).size()
	OSState.make_folder("/", "Harness")
	_check(OSState.write_file("/Harness/deleted.txt", "evidence"), "a file can be written for the delete test")
	_check(OSState.delete_item("/Harness/deleted.txt"), "the file is deleted")
	var after_delete := OSState.forensics_report()
	_check((after_delete["deleted"] as Array).size() == deleted_before + 1, "the deleted file appears in the report")
	_check(OSState.save_game(), "the forensics state saves")
	OSState.session_ready = false
	_check(OSState.load_game(), "the forensics save loads")
	_check((OSState.forensics_report()["browser"] as Array).size() >= 1, "browser history survives a reload")
	_check((OSState.forensics_report()["deleted"] as Array).size() >= 1, "the deleted list survives a reload")
	# A format 12 save opens with an empty forensics view.
	var v12: Dictionary = OSState._payload()
	v12["version"] = 12
	v12.erase("forensics")
	_write_save("normal", v12)
	OSState.session_ready = false
	_check(OSState.load_game(), "a format 12 save opens")
	_check(OSState.save_upgraded_from == 12, "the format 12 upgrade is reported")
	_check(int(OSState._payload()["version"]) == 14, "the save format is 14")
	_check((OSState.forensics_report()["browser"] as Array).is_empty(), "an upgraded save starts with no browser history")
	# A format 13 save opens with the pack's mailbox untouched, so an older
	# session still has a rule to remove.
	var v13: Dictionary = OSState._payload()
	v13["version"] = 13
	v13.erase("mailbox")
	_write_save("normal", v13)
	OSState.session_ready = false
	_check(OSState.load_game(), "a format 13 save opens")
	_check(OSState.save_upgraded_from == 13, "the format 13 upgrade is reported")
	_check(OSState.mailbox_state().has("rules"), "an upgraded save exposes a mailbox block")

	# The three new packs are data only: each one must land its own estate, tasks
	# and mail, so the loader is proven on three more worlds.
	for raw_id in ["VANTA-2026-0446", "VANTA-2026-0471", "VANTA-2026-0489"]:
		var pack_id := String(raw_id)
		OSState.discard_save()
		OSState.session_ready = false
		OSState.start_session({"name": "Rae Okafor", "role": "SOC Analyst", "mode": "normal", "engagement": pack_id})
		_check(OSState.engagement_id == pack_id, "a new pack opens: " + pack_id)
		_check(OSState.hosts.size() >= 5, "the pack brings its own estate: " + pack_id)
		_check(OSState.tasks.size() >= 5, "the pack carries its tasks: " + pack_id)
		_check(OSState.mail.size() >= 5, "the pack carries its mail: " + pack_id)
		_check(not OSState.vulnerabilities.is_empty(), "the pack carries its findings: " + pack_id)
		_check(not OSState.resolve(OSState.client_folder() + "/scope_of_work.txt").is_empty(), "the pack seeds its client folder: " + pack_id)
	_check(EngagementCatalog.victory("VANTA-2026-0446") == "report" and EngagementCatalog.packs_for_track("blue").size() >= 3, "the new blue pack joins its track")

	# --- Split modules -------------------------------------------------------
	# The split moved rules, not behaviour. These read the modules directly so a
	# change in the seam shows up here before an app notices.
	_check(NetworkState.valid_ipv4("10.20.4.17"), "NetworkState accepts a valid address")
	_check(not NetworkState.valid_ipv4("10.20.4.300"), "NetworkState refuses a bad octet")
	_check(NetworkState.ip_in_cidr("10.60.7.20", "10.60.7.0/24"), "NetworkState matches a CIDR")
	_check(not NetworkState.ip_in_cidr("10.60.8.20", "10.60.7.0/24"), "NetworkState rejects an outside address")
	_check(FilesystemState.parent_path("/Documents/report.txt") == "/Documents", "FilesystemState reads a parent")
	_check(FilesystemState.parent_path("/") == "/", "FilesystemState stops at the root")
	_check(CareerState.salary_text(78000) == "$78,000", "CareerState formats a salary")
	_check(CareerState.promotion_threshold(1) == 60 and CareerState.promotion_threshold(3) == 70, "CareerState ranks its thresholds")
	var shaped := TelemetryState.event("10:00", "Security", 4624, "Information", "host", "ok")
	_check(int(shaped["event_id"]) == 4624 and String(shaped["computer"]) == "host", "TelemetryState builds an event")
	var seeded_account := IdentityState.account_seed("a", "A", "Standard", true, "d", "today", 1, "p", 90)
	_check(seeded_account.has("locked_until") and int(seeded_account["failed"]) == 0, "IdentityState builds an account")
	var built_web := WebContent.new().build_web({"client_folder": "/Clients/ACME", "client_folder_name": "ACME", "user_name": "Alex Johnson", "employees": []})
	_check((built_web["pages"] as Dictionary).has("acme/home"), "WebContent builds the public site")
	_check((built_web["sites"] as Array).size() >= 5, "WebContent builds the site list")

	# --- Pack import joins ---------------------------------------------------
	DirAccess.make_dir_recursive_absolute(EngagementCatalog.custom_dir())
	var join_id := "HARNESS-" + str(Time.get_ticks_usec())
	var framing := {"id": join_id, "name": "Harness Lab", "client": "Harness", "title": "Lab", "lead": "R. Okafor", "deadline": "Dec 20", "scope": "10.99.0.0/24", "brief": "A small pack used by the golden path.", "victory": "report", "tracks": ["blue"]}
	var scenario_base := {
		"hosts": [{"ip": "10.99.0.10", "hostname": "lab-01", "subnet": "10.99.0.0/24", "ports": [], "files": []}],
		"networks": [{"cidr": "10.99.0.0/24", "gateway": "10.99.0.1"}],
		"tasks": [{"id": "t1", "title": "Read", "objectives": ["Open the brief", "Note the range"]}],
		"mail": [{"from": "lead@harness.example", "address": "you@harness.example", "subject": "Start", "body": "Read the brief."}],
		"vuln_evidence": {"V-1": ["t1", 1]},
	}
	var bad_route := scenario_base.duplicate(true)
	bad_route["routes"] = [{"host": "ghost-01", "network": "0.0.0.0/0"}]
	var route_path := EngagementCatalog.custom_dir() + "/" + join_id + "_route.json"
	var route_file := FileAccess.open(route_path, FileAccess.WRITE)
	route_file.store_string(JSON.stringify({"pack": framing, "scenario": bad_route}))
	route_file.close()
	var refused_route := EngagementCatalog.import_custom(route_path)
	var route_errors := " ".join(PackedStringArray(refused_route.get("errors", [])))
	_check(not bool(refused_route.get("ok", true)), "a route to an unknown host is refused")
	_check(route_errors.contains("unknown host"), "the route refusal names the host")
	var bad_evidence := scenario_base.duplicate(true)
	bad_evidence["vuln_evidence"] = {"V-1": ["t1", 5]}
	var evidence_path := EngagementCatalog.custom_dir() + "/" + join_id + "_evidence.json"
	var evidence_file := FileAccess.open(evidence_path, FileAccess.WRITE)
	evidence_file.store_string(JSON.stringify({"pack": framing, "scenario": bad_evidence}))
	evidence_file.close()
	var refused_evidence := EngagementCatalog.import_custom(evidence_path)
	var evidence_errors := " ".join(PackedStringArray(refused_evidence.get("errors", [])))
	_check(not bool(refused_evidence.get("ok", true)), "evidence for a missing objective is refused")
	_check(evidence_errors.contains("does not exist"), "the evidence refusal names the objective")
	var good_path := EngagementCatalog.custom_dir() + "/" + join_id + ".json"
	var good_file := FileAccess.open(good_path, FileAccess.WRITE)
	good_file.store_string(JSON.stringify({"pack": framing, "scenario": scenario_base}))
	good_file.close()
	var imported := EngagementCatalog.import_custom(good_path)
	_check(bool(imported.get("ok", false)), "a joined pack imports")
	var world_preview := EngagementCatalog.world_summary(join_id)
	_check(int(world_preview["hosts"]) == 1 and int(world_preview["tasks"]) == 1, "the preview counts the seeded world")
	_check(int(world_preview["probes"]) == 0 and (world_preview["ranges"] as Array).has("10.99.0.0/24"), "the preview lists the range")
	DirAccess.remove_absolute(route_path)
	DirAccess.remove_absolute(evidence_path)
	DirAccess.remove_absolute(good_path)

	# A community pack is checked before it joins the list.
	DirAccess.make_dir_recursive_absolute(EngagementCatalog.custom_dir())
	var bad_path := EngagementCatalog.custom_dir() + "/bad_test.json"
	var handle := FileAccess.open(bad_path, FileAccess.WRITE)
	if handle != null:
		handle.store_string("{}")
		handle.close()
	var refused := EngagementCatalog.import_custom(bad_path)
	_check(not bool(refused.get("ok", true)), "an empty custom pack is refused")
	_check(not (refused.get("errors", []) as Array).is_empty(), "the refusal explains itself")
	DirAccess.remove_absolute(bad_path)
	print("GOLDEN_FAILS=%d" % fails)
	get_tree().quit(0 if fails == 0 else 1)
