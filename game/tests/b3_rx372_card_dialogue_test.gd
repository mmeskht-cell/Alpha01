extends "res://tests/b3_rx371_deck_authority_test.gd"
## Args: report path, exact checkout SHA. Prior suites also run independently.
const Dialogue = preload("res://src/presentation/b3_counter_dialogue.gd")
const ORIGINAL_ORDERED := {
	"ko":"8781f4b07a87d6ec52fa377b1dca08845cfc1b761beb076a9246490d40d1e112",
	"en":"39f67a63e0978c249a2221f6b5d4f0dd935f288d90dbdce15a1ec5d0df6bc9e1",
}
const MONEY := {"amount":37,"currency":"VKC"}

func _run() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size()!=2 or args[1].length()!=40:
		quit(2)
		return
	var data := _catalogs()
	if not data.is_empty():
		_card_contracts(data)
		_public_projection()
	var buying := _deck_route()
	var selling := _real_sale()
	var file := FileAccess.open(args[0],FileAccess.WRITE)
	if file==null:
		quit(2)
		return
	file.store_string(JSON.stringify({"checkout":args[1],"checks":checks,"failures":failures,"buying":buying,"selling":selling},"\t")+"\n")
	file.close()
	print("B3_RX372_CARD_DIALOGUE: ",checks," checks, ",failures," failures")
	quit(0 if failures==0 and not data.is_empty() and not buying.is_empty() and not selling.is_empty() else 1)

func _frame(values: Array[String]) -> String:
	var encoded := PackedStringArray()
	for value: String in values:
		encoded.append("%d:%s"%[value.to_utf8_buffer().size(),value])
	return "".join(encoded).sha256_text()

func _append_legacy(values: Array[String],rows: Dictionary) -> int:
	var size := 0
	for key: String in rows:
		if key.begins_with("card_"): continue
		values.append(key)
		var lines: Array = rows[key]
		values.append(str(lines.size()))
		for line: String in lines: values.append(line)
		size += lines.size()
	return size

func _catalogs() -> Dictionary:
	var locales := {}
	for locale: String in ["ko","en"]:
		var raw: Variant = JSON.parse_string(FileAccess.get_file_as_string("res://data/alpha_b3/dialogue_%s.json"%locale))
		if not _check(Dialogue.validate_card_catalog(raw),"full strict catalog "+locale): return {}
		var ordered: Array[String] = [str(int(raw.version))]
		for section: String in ["subjects","voices"]:
			ordered.append(section)
			for field: String in raw[section]:
				ordered.append(field)
				ordered.append(str(int(raw[section][field])) if section=="voices" else str(raw[section][field]))
		ordered.append("lines")
		var count := _append_legacy(ordered,raw.lines)
		ordered.append("actor_lines")
		for actor: String in raw.actor_lines:
			ordered.append(actor)
			count += _append_legacy(ordered,raw.actor_lines[actor])
		_check(count==891 and _frame(ordered)==ORIGINAL_ORDERED[locale],"all original ordered keys/arrays and text intact "+locale)
		_check(raw.lines.keys().filter(func(key: String)->bool:return not key.begins_with("card_")).size()==45
			and raw.actor_lines.size()==12,"all original contexts and bank IDs "+locale)
		locales[locale] = raw
	return locales

func _parameters(names: Array) -> Dictionary:
	var inputs := {"topic":"function","value":"working","known_value":"working","claim":"Known customer statement.",
		"amount":MONEY.amount,"currency":MONEY.currency}
	var subset := {}
	for name: String in names: subset[name] = inputs[name]
	return subset

