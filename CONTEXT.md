# VANTA — Project Context

**This file is the living memory of the project. It must be updated after every
batch of work** (see "Updating this file" at the bottom). `AGENTS.md` holds the
working rules; this file holds what is true about the project *right now* and
why it got that way.

Last updated: 2026-12-14 · Branch `main` · HEAD after the item-11 state split (2026-12-14)

---

## 0. Two agents, one repository (read this first)

This project is worked on by **two agents that never share a machine**: a cloud
agent (headless Linux VM, no display, no audio device, no export templates) and
a local agent (the player's own computer, with a GPU, a screen, audio and
optionally the Godot editor). They share exactly one thing: this git repository
and these two documents.

| | Cloud agent | Local agent |
| --- | --- | --- |
| Runs | Headless Linux VM, no GPU/display/audio | The user's real machine |
| Can verify | State, saves, content, parsing, harness | Plus: visuals, audio, exported builds, editor import |
| Cannot verify | Anything visual or audible; exports | Nothing structural — but must re-run the checks it relies on |
| Owns | `tools/validate_content`, golden path, UI harness runs | Capture/visual review, audio, `tools/build.sh`, playtesting |
| Writes here | Yes — status, checks, batch log | Yes — same rules, same file |

**The handoff rule:** this file is the shared memory. Whoever finishes a batch
updates it before stopping, so the other agent starts from facts instead of
re-deriving them from the diff. Neither agent may assume the other's `user://`
data, saves or running processes exist — only committed files cross over.

**Starting a session (either agent):** pull `main`, read this file end to end,
then `AGENTS.md`, then the latest entries in `plans/UI-Overhaul-Plan.md`. Check
§2 (status) and §10 (limitations) before trusting any earlier claim.

**Finishing a batch (either agent):** commit, push, and leave §2, the affected
sections and §13 accurate. If you could not verify something, add it to §10 —
the next agent will otherwise treat it as done.

---

## 1. What VANTA is

A cybersecurity-career simulator built in **Godot 4.7.2**, presented as a
Windows-like desktop operating system. The player is an analyst at a security
firm: they read mail and a company portal, triage alerts, investigate evidence,
administer a machine (accounts, permissions, services, storage, registry,
network, event log), write a report and end a shift.

The design rule from the plans is: *do not make a game that happens to have a
desktop; make an operating system that happens to be a game.* Every action goes
through the same simulated machine state the applications read, so the terminal,
Computer Management, Explorer and the SOC tools never disagree.

Source plans (read for intent, not as a task list):

- `plans/Advanced-Simulator-Plan.md` — the original vision.
- `plans/Small-Simulator-Plan.md` — the scoped product description.
- `plans/UI-Overhaul-Plan.md` — the running build log. **§16 and §17 are the
  most recent: tooling/content depth and the ten follow-ups.**

---

## 2. Current status

- **The fifth list (`VANTA Improvements.md`) is mostly in, in one batch.** The
  launcher's Continue card wraps its subtitle, Explorer deselects on a click in
  empty space, desktop shortcuts open on a double click (the check looked at
  the release event, which never carries `double_click`), a drag box on the
  desktop selects the icons it touches, the SOC map's hint no longer collapses
  into a column of letters, the taskbar lights only the focused app (an open
  but unfocused window keeps a white bar and no wash), the Network Scanner
  profile rows put name over detail, and quick settings has one way into
  Settings. The Clinic pack gained a second ransomware wave at minute 150 that
  encrypts `/Shares/ClinicalNotes` unless recv-03 is isolated, with a new
  `encrypt` pack effect. The Kestrel BEC pack carries a `mailbox` block, and
  the Mail app has a **Mailbox rules & consents** view where the rule is
  removed and the OAuth consent revoked; both actions close the same objective
  a confirmed finding used to. A remote read and write now obey the mode digits
  (`sudo` is the way past `/etc/shadow`), the Case File cites any evidence item
  and has a **Graph** view (indicator → host → account → evidence), and
  `report_review()` scores a confirmed hypothesis that cites evidence. Save
  format is **14**. **Item 11 is now complete:** `IdentityStore`, `NetworkStore`,
  `TelemetryStore` and `MailboxStore` own the identity, network, telemetry and
  mailbox state and their own save slices, behind the same `OSState` API, so no
  app or test call site changed.
- **Phase 7 of the fourth list is in.** The plan is complete. Explorer now
  selects more than one item (Ctrl toggles, Shift takes a range), moves with
  arrows/Home/End, opens with Enter, recycles with Delete, selects all with
  Ctrl+A and clears with Escape; an empty folder and a path that cannot open
  each say so in the list area. Nine Explorer strings moved into
  `strings.en.json`. A custom pack is now refused when a route names an unknown
  host, a network or host address is malformed, two hosts share an address or
  name, a task has no objectives or more than four, or `vuln_evidence` points at
  a task or objective that does not exist; the menu card previews the seeded
  world (hosts, networks, tasks, alerts, probes and the first ranges).
  `OSState` keeps the state, while address, path, event, account, career and
  web-page rules moved to `src/core/state/` modules behind the same API.
- **Phase 6 of the fourth list is in.** The internet is shared: `content/internet.json`
  supplies a search engine, a paste site, a code host, a company page and a
  profile that all name the same person and domain, and `web_search()` joins
  them by username and domain. The browser opens an unresolved address as a
  search-results page, and every page it opens is recorded in saved browser
  history. Linux hosts now carry real `/etc/shadow` hashes (MD5, SHA-1 and
  SHA-256), `/etc/sudoers`, `/etc/cron.d`, `journald` and `authorized_keys`,
  plus `chmod`, `chown`, `sudo`, `journalctl` and `cron` in the remote shell.
  The Event Viewer has a PowerShell channel. The Case File has a read-only
  Forensics tab (browser history, USB history, deleted files, Linux host
  summary, collected files). Save format is **13**.
- **Phase 5 of the fourth list is in.** Backup, recovery and cloud are state,
  not prose. A pack may carry backup `jobs` with versions, RPO/RTO, integrity
  and off-site copies; Computer Management has a Backup & Recovery page that
  runs, verifies, copies off site and restores a version. Northgate starts with
  two patient files encrypted and closes on a real restore, not on containment
  alone. A pack may also carry a `cloud` account, and the new `cloud` app reads
  and fixes it: public buckets, broad keys, admins without MFA, staging hosts on
  a public address, with an audit log. Three data-only packs are in
  (`VANTA-2026-0446` BEC, `0471` vulnerability management, `0489` cloud
  assessment), so nine packs now run on the same machine. Save format is **12**.
- **Phase 4 of the fourth list is in.** The SOC now has detection rules: four
  seeded rules (source, event id, optional text match, threshold, window,
  severity) are tested against events the session appends, and a rule that
  reaches its threshold inside its window raises one alert. A rule can be
  enabled, suppressed, retuned, tested against the whole log and re-armed from
  a new Detection Rules view in SOC Sentinel. A pack may also carry `events`:
  a `when` condition (time, alert triaged, host isolated, address blocked,
  service stopped, account changed, objective done, a log line) and one effect
  (mail, alert, packet, log), run once from the action that completes the
  condition. Northgate has a clock-driven follow-up mail; Halden mails when
  ws-042 is isolated. Save format is now **11**.
- **Phase 3 of the fourth list is in.** The domain is joined to the permission
  engine. `account_principals()` includes domain groups, so one list decides a
  folder ACL and a share rule. `share_effective()` walks account → domain and
  local groups → share permission → server policy → folder ACL and returns each
  level with a reason. Shares are paths under `/Shares`, published per server
  with a group and a Read/Change/Full permission; `map_drive()` adds a session.
  Explorer has a Network view (all shares, then a share's files), `net use` and
  `net share` work in the terminal, and Computer Management has Domain Users &
  Groups and Group Policy pages. A policy is linked to an OU, so enabling
  "Share access restriction" changes what both joined servers allow. Save
  format is now **10** (domain, shares, drives and sessions).
- **Phase 2 of the fourth list is in.** The Attack Map is now the network:
  `OSState.topology()` turns the pack's ranges, gateways, routers and hosts
  into segments with links, a host is unknown until a discovery run reaches
  it, and a hop exists only where the route table allows it. `nslookup`
  answers from DNS zones (A, CNAME, MX, TXT) instead of the asset list, and
  Halden carries a stale A record on purpose. Routing is a real table per
  host: longest-prefix match, jump routes only usable on the jump host, and a
  described range never reached by the default route. Save format is now **9**
  (discovery is saved).
- **Phase 1 of the fourth list is in.** The Case File app (`casefile`) shows
  the case overview, one merged timeline (event log, alerts, evidence, packets,
  mail) with a source filter, the evidence register with an integrity state,
  and saved hypotheses that cite evidence. The relationship graph waits for
  phase 2. Save format is now **8**.
- The third improvement list (§13, 2026-12-13) is implemented: packs can seed
  their own files and web pages, there are **six packs over four different
  client estates**, a web proxy inspector sits inside the Browser, segmented
  networks need a jump host, a config fix over SSH remediates the finding, and
  the launcher previews a pack and can import a community JSON file.
- Verification at HEAD: `tests/ui_overhaul_check.tscn` **449 passes,
  `FAILS=0`**, no script errors; `tests/golden_path_check.tscn` **465 passes,
  `GOLDEN_FAILS=0`**; `tools/validate_content.tscn` **`CONTENT_FAILS=0`**,
  `ENGAGEMENTS=9`, `STRINGS=55`, `WARNINGS=0`;
  `tests/locale_stress_check.tscn` **`LOCALE_FAILS=0`** (run with the 21 new
  keys). The perf check was re-run after the state split: `PERF_FAILS=0`. The
  screenshot-diff check was **not run**; the changed screens are listed in §10
  with what was and was not viewed.
- **Nine packs, seven worlds.** `VANTA-2026-0417` and `0433` are the ACME
  assessments; `0451` is the ACME incident; `0462` is Northgate Clinic
  (ransomware triage and restore, 172.16.10.0/24), `0478` is Meridian Pay (API
  key leak, 10.50.4.0/24 with a segmented staging range), `0485` is Halden & Co
  (insider exfiltration, 192.168.50.0/24), `0446` is Kestrel Logistics (business
  email compromise, 172.20.6.0/24), `0471` is Ashford Water (vulnerability
  management, 10.80.3.0/24) and `0489` is the Meridian cloud assessment
  (10.60.7.0/24 plus the staging cloud account). The clinic and insider packs
  close on containment (the clinic also needs its restore); the rest close on a
  report.
- Packs carry `tracks` and a `victory` rule: the SOC Analyst and Threat Hunter
  tracks open on `VANTA-2026-0451`, and a delivered engagement hands over to
  the next pack of the player's track.
- The seven defects from the local playthrough are fixed in code (§13). The
  changed screens have now been seen in software-rendered captures: Task Board,
  Network Scanner, desktop captions, the report and its quality review, and the
  shift summary. They have not been seen on a real GPU at another window size.
- Save format is **14**. Triage, containment, finding validation, firewall
  rules, scheduled tasks, the campaign, the Case File's hypotheses, the hosts a
  scan has discovered, the detection rules with their fired flags, the pack
  events that already ran, the backup jobs with their versions and the files a
  restore fixed, the cloud account and its fixes, the domain's groups,
  shares, mapped drives and sessions, and the forensics block (browser
  history, USB history, deleted files) are saved. The report is scored, the
  day advances only on request, and the case chain, terminal history and report
  review, and the mailbox rules and consents with their removed/revoked flags
  are saved.
- Local playthrough 2026-12-08 (Windows host, 1920×1080, driven through
  computer use): launcher → Continue → one shift played to its 17:00 end, using
  Start/search, Network Scanner, Task Board, Terminal, the idle lock and the
  shift-end sign-in. **Seven defects found by hand** (§10, §13). No Godot check
  was run for that batch — no code changed.
- Known unverified areas are listed in §10. Do not restate them as passing.

---

## 3. Non-negotiable product rules

These came out of review rounds and must survive any redesign:

1. **One simulation, three modes.** Normal, Learning and Sandbox differ in
   guidance and consequences, not in physics. Switching mode banks the current
   session and loads that mode's own save.
2. **Learning Mode grants no extra privileges.** It is the same machine and the
   same rules with the guide open. Nothing is unlocked, skipped or made easier
   at the state layer.
3. **Assessment is the same lesson with the guide closed.** Step detail and
   hints are withheld; the score is recorded per lesson. Assessment must not
   change what counts as success.
4. **Permissions govern behaviour.** Account, group, ACL, policy and privilege
   checks decide what the player and the tools can actually do. Denials are
   explained (`last_denial`), not silently ignored.
5. **Mission objectives are capped at four.** Later objectives stay hidden
   until relevant; the task board must not become a checklist of everything.
6. **Only the current lesson step is expanded.** Completed/future steps keep
   their instructions collapsed so the learner cannot read ahead by scrolling.
7. **After-action leads with the result.** Outcome and score first, then
   collapsed detail sections.
8. **The lock screen never reveals the password.** No hint, placeholder or
   autofill that gives it away.
9. **Saves move forward only.** Older saves are upgraded key by key; a save
   from a newer build is refused with an explanation. Never silently start a
   fresh career over an unreadable save.
10. **No binary assets for generated behaviour.** Audio is synthesised at
    runtime; icons are drawn in code; UI copy lives in JSON.

---

## 4. Architecture

```
project.godot          autoloads: OSState, Audio; main scene src/shell/menu.tscn
src/
  core/                state, shell primitives, dialogs, theme
  shell/               menu, desktop shell (main.gd), lock screen, desktop icons
  apps/                application tools, each a Control content node
content/               JSON: lessons, apps, commands, glossary, engagements, strings
tests/                 ui_overhaul_check, golden_path_check, locale_stress_check,
                       fixtures/ (checked-in old-format saves)
tools/                 validate_content, perf_check, compare_shots, screenshot
                       harness, fixture generator, build.sh
plans/                 design and build-log documents
screenshots/           captured stills (live/ is gitignored)
```

### Autoloads

- **`OSState`** (`src/core/os_state.gd`, ~10.5k lines) — the session state and
  the single public API: machine tree and file contents,
  accounts/groups/ACLs/privileges, services and processes, network and remote
  machines, mail/chat/portal, tasks and mission, evidence/findings/alerts,
  shift clock, career and learning state, settings, saves, snapshots,
  onboarding and competencies. It exposes signals (`files_changed`, `toast`,
  `evidence_changed`, `career_changed`, `settings_changed`, `shift_ended`,
  `mode_changed`, `learning_changed`, …); applications listen rather than poll.
  **Stateless rules live in `src/core/state/`** and are called through the same
  API: `NetworkState` (address, mask, CIDR), `FilesystemState` (path parent and
  child), `TelemetryState` (event row and severity weight), `IdentityState`
  (account seed row), `CareerState` (salary, score, promotion threshold) and
  `WebContent` (the public internet's sites and pages, built with a small
  context of session values). Moving a rule there must not change a golden
  result.
- **The mutable session state is owned by four stores** in `src/core/state/`,
  behind `OSState` properties so the call sites stay the same: `IdentityStore`
  (profile strings, accounts, groups, domain, shares, drives), `NetworkStore`
  (ranges, hosts, alert queue and triage, containment, checks, interfaces,
  routing, remote sessions), `TelemetryStore` (event log, detection rules,
  pack events) and `MailboxStore` (rules, consents, address). Each store has
  `reset()`, `save_slice()` and `apply_slice()`; the save payload merges the
  four slices and `_apply_saved()` calls them in turn. Rules that need other
  state (alert indexing, remote path fixing, the online check, pack-event
  fired flags) stay in `OSState` and run after the slice is applied.
- **`Audio`** (`src/core/audio.gd`) — generates PCM16 tones at runtime
  (`notify`, `success`, `error`, `end`), follows `OSState.volume` and
  `sound_enabled`, plays on toasts and shift end.

### Shell

- `src/shell/menu.gd` — new session / continue / options, analyst name, role,
  play mode, engagement pack, unreadable-save reasons. Copy goes through
  `Loc.t`.
- `src/shell/main.gd` (~2.4k lines) — desktop, taskbar, Start, quick settings,
  notifications, Task View, focus overlay, onboarding/welcome cards, keyboard
  shortcuts.
- `src/core/window_layer.gd` — window manager. `open(app_id, args)` checks
  `can_launch_app`, **dedupes by app + identical args** (focuses the existing
  window), builds content via `_make_content`, cascades placement, records
  `note_app_opened`, and persists up to 8 windows in `capture_session()` /
  `restore_session()`.
- `src/core/ui.gd` — `class_name Ui`: colour tokens, fonts (`Segoe UI`-family
  system fonts with fallbacks), stylebox helpers, `fade` (instant when reduce
  motion is on) and `theme()` (high-contrast branch).

### Applications

Computer Management now also carries the Firewall and Task Scheduler pages,
and the Terminal and Text Viewer are multi-session (tabs) and writable.
Explorer supports Ctrl/Shift multi-select, arrow/Home/End/Enter/Delete/Escape
keys, Ctrl+A, an empty-folder line and an inline error line for a path that
cannot open. The menu's pack card now prints the seeded world (hosts, networks,
tasks, alerts, probes and the first ranges).

