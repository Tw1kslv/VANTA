# VANTA UI Overhaul Plan

Status: **in progress** — screenshots received in `screenshots/`, steps 1–4 of the fix order are in.
Created: 2026-12-05

Decisions already made in conversation:

1. The theme is not readable because one blue accent is used for everything.
2. The icon set looks bad in most places.
3. The Start menu must always render above application windows.
4. A selected desktop icon must lose its highlight when the user clicks anywhere else.

Progress (2026-12-05): layering, icon selection, Task View desktop closing, the
calculator keypad, the tray hit area, the taskbar clock stack, the palette and the
icon set have been changed. Per-screen polish is what is left.

---

## 1. Screenshots to capture

### How to capture

- Full-screen captures (whole desktop, taskbar included), native window size, no scaling or cropping.
- PNG, in `plans/`, named `ui-NN-slug.png` (for example `ui-03-start-pinned.png`).
- If a screen needs a specific state, the "How to get there" column says exactly what to do.
- Tier 1 is the minimum needed to commit to a palette and an icon system. Tier 2 and Tier 3 can arrive later.

### Tier 1 — required before any redesign

| # | File | Screen | How to get there | Why it matters |
|---|------|--------|------------------|----------------|
| 1 | `ui-01-desktop.png` | Desktop, nothing open | Boot to the desktop | Wallpaper, icon grid, taskbar baseline |
| 2 | `ui-02-desktop-selected.png` | Desktop icon selected | Single-click "SOC Sentinel", then click empty desktop | Proves the sticky-selection bug |
| 3 | `ui-03-start-pinned.png` | Start menu, Pinned | Open the Start menu with one app window open behind it | Proves the layering bug + start menu visuals |
| 4 | `ui-04-start-all-apps.png` | Start menu, All apps | Start → "All apps >" | Full app tile grid, placeholder apps |
| 5 | `ui-05-start-search.png` | Start menu search | Start → type `acme` (or `scan`) | Result rows, section headers, icon sizes |
| 6 | `ui-06-quick-settings.png` | Quick settings | Tray area (wifi/volume/battery) | Toggle and slider styling |
| 7 | `ui-07-notifications.png` | Notification center with 3+ items | Bell icon after a few toasts | Notification typography and grouping |
| 8 | `ui-08-task-view.png` | Task View with 3+ windows | Task View button on the taskbar | Window thumbnails, close buttons, desktop strip |
| 9 | `ui-09-window-chrome.png` | Two windows open, one active, one inactive | Open SOC Sentinel + File Explorer, click between them | Title bar, traffic buttons, active/inactive contrast |
| 10 | `ui-10-soc-overview.png` | SOC Sentinel, Overview | Desktop → SOC Sentinel | Dense dashboard: the app that exposes the blue-on-blue problem most |

### Tier 2 — application screens

| # | File | Screen | How to get there |
|---|------|--------|------------------|
| 11 | `ui-11-explorer-root.png` | File Explorer at `/` | Desktop → This PC |
| 12 | `ui-12-explorer-folder.png` | File Explorer in a client folder | `/Documents/Clients/ACME` |
| 13 | `ui-13-explorer-context.png` | File Explorer right-click menu | Right-click a file (Rename / Delete / Properties) |
| 14 | `ui-14-explorer-newfolder.png` | New folder prompt | Explorer toolbar → New folder |
| 15 | `ui-15-properties.png` | Properties dialog | Right-click a file → Properties |
| 16 | `ui-16-terminal.png` | Terminal after a few commands | Terminal → `ls`, `pwd`, `whoami`, `cat README.txt` |
| 17 | `ui-17-mail-inbox.png` | Mail inbox | Mail |
| 18 | `ui-18-mail-message.png` | Mail with a message open | Click any inbox row |
| 19 | `ui-19-mail-compose.png` | Mail compose/reply panel | Select a message → Reply, or New message |
| 20 | `ui-20-report-findings.png` | Assessment Report with findings | Report |
| 21 | `ui-21-career.png` | Career | Desktop → Career |
| 22 | `ui-22-portal.png` | Company Portal landing | Desktop → start menu (portal is not on the desktop) |
| 23 | `ui-23-taskboard.png` | Task Board with an active job | Start menu → Task Board |
| 24 | `ui-24-chat.png` | Team Chat channel | Start menu → Team Chat |
| 25 | `ui-25-browser.png` | Browser on a site page | Desktop → Browser, open a page |
| 26 | `ui-26-settings-system.png` | Settings → System | Desktop → Settings |
| 27 | `ui-27-settings-installed.png` | Settings → Installed apps | Settings sidebar → Installed apps |
| 28 | `ui-28-notes.png` | Notes, list + open note | Desktop → Notes |
| 29 | `ui-29-netscan.png` | Network Scanner with results | Desktop → Network Scanner → Scan |
| 30 | `ui-30-vulnscan.png` | Vulnerability Scanner with results | Desktop → Vulnerability Scanner → Scan |
| 31 | `ui-31-packets.png` | Packet Analyzer with capture | Start menu → Packet Analyzer |
| 32 | `ui-32-logs.png` | Log Analyzer table | Start menu → Log Analyzer |
| 33 | `ui-33-hashes.png` | Hash Calculator after a hash | Start menu → Hash Calculator |
| 34 | `ui-34-photos.png` | Photos grid + one image open | Desktop → Photos |
| 35 | `ui-35-archive.png` | Archive Manager with a ZIP open | Desktop → Archive Manager |
| 36 | `ui-36-calc.png` | Calculator | Desktop → Calculator |
| 37 | `ui-37-taskmgr.png` | Task Manager process list | Start menu → Task Manager |
| 38 | `ui-38-viewer.png` | Text Viewer with a long file | Open any `.md`/`.log` file |

### Tier 3 — states and edge cases (only if cheap)

| # | File | Screen | How to get there |
|---|------|--------|------------------|
| 39 | `ui-39-lock.png` | Lock screen | `Ctrl+L` (from any app except Terminal) |
| 40 | `ui-40-induction.png` | First-day tour overlay | Quick settings → First-day tour |
| 41 | `ui-41-toast.png` | Toast stack | Trigger 2–3 notifications (scan, report submit) |
| 42 | `ui-42-jumplist.png` | Taskbar right-click jump list | Right-click the File Explorer taskbar entry |
| 43 | `ui-43-soc-alerts.png` | SOC Sentinel, Alerts tab | SOC Sentinel → Alerts |
| 44 | `ui-44-soc-incidents.png` | SOC Sentinel, Incidents tab | SOC Sentinel → Incidents |
| 45 | `ui-45-soc-playbooks.png` | SOC Sentinel, Playbooks tab | SOC Sentinel → Playbooks |
| 46 | `ui-46-settings-sound.png` | Settings → Sound (sliders + mute) | Settings → Sound |
| 47 | `ui-47-confirm.png` | Power menu + sign-out confirmation | Start → power button → Sign out |
| 48 | `ui-48-crowded.png` | Three windows, one snapped | Snap a window left, leave two floating |

If a screen is hard to reach, skip it — items 1–10 are the ones that block the redesign.

---

## 2. Observations recorded from the code

### 2.1 Shell popups render behind windows

`src/core/window_layer.gd` raises every window to `z_index` 20, 21, 22…, while the shell
overlays (`start_menu`, `quick_panel`, `notification_center`, `task_view`, `induction`,
`toasts` in `src/shell/main.gd`) sit at the default `z_index` 0. They are later siblings, but
a window with a higher `z_index` still draws above them.

