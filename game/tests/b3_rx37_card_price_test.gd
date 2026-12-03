extends SceneTree
## CP01–CP09, CP11–CP12. Run against the exact candidate and keep the JSON witness.
const Play = preload("res://tests/fixtures/b3_campaign_play.gd")
const Campaign = preload("res://src/content/b3_integrated_campaign_seed.gd")
const Catalog = preload("res://src/domain/b3_integrated_catalog.gd")
const Composite = preload("res://src/domain/b3_f3_composite_trial.gd")
const CardPrice = preload("res://src/domain/b3_card_price.gd")
const SeedAuthority = preload("res://src/content/alpha_b3_seed_authority.gd")
const SaveRepo = preload("res://src/persistence/save_repository.gd")
const Format = preload("res://src/domain/snapshot_format.gd")
const Lab = preload("res://src/content/b3_rx2_campaign_seed.gd")
const RADIO_VISIT := "visit_g01"
const TRADE_ITEM := "CS20"

var checks := 0
var failures := 0

func _initialize() -> void:
	_run.call_deferred()

func _check(ok: bool,label: String) -> bool:
	checks += 1
	if not ok:
		failures += 1
		printerr("RX3.7: ",label)
	return ok

func _source(number: int=105) -> Dictionary:
	return Campaign.content(number,Campaign.CARD_PRICE_VERSION)

func _open(source: Dictionary,visit: String=RADIO_VISIT) -> RefCounted:
	var shop := Play.fresh(source)
	if shop==null or not Play.go(shop,"alpha_open") or not Play.reach(shop,visit): return null
	return shop

func _price(shop: RefCounted) -> Dictionary:
	return shop.alpha_view().get("appraisal",{}).get("card_price",{})

func _financial(shop: RefCounted) -> Dictionary:
	var state: Dictionary = shop.snapshot()
	return {"wallets":state.wallets,"ledger":state.ledger,"items":state.items,"visits":state.visits}

func _hypothesis(shop: RefCounted,slot: String,value: String) -> bool:
	return Play.go(shop,"alpha_hypothesis",{"slot":slot,"judgment":value})

func _action(shop: RefCounted,kind: String,slot: String,op: String="",evidence: bool=true) -> Dictionary:
	var app: Dictionary = shop.alpha_view().appraisal
	var actions: Array = app.get("statement_actions",{}).get(kind,{}).get(slot,[])
	for candidate: Dictionary in actions:
		if op=="withdraw":
			if candidate.op=="withdraw": return candidate
			continue
		if candidate.op=="withdraw" or (not op.is_empty() and candidate.op!=op): continue
		if not evidence and not str(candidate.get("evidence_id","")).is_empty(): continue
		return candidate
	return {}

func _speak(shop: RefCounted,kind: String,slot: String,op: String="",evidence: bool=true) -> bool:
	var p := _action(shop,kind,slot,op,evidence)
	return not p.is_empty() and Play.go(shop,"alpha_statement_speak",p)

func _transfer(shop: RefCounted) -> Dictionary:
	var a: Dictionary = shop.alpha_view().appraisal
	var p := _price(shop)
	if p.is_empty(): return {}
	var state: Dictionary = shop.snapshot()
	var id: String = state.alpha_shop.active
	var visit: Dictionary = state.visits[id]
	var grid: String = "player_stock" if a.we_buy else str(visit.buyer)+"_grid"
	var position: Dictionary = shop.spatial_fit(a.item_id,grid)
	if not position.get("ok",false): return {}
	return {"visit_id":id,"item_id":a.item_id,"buyer":visit.buyer,"seller":visit.seller,"inventory":grid,
		"x":position.x,"y":position.y,"rotated":position.rotated,"currency":p.currency,"amount":p.amount}

func _reject(shop: RefCounted,kind: String,payload: Dictionary,error: String) -> bool:
	var before: Dictionary = shop.snapshot()
	var r: Dictionary = shop.execute(Play.command(shop,kind,payload))
	return _check(not r.ok and r.error==error and shop.snapshot()==before,kind+" rejected atomically as "+error)

