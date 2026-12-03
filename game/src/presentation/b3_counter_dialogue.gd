extends RefCounted
## Select speech from the public projection only; text is independent of game rules.
const PATH = "res://data/alpha_b3/dialogue_ko.json"
const Rules = preload("res://src/domain/value_rules.gd")
const REQUIRED = ["challenge_topic","challenge_plain","withdraw_topic","withdraw_plain","reaffirm_topic","reaffirm_plain","accept_buy","accept_sell","decline_remembered","decline_topic","decline_withdrawn","decline_buy","decline_sell","return_traded","return_commission","return_service","return_declined","return_accepted","opening_buy","opening_sell","bid_return","bid_open"]
const TOPIC_KEYS = ["challenge_topic","withdraw_topic","reaffirm_topic","decline_remembered","decline_topic"]
const AMOUNT_KEYS = ["bid_return","bid_open","catalog_ask","catalog_retry"]
## Card context contracts are additions to the existing localization catalog.
const CARD_CUSTOMER := {
	"card_ack":[], "card_claim_conflict":["claim"], "card_reading_conflict":["known_value"],
	"card_hold":[], "card_correct":[], "card_withdraw":[],
	"card_ask_up":["amount","currency"], "card_ask_down":["amount","currency"], "card_ask_same":[],
	"card_bid_up":["amount","currency"], "card_bid_down":["amount","currency"], "card_bid_same":[],
	"card_remove_up":["amount","currency"], "card_remove_down":["amount","currency"],
}
const CARD_PLAYER := {
	"card_player_wear_light":[], "card_player_wear_medium":[], "card_player_wear_heavy":[],
	"card_player_surface_fact":[], "card_player_material_guess":["value"],
	"card_player_model_guess":["value"], "card_player_model_fact":["value"],
	"card_player_function_good_guess":[], "card_player_function_bad_guess":[],
	"card_player_function_good_fact":[], "card_player_function_bad_fact":[],
	"card_player_part_guess":["topic","value"], "card_player_part_fact":["topic","value"],
	"card_player_parts_full_guess":[], "card_player_parts_missing_guess":[],
	"card_player_parts_full_fact":[], "card_player_parts_missing_fact":[],
	"card_player_mark_guess":["value"], "card_player_mark_fact":["value"],
	"card_player_unknown_fact":[], "card_player_other_fact":["topic","value"],
	"card_player_other_guess":["topic","value"], "card_player_correct":[],
	"card_player_reaffirm":[], "card_player_withdraw":["topic"],
}
const CARD_CLAIMS := {"b2.claim.g06_current":"card_quote_g06_current"}
const CARD_VARIANTS := 2

static var _catalogs: Dictionary = {}
static var _card_catalogs: Dictionary = {}

static func validate(raw: Variant) -> bool:
	if not Rules.keys(raw,["version","subjects","voices","lines","actor_lines"]) or raw.version!=1:
		return false
	if not raw.subjects is Dictionary or not raw.voices is Dictionary or not raw.lines is Dictionary or not raw.actor_lines is Dictionary:
		return false
	for key: Variant in raw.subjects:
		var label: Variant = raw.subjects[key]
		if not Rules.identifier(key) or not label is String or label.is_empty() or label.length()>120 or "{" in label or "}" in label:
			return false
	for key: Variant in raw.voices:
		if not Rules.identifier(key) or not Rules.integer(raw.voices[key],0,63):
			return false
	for key: String in REQUIRED:
		if not raw.lines.has(key): return false
	for key: Variant in raw.lines:
		if not Rules.identifier(key) or not _valid_rows(str(key),raw.lines[key]): return false
	for actor: Variant in raw.actor_lines:
		if not Rules.identifier(actor) or not raw.actor_lines[actor] is Dictionary: return false
		for key: Variant in raw.actor_lines[actor]:
			if not raw.lines.has(key) or not _valid_rows(str(key),raw.actor_lines[actor][key]): return false
	return true

static func validate_card_catalog(raw: Variant) -> bool:
	return validate(raw) and _card_coverage(raw)

