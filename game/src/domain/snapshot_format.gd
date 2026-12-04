extends RefCounted
const Rules = preload("res://src/domain/value_rules.gd")
const SCHEMA_VERSION: int = 3
const CONTENT_VERSION: String = "0.1.0"
## No gameplay byte quota. Physical disk and memory still constrain I/O.
const HAS_FIXED_BYTE_LIMIT: bool = false

static func encode(state: Dictionary, slot: String) -> String:
	var payload: String = Rules.canonical(state)
	return JSON.stringify({"schema_version": SCHEMA_VERSION, "content_version": CONTENT_VERSION, "slot_id": slot, "revision": state.revision, "payload": payload, "checksum": payload.sha256_text()})

static func encoded_size(state: Dictionary) -> int:
	# Worst permitted slot name, measured after JSON escaping and UTF-8 encoding.
	return encode(state, "s".repeat(64)).to_utf8_buffer().size()

static func capacity(state: Dictionary) -> Dictionary:
	var used: int = encoded_size(state)
	return {"bytes": used, "limit_bytes": null, "remaining_bytes": null, "warning": false, "fits": true, "limited": HAS_FIXED_BYTE_LIMIT}

## Compatibility query only: size is no longer a validity condition.
static func fits(_state: Dictionary) -> bool:
	return true
