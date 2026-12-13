class_name NetworkState
extends RefCounted

# Address rules, not session state. OSState keeps the interfaces, routes and
# hosts; these functions only answer questions about text. Keeping them here
# means the same answer is used by the terminal, the map and the validator.

static func valid_ipv4(text: String) -> bool:
	var parts := text.strip_edges().split(".", false)
	if parts.size() != 4:
		return false
	for part in parts:
		var piece := String(part)
		if not piece.is_valid_int():
			return false
		var value := int(piece)
		if value < 0 or value > 255:
			return false
	return true

static func valid_mask(text: String) -> bool:
	return text in ["255.0.0.0", "255.255.0.0", "255.255.255.0", "255.255.255.128", "255.255.255.192"]

static func valid_dns(text: String) -> bool:
	for part in text.split(",", false):
		if not valid_ipv4(String(part)):
			return false
	return text.strip_edges() != ""

static func ip_in_cidr(ip: String, cidr: String) -> bool:
	var parts := cidr.split("/")
	var base := parts[0].strip_edges()
	var bits := int(parts[1]) if parts.size() > 1 else 32
	var a := ip.split(".")
	var b := base.split(".")
	if a.size() != 4 or b.size() != 4:
		return false
	var ip_num := 0
	var base_num := 0
	for i in range(4):
		ip_num = ip_num * 256 + int(a[i])
		base_num = base_num * 256 + int(b[i])
	var mask := 0 if bits <= 0 else (0xFFFFFFFF << (32 - bits)) & 0xFFFFFFFF
	return (ip_num & mask) == (base_num & mask)
