extends "res://tests/b3_rx33_core_product_window.gd"
## Additional authority comparison. Args: JSON destination, exact checkout SHA.
## Reuses the existing production replay fixtures; native witnesses stay separate.
const PublicMarket = preload("res://src/domain/b3_f2_market.gd")

func run() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size()!=2 or args[1].length()!=40:
		quit(2)
		return
	var ordinary := _ordinary_choices()
	var work := _work_choices()
	var pledge := _pledge_choices()
	var repair_order := _service_choices()
	var commission := _commission_choices()
	var report := {"checkout":args[1],"ordinary":ordinary,"work":work,"pledge":pledge,"repair_order":repair_order,"commission":commission}
	var file := FileAccess.open(args[0],FileAccess.WRITE)
	if file==null:
		quit(1)
		return
	file.store_string(JSON.stringify(report,"\t",true,true)+"\n")
	file.close()
	quit(0 if not ordinary.is_empty() and not work.is_empty() and not pledge.is_empty() and not repair_order.is_empty() and not commission.is_empty() else 1)

func _ordinary_choices() -> Dictionary:
	var fixture := Play.trade_witness(TRADE_ITEM)
	if fixture.is_empty(): return {}
	var entries := {}
	for route: String in ["quick","observed","observed_and_spoken","declined"]:
		var sale := Play.fresh(fixture.source)
		if sale==null or not sale.restore(fixture.buy): return {}
		var seed_value := _fixture_seed(sale)
		var transfer := Play.transfer(sale,TRADE_ITEM)
		if transfer.is_empty(): return {}
		var before := _choice_snapshot(sale,[TRADE_ITEM])
		if route in ["observed","observed_and_spoken"]:
			if not Play.go(sale,"alpha_inspect",{"slot":"wear_detail"}): return {}
			var acquired: Dictionary = sale.alpha_view().get("appraisal",{})
			if not acquired.cards.any(func(card:Dictionary)->bool:return card.slot=="wear_detail"): return {}
			if sale.snapshot().wallets.player!=before.wallet or sale.snapshot().ledger!=before.ledger: return {}
			if route=="observed_and_spoken":
				var actions: Array = acquired.get("statement_actions",{}).get("fact",{}).get("wear_detail",[])
				if actions.is_empty() or not Play.go(sale,"alpha_statement_speak",actions[0]): return {}
		var decision := _negotiation_snapshot(sale)
		if route=="declined":
			if not Play.leave(sale): return {}
		else:
			if not Play.go(sale,"alpha_price_offer",{"amount":transfer.amount}): return {}
			decision = _negotiation_snapshot(sale)
			var agreement: Dictionary = sale.alpha_view().appraisal.accepted
			if not agreement.is_empty():
				transfer.amount = agreement.amount
				if not Play.go(sale,"alpha_trade",transfer) or not Play.go(sale,"alpha_ack_exit"): return {}
			elif not Play.leave(sale):
				return {}
		entries[route] = {"seed":seed_value,"view_at_decision":decision,"before":before,"after":_choice_snapshot(sale,[TRADE_ITEM])}
	var quick: Dictionary = entries.quick.after
	var observed: Dictionary = entries.observed.after
	var declined: Dictionary = entries.declined.after
	if declined.ledger!=entries.declined.before.ledger or declined.wallet!=entries.declined.before.wallet:
		return {}
	return {"routes":entries,"observation_vs_quick":_changes(quick,observed),
		"speech_vs_private_observation":_changes(observed,entries.observed_and_spoken.after),
		"decline_vs_quick":_changes(quick,declined)}