Registered by id in `window_layer.gd::_make_content` (28 ids) and described to
players in `content/apps.json` (17 entries; the rest are document viewers and
system surfaces). Current ids: `explorer`, `soc`, `casefile`, `cloud`,
`settings`, `notes`, `calc`, `photos`, `archive`, `terminal`, `taskmgr`,
`compmgmt`, `rdp`, `learning`, `mail`, `portal`, `taskboard`, `chat`,
`netscan`, `packets`, `vulnscan`, `logs`, `hashes`, `report`, `career`, `pdf`,
`browser`, `viewer`.
Computer Management now also has a Backup & Recovery page (jobs, versions,
integrity, off-site, restore).
Opening an app calls `OSState.note_app_opened`, which feeds onboarding.

### Mailbox state

A pack may carry a `mailbox` block (address, `rules`, `consents`).
`mailbox_state()` returns the live rows, `mailbox_delete_rule()` and
`mailbox_revoke_consent()` mark them removed/revoked, log a Mailbox event and
credit the objective named in the rule's `finding` through `vuln_evidence`, so
the same work a confirmed probe did is now a real action in the Mail app. The
rows are saved under `mailbox`.

### Content pipeline

`src/core/learning_catalog.gd` loads `content/*.json` and exposes `lessons()`,
`glossary()`, `commands()`, `apps()`. Missing or malformed content is a hard
error, never a silent fallback. Current content: **6 lessons, 21 steps, 6
engagement packs, 25 interface strings**.

- `content/lessons.json` — lesson text, hints, steps and `check` ids.
- `content/engagements.json` — pack framing (client, title, lead, deadline,
  scope, brief) plus `tracks` (which career tracks may open it) and `victory`
  (`report` or `incident`). `EngagementCatalog` resolves/validates the id and
  picks a pack for a track (`packs_for_track`, `pack_for_track`).
- `content/engagements/<id>.json` — the pack's **scenario**: `networks`,
  `hosts`, `alerts`, `vulnerabilities`, `packets`, `employees`,
  `announcements`, `tasks`, `mail`, `chat`, `performance`, plus the values
  that used to be ACME literals: `client_folder`, `case` (title and
  indicators), `vuln_probes`, `vuln_evidence`,   `campaign` (lure mail and
  timeline), `scan_extras` (high ports a full scan finds) and, for an incident
  pack, `incident` (beacon host, persistence task, and the `steps` map from a
  containment action to one objective), and `events` (a condition and an
  effect the pack waits to run). A pack can also carry `files` (seeded
  into its client folder or `/Downloads`), `web_sites` and `web_pages`
  (merged into the simulated internet), `segments` (a range reached only
  through a named jump host) and, for a report pack, `seed_evidence` (the work
  the day already contains). Every section is
  optional; a missing section falls back to the seeded build in `os_state.gd`,
  so a partial file still lands in a playable machine. Player values are
  tokens — `{local_ip}`, `{machine_name}`, `{machine_host}`, `{user_name}`,
  `{username}`, `{domain}` — expanded when the pack loads, so one file serves
  every player name and workstation. A new scenario is a new JSON file plus a
  framing entry; no GDScript. `tools/export_engagement.tscn` dumps the seeded
  build for every pack, which is how these files were first produced.
- `content/strings.en.json` — interface table read by `Loc`. **55 keys**: the
  launcher, the three modes, Settings headers, Explorer (9), SOC Sentinel (11:
  title, subtitle and the nine views), the Case File (7: title and six tabs),
  Computer Management's title, and the Report (2: title and brand).
- `src/core/loc.gd` — `Loc.t(key, english_fallback)`, `Loc.REQUIRED` keys and
  `Loc.set_locale()` for the pseudo-locale stress check. Readiness, not
  translation: missing keys degrade to English, and the validator fails if a
  required key is absent.

---

## 5. Simulation model (what state actually contains)

- **Clock.** Shift starts 09:00, 8 simulated hours, 3 real seconds per
  simulated minute; a warning fires with 60 simulated minutes left. Simulated
  date is fixed at 2026-12-08; `sim_datetime()`, `sim_clock_text()`,
  `sim_date_text()` derive from `shift_day` + `shift_minutes`.
- **Machine.** Filesystem tree with text/binary-ish content, recycle bin,
  archives (zip), photos/PDFs; per-folder ACLs (`Full control` … `Read`) and
  rights (`read`, `traverse`, `write`, `delete`, `execute`, `admin`).
- **Identity.** Accounts and groups; seeded analyst `analyst` / `Vanta#2026`
  (admin) and service account `svc_backup` / `Svc!Backup2026`; privilege lists
  differ for admins and standard users; failed-logon lockout after 5 attempts
  for 180 s; password expiry 90 days.
- **Administration.** Computer Management exposes processes, services, users
  and groups, network adapters, registry, storage partitions and the event log.
  Process lifecycle, service start/stop and policy changes are state changes
  other apps observe.
- **Topology, discovery, DNS and routing.** `topology()` builds segments from
  `net_subnets` (with the router host of each range), host rows with discovery,
  isolation and blocked flags, the links inside a range and between routers
  (a blocked route is a link with its reason), and the jump link into a range
  entered through one host. `is_discovered()` treats the workstation's own
  range as known from the previous pass; `discover_subnet()` writes the hosts a
  scan finds, logs an event and saves them. `route_table()` derives on-link,
  per-range and default rows from the interfaces plus a pack's `routes` key;
  `route_choice()` does the longest-prefix match, refuses a jump route off the
  jump host, and keeps the default route away from a described range.
  `route_problem()` asks the table after the segment check. `dns_zones()`
  derives an internal zone from the host list (A rows plus MX/TXT) and merges a
  pack's `dns` zones, where a pack row replaces a derived row of the same name
  and type; `dns_lookup()` follows a CNAME chain (four hops) and answers A,
  CNAME, MX or TXT. `nslookup` prints the record, not the asset list.
- **Domain, shares and policy.** `domain_groups`, `domain_users`, `domain_ous`,
  `group_policies`, `shares`, `drive_mappings` and `share_sessions` are built
  once per session from the seeded rows plus a pack's optional `shares`,
  `domain_groups` and `group_policies` keys. Domain membership is transitive
  (`domain_groups_for`) and joins the principals list, so a share rule and a
  folder ACL read the same groups. `joined_computers()` derives the domain
  members from the asset list (Windows hosts, no gateway or firewall) and
  `host_ou()` puts each in Workstations or Servers; `policy_hosts()` returns the
  computers linked to a policy's OU, enabled or not. `share_effective()` walks
  the chain and returns share level, filesystem level, the reason and the
  folder path; `share_files()`, `read_share_file()` and `map_drive()` ask it
  first. `create_share()` / `delete_share()` need admin rights, and a share path
  must sit under `/Shares`. The folder under a share carries the owning group's
  ACL, so the two permissions are separately visible and separately deniable.
- **Network and remote hosts.** Hosts with role, OS, ports, power state; SSH and
  Remote Desktop create a *separate* remote session with its own accounts, log,
  wallpaper and filesystem. Remote sessions are built lazily and back-filled for
  older saves. `route_problem(from, to)` reads the pack's `segments`, so a
  range with a `via` jump host answers only from that host; the terminal asks
  before every SSH connect, and `ssh` inside a remote shell pivots.
- **Live remediation.** `check_remote_remediation()` runs on every remote
  write: removing `changeme` from `tomcat-users.xml`, setting
  `<useSecurity>true</useSecurity>` in a Jenkins `config.xml`, rotating the
  deploy `.env` or turning off password SSH sets the matching finding to
  `Remediated`, logs an event and reviews it. The scanner shows the status, so
  the fix is a state change rather than a checklist tick.
- **Web proxy inspector.** The Browser's Inspect button shows the request and
  response headers, cookies and body for the current page and replays a request
  with a changed header, which writes a proxy event and a packet.
- **Work surfaces.** Mail, team chat, company portal, task board (due dates),
  SOC alert queue, evidence locker, notes, report submission and review.
- **Career.** Rank/XP, delivered work, study credit, role paths, competency
  profile and role fit. Competencies are a **reading of existing state**
  (evidence, findings, alerts, lessons, delivery) — deliberately *not* a second
  progression track.
- **Learning.** Steps, checks (20 known ids in `LEARNING_CHECK_IDS`), hints,
  nudges after six simulated minutes on one step, baselines for restart,
  assessment score/best/attempts per lesson.
- **Case chain.** One incident (Luminous Mantle) closes only when four tools
  agree: the alert queue, a log filter, a packet filter and a hash of the
  artefact. `case_steps` records each step, and the fourth writes objective
  `t5:3`. The report app shows `Case n of 4 tools`.
- **Case File.** `case_overview()`, `case_timeline(source)`, `case_evidence_register()`
  and `case_hypotheses()` read the session. Only the hypotheses are new state:
  `case_add_hypothesis()`, `case_set_hypothesis()` (Open / Confirmed /
  Rejected) and `case_link_evidence()`. The timeline joins the event log, the
  SOC queue, the evidence rows, the capture and the mailbox, sorts newest
  first, and filters by source. A register row is `Hashed` when a hash
  evidence cites its title. No relationship graph yet (phase 2).
- **SOC queue.** `alert_status` / `alert_owner` applied to the seeded alerts by
  id (`AL-01`…). `triage_alert()` moves an alert and writes a log event;
  `contain("ip"|"host", …)` blocks an address at dmz-fw-01 or isolates a host,
  closes the matching alerts and records a containment row. `is_ip_blocked()`
  and `is_host_isolated()` are read by `ping`, `ssh`, DNS and the validator.
