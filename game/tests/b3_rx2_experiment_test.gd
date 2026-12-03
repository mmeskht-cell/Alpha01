extends SceneTree
## Real GameSession witnesses for the isolated policy. This runner is
## intentionally separate from the fixed/default campaign regression matrix.
const Trial = preload("res://src/content/b3_rx2_campaign_seed.gd")
const Standard = preload("res://src/content/b3_integrated_campaign_seed.gd")
const Play = preload("res://tests/fixtures/b3_campaign_play.gd")
const Catalog = preload("res://src/domain/b3_integrated_catalog.gd")
const Policy = preload("res://src/domain/b3_rx2_policy.gd")
const Surfaces = preload("res://src/domain/b3_rx2_surfaces.gd")
const Values = preload("res://src/domain/b3_rx2_public_value.gd")
const Repo = preload("res://src/persistence/save_repository.gd")
const Slots = preload("res://src/content/b3_campaign_slots.gd")
var checks := 0
var failures := 0

func _initialize() -> void:
	call_deferred("run")

func check(ok: bool,message: String) -> bool:
	checks += 1
	if not ok:
		failures += 1
		printerr("RX2: ",message)
	return ok

func _incoming() -> Dictionary:
	const TARGET := "CS01"
	var visit := Catalog.visit_id(TARGET,true)
	for number: int in range(101,181):
		var source := Trial.content(number)
		if source.is_empty() or not source.state.items.has(TARGET): continue
		var session := Play.fresh(source)
		if session==null or not Play.go(session,"alpha_open"): return {}
		var day := int(source.state.visits[visit].opens/1440)+1
		var reached := true
		for previous: int in range(1,day):
			if not Play.advance(session):
				reached = false
				break
		if reached and visit in session.snapshot().alpha_shop.random_visits.plan and Play.reach(session,visit):
			return {"seed":number,"source":source,"session":session}
	return {}

func _offer(session: RefCounted,amount: int) -> bool:
	return Play.go(session,"alpha_price_offer",{"amount":amount})

func _settle(session: RefCounted) -> bool:
	var view: Dictionary = session.alpha_view()
	var appraisal: Dictionary = view.appraisal
	if appraisal.is_empty() or appraisal.accepted.is_empty(): return false
	var id := str(appraisal.item_id)
	var visit: Dictionary = session.snapshot().visits[view.active.id]
	var destination := "player_stock" if appraisal.we_buy else str(visit.buyer)+"_grid"
	var fit: Dictionary = session.spatial_fit(id,destination)
	if not fit.get("ok",false): return false
	return Play.go(session,"alpha_trade",{"visit_id":view.active.id,"item_id":id,"seller":visit.seller,"buyer":visit.buyer,
		"currency":appraisal.accepted.currency,"amount":appraisal.accepted.amount,"inventory":destination,"x":fit.x,"y":fit.y,"rotated":fit.rotated})

