class_name FilesystemState
extends RefCounted

# Path rules used by the file tree, the shell and the dialogs. The tree itself
# stays in OSState: only the text arithmetic moved here.

static func parent_path(path: String) -> String:
	var trimmed := path.trim_suffix("/")
	var idx := trimmed.rfind("/")
	if idx <= 0:
		return "/"
	return trimmed.substr(0, idx)

# A child's path from its parent's path and name, with one separator.
static func child_path(parent: String, child_name: String) -> String:
	var base := parent if parent != "/" else ""
	return base + "/" + child_name
