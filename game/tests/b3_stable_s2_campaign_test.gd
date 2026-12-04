extends "res://tests/b3_rx37_card_price_test.gd"
## Args: report-file checkout-sha game-tree.
## Use authored v5 profiles and accepted production commands to buy, repair, and resell one article.
const Market = preload("res://src/domain/b3_f2_market.gd")
const Slots = preload("res://src/content/b3_campaign_slots.gd")
const Host = preload("res://src/presentation/b3_rx_shop.gd")
const Counter = preload("res://src/presentation/b3_rx_counter.gd")
const StableWitness = preload("res://tests/fixtures/b3_stable_witness.gd")


func _run() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() != 3 or args[1].length() != 40 or args[2].length() != 40:
		quit(2)
		return
	var route := _campaign_route()
	if _check(not route.is_empty(), "find an authored v5 purchase and funded resale of the same naturally faulty item"):
		route = _appraise_repair_resell(route)
	if not StableWitness.write(args[0],args[1],args[2],
			{"checks":checks,"failures":failures,"route":route}):
		_check(false, "write actual command route and exact checkout identity")
	print("B3_STABLE_S2_CAMPAIGN: ",checks," checks, ",failures," failures")
	quit(0 if not route.is_empty() and failures == 0 else 1)

func _campaign_route() -> Dictionary:
	var buy_id := Catalog.visit_id(TRADE_ITEM, true)
	var sale_id := Catalog.visit_id(TRADE_ITEM, false)
	for seed: int in range(101, 181):
		var source := Campaign.content(seed, Campaign.GUIDE_DECK_VERSION)
		if source.is_empty() or not source.state.items.has(TRADE_ITEM) or source.state.items[TRADE_ITEM].functional:
			continue
		var buy_day := int(float(source.state.visits[buy_id].opens) / 1440.0) + 1
		var sale_day := int(float(source.state.visits[sale_id].opens) / 1440.0) + 1
		var shop := Play.fresh(source)
		if shop == null or not Play.go(shop, "alpha_open") or not _advance_to(shop, buy_day):
			continue
		if buy_id not in shop.snapshot().alpha_shop.random_visits.plan or not Play.reach(shop, buy_id):
			continue
		var at_buy: Dictionary = shop.snapshot()
		var transfer := _transfer(shop)
		if transfer.is_empty() or not Play.go(shop, "alpha_trade", transfer) or not Play.go(shop, "alpha_ack_exit") or not Play.display(shop, TRADE_ITEM):
			continue
		if not _advance_to(shop, sale_day) or sale_id not in shop.snapshot().alpha_shop.random_visits.plan or not Play.reach(shop, sale_id):
			continue
		var buy_quote := int(at_buy.visits[buy_id].prices[TRADE_ITEM].VKC)
		var sell_quote := int(shop.snapshot().visits[sale_id].prices[TRADE_ITEM].VKC)
		if buy_quote == Catalog.price_basis(source.alpha_profile, buy_id) and sell_quote == int(_price(shop).base):
			continue
		return {"source":source,"at_buy":at_buy,"seed":seed,"sale_day":sale_day}
	return {}

func _advance_to(shop: RefCounted, day: int) -> bool:
	while int(shop.alpha_view().day) < day:
		if not Play.advance(shop):
			return false
	return true

func _publish_fact(shop: RefCounted, slot: String) -> bool:
	return Play.go(shop, "alpha_inspect", {"slot":slot}) and (
		Play.go(shop, "alpha_card_toggle", {"slot":slot,"selected":true})) and _speak(shop, "fact", slot)

func _surface_sweep(shop: RefCounted, other_rate: int) -> Dictionary:
	var opening := _price(shop)
	var base := int(opening.base)
	var money := _financial(shop)
	var readings := {}
	if not Play.go(shop, "alpha_inspect", {"slot":"wear_detail"}):
		return {}
	for sample: Array in [["minimal",0],["moderate",-10],["severe",-25]]:
		var before := _price(shop)
		if not _check(_hypothesis(shop, "exterior", sample[0]) and _price(shop) == before and _financial(shop) == money,
			"ST-04 private exterior choice changes no price, settlement or inventory"):
			return {}
		var speech := _action(shop, "hypothesis", "exterior")
		if not _check(not speech.is_empty() and not str(speech.get("evidence_id","")).is_empty() and Play.go(shop, "alpha_statement_speak", speech),
			"ST-04 same public surface supports explicit " + sample[0] + " statement"):
			return {}
		var price := _price(shop)
		readings[sample[0]] = price.amount
		if not _check(price.base == base and price.amount == CardPrice.amount(base, int(sample[1]) + other_rate)
			and price.last.response == "accepted" and price.last.delta == price.amount - before.amount and _financial(shop) == money,
			"ST-04 latest exterior replaces the prior correction, including cap, rounding and actual delta"):
			return {}
		if not _reject(shop, "alpha_statement_speak", speech, "alpha_statement_reference"):
			return {}
	if not _check(_speak(shop, "hypothesis", "exterior", "withdraw") and _price(shop).amount == opening.amount
		and _price(shop).last.response == "withdrawn" and _financial(shop) == money,
		"ST-04 withdrawal removes only the exterior adjustment"):
		return {}
	return readings

