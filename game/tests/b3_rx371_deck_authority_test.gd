extends "res://tests/b3_rx37_card_price_test.gd"
## Args: witness JSON path and exact candidate SHA. RX3.7 authority tests run separately.
const Exchange = preload("res://src/presentation/b3_card_exchange.gd")

func _run() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size()!=2 or args[1].length()!=40:
		quit(2)
		return
	var witness := _deck_route()
	_supported_composite_deck()
	var output := FileAccess.open(args[0],FileAccess.WRITE)
	if output==null:
		quit(2)
		return
	output.store_string(JSON.stringify({"checkout":args[1],"checks":checks,"failures":failures,"exchanges":witness},"\t")+"\n")
	output.close()
	print("B3_RX371_DECK_AUTHORITY: ",checks," checks, ",failures," failures")
	quit(0 if failures==0 and not witness.is_empty() else 1)

func _deck_route() -> Array:
	var source := Campaign.content(105,Campaign.GUIDE_DECK_VERSION)
	var shop := _open(source)
	var legacy := _open(Campaign.content(105,Campaign.CARD_PRICE_VERSION))
	if not _check(shop!=null and legacy!=null and _price(shop)==_price(legacy),"same beginning price in v4 and v5"): return []
	var start := _financial(shop)
	var opening := _price(shop)
	var current_view: Dictionary = shop.alpha_view().appraisal
	if not _check(current_view.guide_deck and current_view.card_slots.has("identity")
		and current_view.card_slots.has("function_detail") and not current_view.card_slots.has("f3_configuration"),
		"public model and real function available, unsupported composition absent"): return []
	_reject(shop,"alpha_card_toggle",{"slot":"function_detail","selected":true},"alpha_card_shape")
	_reject(shop,"alpha_hypothesis",{"slot":"f3_configuration","judgment":"missing"},"alpha_hypothesis_slot")
	for session: RefCounted in [shop,legacy]:
		if not Play.go(session,"alpha_inspect",{"slot":"function_detail"}): return []
	if not _check(_action(shop,"fact","function_detail").is_empty(),"observation alone is not in the v5 deck"): return []
	var forced := _action(legacy,"fact","function_detail")
	_reject(shop,"alpha_statement_speak",forced,"alpha_statement_reference")
	if not _check(_prepare_fact(shop,"function_detail",true) and _price(shop)==opening and _financial(shop)==start,
		"existing observation selection prepares the fact privately"): return []
	_reject(shop,"alpha_card_toggle",{"slot":"function_detail","selected":true},"alpha_card_unchanged")
	var stale := _action(shop,"fact","function_detail")
	var stale_cmd := Play.command(shop,"alpha_statement_speak",stale)
	stale_cmd.action_id = "rx371_stale_speech"
	if not _check(_prepare_fact(shop,"function_detail",false) and _action(shop,"fact","function_detail").is_empty(),
		"removal removes a fact from the selection without speaking"): return []
	var removed: Dictionary = shop.snapshot()
	_check(shop.execute(stale_cmd).error=="stale_revision" and shop.snapshot()==removed,"stale version cannot present after removal")
	var wrong_visit := stale.duplicate()
	wrong_visit.visit_id = "watch_a"
	_reject(shop,"alpha_statement_speak",wrong_visit,"alpha_statement_scope")
	if not _prepare_fact(shop,"function_detail",true) or not Play.go(shop,"alpha_inspect",{"slot":"wear_detail"}):
		return []

	if not _hypothesis(shop,"exterior","severe") or not _hypothesis(shop,"material","metal") or not _hypothesis(shop,"material","glass"):
		return []
	var prepared: Dictionary = shop.snapshot()
	var base := int(opening.base)
	var results: Array = []
	if not _speak(shop,"fact","function_detail"): return []
	results.append(_exchange(shop,"direct_function"))
	if not _check(_price(shop).amount==CardPrice.amount(base,10),"observed normal radio raises the price"): return []
	if not _speak(shop,"hypothesis","exterior"): return []
	results.append(_exchange(shop,"surface_acceptance"))
	if not _check(_price(shop).amount==CardPrice.amount(base,-15),"same approved percentage sum after exterior"): return []
	var standing := _price(shop)
	if not _hypothesis(shop,"exterior","moderate") or not _check(_price(shop)==standing,"replacing a private print leaves standing price"): return []
	if not _speak(shop,"hypothesis","exterior","correct"): return []
	results.append(_exchange(shop,"correction"))
	if not _check(_price(shop).amount==base,"moderate correction replaces the incumbent discount"): return []
	if not _speak(shop,"hypothesis","exterior","withdraw"): return []
	results.append(_exchange(shop,"withdrawal"))
	if not _check(_price(shop).amount==CardPrice.amount(base,10),"withdrawing preserves the separate function contribution"): return []
	if not _hypothesis(shop,"function_detail","inoperable") or not _speak(shop,"hypothesis","function_detail","correct"): return []
	results.append(_exchange(shop,"rebuttal"))
	if not _check(_price(shop).amount==base and _price(shop).last.response=="rebutted" and _price(shop).last.value=="serviceable",
		"rebutted correction mentions the shown reading and removes the prior contribution"): return []
	if not _speak(shop,"hypothesis","material","",false): return []
	results.append(_exchange(shop,"held_guess"))
	if not _check(_price(shop).last.response=="held" and _price(shop).last.delta==0 and _financial(shop)==start,
		"held unsupported comparison has one public event and zero financial mutations"): return []
	if not _cold_deck(source,shop,prepared): return []
	var old_terms := _transfer(shop)
	old_terms.amount = base+1
	_reject(shop,"alpha_trade",old_terms,"alpha_card_price_changed")
	if not _check(Play.go(shop,"alpha_trade",_transfer(shop)) and shop.snapshot().ledger.back().amounts.VKC==base,
		"settlement uses the actual final price and one ledger entry"): return []
	return results

