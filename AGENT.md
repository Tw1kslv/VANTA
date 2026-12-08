# AGENT.md — Working on VANTA

Rules for any agent (or human) changing this repository. Read this file, then
`CONTEXT.md`, then the relevant section of `plans/UI-Overhaul-Plan.md` before
touching code. This is a Godot 4.7.2 GDScript project presented as a desktop OS.
`AGENTS.md` is a pointer to this file for tools that auto-load that name.

---

## 0. Which agent are you?

Two agents work this repository and never share a machine. Establish which you
are before you start; it decides what you must verify.

**Cloud agent** — headless Linux VM. No GPU, display, audio device or export
templates. You can run the validator, the golden path and the UI harness, and
you can read code and content. You cannot see the game, hear it, or build a
binary. Push to `main` through `cloud_git`.

**Local agent** — the user's real computer, normally with a display, audio and
possibly the Godot editor and export templates. You are the only one who can
settle layout, readability, sound and exported builds. You may run the game
directly; the Xvfb screenshot stack is unnecessary unless you are headless too.

Either way, the loop is the same:

1. `git pull` (never force; resolve divergence properly).
2. Read `CONTEXT.md` §0–§2 and §10 before trusting any earlier claim.
3. Do one batch of work.
4. Run the checks for that batch (§3), with the real exit status.
5. Update `CONTEXT.md` (§1 below) — including anything you could not verify.
6. Commit and push. One batch, one commit.

Never assume the other agent's saves, `user://` data, running processes or
installed templates exist. Only committed files cross over.

### Division of labour

| Work | Cloud | Local |
| --- | --- | --- |
| State, saves, learning, content, commands | Run and report | Re-run before relying on it |
| Shell/app layout, spacing, contrast | Code and structural checks only | Inspect on screen, report findings |
| Audio tones, volume, Sound page | Cannot hear | Confirm by ear |
| `tools/build.sh`, exported binaries | Cannot run (no templates) | Run and playtest |
| CI workflow result | Cannot observe | Can watch the run |

When the local agent closes one of the limits listed in `CONTEXT.md` §10, move
it out of that list and record the evidence in the batch log. Do not leave a
limitation in place after it has been checked.

---

## 1. Mandatory: update CONTEXT.md after every batch

`CONTEXT.md` is the living project memory. **Every batch must end with it
updated; a batch is not complete until it is.**

A batch is one coherent round of changes: a feature, a fix set, a review
response, a tooling change, or a docs change.

Before reporting back, in `CONTEXT.md`:

1. Update **Last updated** and **HEAD**.
2. Record the check results that actually ran in **§2 Current status**
   (numbers only — never claim a check you did not run).
3. Edit affected sections in place so architecture, content counts, save
   version, commands and gotchas stay accurate.
4. Add a **§13 Batch log** entry (newest first) with date, what changed, why,
   checks run and what is still unverified.
5. Add any newly discovered limitation to **§10**; never delete an old one to
   make the file look better.
6. Keep the reasoning for decisions in **§8**. If you reverse a decision, record
   the reversal and the reason.

Do this even when the user does not ask. It is the only durable memory between
sessions. If the batch changed no facts, note that in the log instead of
rewriting sections.

---

## 2. Environment

- Engine: Godot **4.7.2-stable**. Binary used by this workspace:
  `~/bin/Godot_v4.7.2-stable_linux.x86_64` (set `GODOT_BIN` if elsewhere).
- Project root is this repository; `project.godot` is the only entry point.
- Autoloads: `OSState` (`src/core/os_state.gd`) and `Audio`
  (`src/core/audio.gd`). Main scene: `src/shell/menu.tscn`.
- Headless is the Cloud norm: no display, no audio device. Run
  `"$GODOT" --headless --path . --import` after adding or moving resources.
- On a local machine the engine may live anywhere (PATH, Steam, the editor
  download). Do not hardcode this workspace's `~/bin` path in scripts or docs;
  discover it with `command -v godot` / `GODOT_BIN=...` and keep scripts
  honouring the environment variable.
- Saves and settings live in Godot's user directory, not the repo:
  `~/.local/share/godot/app_userdata/VANTA/` on Linux. They are per machine,
  so a check that passes on one proves nothing about another machine's data.
- Do not run `npx convex`, package managers or web tooling; this is a Godot
  project with no Node dependency.

---

## 3. Verification gate

Run the smallest set that covers the change, and keep the real exit status
(no piping that hides failure).

| Change | Required |
| --- | --- |
| Content JSON, lesson checks, strings, engagements | `tools/validate_content.tscn` |
| State/save/learning/career logic | `tests/golden_path_check.tscn` |
| Shell, apps, windows, layout, commands | `tests/ui_overhaul_check.tscn` |
| Docs only | No Godot run; say so |

Re-run after pulling, even if the last agent reported green: results and
`user://` state are machine-local, and a stale lesson baseline or old save can
fail a check that passed elsewhere.

Expect exactly:

```
CONTENT_FAILS=0 ... WARNINGS=0
GOLDEN_FAILS=0
FAILS=0        (and no SCRIPT ERROR / Parse Error lines)
```