func _card_contracts(data: Dictionary) -> void:
	var different := {}
	for bank: String in Dialogue.REGULAR_BANKS:
		for key: String in Dialogue.CARD_CUSTOMER:
			_check(data.ko.actor_lines[bank][key].size()==2 and data.en.actor_lines[bank][key].size()==2,bank+" has both authored variants in both locales "+key)
			_test_indexes(key,bank,data.ko.actor_lines[bank][key],data.en.actor_lines[bank][key],_parameters(Dialogue.CARD_CUSTOMER[key]))
		different[Dialogue.card_line("card_ack",{},bank,"ko","g01","disclosure",0)] = true
	_check(different.size()==12,"real wording differs across all twelve banks")
	for key: String in Dialogue.CARD_PLAYER:
		_test_indexes(key,"alexei",data.ko.lines[key],data.en.lines[key],_parameters(Dialogue.CARD_PLAYER[key]))
	for actor: String in ["marcus","ian","broker","fx_contact"]:
		_check(Dialogue.voice_bank(actor,106)==actor
			and Dialogue.card_line("card_ack",{},actor,"ko","slot","speech_01",106) in data.ko.lines.card_ack,
			"fixed actors retain identity and use compatible common fallback")
	_check(Dialogue.voice_bank("G01",106)=="G06" and Dialogue.voice_bank("G01",132)=="G11","existing saved-seed permutation")
	for count_seed: int in [106,132]:
		var banks := {}
		for actor: String in Dialogue.REGULAR_BANKS: banks[Dialogue.voice_bank(actor,count_seed)] = true
		_check(banks.size()==12,"saved seed remains a twelve-bank permutation")
	var missing: Dictionary = data.ko.duplicate(true)
	missing.actor_lines.G11.erase("card_hold")
	_check(Dialogue.validate(missing) and not Dialogue.validate_card_catalog(missing),"legacy validator accepts partial overrides but card coverage is mandatory")
	var bad: Dictionary = data.en.duplicate(true)
	bad.lines.card_bid_up[0] = "{amount} {currency} {amount}"
	_check(not Dialogue.validate_card_catalog(bad),"duplicate required token rejects data")
	bad = data.en.duplicate(true)
	bad.lines.card_hold[0] = "Tell me the {private_balance}."
	_check(not Dialogue.validate_card_catalog(bad),"unknown token rejects data")
	bad = data.en.duplicate(true)
	bad.actor_lines.G12.card_ack[1] = ""
	_check(not Dialogue.validate_card_catalog(bad),"empty bank variant rejects data")
	for args: Dictionary in [{},{"amount":37,"currency":"EUR"},{"amount":0,"currency":"VKC"},
		{"amount":37,"currency":"VKC","private_balance":9999}]:
		_check(Dialogue.card_line("card_ask_up",args,"G04","en","visit_g01","s01",105).is_empty(),"bad price arguments rejected")
	_check(Dialogue.card_line("card_reading_conflict",{"known_value":"{amount}"},"G01","en","visit_g01","s01",105).is_empty()
		and Dialogue.card_line("card_player_model_guess",{"value":"Radio"},"G01","en","visit_g01","s01",105).is_empty()
		and Dialogue.situation("card_ask_up","G01").is_empty(),"public token injection, wrong role and legacy bypass rejected")

func _substitute(row: String,arguments: Dictionary) -> String:
	for key: String in arguments: row = row.replace("{"+key+"}",str(arguments[key]))
	return row

func _test_indexes(key: String,actor: String,ko: Array,en: Array,args: Dictionary) -> void:
	var both := {}
	var agrees := true
	for index: int in range(32):
		var action := "speech_%d"%index
		var variant := Dialogue._variant(key,actor,ko.size(),"ko","visit_g01/"+action,0)
		both[variant] = true
		agrees = agrees and Dialogue.card_line(key,args,actor,"ko","visit_g01",action,0)==_substitute(ko[variant],args)
		agrees = agrees and Dialogue.card_line(key,args,actor,"en","visit_g01",action,0)==_substitute(en[variant],args)
		if both.size()==2: break
	_check(agrees and both.size()==2,"both deterministic aligned indices render "+actor+"/"+key)