func _prepare_fact(shop: RefCounted,slot: String,wanted: bool) -> bool:
	return Play.go(shop,"alpha_card_toggle",{"slot":slot,"selected":wanted})

func _cold_deck(source: Dictionary,shop: RefCounted,prepared: Dictionary) -> bool:
	var directory := "user://zt_rebuild/rx371_authority_%d"%Time.get_ticks_usec()
	var repo := SaveRepo.new(directory)
	var slot := SeedAuthority.PRODUCT_SLOT
	var frozen: Dictionary = shop.snapshot()
	var renewed := Play.fresh(source)
	var cold := Play.fresh(source)
	if renewed==null or cold==null or not renewed.restore(prepared): return false
	if not repo.save_session(renewed,slot).get("ok",false) or not repo.save_session(shop,slot).get("ok",false): return false
	var selection := SeedAuthority.select_seed(directory,slot)
	if not _check(selection.get("campaign_version")==Campaign.GUIDE_DECK_VERSION
		and repo.load_session(cold,slot).get("ok",false) and cold.snapshot()==frozen,
		"both generations bind the new source and replay the active visit"): return false
	var a: Dictionary = cold.alpha_view().appraisal
	return _check(a.cards.any(func(card: Dictionary)->bool:return card.slot=="function_detail" and card.selected)
		and a.surface_judgments.material=="glass" and a.public_statements.size()==6 and a.card_price==_price(shop),
		"prepared fact, current private judgment, public history and last price all survive cold resume")

func _exchange(shop: RefCounted,label: String) -> Dictionary:
	var view: Dictionary = shop.alpha_view()
	var appraisal: Dictionary = view.appraisal
	var event: Dictionary = appraisal.public_statements.back()
	var terms: Dictionary = appraisal.card_price
	var profile: Dictionary = shop.snapshot().alpha_shop.profile
	var samples := {}
	for locale: String in ["ko","en"]:
		var talk := Exchange.project(event,terms,{"language":locale,"actor":view.active.actor_id,"visit":view.active.id,
			"seed":profile.visit_random.seed,"buying":appraisal.we_buy,"topic":"Function","value":str(event.value),
			"known_value":str(terms.last.get("value",""))})
		_check(not talk.get("alexei","").is_empty() and not talk.get("customer","").is_empty()
			and talk.after==terms.amount and talk.after-talk.before==terms.last.delta
			and talk.delta==terms.last.delta and talk.id==event.action_id,label+" projected speech and price in "+locale)
		samples[locale] = talk
	return {"branch":label,"event":event.action_id,"outcome":terms.last.response,"samples":samples}


func _supported_composite_deck() -> void:
	for number: int in range(101,125):
		var shop := _open(Campaign.content(number,Campaign.GUIDE_DECK_VERSION),Composite.BUY)
		if shop==null: continue
		var before: Dictionary = shop.alpha_view().appraisal
		if not _check(not before.card_slots.has("f3_configuration"),"existing composite inspection requires consent"): return
		if not _check(Play.go(shop,"alpha_composite_consent"),"authored composite consent is recorded"): return
		var app: Dictionary = shop.alpha_view().appraisal
		if not _check(app.card_slots.get("f3_configuration",[])==["unknown","complete","missing"],
			"an existing supported composite gains its documented guide reference"): return
		if not _check(Play.go(shop,"alpha_inspect",{"slot":"f3_configuration"}),"the existing inspection authorizes a configuration reading"): return
		_check(_action(shop,"fact","f3_configuration").is_empty()
			and _prepare_fact(shop,"f3_configuration",true) and _speak(shop,"fact","f3_configuration"),
			"the acquired composite fact still needs to be put in the same deck")
		return
	_check(false,"no reachable authored composite sale in the witness seeds")
