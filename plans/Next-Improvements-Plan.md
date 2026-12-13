# Next improvements — build plan

This is the build plan for the list in `VANTA_Improvements.md` (19 sections).
It answers one question: **which improvements to make, and in what order.**

The list is too large for one batch. It is split into seven phases. Each phase
is one batch: one coherent change, one set of checks, one commit, one
`CONTEXT.md` update. A phase can grow or shrink, but it must not be half done
when it is committed.

---

## 0. Rules for every phase

1. One simulation. New screens read `OSState`; they do not keep a second copy
   of the machine.
2. No new binary assets. Icons are drawn in code, content is JSON.
3. Each phase adds its own check: a state rule in `golden_path_check.gd`, a
   UI case in `ui_overhaul_check.gd`, or a content rule in
   `tools/validate_content.gd`.
4. A new save key bumps `SAVE_VERSION` and extends `_migrate_save()`.
5. The Cloud agent can prove state, not looks. Every phase that adds a screen
   is reported as **not viewed** until a capture round or the local agent
   looks at it.
6. Commit per phase, no AI footer, push through `cloud_git`.

---

## 1. Decision table

| # | Improvement | Decision | Phase |
| --- | --- | --- | --- |
| 1 | Case File workspace | Do, scoped first | 1 |
| 2 | Live network topology map | Do | 2 |
| 6 | DNS, DHCP, routing | Do the DNS and routing part | 2 |
| 3 | Domain / Active Directory | Do, joined to the permission engine | 3 |
| 4 | Network file shares | Do | 3 |
| 8 | Detection engineering | Do | 4 |
| 9 | Conditional events | Do, small rule set | 4 |
| 10 | Backup and recovery | Do, tied to Northgate | 5 |
| 11 | Cloud simulation | Do, one console | 5 |
| 13 | More engagement types | Do three of six | 5 |
| 12 | Shared internet / OSINT | Do | 6 |
| 5 | Windows and Linux depth | Do the Linux part fully, Windows in part | 6 |
| 7 | Forensics workstation | Fold into Case File, no second app | 6 |
| 19 | UI and accessibility polish | Do in slices | 7 |
| 18 | Split `OSState` | Do, mechanically and last | 7 |
| 14 | Scenario editor | Only the validation panel | 7 |
| 15 | Scripting engine | No | — |
| 16 | Change management | No, for now | — |
| 17 | Interactive colleagues | No, for now | — |

### Why the "no" items are out

- **15, scripting.** A script parser, a sandbox and a scheduler is a second
  interpreter. It is large, it is Sandbox-only, and nothing else on the list
  needs it. It can be added later without changing the plan.
- **16, change management.** It is a workflow over actions that do not all
  exist yet (isolate, firewall change, scan approval). Build it after phase 4,
  when those actions have an owner and a risk field.
- **17, colleagues.** The chat already answers from machine state
  (`chat_reply()`). Scripted colleague requests need a request queue and a
  reply path; that is a design of its own. Keep the existing replies.
- **14, full editor.** The launcher import and the validator already check a
  pack. A visual editor is a bigger product than the game. Only the missing
  validation rules are in scope.

---

## 2. Phases

### Phase 1 — Case File (improvement 1)

**Why first.** It is the highest-impact item. It joins evidence, alerts,
events, packets and findings that already exist, so it needs little new
content. It also gives the "Luminous Mantle" chain a home (§10: the chain has
no app).

**Scope**

- New app id `casefile`, registered in `window_layer.gd` and described in
  `content/apps.json`.
- Overview: case id, client, analyst, severity, status, scope, description,
  hosts, users, addresses and domains, all read from the pack and the state.
- Timeline: one merged list from `event_log`, SOC alerts, packets, mail and
  findings, with time and source, plus a source filter.
- Evidence register: the existing evidence rows plus a case id, source,
  collection time and integrity state. Links open the file or the report.
- Notes: hypotheses with `open` / `confirmed` / `rejected`, each able to cite
  evidence ids. Saved.
- The relationship graph is **out of phase 1**. It needs a node model that
  phase 2 will supply.

**Checks.** Harness opens the app in every pack. Golden path: a hypothesis
change survives save and load; the timeline merges two sources in order; the
case chain writes into the register.

**Save.** Version 8: `case_notes`, `case_status`.

### Phase 2 — The network is the map (improvements 2 and 6)

**Why second.** The map must read real state. That state — segments, gateways,
discovery — is the same state DNS and routing need. Do the data first, then
the view.

**Scope**

- `topology()` in `OSState`: segments, switches, gateways, jump hosts, hosts
  with role, OS, address, services and status. Discovery state per host.
- `attack_map.gd` becomes the topology view: subnets as groups, links drawn
  from the topology, undiscovered hosts drawn as unknown until a scan finds
  them. Click a host for its card, with open-in-RDP, SSH and scan actions.
- Live activity: a packet travels only between hosts that really recorded it.
- Isolated hosts and blocked routes are drawn as such, from
  `is_host_isolated()` and `route_problem()`.
- DNS: zones with A, CNAME, MX and TXT records; `nslookup` answers from them;
  one pack carries a wrong record.
- Routing: a route table per router; reachability follows it.

