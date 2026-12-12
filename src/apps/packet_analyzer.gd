class_name PacketAnalyzerApp
extends Control

const BG := Color("#0d1017")
const LINE := Color("#2b3140")
const DIM := Color("#a6adbb")

var _filter := ""
var _selected_no := 1
# Set when the window was opened from a .pcap file: the header then names the
# capture instead of claiming to be live.
var capture_path := ""
# An indicator picked in SOC Sentinel arrives as a starting filter.
var initial_filter := ""

func _ready() -> void:
	OSState._build_cyber()
	if initial_filter != "":
		_filter = initial_filter
	_build()

func _packets() -> Array:
	return OSState.packets_matching(_filter)

func _build() -> void:
	for c in get_children():
		remove_child(c)
		c.queue_free()
	var packets := _packets()
	if not _has_packet(packets, _selected_no):
		_selected_no = int(packets[0]["no"]) if not packets.is_empty() else 0
	var bg := ColorRect.new()
	bg.color = BG
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(bg)
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var root := VBoxContainer.new()
	add_child(root)
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.add_theme_constant_override("separation", 0)
	var subtitle := "VANTA PacketScope · live capture on Ethernet"
	if capture_path != "":
		subtitle = "VANTA PacketScope · " + capture_path.get_file() + " · " + str(OSState.packet_capture.size()) + " packets"
	root.add_child(CyberUi.header("Packet Analyzer", subtitle, "activity", Ui.OK))
	var pad := MarginContainer.new()
	pad.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	pad.size_flags_vertical = Control.SIZE_EXPAND_FILL
	pad.add_theme_constant_override("margin_left", 14)
	pad.add_theme_constant_override("margin_right", 14)
	pad.add_theme_constant_override("margin_top", 12)
	pad.add_theme_constant_override("margin_bottom", 12)
	root.add_child(pad)
	var v := VBoxContainer.new()
	v.size_flags_vertical = Control.SIZE_EXPAND_FILL
	v.add_theme_constant_override("separation", 10)
	pad.add_child(v)
	v.add_child(_toolbar(packets.size()))
	v.add_child(_table_card(packets))
	v.add_child(_detail_card())

func _has_packet(packets: Array, no: int) -> bool:
	for p in packets:
		if int(p["no"]) == no:
			return true
	return false

func _toolbar(shown: int) -> Control:
	var p := CyberUi.card(LINE)
	var v := CyberUi.inner(p, 12)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	v.add_child(row)
	var field := LineEdit.new()
	field.text = _filter
	field.placeholder_text = "Filter packets (e.g. 10.20.4.31 8080, dns, syn)"
	field.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	field.custom_minimum_size = Vector2(0, 30)
	field.add_theme_font_override("font", Ui.mono())
	field.add_theme_font_size_override("font_size", 11)
	field.add_theme_color_override("font_color", Ui.TEXT)
	field.add_theme_color_override("caret_color", Ui.ACCENT)
	field.add_theme_stylebox_override("normal", Ui.box(Color(1, 1, 1, 0.05), 6, Color(1, 1, 1, 0.09)))
	field.add_theme_stylebox_override("focus", Ui.box(Color(1, 1, 1, 0.07), 6, Ui.ACCENT))
	field.text_submitted.connect(_apply_filter)
	row.add_child(field)
	var apply := CyberUi.action_button("Apply", Ui.ACCENT)
	apply.pressed.connect(_apply_from.bind(field))
	row.add_child(apply)
	var reset := Ui.flat_button("Reset", 11)
	reset.pressed.connect(_reset_from.bind(field))
	row.add_child(reset)
	var count := Ui.label("%d of %d packets" % [shown, OSState.packet_capture.size()], 10, DIM)
	row.add_child(count)
	return p

func _apply_from(field: LineEdit) -> void:
	_apply_filter(field.text)

func _reset_from(field: LineEdit) -> void:
	field.text = ""
	_reset_filter()

func _reset_filter() -> void:
	_filter = ""
	_build()

func _apply_filter(text: String) -> void:
	_filter = text.strip_edges()
	if _filter != "":
		OSState.collect_evidence("t5", 2, "packet", "Filtered capture: " + _filter, "Packet stream narrowed to \"" + _filter + "\".", "Packet Analyzer")
	_build()