func _quick_and_private() -> void:
	var source := _source()
	var quick := _open(source)
	if not _check(quick!=null,"CP01 active opening radio in v4"): return
	var original: Dictionary = quick.snapshot()
	var p := _price(quick)
	if not _check(p.get("base")==original.visits[RADIO_VISIT].prices.R001.VKC and p.get("amount")==p.base
		and p.get("source")=="opening_quote" and p.get("day")==1,"CP01 authored fallback quote and date"): return
	var deal := _transfer(quick)
	var settle_command := Play.command(quick,"alpha_trade",deal)
	if not _check(not deal.is_empty() and quick.execute(settle_command).ok,"CP01 uninspected sale settles at opening quote"): return
	var settled: Dictionary = quick.snapshot()
	_check(settled.ledger.size()==original.ledger.size()+1 and settled.ledger.back().amounts.VKC==p.base
		and settled.items.R001.owner_id=="player" and settled.items.R001.basis.VKC==p.base
		and settled.wallets.player.VKC==original.wallets.player.VKC-p.base,"CP06 actual item, wallet, basis and ledger")
	_check(quick.execute(settle_command).ok and quick.snapshot()==settled,"CP07 same settlement receipt replays without a second transfer")
	var decline := Play.fresh(source)
	if not _check(decline!=null and decline.restore(original),"CP01 restore identical starting visit"): return
	var same := _financial(decline)
	_check(Play.go(decline,"alpha_finish_customer") and _financial(decline)==same,"CP01 decline leaves finances and merchandise unchanged")
	var private := Play.fresh(source)
	if not _check(private!=null and private.restore(original),"CP02 restore private path"): return
	var finances := _financial(private)
	_check(_hypothesis(private,"exterior","moderate") and _hypothesis(private,"exterior","severe") and _hypothesis(private,"exterior","unknown")
		and _financial(private)==finances and _price(private)==p and private.alpha_view().appraisal.public_statements.is_empty(),
		"CP02 private selection, replacement and defer have no price or public effects")
	_reject(private,"alpha_price_offer",{"amount":p.amount},"alpha_card_price_only")
	var wrong := _transfer(private)
	wrong.amount += 1
	_reject(private,"alpha_trade",wrong,"alpha_card_price_changed")
	var impostor := _transfer(private)
	impostor.seller = "player"
	_reject(private,"alpha_trade",impostor,"alpha_trade_actor")
	var missing := _transfer(private)
	missing.x = 99
	_reject(private,"alpha_trade",missing,"inventory_placement")
	var broke_source := _source()
	# The authored FX source requires the initial balance to cover its 30 VKC quote.
	# Preserve that seed invariant, then prove the actual radio is unaffordable.
	broke_source.state.wallets.player.VKC = int(broke_source.alpha_profile.fx_profile.give_amount)
	var broke := _open(broke_source)
	if _check(broke!=null,"CP07 valid underfunded source reaches seller"):
		var broke_terms := _transfer(broke)
		if _check(not broke_terms.is_empty() and int(broke.snapshot().wallets.player[broke_terms.currency])<int(broke_terms.amount),"CP07 actual negotiated amount exceeds available funds"):
			_reject(broke,"alpha_trade",broke_terms,"insufficient_funds")

