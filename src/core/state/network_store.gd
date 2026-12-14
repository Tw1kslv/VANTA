class_name NetworkStore
extends RefCounted
## Owns the machine's network surface: ranges, hosts, the alert queue and its
## triage, containment, finding validation, interfaces, routing and remote
## sessions. OSState exposes the fields as properties so the same call sites
## keep working.

var net_subnets: Array = []
var hosts: Array = []
var alerts: Array = []
var remote_state: Dictionary = {}
var vulnerabilities: Array = []
var packet_capture: Array = []

var alert_status: Dictionary = {}
var alert_owner: Dictionary = {}
var blocked_ips: Array = []
var isolated_hosts: Array = []
var containment_log: Array = []
var vuln_checks: Dictionary = {}

var interfaces: Array = []
var routes: Array = []
var connections: Array = []
var dns_cache: Array = []
var discovered_ips: Array = []

var machine_overrides: Dictionary = {}
var remote_sessions: Array = []
var custom_hosts: Array = []

## Routes, connections and the DNS cache are rebuilt by the interface build
## before any save is applied, so they are not cleared here; the rest mirrors
## the session reset the shell already performs.
func reset() -> void:
	net_subnets = []
	hosts = []
	alerts = []
	remote_state = {}
	vulnerabilities = []
	packet_capture = []
	alert_status = {}
	alert_owner = {}
	blocked_ips = []
	isolated_hosts = []
	containment_log = []
	vuln_checks = {}
	interfaces = []
	discovered_ips = []
	machine_overrides = {}
	remote_sessions = []
	custom_hosts = []

func save_slice() -> Dictionary:
	return {
		"topology": {"discovered": discovered_ips.duplicate()},
		"soc": {
			"status": alert_status.duplicate(true),
			"owner": alert_owner.duplicate(true),
			"blocked": blocked_ips.duplicate(),
			"isolated": isolated_hosts.duplicate(),
			"log": containment_log.duplicate(true),
			"checks": vuln_checks.duplicate(true),
		},
		"interfaces": interfaces.duplicate(true),
		"machines": machine_overrides.duplicate(true),
		"custom_hosts": custom_hosts.duplicate(true),
		"remote": remote_state,
		"remote_sessions": remote_sessions.duplicate(true),
	}

## Remote file trees are re-pointed by the caller: the path rule belongs to
## the filesystem layer, not to the network store.
func apply_slice(data: Dictionary) -> void:
	var topology_data = data.get("topology")
	if typeof(topology_data) == TYPE_DICTIONARY:
		var found = (topology_data as Dictionary).get("discovered")
		if typeof(found) == TYPE_ARRAY:
			discovered_ips = (found as Array).duplicate()
	var soc_data = data.get("soc")
	if typeof(soc_data) == TYPE_DICTIONARY:
		var soc: Dictionary = soc_data
		var status_map = soc.get("status")
		if typeof(status_map) == TYPE_DICTIONARY:
			alert_status = (status_map as Dictionary).duplicate(true)
		var owner_map = soc.get("owner")
		if typeof(owner_map) == TYPE_DICTIONARY:
			alert_owner = (owner_map as Dictionary).duplicate(true)
		var blocked = soc.get("blocked")
		if typeof(blocked) == TYPE_ARRAY:
			blocked_ips = (blocked as Array).duplicate()
		var isolated = soc.get("isolated")
		if typeof(isolated) == TYPE_ARRAY:
			isolated_hosts = (isolated as Array).duplicate()
		var contained = soc.get("log")
		if typeof(contained) == TYPE_ARRAY:
			containment_log = (contained as Array).duplicate(true)
		var checks = soc.get("checks")
		if typeof(checks) == TYPE_DICTIONARY:
			vuln_checks = (checks as Dictionary).duplicate(true)
	var ifs = data.get("interfaces")
	if typeof(ifs) == TYPE_ARRAY and not (ifs as Array).is_empty():
		var saved_ifaces: Array = []
		for raw in ifs:
			if typeof(raw) != TYPE_DICTIONARY:
				continue
			saved_ifaces.append((raw as Dictionary).duplicate(true))
		if not saved_ifaces.is_empty():
			interfaces = saved_ifaces
	var machines_saved = data.get("machines")
	if typeof(machines_saved) == TYPE_DICTIONARY:
		machine_overrides = (machines_saved as Dictionary).duplicate(true)
	var custom_saved = data.get("custom_hosts")
	if typeof(custom_saved) == TYPE_ARRAY:
		custom_hosts = (custom_saved as Array).duplicate(true)
	var rs = data.get("remote")
	if typeof(rs) == TYPE_DICTIONARY:
		remote_state = {}
		var saved_remote: Dictionary = rs
		for key in saved_remote.keys():
			var entry = saved_remote[key]
			if typeof(entry) != TYPE_DICTIONARY:
				continue
			var root = (entry as Dictionary).get("root")
			if typeof(root) != TYPE_DICTIONARY:
				continue
			remote_state[String(key)] = (entry as Dictionary).duplicate(true)
	var remote_saved = data.get("remote_sessions")
	if typeof(remote_saved) == TYPE_ARRAY:
		var saved_remote_sessions: Array = []
		for raw in remote_saved:
			if typeof(raw) != TYPE_DICTIONARY:
				continue
			var entry: Dictionary = (raw as Dictionary).duplicate(true)
			var ip := String(entry.get("ip", ""))
			if ip != "":
				saved_remote_sessions.append(entry)
		remote_sessions = saved_remote_sessions
