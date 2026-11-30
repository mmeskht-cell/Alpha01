extends RefCounted
const Policy = preload("res://src/domain/b3_rx2_policy.gd")
const Catalog = preload("res://src/domain/b3_integrated_catalog.gd")
const Rules = preload("res://src/domain/value_rules.gd")
const FAMILIES := ["metal","plastic","paper","fabric","glass"]
static var _rows: Dictionary

static func surface(profile: Dictionary,item_id: String,item: Dictionary) -> Dictionary:
	if not Policy.enabled(profile): return {}
	var current := Catalog.specimen(profile,item_id,item)
	if not current.is_empty() and current.family in FAMILIES:
		return {"family":current.family,"target":current.target,"wear":Catalog.wear(profile,current)}
	if _rows.is_empty():
		var parser := JSON.new()
		if parser.parse(FileAccess.get_file_as_string(Policy.SURFACES))!=OK or not parser.data is Dictionary: return {}
		if parser.data.get("version")!=1 or not parser.data.get("specimens") is Dictionary: return {}
		_rows = parser.data.specimens
	var row: Array = _rows.get(item_id,[])
	if row.size()!=5 or row[0]!=item.get("def_id") or row[4]!=item.get("provenance_id") or row[1] not in FAMILIES: return {}
	if not Rules.identifier(row[2]) or not Rules.integer(row[3],0,100): return {}
	return {"family":row[1],"target":row[2],"wear":int(row[3])}

static func readings(details: Dictionary) -> Dictionary:
	if details.is_empty(): return {}
	return {"material_detail":{"value":"texture","side":"front"},
		"wear_detail":{"value":details.wear,"side":"front"}}

## A repair may update functionality while leaving the original exterior.
## A composition change invalidates exterior observations of that assembly.
static func current(slot: String,fact: Dictionary,item: Dictionary) -> bool:
	if fact.get("kind")!="fact" or fact.get("slot")!=slot: return false
	var old: Dictionary = fact.get("version",{})
	var live: Dictionary = item.get("field_versions",{})
	if slot=="identity": return str(fact.value)==str(item.def_id)
	var axis := "functional" if slot in ["function_detail","condition_detail"] else "composition"
	return old.has(axis) and live.has(axis) and old[axis]==live[axis]

static func function_supported(profile: Dictionary,item_id: String,item: Dictionary) -> bool:
	return not surface(profile,item_id,item).is_empty() and item.get("def_id") in [
		"demo_electronics","demo_service_10","demo_service_5","f3_module_a","f3_module_b",
	]
