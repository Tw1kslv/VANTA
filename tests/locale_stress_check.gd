extends Node

# Pseudo-locale stress check. The shipping build only reads English, so no one
# sees what a longer translation does to the layout. This scene swaps in
# content/strings.xx.json (every value padded), builds the real shell and every
# app, and fails when a label that cannot wrap or trim is wider than the space
# it was given.
#
#   godot --headless --path . res://tests/locale_stress_check.tscn

const APPS := [
	"casefile", "explorer", "settings", "report", "taskboard", "netscan", "terminal",
	"soc", "career", "mail", "logs", "vulnscan", "hashes", "cloud",
]

var fails := 0

func _check(ok: bool, label: String) -> void:
	if not ok:
		fails += 1
		print("FAIL " + label)

func _settle(frames: int) -> void:
	for i in range(frames):
		await get_tree().process_frame

func _ready() -> void:
	OSState.discard_save()
	OSState.session_ready = false
	Loc.set_locale("xx")
	var main = load("res://src/main.tscn").instantiate()
	add_child(main)
	await _settle(4)
	main.induction.visible = false
	OSState.dismiss_induction()
	await _settle(2)
	_audit(main, "shell")
	for id in APPS:
		if not OSState.can_launch_app(String(id)):
			continue
		var win = main.windows.open(String(id))
		if win == null:
			_check(false, "opens in the pseudo-locale: " + String(id))
			continue
		await _settle(4)
		_audit(win, String(id))
		main.windows.close(win)
		await _settle(2)
	Loc.set_locale("en")
	print("LOCALE_FAILS=%d" % fails)
	get_tree().quit(0 if fails == 0 else 1)

# Only the strict case is checked: a label that cannot wrap, cannot trim and
# has no clip flag. Those are the ones that silently cut a translated word.
func _audit(root: Node, where: String) -> void:
	for node in root.find_children("*", "Label", true, false):
		var label := node as Label
		if label == null or not label.is_visible_in_tree():
			continue
		if label.autowrap_mode != TextServer.AUTOWRAP_OFF:
			continue
		if label.text_overrun_behavior != TextServer.OVERRUN_NO_TRIMMING:
			continue
		if label.clip_text:
			continue
		if label.size.x <= 1.0:
			continue
		var needed := label.get_minimum_size().x
		_check(needed <= label.size.x + 2.0, "%s: '%s' needs %.0f px, has %.0f" % [where, label.text.left(28), needed, label.size.x])
	for node in root.find_children("*", "Button", true, false):
		var button := node as Button
		if button == null or not button.is_visible_in_tree():
			continue
		if button.size.x <= 1.0 or button.text == "":
			continue
		_check(button.get_minimum_size().x <= button.size.x + 2.0, "%s: button '%s' needs %.0f px, has %.0f" % [where, button.text.left(24), button.get_minimum_size().x, button.size.x])