static func _valid_rows(key: String, rows: Variant) -> bool:
	if not rows is Array or rows.is_empty() or rows.size()>64: return false
	if key.begins_with("card_"): return _valid_card_rows(key,rows)
	var token: String = "{topic}" if key in TOPIC_KEYS else ("{amount}" if key in AMOUNT_KEYS else "")
	for row: Variant in rows:
		if not row is String or row.strip_edges().is_empty() or row.length()>512: return false
		var rest: String = row
		if not token.is_empty():
			if row.count(token)!=1: return false
			rest = row.replace(token,"")
		if "{" in rest or "}" in rest: return false
	return true

static func _data(language: String = "ko") -> Dictionary:
	var locale := "en" if language=="en" else "ko"
	if not _catalogs.has(locale):
		var path := "res://data/alpha_b3/dialogue_en.json" if locale=="en" else PATH
		var raw: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
		if validate(raw):
			_catalogs[locale] = raw
			_card_catalogs[locale] = _card_coverage(raw)
		else:
			_card_catalogs[locale] = false
			push_error("Invalid B3 dialogue catalog: "+path)
			_catalogs[locale] = {} if locale=="ko" else _data("ko")
	return _catalogs[locale]

static func subject(slot: String,language: String = "ko") -> String:
	return str(_data(language).get("subjects",{}).get(slot,""))

## Stable variants; no economic or NPC state change. Existing three-way selection is preserved.
static func voice(actor_id: String, count: int = 3, language: String = "ko") -> int:
	if count<=1 or actor_id.is_empty(): return 0
	var overrides: Dictionary = _data(language).get("voices",{})
	if overrides.has(actor_id): return int(overrides[actor_id])%count
	return actor_id.sha256_text().left(6).hex_to_int()%count

## G01..G12 here are reusable authored speech banks, not fixed personalities.
## The saved campaign seed permutes them without changing economic actor IDs.
## Only ordinary actors participate; named and functional characters stay fixed.
const REGULAR_BANKS = ["G01","G02","G03","G04","G05","G06","G07","G08","G09","G10","G11","G12"]

static func voice_bank(actor_id: String, campaign_seed: int = 0) -> String:
	var index := REGULAR_BANKS.find(actor_id)
	if index<0 or campaign_seed<=0: return actor_id
	var digest := ("%d/regular-dialogue-v1"%campaign_seed).sha256_text()
	var offset := digest.left(6).hex_to_int()%REGULAR_BANKS.size()
	# A stride coprime to 12 makes this a permutation, not a collision-prone draw.
	var strides := [1,5,7,11]
	var stride: int = strides[digest.substr(6,2).hex_to_int()%strides.size()]
	return REGULAR_BANKS[(index*stride+offset)%REGULAR_BANKS.size()]

static func _rows(key: String, actor_id: String, language: String, campaign_seed: int = 0) -> Array:
	var catalog := _data(language)
	return catalog.get("actor_lines",{}).get(voice_bank(actor_id,campaign_seed),{}).get(key,catalog.get("lines",{}).get(key,[]))

## Scope is a public visit/utterance identity, never private state or refresh count.
static func _variant(key: String, actor_id: String, count: int, language: String, scope: String, campaign_seed: int = 0) -> int:
	var bank := voice_bank(actor_id,campaign_seed)
	if scope.is_empty() or count<=1: return voice(bank,count,language)
	return (voice(bank,count,language)+ (bank+"/"+key+"/"+scope).sha256_text().left(6).hex_to_int())%count

static func _say(key: String, actor_id: String, topic: String, language: String, scope: String = "",campaign_seed: int = 0) -> String:
	if key.begins_with("card_"): return ""
	var rows: Array = _rows(key,actor_id,language,campaign_seed)
	if rows.is_empty(): return ""
	return str(rows[_variant(key,actor_id,rows.size(),language,scope,campaign_seed)]).replace("{topic}",topic)

static func situation(key: String, actor_id: String, language: String = "ko", scope: String = "",campaign_seed: int = 0) -> String:
	return _say(key,actor_id,"",language,scope,campaign_seed)