func _negotiation() -> bool:
	var fixture := _incoming()
	if not check(not fixture.is_empty(),"real finite catalogue seller entered the counter"): return false
	var session: RefCounted = fixture.session
	var before: Dictionary = session.snapshot()
	var quote: int = session.alpha_view().customer_ask_vkc
	var blind := Play.fresh(fixture.source)
	if not check(blind!=null and blind.restore(before),"same-seed comparison starts at identical authority state"): return false
	if not _offer(blind,quote+1): return false
	var blind_reply: Dictionary = blind.alpha_view().appraisal.offers.back()
	if not Play.go(session,"alpha_hypothesis",{"slot":"exterior","judgment":"severe"}) or not _offer(session,quote+1): return false
	var guessed: Dictionary = session.alpha_view().appraisal.offers.back()
	if not check(blind_reply.response=="countered" and guessed.response==blind_reply.response and guessed.counter_amount==blind_reply.counter_amount,
		"private guess cannot change a real counteroffer"): return false
	var rejected := Play.command(session,"alpha_rx2_accept_counter",{"offer_action_id":"different_offer"})
	var after_guess: Dictionary = session.snapshot()
	if not check(not session.execute(rejected).ok and session.snapshot()==after_guess,"unrelated counter cannot be accepted"): return false
	if not check(after_guess.wallets==before.wallets and after_guess.ledger==before.ledger and after_guess.items==before.items
		and not guessed.has("low") and not guessed.has("high") and not guessed.has("reserve"),"counter has only public economics and transfers nothing"): return false

	if not Play.go(session,"alpha_inspect",{"slot":"identity"}) or not Play.go(session,"alpha_inspect",{"slot":"wear_detail"}): return false
	if not Play.go(session,"alpha_card_toggle",{"slot":"identity","selected":true}): return false
	var facts: Dictionary = session.alpha_view().appraisal
	if not check(facts.surface_profiles.has("wear_detail") and not facts.surface_profiles.has("material_detail"),
		"an exterior observation exposes only its acquired visual; material comparison is independent"): return false
	var repeated := Play.command(session,"alpha_inspect",{"slot":"wear_detail"})
	var observed: Dictionary = session.snapshot()
	if not check(not session.execute(repeated).ok and session.snapshot()==observed,"re-observation of the same current fact cannot compound anything"): return false

	if not _offer(session,int(before.wallets.player.VKC)+1): return false
	if not check(session.alpha_view().appraisal.offers.back().response=="declined" and session.snapshot().wallets==before.wallets,
		"actual cash prevents affordability even in the laboratory"): return false
	var superseded := Play.command(session,"alpha_rx2_accept_counter",{"offer_action_id":guessed.offer_action_id})
	if not check(not session.execute(superseded).ok,"a newer reply supersedes an old counter"): return false
	if not _offer(session,quote+1): return false
	var reply: Dictionary = session.alpha_view().appraisal.offers.back()
	if not check(reply.response=="countered" and reply.public_cards.size()==1,
		"actual counter records the disclosed fact, separate from the private judgment"): return false
	if not Play.go(session,"alpha_rx2_accept_counter",{"offer_action_id":reply.offer_action_id}): return false
	var pending: Dictionary = session.snapshot()
	var agreement: Dictionary = session.alpha_view().appraisal
	if not check(agreement.accepted.amount==reply.counter_amount and agreement.rx2_quote.amount==quote
		and pending.wallets==before.wallets and pending.ledger==before.ledger and pending.items==before.items,
		"opening quote and agreed consideration are separate; agreement alone transfers nothing"): return false
	if not _settle(session): return false
	var settled: Dictionary = session.snapshot()
	if not check(settled.ledger.size()==before.ledger.size()+1
		and settled.items.CS01.owner_id=="player" and settled.items.CS01.provenance_id==before.items.CS01.provenance_id
		and settled.wallets.player.VKC==before.wallets.player.VKC-reply.counter_amount,
		"one ordinary authority transfer debits the agreement and moves the same article"): return false
	var receipt: Dictionary = settled.ledger.back()
	var proven := Values.settled_offer(settled,receipt)
	var model := str(settled.items.CS01.def_id)
	var sample := Values.history(settled,model,"purchase","VKC")
	if not check(proven.offer_id==reply.offer_action_id and sample.has("sample") and not sample.has("low") and sample.sample==reply.counter_amount,
		"one disclosed model on one actual receipt is a dated example"): return false
	var projection_copy := settled.duplicate(true)
	projection_copy.items.CS01.def_id = "unrelated_hidden_model"
	projection_copy.wallets.player.VKC = 0
	projection_copy.visits[receipt.visit_id].prices.CS01.VKC = 987654
	if not check(Values.history(projection_copy,model,"purchase","VKC")==sample
		and Values.history(settled,model,"sale","VKC").is_empty()
		and Values.history(settled,model,"purchase","USD").is_empty(),
		"historical estimates ignore hidden model, internal price and wallet and use comparable directions/currencies"): return false
	return _slots(fixture,pending,settled)

func _slots(fixture: Dictionary,pending: Dictionary,settled: Dictionary) -> bool:
	var root_dir := "user://zt_rebuild/rx2_regression_%d"%Time.get_ticks_usec()
	var location := Slots.directory(root_dir,0)
	var repo := Repo.new(location)
	var lab := Play.fresh(fixture.source)
	var legacy := Play.fresh(Standard.content(fixture.seed))
	if not check(lab!=null and legacy!=null and lab.restore(pending),"pending counter agreement has a strict replay"): return false
	if not check(not legacy.restore(pending) and not lab.restore(legacy.snapshot()),"the two source descriptors cannot cross-restore"): return false
	if not check(repo.save_session(lab,Trial.SLOT).get("ok",false),"write the retained pre-settlement lab generation"): return false
	if not check(lab.restore(settled) and repo.save_session(lab,Trial.SLOT).get("ok",false),"write alternate generation after the actual transfer"): return false
	var cold := Play.fresh(fixture.source)
	if not check(FileAccess.file_exists(location.path_join(Trial.SLOT+".a.json"))
		and FileAccess.file_exists(location.path_join(Trial.SLOT+".b.json"))
		and Slots.inspect(root_dir,0).status=="empty" and repo.load_session(cold,Trial.SLOT,true).get("ok",false)
		and cold.snapshot()==settled,"two isolated generations load without appearing on the default title"): return false
	return check(Slots.inspect(root_dir,0,Trial.SLOT,Trial.content).status=="valid","lab title validates the version-bound source")

