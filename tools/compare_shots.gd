extends Node

# Compares the live capture sheet against the committed baseline. This is the
# only way the headless agent can prove a layout change: the harness proves
# behaviour, not pixels.
#
#   tools/screenshot_diff.sh
#
# A missing baseline directory is not a failure: it means no baseline has been
# recorded yet. A missing live capture is a failure, because the capture sheet
# is supposed to be complete.

const BASE := "res://screenshots/baseline"
const LIVE := "res://screenshots/live"
# Mean absolute difference per sampled byte, 0-255. Small enough to catch a
# moved card, large enough to ignore font rasterisation noise.
const TOLERANCE := 3.0

var fails := 0

func _ready() -> void:
	var dir := DirAccess.open(BASE)
	if dir == null:
		print("SHOT_DIFF_FAILS=0 (no baseline recorded)")
		get_tree().quit(0)
		return
	var names: Array = []
	for name in dir.get_files():
		if String(name).ends_with(".png"):
			names.append(String(name))
	names.sort()
	if names.is_empty():
		print("SHOT_DIFF_FAILS=0 (no baseline recorded)")
		get_tree().quit(0)
		return
	for name in names:
		_compare(String(name))
	print("SHOT_DIFF_FAILS=%d" % fails)
	get_tree().quit(0 if fails == 0 else 1)

func _compare(name: String) -> void:
	var base_path := BASE + "/" + name
	var live_path := LIVE + "/" + name
	if not FileAccess.file_exists(live_path):
		print("FAIL missing live capture: " + name)
		fails += 1
		return
	var a := Image.load_from_file(ProjectSettings.globalize_path(base_path))
	var b := Image.load_from_file(ProjectSettings.globalize_path(live_path))
	if a == null or b == null:
		print("FAIL unreadable image: " + name)
		fails += 1
		return
	if a.get_size() != b.get_size():
		print("FAIL size changed: %s %s -> %s" % [name, str(a.get_size()), str(b.get_size())])
		fails += 1
		return
	a.convert(Image.FORMAT_RGB8)
	b.convert(Image.FORMAT_RGB8)
	var da := a.get_data()
	var db := b.get_data()
	var total := 0.0
	var count := 0
	# Every 16th byte is enough to catch a moved card and cheap enough to run
	# over the whole sheet in a few seconds.
	for i in range(0, mini(da.size(), db.size()), 16):
		total += absf(float(da[i]) - float(db[i]))
		count += 1
	var mean := total / float(maxi(1, count))
	print("SHOT %s mean=%.2f" % [name, mean])
	if mean > TOLERANCE:
		print("FAIL pixels moved: %s mean=%.2f > %.2f" % [name, mean, TOLERANCE])
		fails += 1