static func bid(key: String, amount: int, actor_id: String = "",language: String = "ko",scope: String = "",campaign_seed: int = 0) -> String:
	if key not in AMOUNT_KEYS: return ""
	var rows: Array = _rows(key,actor_id,language,campaign_seed)
	if rows.is_empty(): return ""
	return str(rows[_variant(key,actor_id,rows.size(),language,scope,campaign_seed)]).replace("{amount}",str(amount))

static func _card_token_contract(key: String) -> Array:
	return CARD_CUSTOMER.get(key,CARD_PLAYER.get(key,[]))

static func _valid_card_rows(key: String,rows: Array) -> bool:
	var quote: bool = key in CARD_CLAIMS.values()
	if not quote and not CARD_CUSTOMER.has(key) and not CARD_PLAYER.has(key): return false
	if rows.size()!=(1 if quote else CARD_VARIANTS): return false
	var seen := {}
	for row: Variant in rows:
		if not row is String or row.strip_edges()!=row or row.is_empty() or row.length()>180 or seen.has(row):
			return false
		seen[row] = true
		var rest: String = row
		for name: String in _card_token_contract(key):
			var token := "{"+name+"}"
			if row.count(token)!=1: return false
			rest = rest.replace(token,"")
		if "{" in rest or "}" in rest or "\n" in row or "\r" in row or "\t" in row:
			return false
	return true

static func _card_coverage(raw: Dictionary) -> bool:
	for key: String in CARD_CUSTOMER.keys()+CARD_PLAYER.keys()+CARD_CLAIMS.values():
		if not raw.lines.has(key): return false
	for bank: String in REGULAR_BANKS:
		var lines: Dictionary = raw.actor_lines.get(bank,{})
		for key: String in CARD_CUSTOMER:
			if not lines.has(key): return false
	for actor: String in raw.actor_lines:
		for key: String in raw.actor_lines[actor]:
			if key.begins_with("card_") and (actor not in REGULAR_BANKS or not CARD_CUSTOMER.has(key)):
				return false
	return true

static func _valid_card_arguments(key: String,args: Dictionary) -> bool:
	if not Rules.keys(args,_card_token_contract(key)): return false
	for name: String in args:
		var value: Variant = args[name]
		if name=="amount":
			if not Rules.integer(value,1): return false
		elif name=="currency":
			if value not in ["VKC","USD"]: return false
		else:
			if not value is String or value.strip_edges().is_empty() or value.length()>120:
				return false
			for character: String in value:
				var code := character.unicode_at(0)
				if character in ["{","}"] or code<32 or code==127 or code in range(0x202a,0x202f) or code in range(0x2066,0x206a):
					return false
	return true

## Regular customers use their existing bank. Alexei and fixed actors use
## the shared role-appropriate rows. Scope identifies one public statement.
static func card_line(key: String,args: Dictionary,actor: String,language: String,visit: String,action: String,campaign_seed: int) -> String:
	if not Rules.identifier(actor) or not Rules.identifier(visit) or not Rules.identifier(action) or not Rules.integer(campaign_seed):
		return ""
	if CARD_PLAYER.has(key):
		if actor!="alexei": return ""
	elif (not CARD_CUSTOMER.has(key) and key not in CARD_CLAIMS.values()) or actor=="alexei":
		return ""
	if not _valid_card_arguments(key,args): return ""
	var locale := "en" if language=="en" else "ko"
	_data(locale)
	# Legacy fallback can still serve other visits. Card rows require the
	# complete requested catalog and the original canonical voice overrides.
	_data("ko")
	if not _card_catalogs.get(locale,false) or not _card_catalogs.get("ko",false):
		push_error("Missing complete card dialogue catalog for "+locale)
		return ""
	var rows := _rows(key,actor,locale,campaign_seed)
	if rows.is_empty(): return ""
	var index := _variant(key,actor,rows.size(),"ko",visit+"/"+action,campaign_seed)
	var display := str(rows[index])
	for name: String in _card_token_contract(key):
		var value := str(int(args[name])) if name=="amount" else str(args[name])
		display = display.replace("{"+name+"}",value)
	return display

