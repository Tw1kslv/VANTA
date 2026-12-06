class_name LockScreen
extends Control

signal unlocked

const WEEKDAYS := ["Sunday", "Monday", "Tuesday", "Wednesday", "Thursday", "Friday", "Saturday"]
const MONTHS := ["January", "February", "March", "April", "May", "June", "July", "August", "September", "October", "November", "December"]

var _end_of_shift := false
var _clock: Label
var _date: Label
var _meta: Label
var _hint: Label
var _entry: LineEdit
var _timer: Timer
var _attempts := 0

func setup(end_of_shift: bool) -> void:
	_end_of_shift = end_of_shift
	add_to_group("lock_screen")
	mouse_filter = Control.MOUSE_FILTER_STOP
	z_index = 512
	var bg := TextureRect.new()
	bg.texture = Ui.wallpaper()
	bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	bg.stretch_mode = TextureRect.STRETCH_SCALE
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(bg)
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var shade := ColorRect.new()
	shade.color = Color(0.024, 0.027, 0.034, 0.72)
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(shade)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var margin := MarginContainer.new()
	add_child(margin)
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	margin.add_theme_constant_override("margin_left", 120)
	margin.add_theme_constant_override("margin_right", 120)
	margin.add_theme_constant_override("margin_top", 88)
	margin.add_theme_constant_override("margin_bottom", 72)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 4)
	margin.add_child(v)
	# VANTA's own sign-in mark, so the lock screen belongs to this OS.
	var brand := HBoxContainer.new()
	brand.add_theme_constant_override("separation", 10)
	brand.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_child(brand)
	brand.add_child(UiIcon.new("windows", 26, Ui.ACCENT))
	var brand_text := VBoxContainer.new()
	brand_text.add_theme_constant_override("separation", -4)
	brand_text.mouse_filter = Control.MOUSE_FILTER_IGNORE
	brand.add_child(brand_text)
	brand_text.add_child(Ui.label("VANTA", 22, Ui.TEXT))
	var brand_sub := Ui.label(OSState.os_name + " · " + OSState.os_build, 10, Ui.TEXT_FAINT)
	brand_sub.mouse_filter = Control.MOUSE_FILTER_IGNORE
	brand_text.add_child(brand_sub)
	v.add_child(Ui.gap(18))
	_date = Ui.label("", 18, Ui.TEXT_DIM)
	v.add_child(_date)
	_clock = Ui.label("", 110, Ui.TEXT)
	v.add_child(_clock)
	_meta = Ui.label("", 13, Ui.TEXT_DIM)
	v.add_child(_meta)
	var fill := Control.new()
	fill.size_flags_vertical = Control.SIZE_EXPAND_FILL
	fill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_child(fill)
	var foot := HBoxContainer.new()
	foot.add_theme_constant_override("separation", 12)
	foot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_child(foot)
	foot.add_child(UiIcon.new("user", 42, Ui.ACCENT))
	var who := VBoxContainer.new()
	who.add_theme_constant_override("separation", -2)
	who.mouse_filter = Control.MOUSE_FILTER_IGNORE
	foot.add_child(who)
	who.add_child(Ui.label(OSState.session_account_full(), 14, Ui.TEXT))
	who.add_child(Ui.label(OSState.session_user() + " · " + OSState.machine_name + " · " + OSState.domain, 11, Ui.TEXT_FAINT))
	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	spacer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	foot.add_child(spacer)
	_hint = Ui.label("", 11, Ui.TEXT_DIM)
	_hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_hint.custom_minimum_size = Vector2(380, 0)
	_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	foot.add_child(_hint)
	var signin := HBoxContainer.new()
	signin.add_theme_constant_override("separation", 10)
	v.add_child(signin)
	_entry = LineEdit.new()
	_entry.secret = true
	_entry.placeholder_text = "Password for " + OSState.session_user()
	_entry.custom_minimum_size = Vector2(320, 36)
	_entry.add_theme_font_size_override("font_size", 13)
	_entry.add_theme_stylebox_override("normal", Ui.box(Color(1, 1, 1, 0.08), 7, Color(1, 1, 1, 0.16)))
	_entry.add_theme_stylebox_override("focus", Ui.box(Color(1, 1, 1, 0.12), 7, Ui.ACCENT))
	_entry.text_submitted.connect(func(_text: String) -> void: _attempt())
	signin.add_child(_entry)
	var button := Button.new()
	button.text = "Sign in"
	button.custom_minimum_size = Vector2(118, 36)
	button.add_theme_font_size_override("font_size", 13)
	button.add_theme_stylebox_override("normal", Ui.box(Color(Ui.ACCENT.r, Ui.ACCENT.g, Ui.ACCENT.b, 0.22), 7, Color(Ui.ACCENT.r, Ui.ACCENT.g, Ui.ACCENT.b, 0.5)))
	button.add_theme_stylebox_override("hover", Ui.box(Color(Ui.ACCENT.r, Ui.ACCENT.g, Ui.ACCENT.b, 0.32), 7, Ui.ACCENT))
	button.add_theme_stylebox_override("pressed", Ui.box(Color(Ui.ACCENT.r, Ui.ACCENT.g, Ui.ACCENT.b, 0.42), 7, Ui.ACCENT))
	button.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	button.pressed.connect(_attempt)
	signin.add_child(button)
	_entry.grab_focus.call_deferred()
	_timer = Timer.new()
	_timer.wait_time = 1.0
	_timer.autostart = true
	_timer.timeout.connect(_tick)
	add_child(_timer)
	_tick()

