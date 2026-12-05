class_name CenteredWidth
extends MarginContainer

# Caps a form/page column at a readable width and centres it, so a maximized
# window keeps a sensible line length instead of stretching edge to edge.
var cap := 960.0

func setup(max_width: float) -> void:
	cap = max_width
	resized.connect(_apply)
	_apply()

func _notification(what: int) -> void:
	if what == NOTIFICATION_RESIZED:
		_apply()

func _apply() -> void:
	var side := maxi(0, int((size.x - cap) * 0.5))
	add_theme_constant_override("margin_left", side)
	add_theme_constant_override("margin_right", side)
