class_name CalculatorApp
extends Control

const BG := Color("#0d1017")
const LINE := Color("#2b3140")
const DIM := Color("#a6adbb")

const KEYS := [
	["C", "⌫", "%", "√"],
	["7", "8", "9", "÷"],
	["4", "5", "6", "×"],
	["1", "2", "3", "−"],
	["0", ".", "^", "+"],
	["(", ")", "ln", "abs"],
]

const FUNCS := ["sqrt", "abs", "round", "floor", "ceil", "ln", "log", "sin", "cos", "tan"]

var _display: LineEdit
var _result: Label
var _history: VBoxContainer

func _ready() -> void:
	var bg := ColorRect.new()
	bg.color = BG
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(bg)
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var root := VBoxContainer.new()
	add_child(root)
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.add_theme_constant_override("separation", 0)
	root.add_child(CyberUi.header("Calculator", "VANTA Calc · arithmetic, powers and roots", "calc", Color("#aeb5c6")))
	# Keep the keypad a sensible width: stretched across a maximized window the
	# keys become metre-wide bars. The cap adapts down to a narrow window so the
	# keypad never overflows.
	var center := CenteredWidth.new()
	center.setup(560.0)
	center.size_flags_vertical = Control.SIZE_EXPAND_FILL
	root.add_child(center)
	var pad := MarginContainer.new()
	pad.add_theme_constant_override("margin_left", 14)
	pad.add_theme_constant_override("margin_right", 14)
	pad.add_theme_constant_override("margin_top", 12)
	pad.add_theme_constant_override("margin_bottom", 12)
	center.add_child(pad)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 10)
	pad.add_child(v)
	var screen := CyberUi.card(LINE)
	v.add_child(screen)
	var inner := CyberUi.inner(screen, 14)
	_display = LineEdit.new()
	_display.placeholder_text = "0"
	_display.custom_minimum_size = Vector2(0, 42)
	_display.alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_display.add_theme_font_override("font", Ui.mono())
	_display.add_theme_font_size_override("font_size", 24)
	_display.add_theme_color_override("font_color", Ui.TEXT)
	_display.add_theme_color_override("caret_color", Ui.ACCENT)
	_display.add_theme_stylebox_override("normal", Ui.box(Color(1, 1, 1, 0.05), 8, Color(1, 1, 1, 0.09)))
	_display.add_theme_stylebox_override("focus", Ui.box(Color(1, 1, 1, 0.07), 8, Ui.ACCENT))
	_display.text_changed.connect(_on_typed)
	_display.text_submitted.connect(_on_submitted)
	inner.add_child(_display)
	_result = Ui.label("", 13, Ui.ACCENT)
	_result.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	inner.add_child(_result)
	var grid := GridContainer.new()
	grid.columns = 4
	grid.add_theme_constant_override("h_separation", 6)
	grid.add_theme_constant_override("v_separation", 6)
	v.add_child(grid)
	for row in KEYS:
		for label in row:
			grid.add_child(_key(String(label)))
	var equals := CyberUi.action_button("=", Color("#aeb5c6"))
	equals.custom_minimum_size = Vector2(0, 34)
	equals.pressed.connect(_on_key.bind("="))
	v.add_child(equals)
	var hist := CyberUi.card(LINE)
	v.add_child(hist)
	var hv := CyberUi.inner(hist, 14)
	var hrow := HBoxContainer.new()
	hrow.add_theme_constant_override("separation", 8)
	hv.add_child(hrow)
	var title := Ui.label("Recent calculations", 11, Ui.TEXT_FAINT)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hrow.add_child(title)
	var clear := Ui.flat_button("Clear", 11)
	clear.pressed.connect(_on_clear_history)
	hrow.add_child(clear)
	_history = VBoxContainer.new()
	_history.add_theme_constant_override("separation", 2)
	hv.add_child(_history)
	_on_typed("")
	_refresh_history()

