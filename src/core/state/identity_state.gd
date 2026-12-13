class_name IdentityState
extends RefCounted

# Account shape. The accounts list stays in OSState; a seed row is built here so
# every local, remote and sandbox account carries the same fields.

static func account_seed(account_name: String, full: String, kind: String, enabled: bool, description: String, last: String, age: int, password: String, expires: int) -> Dictionary:
	return {
		"name": account_name, "full": full, "type": kind, "enabled": enabled,
		"description": description, "last": last, "password_age": age,
		"password": password, "expires_days": expires, "failed": 0,
		"locked_until": 0, "must_change": false,
	}