func _speech_and_replay() -> void:
	var source := _source()
	var shop := _open(source)
	if not _check(shop!=null,"CP03 fixture opens"): return
	var base := int(_price(shop).base)
	var money := _financial(shop)
	if not _check(Play.go(shop,"alpha_inspect",{"slot":"wear_detail"}) and Play.go(shop,"alpha_inspect",{"slot":"function_detail"})
		and _hypothesis(shop,"exterior","severe"),"CP03 independently observed wear and function"): return
	var a: Dictionary = shop.alpha_view().appraisal
	var inspected: Dictionary = a.cards.filter(func(row: Dictionary)->bool:return row.slot=="function_detail")[0]
	var observed_function := str(inspected.value)
	var function_rate := 10 if observed_function=="serviceable" else -25
	var start: Dictionary = shop.snapshot()
	var alternative := Play.fresh(source)
	if not _check(alternative!=null and alternative.restore(start),"CP03 alternate order same opening state"): return
	var normal := _action(shop,"hypothesis","exterior")
	if not _check(not normal.is_empty() and not str(normal.evidence_id).is_empty()
		and Play.go(shop,"alpha_statement_speak",normal) and _price(shop).amount==CardPrice.amount(base,-25)
		and _price(shop).last.delta==int(_price(shop).amount)-base and _financial(shop)==money,
		"CP03 actual signed price delta with no movement of money or assets"): return
	_reject(shop,"alpha_statement_speak",normal,"alpha_statement_reference")
	var before_function := int(_price(shop).amount)
	_check(_speak(shop,"fact","function_detail") and _price(shop).amount==CardPrice.amount(base,-25+function_rate)
		and _price(shop).last.delta==int(_price(shop).amount)-before_function,"CP03 function and exterior are independent")
	_check(_speak(alternative,"fact","function_detail") and _speak(alternative,"hypothesis","exterior")
		and _price(shop).amount==_price(alternative).amount,"CP03 same final elements in different orders")
	var wrong := "inoperable" if observed_function=="serviceable" else "serviceable"
	var current := int(_price(shop).amount)
	_check(_hypothesis(shop,"function_detail",wrong) and _price(shop).amount==current,
		"CP04 private correction preserves the existing public price")
	_check(_speak(shop,"hypothesis","function_detail","correct") and _price(shop).last.response=="rebutted"
		and _price(shop).last.value==observed_function and _price(shop).amount==CardPrice.amount(base,-25),
		"CP05 correction is disputed by the disclosed reading and replaces the old price contribution")
	_check(_speak(shop,"hypothesis","exterior","withdraw") and _price(shop).amount==base
		and shop.alpha_view().appraisal.public_statements.size()==4,"CP04 withdrawal reverses price and retains history")
	_check(_speak(shop,"hypothesis","exterior","",false) and _price(shop).last.response=="held"
		and _price(shop).amount==base,"CP05 excluded private observation supplies no new support")
	_check(_speak(shop,"fact","wear_detail") and _price(shop).amount==base
		and shop.alpha_view().npc_context.latest_spoken.value=="surface_observed","CP05 visual fact never speaks hidden numeric wear")
	_check(_speak(shop,"hypothesis","exterior","correct",false) and _price(shop).amount==CardPrice.amount(base,-25),
		"CP05 previous public observation supports a later surface impression")
	_check(_speak(shop,"hypothesis","exterior","withdraw") and shop.alpha_view().appraisal.card_statement_limit,
		"CP04 eight statements exhaust the existing limit")
	_check(_action(shop,"fact","function_detail").is_empty() and not _transfer(shop).is_empty(),
		"CP04 limit leaves transaction available")
	_replay_fixture(source,alternative)

func _replay_fixture(source: Dictionary,shop: RefCounted) -> void:
	var root_path := "user://zt_rebuild/rx37_authority_%d"%Time.get_ticks_usec()
	var repo := SaveRepo.new(root_path)
	var slot := SeedAuthority.PRODUCT_SLOT
	if not _check(repo.save_session(shop,slot).get("ok",false),"CP08 write first schema-3 generation"): return
	var before: Dictionary = shop.snapshot()
	var price := _price(shop)
	var selected := SeedAuthority.select_seed(root_path,slot)
	var restored := Play.fresh(source)
	_check(selected.get("campaign_version")==Campaign.CARD_PRICE_VERSION and restored!=null
		and repo.load_session(restored,slot).get("ok",false) and restored.snapshot()==before
		and _price(restored)==price and restored.alpha_view().appraisal.public_statements==shop.alpha_view().appraisal.public_statements,
		"CP08 cold load of active visit preserves exact profile, speech and price")
	if not _check(Play.go(shop,"alpha_finish_customer") and repo.save_session(shop,slot).get("ok",false),"CP08 second generation"): return
	for generation: String in ["a","b"]:
		var path := root_path.path_join(slot+"."+generation+".json")
		var raw: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(path))
		if raw.revision==before.revision: continue
		var file := FileAccess.open(path,FileAccess.WRITE)
		if file!=null:
			file.store_string("{damaged")
			file.close()
	_check(repo.load_session(restored,slot).get("ok",false) and restored.snapshot()==before and _price(restored)==price,
		"CP08 damaged newest generation recovers prior active visit")