func _work_choices() -> Dictionary:
	var restored := _evening_fixture(true)
	if restored==null: return {}
	var seed_value := _fixture_seed(restored)
	if seed_value!=105: return {}
	var ids: Array[String] = [Composite.ROOT,Composite.BAD,Composite.SPARE]
	var held := Play.fresh(MainSource.content(seed_value))
	if held==null or not held.restore(restored.snapshot()): return {}
	for route: RefCounted in [held,restored]:
		if not Play.sequence(route,["alpha_next_day","alpha_prepare_day","alpha_open"]): return {}
	var before := _choice_snapshot(restored,ids)
	if not _resale_plan_witness(restored) or not Play.sequence(restored,["alpha_ack_exit","alpha_close"]): return {}
	# The held path buys the same spare at its real visit and then leaves stock alone.
	if not Play.reach(held,Composite.SUPPLY): return {}
	var state: Dictionary = held.snapshot()
	var visit: Dictionary = state.visits[Composite.SUPPLY]
	var fit: Dictionary = held.spatial_fit(Composite.SPARE,"player_stock")
	if not fit.get("ok",false): return {}
	var amount := int(visit.prices[Composite.SPARE].VKC)
	if not Play.go(held,"alpha_price_offer",{"amount":amount}) or not Play.go(held,"alpha_trade",{
		"visit_id":Composite.SUPPLY,"item_id":Composite.SPARE,"seller":visit.seller,"buyer":visit.buyer,
		"currency":"VKC","amount":amount,"inventory":"player_stock","x":fit.x,"y":fit.y,"rotated":fit.rotated}):
		return {}
	if not Play.go(held,"alpha_ack_exit") or not Play.advance(held) or not Play.go(held,"alpha_close"): return {}
	var kept := _choice_snapshot(held,ids)
	var sold := _choice_snapshot(restored,ids)
	if kept.articles.get(Composite.ROOT,{}).get("inventory")!="player_stock": return {}
	if sold.articles.get(Composite.BAD,{}).get("inventory")!="player_stock": return {}
	if sold.articles.get(Composite.ROOT,{}).get("owner")=="player": return {}
	if sold.articles[Composite.ROOT].provenance!=kept.articles[Composite.ROOT].provenance: return {}
	return {"seed":seed_value,"before":before,"stock_hold":kept,"repair_and_resale":sold,"changes":_changes(kept,sold)}

func _pledge_choices() -> Dictionary:
	for number: int in range(101,125):
		var accepted := Play.fresh(MainSource.content(number))
		if accepted==null or not Play.go(accepted,"alpha_open") or not Play.advance(accepted): return {}
		if "watch_a" not in accepted.snapshot().alpha_shop.random_visits.plan or not Play.reach(accepted,"watch_a"): continue
		var declined := Play.fresh(MainSource.content(number))
		if declined==null or not declined.restore(accepted.snapshot()): return {}
		var before := _choice_snapshot(accepted,["WAT02"])
		if not Play.go(accepted,"week_pledge") or not Play.go(accepted,"alpha_ack_exit") or not Play.leave(declined): return {}
		var due := int(accepted.snapshot().alpha_shop.week_pawn.due)
		for day: int in range(2,due):
			if not Play.advance(accepted) or not Play.advance(declined): return {}
		if not Play.go(accepted,"alpha_close") or not Play.go(declined,"alpha_close"): return {}
		var before_repayment := _choice_snapshot(accepted,["WAT02"])
		if not Play.go(accepted,"week_redeem"): return {}
		var after := _choice_snapshot(accepted,["WAT02"])
		var no_pledge := _choice_snapshot(declined,["WAT02"])
		if after.pledge.status!="redeemed" or after.articles.WAT02.provenance!=before.articles.WAT02.provenance: return {}
		return {"seed":number,"before":before,"pledged_at_close":before_repayment,"redeemed":after,
			"declined":no_pledge,"changes":_changes(no_pledge,after)}
	return {}

func _service_choices() -> Dictionary:
	var accepted := _lab_service_fixture()
	if accepted==null: return {}
	var seed_value := _fixture_seed(accepted)
	var declined := Play.fresh(Lab.content(seed_value))
	if declined==null or not declined.restore(accepted.snapshot()): return {}
	var job_id := ""
	for job: Dictionary in accepted.alpha_view().services.entries:
		if job.item_id==SERVICE_ITEM and job.can_accept:
			job_id = str(job.job_id)
			break
	if job_id.is_empty(): return {}
	var before := _choice_snapshot(accepted,[SERVICE_ITEM])
	if not Play.go(accepted,"alpha_service_accept",{"job_id":job_id}) or not Play.go(declined,"alpha_service_decline",{"job_id":job_id}): return {}
	for route: RefCounted in [accepted,declined]:
		if not Play.leave(route) or not Play.sequence(route,["alpha_close","alpha_settle"]): return {}
	var item := {"job_id":job_id,"item_id":SERVICE_ITEM}
	var preview: Dictionary = accepted.spatial_action_preview("alpha_service_repair",item)
	if not preview.get("ok",false) or not Play.go(accepted,"alpha_service_repair",item): return {}
	var custody := _choice_snapshot(accepted,[SERVICE_ITEM])
	var no_service := _choice_snapshot(declined,[SERVICE_ITEM])
	if custody.articles[SERVICE_ITEM].owner!=before.articles[SERVICE_ITEM].owner or custody.articles[SERVICE_ITEM].custodian!="player": return {}
	return {"seed":seed_value,"before":before,"accepted_and_repaired":custody,"declined":no_service,
		"actual_repair_wallet_delta":{"VKC":preview.VKC,"USD":preview.USD},"changes":_changes(no_service,custody)}