func _key(label: String) -> Button:
	var b := Button.new()
	b.text = label
	b.focus_mode = Control.FOCUS_NONE
	b.custom_minimum_size = Vector2(44, 40)
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	# ⌫ and √ are missing from most monospace faces, so those two keys use
	# the UI font instead of drawing a fallback box.
	if label == "⌫" or label == "√":
		b.add_theme_font_override("font", Ui.font())
		b.add_theme_font_size_override("font_size", 15)
	else:
		b.add_theme_font_override("font", Ui.mono())
		b.add_theme_font_size_override("font_size", 16)
	var tint := Ui.TEXT
	if not label.is_valid_int() and label != ".":
		tint = Ui.ACCENT if label == "=" else Color("#aeb5c6")
	b.add_theme_color_override("font_color", tint)
	b.add_theme_color_override("font_hover_color", Ui.TEXT)
	b.add_theme_stylebox_override("normal", Ui.box(Color(1, 1, 1, 0.05), 8, Color(1, 1, 1, 0.08)))
	b.add_theme_stylebox_override("hover", Ui.box(Color(1, 1, 1, 0.1), 8))
	b.add_theme_stylebox_override("pressed", Ui.box(Color(1, 1, 1, 0.16), 8))
	b.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	b.pressed.connect(_on_key.bind(label))
	return b

func _on_key(label: String) -> void:
	match label:
		"C":
			_display.text = ""
		"⌫":
			var text := _display.text
			if text.length() > 0:
				_display.text = text.substr(0, text.length() - 1)
		"=":
			_compute()
		"√":
			_display.text += "sqrt("
		"ln", "abs":
			_display.text += label + "("
		"×":
			_display.text += "*"
		"÷":
			_display.text += "/"
		"−":
			_display.text += "-"
		_:
			_display.text += label
	_display.caret_column = _display.text.length()
	_on_typed(_display.text)

func _on_typed(_text: String) -> void:
	var outcome := _evaluate(_display.text)
	if _display.text.strip_edges() == "":
		_result.text = ""
	elif bool(outcome[0]):
		_result.text = "= " + String(outcome[1])
	else:
		_result.text = String(outcome[1])

func _on_submitted(_text: String) -> void:
	_compute()

func _compute() -> void:
	var outcome := _evaluate(_display.text)
	if not bool(outcome[0]):
		_result.text = String(outcome[1])
		return
	var line := _display.text.strip_edges() + "  =  " + String(outcome[1])
	_result.text = "= " + String(outcome[1])
	OSState.calc_history.push_front(line)
	while OSState.calc_history.size() > 12:
		OSState.calc_history.pop_back()
	OSState.save_if_changed()
	_refresh_history()

func _on_clear_history() -> void:
	OSState.calc_history = []
	OSState.save_if_changed()
	_refresh_history()

func _refresh_history() -> void:
	for c in _history.get_children():
		_history.remove_child(c)
		c.queue_free()
	if OSState.calc_history.is_empty():
		_history.add_child(Ui.label("Nothing calculated yet.", 10, DIM))
		return
	for entry in OSState.calc_history:
		var text := String(entry)
		var b := CyberUi.row_button(24)
		var row := CyberUi.row_content(b)
		var eq := text.find("  =  ")
		var expr := text if eq < 0 else text.substr(0, eq)
		var value := "" if eq < 0 else text.substr(eq + 5)
		var l := CyberUi.mono_label(expr, 11, Ui.TEXT_DIM)
		l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(l)
		row.add_child(CyberUi.mono_label(value, 11, Ui.ACCENT))
		b.pressed.connect(_reuse.bind(expr))
		_history.add_child(b)

func _reuse(expr: String) -> void:
	_display.text = expr
	_display.caret_column = expr.length()
	_on_typed(expr)

static func evaluate(expr: String) -> Array:
	return _evaluate(expr)

static func _evaluate(expr: String) -> Array:
	var tokens := _tokenize(expr)
	if tokens.is_empty():
		return [true, ""] if expr.strip_edges() == "" else [false, "Nothing to calculate"]
	var rpn: Array = []
	var ops: Array = []
	for token in tokens:
		var kind := String(token["kind"])
		if kind == "num":
			rpn.append(token)
		elif kind == "func":
			ops.append(token)
		elif kind == "op":
			while not ops.is_empty():
				var top: Dictionary = ops[ops.size() - 1]
				if String(top["kind"]) != "op":
					break
				var p := _precedence(String(top["value"]))
				var cp := _precedence(String(token["value"]))
				var right := String(token["value"]) == "^" or String(token["value"]) == "neg"
				if p > cp or (p == cp and not right):
					rpn.append(ops.pop_back())
				else:
					break
			ops.append(token)
		elif kind == "lparen":
			ops.append(token)
		elif kind == "rparen":
			var found := false
			while not ops.is_empty():
				var top: Dictionary = ops.pop_back()
				if String(top["kind"]) == "lparen":
					found = true
					break
				rpn.append(top)
			if not found:
				return [false, "Unbalanced brackets"]
			if not ops.is_empty() and String(ops[ops.size() - 1]["kind"]) == "func":
				rpn.append(ops.pop_back())
	while not ops.is_empty():
		var top: Dictionary = ops.pop_back()
		if String(top["kind"]) == "lparen":
			return [false, "Unbalanced brackets"]
		rpn.append(top)
	return _run_rpn(rpn)

