extends Node

# Software-rendered capture harness. Run through tools/screenshots.sh: it starts
# an Xvfb display and gives Godot lavapipe (Vulkan on the CPU), so the real shell
# can be drawn and saved without a GPU. Every image lands in screenshots/live/.

const OUT := "res://screenshots/live"
const APPS := [
	"explorer", "soc", "taskmgr", "compmgmt", "mail", "browser",
	"terminal", "netscan", "packets", "logs", "vulnscan", "hashes",
	"report", "career", "notes", "calc", "photos", "archive",
	"rdp", "pdf", "taskboard", "chat", "portal",
]

var main = null
var _failed: Array = []

func _ready() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT))
	get_window().size = Vector2i(1920, 1080)
	OSState.discard_save()
	OSState.session_ready = false
	OSState.enter_game_mode("normal")
	main = load("res://src/main.tscn").instantiate()
	add_child(main)
	await _settle(14)
	# The induction tour floats over every other surface; screenshots show the
	# surfaces themselves.
	main.induction.visible = false
	OSState.dismiss_induction()
	await _settle(2)
	for stale in main.windows.get_windows():
		main.windows.close(stale)
	await _settle(2)
	await _shot("01-desktop")
	main._set_start(true)
	await _settle(4)
	await _shot("02-start-pinned")
	main.search_box.text = "task"
	main._on_search_changed("task")
	await _settle(4)
	await _shot("02b-start-search")
	main.search_box.text = ""
	main._on_search_changed("")
	main._start_mode = "all"
	main._all_apps = true
	main._fill_start_body()
	await _settle(4)
	await _shot("03-start-all-apps")
	main._set_start(false)
	await _settle(2)
	main._set_quick(true)
	await _settle(4)
	await _shot("04-quick-settings")
	main._set_quick(false)
	await _settle(2)
	OSState.push_notification("Rule test", "A test notification for the capture sheet.", "SOC")
	main._toggle_notifications()
	await _settle(4)
	await _shot("05-notifications")
	main._toggle_notifications()
	main.task_view.show_view()
	await _settle(4)
	await _shot("06-task-view")
	main.task_view.close_view()
	await _settle(2)
	var n := 10
	for id in APPS:
		var win = main.windows.open(String(id))
		if win == null:
			_failed.append(String(id))
			continue
		await _settle(8)
		await _shot("%02d-app-%s" % [n, String(id)])
		n += 1
		main.windows.close(win)
		await _settle(2)
	# A delivered report, so the quality review card is in the sheet.
	OSState._report_submitted = true
	var review_win = main.windows.open("report")
	await _settle(8)
	# The review card sits under the checklist, so the sheet shows the end of
	# the page rather than the top of it.
	for node in review_win.find_children("*", "ScrollContainer", true, false):
		var sc := node as ScrollContainer
		sc.scroll_vertical = int(sc.get_v_scroll_bar().max_value)
	await _settle(4)
	await _shot("41-app-report-review")
	if review_win != null:
		main.windows.close(review_win)
	OSState._report_submitted = false
	await _settle(2)
	# Settings, on its play-mode page.
	var settings_win = main.windows.open("settings")
	await _settle(8)
	await _shot("40-app-settings")
	main.windows.close(settings_win)
	await _settle(2)
	# Learning Mode: a lesson page and its after-action report.
	OSState.enter_game_mode("learning")
	await _settle(6)
	var guide_win = main.windows.open("learning")
	await _settle(10)
	await _shot("50-learning-lesson")
	var guide = null
	for node in guide_win.find_children("*", "", true, false):
		if node is LearningGuideApp:
			guide = node
			break
	var lesson_id := "process_investigation"
	if guide != null:
		guide._on_lesson_pressed(lesson_id)
		await _settle(6)
		await _shot("51-learning-lesson-steps")
		var steps := LearningCatalog.step_count(lesson_id)
		var marks: Array = []
		for i in range(steps):
			marks.append(i)
		OSState.learning["steps"][lesson_id] = marks
		OSState._learning_after_action(lesson_id)
		guide._signature = ""
		guide._rebuild()
		await _settle(6)
		await _shot("52-learning-after-action")
		guide._behind_open = true
		guide._improve_open = true
		guide._signature = ""
		guide._rebuild()
		await _settle(6)
		await _shot("53-learning-after-action-open")
	main.windows.close(guide_win)
	await _settle(2)
	# Icon sheet: every glyph at the sizes the shell actually asks for, so a
	# redraw can be judged instead of guessed.
	await _icon_sheet()
	OSState.enter_game_mode("normal")
	await _settle(4)
	# The card that now ends the day, and the next-day offer on it.
	if main.onboarding_card != null:
		main.onboarding_card.visible = false
	var summary := ShiftSummary.new()
	main.add_child(summary)
	summary.setup()
	await _settle(8)
	await _shot("55-shift-summary")
	summary.queue_free()
	await _settle(2)
	main.lock()
	await _settle(10)
	await _shot("60-lock-screen")
	await _settle(2)
	print("CAPTURE_DONE apps_missing=" + str(_failed))
	get_tree().quit()

func _icon_sheet() -> void:
	var kinds := [
		"folder", "shield", "gear", "monitor", "bin", "terminal", "file",
		"notes", "report", "calendar", "code", "archive", "portal", "image",
		"mail", "browser", "activity", "bug", "hash", "grid", "bell", "user",
		"search", "power", "clock", "wifi", "volume", "battery", "chat", "windows",
	]
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", Ui.box(Color("#0b0e14"), 0))
	panel.z_index = 4000
	main.add_child(panel)
	panel.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var pad := MarginContainer.new()
	for side in ["left", "right", "top", "bottom"]:
		pad.add_theme_constant_override("margin_" + side, 24)
	panel.add_child(pad)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 10)
	pad.add_child(v)
	v.add_child(Ui.label("Icon set · 16 / 20 / 32 / 44 px", 16, Ui.TEXT))
	v.add_child(Ui.dim("Whole-pixel strokes, snapped fills; small sizes drop the details that turn into mud.", 10))
	var grid := GridContainer.new()
	grid.columns = 3
	grid.add_theme_constant_override("h_separation", 26)
	grid.add_theme_constant_override("v_separation", 8)
	v.add_child(grid)
	var tint := Color("#8b9dff")
	for kind in kinds:
		var cell := HBoxContainer.new()
		cell.add_theme_constant_override("separation", 10)
		cell.custom_minimum_size = Vector2(0, 46)
		for px in [16, 20, 32, 44]:
			var box := VBoxContainer.new()
			box.custom_minimum_size = Vector2(48, 0)
			box.alignment = BoxContainer.ALIGNMENT_CENTER
			var ic := UiIcon.new(String(kind), int(px), tint)
			ic.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
			box.add_child(ic)
			box.add_child(Ui.label(String(kind) if px == 16 else "", 7, Ui.TEXT_FAINT))
			cell.add_child(box)
		grid.add_child(cell)
	await _settle(6)
	await _shot("70-icon-sheet")
	panel.queue_free()
	await _settle(2)

func _settle(frames: int) -> void:
	for i in range(frames):
		await get_tree().process_frame

func _shot(name: String) -> void:
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	if img == null:
		print("CAPTURE_FAIL " + name)
		return
	var path := ProjectSettings.globalize_path(OUT + "/" + name + ".png")
	var err := img.save_png(path)
	print(("CAPTURE %s %s" % ["ok" if err == OK else "error " + str(err), path]))
