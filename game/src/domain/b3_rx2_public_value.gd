extends RefCounted
## Public value inputs are independent of instance truth, reserve, future
## visits and today's private negotiation bounds.
const Policy = preload("res://src/domain/b3_rx2_policy.gd")
const Receipts = preload("res://src/domain/receipt_primitives.gd")
const Rules = preload("res://src/domain/value_rules.gd")
const Disclosure = preload("res://src/domain/alpha_disclosure.gd")
static var _book: Dictionary

static func guide(model: String,direction: String,currency: String) -> Dictionary:
	if direction not in ["purchase","sale"]: return {}
	if _book.is_empty():
		var parser := JSON.new()
		if parser.parse(FileAccess.get_file_as_string(Policy.GUIDE))!=OK or not parser.data is Dictionary: return {}
		if parser.data.get("version")!=1 or not parser.data.get("rows") is Dictionary: return {}
		_book = parser.data
	if _book.currency!=currency: return {}
	var row: Array = _book.rows.get(model,[])
	if row.size()!=3: return {}
	var band: Array = row[0 if direction=="purchase" else 1]
	if band.size()!=2 or not Rules.integer(band[0],1) or not Rules.integer(band[1],int(band[0])): return {}
	return {"low":int(band[0]),"high":int(band[1]),"currency":currency,"condition":row[2],"edition":_book.edition}

static func settled_offer(state: Dictionary, receipt: Dictionary) -> Dictionary:
	var shop: Dictionary = state.alpha_shop
	if not Policy.enabled(shop.profile) or receipt.root_ids.size()!=1 or "player" not in [receipt.to,receipt.from]: return {}
	var command := _command(state,str(receipt.event_id),"alpha_trade")
	if command.is_empty() or int(command.expected_revision)+1!=int(receipt.revision): return {}
	var trade: Dictionary = command.payload
	var article := str(receipt.root_ids[0])
	var currency := str(trade.get("currency",""))
	if trade.get("item_id")!=article or trade.get("visit_id")!=receipt.visit_id or currency not in ["VKC","USD"]: return {}
	if trade.buyer!=receipt.from or trade.seller!=receipt.to or trade.amount!=receipt.amounts[currency]: return {}
	if receipt.amounts["USD" if currency=="VKC" else "VKC"]!=0: return {}
	var row: Dictionary = shop.appraisal.visits.get(receipt.visit_id,{})
	var agreement: Dictionary = row.get("accepted",{})
	if row.get("item_id")!=article or agreement.get("currency")!=currency or agreement.get("amount")!=trade.amount: return {}
	var counter := agreement.has("offer_action_id")
	var source_id := str(agreement.get("offer_action_id",agreement.action_id))
	var source := _command(state,source_id,"alpha_price_offer")
	if source.is_empty() or int(source.expected_revision)>=int(command.expected_revision): return {}
	if counter:
		var confirm := _command(state,str(agreement.action_id),"alpha_rx2_accept_counter")
		if confirm.is_empty() or confirm.payload.get("offer_action_id")!=source_id: return {}
		if not (int(source.expected_revision)<int(confirm.expected_revision) and int(confirm.expected_revision)<int(command.expected_revision)):
			return {}
	for offer: Dictionary in row.offers:
		if offer.action_id!=source_id or offer.currency!=currency or source.payload.get("amount")!=offer.amount: continue
		if counter and (offer.response!="countered" or offer.counter_amount!=trade.amount): continue
		if not counter and (offer.response!="accepted" or offer.amount!=trade.amount): continue
		var facts: Array = []
		var seen := {}
		for fact: Dictionary in offer.revealed:
			if seen.has(fact.slot): continue
			seen[fact.slot] = true
			facts.append({"slot":fact.slot,"value":str(fact.value)})
		# Direct disclosure is an immutable offer reference, not a new
		# price rule. Resolve only facts explicitly active in this offer.
		# Never read current standing, a private judgment, or a later speech.
		for event: Dictionary in Disclosure.direct_snapshot(row,offer):
			if event.statement_kind!="fact" or event.kind not in ["present","correct","reaffirm"]: continue
			if event.slot not in offer.selected or seen.has(event.slot): continue
			var spoken := _command(state,str(event.action_id),Disclosure.ACTION)
			if spoken.is_empty() or int(spoken.expected_revision)>=int(source.expected_revision): continue
			if spoken.payload.get("visit_id")!=receipt.visit_id or spoken.payload.get("item_id")!=article: continue
			if spoken.payload.get("statement_kind")!="fact" or spoken.payload.get("slot")!=event.slot or spoken.payload.get("op")!=event.kind: continue
			seen[event.slot] = true
			facts.append({"slot":event.slot,"value":str(event.value)})
		return {"offer_id":source_id,"facts":facts,"assessment":offer.get("private_assessment",{}).duplicate(true),
			"observed_slots":offer.get("observed_slots",[]).duplicate()}
	return {}

static func _command(state: Dictionary,id: String,kind: String) -> Dictionary:
	var revision: int = Receipts.receipt_revision(state,id)
	var journal: Array = state.alpha_shop.commands
	if revision<1 or revision>journal.size(): return {}
	var command: Dictionary = journal[revision-1]
	if command.type!=kind or command.action_id!=id or not Receipts.matches_receipt(state,id,kind,command.payload,revision): return {}
	return command

static func history(state: Dictionary,model: String,direction: String,currency: String,condition: String="") -> Dictionary:
	return comparable_band(samples(state,model,direction,currency),condition)

static func samples(state: Dictionary,model: String,direction: String,currency: String) -> Array:
	if direction not in ["purchase","sale"] or currency not in ["VKC","USD"]: return []
	var rows: Array = []
	var now: int = int(state.alpha_shop.day)
	for receipt: Dictionary in state.ledger:
		if receipt["from" if direction=="purchase" else "to"]!="player": continue
		var day := int(receipt.game_minutes/1440)+1
		if day<1 or day>now or receipt.amounts[currency]<=0: continue
		var received := settled_offer(state,receipt)
		if received.is_empty(): continue
		var attributed := ""
		var function_signal := "unknown"
		for fact: Dictionary in received.facts:
			if fact.slot=="identity": attributed = str(fact.value)
			if fact.slot in ["function_detail","condition_detail"]: function_signal = str(fact.value)
		if attributed!=model: continue
		rows.append({"id":receipt.event_id,"day":day,"amount":int(receipt.amounts[currency]),"function":function_signal,
			"exterior":str(received.assessment.get("exterior","unknown"))})
	return rows

static func comparable_band(rows: Array,condition: String) -> Dictionary:
	if condition.is_empty(): return band_from_samples(rows)
	var field := "function"
	var value := condition
	if condition.begins_with("exterior_"):
		field = "exterior"
		value = condition.trim_prefix("exterior_")
	return band_from_samples(rows.filter(func(row:Dictionary)->bool:return row.get(field)==value))

static func band_from_samples(rows: Array) -> Dictionary:
	var events := {}
	var dates := {}
	var amounts: Array[int] = []
	for row: Dictionary in rows:
		if events.has(row.id) or not Rules.integer(row.day,1) or not Rules.integer(row.amount,1): continue
		events[row.id] = true
		dates[row.day] = true
		amounts.append(int(row.amount))
	if amounts.is_empty(): return {}
	var last: int = int(dates.keys().max())
	if dates.size()==1:
		# Only one dated example is shown even if multiple records share a date.
		return {"sample":amounts.back(),"day":last,"count":amounts.size()}
	return {"low":int(amounts.min()),"high":int(amounts.max()),"first":int(dates.keys().min()),"day":last,"count":amounts.size()}