func _offered_shelf() -> bool:
	for number: int in range(101,151):
		var session := Play.fresh(Trial.content(number))
		if session==null or not Play.go(session,"alpha_open"): return false
		for day: int in range(1,8):
			var attempts := int(session.alpha_view().remaining)
			for visit: int in range(attempts):
				if int(session.alpha_view().remaining)==0: break
				if not Play.next_customer(session): return false
				var view: Dictionary = session.alpha_view()
				var choices: Array = view.get("rx2_shelf_items",[])
				if choices.size()>1:
					return _substitute(session,view,choices)
				if (view.appraisal.get("rx2_quote",{}).has("amount") and view.appraisal.we_buy
						and int(session.snapshot().wallets.player.VKC)>=int(view.customer_ask_vkc)):
					var id := str(view.appraisal.item_id)
					if not _offer(session,int(view.customer_ask_vkc)) or not _settle(session) or not Play.go(session,"alpha_ack_exit"): return false
					if not Play.display(session,id): return false
				elif not Play.leave(session): return false
			if day<7 and not Play.advance(session): return false
	return check(false,"at least one admitted buyer has two ordinary actual objects available in a real seeded run")

func _substitute(session: RefCounted,view: Dictionary,choices: Array) -> bool:
	var pre: Dictionary = session.snapshot()
	var definitions := Catalog.models()
	for option: Dictionary in choices:
		var basis := int(definitions[option.item_id].sale)
		if not check(int(option.quote)>=maxi(1,ceili(basis*0.75)) and int(option.quote)<=maxi(1,floori(basis*1.25)),
			"RX2: substitute opening quote stays within its own authored regional envelope"): return false
	var old := str(view.appraisal.item_id)
	var alternative: Dictionary = choices.filter(func(x:Dictionary)->bool:return x.item_id!=old)[0]
	var id := str(alternative.item_id)
	if not Play.go(session,"alpha_rx2_select_item",{"item_id":id}): return false
	var current: Dictionary = session.alpha_view()
	var selection: Dictionary = session.snapshot()
	if not check(current.appraisal.item_id==id and current.customer_bid_vkc==alternative.quote
		and selection.wallets==pre.wallets and selection.ledger==pre.ledger and selection.items==pre.items,
		"the substitute is existing shelf stock; selection transfers nothing"): return false
	if not Play.go(session,"alpha_rx2_select_item",{"item_id":old}) or not Play.go(session,"alpha_rx2_select_item",{"item_id":id}): return false
	if not check(session.alpha_view().customer_bid_vkc==alternative.quote,"switching the selected item cannot compound the market premium"): return false
	if not _offer(session,int(alternative.quote)) or not _settle(session): return false
	var post: Dictionary = session.snapshot()
	return check(post.items[id].owner_id==view.active.actor_id and post.items[old]==pre.items[old]
		and post.ledger.back().root_ids==[id] and post.items[id].provenance_id==pre.items[id].provenance_id,
		"authorized finite buyer receives only the selected physical article")

func _surface_sources() -> bool:
	var source := Trial.content(105)
	for id: String in ["EL06","W001","W002S","W003S","W004S","W005S","W006S","W007S","F3R01","F3R01_A","F3R01_B","F3S01","GE03"]:
		if source.state.items.has(id):
			var item: Dictionary = source.state.items[id]
			if not check(not Surfaces.surface(source.alpha_profile,id,item).is_empty(),"actual provenance matches authored outer surface "+id): return false
	var item: Dictionary = source.state.items.F3R01.duplicate(true)
	var original: Dictionary = item.field_versions.duplicate(true)
	item.field_versions.functional+=1
	var fact := {"kind":"fact","slot":"wear_detail","value":53,"version":original}
	if not check(Surfaces.current("wear_detail",fact,item),"functional repair does not invalidate unchanged exterior"): return false
	item.field_versions.composition+=1
	if not check(not Surfaces.current("wear_detail",fact,item),"physical composition invalidates previous exterior"): return false
	return check(Values.band_from_samples([{"id":"first","day":1,"amount":12},{"id":"second","day":2,"amount":15}]).get("high")==15
		and not Values.band_from_samples([{"id":"first","day":1,"amount":12},{"id":"second","day":1,"amount":15}]).has("high"),"observed interval requires transactions on distinct days")