**Checks.** Golden: a scan removes the unknown state; a wrong record resolves
wrong; an unroutable target names the reason. Validator: topology keys and
duplicate addresses.

**Risk.** This is visual work that the Cloud agent cannot see. Split the state
work and the drawing into two commits if needed.

### Phase 3 — Identity and shares (improvements 3 and 4)

**Why third.** Both are permissions. The permission engine already decides
what the player can do; this phase gives it a domain and a file server.

**Scope**

- Domain: OUs, domain groups, group policy, domain-joined computers, service
  accounts, lockout and password policy.
- Effective access is computed once: account → groups → policy → host → share
  → folder. `can_access()` reads it, so a group change moves access on every
  joined machine.
- Shares: `\\fs-01\Finance` paths, share permission separate from filesystem
  permission, drive mapping, open sessions and locks.
- Explorer gains a Network view for shares. Terminal gains `net use` and
  `net share`.
- Two new domain pages in Computer Management: Domain Users and Groups, and
  Group Policy.

**Checks.** Golden: a user in the Finance group reads the share and a user
outside it is refused with `last_denial` set; a GPO change applies to two
hosts. Validator: group and share references resolve.

**Save.** Version 10: domain objects, shares, drives and share sessions.

### Phase 4 — Detection and events (improvements 8 and 9)

**Why fourth.** It turns the SOC from a queue into a system, and it makes
packs react to the player.

**Scope**

- Detection rules: source, condition, threshold, window, severity, enabled.
  A rule is tested against `event_log` and creates alerts. False positives and
  false negatives are possible on purpose, so tuning matters.
- SOC gains a Rules view: list, edit, test, enable, suppress.
- Pack key `events`: a condition (time, alert triaged, host isolated, address
  blocked, service stopped, account changed, objective done, a log line) and an
  effect (mail, alert, packet, log). One small evaluator, run from
  `tick_shift` and from the state change that completes a condition. (The
  phase shipped with four effects; a process or task effect needs an owner in
  `process_runtime` or the task board, so it is not built yet.)
- Northgate and Halden get one conditional event each.

**Checks.** Golden: a rule fires on a matching event and stays quiet below the
threshold; ignoring an alert produces the follow-up event; isolating the host
stops the beacon event.

### Phase 5 — Recovery, cloud and new engagement types (10, 11, 13)

**Why fifth.** These three need the state built in phases 1–4.

**Scope**

- Backup and recovery: jobs, full and incremental, versions, off-site copy,
  integrity check, restore, failed jobs. RPO and RTO are shown, not scored as
  prose. Northgate's ransomware makes files unreadable and a restore is the
  win condition.
- Cloud console: one app with virtual machines, buckets, IAM users and roles,
  API keys, policies, audit log. A public bucket and a broad key are the two
  findings. Meridian's staging environment is the first cloud pack.
- Three new packs, data only: business email compromise (mailbox rules,
  headers, forwarding), cloud assessment (Meridian cloud), vulnerability
  management (prioritise and verify a fix list). Keep the `t1`–`t7` task shape
  the hooks expect.

**Checks.** Validator for three new packs. Golden: a restore repairs a file;
a public bucket is found and fixed; the BEC forward rule is found and removed.

### Phase 6 — Internet and OS depth (12, 5, 7)

**Scope**

- Shared internet: a search page, a paste site, a code host, a company page and
  a profile page, all data-driven and cross-linked by username, domain and
  record. The Browser already renders pack pages, so this is content plus a
  small index.
- Linux: real `user:hash` shadow entries (MD5, SHA-1, SHA-256), `chmod`,
  `chown`, `sudo`, `journalctl`, `cron`, `authorized_keys`, auth log.
- Windows: one more Event Viewer channel, PowerShell history, Defender state,
  startup entries.
- Forensics: a read-only evidence view inside Case File (image metadata,
  browser history, USB history, deleted files). No second app.

**Checks.** Golden: `sudo` refusal for a standard user; `crack` solves a real
hash; `journalctl` shows a service stop; the evidence view is read-only.

### Phase 7 — Polish and split (19, 18, 14)

**Scope**

- Explorer multi-select, keyboard paths, empty and error states, app copy into
  `strings.en.json`.
- Split `OSState` into modules behind the same public API: identity,
  filesystem, network, telemetry, career. No behaviour change; the golden path
  is the proof.
- Pack import gains the missing validation rules (routes, evidence refs,
  unreachable objectives) and a preview of the seeded world.

**Checks.** All four suites, plus the locale stress check, because the copy
moves. The split must not change a single golden result.

---

## 3. Order of work and what to say next

1. Phase 1 first. It is self-contained and gives the incident packs a home.
2. Phase 2 before phase 3: discovery and segments feed the share and map
   screens.
3. Phase 3 before phase 4: a detection rule needs an identity to blame.
4. Phases 5 and 6 are content-heavy; either can move ahead of the other.
5. Phase 7 is last on purpose. Do not split `OSState` while features are still
   landing in it.

Each phase ends with: checks run and their real exit status, `CONTEXT.md`
updated (§2, affected sections, §13 entry), one commit, push to `main`, and an
honest list of what was not verified.
