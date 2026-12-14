class_name IdentityStore
extends RefCounted
## Owns the workstation's identity surface: the profile strings every app
## shows, the local accounts and groups, and the domain's groups, shares and
## mapped drives. OSState exposes each field as a property, so callers keep the
## same `OSState.username` call site and never learn that the data moved.

var user_name := "Alex Johnson"
var user_role := "Security Analyst · Tier 1"
var company := "VANTA Security"
var product := "SOC Sentinel"
var machine_name := "WKS-ANALYST-07"
var os_name := "VANTA OS 4.7.2"
var os_build := "Build 26200.4471"
var email := "alex.johnson@vanta.security"
var username := "a.johnson"
var local_ip := "10.20.4.17"
var subnet_mask := "255.255.255.0"
var gateway := "10.20.4.1"
var dns_servers := "10.20.0.10, 10.20.0.11"
var domain := "vanta.local"
var env_vars: Dictionary = {}

var accounts: Array = []
var local_groups: Array = []
var session_account := ""
var logon_sessions: Array = []
var logon_seq := 0
var last_auth_error := ""

var domain_groups: Array = []
var domain_users: Array = []
var domain_ous: Array = []
var group_policies: Array = []
var shares: Array = []
var drive_mappings: Array = []
var share_sessions: Array = []
var share_seq := 0
var password_policy: Dictionary = {}

const DEFAULT_PASSWORD := "Vanta#2026"

## Clears the session state only. The profile strings (name, user, machine) are
## set by the profile step that runs before the build, so they are not reset
## here; the address and OS text return to their defaults as before.
func reset() -> void:
	accounts = []
	local_groups = []
	session_account = ""
	logon_sessions = []
	logon_seq = 0
	last_auth_error = ""
	domain_groups = []
	domain_users = []
	domain_ous = []
	group_policies = []
	shares = []
	drive_mappings = []
	share_sessions = []
	share_seq = 0
	password_policy = {}
	env_vars = {}
	product = "SOC Sentinel"
	company = "VANTA Security"
	os_name = "VANTA OS 4.7.2"
	os_build = "Build 26200.4471"
	local_ip = "10.20.4.17"
	subnet_mask = "255.255.255.0"
	gateway = "10.20.4.1"
	dns_servers = "10.20.0.10, 10.20.0.11"
	domain = "vanta.local"

func save_slice() -> Dictionary:
	return {
		"accounts": accounts.duplicate(true),
		"groups": local_groups.duplicate(true),
		"account": session_account,
		"logons": logon_sessions.duplicate(true),
		"logon_seq": logon_seq,
		"domain": {
			"groups": domain_groups.duplicate(true),
			"users": domain_users.duplicate(true),
			"ous": domain_ous.duplicate(true),
			"policies": group_policies.duplicate(true),
			"shares": shares.duplicate(true),
			"drives": drive_mappings.duplicate(true),
			"sessions": share_sessions.duplicate(true),
			"seq": share_seq,
			"password": password_policy.duplicate(true),
		},
	}

## Reads the identity keys back. Saves written before credentials existed still
## have to sign in, so a missing account field and a nested-group parent fall
## back to the seeded template that the build left in place.
func apply_slice(data: Dictionary) -> void:
	var account_templates: Dictionary = {}
	for raw in accounts:
		var seeded: Dictionary = raw
		account_templates[String(seeded["name"])] = seeded.duplicate(true)
	var group_templates: Dictionary = {}
	for raw in local_groups:
		var seeded_group: Dictionary = raw
		group_templates[String(seeded_group["name"])] = seeded_group.duplicate(true)
	var accts = data.get("accounts")
	if typeof(accts) == TYPE_ARRAY and not (accts as Array).is_empty():
		var saved_accounts: Array = []
		for raw in accts:
			if typeof(raw) != TYPE_DICTIONARY:
				continue
			var copy: Dictionary = (raw as Dictionary).duplicate(true)
			var template: Dictionary = account_templates.get(String(copy.get("name", "")), {})
			for key in template.keys():
				if not copy.has(key):
					copy[key] = template[key]
			if String(copy.get("password", "")) == "" and bool(copy.get("enabled", true)):
				copy["password"] = DEFAULT_PASSWORD
			saved_accounts.append(copy)
		if not saved_accounts.is_empty():
			accounts = saved_accounts
	var grps = data.get("groups")
	if typeof(grps) == TYPE_ARRAY and not (grps as Array).is_empty():
		var saved_groups: Array = []
		for raw in grps:
			if typeof(raw) != TYPE_DICTIONARY:
				continue
			var copy: Dictionary = (raw as Dictionary).duplicate(true)
			var template: Dictionary = group_templates.get(String(copy.get("name", "")), {})
			for key in template.keys():
				if not copy.has(key):
					copy[key] = template[key]
			saved_groups.append(copy)
		if not saved_groups.is_empty():
			local_groups = saved_groups
	var logons_saved = data.get("logons")
	if typeof(logons_saved) == TYPE_ARRAY:
		var saved_logons: Array = []
		for raw in logons_saved:
			if typeof(raw) != TYPE_DICTIONARY:
				continue
			var session: Dictionary = (raw as Dictionary).duplicate(true)
			if String(session.get("account", "")) != "":
				saved_logons.append(session)
		logon_sessions = saved_logons
		logon_seq = maxi(int(data.get("logon_seq", saved_logons.size())), saved_logons.size())
	var saved_account = String(data.get("account", ""))
	if saved_account != "":
		for raw in accounts:
			if String((raw as Dictionary).get("name", "")) == saved_account:
				session_account = saved_account
				break
	var domain_data = data.get("domain")
	if typeof(domain_data) == TYPE_DICTIONARY:
		var saved_domain: Dictionary = domain_data
		if typeof(saved_domain.get("groups")) == TYPE_ARRAY and not (saved_domain["groups"] as Array).is_empty():
			domain_groups = (saved_domain["groups"] as Array).duplicate(true)
		if typeof(saved_domain.get("users")) == TYPE_ARRAY and not (saved_domain["users"] as Array).is_empty():
			domain_users = (saved_domain["users"] as Array).duplicate(true)
		if typeof(saved_domain.get("ous")) == TYPE_ARRAY and not (saved_domain["ous"] as Array).is_empty():
			domain_ous = (saved_domain["ous"] as Array).duplicate(true)
		if typeof(saved_domain.get("policies")) == TYPE_ARRAY and not (saved_domain["policies"] as Array).is_empty():
			group_policies = (saved_domain["policies"] as Array).duplicate(true)
		if typeof(saved_domain.get("shares")) == TYPE_ARRAY and not (saved_domain["shares"] as Array).is_empty():
			shares = (saved_domain["shares"] as Array).duplicate(true)
		if typeof(saved_domain.get("drives")) == TYPE_ARRAY:
			drive_mappings = (saved_domain["drives"] as Array).duplicate(true)
		if typeof(saved_domain.get("sessions")) == TYPE_ARRAY:
			share_sessions = (saved_domain["sessions"] as Array).duplicate(true)
		share_seq = int(saved_domain.get("seq", 0))
		if typeof(saved_domain.get("password")) == TYPE_DICTIONARY:
			password_policy = (saved_domain["password"] as Dictionary).duplicate(true)