Fix direction: one explicit "shell overlay" z band above the window band (dialogs already use
4096; lock screen 512), so Start, Quick settings, notifications, Task View and toasts are
always on top. The Start menu should close when a window is focused, but it must never be
buried while open.

### 2.2 Desktop icon selection is sticky

`src/shell/desktop_icon.gd` clears selection only from inside another icon's click handler
(`get_tree().call_group("desktop_icons", "clear_selection")`). Clicking the desktop, taskbar,
Start menu or a window leaves the icon highlighted.

Fix direction: a click anywhere outside the icon grid (desktop background, taskbar, Start
menu, any window) clears the selection, plus `Escape`.

### 2.3 One blue for everything

`src/core/ui.gd` defines a single `ACCENT` (`#5ec8ff`) and the whole surface palette is navy
(`DEEP`, `PANEL`, `PANEL_SOFT`, `STROKE`), and the wallpaper bloom is blue. `Ui.ACCENT` is
referenced 30+ times across 31 files: links, selected rows, active tabs, buttons, charts,
badges, progress, focus rings. `src/apps/cyber_ui.gd` adds severity colors on top of the same
blue, so "informational" and "selected" and "interactive" all read the same.

Fix direction: semantic roles instead of one color — a brand/selection accent, a small set of
per-app accent families (the tints already exist in `OSState.apps`), reserved status colors
(ok/warn/danger) that never double as decoration, and neutral surfaces with a clear elevation
ladder. Charts get their own palette.

### 2.4 Icons are single-tint line art

`src/core/ui_icon.gd` draws ~40 glyph kinds with one flat tint per icon. At 11–18 px
(taskbar, tabs, list rows) most of them collapse into unreadable shapes, and several
unrelated concepts share a silhouette (`notes` = `file` = `code` = one paper sheet;
`bin` used for both Recycle Bin and Archive Manager; `shield` for SOC Sentinel, Company
Portal and the tray).

Fix direction: a real icon set with fills, two-tone shading and distinct silhouettes per
concept, consistent 16/20/32 px grid, plus distinct app icons that differ from in-row action
icons. Decide between bundled SVGs and a richer code-drawn set once the screenshots show how
large they actually render.

### 2.5 To confirm from screenshots

- Contrast and font-size of secondary text (`Ui.TEXT_FAINT` on navy).
- Whether dense tables (SOC, log analyzer, packet analyzer) are scannable.
- Spacing rhythm and section headers inside app bodies.
- Window chrome proportions and title bar height.

---

## 2.6 What the first screenshot round showed (all fixed unless noted)