func _matching_seller_and_buyer() -> Dictionary:
	for number: int in range(101,181):
		var source := _source(number)
		if not source.state.items.has(TRADE_ITEM) or source.state.items[TRADE_ITEM].functional: continue
		var shop := Play.fresh(source)
		if shop==null or not Play.go(shop,"alpha_open"): continue
		var purchase := Catalog.visit_id(TRADE_ITEM,true)
		var sale := Catalog.visit_id(TRADE_ITEM,false)
		var buy_day := int(source.state.visits[purchase].opens/1440.0)+1
		var sale_day := int(source.state.visits[sale].opens/1440.0)+1
		var route := true
		for day: int in range(1,buy_day):
			if not Play.advance(shop): route = false
		if not route or not Play.reach(shop,purchase): continue
		var at_buy: Dictionary = shop.snapshot()
		var base_price := _price(shop)
		if not Play.go(shop,"alpha_inspect",{"slot":"wear_detail"}) or not _hypothesis(shop,"exterior","minimal") or not _speak(shop,"hypothesis","exterior"): continue
		if not _check(_price(shop).amount==base_price.amount and _price(shop).last.response=="accepted","CP05 a speculative surface claim can be accepted without an answer reveal"): return {}
		var buy := _transfer(shop)
		if buy.is_empty() or not Play.go(shop,"alpha_trade",buy) or not Play.go(shop,"alpha_ack_exit") or not Play.display(shop,TRADE_ITEM): continue
		for day: int in range(buy_day,sale_day):
			if not Play.advance(shop): route = false
		if not route or not Play.reach(shop,sale): continue
		var before: Dictionary = shop.snapshot()
		var sale_price := _price(shop)
		if not Play.go(shop,"alpha_inspect",{"slot":"function_detail"}) or not _speak(shop,"fact","function_detail"): continue
		var first := _price(shop)
		if not Play.go(shop,"alpha_inspect",{"slot":"wear_detail"}) or not _hypothesis(shop,"exterior","severe") or not _speak(shop,"hypothesis","exterior"): continue
		var last := _price(shop)
		var sell := _transfer(shop)
		if sell.is_empty() or not Play.go(shop,"alpha_trade",sell): continue
		var after: Dictionary = shop.snapshot()
		var receipt: Dictionary = after.ledger.back()
		var original_basis: int = before.items[TRADE_ITEM].basis.VKC
		var margin := int(receipt.amounts.VKC)-int(receipt.basis.VKC)
		_check(sale_price.source=="model_reference" and sale_price.base==Catalog.price_basis(source.alpha_profile,sale)
			and first.amount<sale_price.amount and last.amount==CardPrice.amount(int(sale_price.base),-50),
			"CP06 public model price and real appraisal reductions on sale")
		_check(receipt.amounts.VKC==last.amount and receipt.basis.VKC==buy.amount and original_basis==buy.amount
			and margin<0 and after.items[TRADE_ITEM].owner_id==sell.buyer
			and after.items[TRADE_ITEM].provenance_id==at_buy.items[TRADE_ITEM].provenance_id
			and after.wallets[sell.buyer].VKC==before.wallets[sell.buyer].VKC-sell.amount,
			"CP12 overpaid speculation manifests in actual negative margin and finite customer funds")
		var history: Dictionary = shop.alpha_item_history(TRADE_ITEM)
		_check(history.records[0].get("card_statements",[]).size()==2,
			"CP12 actual receipt reads the same public statements")
		return {"seed":number,"item":TRADE_ITEM,"purchase_base":base_price,"purchase":buy.amount,
			"sale_base":sale_price,"sale_after_function":first,"sale_after_both":last,"actual_receipt":receipt,
			"margin":margin,"buyer_wallet_before":before.wallets[sell.buyer],"buyer_wallet_after":after.wallets[sell.buyer]}
	_check(false,"CP06/12 no reachable funded true purchase and resale fixture")
	return {}