**GDScript warnings are errors here.** A run with a warning line is a failure
even if the counter says zero. Fix the cause; never suppress a warning, skip a
check, or loosen an assertion to get green. If a check cannot run (no templates,
no GPU, no audio device), report it as not run — never as passed.

For a feature, add a focused check where it belongs:

- State rule → one or more `_check(...)` lines in `golden_path_check.gd`.
- UI behaviour → a case in `ui_overhaul_check.gd` (restart-safe, headless).
- Content rule → a validator rule in `tools/validate_content.gd`, plus content
  that satisfies it.

---

## 4. Code conventions

- GDScript, **tabs** for indentation (see `.editorconfig`), typed where it
  matters. Avoid Variant inference on explicitly typed variables and
  `String(int)`; both have broken the build before.
- Do not name a function or variable after an inherited `Node` method
  (`get_children`, `scale`, `name`, `owner`, …); Godot reports it as an error.
- Applications are content nodes: `src/apps/<tool>.gd` returning a `Control`
  built in `_ready()`. Register a new app id in
  `src/core/window_layer.gd::_make_content`, describe it in
  `content/apps.json`, and make sure `OSState.can_launch_app()` can allow it.
- Read state through `OSState`; do not keep a parallel copy of machine data in a
  window. React to its signals (`files_changed`, `evidence_changed`,
  `career_changed`, `settings_changed`, …) instead of polling.
- Use `Ui` tokens (`Ui.ACCENT`, `Ui.OK`, `Ui.DANGER`, `Ui.PANEL`, `Ui.box`,
  `Ui.theme`, `Ui.fade`) rather than raw colours or animations. One hue per
  role: selection, status and per-app branding must never look alike.
  Respect `OSState.reduce_motion` and `OSState.high_contrast`.
- Interface copy goes through `Loc.t(key, english)` and
  `content/strings.en.json`. Lesson prose stays in `content/lessons.json`.
- No new binary assets: audio is synthesised, icons are drawn in code, content
  is JSON. Do not add fonts, images or sound files without an explicit request.
- Keep functions small and comments explanatory ("why", not "what"). Match the
  surrounding file's style rather than reformatting it.

---

## 5. Invariants you must not break

See `CONTEXT.md` §3 for the full list. The ones most often violated:

1. **Learning Mode has no extra privileges.** Same machine, same rules, guide
   open only.
2. **Assessment withholds guidance, not difficulty.** No step detail or hints;
   same checks; score recorded.
3. **Permissions are enforced at the state layer.** UI hiding is not
   enforcement. Denials must explain themselves via `last_denial`.
4. **At most four objectives**; only the current lesson step expands its
   instructions.
5. **The lock screen never reveals the password.**
6. **Saves move forward only.** Add keys in `_migrate_save()`; refuse newer
   files with an explanation; never discard a player's career silently, and
   never reset progress to "fix" a load.
7. **One save per mode.** Do not write across `session.save`,
   `session.learning.save`, `session.sandbox.save`.
8. **Seeded sessions already contain prior work.** Tests must assert that open
   work remains, not that nothing is done.

Save work specifically: bump `SAVE_VERSION`, extend `_migrate_save()` one step
per version, add defaults in `_reset_session()`, cover the old→new path in
`golden_path_check.gd`, and check `_read_snapshot()` for baselines/snapshots.
Remember that `_reset_session()` clears provenance; assign
`save_upgraded_from` after `_apply_saved()`.

---

## 6. Git

- Target branch `main`; the Cloud workspace works on
  `freebuff/87ed54df61d79adeef9991b2`. Pull before starting a batch; never
  discard the other agent's or the user's uncommitted work, and never rewrite
  published history.
- **Commit after each phase** with a specific message about *why*. **No AI
  attribution footer, no `Co-Authored-By`, no "Generated with" line.**
- Push with the `cloud_git` tool (`operation: "push"`), not `git push`. It is
  fast-forward only; resolve divergence, never force.
- Inspect `git diff` before committing. Do not commit `.godot/`,
  `screenshots/live/`, `build/` or `user://` data.
- Never commit secrets, tokens or credentials.

---

## 7. Visual work and screenshots

There is no display in the base VM. To see the shell:

```bash
tools/setup_capture_env.sh   # once: private Xvfb + Mesa lavapipe in ~/.vanta-capture
tools/screenshots.sh         # writes screenshots/live/*.png
```

`tools/capture_shots.gd` drives the real shell (desktop, Start, quick settings,
Task View, all apps, lessons, after-action, lock screen, icon sheet). This stack
is fragile: if it fails, report that visuals were not inspected rather than
claiming they look right. New UI must be described as **not viewed** until a
capture round has actually looked at it.

---

## 8. Definition of done

- The requested behaviour exists; nothing extra was added "while here".
- The relevant check(s) pass with the real exit status and no script errors.
- New behaviour has a focused check in the harness, golden path or validator.
- `CONTEXT.md` is updated (status, sections, batch log).
- Commit made without attribution and pushed, if a phase was completed.
- `CONTEXT.md` §0/§10 reflect what this agent could and could not verify, so
  the next agent knows what to close.
- The report states what was checked, what was not, and any limitation —
  never present an unrun check as a pass.