- Start menu, notifications, Task View and toasts all drew **under** window `z_index` 20+.
- Task View had no per-desktop close control; only windows could be closed.
- Desktop icons stayed highlighted after clicking the desktop, a window or the taskbar.
- Calculator keys collapsed into a ~16 px strip at the left of the panel (GridContainer
  columns sized to the buttons' minimum width). The keypad also had no `)` key, so
  `√` could never be closed.
- Quick settings never opened: the tray button had `custom_minimum_size.x = 0`, so the
  icon row painted outside the only clickable rect and the click fell through to the taskbar.
- The taskbar clock stacked four labels (clock, date, shift, desktop) in a 42 px row, so
  the date line was clipped by the taskbar edge.
- Shortcut labels sat at 11 px on a 90 px tile and wrapped into the row below.
- `ui-09` still shows a window opened past the right edge; opening a large app while
  another is cascaded is worth another look.

---

## 3. Fix order (after screenshots)

1. Layering fix (2.1) — **done** (`Z_OVERLAY` / `Z_TASK_VIEW` / `Z_INDUCTION` / `Z_TOASTS`
   band above the window band, with window `z_index` renumbered at 90).
2. Desktop selection fix (2.2) — **done** (any left click and `Escape` clear the group).
3. Palette/token pass (2.3) — **done**: graphite surfaces, indigo interactive accent,
   separate status and severity colours, per-app brand tints, neutral wallpaper.
4. Icon set (2.4) — **partly done**: distinct `file` / `notes` / `code` / `archive` /
   `portal` glyphs and heavier strokes; a full 16/20/32 px redraw is still open.
5. Screen-by-screen polish (2.5) — **open**: Start menu, taskbar, SOC Sentinel,
   File Explorer, Mail, Settings, window chrome.

Each step is committed and pushed separately.

---

## 4. Screenshot log

Received 2026-12-05 (files live in `screenshots/`).

| # | File | Notes from the image |
|---|------|----------------------|
| 1 | `ui-01-desktop.png` | Flat blue wallpaper bloom, single-tint icons, date line clipped by the taskbar |
| 2 | `ui-02-desktop-selected.png` | SOC Sentinel stays highlighted after a click on empty desktop — bug confirmed |
| 3 | `ui-03-start-pinned.png` | Start menu opens **behind** the SOC window — layering bug confirmed |
| 4 | `ui-04-start-all-apps.png` | Grid scrolls; last row clipped; placeholder tiles repeat the sheet glyph |
| 5 | `ui-05-start-search.png` | Result list cut mid-row at the panel edge, panel mostly empty space |
| 6 | `ui-06-quick-settings.txt` | Capture failed. Author note: "Doesn't open if you are talking about the bottom right corner stuff." — tray hit area bug |
| 7 | `ui-07-notifications.png` | Readable layout, but flat navy with the same accent for everything |
| 8 | `ui-08-task-view.png`, `ui-08-task-view-overlayed.png` | Desktop icons and windows draw **over** Task View; no way to close a desktop |
| 9 | `ui-09-window-chrome.png` | Two windows; the SOC window overflows the right screen edge |
| 10 | `ui-10-soc-overview.png` | Dense dashboard where only the charts carry any colour |
| 11 | `ui-11-calculator.png` | Keypad collapsed into a narrow strip at the left of the panel |
| 12 | — | Tier 2 and Tier 3 screens still missing (`ui-12` … `ui-48`) |

Received 2026-12-05, second round (per-app captures, copied from the repo root).
The old `ui-NN` files are deleted; these replace them.

| File | What it showed | What changed |
|------|----------------|---------------|
| `start-menu-ontop.png` | Start menu above the Settings window | fixed (no change this round) |
| `task-view-ontop.png` | Task View above the windows, per-desktop close controls | fixed (no change this round) |
| `quick-settings.png` | Quick settings panel opens from the tray clock | fixed (no change this round) |
| `dekstop.png` | Desktop icons select/deselect correctly | fixed (no change this round) |
| `File explorer.png` | Chrome reads well; maximized close button sat in the rounded corner | window frame is square when maximized, so the close button is clickable |
| `soc-sentinel.png`, `settings.png` | Same rounded corner on a full-screen window | as above, and the resize grip is hidden while maximized |
| `calculator.png` | Keypad stretched edge-to-edge on a wide window; `√` drew as `v` | keypad capped at 560 px and centred; `⌫`/`√` use the UI font; `ln`/`abs` replace the duplicate `%` key |
| `browser.png`, `company-portal.png`, `notes.png`, `photos.png`, `terminal.png`, `task-manager.png`, `career.png`, `report.png`, `archive-manager.png`, `hash-calculator.png`, `log-analyzer.png`, `network-scanner.png`, `packet-analyzer.png`, `vulnerability-scanner.png`, `team-chat.png`, `task-board.png` | Layout and palette read correctly | no changes yet; per-screen polish is still open |

Also fixed this round: `Mail` failed to load (`_open_compose` / `_compose_card` were
referenced but never written), so the app was missing from the shell. The compose
card, send and discard paths now exist and `send_mail` records the message.

The Start menu power button now opens a Windows-style menu instead of jumping straight
to the sign-out dialog: **Lock** (lock screen), **Sleep** (black overlay; any key or click
wakes into the lock screen), **Sign out** (save + confirmation, same as before) and
**Shut down** (save + confirmation, then quits the game). The menu is built like the
taskbar jump list and opens above the power button.

The harness gained checks for the mail script, the compose flow, the square
maximized frame, the power menu entries and the sleep/wake path; `FAILS=0` over the
whole run.

## 5. Shell depth pass (2026-12-05)

Second polish round, after the per-app screenshots.

- **Natural window sizes.** `OSState.apps` no longer opens every app at ~1200 px.
  Each app has a size that fits its content, and the calculator also sets a small
  `min` (340 x 480) so it opens as a compact floating window. `VantaWindow`
  honours a per-app `min` instead of the old 540 px floor.
- **Width caps.** A new `CenteredWidth` container (a `MarginContainer` that grows
  symmetric side margins once it is wider than a cap) keeps form-shaped pages at a
  readable line length: calculator keypad 560, hash calculator 900, career 1000.
- **No fake badges.** The "Simulated" pill is gone from `CyberUi.header`, and the
  browser status, mail footer, hash calculator and settings/subheaders no longer
  announce the simulation. Scenario copy stays where it is part of the story.
- **Elevation and focus.** Windows carry a 32 px active / 16 px inactive soft drop
  shadow, a brighter active edge, and dim their title text and icon when unfocused.
  Taskbar, Start menu, quick settings, notification center and jump lists are
  slightly translucent with `Ui.floating()` (40-54 px shadows) so they lift off the
  desktop, and the Start menu edge is brighter.
- **Typography.** `Ui.TEXT_DIM` / `TEXT_FAINT` gained contrast, the base font is
  15 px, and a new `Ui.strong()` (a `FontVariation` at 0.55 embolden) is used for
  window titles, app headers, section headers and KPI numbers.
- **Desktop and taskbar.** Desktop labels sit 4 px under the icon, icon spacing is
  tighter, selection uses the interactive accent instead of a white wash, and\.
  running apps get a taskbar pill (bright when focused, 45 % when not).
- **Wallpaper.** A richer bloom field (violet, teal, amber, rose) plus a vignette
  gives the translucent shell surfaces something to sit on.
- **SOC Sentinel.** The attack map now draws quadratic Bezier arcs with a three-pass
  glow and a packet travelling each arc; the alert table is denser with zebra rows
  and monospaced times/addresses; sparklines fill with a vertical gradient.
- **Terminal.** The prompt is no longer a boxed input capsule (just a hairline above
  the active line), command echoes colour the command name, and output lines are
  syntax-coloured: errors red, warnings amber, results green, paths blue, hashes
  violet.
- **Start menu tiles.** One-line ellipsised labels in fixed 96 x 88 cards keep the
  pinned grid even.

Headless harness extended with checks for width caps, the compact calculator window,
badge removal, the deep Start menu shadow, attack-map arcs, taskbar pills and
terminal rich-text output; `FAILS=0` (visuals still unverified without a display).

## 6. Windows 11 taskbar, hover and fit (2026-12-05)

Third polish round, after a Windows 11 taskbar reference capture and a SOC
Sentinel follow-up.

- **Taskbar, Windows 11 layout.** Start, Task View and the app icons are now one
  centered group (`taskbar_center`, an `HBoxContainer` with center alignment and
  symmetric edge fills), with the notification/tray/clock cluster pinned right.
  Every taskbar entry is icon-only: no app names, no pin glyphs and no rounded
  per-app tiles. A focused app gets a light overlay behind its icon; one that is
  open but not focused (including minimized) gets a short white line underneath.
  Pinned apps that aren't running are just icons, with no indicator at all.
- **File Explorer hover.** One `HOVER` / `PRESSED` wash is shared by nav buttons,
  breadcrumbs, sidebar rows and file/folder tiles (the tile also gets a hairline
  border on hover), plus a pointing-hand cursor on every interactive row.
- **Start menu fit.** The menu now measures its content (`_fit_start_menu`) and
  sizes itself to it, so the scroll container is disabled whenever everything
  fits; it only scrolls on short screens. This is recomputed on window resize and
  whenever the pinned/all-apps view toggles.
- **SOC attack map.** The map clips its glow (`clip_contents`), and each Bezier
  control point is clamped inside the panel, so arcs can no longer bulge past the
  card edge and look broken. The glow passes are a little thinner.

Headless harness extended again (centered icon-only taskbar, focus overlay +
background underline, Start menu scroll decision, Explorer hover, bounded attack-map
arcs); `FAILS=0`. The SOC map and the taskbar were **not inspected visually**
(no display in this VM). The right-click context menu was also not exercised: on a
trackpad the gesture may simply not reach the game, and the change that makes it
more reliable is that interactive rows now hand the event to the row itself.

The `soc-sentinel-new.png` capture (pushed by the user) confirmed exactly what
broke on that screen:

- The attack-map arcs swept far outside the map area, over the card header and down
  across the country bars — now the control points are clamped inside the panel and
  the map clips its own glow.
- Every country bar (256, 142, 98, 64, 42) was drawn full width because the track
  was a `PanelContainer`, which forces its child to fill the whole rect; the track
  is now a plain `Panel`, so the bar's ratio anchors apply and the counts read
  proportionally.
- The Alert Distribution card had a stray "Live" header row floating above its real
  title row (a second `_card()` header), which is removed.

Harness: `FAILS=0`, including the new proportional-bar and bounded-arc checks.

## 7. Start menu fit regression (2026-12-05)

Reported from a capture: the Start menu showed a scrollbar with plenty of screen
left, plus dead space under the body.

- `_fit_start_menu()` measured the card as `_start_v` minimum + body minimum +
  a mystery `34.0`. Both minimums were stale for a frame after a rebuild, so a
  short Pinned list could be sized for All apps, and the `34` was the card's own
  top/bottom padding, invisible to the code.
- It now fits twice: once immediately, then again two frames later when the
  container has measured the new rows. Chrome is summed from the fixed rows
  (search field, footer) and the margin container, and the body height is read
  from the active list (body or search results). Expanding children are skipped
  with the `SIZE_EXPAND` bit, not the `SIZE_EXPAND_FILL` value, which matched
  ordinary `SIZE_FILL` rows and dropped the footer from the sum.
- Search results now re-fit too, and the card cap uses the real available height
  instead of a 150 px fudge.

Harness gained checks for "no dead space under the body", the Pinned list fitting
without a scrollbar, and All apps scrolling only on real overflow; `FAILS=0`.

## 8. Task View, taskbar states, context menus, power flyout, icons and the ranked list (2026-12-05)

Reported from captures: the tiny "Show desktop" link was almost invisible, taskbar
apps lacked their focus/background indicators, right click did nothing outside File
Explorer, the power flyout opened over the Start card instead of beside the button,
several app icons read as the wrong glyph, and the confirmation prompt looked dead.

- **Task View.** Each desktop card is now the click target (`_desk_backdrop`, a flat
  button behind the card body); the tiny "Show desktop" link is gone and the hint
  explains the click. Window cards gained keyboard focus.
- **Taskbar app states.** A focused app keeps a brighter overlay
  (`Color(1, 1, 1, 0.16)` plus a hairline edge) and an app that is open but not
  focused gets a wider, brighter underline. Pinned-but-not-running apps stay plain.
- **One flyout component.** `ShellMenu` is a themed in-scene flyout (full-size shade,
  rounded panel, accent focus rings, fade-in) reused per host, replacing the native
  `PopupMenu` for the power menu. That removes the window-band/popup ordering
  problem and the clipped menu.
- **Context menus everywhere.** Right click on the wallpaper opens Terminal / File
  Explorer / Task View / Display settings / Personalize / Refresh, right click on the
  taskbar opens Task Manager / Taskbar settings / Show desktop, and right click on a
  title bar opens the window system menu (Maximize–Restore, Move, Size, Minimize,
  Close). The Start menu and other flyouts are excluded by `_over_shell`.
- **Power flyout.** Anchored above and to the right of the power button via
  `ShellMenu.open_for(..., "above-right")`, so it no longer overlaps the Start card.
- **Confirmation prompt.** `ConfirmDialog.ask` closes any open shell menu first and
  moves the dialog to the last child of its host, so it is the topmost input target.
  A synthetic click on the confirm button is part of the harness.
- **Icons.** `UiIcon` redraws every glyph from filled, rounded `StyleBoxFlat` shapes
  (rounded folder, cog with teeth, calculator body with keys, bug with legs, globe
  browser, envelope, page with bar chart, calendar, speech bubbles, battery, wifi,
  speaker). Team Chat, Assessment Report, Task Board and Calendar now have their own
  kinds instead of sharing the generic notes glyph.
- **Motion.** Windows fade and scale on open, close and minimize (`animate_open`,
  `animate_close`, `animate_minimize`, `settle`); Start, Quick settings,
  notifications, Task View and flyouts fade in from the taskbar edge (`Ui.fade`).
- **Themed scrollbars and tooltips.** `Ui.theme()` now styles `VScrollBar` /
  `HScrollBar` (thin rounded graphite pills) and `TooltipPanel` / `TooltipLabel`.
- **Resize from every edge.** `VantaWindow` builds eight resize handles with the
  right cursors, and `resize_from` keeps the opposite edge anchored.
- **Snap layouts.** Hovering maximize shows `SnapFlyout`: half and quarter layouts
  drawn as mini windows; leaving hides it after a short grace period.
- **Keyboard.** `Ui.keyboard_nav` tracks the last input kind; `Ui.focus_ring` draws an
  accent ring only for keyboard focus. Start search grabs focus when the menu opens,
  app tiles/taskbar buttons/flyout rows are focusable, and opening Start searches.
- **Actionable notifications.** Each notification row has a Dismiss action
  (`OSState.dismiss_notification`); job rows keep Stop/Clear.
- **Overflow and calendar.** The taskbar caps its centered group and parks extra
  windows behind a `…` button; the clock opens `CalendarFlyout` with a month grid,
  today highlighted, and the shift summary. The clock text itself is clickable.
- **Empty and loading states.** `CyberUi.empty` (icon + sentence + hint) is used for
  filtered Log Analyzer results and the Network Scanner's scanning state, which now
  shows "Scanning …" and a disabled button for the scan duration.

Headless harness extended again (desktop-card switching, system menu, edge resize,
snap flyout, calendar, dismiss, themed scrollbars/tooltips, focus ring, synthetic
click on the confirmation prompt); `FAILS=0`. **No visuals were inspected**: this VM
has no GPU/display, so the icon redraw and the motion timing are unverified by eye.

## 9. Desktop realism: Start, desktop, tray, associations, metrics (2026-12-06)

Worked through the ranked list in `VANTA_Desktop_Realism_Improvements.md`, in its
own priority order.

- **Pinned / All Apps.** `OSState.pinned_apps` is now the only source for the
  Pinned grid (12 max, 6 columns), with right-click pin/unpin, move left/right and
  drag-free reordering (`_move_pin`). All Apps is a separate alphabetical list with
  category chips (Security, Analysis, Productivity, System) and an explicit "Not
  installed" group, so a store app never looks like a broken shortcut.
  `_start_mode` replaces the old `_all_apps` flag; `_on_all_apps` keeps both.
- **Recommended.** Recently used applications (derived from open windows) sit under
  the pinned grid, and Recommended now shows four recent files with More/Show less.
- **Profile menu.** The Start footer profile row is a button: account settings,
  switch user, lock, sign out, with the account name and handle as the header.
- **Desktop.** Shortcuts reduced to This PC, Recycle Bin, File Explorer, Browser and
  the user folder. `DesktopIcon` is size-aware (26/34/46 px), draggable with grid
  snapping, keeps its cell in `OSState.icon_positions`, and reports a context menu.
  The desktop menu gained New folder, Align icons, icon size (small/medium/large,
  checked), Show/Hide desktop icons and Display settings. Settings grew a Desktop
  page that mirrors all of it.
- **Taskbar and tray.** Tray icons read `OSState.tray_state()`: endpoint shield
  (Protected / Updating / Threat Detected / Service Stopped), wifi vs `wifi_off`,
  speaker vs `volume_off`. The shift countdown left the clock and lives in Quick
  settings, which also gained VPN and Network toggles; both publish notifications
  and repaint the tray.
- **Notifications.** Sign-in publishes a VANTA OS notification, downloads announce
  themselves, VPN/network changes and endpoint state changes report, and
  `Settings · VANTA Update` runs a check that ends in an update notification.
- **System dialogs.** `AlertDialog` (icon, title, body, one OK) plus
  `AlertDialog.permission()` for protected processes in Task Manager and system
  folders in File Explorer. Rename/delete prompts stay on `ConfirmDialog` and
  `TextPromptDialog`.
- **File associations.** `FileTypes` holds icons, default apps, handler lists and
  type names. `WindowLayer.open_file` / `open_file_with` route every path through
  it; File Explorer, Mail attachments, Start search and the shell all use it. The
  Explorer context menu gained Open with (default marked) and Copy path / Copy
  contents; `Settings · Default apps` changes a type's handler. Packet captures
  open in Packet Analyzer, `.log` in Log Analyzer, images in Photos, archives in
  Archive Manager, markdown in Notes.
- **Downloads and clipboard.** `OSState.download_file` writes into `/Downloads`,
  reports activity and notifies. Mail saves an attachment copy on first open;
  Browser has a Save action, a Downloads list and history. `OSState.copy_text` /
  `paste_text` back the Explorer copy actions.
- **Task Manager.** `perf_cpu` (system processes + open windows + reported
  activity), `perf_memory` (open windows, jobs, disk load), `perf_disk` and
  `perf_network` (0 when disconnected) feed both the summary cards and the
  performance graphs. Network Scanner, Vulnerability Scanner, opening windows and
  downloads call `OSState.note_activity`, which decays in `Main._process`.
- **Branding.** Boot menu and lock screen carry the VANTA mark, `os_name` and
  `os_build`; Settings · System shows "Licensed to".
- **Shortcuts.** `_global_shortcut` owns Win+E/D/L/I/R, Alt+Tab (`cycle_windows`),
  Ctrl+Shift+Esc, and the new Run dialog maps cmd, powershell, taskmgr, control,
  services.msc, ncpa.cpl and explorer to their simulated targets.

Harness gained pinned/all-apps/category checks, desktop size/hide/position, tray
state, associations, clipboard, downloads, performance deltas, the permission
dialog, the Run dialog and Win+E / Win+D; `FAILS=0` over two consecutive runs.
**No visuals were inspected** — this VM has no GPU/display, so icon sizes, drag
snapping and flyout placement are unverified by eye.

## 10. Review follow-up (`e2d8807` review)

Fixes for the issues raised against the realism pass, plus the first step of the
"process simulation before more polish" advice.

- **Drag release.** `DesktopIcon.release_drag()` finally has a caller: a mouse
  release ends the drag, clamps the cell to the desktop, snaps the icon onto the
  grid and emits `moved`, so `_on_icon_moved` persists the cell. It also snaps
  inside the visible desktop instead of leaving an icon half off-screen.
- **Open with vs Always open with.** File Explorer's menu now separates the two
  gestures. Open with lists the handlers and opens the file once; Always open
  with lists the same handlers, marks the current one and reassigns the
  extension. `_open_with` no longer writes `OSState.file_defaults`.
- **Association table consistency.** `.csv` draws with a table glyph and opens in
  the viewer; `.sh` and `.ps1` default to the terminal and the dispatcher now has
  a `terminal` branch that opens PowerShell and `cat`s the script; `.html`
  defaults to the viewer instead of a browser that cannot render local pages.
  `FileTypes.OPENERS` / `opener_supported()` record what the dispatcher can
  actually open, and the harness asserts every default and handler passes it.
- **Per-process resources.** `OSState.APP_LOAD` gives each application a CPU and
  memory footprint. `process_cpu` / `process_ram` settle towards
  `APP_LOAD + process_activity` in `tick_activity`; `note_activity` takes an
  optional app id, which Network Scanner, Vulnerability Scanner, Browser,
  downloads and file opens now pass. `perf_cpu`, `perf_memory` and
  `sample_processes` read those values, so Task Manager shows SOC Sentinel heavy
  and Terminal light instead of one figure scaled by window count.
- **Desktop mirror.** `desktop_shortcuts()` appends the contents of `/Desktop`,
  so a folder or file created there appears as an icon. Those icons open through
  `WindowLayer.open_file`, and their context menu gained Rename and Delete.
  `_new_desktop_folder` refreshes the desktop instead of leaving an invisible
  folder behind.

Harness gained drag-snap/persist, association-table, Open with vs Always,
per-process and desktop-mirror checks; `FAILS=0`. Still **no visual inspection**
(no GPU/display in this VM).

## 11. PDF Reader and local pages

- **PDF Reader** (`src/apps/pdf_reader.gd`, app id `pdf`) replaces the text
  viewer for `.pdf`. Pages are split on the form feed a print stream uses, and
  each one is drawn as a paper card (title, headings, paragraphs, bullets, page
  footer) with previous/next controls and a page counter. `reader` left the
  placeholder list, so PDF Reader now appears among installed apps.
- **Seed documents.** `scope_of_work.pdf` (three pages) and
  `authorisation_letter.pdf` (two pages) sit in the ACME client folder beside
  the existing `.txt` scope, so the reader has real material to open.
- **Local pages in the browser.** `WindowLayer.open_file_with` gained a
  `browser` branch that passes the path as `initial_file`; the browser addresses
  it as `file:///…`, renders it with a small HTML tokenizer (headings,
  paragraphs, list items, entity decoding, `<script>`/`<style>`/`<head>`
  stripped) and keeps it in history, back/forward and the address bar. Typing a
  `file://` path, a `/path`, or any `.html` name in the address bar opens it too.
- **Associations.** `.pdf` → PDF Reader (`pdf`, viewer as the second handler);
  `.html`/`.htm` → Browser (`browser`, viewer as the second handler). Both are in
  `FileTypes.OPENERS`, so the reachability test covers them.

Harness opens both seeded documents through the real dispatcher and checks the
reader's page count and paging, plus that the local page renders over `file://`
with no markup leaking into the labels. `FAILS=0`. No visual inspection.

## 12. Recycle Bin, icon collisions, process tree, reader features

- **Recycle Bin.** `OSState.recycle_item()` moves a file or folder into
  `/Recycle Bin` and stamps the node with `origin` and `deleted`, so the metadata
  travels with the item and survives a save. `restore_item()` puts it back where
  it came from (or into Documents when that folder is gone), `empty_bin()`
  deletes everything with a notification, and `bin_count()` drives the toolbar
  button. Explorer's Delete now moves to the bin; the bin view swaps its context
  menu for Restore / Delete permanently, offers "Empty Recycle Bin" in the
  toolbar, and every parked row shows its original location in the tooltip.
  Properties gained Original location and Deleted rows. Desktop Delete recycles
  too.
- **Icon collisions.** `Main._free_desktop_cell()` keeps a list of taken cells:
  icons are placed through it on refresh, and a dropped icon that lands on an
  occupied cell slides to the nearest free neighbour before its position is
  saved.
- **Process tree.** Every process carries `parent`, `priority`, `protected` and
  `service`. New background rows (VANTA-Sync, OneDrive, SecurityHealthService)
  and a dedicated VantaEDR process sit beside the services, whose CPU now rises
  with reported workload. `set_service()` is the single switch: stopping
  VantaEDR repaints the tray shield as "Service Stopped", stopping VantaVPN
  disconnects the VPN, and stopped services drop out of the process list.
  `end_process()` refuses protected system processes, stops service-backed ones
  and ends background programs; `ended_processes` hides the latter until the
  next boot. `priority_of()` / `set_process_level()` weight a row's CPU share
  (Low 0.5× to High 1.6×), cycled from the Task Manager footer. Startup entries
  are now a curated `STARTUP_ITEMS` table, each owning a service, and the Startup
  tab shows Enabled · running / stopped.
- **PDF Reader.** The reader gained zoom (75–200 %), in-document search with hit
  markers and a jump to the first match, a metadata sidebar (title, file, pages,
  size, producer, location), persisted per-document bookmarks in
  `OSState.pdf_bookmarks`, and Print through the print dialog with a queued
  notification.

Harness gained recycle/restore/empty, unique-cell placement, background and
parent rows, service termination with tray state, protected refusal, priority
weighting, startup-service linkage, zoom, search, bookmarks and metadata checks.
`FAILS=0`, 157 passes. No visual inspection (no GPU/display).

## 13. Computer Management: the seven administration surfaces (2026-12-06)

The roadmap items are one console, the way Windows ships them in
`compmgmt.msc`, rather than seven unrelated windows. New app `compmgmt`
("Computer Management") with a left rail and seven pages, all reading and
writing `OSState`.

- **Processes.** `process_tree_rows()` orders processes depth-first, so the
  console can indent children under the process that started them.
  `process_details()` adds command line, image path, parent name, service,
  threads, handles and start time; the page can end a single process or the
  whole tree (`end_process_tree()`), and cycles priority in place.
- **Services.** Start/stop through `set_service()`, with the owning PID beside
  each row and the startup table (Automatic/Manual) plus a jump to Task
  Manager's Startup tab. Stopping VantaEDR or VantaVPN still repaints the tray.
- **Users & Groups.** `accounts` (a.johnson, built-in Administrator,
  svc_backup, helpdesk, disabled j.hale, Guest) and `local_groups`
  (Administrators, Users, Remote Desktop Users, Backup Operators, Guests).
  Accounts can be created, enabled/disabled, re-typed, deleted, added to and
  removed from groups, and have their password reset. `account_privileges()`
  derives SeDebugPrivilege and friends from membership, so joining
  Administrators visibly changes the privilege list. The signed-in account
  cannot disable or delete itself.
- **Network.** `interfaces` (Ethernet, Wi-Fi, VANTA VPN, Loopback) with
  address, mask, gateway, DNS, MAC and speed; `routes` with a real default
  route and metrics; `connections` with owning process; a DNS cache count.
  Disabling Ethernet clears the address and drops `network_connected`, so
  every tool that reports traffic follows. `ping_target()` resolves the asset
  list, honours machine power and records an event.
- **Remote Machines.** Every host keeps its own power, uptime, logged-in user,
  CPU/RAM/disk, process and service counts, patch level and boot time, seeded
  deterministically per address. `set_machine_power()` shuts a machine down and
  ends its sessions; `connect_machine()` picks RDP or SSH from the open port
  list, refuses filtered RDP with a reason, and records a 4624 on the target.
- **Event Viewer.** `log_event()` is the single write path: services, process
  exits, account changes, adapter state, VPN, endpoint state, remote sessions,
  permissions and recycle/restore all append with a sequence number. The page
  filters by source, level and free text and can clear the log (the clear is
  itself recorded).
- **Storage.** Two disks and three volumes (C: OS, D: DATA, E: EVIDENCE) with
  model, bus, health and temperature. `volume_usage()` adds live file-system
  bytes to a baseline, so a new file moves the bar on the volume that holds it.
  `folder_acl()` returns inherited plus explicit entries; `set_acl_entry()` and
  `remove_acl_entry()` edit them and log a 4670.

Persistence stays at save version 4: `events`, `accounts`, `groups`,
`interfaces`, `machines` and `acl` are optional keys, rebuilt from seeds on
load when absent. The console keeps its scroll position across the 2-second
live refresh.

Harness gained account/group/privilege lifecycle, event filtering and hook
writes, interface disable/restore, ping, machine power and session rules,
volume growth, ACL add/edit/remove, process tree/detail/tree-kill, all seven
console pages and payload checks. `FAILS=0`, 206 passes. No visual inspection
(no GPU/display).

## 14. Enforcement pass: identity, permissions, lifecycle and remote desktops (2026-12-06)

The administration surfaces from section 13 read real state; this pass made that
state *authoritative*. Every operation asks the same permission engine the
interface displays, so an account, an ACL or a policy now changes what the
machine actually does.

### Identity and sign-in

- `accounts` gained `password`, `expires_days`, `failed`, `locked_until` and
  `must_change`; `_account_seed()` builds them so old saves migrate on load.
- `attempt_logon()` is the single credential path: it refuses disabled
  accounts, expired passwords (`password_expired()`), locked accounts
  (`LOCKOUT_SECONDS` after `LOGON_FAILURE_LIMIT` failures) and wrong passwords,
  and writes 4624/4625/4672/4740. Success records a **logon session**
  (`logon_sessions`) with method, source and start time.
- `switch_account()` replaces the interactive console session, so signing in as
  a standard account immediately drops administrative rights everywhere.
  `change_own_password()` requires the current password; `set_account_password()`
  is the administrator reset and forces a change at next sign-in.
- The shell lock screen now asks for the current account's password through the
  same `attempt_logon()`, shows the failure reason, and counts attempts.
- `groups_for_account()` resolves nested membership transitively
  (`Remote Desktop Users` and `Backup Operators` inherit `Users`), and the
  account panel labels inherited groups.

### Effective permissions

- `effective_rights(path, account)` walks the ACL chain from `/` to the path:
  allow entries grant, deny entries always win, administrators and SYSTEM hold
  every right. `RIGHTS` are read, traverse, write, delete, execute and admin;
  `LEVEL_RIGHTS` maps each ACE level onto them.
- `can(action, path)` is the gate and `deny()` writes a 4656 audit event and
  counts the refusal. There is no cosmetic path: `read_file`, `children_of`,
  `write_file`, `make_folder`, `delete_item`, `rename_item`, `move_item`,
  `copy_item`, `set_acl_entry`, `remove_acl_entry`, service control, account and
  group management, process termination of another user's process, registry
  writes, volume creation and adapter configuration all consult it.
- Application execution is a right on `/Program Files`: denying `execute` to
  Users stops every launch, and `WindowLayer.open()` refuses with the reason.
- File Explorer shows the denial as a permission dialog; the terminal prints
  `Access is denied` from the same source. The ACL editor shows the signed-in
  account's resolved rights for the selected folder.

### Services and process lifecycle

- Services carry `depends`, `recovery` and `restarts`. `service_start_blockers()`
  refuses a start while a dependency is down (7000), and stopping a service
  cascades to `service_dependents()`. The startup type is editable and mirrored
  into `HKLM\SYSTEM\CurrentControlSet\Services\<name>\Start`.
- `restart_service()` and `restart_process()` are real operations;
  `crash_process()` simulates a fault (Application 1000) and then follows the
  service's recovery policy — `Restart the service` logs 7031 and brings it
  back, anything else leaves it stopped. `process_runtime` tracks status, start
  and restart count, shown in the process details.

### Storage, network and registry

- Disks now carry a partition table with unallocated space; `create_volume()`
  formats free space into a partition and volume and mounts it under
  `/Volumes/<letter>`. The storage page draws the partition map.
- `set_interface_address()`, `set_interface_dhcp()` and `set_interface_dns()`
  validate input and move the machine's address, routes and DNS with the active
  adapter; `flush_dns()` clears the resolver cache.
- A new **Registry** page (and `reg` in the terminal) edits real policy values:
  `DisableTaskMgr` blocks Task Manager, `NoDesktopIcons` hides desktop icons,
  `fDenyTSConnections` starts or stops Remote Desktop Services, and service
  `Start` values change startup types. `apply_registry()` is the single
  application path.

### Event correlation

`correlation_incidents()` reads the one event log and groups related entries:
failed sign-ins and lockouts, permission denial sweeps, protection being
stopped, privilege changes during a remote session, crash/recovery loops and
failed service starts. `log_event()` raises a notification the first time a new
incident appears, and Event Viewer lists the incidents above the raw log.

### Remote machines are separate computers

- Each host now seeds its own `accounts`, session `log` and wallpaper inside
  `remote_state`; `remote_attempt_logon()` checks the *remote* password,
  `remote_set_password()` and `remote_set_account_enabled()` only touch the
  remote machine (verified by test against the local account list), and
  `remote_write_file()` lands in the remote tree only.
- `remote_sessions` and `remote_desktop_state()` are persisted, so a machine
  keeps its session and signed-in user across a save.
- New **Remote Desktop** app (`src/apps/remote_desktop.gd`): a machine picker,
  a per-host sign-in, then that host's own desktop — seeded wallpaper, file
  browser over its own filesystem, file preview, local account list with remote
  password/enable controls, its own session log, taskbar with host identity and
  a Disconnect action. Reached from Remote Machines → Desktop or the Start menu.

### Verification

Save version stays 4; `services`, `registry`, `logons`, `account`,
`remote_sessions`, `process_runtime` and `denials` are optional keys, and
accounts/groups from older saves are completed from the seed templates.
`discard_save()` now removes the `.bak` as well, so "start over" is real.

Harness additions: credential success/failure, lockout and unlock, password
change, expiry, disabled accounts, session switching and its enforcement,
effective rights from ACLs and inheritance, ACL grant/revoke, dependency
blocking and cascade, crash recovery, registry policy effects, partition
creation, adapter validation and DNS flush, remote account isolation, remote
desktop build, correlation, and payload keys. `FAILS=0`, **287 passes**, no
script errors. Still no visual inspection: this host has no display.

## 15. Play modes: one simulation, three ways to interact (2026-12-06)

Modes configure the experience around the simulation; they do not fork it.
`OSState.game_mode` (`normal`, `learning`, `sandbox`) is saved with the profile
and read at boot, and every mode resolves file rights, sign-ins, services,
processes and remote machines through the same code paths.

### Mode separation

- `save_file_for(mode)` keeps `session.save` for Normal (backward compatible),
  `session.learning.save` and `session.sandbox.save` for the others.
  `load_game()` refuses a save whose recorded mode differs from the session.
- The launcher offers one **Continue** entry per mode that has a save and a
  three-card mode picker on **New session**; the choice is remembered in
  `prefs.cfg`. Settings → **Play mode** switches at runtime: the current session
  is banked, the target mode's save is loaded (or started fresh), the shell
  rebuilds and the scene reloads.

### Learning Mode

Learning Mode adds a **Learning Guide** application and nothing else. It does
not grant rights, unlock applications, skip checks or change any rule: its
lesson steps are satisfied by `learning_check()` reading live machine state
(the same `ended_processes`, `service_running`, `account_locked`, ACLs and
remote sessions Normal Mode uses).

- `src/core/learning_catalog.gd` holds six lessons (process investigation,
  account hygiene, service control, least privilege, lockout/correlation,
  remote operations) with learning objectives, an optional "why am I doing
  this?" explanation, ordered steps, three escalating hints per step,
  behind-the-scenes notes and improvement notes. It also holds the glossary,
  per-command explanations and per-application explanations.
- `OSState.learning` persists progress, per-step hint levels, completions and
  after-action reports. `learning_sync()` advances one step at a time so a later
  action cannot skip an earlier one, and writes an after-action report (with
  hints used, denials recorded and generated notes) when a lesson completes.
- `src/apps/learning_guide.gd` is the guide window: lesson list with progress,
  objective card, step cards that tick themselves against real state,
  progressive hints, the after-action report, a searchable glossary, command
  explanations and application explanations. It opens once per save on first
  boot in Learning Mode.
- The terminal gained `explain <command>` in every mode, reading the same
  catalog text, so the shell and the guide cannot disagree.

### Sandbox Mode

- `can()` and `can_launch_app()` return true in sandbox (the machine's policies
  and ACLs cannot lock the player out of their own experiment), `shift_over()`
  is false, the shift clock does not advance and the idle lock is skipped.
- `create_sandbox_host()` / `remove_sandbox_host()` add and remove real
  simulated computers: a host entry with its own ports, accounts, filesystem
  and remote desktop, persisted as `custom_hosts`. Machines → **New machine**
  is sandbox-only.
- `create_sandbox_snapshot()`, `sandbox_snapshots()`,
  `restore_sandbox_snapshot()`, `delete_sandbox_snapshot()` and
  `reset_sandbox()` live in Settings → Play mode. A snapshot stores the whole
  session payload under `user://snapshots`; restoring rebuilds the machine and
  emits `environment_reset`, which closes windows and rebuilds the shell
  against the restored state. Reset starts a clean sandbox and keeps snapshots.

### Verification

`FAILS=0`, **331 passes**, no script errors. New coverage: separate save paths,
mode recorded in the payload, Learning Mode enforcing the same ACLs, hints
revealed one at a time and remembered, a lesson completing only after the real
Task Manager actions, the after-action report, sandbox administrative bypass,
policy not blocking sandbox tool launches, no shift in sandbox, snapshot
create/list/restore/delete, reset, machine creation and removal with its own
remote accounts and filesystem (and refusal outside sandbox), the guide window
building and reopening after it is closed, the Settings play-mode page, the
launcher's mode page with exactly one highlighted card, brightness sitting
above app windows, and the taskbar's focused bar / background dot. Still no
visual inspection: this host has no display.

### Follow-up fixes (review feedback)

- Mode cards are no longer `flat`; a flat button never draws its normal
  stylebox, so the selected card had no fill. Selection is now a 26% accent
  fill, a 2px accent border, an accent title and a 3px rail across the top.
- The brightness dim and night-light layers moved to `Z_DISPLAY` (400), above
  windows (z 20-90) and every shell surface, so they act as display properties
  instead of tinting only the wallpaper.
- `launch()` now dispatches `learning`, `compmgmt`, `rdp` and `pdf`. Previously
  reopening the Learning Guide from Start fell through to the placeholder
  branch and reported that it was not installed.
- Taskbar running indicators follow one language: a focused app draws a 16×5
  accent bar under its icon, an open background app a 5×5 grey dot, and a
  pinned app that is not running nothing.

### Second review round

- Removed the accent rail that drew a decorative line above each mode card's
  title. The selected card still reads through its accent fill, 2px border and
  accent title.
- Taskbar focus now reads on the icon itself: the focused app's icon is
  tinted brighter (`lightened(0.4)`) with no box behind it and no bar beneath
  it. Background apps keep the small grey dot. The test harness checks that the
  focused button has a brighter `UiIcon`, no `TaskbarIndicator` and an empty
  normal stylebox. **Reverted on request:** focus is back to a light overlay
  behind the icon plus the 16×5 accent bar under it; background apps keep the
  5×5 grey dot and pinned apps that are not running show nothing. The icon tint
  is unchanged and the buttons stay `flat = false`, so those overlay styleboxes
  actually draw.
- Every app button that supplies its own `normal`/`hover`/`pressed`
  styleboxes was `flat = true`, and a flat `Button` never draws those states -
  which is why tab strips (Task Manager, Learning Guide, Computer Management),
  sidebars and list rows had no hover or selection feedback. All 32 call sites
  in `src/` now use `flat = false`; the styleboxes they define are what draws.
- The maximize snap prompt threw a type error on every click: the callback was
  bound as `_on_snap_pick.bind(win)` but declared `(win, zone)`, so the window
  arrived as the zone argument. Bound arguments come after the call arguments,
  so the handler is now `_on_snap_pick(zone: String, win)`. The harness clicks a
  `left` tile and checks the window snaps to half the desktop.
- Harness: 334 passes, `FAILS=0`, no script errors.

### Third review round

- Lesson steps now collapse: only the step the player is actually on draws its
  instruction text and hint controls. Completed steps show a `DONE` badge and
  their title; steps not reached yet show `LATER` and their title, so the next
  action is unambiguous and the page is shorter.
- Learning objectives were trimmed to at most four per lesson. The suspicious
  process lesson now has three (process trees, identifying by owner/path/behaviour,
  containment and what termination preserves); the permissions lesson dropped
  its fifth bullet, which duplicated the ACL bullet. The removed detail is
  already explained in the steps.
- The after-action report leads with the completion result (accomplishment,
  summary, steps/hints/denials), then two collapsed sections - "What happened
  behind the scenes" and "What you could improve" - each a toggle that remembers
  its state for the open window. "On this attempt" notes stay below them.
- `src/shell/lock_screen.gd` no longer prints the real password after two failed
  sign-ins. That reveal ran in every mode. A second failure in Learning Mode now
  appends a pattern hint that describes how to work the password out without
  giving it away ("default VANTA accounts use the product name, a # and the build
  year"); Normal Mode gets no extra hint. The hint is derived from the account's
  own password value, so it never states the password itself.
- Harness: 339 passes, `FAILS=0`, no script errors. New coverage: objectives
  capped at four, later steps keeping their instructions collapsed, the current
  step showing them, the lock screen never printing the real password, and the
  Learning Mode hint appearing.

---

## 16. Tooling, content pipeline and training depth (2026-12-06)

Ten follow-ups, in the order they were built. The first two exist so the rest
could be judged rather than guessed: before this round nothing in `src/` had
ever been drawn on any host.

### 1. Software-rendered screenshot harness

- `tools/setup_capture_env.sh` assembles a private render stack in
  `~/.vanta-capture` with `apt-get download` (no install, no root): Xvfb, its X
  libraries, Mesa's llvmpipe Vulkan driver (lavapipe) and LLVM. It writes an env
  file the runner sources.
- `tools/screenshots.sh` starts Xvfb, then runs Godot with
  `--rendering-driver vulkan` on lavapipe. Non-root hosts get a private mount
  namespace (`unshare -rm`) so `/usr/share/X11/xkb` and `/usr/bin/xkbcomp` exist
  for the X server without touching the system.
- `tools/capture_shots.gd` drives the real shell: desktop, Start (pinned, search,
  all apps), quick settings, notifications, Task View, every application, the
  Settings play-mode page, a Learning Mode lesson with its collapsed steps, the
  after-action report (closed and open), the lock screen and an icon sheet at
  16/20/32/44 px. Images land in `screenshots/live/`.
- The capture sheet found three real defects, all fixed: `Label` with both
  autowrap and an overrun mode collapses to 1 px so desktop shortcut captions
  never drew; the Start search field's stylebox override dropped its content
  margins and clipped the placeholder and caret; and the Learning Guide opened a
  second window because entering Learning Mode auto-opens the guide and the
  window layer does not dedupe by app.

### 2. CI

`.github/workflows/headless.yml` fetches the exact Godot build, imports, runs
`tools/validate_content.tscn`, then `tests/ui_overhaul_check.tscn`, and fails on
any `FAIL`, a non-zero `FAILS=`, or a script/parse error (GDScript warnings are
errors in this project). A manual job runs the screenshot harness and uploads
the sheet.

### 3. Lesson baseline and restart

Starting a lesson writes `user://lesson_baselines/<id>.save` under the same
rules as the running session. `OSState.learning_restart()` restores it, clears
that lesson's steps and hints, keeps every other lesson, its reports and career
progress, and notifies. The guide has a `Restart lesson` action behind a confirm
prompt. This is a training convenience, not a privilege: the baseline is the
player's own machine at lesson start.

### 4. Content pipeline

Lesson text, hints, glossary, command help and app explanations now live in
`content/*.json`; `LearningCatalog` loads them and exposes `lessons()`,
`glossary()`, `commands()` and `apps()`. A missing or malformed file is an
error, not a silent fallback to a stale copy.
`tools/validate_content.tscn` checks required fields, 1-4 objectives, at least
three steps, two or more hints per step, known app references, glossary lesson
references and that every step's `check` id is in `OSState.LEARNING_CHECK_IDS`
(20 ids). Unused check ids are warnings. Current content: 6 lessons, 21 steps,
0 warnings.

### 5. Stuck-learner help

`OSState.learning_step_mark()` records when the current step changed on the
simulated clock. After six simulated minutes on one step the guide adds a nudge
with the app the lesson lives in and an `Open <app>` action. Hints stay on
demand; this only answers "where does this happen".

### 6. Taskbar rebuild cost

`_refresh_taskbar()` used to free and recreate every button on each window
event, which dropped keyboard focus and hover mid-click. Entries are now keyed
(`pin:<app>` / `win:<pid>`), reused, reordered with `move_child`, restyled in
place by `_style_running_button()` and freed only when stale. The harness holds
a button reference across a refresh and asserts it survives.

### 7. Playable builds

`export_presets.cfg` defines Linux and Windows presets with `content/*.json`
included and tests/tools/plans/screenshots excluded. `tools/build.sh` checks for
matching export templates and explains where to put them instead of failing
obscurely.

### 8. Icon set at small sizes

`UiIcon` now snaps fills to the device pixel grid, quantises stroke widths to
whole pixels (`roundf(s * 0.1)`, minimum 1) and drops details that turn to mud
below a threshold (calendar day dots under 24 px, two of the bug's three leg
pairs under 22 px). The capture harness renders an icon sheet so the result can
be compared at 16/20/32/44 px.

### 9. Keyboard

Alt+Tab already cycled windows and Alt+Left/Right snapped. Added Alt+1..9 to
open the pinned apps in Start order, and documented the full set in Settings:
cycle windows, launch pinned app, Task View, desktop switching, Explorer, Run,
Settings and Lock.

### 10. Snapshot files

`OSState.export_sandbox_snapshot()` writes a snapshot to `user://exports` with a
slugged label; `import_sandbox_snapshot()` validates the format/version, gives
it a new id and an `(imported)` label, and logs it. Settings gains Export per
snapshot and Import via a file dialog. Exported snapshots are plain `.save`
files, so a deliberately broken machine can be handed to another player.

### Verification

- `tests/ui_overhaul_check.tscn`: **355 passes, `FAILS=0`**, exit 0, no script
  errors.
- `tools/validate_content.tscn`: `CONTENT_FAILS=0`, 6 lessons, 21 steps,
  20 known checks, 0 warnings.
- Capture: 37 images in `screenshots/live/` at 1920×1080, including all 23 apps,
  the learning lesson and both after-action states, and the icon sheet. The
  three defects above were found from those images and re-captured after fixing.
- Not verified: the exported binaries (no export templates on this host), the
  GitHub workflow itself (not run here), and fine visual judgement of spacing in
  the icon sheet and lesson page beyond the screenshots.

## 17. Ten follow-ups

All ten items from the ranked list shipped in one round.

1. **Save migration.** `SAVE_VERSION` is 5 with `SAVE_MIN_VERSION` 3.
   `_migrate_save()` walks the file forward one version at a time, adding the
   keys each build expects and keeping unknown ones, so nothing is dropped. A
   file from a newer build is refused; `save_issue` and `save_problem()` explain
   why, and the menu shows that reason instead of starting a fresh career. The
   same rule now covers lesson baselines and sandbox snapshots via
   `_read_snapshot()`.
2. **Competency profile.** `competency_profile()`, `role_fit()` and
   `strongest_competency()` read the existing evidence, findings, alerts,
   lessons and delivery state. Career gains a Competencies card with role-fit
   per track.
3. **Assessment mode.** A lesson can be attempted with the guide closed:
   `learning_start_assessment()` clears that lesson's steps and hints, the guide
   hides step detail and hints, and `learning_finish_assessment()` records
   score, best and attempt count per lesson.
4. **Audio.** `Audio` autoload generates short PCM16 tones at runtime (no binary
   assets), follows `OSState.volume` and `sound_enabled`, and plays on toasts and
   the shift end. The Sound page gains an interface-sounds toggle and a test
   button.
5. **Guided first ten minutes.** A floating card lists four steps computed from
   machine state (brief read, guide opened, first evidence, report opened).
   Dismissal is saved; nothing can be ticked by clicking.
6. **Golden path test.** `tests/golden_path_check.tscn` works an entire
   engagement through the state api, submits the report, checks competencies,
   saves, reloads, upgrades a v4 file, refuses a future file and runs the shift
   clock to its boundary. It runs in CI before the UI harness.
7. **Second engagement pack.** `content/engagements.json` holds two packs;
   `EngagementCatalog` loads them, the new-session page selects one, and
   `engagement_seed` shifts due dates deterministically for replay variation.
8. **Accessibility.** Settings gains an Accessibility page: reduce motion
   (`Ui.fade` becomes instant), high contrast (shell panels and body text) and
   the existing interface scale, all stored in the save.
9. **Session continuity.** Resumed saves show a "welcome back" card with shift,
   rank, objectives, evidence and restored window count. Window/desktop capture
   already existed; this makes the resume legible.
10. **Localization readiness.** `Loc` reads `content/strings.en.json`, exposes
    `t(key, english)` with an English fallback, and the menu/settings/mode copy
    uses it. `tools/validate_content.tscn` fails if a required key is missing.

### Verification

- `tests/ui_overhaul_check.tscn`: 355 passes, `FAILS=0`, exit 0, no script errors.
- `tests/golden_path_check.tscn`: `GOLDEN_FAILS=0`, exit 0.
- `tools/validate_content.tscn`: `CONTENT_FAILS=0`, `ENGAGEMENTS=2 STRINGS=25`,
  0 warnings.
- Not verified: audio output (headless has no device), and the on-screen look of
  the new cards and pages.
