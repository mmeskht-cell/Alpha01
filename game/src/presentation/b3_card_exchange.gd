extends RefCounted
## Adapt an already committed, public card event to the existing dialogue bank.
const Dialogue = preload("res://src/presentation/b3_counter_dialogue.gd")
const Rules = preload("res://src/domain/value_rules.gd")
const FUNCTION_SLOTS := ["function_detail","condition_detail","basic_function_v1"]
const SURFACE_SLOTS := ["wear_detail","display_damage_detail","material_detail"]

static func _point(event: Dictionary) -> String:
	var slot := str(event.slot)
	var value := str(event.value)
	var fact: bool = event.statement_kind=="fact"
	var mode := "fact" if fact else "guess"
	if fact and value=="unknown": return "unknown_fact"
	if fact and slot in SURFACE_SLOTS: return "surface_fact"
	if slot=="exterior":
		return str({"minimal":"wear_light","moderate":"wear_medium","severe":"wear_heavy"}.get(value,""))
	if slot=="material": return "material_guess"
	if slot=="identity": return "model_"+mode
	if slot in FUNCTION_SLOTS and value in ["serviceable","inoperable"]:
		return ("function_good_" if value=="serviceable" else "function_bad_")+mode
	if slot in ["f3_part_a","f3_part_b"]: return "part_"+mode
	if slot=="f3_configuration" and value in ["complete","missing"]:
		return ("parts_full_" if value=="complete" else "parts_missing_")+mode
	if slot in ["batch_detail","casing_detail"]: return "mark_"+mode
	return "other_"+mode

static func _say(key: String,args: Dictionary,actor: String,context: Dictionary) -> String:
	return Dialogue.card_line(key,args,actor,str(context.language),str(context.visit),str(context.action),int(context.seed))

static func _player(event: Dictionary,context: Dictionary) -> String:
	if event.kind=="withdraw":
		return _say("card_player_withdraw",{"topic":context.topic},"alexei",context)
	var key := "card_player_"+_point(event)
	var args := {}
	for name: String in Dialogue.CARD_PLAYER.get(key,[]):
		args[name] = context[name]
	var point := _say(key,args,"alexei",context)
	if point.is_empty(): return ""
	if event.kind in ["correct","reaffirm"]:
		var opening := _say("card_player_"+str(event.kind),{},"alexei",context)
		return "" if opening.is_empty() else opening+" "+point
	return point

static func _reaction(event: Dictionary,context: Dictionary) -> String:
	var result: Dictionary = event.card_result
	var actor := str(context.actor)
	match str(result.response):
		"accepted":
			return _say("card_correct" if event.kind=="correct" else "card_ack",{},actor,context)
		"rebutted":
			if result.get("reason")=="customer_claim":
				var quote_key := str(Dialogue.CARD_CLAIMS.get(result.get("text_key"),""))
				var quote := _say(quote_key,{},actor,context)
				return "" if quote.is_empty() else _say("card_claim_conflict",{"claim":quote},actor,context)
			if result.get("reason")=="conflicting_observation" and result.has("value"):
				return _say("card_reading_conflict",{"known_value":context.known_value},actor,context)
		"held":
			return _say("card_hold",{},actor,context)
		"withdrawn":
			return _say("card_withdraw",{},actor,context)
	return ""

static func _price_line(buying: bool,response: String,delta: int,amount: int,currency: String,context: Dictionary) -> String:
	var direction := "ask" if buying else "bid"
	if delta==0:
		return _say("card_"+direction+"_same",{},str(context.actor),context)
	if response!="accepted": direction = "remove"
	var key := "card_"+direction+("_up" if delta>0 else "_down")
	return _say(key,{"amount":amount,"currency":currency},str(context.actor),context)

static func project(event: Dictionary,price: Dictionary,public_context: Dictionary) -> Dictionary:
	if event.is_empty() or not event.has("card_result") or not price.has("last"):
		return {}
	var result: Dictionary = event.card_result
	var last: Dictionary = price.last
	if last.get("slot")!=event.get("slot") or last.get("op")!=event.get("kind") or last.get("response")!=result.get("response"):
		return {}
	if not Rules.integer(price.get("amount"),1) or not Rules.integer(last.get("delta"),-Rules.LIMIT) or price.get("currency") not in ["VKC","USD"]:
		return {}
	# Construct the selector context explicitly. It has no session, raw
	# appraisal state, negotiation revision, or unpublished buyer information.
	var context := {"language":public_context.get("language","ko"),"actor":public_context.get("actor",""),
		"visit":public_context.get("visit",""),"action":event.get("action_id",""),"seed":public_context.get("seed",0),
		"topic":public_context.get("topic",""),"value":public_context.get("value",""),"known_value":public_context.get("known_value","")}
	var amount := int(price.amount)
	var delta := int(last.delta)
	if amount-delta<1: return {}
	var currency := str(price.currency)
	var player := _player(event,context)
	var reply := _reaction(event,context)
	var terms := _price_line(bool(public_context.get("buying",false)),str(result.response),delta,amount,currency,context)
	if player.is_empty() or reply.is_empty() or terms.is_empty():
		push_error("Card dialogue unavailable for "+str(context.action))
		return {}
	return {"id":str(context.action),"alexei":player,"customer":reply+" "+terms,
		"before":amount-delta,"after":amount,"delta":delta,"currency":currency}