func _commission_choices() -> Dictionary:
	var searched := [105,109,113]
	for number: int in searched:
		var shop := Play.fresh(MainSource.content(number))
		if shop==null or not Play.go(shop,"alpha_open"): return {}
		for day: int in range(1,8):
			while int(shop.alpha_view().remaining)>0:
				if not Play.next_customer(shop): return {}
				for order: Dictionary in shop.alpha_view().commissions.entries:
					if not order.can_accept: continue
					var decline := Play.fresh(MainSource.content(number))
					if decline==null or not decline.restore(shop.snapshot()): return {}
					var ids: Array[String] = []
					ids.assign(order.get("reserve_options",[]))
					var before := _choice_snapshot(shop,ids)
					var payload := {"request_id":str(order.request_id)}
					if not Play.go(shop,"alpha_commission_accept",payload) or not Play.go(decline,"alpha_commission_decline",payload): return {}
					var accepted := _choice_snapshot(shop,ids)
					var refused := _choice_snapshot(decline,ids)
					if accepted.wallet!=before.wallet or refused.wallet!=before.wallet or accepted.ledger!=before.ledger or refused.ledger!=before.ledger:
						return {}
					return {"seed":number,"day":day,"request":order.request_id,"before":before,
						"accepted":accepted,"declined":refused,"changes":_changes(refused,accepted)}
				if not Play.leave(shop): return {}
			if day<7 and not Play.advance(shop): return {}
	return {"status":"no_authored_accept_option_in_played_routes","searched_seeds":searched}

func _fixture_seed(shop: RefCounted) -> int:
	return int(shop.snapshot().alpha_shop.profile.get("visit_random",{}).get("seed",-1))

func _negotiation_snapshot(shop: RefCounted) -> Dictionary:
	var view: Dictionary = shop.alpha_view()
	var appraisal: Dictionary = view.get("appraisal",{})
	return {"visit":view.active.get("id",""),"offers":appraisal.get("offers",[]),"observations":appraisal.get("cards",[]),
		"published":appraisal.get("public_statements",[]),"claims":appraisal.get("customer_claims",[]),
		"npc_reply":view.get("npc_context",{}).get("latest_spoken",{})}

func _choice_snapshot(shop: RefCounted,ids: Array[String]) -> Dictionary:
	var state: Dictionary = shop.snapshot()
	var view: Dictionary = shop.alpha_view()
	var articles := {}
	for id: String in ids:
		var item: Dictionary = state.items.get(id,{})
		if item.is_empty(): continue
		articles[id] = {"owner":item.owner_id,"custodian":item.custodian_id,"inventory":item.inventory,
			"parent":item.parent_id,"provenance":item.provenance_id,"basis":item.basis}
	return {"day":view.day,"phase":view.phase,"wallet":state.wallets.player,"ledger":state.ledger,
		"articles":articles,"day_receipt":DayReceipt.project(state,int(view.day)),
		"local_trade_flow":view.get("local_trade_flow",{}),"news":view.get("news",[]),
		"market_rows":PublicMarket.public_market_rows(state,"en"),
		"pledge":state.alpha_shop.get("week_pawn",{}),"service_terms":view.services.get("entries",[]),
		"commission_terms":view.commissions.get("entries",[])}

func _changes(before: Dictionary,after: Dictionary) -> Dictionary:
	var changes := {"wallet_delta":{"VKC":int(after.wallet.VKC)-int(before.wallet.VKC),
		"USD":int(after.wallet.USD)-int(before.wallet.USD)}}
	for key: String in ["ledger","articles","day_receipt","local_trade_flow","news","market_rows","pledge","service_terms","commission_terms"]:
		changes[key] = before[key]!=after[key]
	return changes
