extends SceneTree
## Replay an existing authored seed through real GameSession commands.
## Args: receipt JSON, immutable checkout SHA, main|lab, numeric seed.
const Play = preload("res://tests/fixtures/b3_campaign_play.gd")
const Main = preload("res://src/content/b3_integrated_campaign_seed.gd")
const Lab = preload("res://src/content/b3_rx2_campaign_seed.gd")
const Catalog = preload("res://src/domain/b3_integrated_catalog.gd")

func _initialize() -> void:
	_run.call_deferred()

func _run() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size()!=4 or args[2] not in ["main","lab"] or not args[3].is_valid_int():
		quit(2)
		return
	var seed_value := args[3].to_int()
	var source := Main.content(seed_value) if args[2]=="main" else Lab.content(seed_value)
	var session := Play.fresh(source)
	if session==null or not Play.go(session,"alpha_open"):
		quit(1)
		return
	var days := _week(session,args[2]=="lab")
	var file := FileAccess.open(args[0],FileAccess.WRITE)
	if file:
		file.store_string(JSON.stringify({"sha":args[1],"host":args[2],"seed":seed_value,"days":days},"",true,true))
	if days.size()!=7: printerr("FAIL: incomplete real replay, days=",days.size())
	quit(0 if days.size()==7 and file!=null else 1)

# RX2 can choose a different real shelf article and expose a dynamic quote.
# The older catalog fixture's visit.prices[planned_id] is not that contract.
func _lab_transfer(session: RefCounted, view: Dictionary, state: Dictionary) -> Dictionary:
	var appraisal: Dictionary = view.get("appraisal",{})
	if appraisal.is_empty(): return {}
	var selected := str(appraisal.get("item_id",""))
	var quote: Dictionary = appraisal.get("rx2_quote",{})
	var visit: Dictionary = state.visits[view.active.id]
	if not state.items.has(selected) or quote.get("currency")!="VKC" or int(quote.get("amount",0))<=0:
		printerr("FAIL: missing actual selected article or RX2 public quote at ",view.active.id)
		return {"invalid":true}
	var destination := "player_stock" if appraisal.we_buy else str(visit.buyer)+"_grid"
	var fit: Dictionary = session.spatial_fit(selected,destination)
	if not fit.get("ok",false): return {}
	return {"visit_id":view.active.id,"item_id":selected,"seller":visit.seller,"buyer":visit.buyer,
		"currency":quote.currency,"amount":int(quote.amount),"inventory":destination,"x":fit.x,"y":fit.y,"rotated":fit.rotated}

func _week(session: RefCounted, lab: bool) -> Array:
	var days: Array = []
	for day: int in range(1,8):
		var started: Dictionary = session.snapshot()
		var visits: Array = []
		while int(session.alpha_view().remaining)>0:
			if not Play.next_customer(session): return days
			var view: Dictionary = session.alpha_view()
			var state: Dictionary = session.snapshot()
			var id := str(view.active.id)
			var represented := Catalog.visit_item(state.alpha_shop.profile,id)
			var receipt := {}
			if not represented.is_empty() and (lab or state.items.has(represented)):
				var trade := _lab_transfer(session,view,state) if lab else Play.transfer(session,represented)
				if trade.get("invalid",false): return days
				if not trade.is_empty() and state.wallets[trade.buyer].VKC>=trade.amount:
					if not Play.go(session,"alpha_price_offer",{"amount":trade.amount}): return days
					var reply: Dictionary = session.alpha_view().appraisal
					if lab and reply.get("accepted",{}).is_empty() and not reply.get("offers",[]).is_empty():
						var last: Dictionary = reply.offers.back()
						if last.get("response")=="countered" and int(last.get("counter_amount",0))>0 and state.wallets[trade.buyer].VKC>=int(last.counter_amount):
							if not Play.go(session,"alpha_rx2_accept_counter",{"offer_action_id":last.offer_action_id}): return days
					var response: Dictionary = session.alpha_view().appraisal.get("accepted",{})
					if not response.is_empty():
						trade.amount = response.amount
						if not Play.go(session,"alpha_trade",trade) or not Play.go(session,"alpha_ack_exit"): return days
						receipt = session.snapshot().ledger.back()
						if trade.buyer=="player":
							var traded_id := str(trade.item_id)
							var fit: Dictionary = session.spatial_fit(traded_id,"storefront_grid")
							if fit.get("ok",false) and not Play.display(session,traded_id): return days
			if receipt.is_empty() and not Play.leave(session): return days
			visits.append({"visit":id,"receipt":receipt,"result":session.snapshot()})
		if not Play.sequence(session,["alpha_close","alpha_settle"]): return days
		days.append({"day":day,"opened":started,"visits":visits,"closed":session.snapshot()})
		print("RX33_WEEK_DAY ",day," actual_visits=",visits.size()," actual_trades=",visits.filter(func(row:Dictionary)->bool:return not row.receipt.is_empty()).size())
		if day<7 and not Play.sequence(session,["alpha_next_day","alpha_prepare_day","alpha_open"]): return days
	return days