func _appraise_repair_resell(route: Dictionary) -> Dictionary:
	var source: Dictionary = route.source
	var shop := Play.fresh(source)
	if shop == null or not shop.restore(route.at_buy):
		return {}
	var purchase := Catalog.visit_id(TRADE_ITEM, true)
	var sale := Catalog.visit_id(TRADE_ITEM, false)
	var original: Dictionary = shop.snapshot()
	var buy_opening := _price(shop)
	var model := str(original.items[TRADE_ITEM].def_id)
	if not Play.go(shop, "alpha_inspect", {"slot":"identity"}) or not _hypothesis(shop, "identity", model):
		return {}
	var identity := _action(shop, "hypothesis", "identity")
	if identity.is_empty() or not Play.go(shop, "alpha_statement_speak", identity) or not _speak(shop, "hypothesis", "identity", "withdraw"):
		return {}
	if not _publish_fact(shop, "function_detail"):
		return {}
	var buying := _surface_sweep(shop, -25)
	if buying.is_empty() or not _speak(shop, "hypothesis", "exterior"):
		return {}
	var buy := _transfer(shop)
	if buy.is_empty() or not Play.go(shop, "alpha_trade", buy) or not Play.sequence(shop, ["alpha_ack_exit","alpha_close","alpha_settle"]):
		return {}
	var before_repair: Dictionary = shop.snapshot()
	var repair_action := Play.command(shop, "spatial_restore_item", {"item_id":TRADE_ITEM,"actor":"player"})
	if not _check(not before_repair.items[TRADE_ITEM].functional and shop.execute(repair_action).get("ok", false), "ST-03 existing evening work restores purchased specimen"):
		return {}
	var repaired: Dictionary = shop.snapshot()
	var repair_cost := int(repaired.object_events.back().expenses.VKC)
	if not _check(repaired.items[TRADE_ITEM].functional and repaired.revision == before_repair.revision + 1
		and repaired.items[TRADE_ITEM].basis.VKC == int(buy.amount) + repair_cost
		and repaired.wallets.player.VKC == before_repair.wallets.player.VKC - repair_cost
		and shop.execute(repair_action).get("ok", false) and shop.snapshot() == repaired,
		"ST-02/03 repair receipt, real costs and accumulated basis are exact"):
		return {}
	if not Play.display(shop, TRADE_ITEM) or not Play.sequence(shop, ["alpha_next_day","alpha_prepare_day","alpha_open"]) or not _advance_to(shop, route.sale_day) or not Play.reach(shop, sale):
		return {}
	var sale_at: Dictionary = shop.snapshot()
	var v: Dictionary = shop.alpha_view()
	var sale_opening := _price(shop)
	var history: Dictionary = shop.alpha_item_history(TRADE_ITEM, sale)
	var prior: Array = history.get("prior_statements", [])
	if not _check(v.appraisal.item_id == TRADE_ITEM and v.appraisal.cards.is_empty() and v.appraisal.public_statements.is_empty()
		and sale_at.items[TRADE_ITEM].provenance_id == original.items[TRADE_ITEM].provenance_id
		and history.work_records.size() == 1 and not prior.is_empty()
		and shop.alpha_item_history("R001", sale).get("prior_statements",[]).is_empty(),
		"ST-03 same ID returns to an existing second counter visit with fresh appraisal and unchanged prior history"):
		return {}
	if not _reject(shop, "alpha_statement_speak", identity, "alpha_statement_scope"):
		return {}
	var host := Host.new()
	var projection := {"observations":{},"judgments":{},"card_slots":v.appraisal.card_slots}
	host._rx_guide_identification(projection, prior, v.appraisal.public_statements)
	host.free()
	var found: Array = projection.identity_candidates
	if not _check(found.size() == 1 and found[0].id == model and found[0].source == "prior_hypothesis"
		and found[0].get("record_status") == "withdrawn" and found[0].texture == null,
		"ST-03 actual withdrawn opinion remains a labeled historical extract without current identification art"):
		return {}
	var counter := Counter.new()
	counter.set("_view", {"language":"en"})
	var origin := str(counter.call("_guide_source_caption", {"origin":{
		"identification":found[0].source,"record_status":found[0].record_status}}))
	counter.free()
	if not _check(origin.contains("Earlier visit hypothesis") and origin.contains("Statement withdrawn"),
		"ST-03 filed extract retains the correction status of its historical source"):
		return {}
	if not _publish_fact(shop, "function_detail"):
		return {}
	var renewed: Dictionary = shop.alpha_view().appraisal
	if not _check(renewed.public_statements.size() == 1 and renewed.public_statements[0].value == "serviceable"
		and prior.any(func(row: Dictionary) -> bool: return row.slot == "function_detail" and row.value == "inoperable")
		and shop.alpha_item_history(TRADE_ITEM, sale).prior_statements == prior,
		"ST-03 new public function result differs from earlier fault without rewriting it"):
		return {}
	var selling := _surface_sweep(shop, 10)
	if selling.is_empty():
		return {}
	var buy_quote := int(original.visits[purchase].prices[TRADE_ITEM].VKC)
	var sell_quote := int(sale_at.visits[sale].prices[TRADE_ITEM].VKC)
	var flows := Market.market_history(sale_at, int(v.day))
	var market := Catalog.market_key(source.alpha_profile, TRADE_ITEM)
	if not _check(buy_opening.source == "model_reference" and buy_opening.base == Catalog.price_basis(source.alpha_profile, purchase)
		and sale_opening.source == "model_reference" and sale_opening.base == Catalog.price_basis(source.alpha_profile, sale)
		and (buy_quote != buy_opening.base or sell_quote != sale_opening.base)
		and int(flows.flows.get(market,0)) == -1 and int(flows.counts.get(market,0)) == 1
		and v.get("market_bulletin","").length() > 0 and not v.has("customer_bid_vkc"),
		"ST-05 real market data/admission and visit-local registered base stay distinct"):
		return {}
	# Settle the sale on a fresh explicit minimal statement after withdrawal.
	if not _hypothesis(shop, "exterior", "minimal") or not _speak(shop, "hypothesis", "exterior"):
		return {}
	var sell := _transfer(shop)
	if sell.is_empty():
		return {}
	var before_sale: Dictionary = shop.snapshot()
	var settle := Play.command(shop, "alpha_trade", sell)
	if not _check(shop.execute(settle).get("ok", false), "ST-04/05 actual sale at the displayed final terms"):
		return {}
	var sold: Dictionary = shop.snapshot()
	var report: Dictionary = sold.ledger.back()
	if not _check(report.amounts.VKC == sell.amount and report.basis.VKC == int(buy.amount) + repair_cost
		and sold.wallets[sell.buyer].VKC == before_sale.wallets[sell.buyer].VKC - int(sell.amount)
		and sold.items[TRADE_ITEM].owner_id == sell.buyer and sold.items[TRADE_ITEM].provenance_id == original.items[TRADE_ITEM].provenance_id
		and shop.execute(settle).get("ok",false) and shop.snapshot() == sold
		and _reject(shop, "alpha_trade", sell, "alpha_trade_phase"),
		"ST-02/04 settled price, cash, identity and basis commit once"):
		return {}
	var authorized_return: bool = sold.visits.values().any(func(visit: Dictionary) -> bool:
		return visit.get("seller") == sell.buyer and visit.prices.has(TRADE_ITEM) and not visit.scope.completed)
	if not _check(not authorized_return, "ST-03 v5 catalog route contains a later resale visit but no authorized post-sale reacquisition"):
		return {}
	if not Play.go(shop, "alpha_ack_exit") or not _advance_to(shop, 7) or not Play.sequence(shop, ["alpha_close","alpha_settle","alpha_next_day"]):
		return {}
	var final: Dictionary = shop.snapshot()
	var final_history: Dictionary = shop.alpha_item_history(TRADE_ITEM)
	var cold := Play.fresh(source)
	var disk := SaveRepo.new("user://zt_rebuild/stable_s2_week_%d" % Time.get_ticks_usec())
	var capacity: Dictionary = shop.save_capacity_view()
	if not _check(final.alpha_shop.phase == "COMPLETE" and final.alpha_shop.settled_days.size() == 7
		and final.items.size() <= 128 and capacity.fits and capacity.bytes > 0 and capacity.limit_bytes == null and not capacity.limited
		and disk.save_session(shop, Slots.KEY).get("ok",false) and disk.load_session(cold, Slots.KEY).get("ok",false)
		and cold.snapshot() == final and cold.alpha_item_history(TRADE_ITEM) == final_history
		and cold.execute(settle).get("ok",false) and cold.snapshot() == final,
		"ST-06 complete v5 week with exact cold replay, history, active-item guard and durable idempotence"):
		return {}
	return {"seed":route.seed,"item":TRADE_ITEM,"purchase_market_quote":buy_quote,"sale_market_quote":sell_quote,
		"purchase_base":buy_opening,"sale_base":sale_opening,"purchase_sweep":buying,"sale_sweep":selling,
		"actual_purchase":buy.amount,"actual_sale":sell.amount,"repair_cost":repair_cost,
		"actual_margin":int(report.amounts.VKC)-int(report.basis.VKC),"envelope_bytes":capacity.bytes,
		"active_items":final.items.size(),"final_revision":final.revision}