- **Finding validation.** `validate_vuln(id)` probes the real host: it fails on
  a powered-off or isolated host, a blocked address or a closed port, and on
  success records a `vuln_checks` row and a packet. `confirm_vuln(id)` refuses
  an unvalidated finding and only then calls `review_vuln()` and logs evidence.
- **Live traffic.** `record_traffic()` appends numbered packets from real
  commands: ping (ICMP), nslookup (DNS), ssh (SYN, banner), Network Scanner,
  Vulnerability Scanner probes, the Tomcat login and the scheduled beacon.
- **Administration.** `firewall_rules` (six rules) with `toggle_firewall_rule()`,
  and `scheduled_tasks` (three rows, one malicious) with
  `toggle_scheduled_task()` / `delete_scheduled_task()`; the malicious task is
  recreated from the Run key when deleted.
- **Detection rules.** `detection_rules` holds four seeded rules (event source,
  event id, text match, threshold, window, severity, enabled, suppressed). A
  rule sees only events the session appends: `log_event()` calls
  `_evaluate_detection()` with the new entry, keeps the matching minute stamps
  inside the window, and raises one alert when the threshold is reached. A
  fired rule stays fired until `rearm_detection_rule()`. `set_detection_rule()`
  edits enabled, suppressed, threshold, window and severity; `test_detection_rule()`
  counts the whole log. SOC Sentinel has a Detection Rules view.
- **Conditional events.** A pack may carry `events`: a `when` condition (time,
  alert triaged, host isolated, address blocked, service stopped, account
  changed, objective done, a matching log line) and an `effect` (mail, alert,
  packet, log). `evaluate_incident_events()` runs from the action that completes
  the condition (`log_event`, `triage_alert`, `contain`, `set_service`,
  `set_account_enabled`, `_record`, `tick_shift`), so no second scheduler
  exists. Each event runs once; the fired flag is saved. Northgate has a
  clock-driven follow-up mail and Halden has a stop mail on isolating ws-042.
- **Backup and recovery.** `backup_jobs` (id, name, kind, source, target,
  schedule, status, last, RPO/RTO minutes, off-site flag, integrity, versions).
  `run_backup()` writes a version (a Full run replaces the chain), `verify_backup()`
  checks the manifest, `send_backup_offsite()` copies it, and `restore_backup()`
  writes version file content back to the real tree, clears `encrypted_paths`
  and records the `restore` incident step. A pack's `ransomware` block replaces
  the named files' content at session start, and `incident_contained()` refuses
  while `encrypted_paths` is not empty. `backup_summary()` reports jobs,
  versions, verified, off-site, RPO/RTO and an At risk/Healthy status.
- **Shared internet.** `content/internet.json` carries two sites
  (`SearchLens`, `PasteShelf`) and seven pages of five kinds: search, paste,
  code, company and profile. `_merge_internet()` adds them to `web_pages`/
  `web_sites`, and `web_search()` reads a term index first, then page text, so
  `m.torres` joins the paste (`pastebin/raw/8f2a`), the profile
  (`devhub/u/mtorres`), the repository and the ACME team page. The Browser
  turns an unresolved address into a search-results page. `note_web_visit()`
  keeps the saved history the Case File reads.
- **Linux depth.** A remote host's tree now includes `/etc/shadow` with real
  digests (the passwords are wordlist entries, so `crack` recovers them),
  `/etc/sudoers`, `/etc/cron.d/telemetry` and `/etc/cron.d/backup`,
  `/var/log/journal/app.log` (the telemetry unit stopping), `/var/log/auth.log`
  and `/home/<owner>/.ssh/authorized_keys`. Every node carries a mode and an
  owner. `remote_chmod()`, `remote_chown()`, `remote_sudo_check()`,
  `remote_journal()`, `remote_cron_rows()` and `remote_shadow_rows()` read or
  change them; the remote shell exposes `chmod`, `chown`, `sudo` (refused by
  name for a standard account), `journalctl`, `cron` and `crack`.
- **Forensics.** `forensics_report()` is a read-only reading of the session:
  saved browser history, `usb_history`, `deleted_files` (filled by
  `delete_item()`), visited Linux hosts with shadow/sudo/cron/key counts, and
  the collected file list. The Case File's Forensics tab renders it and has no
  control that writes.
- **Cloud console.** A pack's `cloud` block carries provider, account, region,
  buckets (public flag), users (admin/MFA), keys (scope, age), roles, VMs
  (public address) and an audit list. `cloud_findings()` derives the open
  findings, `cloud_fix()` closes one (bucket, key, user, VM) and appends an
  audit entry; the fix is saved with `cloud_fixes`, so a reload keeps it. The
  `cloud` app has Overview, Storage, Identity, Compute and Audit Log views.
- **Campaign.** `advance_campaign()` runs from `tick_shift`: a lure mail at
  11:00, and at 12:30 a process and a beacon on acme-app-01 unless the player
  blocked `185.220.101.45` or warned the team in chat.
- **Mailbox rules and consents.** A pack's `mailbox` block seeds the rules and
  consents; `mailbox_delete_rule()` and `mailbox_revoke_consent()` mark them
  removed/revoked, log a Mailbox event and credit the objective the rule's
  `finding` names through `vuln_evidence`. The Mail app's **Mailbox rules &
  consents** view is the only caller, and the flags are saved.
- **Remote permissions.** `remote_access()` reads the mode digit (owner or
  other) and returns `allowed` with a `Permission denied (mode …, owner …)`
  reason. `cat` and `remote_write_file(ip, path, text, account)` ask it; `sudo`
  sets the elevated flag for one command, so `sudo cat /etc/shadow` works and a
  plain read does not.
- **Report review.** `report_review()` scores the delivered work out of 100
  across eight checks (evidence count, tool variety, source variety, findings
  reviewed, tasks closed, case correlated, document written) and returns a
  grade and a gap list. The score is saved at submission and shown in the
  report app and the shift summary.
- **Mission shape.** 7 tasks, **22 objectives** (t5 carries four).

---

## 6. Saving, snapshots and modes

- **The payload is assembled from four state slices.** `_payload()` holds the
  core keys and merges `IdentityStore.save_slice()` (accounts, groups, logons,
  domain), `NetworkStore.save_slice()` (topology, soc, interfaces, machines,
  custom hosts, remote, remote sessions), `TelemetryStore.save_slice()`
  (events, event_seq, detection, incident_events) and
  `MailboxStore.save_slice()` (mailbox). Key names did not change, so format 14
  files read the same as before. The cross-slice rules (repointing remote trees,
  dropping sessions of offline hosts, `_index_alerts()`, merging custom hosts,
  re-applying pack-event fired flags) run in `_apply_saved()` after the slices
  load.
- One save per mode: `user://session.save` (normal), `session.learning.save`,
  `session.sandbox.save` via `save_file_for(mode)` / `save_path_for(mode)`.
  A sandbox experiment can never overwrite the live engagement.
- `SAVE_VERSION = 14`, `SAVE_MIN_VERSION = 3`. `_migrate_save()` walks forward a
  version at a time, adding the keys each build expects (objectives, reviewed,
  settings, learning assessments, onboarding, engagement, report review, case
  steps, terminal history, then `soc`, `firewall`, `schedule`, `campaign`, the
  Case File's `casefile` block, the `topology` block with discovered hosts, the
  `domain` block with groups, shares, drives and sessions, the `detection`
  	  rule list with the pack's fired `incident_events`, the `backup` and
	  `cloud` blocks, the `forensics` block with browser history, USB history and
	  deleted files, and the `mailbox` block with its rules and consents)
- **Ordering trap (pack).** `load_game()` must know the save's engagement id
  *before* `_build_session_defaults()`, or the default pack's hosts and alert
  queue are built and kept. It now reads `engagement` from the payload first;
  `_apply_saved()` sets the same values again.
  and keeping unknown keys. A file newer than the build is refused.
- `tests/fixtures/save_v3.txt` and `save_v4.txt` are checked-in old-format
  saves, generated by `tools/make_save_fixtures.tscn` and loaded by the golden
  path, so the upgrade path is proven against a file rather than a dictionary
  built in the test.
- `save_issue` / `save_problem()` / `save_info()` (version + upgraded) let the
  menu explain *why* a save cannot open. `save_upgraded_from` feeds the
  "upgraded on load" subtitle and the welcome-back card.
- The same migration rule is applied by `_read_snapshot()` to lesson baselines
  (`user://lesson_baselines/<id>.save`) and sandbox snapshots
  (`user://snapshots`, exports in `user://exports`).
- `resumed` marks a loaded session so the shell can show the welcome-back card;
  window/desktop state already persists through `capture_session()` /
  `restore_session()`.
- **Ordering trap:** `load_game()` migrates, then `_reset_session()` runs, then
  `_apply_saved()`. `_reset_session()` clears provenance fields, so
  `save_upgraded_from` must be captured locally and assigned *after*
  `_apply_saved()`. This was a real golden-path failure after the migration
  work.

---

## 7. Modes and engagement packs

- `GAME_MODES = ["normal", "learning", "sandbox"]`, with `MODE_LABEL`,
  `MODE_TAGLINE`, `MODE_DESCRIPTION`. `enter_game_mode()` banks the current
  save before loading the target mode.
- Learning Mode auto-opens the guide; Sandbox Mode skips career/report
  consequences and supports snapshot export/import.
- An engagement pack supplies framing (client, title, lead, deadline, scope,
  brief, tracks, victory) and its scenario file supplies the machine. Nine packs
  now cover several client estates; each one is data, not a second simulation.
  The launcher shows a preview card (track, client, difficulty, shift length)
  and imports a community pack from `user://engagements` after checking it.
- `engagement_seed` shifts task due dates deterministically from the player
  name, so replays vary without contradicting authored evidence text.
- **The day advances on request.** `begin_next_day()` increments `shift_day`,
  resets the clock and saves. A delivered engagement closes and the next day
  opens the other pack on the same machine; an open engagement continues. The
  shift summary offers `Start day N`; loading a finished save no longer rolls
  the day forward by itself.

---

## 8. Decision log (and the reasoning)

- **Competencies are derived, not progressed.** The Career page reads evidence,
  findings, alerts, lessons and delivery; adding a parallel XP track would
  double-count the same work and imply unlocks that do not exist.
- **Assessment reuses the lesson.** Same machine, same checks, guide closed and
  score recorded. A separate exam engine would drift from the taught rules.
- **Audio is synthesised.** A ~90 ms sine envelope per event keeps the repo
  asset-free and the Sound page honest; it is a click, not a soundtrack.
- **The second engagement is framing-only.** Rewriting seeded evidence per pack
  would risk contradicting mail and file contents; framing + seeded due dates
  gives replay value safely.
- **Seeded sessions already contain prior work.** t1–t3 tasks and some evidence
  exist at session start, so tests must assert "work remains", not "nothing is
  done". Objectives are still open; onboarding is not already complete.
- **Localization is readiness.** `Loc` + one English table means a translator
  can add `strings.<locale>.json`; extracting prose from lessons is a separate
  job and was deliberately not attempted.
- **Session continuity is made legible, not rebuilt.** Capture/restore already
  existed; the new work is a "welcome back" card summarising shift, rank,
  objectives, evidence and restored windows.
- **The first-ten-minutes card cannot be clicked.** Steps are computed from
  machine state (brief read, guide opened, first evidence, report opened);
  dismissal is saved so it never nags again.
- **The report is scored from state, not from prose.** A rubric over evidence,
  reviews, tasks and the case chain cannot be gamed by wording, and it needs no
  language model. A free-text grader would be a second, unverifiable system.
- **The day is a player action.** Rolling the day on load showed day 2 with day
  1's finished board. The clock now stops at 17:00 until the player asks for
  the next day, which also makes the handover to a new pack explicit.
- **A second wave the player can prevent.** The clinic's extra encryption is a
  pack `encrypt` effect guarded by `unless_isolated`, so the escalation is data
  and the counter is the containment action the mission already teaches. The
  clean copies join the same backup version, so one restore brings both shares
  back instead of a special case.
- **The mailbox is state, not a probe.** A BEC case confirmed only in the
  Vulnerability Scanner teaches that the scanner is the game. Removing the rule
  and revoking the consent are the acts the story describes, and they write
  evidence through `vuln_evidence`, so the two paths agree on what counts.
- **A mode digit is a rule, not decoration.** `cat` and `>` read the mode and
  owner through `remote_access()`; `sudo` is the one call that runs as root.
  Without that, chmod and chown were metadata that no tool respected.
- **The Case File graph is a reading, not a model.** Indicator, host, account
  and evidence come from the case, the alert queue, the host row and the
  register; a missing step prints empty instead of inventing an edge.
- **Screenshots are compared, not described.** A committed baseline plus a
  mean-pixel diff gives the headless agent a way to prove layout work; a
  tolerance of 3/255 ignores font rasterisation and catches a moved card.
- **The pseudo-locale is a layout test.** `strings.xx.json` pads every value so
  `tests/locale_stress_check.tscn` can fail on a label that cannot wrap or
  trim. It is not a translation and never ships as one.
- **A scanner lead is not a finding.** Clicking a row used to mark it reviewed,
  which let the report claim work nobody did. The probe now has to succeed
  against the simulated host, so containment and power state change what the
  player can confirm.