func _table_card(packets: Array) -> Control:
	var p := CyberUi.card(LINE)
	p.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var v := CyberUi.inner(p, 12)
	v.add_child(_table_header())
	for packet in packets:
		v.add_child(_packet_row(packet))
	if packets.is_empty():
		v.add_child(Ui.label("No packets match the current display filter.", 10, DIM))
	var fill := Control.new()
	fill.size_flags_vertical = Control.SIZE_EXPAND_FILL
	fill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_child(fill)
	return p

func _table_header() -> Control:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	row.add_child(CyberUi.table_label("No.", 40, 9, DIM))
	row.add_child(CyberUi.table_label("TIME", 78, 9, DIM))
	row.add_child(CyberUi.table_label("SOURCE", 124, 9, DIM))
	row.add_child(CyberUi.table_label("DESTINATION", 124, 9, DIM))
	row.add_child(CyberUi.table_label("PROTO", 64, 9, DIM))
	row.add_child(CyberUi.table_label("LEN", 48, 9, DIM))
	row.add_child(CyberUi.table_label("INFO", 0, 9, DIM))
	return row

func _packet_row(packet: Dictionary) -> Button:
	var no := int(packet["no"])
	var b := CyberUi.selected_row_button(28) if no == _selected_no else CyberUi.row_button(28)
	var row := CyberUi.row_content(b)
	row.add_child(CyberUi.table_label(str(no), 40, 10, DIM))
	row.add_child(CyberUi.table_label(String(packet["time"]), 78, 10, DIM))
	row.add_child(CyberUi.table_label(String(packet["src"]), 124, 10, Ui.TEXT))
	row.add_child(CyberUi.table_label(String(packet["dst"]), 124, 10, Ui.TEXT))
	var proto := String(packet["protocol"])
	var color := Ui.OK
	if proto == "TCP":
		color = Ui.ACCENT
	elif proto == "ICMP" or proto == "ARP":
		color = Color("#f7ce63")
	row.add_child(CyberUi.table_label(proto, 64, 10, color))
	row.add_child(CyberUi.table_label(str(int(packet["length"])), 48, 10, DIM))
	row.add_child(CyberUi.table_label(String(packet["info"]), 0, 10, Ui.TEXT))
	b.pressed.connect(_pick_packet.bind(no))
	return b

func _pick_packet(no: int) -> void:
	_selected_no = no
	_build()

func _selected_packet() -> Dictionary:
	for p in OSState.packet_capture:
		if int(p["no"]) == _selected_no:
			return p
	return {}

func _detail_card() -> Control:
	var p := CyberUi.card(LINE)
	p.custom_minimum_size = Vector2(0, 168)
	var v := CyberUi.inner(p, 14)
	var packet := _selected_packet()
	if packet.is_empty():
		v.add_child(Ui.label("Select a packet to decode it.", 11, DIM))
		return p
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 8)
	v.add_child(head)
	var title := Ui.label("Frame " + str(int(packet["no"])) + " decode", 12, Ui.TEXT)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(title)
	head.add_child(Ui.pill(String(packet["protocol"]), Ui.ACCENT))
	head.add_child(Ui.pill(str(int(packet["length"])) + " bytes", DIM))
	var transport := "TCP"
	if String(packet["protocol"]) == "DNS":
		transport = "UDP"
	elif String(packet["protocol"]) == "ICMP":
		transport = "ICMP"
	elif String(packet["protocol"]) == "ARP":
		transport = "ARP"
	var lines := [
		"Frame %d: %d bytes on wire" % [int(packet["no"]), int(packet["length"])],
		"Ethernet II, Src: %s, Dst: %s" % [String(packet["src_mac"]), String(packet["dst_mac"])],
		"Internet Protocol Version 4, Src: %s, Dst: %s" % [String(packet["src"]), String(packet["dst"])],
		"    Time to live: %d" % int(packet["ttl"]),
	]
	if transport == "TCP":
		lines.append("Transmission Control Protocol, Src Port: %d, Dst Port: %d, Flags: %s" % [int(packet["src_port"]), int(packet["dst_port"]), String(packet["flags"])])
		lines.append("    " + String(packet["info"]))
	elif transport == "UDP":
		lines.append("User Datagram Protocol, Src Port: %d, Dst Port: %d" % [int(packet["src_port"]), int(packet["dst_port"])])
		lines.append("    " + String(packet["info"]))
	else:
		lines.append(transport + "   " + String(packet["info"]))
	for line in lines:
		var l := CyberUi.mono_label(String(line), 10, Ui.TEXT)
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		v.add_child(l)
	var fill := Control.new()
	fill.size_flags_vertical = Control.SIZE_EXPAND_FILL
	fill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_child(fill)
	return p
