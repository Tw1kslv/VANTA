class_name MailboxStore
extends RefCounted
## Owns the mailbox rules and OAuth consents a pack seeds and the Mail app
## edits. The behaviour that removes a rule stays in OSState, because it logs an
## event and credits an objective; the rows and their save slice live here.

var rules: Array = []
var consents: Array = []
var address := ""
var ready := false

func reset() -> void:
	rules = []
	consents = []
	address = ""
	ready = false

func save_slice() -> Dictionary:
	return {
		"mailbox": {
			"address": address,
			"rules": rules.duplicate(true),
			"consents": consents.duplicate(true),
			"ready": ready,
		},
	}

func apply_slice(data: Dictionary) -> void:
	var mailbox_data = data.get("mailbox")
	if typeof(mailbox_data) != TYPE_DICTIONARY or (mailbox_data as Dictionary).is_empty():
		return
	var saved: Dictionary = mailbox_data
	address = String(saved.get("address", ""))
	if typeof(saved.get("rules")) == TYPE_ARRAY:
		rules = (saved["rules"] as Array).duplicate(true)
	if typeof(saved.get("consents")) == TYPE_ARRAY:
		consents = (saved["consents"] as Array).duplicate(true)
	# The saved lists are the live ones; do not seed them again from the pack.
	ready = bool(saved.get("ready", true))