- **Containment is a state change, not a toast.** Blocking and isolating write
  events, close matching alerts and are read by the shell and the probers; a
  button that only printed a message would be the same lie as a static queue.
- **The campaign runs on the clock.** The lure is tied to `shift_minutes`, so a
  player who never reads mail still meets the consequence at 12:30. Warning the
  team in chat is accepted as remediation, because it is what a real analyst
  does while the block is being approved.
- **Deleting a persistent task is not remediation.** The malicious task comes
  back from the Run key, and the app says so; that teaches the difference
  between a task and its launch mechanism.
- **A pack owns its world, including its files and web pages.** Moving the
  documents out of `_build_filesystem()` is what makes a second client real;
  a clinic folder that opens with ACME's scope would break the premise faster
  than a missing host.
- **Segmentation is checked at the terminal, not hidden in the UI.** The player
  can still see the staging host in a scan; the route is what stops them, and
  the message names the jump host so the next step is learnable.
- **Remediation is a state change.** A config edit that the scanner ignores
  would teach that fixing is a report line. The status is written where the
  finding lives, and a fix over SSH is enough.
- **The proxy is part of the Browser.** A second app would split the request
  from the page it belongs to; a toggle keeps the pair together and keeps the
  app count down.
- **The Case File reads; it does not copy.** The overview, timeline and
  register are assembled from the state the tools already write, so a new
  source is a new loop, not a second store. Only a hypothesis is authored, and
  it is saved with the case id it belongs to; the graph waits for the
  topology model in phase 2 instead of inventing edges from names.
- **The map is a reading of the topology, not a model of its own.** Segments,
  gateways, hosts, links and discovery all come from `topology()`, and the
  links come from the same `route_problem()` the terminal uses. A second graph
  built from host names would drift from the machine within one batch.
- **Discovery is state.** An unknown dot is a host no scan has reached, saved
  with the shift, so the map fills as the player works and a reload keeps it.
  The workstation's range is known from the previous pass (the seeded
  `network_scan.txt` says so); a client range is not.
- **A DNS answer is not proof of a host.** `nslookup` prints the record, so a
  stale A row is visible as a wrong address instead of being corrected by the
  asset list. That is the lesson the Halden pack carries.
- **Reachability follows the table.** Longest-prefix match, a jump route usable
  only on the jump host, and no default route into a described range: three
  small rules that make a refused SSH connect the same decision the map draws.
- **The domain is the permission engine, not a second access model.** Domain
  groups are appended to `account_principals`, so a folder ACL can name
  `Finance` and a share rule can name `Finance` and both read the same
  membership. A separate domain-only check would let the two disagree.
- **A share is a path with two permissions.** The share permission belongs to a
  group and the folder ACL belongs underneath it; `share_effective()` reports
  both, and a denial says which gate refused. A share row that carried its own
  copy of the files would be a second file system.
- **A policy is linked to an OU.** Enabling "Share access restriction" lands on
  every joined server in Servers at once, which is what makes a policy a
  policy rather than a per-host switch. The enable flag changes effect, not the
  link.
- **The share lives in the same disk.** `/Shares/Finance` is a real folder in
  the VFS, so Explorer, the terminal and the ACL editor already work on it; the
  share layer adds the gate in front. A remote file tree for a file server the
  simulation never SSHes into would be a second machine for no gain.
- **A capture is a file plus an evidence row.** The PNG goes to
  `user://captures` and the row cites the absolute path, so the report can be
  checked against something that exists.

---

## 9. Commands

```bash
# Engine used by every check (not vendored)
GODOT=~/bin/Godot_v4.7.2-stable_linux.x86_64

# Import after adding/moving resources
"$GODOT" --headless --path . --import

# Content validator (fast)
"$GODOT" --headless --path . res://tools/validate_content.tscn
# expect: CONTENT_FAILS=0 ... ENGAGEMENTS=9 STRINGS=55 WARNINGS=0

# End-to-end career path (fast-ish)
"$GODOT" --headless --path . res://tests/golden_path_check.tscn
# expect: GOLDEN_FAILS=0

# Full UI harness (~2 minutes)
"$GODOT" --headless --path . res://tests/ui_overhaul_check.tscn
# expect: FAILS=0, no SCRIPT ERROR / Parse Error lines

# Pseudo-locale layout stress (padded strings, every app)
"$GODOT" --headless --path . res://tests/locale_stress_check.tscn
# expect: LOCALE_FAILS=0

# Performance budget (startup, mission, content, save)
"$GODOT" --headless --path . res://tools/perf_check.tscn
# expect: PERF_FAILS=0, with PERF_* numbers printed

# Regenerate the old-format save fixtures (only when the payload changes)
"$GODOT" --headless --path . res://tools/make_save_fixtures.tscn

# Screenshot baseline diff (after tools/screenshots.sh)
tools/screenshot_diff.sh            # compare live against baseline
tools/screenshot_diff.sh --accept   # replace the baseline after looking

# Screenshots (needs a software render stack)
tools/setup_capture_env.sh     # once, builds ~/.vanta-capture, no root
tools/screenshots.sh           # writes screenshots/live/*.png
```

CI (`.github/workflows/headless.yml`) runs validator → golden path → harness on
push/PR, fails on any script/parse error or non-zero failure count, and offers a
manual screenshot job.

---

## 10. Known limitations (honest state)

### Cloud-only limits (the local agent should close these)

- **No GPU/display in the Cloud VM.** Screenshots require the private
  Xvfb + Mesa lavapipe stack from `tools/setup_capture_env.sh`; without it,
  visuals cannot be seen at all. On a local machine with a display, run the
  game directly instead — that is the better place to judge layout.
- **Export templates are absent in the Cloud VM**, so `tools/build.sh` has never
  produced a binary here. It fails with instructions rather than obscurely. A
  local machine with templates installed can produce and play the real build.
- **Audio output is unverified** — headless has no audio device. The tone
  generation and volume logic are exercised only by construction. Only the
  local agent can confirm the tones, the volume slider and the Sound toggle.
- **The GitHub workflow has never executed from the Cloud VM.** Its steps are
  written but not observed; treat the first real run as unproven until it
  passes, and fix the log rather than assuming infrastructure failure.
- **The newest UI has been seen in software captures, not on a GPU.** The
  cloud agent viewed, at 1920×1080 through Xvfb + lavapipe: the desktop and its
  captions, Network Scanner, Task Board, the report with its quality review,
  the shift summary, the Settings System page, the lesson page and the
  after-action report. Still unviewed by anyone: the Settings Accessibility and
  Sound pages, the Competencies card, the assessment states, and every screen
  at a smaller window size.
- **CI/export coverage is not proof of gameplay feel.** Harness and golden path
  prove state transitions, not readability or fun.
- **The new screens have not been viewed.** SOC Sentinel's six views, the
  Vulnerability Scanner validation block, the Firewall and Task Scheduler
  pages, the Browser consoles, the shell tab strip, the Explorer new-file
  button and the live campaign card have only been built headless. They parse
  and their state changes are tested; no capture was taken in this batch.
- **Audio was not heard.** Three new tones (critical chime, terminal bell,
  key click) follow the existing synthesis path, but headless has no device.
- **The screen capture path was not observed.** `capture_screen()` saves a PNG
  and logs evidence; on a headless dummy renderer the image may be blank, and
  no one has opened the file.
- **The pack scenarios were checked, not read on screen.** The loader, the
  token fill and the per-pack data are covered by the validator and the golden
  path, and both scenario files are loaded headless. The second pack's new
  mail, announcement and chat copy has never been displayed, and the day-2
  hand-over into it has not been played by hand. The two files also repeat the
  same 15-host estate, which is intended (one estate, two engagements) but
  doubles the content volume; a third pack is the real test of the loader.
- **The item-11 state move is done; the filesystem, career and telemetry
  *rules* remain in `OSState` by design.** Identity, network, telemetry and
  mailbox state now live in `src/core/state/`, but the filesystem tree, career
  progression, mission and evidence are still fields of the autoload. The
  remaining split is not planned; it would touch the save migration again for
  no call-site gain.
- **The menu sizing, the taskbar minimize fix and the desktop drag box were
  not viewed.** The harness drives a real pointer press, drag and release and
  asserts the box appears and selects, and it asserts the focus leaves a
  minimized window. No capture round was run, so the larger session buttons,
  the spacing under their subtitles and the box on a real screen are unverified
  by eye.
- **The fifth list's new screens were not all viewed.** The capture round did
  view the SOC overview (the map hint is a single line again) and the Network
  Scanner profile rows (name over detail, no overlap). Not viewed: the
  launcher's wrapped Continue subtitle, the Explorer deselect click, the desktop
  double click and selection box, the unfocused taskbar bar, the quick-settings
  header without its gear, the Mail **Mailbox rules & consents** view, the Case
  File **Graph** view and the second ransomware wave.
- **Explorer multi-select and the empty/error lines have not been viewed.** The
  Ctrl/Shift logic, keyboard moves and the two new lines are covered by the
  harness only. No capture round was run in this batch.
- **The pack preview card's world line has not been viewed.** Its counts come
  from `EngagementCatalog.world_summary` and are covered by golden and
  validator checks, but the card has not been seen on screen.
- **The new tools and panels have not been viewed.** The scan profile rows,
  the aggressive-scan alert, the remote desktop system panel, the terminal
  `base64`/`hex`/`crack` output and the state-aware chat replies are covered by
  headless checks only. No capture round was run in this batch.
- **The incident pack has not been seen or played by hand.** The SOC Analyst
  path, the five incident tasks, the containment hand-over and the refusal of
  the report path are covered by the golden path only. No capture round was run
  in this batch, so the incident Task Board, its mail and its chat have never
  been displayed.

### Still open for whoever gets there first

- **The seven playthrough defects have been seen in captures.** Task Board,
  the Network Scanner header, desktop captions and the shift summary were
  viewed in the software-rendered sheet. The first-day card, the Learning-save
  note and the idle lock are proven by the harness only.
- **The app-coverage hole is closed.** The harness opens every registered app
  id (all but `learning`, which is opened in Learning Mode), so a window that
  fails to build fails a check instead of hiding behind a green count.
- **The seeded build is still the fallback.** The topology, mail, tasks and
  findings live in the pack files, but `os_state.gd` still carries a full ACME
  build for a missing or partial file. That keeps a session playable and also
  means the seeded literals must be kept in step when the schema changes.
- **Four estates, six engagements.** ACME still has two assessment packs and
  one incident pack over the same estate. Northgate, Meridian and Halden now
  carry their own hosts, findings, files, mail and, for Meridian, a segmented
  staging range and two web pages. None of the three new worlds has been seen
  on screen or played by hand.
- **The new packs have not been viewed or played.** The clinic, fintech and
  insider scenarios are covered by the validator and the golden path only. The
  new Browser inspector, the scanner's `Remediated` row, the launcher preview
  card and the custom-pack dialog have not been viewed in a capture round.
- **Custom packs are not loadable by a URL.** The import reads a JSON file from
  `user://engagements`; there is no file picker outside the user data folder and
  no live re-validation after the first refusal message.
- **Explorer has single-item selection.** Ctrl+C / Ctrl+X / Ctrl+V and the
  context menu act on the last clicked item; rubber-band multi-select is not
  implemented, so "multi-file" means repeated copy/paste, not a multi-selection.
- **SOC and console copy is English-only.** New strings are literals in the
  apps, like the apps that shipped before them; they are not in
  `strings.en.json` yet.
- **The harness clicks at control centres and row edges.** It proves hit
  testing for the cases it covers; it is not a substitute for a person using
  the apps.
- **The screenshot baseline is 8.2 MB of PNGs.** It is committed on purpose;
  if the repository size becomes a problem, capture at 1280×720 instead of
  dropping the comparison.
- **The domain pages, the Network view and `net` have not been seen.** Domain
  Users & Groups, Group Policy, the Explorer share list and share contents, and
  the `net use` / `net share` output ran only in the headless harness. The long
  member list and the share grid at a real window size are unchecked. No
  capture round was run in this batch.
- **The topology map has not been seen.** The segment columns, host dots,
  link colours, labels, the picked-host card and its actions have run only in
  the headless harness. Placement, label overlap and contrast at a real window
  size are unchecked, and no capture round was run in this batch.
- **The DNS answers were checked by state, not by eye.** `nslookup`, the CNAME
  chain and the MX/TXT rows are proven by the golden path and the validator;
  the terminal output has not been read on screen.
- **The Case File has not been seen.** Its four views, the merged timeline,
  the register and the hypothesis buttons have run only in the headless
  harness; no capture was taken in this batch. The relationship graph named in
  the plan is not built (phase 2). The chain is still advanced by the four
  tools; the app shows it rather than replacing it.
- One full shift played by hand in Normal mode, then an assessment attempt.
- A sandbox snapshot exported on one machine and imported on another (the file
  format is designed for it; it has never crossed machines).
- A real GPU pass at 1920×1080 and at a smaller window, over the new cards.
- The GitHub workflow has still never run; the new steps are written, not seen.

---

## 11. Gotchas that have already cost time

- **Two cards shared the top-right corner.** The induction card and the
  first-day card were both anchored there, so the later one covered the
  induction's close button and "the card never dismisses" was really "the click
  hits another card". Check corner placement before trusting a click report.
