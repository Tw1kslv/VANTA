extends Node

# Content has no compiler. A typo in a check id, a step with no hints or a
# missing objective would only show up as a lesson a player cannot finish, so
# this scene reads content/ and fails loudly instead.
#
#   godot --headless --path . res://tools/validate_content.tscn

var fails := 0
var warnings := 0

func _check(ok: bool, label: String) -> void:
	if not ok:
		fails += 1
		print("FAIL " + label)

func _warn(ok: bool, label: String) -> void:
	if not ok:
		warnings += 1
		print("WARN " + label)

func _ready() -> void:
	var lessons := LearningCatalog.lessons()
	var apps := LearningCatalog.apps()
	_check(lessons.size() >= 6, "content/lessons.json holds the lesson set")
	_check(not apps.is_empty(), "content/apps.json parses")
	_check(not LearningCatalog.commands().is_empty(), "content/commands.json parses")
	_check(not LearningCatalog.glossary().is_empty(), "content/glossary.json parses")
	var known_checks := OSState.LEARNING_CHECK_IDS
	var ids: Array = []
	var app_ids: Array = []
	for raw in apps:
		app_ids.append(String((raw as Dictionary).get("id", "")))
	var total_steps := 0
	for raw_lesson in lessons:
		var lesson: Dictionary = raw_lesson
		var id := String(lesson.get("id", ""))
		_check(id != "", "every lesson has an id")
		_check(not ids.has(id), "lesson id is unique: " + id)
		ids.append(id)
		for field in ["title", "app", "summary", "why"]:
			_check(String(lesson.get(field, "")).strip_edges() != "", "%s has %s" % [id, field])
		var learn: Array = lesson.get("learn", [])
		_check(learn.size() >= 1 and learn.size() <= 4, "%s keeps 1-4 objectives" % id)
		var steps: Array = lesson.get("steps", [])
		_check(steps.size() >= 3, "%s has at least three steps" % id)
		total_steps += steps.size()
		for i in range(steps.size()):
			var step: Dictionary = steps[i]
			var where := "%s step %d" % [id, i + 1]
			for field in ["title", "detail", "check"]:
				_check(String(step.get(field, "")).strip_edges() != "", where + " has " + field)
			var check_id := String(step.get("check", ""))
			_check(known_checks.has(check_id), where + " uses a known check (" + check_id + ")")
			var hints: Array = step.get("hints", [])
			_check(hints.size() >= 2, where + " carries at least two hints")
			for hint in hints:
				_check(String(hint).strip_edges() != "", where + " has a non-empty hint")
		_check((lesson.get("behind", []) as Array).size() >= 2, id + " explains what happened behind the scenes")
		_check((lesson.get("improve", []) as Array).size() >= 2, id + " suggests improvements")
	_check(total_steps > 0, "lessons carry steps")
	# Every check the lessons rely on must exist, and every check in the engine
	# should be reachable from at least one step, or it is dead weight.
	for check_id in known_checks:
		var used := false
		for raw_lesson in lessons:
			for raw_step in ((raw_lesson as Dictionary).get("steps", []) as Array):
				if String((raw_step as Dictionary).get("check", "")) == String(check_id):
					used = true
					break
			if used:
				break
		_warn(used, "check registered but unused: " + String(check_id))
	for raw in LearningCatalog.glossary():
		var entry: Dictionary = raw
		var ref := String(entry.get("lesson", ""))
		if ref != "":
			_check(ids.has(ref), "glossary term '%s' points at a real lesson" % String(entry.get("term", "")))
	for raw in apps:
		var entry: Dictionary = raw
		_check(app_ids.has(String(entry.get("id", ""))), "app explanation has an id: " + String(entry.get("name", "")))
	# Engagement packs: every pack must carry the framing fields the mission
	# reads, or a second engagement would silently fall back to ACME's defaults.
	var packs := EngagementCatalog.packs()
	_check(packs.size() >= 2, "content/engagements.json holds at least two packs")
	var known_tracks: Array = ["pentest", "redteam", "blue", "threat"]
	var pack_ids: Array = []
	for raw_pack in packs:
		var pack: Dictionary = raw_pack
		var pid := String(pack.get("id", ""))
		_check(pid != "", "every engagement pack has an id")
		_check(not pack_ids.has(pid), "engagement id is unique: " + pid)
		pack_ids.append(pid)
		for field in ["name", "client", "title", "lead", "deadline", "scope", "brief"]:
			_check(String(pack.get(field, "")).strip_edges() != "", "%s pack has %s" % [pid, field])
		# A pack without tracks could never be picked by a career track, and an
		# unknown victory would leave the engagement with no closing rule.
		var pack_tracks: Array = pack.get("tracks", [])
		_check(not pack_tracks.is_empty(), pid + " pack names its career tracks")
		for raw_track in pack_tracks:
			_check(known_tracks.has(String(raw_track)), "%s pack uses a known career track: %s" % [pid, str(raw_track)])
		var pack_victory := String(pack.get("victory", ""))
		_check(pack_victory == "report" or pack_victory == "incident", pid + " pack has a known victory: " + pack_victory)
	# A pack's scenario drives the machine. A finding on a host that the pack
	# does not carry can never be validated, and a task with no objectives
	# would block the report, so both are hard failures.
	for raw_id in pack_ids:
		var pack_id := String(raw_id)
		_check(EngagementCatalog.has_scenario(pack_id), pack_id + " has a scenario file")
		var unknown := EngagementCatalog.unknown_tokens(pack_id)
		_check(unknown.is_empty(), "%s uses only known tokens: %s" % [pack_id, str(unknown)])
		var data := EngagementCatalog.scenario(pack_id)
		if data.is_empty():
			continue
		var nets: Array = data.get("networks", [])
		_check(not nets.is_empty(), pack_id + " scenario describes its networks")
		# A network is a range, a name and a gateway inside it. A duplicate
		# range would make two segment columns share one set of hosts.
		var known_nets: Dictionary = {}
		for raw_net in nets:
			var net: Dictionary = raw_net
			var cidr := String(net.get("cidr", ""))
			var net_gateway := String(net.get("gateway", ""))
			_check(cidr.contains("/") and OSState.valid_ipv4(cidr.get_slice("/", 0)), "%s network has a CIDR: %s" % [pack_id, cidr])
			_check(not known_nets.has(cidr), "%s network range is unique: %s" % [pack_id, cidr])
			known_nets[cidr] = true
			_check(String(net.get("name", "")).strip_edges() != "", pack_id + " network " + cidr + " has a name")
			_check(OSState.valid_ipv4(net_gateway) and OSState.ip_in_cidr(net_gateway, cidr), "%s network %s has a gateway inside it: %s" % [pack_id, cidr, net_gateway])
		var host_list: Array = data.get("hosts", [])
		_check(host_list.size() >= 5, pack_id + " scenario carries hosts")
		var known_ips: Dictionary = {}
		for raw_host in host_list:
			var h: Dictionary = raw_host
			var ip := String(h.get("ip", ""))
			_check(ip != "", pack_id + " host has an address")
			_check(not known_ips.has(ip), "%s host address is unique: %s" % [pack_id, ip])
			known_ips[ip] = true
			_check(String(h.get("hostname", "")) != "", pack_id + " host " + ip + " has a hostname")
			_check(not (h.get("ports", []) as Array).is_empty(), pack_id + " host " + ip + " has ports")
			# A host outside every described range would land in a segment the
			# map cannot draw and the router cannot reach.
			var host_subnet := String(h.get("subnet", ""))
			_check(known_nets.has(host_subnet), "%s host %s sits in a network the pack describes" % [pack_id, ip])
			_check(OSState.ip_in_cidr(ip, host_subnet), "%s host %s sits inside its own network" % [pack_id, ip])
		var findings: Array = data.get("vulnerabilities", [])
		_check(not findings.is_empty(), pack_id + " scenario carries findings")
		# The probe table is pack data now, so the validator reads the file
		# rather than the seeded constant in os_state.gd.
		var probes: Dictionary = data.get("vuln_probes", {})
		var evidence_slots: Dictionary = data.get("vuln_evidence", {})
		_check(not probes.is_empty(), pack_id + " scenario carries validation probes")
		for raw_finding in findings:
			var finding: Dictionary = raw_finding
			var fid := String(finding.get("id", ""))
			_check(known_ips.has(String(finding.get("host", ""))), "%s finding %s sits on a host in the pack" % [pack_id, fid])
			_check(probes.has(fid), "%s finding %s has a validation probe" % [pack_id, fid])
			_check(evidence_slots.has(fid), "%s finding %s has an evidence slot" % [pack_id, fid])
			_check(String(finding.get("remediation", "")).strip_edges() != "", "%s finding %s carries remediation" % [pack_id, fid])
		var task_list: Array = data.get("tasks", [])
		_check(task_list.size() >= 5, pack_id + " scenario carries tasks")
		for raw_task in task_list:
			var t: Dictionary = raw_task
			_check(String(t.get("id", "")) != "", pack_id + " task has an id")
			_check(not (t.get("objectives", []) as Array).is_empty(), "%s task %s has objectives" % [pack_id, String(t.get("id", ""))])
			_check((t.get("objectives", []) as Array).size() <= 4, "%s task %s keeps at most four objectives" % [pack_id, String(t.get("id", ""))])
		var mail_list: Array = data.get("mail", [])
		_check(mail_list.size() >= 5, pack_id + " scenario carries mail")
		for raw_mail in mail_list:
			var message: Dictionary = raw_mail
			for field in ["id", "from", "subject", "body"]:
				_check(String(message.get(field, "")).strip_edges() != "", "%s mail %s has %s" % [pack_id, String(message.get("id", "")), field])
		var chat: Dictionary = data.get("chat", {})
		_check(chat.has("acme-assessment"), pack_id + " scenario keeps the engagement chat channel")
		var case_data: Dictionary = data.get("case", {})
		_check(not (case_data.get("indicators", []) as Array).is_empty(), pack_id + " scenario carries case indicators")
		var campaign: Dictionary = data.get("campaign", {})
		_check(campaign.has("lure"), pack_id + " scenario carries the campaign lure")
		var folder := String(data.get("client_folder", ""))
		_check(folder.begins_with("/Documents/Clients/"), pack_id + " scenario names its client folder")
		# Pack files land in the simulated disk. A file outside the client folder
		# and Downloads would be a stray, so both paths are checked.
		var pack_files: Array = data.get("files", [])
		for raw_file in pack_files:
			var file_entry: Dictionary = raw_file
			var file_path := String(file_entry.get("path", ""))
			_check(file_path.begins_with(folder + "/") or file_path.begins_with("/Downloads/") or file_path.begins_with(OSState.SHARE_ROOT + "/"), "%s file sits in the client folder, Downloads or a share: %s" % [pack_id, file_path])
			_check(file_path.get_file() != "", pack_id + " file has a name")
		# A pack page must point at a site the pack or the base build carries.
		for raw_site in (data.get("web_sites", []) as Array):
			var site: Dictionary = raw_site
			_check(String(site.get("id", "")) != "" and String(site.get("home", "")) != "", pack_id + " adds a site with an id and a home page")
		for raw_page in (data.get("web_pages", []) as Array):
			var page: Dictionary = raw_page
			_check(String(page.get("key", "")) != "" and String(page.get("title", "")) != "", pack_id + " adds a web page with a key and a title")
			_check(not (page.get("blocks", []) as Array).is_empty(), "%s web page %s carries content" % [pack_id, String(page.get("key", ""))])
		# A segment reached through a host that the pack does not carry would
		# make the pivot instruction impossible to follow.
		for raw_segment in (data.get("segments", []) as Array):
			var segment: Dictionary = raw_segment
			_check(String(segment.get("cidr", "")).contains("/"), pack_id + " segment has a CIDR")
			for raw_via in (segment.get("via", []) as Array):
				var via_ok := false
				for raw_h in host_list:
					if String((raw_h as Dictionary).get("hostname", "")) == String(raw_via):
						via_ok = true
				_check(via_ok, "%s segment is reached through a host in the pack: %s" % [pack_id, String(raw_via)])
			for raw_via in (segment.get("via", []) as Array):
				for raw_h in host_list:
					if String((raw_h as Dictionary).get("hostname", "")) == String(raw_via):
						_check(String((raw_h as Dictionary).get("subnet", "")) != String(segment.get("cidr", "")), "%s jump host %s is outside the range it opens" % [pack_id, String(raw_via)])
		# A DNS table answers nslookup, so every row must be one of the four
		# served types and an A row must be an address.
		for raw_zone in (data.get("dns", []) as Array):
			var zone: Dictionary = raw_zone
			var zone_name := String(zone.get("zone", ""))
			_check(zone_name.contains("."), "%s DNS zone has a dotted name: " + zone_name)
			var records: Array = zone.get("records", [])
			_check(not records.is_empty(), pack_id + " DNS zone " + zone_name + " carries records")
			for raw_record in records:
				var record: Dictionary = raw_record
				var record_type := String(record.get("type", ""))
				var value := String(record.get("value", ""))
				_check(OSState.DNS_TYPES.has(record_type), "%s DNS row uses a served type: %s" % [pack_id, record_type])
				_check(String(record.get("name", "")).strip_edges() != "", "%s DNS row has a name: %s" % [pack_id, zone_name])
				_check(value.strip_edges() != "", "%s DNS %s row has a value" % [pack_id, record_type])
				if record_type == "A":
					_check(OSState.valid_ipv4(value), "%s A record is an address: %s" % [pack_id, value])
				if record_type == "MX":
					_check(int(record.get("priority", 10)) > 0, pack_id + " MX record has a preference")
		# A share names a host in the pack and a group that exists; a group parent
		# that is not in the pack would silently do nothing.
		var domain_group_names: Array = []
		for raw_group in (data.get("domain_groups", []) as Array):
			var dgroup: Dictionary = raw_group
			var dgroup_name := String(dgroup.get("name", ""))
			_check(dgroup_name != "", pack_id + " domain group has a name")
			_check(not domain_group_names.has(dgroup_name), "%s domain group is unique: %s" % [pack_id, dgroup_name])
			domain_group_names.append(dgroup_name)
			_check(not (dgroup.get("members", []) as Array).is_empty(), "%s domain group %s carries members" % [pack_id, dgroup_name])
		for raw_group in (data.get("domain_groups", []) as Array):
			for raw_parent in ((raw_group as Dictionary).get("parents", []) as Array):
				_check(domain_group_names.has(String(raw_parent)), "%s domain group parent resolves: %s" % [pack_id, String(raw_parent)])
		var share_names: Dictionary = {}
		for raw_share in (data.get("shares", []) as Array):
			var share: Dictionary = raw_share
			var share_host := String(share.get("host", ""))
			var host_known := known_ips.has(share_host)
			for raw_h in host_list:
				if String((raw_h as Dictionary).get("hostname", "")) == share_host:
					host_known = true
			_check(host_known, "%s share sits on a host in the pack: %s" % [pack_id, share_host])
			var share_key := share_host + "\\" + String(share.get("name", ""))
			_check(not share_names.has(share_key), "%s share name is unique on its host: %s" % [pack_id, share_key])
			share_names[share_key] = true
			_check(String(share.get("path", "")).begins_with(OSState.SHARE_ROOT + "/"), "%s share path sits under /Shares: %s" % [pack_id, String(share.get("path", ""))])
			var share_level := String(share.get("level", ""))
			_check(OSState.SHARE_LEVELS.has(share_level), "%s share uses a known permission: %s" % [pack_id, share_level])
			var owner_group := String(share.get("group", ""))
			_check(OSState.DOMAIN_GROUP_NAMES.has(owner_group) or domain_group_names.has(owner_group), "%s share names a group that exists: %s" % [pack_id, owner_group])
		for raw_policy in (data.get("group_policies", []) as Array):
			var policy: Dictionary = raw_policy
			for field in ["name", "ou", "setting", "value"]:
				_check(String(policy.get(field, "")).strip_edges() != "", "%s policy has %s" % [pack_id, field])
		# A pack route is added to a host's table, so both ends must exist.
		for raw_route in (data.get("routes", []) as Array):
			var route: Dictionary = raw_route
			var route_host := String(route.get("host", ""))
			var route_ok := known_ips.has(route_host)
			for raw_h in host_list:
				if String((raw_h as Dictionary).get("hostname", "")) == route_host:
					route_ok = true
			_check(route_ok, "%s route sits on a host in the pack: %s" % [pack_id, route_host])
			_check(String(route.get("network", "")).contains("/"), pack_id + " route has a network")
			var route_gateway := String(route.get("gateway", ""))
			_check(route_gateway == "" or OSState.valid_ipv4(route_gateway), "%s route gateway is an address: %s" % [pack_id, route_gateway])
		# A hidden port on a host the pack does not own would never be found.
		var scan_extras: Dictionary = data.get("scan_extras", {})
		_check(not scan_extras.is_empty(), pack_id + " scenario hides high ports for the full scan")
		for extra_ip in scan_extras.keys():
			_check(known_ips.has(String(extra_ip)), "%s hidden ports sit on a host in the pack: %s" % [pack_id, String(extra_ip)])
		# A pack event waits for a condition and then runs one effect. An unknown
		# condition would never fire and an unknown effect would do nothing, so
		# both are hard failures. A named host or task must exist in the pack.
		var event_ids: Dictionary = {}
		for raw_event in (data.get("events", []) as Array):
			var event: Dictionary = raw_event
			var event_id := String(event.get("id", ""))
			_check(event_id != "", pack_id + " event has an id")
			_check(not event_ids.has(event_id), "%s event id is unique: %s" % [pack_id, event_id])
			event_ids[event_id] = true
			var when: Dictionary = event.get("when", {})
			var condition := String(when.get("condition", ""))
			_check(OSState.EVENT_CONDITIONS.has(condition), "%s event %s uses a known condition: %s" % [pack_id, event_id, condition])
			if condition == "time":
				_check(int(when.get("minute", -1)) >= 0 and int(when["minute"]) <= OSState.SHIFT_LENGTH_MIN, "%s event %s waits for a minute inside the shift" % [pack_id, event_id])
			if condition == "host_isolated" and when.has("host"):
				var event_host := String(when["host"])
				var host_known := known_ips.has(event_host)
				for raw_h in host_list:
					if String((raw_h as Dictionary).get("hostname", "")) == event_host:
						host_known = true
				_check(host_known, "%s event %s names a host in the pack: %s" % [pack_id, event_id, event_host])
			if condition == "objective_done" and when.has("task"):
				var event_task := String(when["task"])
				var task_known := false
				for raw_t in task_list:
					if String((raw_t as Dictionary).get("id", "")) == event_task:
						task_known = true
				_check(task_known, "%s event %s names a task in the pack: %s" % [pack_id, event_id, event_task])
			if condition == "service_stopped":
				_check(String(when.get("service", "")).strip_edges() != "", pack_id + " event " + event_id + " names a service")
			if condition == "event":
				_check(String(when.get("source", "")).strip_edges() != "", pack_id + " event " + event_id + " names an event source")
			var effect: Dictionary = event.get("effect", {})
			var effect_kind := String(effect.get("kind", ""))
			_check(OSState.EVENT_EFFECTS.has(effect_kind), "%s event %s uses a known effect: %s" % [pack_id, event_id, effect_kind])
			if effect_kind == "mail":
				for field in ["from", "address", "subject", "body"]:
					_check(String(effect.get(field, "")).strip_edges() != "", "%s event %s mail has %s" % [pack_id, event_id, field])
			if effect_kind == "alert":
				_check(String(effect.get("title", "")).strip_edges() != "", pack_id + " event " + event_id + " alert has a title")
				_check(OSState.SEVERITIES.has(String(effect.get("severity", ""))), "%s event %s alert has a known severity" % [pack_id, event_id])
			if effect_kind == "packet":
				_check(OSState.valid_ipv4(String(effect.get("src", ""))) and OSState.valid_ipv4(String(effect.get("dst", ""))), "%s event %s packet names two addresses" % [pack_id, event_id])
			if effect_kind == "encrypt":
				# A timed second wave has to reach files that exist, or the effect
				# encrypts nothing and the escalation is invisible.
				var wave: Array = effect.get("paths", [])
				_check(not wave.is_empty(), pack_id + " event " + event_id + " names the files it encrypts")
				var seeded: Dictionary = {}
				for raw_file in (data.get("files", []) as Array):
					seeded[String((raw_file as Dictionary).get("path", ""))] = true
				for raw_path in wave:
					_check(seeded.has(String(raw_path)), "%s event %s encrypts a file the pack seeds: %s" % [pack_id, event_id, String(raw_path)])
			if when.has("unless_isolated"):
				var guarded := String(when["unless_isolated"])
				var guarded_known := known_ips.has(guarded)
				for raw_h in host_list:
					if String((raw_h as Dictionary).get("hostname", "")) == guarded:
						guarded_known = true
				_check(guarded_known, "%s event %s is prevented by isolating a host in the pack: %s" % [pack_id, event_id, guarded])
			if effect_kind == "log":
				_check(String(effect.get("message", "")).strip_edges() != "", pack_id + " event " + event_id + " log carries a message")
		# A backup job is state the page writes and the restore reads. A job with
		# no window, or a version with no id, could never be restored.
		var pack_paths: Dictionary = {}
		for raw_file in pack_files:
			pack_paths[String((raw_file as Dictionary).get("path", ""))] = true
		var backup_ids: Dictionary = {}
		for raw_job in (data.get("backups", []) as Array):
			var job: Dictionary = raw_job
			var job_id := String(job.get("id", ""))
			_check(job_id != "", pack_id + " backup job has an id")
			_check(not backup_ids.has(job_id), "%s backup job id is unique: %s" % [pack_id, job_id])
			backup_ids[job_id] = true
			for field in ["name", "source", "target", "schedule"]:
				_check(String(job.get(field, "")).strip_edges() != "", "%s backup job %s has %s" % [pack_id, job_id, field])
			_check(String(job.get("source", "")).begins_with("/"), "%s backup job %s reads an absolute path" % [pack_id, job_id])
			_check(int(job.get("rpo_minutes", 0)) > 0, "%s backup job %s states its RPO" % [pack_id, job_id])
			_check(int(job.get("rto_minutes", 0)) > 0, "%s backup job %s states its RTO" % [pack_id, job_id])
			_check(OSState.BACKUP_KINDS.has(String(job.get("kind", ""))), "%s backup job %s uses a known kind" % [pack_id, job_id])
			var job_versions: Array = job.get("versions", [])
			_check(not job_versions.is_empty(), "%s backup job %s keeps at least one version" % [pack_id, job_id])
			for raw_version in job_versions:
				var version: Dictionary = raw_version
				_check(String(version.get("id", "")) != "", pack_id + " backup version has an id")
				_check(String(version.get("when", "")) != "", pack_id + " backup version has a time")
		# The ransomware block names the files the payload locked, so every path
		# must be a file the pack actually seeds.
		var ransomware: Dictionary = data.get("ransomware", {})
		if not ransomware.is_empty():
			var locked: Array = ransomware.get("paths", [])
			_check(not locked.is_empty(), pack_id + " ransomware block names the files it locked")
			for raw_path in locked:
				_check(pack_paths.has(String(raw_path)), "%s locked file is seeded by the pack: %s" % [pack_id, String(raw_path)])
			_check(String(ransomware.get("note", "")).strip_edges() != "", pack_id + " ransomware block carries the note the file shows")
		# A cloud account is read and fixed by the console, so its assets need
		# names the fix buttons can act on.
		var cloud_data: Dictionary = data.get("cloud", {})
		if not cloud_data.is_empty():
			_check(OSState.CLOUD_PROVIDERS.has(String(cloud_data.get("provider", ""))), pack_id + " cloud account has a known provider")
			_check(String(cloud_data.get("account", "")).strip_edges() != "", pack_id + " cloud account has a name")
			var bucket_names: Dictionary = {}
			for raw_bucket in (cloud_data.get("buckets", []) as Array):
				var bucket: Dictionary = raw_bucket
				var bucket_name := String(bucket.get("name", ""))
				_check(bucket_name != "", pack_id + " cloud bucket has a name")
				_check(not bucket_names.has(bucket_name), "%s cloud bucket name is unique: %s" % [pack_id, bucket_name])
				bucket_names[bucket_name] = true
			for raw_key in (cloud_data.get("keys", []) as Array):
				var key: Dictionary = raw_key
				_check(String(key.get("name", "")) != "" and String(key.get("scope", "")) != "", pack_id + " cloud key has a name and a scope")
			for raw_user in (cloud_data.get("users", []) as Array):
				_check(String((raw_user as Dictionary).get("name", "")) != "", pack_id + " cloud user has a name")
			for raw_vm in (cloud_data.get("vms", []) as Array):
				var vm: Dictionary = raw_vm
				_check(String(vm.get("name", "")) != "" and String(vm.get("private_ip", "")) != "", pack_id + " cloud VM has a name and an internal address")
				_check(String(vm.get("public_ip", "")) == "" or OSState.valid_ipv4(String(vm["public_ip"])), "%s cloud VM public address is valid: %s" % [pack_id, String(vm.get("name", ""))])
		# An incident pack closes on containment, so its target host, its
		# persistence task and its step map must all exist.
		if EngagementCatalog.victory(pack_id) == "incident":
			var incident: Dictionary = data.get("incident", {})
			var beacon := String(incident.get("beacon_host", ""))
			var has_beacon := known_ips.has(beacon)
			for raw_host in host_list:
				if String((raw_host as Dictionary).get("hostname", "")) == beacon:
					has_beacon = true
			_check(has_beacon, pack_id + " names a beacon host in the pack: " + beacon)
			var persistence := String(incident.get("persistence_task", ""))
			var has_persistence := false
			for raw_sched in OSState.scheduled_task_rows():
				if String((raw_sched as Dictionary).get("id", "")) == persistence:
					has_persistence = true
			_check(has_persistence, pack_id + " names a real persistence task: " + persistence)
			var task_ids: Dictionary = {}
			for raw_task_entry in task_list:
				task_ids[String((raw_task_entry as Dictionary).get("id", ""))] = true
			var steps: Dictionary = incident.get("steps", {})
			_check(not steps.is_empty(), pack_id + " carries its incident steps")
			for raw_step in steps.keys():
				var slot: Array = steps[raw_step]
				_check(slot.size() == 2, "%s incident step %s points at one objective" % [pack_id, String(raw_step)])
				if slot.size() == 2:
					_check(task_ids.has(String(slot[0])), "%s incident step %s names a task in the pack" % [pack_id, String(raw_step)])
					var objective_count := -1
					for raw_task_entry in task_list:
						if String((raw_task_entry as Dictionary).get("id", "")) == String(slot[0]):
							objective_count = ((raw_task_entry as Dictionary).get("objectives", []) as Array).size()
					_check(objective_count >= 0 and int(slot[1]) < objective_count, "%s incident step %s names a real objective" % [pack_id, String(raw_step)])
	# Detection rules are seeded by the state, and the SOC page edits them, so
	# their shape is checked once rather than per pack.
	var rule_ids: Dictionary = {}
	for raw_rule in OSState.detection_rule_rows():
		var rule: Dictionary = raw_rule
		var rule_id := String(rule.get("id", ""))
		_check(rule_id != "", "every detection rule has an id")
		_check(not rule_ids.has(rule_id), "detection rule id is unique: " + rule_id)
		rule_ids[rule_id] = true
		_check(String(rule.get("name", "")).strip_edges() != "", "detection rule " + rule_id + " has a name")
		_check(String(rule.get("source", "")).strip_edges() != "", "detection rule " + rule_id + " names a source")
		_check(OSState.SEVERITIES.has(String(rule.get("severity", ""))), "detection rule " + rule_id + " uses a known severity")
		_check(int(rule.get("threshold", 0)) >= 1, "detection rule " + rule_id + " needs at least one event")
		_check(int(rule.get("window", 0)) >= 1, "detection rule " + rule_id + " keeps a positive window")
	# The interface string table is translation readiness: the key set the
	# interface relies on must be present before anyone translates it.
	var missing_keys := Loc.missing(Loc.REQUIRED)
	_check(missing_keys.is_empty(), "strings.en.json covers required keys: " + str(missing_keys))
	# The pseudo-locale is a layout test, not a translation: it must cover every
	# English key and be longer, or it proves nothing about clipping.
	var xx_path := "res://content/strings.xx.json"
	_check(FileAccess.file_exists(xx_path), "the pseudo-locale table exists")
	if FileAccess.file_exists(xx_path):
		var parsed_xx = JSON.parse_string(FileAccess.get_file_as_string(xx_path))
		_check(typeof(parsed_xx) == TYPE_DICTIONARY, "the pseudo-locale table parses")
		if typeof(parsed_xx) == TYPE_DICTIONARY:
			var xx: Dictionary = parsed_xx
			var en := Loc.table()
			for key in en.keys():
				_check(xx.has(String(key)), "pseudo-locale covers " + String(key))
				if xx.has(String(key)):
					_check(String(xx[String(key)]).length() > String(en[key]).length(), "pseudo-locale pads " + String(key))
	# Mission shape: a task with more than four objectives breaks the rule that
	# the board never becomes a checklist of everything.
	OSState._build_mission()
	for raw_task in OSState.tasks:
		var task: Dictionary = raw_task
		_check((task["objectives"] as Array).size() <= 4, "task keeps at most four objectives: " + String(task["id"]))
		for objective in (task["objectives"] as Array):
			_check(String(objective).strip_edges() != "", "objective text is not empty: " + String(task["id"]))
	for step in OSState.CASE_STEPS:
		_check(OSState.case_step_label(String(step)) != String(step), "case step has a label: " + String(step))
	# Competencies are a reading of state, so the definition and the reading must
	# agree on every id or the career page would show a blank row.
	var profile := OSState.competency_profile()
	_check(profile.size() == OSState.COMPETENCY_DEFS.size(), "competency profile matches its definitions")
	for raw_entry in profile:
		var entry: Dictionary = raw_entry
		_check(int(entry["value"]) >= 0 and int(entry["value"]) <= 100, "competency bounded: " + String(entry["id"]))
	for track in OSState.career_paths:
		var fit := OSState.role_fit(String(track["id"]))
		_check(fit >= 0 and fit <= 100, "role fit bounded: " + String(track["id"]))
	# --- Shared internet -----------------------------------------------------
	# The pages are data, so their joins need a check: every link and every
	# index target must resolve, and the five page kinds must all exist.
	var internet := OSState._load_internet_json()
	_check(not internet.is_empty(), "content/internet.json parses")
	var site_ids: Dictionary = {}
	for raw_site in internet.get("sites", []):
		var site: Dictionary = raw_site
		var site_id := String(site.get("id", ""))
		_check(site_id != "", "internet site has an id")
		_check(not site_ids.has(site_id), "internet site id is unique: " + site_id)
		site_ids[site_id] = true
		_check(String(site.get("url", "")) != "", "internet site %s has a url" % site_id)
		_check(OSState.web_page(String(site.get("home", ""))).size() > 0, "internet site %s has a home page" % site_id)
	var kinds: Dictionary = {}
	var page_keys: Dictionary = {}
	for raw_page in internet.get("pages", []):
		var page: Dictionary = raw_page
		var key := String(page.get("key", ""))
		_check(key != "", "internet page has a key")
		_check(not page_keys.has(key), "internet page key is unique: " + key)
		page_keys[key] = true
		_check(not OSState.web_site(String(page.get("site", ""))).is_empty(), "internet page %s names a site" % key)
		_check(String(page.get("path", "")).begins_with("/"), "internet page %s has a path" % key)
		_check(not (page.get("blocks", []) as Array).is_empty(), "internet page %s has content" % key)
		var kind := String(page.get("kind", ""))
		kinds[kind] = true
		if kind == "profile":
			_check(String(page.get("user", "")).strip_edges() != "", "internet page %s names its user" % key)
		if kind == "company":
			_check(String(page.get("domain", "")).strip_edges() != "", "internet page %s names its domain" % key)
		for raw_link in page.get("links", []):
			var link: Dictionary = raw_link
			_check(OSState.web_page(String(link.get("to", ""))).size() > 0, "%s link resolves: %s" % [key, String(link.get("to", ""))])
	for needed in ["search", "paste", "code", "company", "profile"]:
		_check(kinds.has(needed), "the internet carries a %s page" % needed)
	for raw_entry in internet.get("index", []):
		var entry: Dictionary = raw_entry
		_check(String(entry.get("term", "")) != "", "internet index term is not empty")
		for raw_key in entry.get("pages", []):
			_check(page_keys.has(String(raw_key)), "internet index points at a page: " + String(raw_key))
	# --- Linux depth ---------------------------------------------------------
	# A fixed lab host proves the tree shape without depending on which pack the
	# player last opened. It is never saved.
	var linux_ip := "10.99.0.10"
	OSState.hosts.append({"ip": linux_ip, "hostname": "linux-lab-01", "fqdn": "linux-lab-01.lab", "role": "Lab host", "os": "Ubuntu 24.04 LTS", "subnet": "10.99.0.0/24", "state": "online", "latency": 1.0, "ttl": 64.0, "ports": [{"port": 22, "protocol": "tcp", "service": "ssh", "state": "open", "version": "OpenSSH 9.6"}], "users": ["admin", "analyst"], "files": [], "notes": "Validation host."})
	_check(not OSState.remote_resolve(linux_ip, "/etc/shadow").is_empty(), "a Linux host builds its shadow file")
	if linux_ip != "":
		var shadow := OSState.remote_shadow_rows(linux_ip)
		_check(shadow.size() >= 2, "the Linux host keeps shadow hashes")
		var hash_kinds: Dictionary = {}
		for raw_row in shadow:
			hash_kinds[String((raw_row as Dictionary).get("kind", ""))] = true
			_check(String((raw_row as Dictionary).get("digest", "")).length() in [32, 40, 64], "shadow line carries a real digest")
		_check(hash_kinds.has("MD5") and hash_kinds.has("SHA-1") and hash_kinds.has("SHA-256"), "shadow uses MD5, SHA-1 and SHA-256")
		_check(not OSState.remote_authorized_keys(linux_ip, String((OSState.host_by_ip(linux_ip)["users"] as Array)[0])).is_empty(), "the Linux host trusts a deploy key")
		_check(not OSState.remote_cron_rows(linux_ip).is_empty(), "the Linux host keeps cron jobs")
		var journal := OSState.remote_journal(linux_ip, "telemetry", 20)
		var stopped := false
		for raw_line in journal:
			if String(raw_line).contains("Stopped"):
				stopped = true
		_check(stopped, "the journal shows the telemetry service stopping")
		var users: Array = OSState.host_by_ip(linux_ip)["users"]
		_check(bool(OSState.remote_sudo_check(linux_ip, String(users[0]))["allowed"]), "the first Linux account holds sudo")
		if users.size() > 1:
			_check(not bool(OSState.remote_sudo_check(linux_ip, String(users[1]))["allowed"]), "a standard Linux account is refused sudo")
		_check(OSState.remote_chmod(linux_ip, "/tmp", "700") == "", "chmod accepts an octal mode")
		_check(OSState.remote_mode(linux_ip, "/tmp") == "700", "chmod changes the mode")
		_check(OSState.remote_chmod(linux_ip, "/tmp", "abc") != "", "chmod refuses a bad mode")
		_check(OSState.remote_chown(linux_ip, "/tmp", "backup") == "", "chown accepts an owner")
		_check(OSState.remote_owner(linux_ip, "/tmp") == "backup", "chown changes the owner")
		_check(int(OSState.remote_crack_shadow(linux_ip)["tried"]) >= 2, "the shadow file is a crack target")
	# --- PowerShell channel and the forensics view ---------------------------
	_check(OSState.event_sources().has("PowerShell"), "the Event Viewer carries a PowerShell channel")
	_check(OSState.filtered_events("PowerShell", "").size() >= 2, "the PowerShell channel has entries")
	OSState.note_web_visit("pastebin/raw/8f2a")
	var report := OSState.forensics_report()
	_check(bool(report.get("read_only", false)), "the forensics report is read-only")
	_check(not (report.get("browser", []) as Array).is_empty(), "the forensics report reads browser history")
	_check(typeof(report.get("usb")) == TYPE_ARRAY and typeof(report.get("deleted")) == TYPE_ARRAY, "the forensics report carries USB and deleted lists")
	# The pack joins are the importer's rules, run over the shipped packs too:
	# a route to nowhere or an evidence slot that does not exist is a defect in
	# the data, not only in an imported file.
	for raw_pack in packs:
		var pack_entry: Dictionary = raw_pack
		var pack_key := String(pack_entry.get("id", ""))
		var pack_scenario := EngagementCatalog.scenario(pack_key)
		if pack_scenario.is_empty():
			continue
		var join_errors := EngagementCatalog.validate_scenario(pack_scenario, pack_entry)
		_check(join_errors.is_empty(), "%s scenario joins are valid: %s" % [pack_key, str(join_errors)])
		var summary := EngagementCatalog.world_summary(pack_key)
		_check(int(summary["hosts"]) == (pack_scenario.get("hosts", []) as Array).size(), "%s world summary counts its hosts" % pack_key)
		_check(int(summary["tasks"]) >= 1, "%s world summary counts its tasks" % pack_key)
	print("ENGAGEMENTS=%d STRINGS=%d" % [packs.size(), Loc.table().size()])
	print("CHECKS=%d LESSONS=%d STEPS=%d" % [known_checks.size(), lessons.size(), total_steps])
	print("WARNINGS=%d" % warnings)
	print("CONTENT_FAILS=%d" % fails)
	# A missing check id breaks a lesson silently, so it is a hard failure.
	get_tree().quit(0 if fails == 0 else 1)
