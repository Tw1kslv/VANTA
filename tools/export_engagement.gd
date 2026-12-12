extends Node

# Dumps one engagement pack's scenario to content/engagements/<id>.json.
#
#   godot --headless --path . res://tools/export_engagement.tscn
#
# This is how the packs were first produced from the seeded build in
# os_state.gd. It writes the same shape the loader reads, so a scenario can
# also be hand-edited afterwards; the tool is for regenerating a baseline, not
# for play.

const OUT_DIR := "res://content/engagements"

func _ready() -> void:
	var dir := DirAccess.open("res://content")
	if dir != null and not dir.dir_exists("engagements"):
		dir.make_dir("engagements")
	for id in EngagementCatalog.scenario_ids():
		_export(String(id))
	get_tree().quit(0)

func _export(id: String) -> void:
	OSState.start_session({"engagement": id, "seed": 0})
	var data := {
		"networks": OSState.net_subnets,
		"hosts": OSState.hosts,
		"alerts": OSState.alerts,
		"vulnerabilities": OSState.vulnerabilities,
		"packets": OSState.packet_capture,
		"employees": OSState.employees,
		"announcements": OSState.announcements,
		"tasks": OSState.tasks,
		"mail": OSState.mail,
		"chat": OSState.chat_channels,
		"performance": OSState.performance,
		"client_folder": OSState.client_folder(),
		"case": OSState.case_data(),
		"vuln_probes": OSState.pack_value("vuln_probes", OSState.VULN_PROBES),
		"vuln_evidence": OSState.pack_value("vuln_evidence", OSState.VULN_EVIDENCE),
		"campaign": OSState.campaign_plan(),
	}
	var text := _tokenise(JSON.stringify(data, "\t"))
	var path := OUT_DIR + "/" + id + ".json"
	var file := FileAccess.open(path, FileAccess.WRITE)
	if file == null:
		print("FAIL could not write " + path)
		return
	file.store_string(text + "\n")
	file.close()
	print("WROTE %s hosts=%d alerts=%d findings=%d mail=%d tasks=%d" % [
		path, OSState.hosts.size(), OSState.alerts.size(), OSState.vulnerabilities.size(),
		OSState.mail.size(), OSState.tasks.size(),
	])

# The workstation, the analyst and the domain belong to the player, not to the
# file. They become tokens the loader fills in at play time.
func _tokenise(text: String) -> String:
	var out := text
	out = out.replace(OSState.machine_name.to_lower(), "{machine_host}")
	out = out.replace(OSState.machine_name, "{machine_name}")
	# The seeded samples name the workstation by its factory name, which is not
	# the name the player's profile produces. Treat it as the same machine.
	out = out.replace("WKS-ANALYST-07", "{machine_host}")
	out = out.replace(OSState.local_ip, "{local_ip}")
	out = out.replace(OSState.user_name, "{user_name}")
	out = out.replace(OSState.username, "{username}")
	out = out.replace(OSState.domain, "{domain}")
	return out