- **An ellipsis does not stop a wrap.** `assessment_checklist.txt` shortened to
  `assessment_chec…` still wrapped inside the word, because the label wraps on
  characters when a token is wider than the line. Break at `_` or `-` and put
  the rest on the second line; keep the ellipsis for names with no separator.
- **A modal that does not anchor itself lands in the corner.** `ShiftSummary`
  relied on its caller to set full-rect anchors, so the capture showed the card
  at the top-left with no shade. `setup()` now anchors itself.
- **Capture and the harness share `user://`.** Run them one after the other,
  not at the same time, or one run's save can land in the other's session.
- **`save_info()` read the save mode from the top level.** The payload writes
  it under `profile`, so every Learning and Sandbox save looked like Normal and
  `save_problem()` reported "could not be matched to this mode".

- **GDScript warnings are errors** in this project (untyped inference on typed
  vars, `String(int)`, shadowing a Node method name, unused signals).
  A "passing" run must have no `SCRIPT ERROR` / `Parse Error` lines.
- **Stale lesson baselines** in `user://lesson_baselines/` broke harness
  restarts after the save format changed; migration now runs inside
  `_read_snapshot()`.
- **`window_layer` dedupes app + args**, so "open the guide again" focuses the
  existing window. Tests that expect a second window are wrong.
- **Taskbar buttons are reused and restyled**, not rebuilt; the harness holds a
  reference across a refresh to prove focus/hover survive.
- **`Label` with autowrap plus an overrun mode collapses to 1 px** — this once
  made every desktop shortcut caption invisible.
- **Stylebox overrides drop content margins** — the Start search field clipped
  its placeholder and caret until margins were restored.
- **`_reset_session()` clears provenance.** See the ordering trap in §6.
- **Seeded state means "empty" assertions are false.** Check for open work, not
  for zero work.

---

## 12. Where the next work would go (not started)

Candidates only; nothing here is promised or in progress. Four improvement
lists are done; the fifth (`VANTA Improvements.md`, 11 items) is fully built,
including the state split that item 11 asked for (2026-12-14).

**The fourth list (`VANTA_Improvements.md`, 19 sections) now has a plan:**
`plans/Next-Improvements-Plan.md`. It picks seven phases — Case File, network
topology and DNS, domain and shares, detection rules and events, recovery and
cloud, shared internet and OS depth, then polish and the `OSState` split — and
says why sections 15, 16, 17 and most of 14 are not planned. **Phases 1 (the
Case File app), 2 (topology, DNS and routing), 3 (domain, shares and group
policy), 4 (detection rules and conditional events), 5 (recovery, the cloud
console and three new engagement types), 6 (shared internet, Linux depth, a
PowerShell channel and the read-only Forensics view) and 7 (Explorer polish,
pack import joins and preview, and the stateless `OSState` split) are done.**
The plan is complete; the follow-ups below are not in it.

1. **Look at the new screens** in a capture round: SOC views, validation block,
   Firewall, Task Scheduler, Browser consoles, shell tabs, campaign mail.
2. **Watch the GitHub workflow run once.** The perf, pseudo-locale and
   screenshot-diff steps have never executed.
3. **Play a delivered engagement into day 2 by hand.**
4. **A real GPU pass** at 1920×1080 and at a smaller window.
5. **A case-file window** for the Luminous Mantle chain, instead of a pill.
6. **Localise the lesson prose and the new app copy.**
7. **A playable export** on a host with templates, and an audio check by ear.
8. **Author a third scenario as content only**, to prove the loader on a pack
   that was never a GDScript build. It should also carry a different host
   estate, not a copy of the ACME one.
9. ~~Add a second incident pack and more track coverage.~~ Done: Northgate and
   Halden are incident packs, Meridian is a report pack, and every track has a
   rotation.
11. **View and play the three new worlds.** The clinic, fintech and insider
    packs need a capture round and a hand-played shift; the pivot and the live
    remediation have only been exercised by the golden path.
12. **Give each incident pack its own persistence.** Both incident packs share
    the `telemetry` scheduled task and binary name, because the task list is
    still seeded rather than pack data. A pack key for the task row would let a
    clinic ransomware job look different from the ACME beacon.
10. ~~Give the password audit a real shadow file.~~ Done in phase 6: a Linux
    host's `/etc/shadow` carries real MD5/SHA-1/SHA-256 digests and `crack`
    recovers the wordlist entry, locally and over SSH.

Original ranking, kept for the reasoning behind each fix:

1. **Make the Task Board clickable, with a harness case first.** It is the hub
   of the engagement and it is dead to the mouse. Write the failing
   `ui_overhaul_check` case (open `taskboard`, click a row, assert the detail
   title changes), then fix the cause. This also closes the coverage hole that
   let it ship.
2. **Let the first-day card be dismissed.** `✕` and `Continue working` both
   need to write the dismissal flag the state already keeps, and the harness
   should click them rather than calling the state api.
3. **Close the coverage hole properly.** Open every app id in the harness at
   least once — 17 of 26 are never built — so a dead control cannot hide behind
   a passing count.
4. **Fix the Network Scanner header** (shrink the target field, pin `Scan` to
   the right edge) and **desktop caption wrapping** (word-smart wrap plus the
   full name in a tooltip).
5. **Give the shift an ending.** At 17:00 show what was delivered, what was
   left open and the rank/XP change, instead of dropping to sign-in and back to
   the launcher. The launcher's saved-at timestamp is the only trace today.
6. **Explain the unmatched Learning save** on the launcher, or hide the note
   when it has nothing to do with the mode being continued.
7. **Retune the idle lock.** A game about reading mail, evidence and reports
   locks itself out mid-read; either lengthen the idle window a lot, or make the
   lock a deliberate action outside Sandbox.

---

## Updating this file (required after every batch)

A **batch** is one coherent round of changes: a feature, a fix set, a review
response, a tooling change, or a docs change like this one.

After each batch, before reporting back:

1. Update **Last updated** and **HEAD** at the top.
2. Update **§2 Current status** with the new check numbers (only what actually
   ran).
3. Edit the affected sections in place — architecture, content counts, save
   version, commands, gotchas — so nothing in the file is stale.
4. Add or extend the matching entry in **§13 Batch log** (newest first): date,
   what changed, why, checks run, what remains unverified.
5. Move anything newly disproven into **§10 Known limitations**; never delete a
   limitation just because it became inconvenient.
6. Keep decisions in **§8** with their reasoning; do not silently reverse an
   earlier decision — record the reversal and why.

If a batch changes no facts (pure formatting), say so in the log instead of
rewriting sections.

---

## 13. Batch log

**2026-12-14 — Item 11 state split and three shell fixes**
Finished the last open item of `VANTA Improvements.md` and three defects the
player reported. Save format stays 14: no key changed, only who writes it.

1. **State split.** Four new owners in `src/core/state/`: `IdentityStore`,
   `NetworkStore`, `TelemetryStore`, `MailboxStore`. Each holds its fields and
   implements `reset()`, `save_slice()` and `apply_slice()`. `OSState` exposes
   every moved field as a property forwarded to its owner, so all 26 apps and
   every test keep the same `OSState.hosts` / `OSState.accounts` call sites.
   `_reset_session()` now calls the four `reset()` methods; `_payload()` merges
   the four slices; `_apply_saved()` calls the four `apply_slice()` and then
   runs the cross-slice rules that stay in `OSState` (remote path repointing,
   offline-session filtering, `_index_alerts`, custom-host merge, pack-event
   fired flags). The save keys and their order of meaning are unchanged.
2. **Golden check for the round trip.** The Kestrel mailbox section now writes
   a log event, disables `svc_backup`, triages an alert and removes a mailbox
   rule, saves, reloads and asserts all four survived, plus that the payload
   carries the identity, network, telemetry and mailbox slices and the domain.
3. **Menu buttons.** The session column is 470 px wide (was 392) and every big
   button is 84 px tall with 13 px vertical padding and a 4 px gap, so the
   subtitle no longer runs under the bottom edge.
4. **Taskbar and minimize.** `_pick_active()` skips minimized windows. A
   minimized window is still `visible` for the length of its animation, so the
   picker used to choose it again and the taskbar kept the focus wash.
5. **Desktop drag box.** The shell root is now `MOUSE_FILTER_IGNORE`, the box
   is driven from `_input` (before the GUI) instead of `_unhandled_input`, and
   it uses the event's own position rather than the live mouse position. Motion
   over an icon is consumed by that icon, which is why a drag stopped updating;
   a press on the wallpaper never reached the handler at all because the root
   control stopped it. Modals and the lock screen suppress the box.
6. **Harness cases rewritten.** The legacy marquee case called
   `_finish_marquee()` directly, which is how the shipped bug passed. It now
   pushes a real press, drag and release through the viewport and asserts the
   box starts, draws and selects. A new case minimizes the focused window and
   asserts the focus moves away.

Checks run at HEAD: validator `CONTENT_FAILS=0 ENGAGEMENTS=9 STRINGS=55
WARNINGS=0`; golden **465 passes, `GOLDEN_FAILS=0`** (6 new round-trip
assertions); harness **449 passes, `FAILS=0`**, no script errors (3 new desktop
box cases, 1 new minimize case); perf **`PERF_FAILS=0`**.
**Unverified:** no capture round, so the 470 px menu column, the 84 px button
spacing, the drag box and the taskbar state were not seen on a real display;
they are proven by the harness and by reading the layout code only. The
screenshot-diff check was not run.

**2026-12-14 — Fifth list: the 11-item polish and depth batch**
Worked `VANTA Improvements.md` in one batch. Save format 13 → 14.

1. **Launcher.** The Continue subtitle wraps inside the card and the upgrade
   note is shorter, so the text no longer runs past the window.
2. **Desktop and Explorer.** A click on empty Explorer space clears the
   selection (the grid now fills the pane and handles the click). Desktop icons
   open on a double click — the old check read the release event, which never
   carries `double_click` — and a drag on the wallpaper draws a selection box
   that selects every shortcut it touches. A desktop click also leaves no
   window focused.
3. **Taskbar.** Only the focused app gets the light wash. An open, unfocused
   window keeps a bar of the same width, now white.
4. **Small layout defects.** The SOC map's hint had no minimum width, so it
   wrapped to one character per line; it is a normal line again. Network
   Scanner profile rows put the name over the detail instead of squeezing two
   labels and a dot into 210 px. Quick settings lost its header gear, so
   "All settings" is the only door.
5. **Live escalation.** New pack effect `encrypt` (paths, note, alert, log) and
   a `unless_isolated` guard on a timed event. Northgate's
   `northgate-second-wave` runs at minute 150 and encrypts
   `/Shares/ClinicalNotes` unless `recv-03` was isolated first. The clean copies
   join the same backup version, so the existing restore closes it. The pack
   seeds the ClinicalNotes files and a second share.
6. **Interactive mailbox.** Pack key `mailbox` (address, rules, consents);
   `mailbox_state()`, `mailbox_delete_rule()` and `mailbox_revoke_consent()`
   mark the rows, log a Mailbox event and credit the objective named in
   `vuln_evidence`. The Mail app gained **Inbox / Mailbox rules & consents**
   tabs. Kestrel carries one rule and one consent.
7. **Shell and forensics depth.** `remote_access()` enforces the mode digit for
   `cat` and `>`; `sudo` runs one command as root. `remote_write_file()` takes
   an optional account and refuses a write the mode forbids.
8. **Case File.** Each hypothesis has an evidence picker for any unlinked item
   (not only the newest). A **Graph** view draws indicator → host → account →
   evidence from live state, with the case evidence listed underneath.
9. **Report.** `report_review()` gained an eighth check: a confirmed hypothesis
   that cites evidence. The document check dropped from 15 to 5 points so the
   total stays 100.
10. **Localisation.** 21 keys moved into `strings.en.json`, `strings.xx.json`
    and `Loc.REQUIRED`: SOC Sentinel's title, subtitle and nine views, the Case
    File's title and six tabs, Computer Management's title, and the Report's
    title and brand. STRINGS is now 55.
11. **Not done.** The full `OSState` state-ownership split (item 11's first
    half). It needs its own batch; a half-moved autoload would be worse than
    the current seam.

Checks run at HEAD: validator `CONTENT_FAILS=0 ENGAGEMENTS=9 STRINGS=55
WARNINGS=0` (new rules: an `encrypt` effect must name files the pack seeds, an
`unless_isolated` host must exist); golden **458 passes, `GOLDEN_FAILS=0`**
(mode 640 refuses `/etc/shadow` to a non-root account, root passes, the second
wave fires at 150 and is prevented by isolation, the Kestrel rule/consent close
their objectives and survive a reload, a format 13 save opens with a mailbox);
harness **446 passes, `FAILS=0`** (taskbar rule rewritten, Explorer deselect,
desktop double click and selection box, Case File at six views); locale
**`LOCALE_FAILS=0`**. A capture round ran and regenerated
`screenshots/live/`; the SOC overview and Network Scanner were inspected.
**Unverified:** the perf check was not re-run; every screen listed in §10 under
"not all viewed" has no capture; the screenshot-diff check was not run.

**2026-12-13 — Phase 7: Explorer polish, pack joins and the `OSState` split**
Built the last phase of `plans/Next-Improvements-Plan.md`. No save key was
added, so the format stays 13.