# Same authored visit and price, distinct disclosure routes. A private or
# withdrawn identity must never attribute a historical market sample.
func _direct_history() -> bool:
	var fixture := _incoming()
	if not check(not fixture.is_empty(),"direct-history uses an actual eligible finite seller"): return false
	var direct: RefCounted = fixture.session
	var baseline := Play.fresh(fixture.source)
	var withheld := Play.fresh(fixture.source)
	var withdrawn := Play.fresh(fixture.source)
	var initial: Dictionary = direct.snapshot()
	for comparison in [baseline,withheld,withdrawn]:
		if comparison==null or not comparison.restore(initial): return false
	var quote: int = direct.alpha_view().customer_ask_vkc
	for session in [direct,baseline,withheld,withdrawn]:
		if not Play.go(session,"alpha_inspect",{"slot":"identity"}): return false
	if not Play.go(baseline,"alpha_card_toggle",{"slot":"identity","selected":true}): return false
	var actions: Array = direct.alpha_view().appraisal.statement_actions.fact.identity
	if not check(not actions.is_empty(),"observed identity has a source-bound direct speech"): return false
	if not Play.go(direct,"alpha_statement_speak",actions[0]): return false
	if not Play.go(direct,"alpha_hypothesis",{"slot":"exterior","judgment":"severe"}): return false
	var guesses: Array = direct.alpha_view().appraisal.statement_actions.hypothesis.exterior
	if not Play.go(direct,"alpha_statement_speak",guesses[0]): return false
	var publish: Array = withdrawn.alpha_view().appraisal.statement_actions.fact.identity
	if publish.is_empty() or not Play.go(withdrawn,"alpha_statement_speak",publish[0]): return false
	var retract: Array = withdrawn.alpha_view().appraisal.statement_actions.fact.identity
	if retract.is_empty() or retract[0].op!="withdraw" or not Play.go(withdrawn,"alpha_statement_speak",retract[0]): return false
	for session in [baseline,direct,withheld,withdrawn]:
		if not _offer(session,quote): return false
		var appraisal: Dictionary = session.alpha_view().appraisal
		if appraisal.accepted.is_empty():
			var offered: Dictionary = appraisal.offers.back()
			if offered.response!="countered" or not Play.go(session,"alpha_rx2_accept_counter",{"offer_action_id":offered.offer_action_id}): return false
		if not _settle(session): return false
	var left: Dictionary = baseline.snapshot()
	var right: Dictionary = direct.snapshot()
	var legacy := Values.settled_offer(left,left.ledger.back())
	var spoken := Values.settled_offer(right,right.ledger.back())
	var model := str(right.items.CS01.def_id)
	var old_sample := Values.history(left,model,"purchase","VKC")
	var new_sample := Values.history(right,model,"purchase","VKC")
	for undisclosed in [withheld,withdrawn]:
		var hidden: Dictionary = undisclosed.snapshot()
		var proof := Values.settled_offer(hidden,hidden.ledger.back())
		if not check(not proof.is_empty() and proof.facts.is_empty() and Values.history(hidden,model,"purchase","VKC").is_empty(),
			"unspoken or withdrawn identity never attributes a comparable"): return false
	return check(not old_sample.is_empty() and old_sample==new_sample and spoken.facts==legacy.facts
		and spoken.facts.size()==1 and spoken.facts[0].slot=="identity"
		and Values.samples(right,model,"purchase","VKC").size()==1
		and left.wallets==right.wallets and left.items==right.items,
		"direct identity contributes one real comparable, not the spoken hypothesis, with identical cash and ownership")

func run() -> void:
	check(_surface_sources(),"experimental surface and reference sources")
	check(_negotiation(),"real counteroffer, settlement, public price and isolated replay")
	check(_offered_shelf(),"real needs-based shelf substitution")
	check(_direct_history(),"legacy and direct disclosure give the same settled public comparable")
	print("B3_RX2_EXPERIMENT: ",checks," checks, ",failures," failures")
	quit(0 if failures==0 else 1)
