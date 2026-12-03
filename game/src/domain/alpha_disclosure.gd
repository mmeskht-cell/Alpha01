extends RefCounted
## Read and append speech in the existing Alpha visit statement journal.
## A source reading/decision and a public speech are separate receipts.
const MAX_STATEMENTS := 8
const ACTION := "alpha_statement_speak"

static func _key(kind: String,slot: String) -> String:
	return kind+"/"+slot

static func fold(row: Dictionary) -> Dictionary:
	var last := {}
	var active := {}
	var known := {}
	var offers: Array = row.get("offers",[])
	var statements: Array = row.get("statements",[])
	for count: int in range(offers.size()+1):
		if count>0:
			var offer: Dictionary = offers[count-1]
			for fact: Dictionary in offer.revealed:
				var key := _key("fact",str(fact.slot))
				var entry := {"action_id":offer.action_id,"slot":fact.slot,
					"statement_kind":"fact","reading":fact,"kind":"offer"}
				last[key] = entry
				active[key] = entry
				known[key] = entry
		for event: Dictionary in statements:
			if event.after_offer!=count: continue
			var event_key := _key(str(event.get("statement_kind","fact")),str(event.slot))
			if event.kind=="withdraw":
				var withdrawn := event.duplicate()
				if not withdrawn.has("reading") and known.has(event_key):
					withdrawn["reading"] = known[event_key].reading
				last[event_key] = withdrawn
				active.erase(event_key)
			elif event.has("statement_kind"):
				last[event_key] = event
				active[event_key] = event
				known[event_key] = event
			elif known.has(event_key):
				var restated: Dictionary = known[event_key].duplicate()
				restated["action_id"] = event.action_id
				restated["kind"] = "reaffirm"
				last[event_key] = restated
				active[event_key] = restated
	return {"last":last,"active":active,"known":known}

static func has_direct(row: Dictionary) -> bool:
	return row.get("statements",[]).any(func(event:Dictionary)->bool:return event.has("statement_kind"))

static func fact_standing(speech: Dictionary) -> Dictionary:
	var known: Array = []
	var active: Array = []
	var withdrawn: Array = []
	for entry: Dictionary in speech.known.values():
		if entry.statement_kind!="fact": continue
		known.append(entry.slot)
		if not speech.active.has(_key("fact",str(entry.slot))): withdrawn.append(entry.slot)
	for entry: Dictionary in speech.active.values():
		if entry.statement_kind=="fact": active.append(entry.slot)
	return {"known_slots":known,"active_slots":active,"withdrawn_slots":withdrawn}

static func latest(speech: Dictionary,kind: String,slot: String) -> Dictionary:
	return speech.last.get(_key(kind,slot),{})

static func source_id(commands: Array,kind: String,slot: String) -> String:
	var expected := "alpha_inspect" if kind=="fact" else "alpha_hypothesis"
	# The active visit cannot resume after exit. RX2 item changes are allowed
	# only before its appraisal row exists, so they are a source boundary too.
	for index: int in range(commands.size()-1,-1,-1):
		var entry: Dictionary = commands[index]
		if entry.type in ["alpha_ack_entry","alpha_rx2_select_item"]: break
		if entry.type==expected and entry.payload.get("slot")==slot:
			return str(entry.action_id)
	return ""

static func actions(context: Dictionary,speech: Dictionary,kind: String,slot: String,reading: Dictionary,source: String) -> Array:
	var result: Array = []
	var previous := latest(speech,kind,slot)
	var prior_id := str(previous.get("action_id",""))
	var previous_reading: Dictionary = previous.get("reading",{})
	var common := {"visit_id":context.visit_id,"item_id":context.item_id,"statement_kind":kind,
		"slot":slot,"previous_id":prior_id,"source_id":source}
	if not previous.is_empty() and previous.kind!="withdraw":
		var withdrawal := common.duplicate()
		withdrawal["op"] = "withdraw"
		withdrawal["source_id"] = ""
		result.append(withdrawal)
	if source.is_empty() or reading.is_empty(): return result
	if previous.is_empty() or previous.kind=="withdraw" or previous_reading!=reading:
		var proposal := common.duplicate()
		var op := "present"
		if not previous.is_empty(): op = "reaffirm" if previous.kind=="withdraw" and previous_reading==reading else "correct"
		proposal["op"] = op
		result.append(proposal)
	return result

static func append(row: Dictionary,command: Dictionary,offered_actions: Array,speech: Dictionary,reading: Dictionary,reply: Dictionary,card_result: Dictionary={},card_previous: Dictionary={}) -> String:
	var p: Dictionary = command.payload
	if p not in offered_actions: return "alpha_statement_reference"
	var statements: Array = row.get("statements",[])
	var previous := latest(speech,p.statement_kind,p.slot) if card_result.is_empty() else card_previous
	var record := {"kind":p.op,"action_id":command.action_id,"statement_kind":p.statement_kind,
		"slot":p.slot,"source_id":p.source_id,"previous_id":p.previous_id,"after_offer":row.offers.size(),
		"reading":(previous.get("reading",{}) if p.op=="withdraw" else reading).duplicate(true)}
	if not reply.is_empty() and p.op in ["present","correct"]:
		var heard: bool = statements.any(func(event:Dictionary)->bool:
			return (event.get("statement_kind")==p.statement_kind and event.slot==p.slot
				and event.get("reading",{}).get("value")==reading.get("value") and event.has("reply")))
		if not heard: record["reply"] = reply.duplicate(true)
	if not card_result.is_empty():
		record["card_result"] = card_result.duplicate()
		record["evidence_id"] = p.evidence_id
	statements.append(record)
	row["statements"] = statements
	if card_result.is_empty() and p.op=="withdraw" and p.statement_kind=="fact": row.selected.erase(p.slot)
	return ""

static func public_entry(entry: Dictionary) -> Dictionary:
	var reading: Dictionary = entry.get("reading",{})
	var result := {"action_id":entry.action_id,"kind":entry.kind,"statement_kind":entry.statement_kind,
		"slot":entry.slot,"value":str(reading.get("value",""))}
	if entry.has("previous_id"): result["previous_id"] = entry.previous_id
	if entry.has("reply"): result["reply"] = entry.reply.duplicate(true)
	if entry.has("card_result"): result["card_result"] = entry.card_result.duplicate()
	return result

static func direct_snapshot(row: Dictionary,offer: Dictionary) -> Array:
	var ids: Array = offer.get("statement_ids",[])
	var result: Array = []
	if ids.is_empty(): return result
	for entry: Dictionary in row.get("statements",[]):
		if entry.action_id in ids: result.append(public_entry(entry))
	return result