1. **Explorer selection.** `_selection` is an array of paths with an anchor;
   a plain click replaces it, Ctrl toggles one item and Shift takes the run
   between the anchor and the click. Ctrl+A selects all visible items; the
   status line counts the selection.
2. **Explorer keys and states.** Arrow/Home/End move the selection, Enter opens
   it, Delete recycles it (through the same confirm dialog), Escape clears it,
   and Ctrl+C/X/V act on every selected item. Typing in the search field is not
   captured. An empty folder and a failed navigation each show a line in the
   list area instead of only a toast.
3. **Explorer copy.** Nine keys (`explorer.search`, `quick_access`, `this_pc`,
   `network`, `empty`, `empty_search`, `items`, `selected`, `open_failed`) were
   added to `strings.en.json`, the pseudo-locale and `Loc.REQUIRED`.
4. **Pack import joins.** `EngagementCatalog.validate_scenario()` checks host
   addresses and names for duplicates and validity, declared ranges and their
   gateways, a route's host and range, task ids and 1-4 non-empty objectives,
   `vuln_evidence` slots (task and objective that exist) and, for an incident
   pack, its `incident.steps`. The importer runs it before the pack joins the
   list, and the validator runs it over every shipped pack.
5. **Seeded-world preview.** `world_summary()` counts hosts, networks, tasks,
   alerts and probes and lists the ranges; the menu's pack card prints it.
6. **`OSState` split.** New `src/core/state/` modules hold the stateless rules:
   `NetworkState` (address, mask, DNS list, CIDR), `FilesystemState` (parent and
   child paths), `TelemetryState` (event row, severity weight), `IdentityState`
   (account seed), `CareerState` (salary text, score, promotion threshold) and
   `WebContent` (the 275-line public internet builder, now taking a small
   context of session values). `OSState` keeps its public functions as thin
   wrappers, so no caller changed.

Checks run at HEAD: validator `CONTENT_FAILS=0 ENGAGEMENTS=9 STRINGS=34
WARNINGS=0`; golden **432 passes, `GOLDEN_FAILS=0`**; locale
**`LOCALE_FAILS=0`**; perf **`PERF_FAILS=0`** (session 29 ms, save 5 ms).
Harness **443 passes, `FAILS=0`**, no script errors (the new cases select with
plain/Ctrl/Shift, move with keys, and show the empty and error lines).
**Unverified:** the Explorer selection, the empty/error lines and the pack
card's world line have not been viewed (no display in the Cloud VM); the
screenshot-diff check was not run.


**2026-12-13 — Phase 6: shared internet, Linux depth and forensics**
Built the sixth phase of `plans/Next-Improvements-Plan.md`. The names a player
finds in one place now lead to the others, and a Linux host is a filesystem a
player can read and change rather than a port list.

1. **Shared internet.** `content/internet.json` holds SearchLens and PasteShelf
   plus seven pages of five kinds (search, paste, code, company, profile).
   `_merge_internet()` weaves them into `web_pages`/`web_sites`, keeping the
   extra `kind`, `user` and `domain` fields. `web_search()` reads the term index
   first, then page text, and returns at most eight hits. `m.torres` joins the
   paste, the profile, the repository and the ACME team page; the paste, the
   profile and the team page link to each other.
2. **Browser.** An address that does not resolve becomes a search-results page
   (`search:<query>`) with one card per hit, and every opened page calls
   `OSState.note_web_visit()`, so the history is saved rather than window-local.
3. **Linux depth.** `_build_remote_host()` now writes `/etc/shadow` (root
   SHA-256, then MD5, SHA-1 and SHA-256 for the host's users, all wordlist
   entries so `crack` recovers them), `/etc/sudoers`, `/etc/cron.d/telemetry`,
   `/etc/cron.d/backup`, `/var/log/journal/app.log` (the telemetry unit
   stopping), `/var/log/auth.log` and `/home/<owner>/.ssh/authorized_keys`.
   `_remote_seed_meta()` gives every node a mode and an owner.
4. **Remote shell.** New `chmod`, `chown`, `sudo`, `journalctl`, `cron` and
   `crack`. `remote_chmod()` accepts 3-4 octal digits only and both changes log
   an Endpoint event; `remote_sudo_check()` allows root and the host's first
   account and refuses a standard account by name, logging the refusal; `ls`
   prints the mode and owner, so a change is visible.
5. **PowerShell channel.** Two seeded events (script-block download cradle and
   a Defender preference attempt) with source `PowerShell`, so the Event
   Viewer's source picker gains a channel without a new screen.
6. **Forensics view.** `forensics_report()` reads browser history, USB history,
   deleted files (recorded by `delete_item()`), every visited Linux host's
   shadow/sudo/cron/key/auth counts and the collected file list. The Case File
   has a `forensics` tab that renders it with no buttons; state is only read.
7. **Save.** `SAVE_VERSION` 12 → 13, adding a `forensics` block. A format 12
   save opens with an empty history, USB list and deleted list.
8. **Checks.** Validator: internet JSON parses, unique sites and page keys,
   every page names a real site, every link and index target resolves, all five
   page kinds exist, the profile names its user and the company page its
   domain; a lab Linux host carries shadow hashes in all three digests,
   authorized_keys, cron jobs and a journal that shows the stop, chmod/chown
   round-trip and refuse a bad mode, sudo allows the first account and refuses
   the second, and the shadow is a crack target; the PowerShell channel exists;
   the forensics report is read-only and reads history. Golden: the search
   joins the three pages, an unknown search is empty, every internet link
   resolves, shadow hashes crack, chmod/chown change and survive `ls` values,
   journalctl shows the service stop, cron and keys list, PowerShell has
   entries, the forensics report holds browser/USB/deleted rows, the deleted
   file appears after `delete_item`, the state survives a reload, and a format
   12 save upgrades with an empty forensics view.

Checks run at HEAD: validator `CONTENT_FAILS=0 ENGAGEMENTS=9 STRINGS=25
WARNINGS=0`; golden **413 passes, `GOLDEN_FAILS=0`**; locale
**`LOCALE_FAILS=0`**; perf **`PERF_FAILS=0`** (session 23 ms, save 3 ms).
Harness **435 passes,
`FAILS=0`**, no script errors (the new cases build the Forensics tab and run an
address that becomes a search). **Unverified:** the Forensics tab, the
search-results page and the new remote-shell output have not been viewed (no
display in the Cloud VM); the screenshot-diff check was not run.


**2026-12-13 — Phase 5: recovery, cloud and three new worlds**
Built the fifth phase of `plans/Next-Improvements-Plan.md`. A ransomware pack
can now only be closed by a restore, and a cloud account is a place to read and
fix rather than a paragraph in a report.

1. **Backup state.** `backup_jobs` with versions, RPO/RTO, integrity and
   off-site flag; `run_backup()` (Full replaces the chain), `verify_backup()`,
   `send_backup_offsite()`, `restore_backup()` and `backup_summary()`. A pack's
   `backups` block seeds the jobs, and every pack without one gets a working
   client-folder job.
2. **Ransomware.** A pack's `ransomware` block names files and the note they
   show. `_apply_ransomware()` replaces their content at session start and
   stores the clean copy in the oldest version, so a restore has something to
   write back. `incident_contained()` now also requires
   `encrypted_paths.is_empty()`, and a restore records the `restore` incident
   step.
3. **Northgate.** The patient share is a real share (`/Shares/PatientAdmin`)
   with two seeded files, a backup job with a 02:00 full version, a t6 restore
   objective and the `restore` step in `incident.steps`. Containment alone no
   longer closes the pack.
4. **Cloud state and app.** A pack's `cloud` block (buckets, users, keys,
   roles, VMs, audit). `cloud_findings()` derives the open items and
   `cloud_fix()` closes one, logs it and appends an audit entry. New `cloud`
   app with Overview, Storage, Identity, Compute and Audit Log, registered in
   `window_layer.gd`, `_build_apps()`, `content/apps.json` and both test lists.
5. **Three packs, data only.** `VANTA-2026-0446` Kestrel Logistics BEC,
   `VANTA-2026-0471` Ashford Water vulnerability management and
   `VANTA-2026-0489` Meridian cloud assessment. Each has its own range, estate,
   findings, probes, tasks, mail, chat, case, campaign and client folder; only
   0489 carries a `cloud` block.
6. **Save.** `SAVE_VERSION` 11 → 12 with `backup` (jobs, encrypted files,
   applied flag) and `cloud` (assets, fixes). A reload keeps a restored share
   and a closed bucket.
7. **Load fix.** `load_game()` now reads the save's engagement id before
   `_build_session_defaults()`. Before this, a clinic save loaded the default
   pack's host list and 24-alert queue and kept them. The golden path caught it
   through the new reload check.
8. **Checks.** Validator: backup job shape, unique ids, RPO/RTO, version ids,
   ransomware paths that the pack seeds, and the cloud account's provider,
   buckets, keys, users and VMs. Golden: the encrypted share is unreadable,
   containment stays open, verify and off-site return their messages, a restore
   makes the file readable and earns t6, no reload re-encrypts it; the cloud
   findings are derived, four fixes close them, the audit entry is written and
   survives a reload; the format 11 → 12 upgrade keeps the pack's jobs and
   findings; all three new packs open with their own estate, tasks and mail.
   Harness: the Backup & Recovery page and the Cloud Console build from state.

Checks run at HEAD: validator `CONTENT_FAILS=0 ENGAGEMENTS=9 STRINGS=25
WARNINGS=0`; golden **374 passes, `GOLDEN_FAILS=0`**; harness **431 passes,
`FAILS=0`**, no script errors; locale **`LOCALE_FAILS=0`**; perf
**`PERF_FAILS=0`** (session 18 ms, save 2 ms). **Unverified:** the Backup &
Recovery page and the Cloud Console have not been viewed (no capture round),
the screenshot-diff check was not run, and the three new packs have only been
exercised by the golden path.

**2026-12-13 — Phase 4: detection rules and conditional events**
Built the fourth phase of `plans/Next-Improvements-Plan.md`. The SOC stopped
being a fixed queue: a rule tests the log, and a pack can react to the player.

1. **Detection rules.** `detection_rules` with four seeded rows (source, event
   id, text match, threshold, window, severity, enabled, suppressed, fired).
   `log_event()` calls `_evaluate_detection()` on the new entry; matching
   minute stamps inside the window are counted, and reaching the threshold
   raises one alert with the rule's severity. Only session events count, so a
   seeded log cannot fire a rule on its own. `set_detection_rule()`,
   `test_detection_rule()`, `rearm_detection_rule()`, `detection_rule_rows()`
   and `detection_fired_count()` are the public API.
2. **SOC Rules view.** A new `Detection Rules` page lists each rule with its
   condition, threshold, window, log matches and state, plus Enable/Disable,
   Suppress, threshold up/down, Test and Re-arm. A detection alert offers no
   Block button, because its source is an event source, not an address.
3. **Conditional events.** Pack key `events` with `when` / `effect`.
   `_check_incident_events()` runs from `log_event`, `triage_alert`, `contain`
   (host and address), `set_service`, `set_account_enabled`, `_record` and
   `tick_shift`; `evaluate_incident_events()` is the public entry the golden
   path calls. Effects are mail, alert, packet and log; a busy guard stops an
   effect's own log line from re-entering the evaluator. An event runs once.
4. **Content.** Northgate carries `northgate-followup` (minute 240 while an
   alert is still open); Halden carries `halden-beacon-stopped` (isolating
   ws-042), each with one mail effect.
5. **Save.** `SAVE_VERSION` 10 → 11 with a `detection` array and the pack's
   `incident_events`. A save keeps the tuned fields and the fired flags; on
   load the pack supplies the event list again and the save re-applies which
   events already ran, so a pack that gained an event keeps it. Reset clears
   both, and `_migrate_step(from < 11)` seeds empty arrays.
6. **Checks.** Validator: rule shape, unique rule ids, and for every pack event
   a known condition and effect, a host or task that exists, and the effect's
   required fields. Golden path: threshold silence then fire, the alert
   severity, a rule test count, a disabled rule staying silent, the Northgate
   clock event, the Halden isolation event, a fired event not repeating, the
   tuned threshold and fired flag surviving a reload, and the 10 → 11 upgrade
   with seeded rules and an unfired pack event. Harness: the Rules view builds
   from state and its toggle changes the rule.

Checks run at HEAD: validator `CONTENT_FAILS=0 ENGAGEMENTS=6 STRINGS=25
WARNINGS=0`; golden **306 passes, `GOLDEN_FAILS=0`**; harness **429 passes,
`FAILS=0`**, no script errors; locale **`LOCALE_FAILS=0`**; perf
**`PERF_FAILS=0`** (session 28 ms, save 5 ms). **Unverified:** the Detection
Rules view has not been viewed (no capture round), the screenshot-diff check
was not run, and a process or task effect is not built.

**2026-12-13 — Phase 3: identity and shares**
Built the third phase of `plans/Next-Improvements-Plan.md`. The domain now
decides what a share lets a player read, and a policy changes every server in
its OU at once.

1. **Domain state.** Domain groups with transitive parents, directory users,
   OUs, joined computers derived from the asset list, password and lockout
   policy. Domain groups join `account_principals()`, so a folder ACL and a
   share rule read the same membership. A pack may replace `shares`,
   `domain_groups` and `group_policies`; the seeded rows are the fallback.