func _policy_boundaries() -> void:
	_check(CardPrice.amount(1,-500)==1 and CardPrice.amount(3,50)==5 and CardPrice.amount(5,-10)==5
		and CardPrice.amount(100,500)==150 and CardPrice.amount(100,-500)==50,"CP04 half-up integers, clamp and minimum")
	var old_source := Campaign.content(105)
	var old := _open(old_source)
	if _check(old!=null and _price(old).is_empty(),"CP08 v1 source stays on offer policy"):
		var terms: Dictionary = old.snapshot().visits[RADIO_VISIT].prices.R001
		_check(Play.go(old,"alpha_price_offer",{"amount":terms.VKC}) and not old.alpha_view().appraisal.accepted.is_empty(),
			"CP08 legacy offer replay remains authoritative")
	var lab := _open(Lab.content(105))
	_check(lab!=null and _price(lab).is_empty(),"CP08 RX2 lab keeps its original source")
	var catalog := Catalog.models()
	var food: Dictionary = catalog.CS01
	_check(not food.functional and Catalog.model_reference(food.model).function_check==false,"CP09 consumer goods supply no invented function slot")
	var found := false
	for number: int in range(101,133):
		var full := _source(number)
		var composite := _open(full,Composite.BUY)
		if composite==null: continue
		var app: Dictionary = composite.alpha_view().appraisal
		if app.get("card_slots",{}).has("f3_configuration"): break
		if not Play.go(composite,"alpha_composite_consent"): continue
		if not Play.go(composite,"alpha_inspect",{"slot":"f3_configuration"}): continue
		found = _speak(composite,"fact","f3_configuration") and _price(composite).last.response=="accepted"
		break
	_check(found,"CP09 known composite configuration requires the authored inspection permission")

func _week() -> void:
	var source := _source()
	var shop := Play.fresh(source)
	if not _check(shop!=null and Play.go(shop,"alpha_open"),"CP11 integrated opening"): return
	for day: int in range(1,8):
		while int(shop.alpha_view().remaining)>0:
			if not _check(Play.next_customer(shop) and Play.leave(shop),"CP11 visit completes under original schedule"): return
		if day<7 and not _check(Play.advance(shop),"CP11 regular close, settlement and next opening"): return
	if not _check(Play.sequence(shop,["alpha_close","alpha_settle","alpha_next_day"]),"CP11 end of the integrated week"): return
	var cold := Play.fresh(source)
	_check(cold!=null and cold.restore(shop.snapshot()) and Format.fits(shop.snapshot()),
		"CP11 exact authority replay stays within the unchanged serialization budget")

func _run() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size()!=2 or args[1].length()!=40:
		quit(2)
		return
	_quick_and_private()
	_speech_and_replay()
	_policy_boundaries()
	var economic := _matching_seller_and_buyer()
	_week()
	var output := FileAccess.open(args[0],FileAccess.WRITE)
	if output==null:
		quit(2)
		return
	output.store_string(JSON.stringify({"checkout":args[1],"checks":checks,"failures":failures,"economy":economic},"\t")+"\n")
	output.close()
	print("B3_RX37_CARD_PRICE: ",checks," checks, ",failures," failures")
	quit(0 if failures==0 else 1)