## Entry speech uses only the already public outcome/offer summary.
static func arrival(context: Dictionary, actor_id: String, language: String = "ko", scope: String = "", campaign_seed: int = 0) -> String:
	var prior: Dictionary = context.get("prior",{})
	var key := "entry_greeting"
	match str(prior.get("outcome","")):
		"traded": key = "return_traded"
		"commission_delivered": key = "return_commission"
		"service_delivered": key = "return_service"
		_:
			var old: Dictionary = prior.get("offer",{})
			if old.get("response")=="declined": key = "return_declined"
			elif old.get("response")=="accepted": key = "return_accepted"
	return _say(key,actor_id,"",language,scope,campaign_seed)

## A returning item line requires a real previous shop sale of that exact root
## to this actor. No model-name comparison or private condition is consulted.
static func previously_bought_here(ledger: Array, actor: String, item: String, visit: String) -> bool:
	if actor.is_empty() or item.is_empty() or visit.is_empty(): return false
	for entry: Dictionary in ledger:
		if entry.get("visit_id","")!=visit and entry.get("from","")==actor and entry.get("to","")=="player" and item in entry.get("root_ids",[]):
			return true
	return false

static func line(context: Dictionary, we_buy: bool, actor_id: String = "",language: String = "ko",scope: String = "",campaign_seed: int = 0) -> String:
	var latest: Dictionary = context.get("latest_spoken",{})
	var offer: Dictionary = context.get("current_offer",{})
	var topic := subject(str(latest.get("slot","")),language)
	match str(latest.get("kind","")):
		"challenge":
			return _say("challenge_topic",actor_id,topic,language,scope,campaign_seed) if not topic.is_empty() else _say("challenge_plain",actor_id,"",language,scope,campaign_seed)
		"withdraw":
			return _say("withdraw_topic",actor_id,topic,language,scope,campaign_seed) if not topic.is_empty() else _say("withdraw_plain",actor_id,"",language,scope,campaign_seed)
		"reaffirm":
			return _say("reaffirm_topic",actor_id,topic,language,scope,campaign_seed) if not topic.is_empty() else _say("reaffirm_plain",actor_id,"",language,scope,campaign_seed)
	if not offer.is_empty():
		if offer.get("response")=="accepted":
			return _say("accept_buy",actor_id,"",language,scope,campaign_seed) if we_buy else _say("accept_sell",actor_id,"",language,scope,campaign_seed)
		if offer.get("response")!="declined": return ""
		var evidence: Array = offer.get("public_slots",[])
		var remembered := false
		if evidence.is_empty():
			evidence = offer.get("active_slots",[])
			remembered = not evidence.is_empty()
		for slot: Variant in evidence:
			topic = subject(str(slot),language)
			if topic.is_empty(): continue
			if remembered: return _say("decline_remembered",actor_id,topic,language,scope,campaign_seed)
			return _say("decline_topic",actor_id,topic,language,scope,campaign_seed)
		if not offer.get("withdrawn_slots",[]).is_empty():
			return _say("decline_withdrawn",actor_id,"",language,scope,campaign_seed)
		return _say("decline_buy",actor_id,"",language,scope,campaign_seed) if we_buy else _say("decline_sell",actor_id,"",language,scope,campaign_seed)
	var prior: Dictionary = context.get("prior",{})
	match str(prior.get("outcome","")):
		"traded": return _say("return_traded",actor_id,"",language,scope,campaign_seed)
		"commission_delivered": return _say("return_commission",actor_id,"",language,scope,campaign_seed)
		"service_delivered": return _say("return_service",actor_id,"",language,scope,campaign_seed)
	var old: Dictionary = prior.get("offer",{})
	if old.get("response")=="declined": return _say("return_declined",actor_id,"",language,scope,campaign_seed)
	if old.get("response")=="accepted": return _say("return_accepted",actor_id,"",language,scope,campaign_seed)
	return _say("opening_buy",actor_id,"",language,scope,campaign_seed) if we_buy else _say("opening_sell",actor_id,"",language,scope,campaign_seed)