2. **Shares.** `/Shares/Finance` and `/Shares/Public` are real folders with the
   owning group's ACL on the folder. `share_effective()` returns share level,
   filesystem level, path and a reason; `share_files()`, `read_share_file()`,
   `map_drive()`, `unmap_drive()`, `create_share()` and `delete_share()` use it.
3. **Policy.** `policy_hosts()` links by OU, `set_group_policy_enabled()`
   changes the effect, and `share_policy_for()` makes an enabled "Share access"
   policy refuse a share to an account outside its group.
4. **Explorer.** A Network section and view: all shares with their access, then
   a share's files with both permission levels in the status bar and the reason
   when access is refused.
5. **Terminal.** `net use`, `net share` and `net view`, with help and a
   `content/commands.json` entry.
6. **Computer Management.** Domain Users & Groups (OUs, groups with Join/Leave,
   joined computers, password policy) and Group Policy (policy list, affected
   computer count, enable toggle).
7. **Save.** `SAVE_VERSION` 9 → 10 with a `domain` block; reset clears it and
   `_migrate_step(from < 10)` adds an empty block. Golden path proves the 9 → 10
   path, a drive round trip and the seeded domain after the upgrade.
8. **Validation.** The validator checks share hosts, unique share names,
   `/Shares/` paths, permission levels, group references, domain group parents
   and the policy fields; a pack file may now sit under `/Shares/`.

Checks run at HEAD: validator `CONTENT_FAILS=0 ENGAGEMENTS=6 STRINGS=25
WARNINGS=0`; golden **275 passes, `GOLDEN_FAILS=0`**; harness **425 passes,
`FAILS=0`**, no script errors; locale **`LOCALE_FAILS=0`**; perf
**`PERF_FAILS=0`** (session 41 ms, save 6 ms). **Unverified:** the domain pages,
Group Policy, the Explorer Network view and the `net` output have not been
viewed (no capture round), and the screenshot-diff check was not run.

**2026-12-13 — Phase 2: the network is the map**
Built the second phase of `plans/Next-Improvements-Plan.md`. The fake attack
map became the machine's own topology, and the answer to a DNS query stopped
being whatever the asset list said.

1. **Topology state.** `topology()` (segments with their router, host rows with
   discovery, isolation and blocked flags, in-range links, router links with
   their refusal reason, jump links), `segment_router()`, `internal_range()`.
2. **Discovery.** `is_discovered()` and `discover_subnet()`; the workstation's
   range is known from the previous pass, a client range is not. The Network
   Scanner now records what it finds. Saved in the `topology` block.
3. **Routing.** `route_table()` (on-link, per-range, default, plus a pack's
   `routes` key) and `route_choice()` with longest-prefix match. A jump route
   works only on the jump host, and a described range is never reached through
   the default route. `route_problem()` asks the table.
4. **DNS.** `dns_zones()` derives an internal zone from the hosts and merges a
   pack's `dns` zones; `dns_lookup()` answers A, CNAME, MX and TXT and follows
   a CNAME chain. `nslookup` reads the record table, and `-type=` is accepted.
   Halden carries a stale `files` A record on purpose; Meridian adds a correct
   external zone.
5. **Map and card.** `attack_map.gd` draws segment columns, router and host
   nodes, unknown hosts as hollow dots, containment and refusals in their own
   colour, and a travelling packet only on a link the capture recorded. A
   click emits `host_picked`; SOC Sentinel shows the host card with Open
   desktop, SSH (a terminal window holding the command) and Scan range.
6. **Save.** `SAVE_VERSION` 8 → 9; `_reset_session()` clears discovery,
   `_migrate_step(from < 9)` adds an empty block. Golden path proves the
   8 → 9 path and a discovery round trip.
7. **Content and validation.** The validator checks network CIDRs, gateway
   membership, unique ranges, host-in-network, jump hosts outside the range
   they open, DNS row shape and pack routes.

Checks run at HEAD: validator `CONTENT_FAILS=0 ENGAGEMENTS=6 STRINGS=25
WARNINGS=0`; golden **245 passes, `GOLDEN_FAILS=0`**; harness **416 passes,
`FAILS=0`**, no script errors; locale **`LOCALE_FAILS=0`**; perf
**`PERF_FAILS=0`** (session 34 ms, save 2 ms). **Unverified:** the map, the
host card and the new `nslookup` output have not been viewed (no capture
round), and the screenshot-diff check was not run.

**2026-12-13 — Phase 1: the Case File**
Built the first phase of `plans/Next-Improvements-Plan.md`. The new app joins
what the tools already record instead of adding a second machine.

1. **State.** `case_overview()` (id, client, analyst, severity from the worst
   alert, status, scope, brief, hosts, accounts, indicators),
   `case_timeline(source, limit)` merging event log, alerts, evidence, packets
   and mail newest first, `case_evidence_register()` with a per-row `Hashed` /
   `Unhashed` integrity state, and hypotheses: add, set status (Open /
   Confirmed / Rejected), link evidence. `case_latest_evidence_id()` supports
   the link button.
2. **App.** `src/apps/casefile.gd` with four views, registered in
   `window_layer.gd`, `_build_apps()` and `content/apps.json`. There is no
   relationship graph yet, as the plan says.
3. **Save.** `SAVE_VERSION` 7 → 8; the `casefile` block rides with the payload,
   `_reset_session()` clears it, and `_migrate_step(from < 8)` gives an older
   save an empty block. Golden path proves the format 7 → 8 path.
4. **Checks.** Golden path: 23 new assertions (timeline order and filter,
   register fields, overview, hypothesis refusal and status rules, evidence
   link, reload, format bump). Harness: the app opens, the Timeline tab shows
   its row count, Add records a hypothesis, Confirm changes the saved status.
   The locale stress list now includes the app.

Checks run at HEAD: validator `CONTENT_FAILS=0 ENGAGEMENTS=6 STRINGS=25
WARNINGS=0`; golden **216 passes, `GOLDEN_FAILS=0`**; harness **412 passes,
`FAILS=0`**, no script errors; locale **`LOCALE_FAILS=0`**; perf
**`PERF_FAILS=0`** (session 61 ms, save 6 ms). **Unverified:** the app has not
been viewed on screen (no capture round), the graph is not built, and the
screenshot-diff check was not run.

**2026-12-13 — A plan for the fourth improvement list**
Wrote `plans/Next-Improvements-Plan.md`: a decision table for all 19 sections
and seven phases, each one batch with its own checks. Phase 1 is the Case File
workspace; the map, domain, shares, detection, recovery, cloud and internet
follow in that order. Sections 15 (scripting), 16 (change management) and 17
(colleagues) are deliberately not planned, with the reason recorded; the
forensics view is folded into Case File and the pack editor is cut to its
validation rules.

No code or content changed. **No Godot check was run for this batch** — it is
docs only, as `AGENTS.md` allows. Unverified: everything the plan describes;
none of it is built yet.

**2026-12-13 — Three new worlds, a proxy and a fix that sticks**
Worked the third improvement file: content expansion, technical depth, and
launcher quality of life.

1. **Packs own their files and pages.** `files`, `web_sites` and `web_pages`
   are scenario keys. The ACME working papers moved out of `_build_filesystem()`
   into the three ACME scenario files, so a clinic client folder no longer
   contains ACME's scope document. `_merge_pack_web()` adds a pack's sites and
   blocks to the simulated internet.
2. **Three new worlds.** `VANTA-2026-0462` (Northgate Clinic ransomware triage,
   172.16.10.0/24, incident), `VANTA-2026-0478` (Meridian Pay API key leak,
   10.50.4.0/24 with a 10.50.99.0/24 staging range, report) and
   `VANTA-2026-0485` (Halden & Co insider exfiltration, 192.168.50.0/24,
   incident). Each has its own hosts, findings, probes, mail, chat, alerts,
   files, client folder and, for Meridian, web pages and a segmentation rule.
3. **Network segmentation.** `route_problem()` and `ip_in_cidr()` read a pack's
   `segments`; the terminal refuses an unroutable SSH target with the jump host
   named, and `ssh` from a remote shell pivots from that host.
4. **Live remediation.** `check_remote_remediation()` runs on every remote
   write. Removing the default Tomcat account or enabling Jenkins security
   marks the finding `Remediated`, logs it and reviews it; the scanner counts
   open findings instead of all rows.
5. **Browser inspector.** An Inspect button shows request/response headers,
   cookies and body and replays a request with a changed header.
6. **Launcher.** The New Session screen shows a pack preview (track, client,
   difficulty, shift length) and imports a JSON pack from `user://engagements`
   with field checks and a readable refusal. `seed_evidence` lets a report pack
   open with its own prior work instead of ACME's.
7. **Content proof.** The validator checks pack file paths, page shape and
   segment jump hosts. The golden path opens Meridian and Northgate, proves the
   staging route, validates and confirms a staged finding, remediates VANTA-001
   over SSH and refuses an empty custom pack.

Checks run at HEAD: validator `CONTENT_FAILS=0 ENGAGEMENTS=6 STRINGS=25
WARNINGS=0`; golden **193 passes, `GOLDEN_FAILS=0`**; harness **403 passes,
`FAILS=0`** with no script errors; perf **`PERF_FAILS=0`** (save 2 ms).
**Unverified:** none of the three new worlds, the inspector, the preview card
or the import dialog was viewed or played by hand; the locale and
screenshot-diff checks were not re-run.

**2026-12-13 — Career-track packs and an incident victory**
Finished the last section of the second improvement file.

1. **Packs carry a track and a victory rule.** `content/engagements.json` gained
   `tracks` and `victory`. `EngagementCatalog` gained `tracks()`,
   `packs_for_track()`, `pack_for_track()` and `victory()`. The career track
   now picks the pack when a session starts, and a delivered engagement hands
   over to the next pack of the track.
2. **A third pack plays the incident, not the report.** `VANTA-2026-0451`
   (SOC Incident Response — Luminous Mantle, lead Dana Okafor, tracks blue and
   threat, `victory: "incident"`) carries a five-task queue, five alerts, its
   own mail and chat, and a complete scenario file for the validator.
3. **Containment is the win condition.** `OSState` gained `pack_victory()`,
   `is_incident()`, `incident_plan()`, `incident_contained()`, `open_alert_count()`,
   `scheduled_task_enabled()` and `_incident_step()`. A pack's `incident.steps`
   map ties each containment action (read the queue, triage, block, isolate,
   disable persistence, correlate the case, hand over) to one objective. The
   handover is written only when the queue is clear, the beacon host is
   isolated and the persistence task is disabled; it then records the delivery
   and mails the lead. `report_submit()` refuses an incident pack, and the
   career requirement reads `engagement_won()`.
4. **Checks.** Validator also enforces `tracks`, `victory`, the beacon host,
   the real persistence task and every step's task and objective. The golden
   path now starts a SOC Analyst session, clears the incident end to end and
   asserts the report path is refused.

Checks run at HEAD: validator `CONTENT_FAILS=0 ENGAGEMENTS=3 STRINGS=25
WARNINGS=0`; golden 156 passes `GOLDEN_FAILS=0`; harness 403 passes `FAILS=0`
with no script errors; perf `PERF_FAILS=0` (save 4 ms). **Unverified:** the new
pack was never displayed or played by hand; the locale and screenshot-diff
checks were not re-run.

**2026-12-12 — The rest of the second improvement list (partly)**
Worked the new improvement file in order. Two of its three sections are in;
the career-track mission packs are not (recorded in §12).

1. **ACME is out of `os_state.gd`'s behaviour.** `client_folder`, `case`
   (title and indicators), `vuln_probes`, `vuln_evidence` and `campaign` are
   read from the pack; `client_folder()` and `case_indicators()` replace the
   literals in the report path, the ACL check, the notes, the portal text and
   the containment rule. Both packs now carry those keys. The seeded build is
   still the fallback.
2. **SSH write parity.** The remote shell gained `mkdir`, `touch`, `rm`, `mv`
   and `cp`, backed by `remote_make_folder`, `remote_delete`, `remote_move`
   and `remote_copy` in the state layer. A moved subtree is re-pathed, so `ls`
   never prints the old location.
3. **Scan profiles.** The sidebar rows are buttons. Full TCP finishes faster,
   reveals the pack's hidden high ports and raises a SOC alert on dmz-fw-01;
   stealth takes longer and stays below the threshold; a ping sweep records no
   services. `scan_extras` in the pack supplies the hidden ports.
4. **Decoder and password audit.** `base64`, `hex` and `crack` in the terminal
   turn the encoded strings into readable text and the new
   `password_dump.txt` into a solved puzzle; a recovered account logs a warning
   and records `t5:0` evidence.
5. **Remote desktops by OS.** `remote_system_summary()` gives a Windows host a
   Server Manager view and a Linux host a unit/syslog view, shown in the
   right-hand column of the desktop.
6. **Team chat answers the message.** `chat_reply()` looks for an IP, a host
   name, a CVE, a scope question, an alert count or a password question and
   answers from the colleague who would know, using live machine state.

Checks: golden **126 passes, `GOLDEN_FAILS=0`**; harness **403 passes,
`FAILS=0`**; validator **`CONTENT_FAILS=0`, `WARNINGS=0`**; perf
**`PERF_FAILS=0`**. Unverified: every new pixel (no capture round), the audio,
and a real playthrough of the new scan profiles and chat replies.