func finish_shift() -> void:
	_end_of_shift = true
	_tick()

func _tick() -> void:
	if _clock == null:
		return
	_clock.text = OSState.shift_clock_text()
	var now := OSState.sim_datetime()
	var weekday: int = clampi(int(now["weekday"]), 0, 6)
	var month: int = clampi(int(now["month"]) - 1, 0, 11)
	_date.text = "%s, %s %d" % [String(WEEKDAYS[weekday]), String(MONTHS[month]), int(now["day"])]
	var over := _end_of_shift or OSState.shift_over()
	if over:
		_meta.text = "Day %d · end of shift" % OSState.shift_day
		_meta.add_theme_color_override("font_color", Ui.DANGER)
		if _attempts == 0:
			_hint.text = "Sign in to continue"
	else:
		_meta.text = "Day %d · shift ends in %s" % [OSState.shift_day, OSState.shift_remaining_text()]
		_meta.add_theme_color_override("font_color", Ui.WARN if OSState.shift_remaining_minutes() <= 60 else Ui.TEXT_DIM)
		if _attempts == 0:
			_hint.text = "Sign in to unlock this workstation"

# The lock screen checks the account's password. Wrong answers count against
# the same lockout policy as every other sign-in.
func _attempt() -> void:
	if _entry == null or not is_instance_valid(_entry):
		return
	var result := OSState.attempt_logon(OSState.session_user(), _entry.text, "Console")
	if bool(result.get("ok", false)):
		_unlock()
		return
	_attempts += 1
	var reason := String(result.get("reason", "Sign-in failed."))
	if _attempts >= 2 and OSState.is_learning():
		reason += " " + _learning_hint()
	_hint.text = reason
	_hint.add_theme_color_override("font_color", Ui.DANGER)
	_entry.clear()
	_entry.grab_focus()

# Learning Mode explains how to find the password without printing it: a hint
# that hands over the answer teaches the wrong habit, and Normal Mode gets no
# hint at all.
func _learning_hint() -> String:
	var account := OSState.account_by_name(OSState.session_user())
	if String(account.get("password", "")) == OSState.DEFAULT_PASSWORD:
		return "Hint: default VANTA accounts use the product name, a # and the build year."
	return "Hint: this account's password follows the onboarding pattern: a word, a symbol and a four-digit year."

func _unhandled_input(event: InputEvent) -> void:
	if _end_of_shift and event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_ESCAPE:
		_unlock()
		get_viewport().set_input_as_handled()

func _unlock() -> void:
	unlocked.emit()