static func _precedence(op: String) -> int:
	match op:
		"^":
			return 4
		"neg":
			return 3
		"*", "/", "%":
			return 2
		_:
			return 1

static func _tokenize(expr: String) -> Array:
	var tokens: Array = []
	var i := 0
	var expect_value := true
	var text := expr.replace("×", "*").replace("÷", "/").replace("−", "-")
	while i < text.length():
		var ch := text[i]
		if ch == " ":
			i += 1
			continue
		if ch.is_valid_int() or ch == ".":
			var start := i
			var dots := 0
			while i < text.length() and (text[i].is_valid_int() or text[i] == "."):
				if text[i] == ".":
					dots += 1
				i += 1
			if dots > 1:
				return []
			tokens.append({"kind": "num", "value": float(text.substr(start, i - start))})
			expect_value = false
			continue
		if ch == "(":
			tokens.append({"kind": "lparen"})
			expect_value = true
			i += 1
			continue
		if ch == ")":
			tokens.append({"kind": "rparen"})
			expect_value = false
			i += 1
			continue
		if ch in "+-*/%^":
			if expect_value and ch == "-":
				tokens.append({"kind": "op", "value": "neg"})
				i += 1
				continue
			if expect_value:
				return []
			tokens.append({"kind": "op", "value": ch})
			expect_value = true
			i += 1
			continue
		if ch.is_valid_identifier():
			var start := i
			while i < text.length() and text[i].is_valid_identifier():
				i += 1
			var name := text.substr(start, i - start).to_lower()
			if not FUNCS.has(name):
				return []
			tokens.append({"kind": "func", "value": name})
			expect_value = true
			continue
		return []
	return tokens

static func _run_rpn(rpn: Array) -> Array:
	var stack: Array = []
	for token in rpn:
		var kind := String(token["kind"])
		if kind == "num":
			stack.append(float(token["value"]))
		elif kind == "func":
			if stack.is_empty():
				return [false, "Missing value"]
			var a: float = stack.pop_back()
			stack.append(_apply_func(String(token["value"]), a))
		else:
			var op := String(token["value"])
			if op == "neg":
				if stack.is_empty():
					return [false, "Missing value"]
				stack.append(-float(stack.pop_back()))
				continue
			if stack.size() < 2:
				return [false, "Missing value"]
			var b: float = stack.pop_back()
			var a: float = stack.pop_back()
			stack.append(_apply_op(op, a, b))
	if stack.size() != 1:
		return [false, "Incomplete expression"]
	return [true, _fmt(float(stack[0]))]

static func _apply_op(op: String, a: float, b: float) -> float:
	match op:
		"+":
			return a + b
		"-":
			return a - b
		"*":
			return a * b
		"/":
			return a / b if b != 0.0 else NAN
		"%":
			return fmod(a, b) if b != 0.0 else NAN
		_:
			return pow(a, b)

static func _apply_func(name: String, a: float) -> float:
	match name:
		"sqrt":
			return sqrt(a)
		"abs":
			return absf(a)
		"round":
			return roundf(a)
		"floor":
			return floorf(a)
		"ceil":
			return ceilf(a)
		"ln":
			return log(a) if a > 0.0 else NAN
		"log":
			return log(a) / log(10.0) if a > 0.0 else NAN
		"sin":
			return sin(a)
		"cos":
			return cos(a)
		_:
			return tan(a)

static func _fmt(value: float) -> String:
	if is_nan(value):
		return "Undefined"
	if is_inf(value):
		return "Infinity" if value > 0.0 else "-Infinity"
	if absf(value - roundf(value)) < 0.000000001 and absf(value) < 1e15:
		return str(int(roundf(value)))
	var text := String.num(value, 8)
	while text.ends_with("0"):
		text = text.substr(0, text.length() - 1)
	if text.ends_with("."):
		text = text.substr(0, text.length() - 1)
	return text