**2026-12-12 — Engagement packs become real scenarios**
Moved the last item on the improvement list: the machine now comes from
`content/engagements/<id>.json`, not from GDScript.

1. **Loader.** `EngagementCatalog.scenario(id)` reads the pack file, fills in
   the player tokens and hands out a deep copy, so sending mail or moving a task
   cannot edit the cached pack. `has_scenario()` and `unknown_tokens()` back the
   validator. Every section is optional and falls back to the seeded build.
2. **Wiring.** `_build_network()` takes `networks`, `hosts` and `alerts`;
   `_build_cyber()` takes `vulnerabilities` and `packets`;
   `_build_company()` takes `employees`, `announcements`, `tasks`, `mail`,
   `chat` and `performance`. Due-date spreading by seed now runs after the
   override, so a replayed pack still varies its schedule.
   `_rebuild_engagement()` clears the old topology, so the day-2 hand-over
   actually changes the estate.
3. **Content.** Both packs ship a full scenario. `VANTA-2026-0417` is the
   original assessment; `VANTA-2026-0433` is the internal review, with its own
   kickoff mail, announcement and chat opener but the same estate under test.
4. **Tooling.** `tools/export_engagement.tscn` dumps the seeded build for every
   pack; it is how the JSON was first produced and how a scenario can be
   regenerated. It replaces the analyst's workstation name, address, user and
   domain with tokens on the way out.
5. **Checks.** The validator now fails on a pack with no scenario file, an
   unknown token, a duplicate host address, a finding on a host the pack does
   not carry, a finding with no probe or remediation, a task without objectives,
   mail without a body, or a pack that drops the engagement chat channel. The
   golden path checks the loader, the token fill, the two different briefs, the
   unknown-pack fallback, and that a session opened on `VANTA-2026-0433` really
   plays that pack's framing, mail, hosts and findings.

Checks: harness **403 passes, `FAILS=0`** (no `SCRIPT ERROR` / `Parse Error`);
golden **105 passes, `GOLDEN_FAILS=0`**; validator **`CONTENT_FAILS=0`,
`ENGAGEMENTS=2`, `STRINGS=25`, `WARNINGS=0`**; perf **`PERF_FAILS=0`**. Also ran
the validator with `content/engagements/` moved away: `CONTENT_FAILS=2` (the
missing files) and no script errors, so the seeded fallback still builds.
Unverified: no capture round and no play of the second pack, so the new mail,
announcement and chat text have not been read on screen; the two scenario files
repeat the same 15-host estate, which is deliberate but doubles the content.

**2026-12-12 — Live tools, deeper shell, a timed campaign and a capture**
Worked the 14-item `VANTA-Improvements.md` list. Thirteen items are built; the
data-driven engagement packs are not (§10, §12).

1. **SOC Sentinel is live.** Six views (overview, monitor, SIEM search, alerts,
   incidents, playbooks) read `event_log`, `correlation_incidents()` and the
   alert queue. An alert can be assigned, moved, blocked, isolated or pivoted
   into Log or Packet Analyzer with the indicator pre-filled.
2. **Findings need a probe.** `validate_vuln()` checks the host, port and
   containment state; `confirm_vuln()` refuses an unvalidated row and only then
   reviews it and logs evidence.
3. **Commands make traffic.** ping, nslookup, ssh, both scanners, the Tomcat
   login and the scheduled beacon append real packets and events.
4. **Admin consoles are pages.** `acme/manager/html` takes a login
   (admin/changeme succeeds), `acme/script` runs a Groovy console, and the lure
   accepts a form and records the POST.
5. **Shell tabs.** Four tabs, each with its own directory, remote session and
   history; the `+` opens one.
6. **Explorer and editor.** Ctrl+C/X/V, Copy/Cut/Paste in the context menu, a
   new-text-file button, and a Text Viewer that saves back to the virtual disk.
7. **Scheduled tasks.** A Task Scheduler page runs, enables and deletes three
   tasks; the malicious one is recreated from the Run key when deleted.
8. **Firewall.** Six rules with live enable/disable, writing 5157/5158 events;
   the C2 block rule also maintains `blocked_ips`.
9. **Campaign.** A lure arrives at 11:00; at 12:30 a process and a beacon appear
   on acme-app-01 unless the indicator was blocked or the team was warned.
10. **Pushback.** Priya asks for the SHA-256 in team chat the first time a
    finding is logged without a hash.
11. **Capture.** The report's evidence card saves a PNG to `user://captures`
    and adds a `capture` evidence row.
12. **Audio.** A critical chime for `Critical` toasts, a bell on terminal
    errors, and a key click while typing; all follow the volume setting.

Checks: harness **403 passes, `FAILS=0`**; golden **`GOLDEN_FAILS=0`**;
validator **`CONTENT_FAILS=0`, `WARNINGS=0`**; perf **`PERF_FAILS=0`**. The
locale stress and screenshot-diff checks were not re-run. Save format is 7 and
the golden path covers the v7 keys, the campaign clock and the digest nudge.
Unverified: every new screen, the three tones, the PNG contents, and the whole
engagement-pack item.

**2026-12-09 — Ten improvements: scoring, day two, and eyes for the cloud**
Worked the ranked follow-up list from the previous turn, in order.

1. **Report review.** `report_review()` scores the delivered work out of 100
   over seven checks and returns a grade and gaps. Saved at submission, shown
   in the report app and the shift summary. The report used to prove only that
   the boxes were ticked.
2. **Day two.** Loading a finished save no longer rolls the day forward. The
   shift summary offers `Start day N`; `begin_next_day()` resets the clock and,
   after a delivery, opens the other engagement pack with open work.
3. **Screenshot baseline diff.** `tools/compare_shots.tscn` plus
   `tools/screenshot_diff.sh` compare 39 captures against a committed baseline
   (mean byte difference, tolerance 3/255). CI runs it after the capture job.
4. **Visual pass.** Viewed in the software-rendered sheet: desktop captions,
   Network Scanner, Task Board, the report and its review card, the shift
   summary, Settings System, the lesson page and the after-action report. This
   found and fixed the caption wrap and the unanchored summary card.
5. **Save fixtures.** `tests/fixtures/save_v3.txt` and `save_v4.txt` are
   checked in and loaded by the golden path.
6. **Pseudo-locale.** `content/strings.xx.json` plus
   `tests/locale_stress_check.tscn`, which builds the shell and 12 apps with
   padded strings and fails on a label that cannot wrap or trim. It found no
   clipping.
7. **Case chain.** The Luminous Mantle case closes only when the alert queue, a
   log filter, a packet filter and an artefact hash agree; the fourth step
   writes objective `t5:3`. The report shows the progress.
8. **Terminal depth.** History is saved in the session and survives the window;
   `help <command>` explains one command. Tab completion already existed.
9. **Keyboard order.** The harness now proves a window exposes a focusable
   control, that the focus order has a next control, and that focus stays
   inside the window.
10. **Performance budget.** `tools/perf_check.tscn` prints and bounds session
    build, mission build, content load and save time; CI runs it.

Checks: harness **384 passes, `FAILS=0`**; golden **79 passes,
`GOLDEN_FAILS=0`**; validator **`CONTENT_FAILS=0`, `WARNINGS=0`**; locale
**`LOCALE_FAILS=0`**; perf **`PERF_FAILS=0`** (session 3 ms, mission 0 ms,
content 1 ms, save 3 ms); shot diff **`SHOT_DIFF_FAILS=0`**.
Unverified: the CI run, a real GPU, audio, and the day-2 handover by hand.

**2026-12-08 — Seven fixes from the local playthrough**
Worked through the ranked list the local agent left, in order.

1. **Task Board clicks.** Selection repaints rows in place instead of freeing
   the button whose `pressed` signal is still being delivered, and the priority
   pill no longer swallows clicks on the right-hand side of a row.
2. **First-day card.** The induction card and the first-day card both sat in the
   top-right corner, so the first-day card covered the induction's "✕". The
   first-day card is now hidden while the induction is open and re-evaluated
   when it closes; "Continue working" dismisses instead of being disabled.
3. **Coverage.** The harness opens every registered app id (26 windows; the
   learning guide opens in Learning Mode), so an app that fails to build fails
   the run.
4. **Layout.** Network Scanner column widths and the detail card were reduced
   so the content fits its 1020 px window and `Scan` is no longer clipped;
   desktop captions now end in an ellipsis instead of breaking a file name
   mid-word, with the full name on the tooltip.
5. **Shift end.** A new `src/shell/shift_summary.gd` card shows objectives,
   evidence, tasks left open and the career line after the 17:00 sign-in, then
   returns to the launcher.
6. **Learning save note.** `save_info()` read the mode from the top level while
   the payload stores it under `profile`, so every Learning save looked
   unmatched. `save_problem()` now compares modes and explains a real mismatch
   instead of always reporting one.
7. **Idle lock.** 180 s to 900 s: the workstation no longer locks during a
   report or mailbox read. Quick settings and Ctrl+L still lock on purpose.

Checks: harness **374 passes, `FAILS=0`** (no `SCRIPT ERROR` / `Parse Error`),
golden **`GOLDEN_FAILS=0`**, validator **`CONTENT_FAILS=0`, `WARNINGS=0`**.
Unverified: every changed pixel (no display here), the audio, and the shift
summary as a player meets it.

**2026-12-08 — Local playthrough (shell + apps reviewed by hand)**
Local agent, Windows host, 1920×1080, driven with computer use: launcher →
Continue → a full shift (09:00–17:00, ~25 real minutes) through Start and its
search, the all-apps grid, Network Scanner, Task Board, Terminal and the lock
screen. **Docs only — no code changed, no Godot check run.**

Confirmed working by playing: Start search across apps, files and the wiki;
Network Scanner produced 10 hosts / 26 services, logged evidence and completed
the "Perform network discovery" task on its own (42% objectives, 3 of 5 tasks);
first-day card steps tick themselves from state (terminal use ticked "Touch the
file system"); interactive logons reach the event log; the lock screen refuses
an empty or wrong password and never hints at the real one; `help`, `ipconfig`
and the unknown-command message read correctly; Task View and a second desktop
work.

Defects found and reproduced:
1. **Task Board ignores clicks.** No task row responds (pending, in progress or
   completed) and the `Reopen` button does nothing; the detail pane stays on the
   in-progress task. Four attempts, after refocusing the window and after
   re-login. No harness case opens this app.
2. **The first-day card never dismisses.** Neither the ✕ nor `Continue working`
   closed it; it sat over the desktop until the shift ended.
3. **Network Scanner clips its `Scan` button** against the window's right edge
   (reads "Sca").
4. **Desktop captions break mid-word**, e.g. `assessment_checkli` / `st.txt`.
5. **Shift end has no summary.** At 17:00 the screen only says "Day 1 · end of
   shift"; signing in returns to the launcher with no account of the shift.
6. **The launcher always shows "The Learning save could not be matched to this
   mode."**, with no explanation or action.
7. **Idle auto-lock is aggressive for a reading game** — two locks in ~25
   minutes, and each one needs the domain account password, not the analyst
   name the player chose.

Unverified here: audio (cannot be heard through computer use), the other 17
apps, Learning Mode's lesson and assessment, and exported builds.

**2026-12-08 — Agent rules file renamed to AGENTS.md**
`AGENT.md` was the wrong filename for tools that auto-load `AGENTS.md`, so its
full contents now live in `AGENTS.md` and `AGENT.md` is deleted. The earlier
pointer file was replaced by this move and every cross-reference was updated.
No code changed; checks were not re-run.

**2026-12-08 — Agent handoff framing**
`CONTEXT.md` now opens with §0: the cloud/local split, who can verify what, and
the pull-read-update-push protocol both agents follow. §10 separates cloud-only
limits (visuals, audio, exports, CI) from work still open to either agent, so
the local side knows exactly what it is expected to close. Added a thin pointer
file for agents that auto-load `AGENTS.md`; it was later replaced when the
rules file itself took that name (see the entry above). No code changed;
checks were not re-run.

**2026-12-08 — Project memory files**
Added `CONTEXT.md` (this file) and the agent-rules file (now `AGENTS.md`),
including the mandatory after-every-batch update of this document. No code, content or save
format changed; Godot checks were not re-run for a docs-only change. Previous
baselines stand: harness 355/0, golden `GOLDEN_FAILS=0`, validator clean.
Still unverified: audio output, the look of the newest UI, exports, CI execution.

**2026-12-08 — Ten follow-ups (`c9e9239`)**
Save migration (v5, min v3), competency profile and role fit, assessment mode,
procedural audio, first-ten-minutes card, golden-path test, second engagement
pack, accessibility page, welcome-back card, localization readiness. Found and
fixed a provenance bug (`_reset_session` clearing `save_upgraded_from`) and a
stale-baseline harness regression. Checks: harness 355/0, golden 0 fails,
validator 0 warnings. Unverified: audio device, visual look, exports, CI.

**2026-12-07 — Tooling and training depth (`84095e7`)**
Screenshot harness on Xvfb/lavapipe, CI workflow, lesson baselines and restart,
JSON content pipeline + validator, stuck-learner nudge, taskbar rebuild cost,
export presets and `build.sh`, icon snapping at small sizes, keyboard window
management, sandbox snapshot export/import. The capture round found and fixed
three real layout defects. Checks: 355/0, validator clean, 37 captures.
Unverified: binaries, GitHub workflow.