func _public_projection() -> void:
	var response := {"response":"rebutted","reason":"customer_claim","text_key":"b2.claim.g06_current"}
	var event := {"action_id":"s03","kind":"correct","statement_kind":"hypothesis","slot":"condition_detail","value":"inoperable","card_result":response}
	var price := {"amount":40,"currency":"VKC","last":{"delta":10,"slot":"condition_detail","op":"correct","response":"rebutted"}}
	var context := {"language":"ko","actor":"G06","visit":"battery_buy","seed":106,"buying":true,
		"topic":"작동 상태","value":"이상","known_value":""}
	var result := Exchange.project(event,price,context)
	var claim: String = JSON.parse_string(FileAccess.get_file_as_string("res://data/alpha_b2/ko.json")).strings["b2.claim.g06_current"]
	_check(result.get("customer","").contains(claim) and result.customer.contains("40 VKC") and result.delta==10,
		"existing actual claim verbatim and incumbent discount removal reflected")
	var altered := context.duplicate(true)
	altered["private_balance"] = 9999
	altered["internal_memory"] = "PRIVATE"
	event["hidden_actual_condition"] = "PRIVATE"
	_check(Exchange.project(event,price,altered)==result,"hidden wallet, condition and memory have no effect")
	context.language = "en"
	var english := Exchange.project(event,price,context)
	_check(english.get("customer","").contains("As far as I know, it still works.") and english.after==result.after,
		"authorized English rendering of the same authored claim and amount")

func _real_sale() -> Array:
	var wanted := "CS20"
	var buy_id := Catalog.visit_id(wanted,true)
	var sell_id := Catalog.visit_id(wanted,false)
	for seed: int in range(101,181):
		var source := Campaign.content(seed,Campaign.GUIDE_DECK_VERSION)
		if not source.state.items.has(wanted) or not source.state.items[wanted].functional: continue
		var buy_day := int(source.state.visits[buy_id].opens/1440.0)+1
		var sell_day := int(source.state.visits[sell_id].opens/1440.0)+1
		var shop := Play.fresh(source)
		if shop==null or not Play.go(shop,"alpha_open"): return []
		for day: int in range(1,buy_day):
			if not Play.advance(shop): return []
		if not Play.reach(shop,buy_id): continue
		if not Play.go(shop,"alpha_trade",_transfer(shop)) or not Play.go(shop,"alpha_ack_exit") or not Play.display(shop,wanted): return []
		for day: int in range(buy_day,sell_day):
			if not Play.advance(shop): return []
		if not Play.reach(shop,sell_id): continue
		var base := int(_price(shop).amount)
		var ledger := _financial(shop)
		var samples: Array = []
		if not Play.go(shop,"alpha_inspect",{"slot":"function_detail"}) or not _prepare_fact(shop,"function_detail",true) or not _speak(shop,"fact","function_detail"): return []
		if not _check(_price(shop).amount==CardPrice.amount(base,10),"actual sale bid increases"): return []
		samples.append(_exchange(shop,"sale_bid_up"))
		if not Play.go(shop,"alpha_inspect",{"slot":"wear_detail"}) or not _hypothesis(shop,"exterior","severe") or not _speak(shop,"hypothesis","exterior"): return []
		if not _check(_price(shop).amount==CardPrice.amount(base,-15),"actual sale bid decreases"): return []
		samples.append(_exchange(shop,"sale_bid_down"))
		if not _hypothesis(shop,"material","metal") or not _speak(shop,"hypothesis","material"): return []
		if not _check(_price(shop).last.delta==0 and _financial(shop)==ledger,"actual sale bid holds with no financial effects before settlement"): return []
		samples.append(_exchange(shop,"sale_bid_same"))
		var terms := _transfer(shop)
		if not Play.go(shop,"alpha_trade",terms): return []
		var after: Dictionary = shop.snapshot()
		_check(after.ledger.size()==ledger.ledger.size()+1 and after.ledger.back().amounts.VKC==terms.amount,
			"actual sale settles through the same price authority exactly once")
		return samples
	_check(false,"no reachable sale fixture")
	return []
