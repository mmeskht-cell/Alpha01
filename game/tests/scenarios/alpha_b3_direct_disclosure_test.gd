extends "res://tests/scenarios/alpha_b2_statement_authority_test.gd"
## R03–R06. Uses the original authored radio, customer claim and legacy offer.
const Format = preload("res://src/domain/snapshot_format.gd")
const Week = preload("res://src/content/b3_spatial_week_seed.gd")
const CampaignPlay = preload("res://tests/fixtures/b3_campaign_play.gd")

func _enter() -> RefCounted:
	var s := fresh()
	if s==null or not go(s,"alpha_open") or not go(s,"alpha_next_customer") or not go(s,"alpha_ack_entry"):
		return null
	return s

func _action(s: RefCounted,kind: String,slot: String,op: String) -> Dictionary:
	var actions: Array = s.alpha_view().appraisal.statement_actions.get(kind,{}).get(slot,[])
	for payload: Dictionary in actions:
		if payload.op==op: return payload.duplicate()
	return {}

func _say(s: RefCounted,kind: String,slot: String,op: String) -> bool:
	var payload := _action(s,kind,slot,op)
	return not payload.is_empty() and go(s,"alpha_statement_speak",payload)

func _same_trade_state(before: Dictionary,after: Dictionary) -> bool:
	return before.items==after.items and before.wallets==after.wallets and before.ledger==after.ledger \
		and before.visits==after.visits and before.game_minutes==after.game_minutes \
		and before.alpha_shop.day==after.alpha_shop.day and before.object_events==after.object_events

func _initialize() -> void:
	check(_route(),"independent disclosure, replay and compatible pricing")
	check(_known_claim_route(),"only a matching authored counterparty claim can supply a rebuttal")
	check(_mixed_and_bounded(),"legacy offers and later explicit statements share the existing bound")
	print("ALPHA_B3_DIRECT_DISCLOSURE_CHECKS=",checks," failures=",failures)
	quit(0 if checks>0 and failures==0 else 1)

func _route() -> bool:
	var s := _enter()
	if not check(s!=null,"original radio visit loaded"): return false
	var opening: Dictionary = s.snapshot()
	if not check(go(s,"alpha_inspect",{"slot":"wear_detail"})
		and go(s,"alpha_hypothesis",{"slot":"function_detail","judgment":"inoperable"}),
		"prepare an actual observation and a potentially mistaken private opinion"): return false
	if not check(s.alpha_view().appraisal.public_statements.is_empty() and s.alpha_view().npc_context.latest_spoken.is_empty(),
		"observation and private selection do not speak"): return false
	var fact := _action(s,"fact","wear_detail","present")
	if not check(not fact.is_empty(),"authority projects a source-bound fact command"): return false
	for field: String in ["visit_id","item_id","slot","source_id","previous_id"]:
		var tampered := fact.duplicate()
		tampered[field] = "other"
		if not check(deny(s,"alpha_statement_speak",tampered),"reject substituted "+field): return false
	var forged := fact.duplicate()
	forged["value"] = "serviceable"
	if not check(deny(s,"alpha_statement_speak",forged),"client cannot supply a fabricated fact or opinion"): return false
	var saved_command := command(s,"alpha_statement_speak",fact)
	var stale := saved_command.duplicate()
	stale.expected_revision -= 1
	if not check(not s.execute(stale).ok and s.execute(saved_command).ok,"stale revision refused, exact current command accepted"): return false
	var first: Dictionary = s.snapshot()
	if not check(s.execute(saved_command).ok and s.snapshot()==first and deny(s,"alpha_statement_speak",fact),
		"exact retry is idempotent and a new identical statement is refused"): return false
	if not check(_say(s,"hypothesis","function_detail","present"),"publish opinion independently of a price"): return false
	var spoken: Dictionary = s.alpha_view()
	if not check(spoken.appraisal.offers.is_empty() and spoken.appraisal.commitments.is_empty()
		and spoken.appraisal.public_statements.size()==2 and spoken.npc_context.current_offer.is_empty()
		and spoken.npc_context.latest_spoken.statement_kind=="hypothesis"
		and spoken.npc_context.latest_spoken.value=="inoperable"
		and _same_trade_state(opening,s.snapshot()),"both kinds speak without a price, a warranty or a transfer"): return false
	if not check(not spoken.npc_context.latest_spoken.has("reply"),"G01's untestable usage remark supplies no functional rebuttal"): return false
	if not check(go(s,"alpha_price_offer",{"amount":94}),"make a separate first price offer"): return false
	var note: Dictionary = s.snapshot().alpha_shop.appraisal.visits.visit_g01
	var offer: Dictionary = note.offers[0]
	if not check(offer.response=="declined" and offer.statement_ids.size()==2 and offer.revealed.is_empty(),
		"offer references the disclosure without duplicating the fact or accepting the separate price"): return false
	if not check(go(s,"alpha_hypothesis",{"slot":"function_detail","judgment":"serviceable"}),
		"private revision remains possible"): return false
	if not check(s.alpha_view().npc_context.latest_spoken.kind=="offer"
		and s.alpha_view().appraisal.public_statements[1].value=="inoperable","the private edit leaves prior speech untouched"): return false
	if not check(_say(s,"hypothesis","function_detail","correct")
		and _say(s,"fact","wear_detail","withdraw"),"explicit correction and withdrawal after an offer"): return false
	var after_withdrawal: Dictionary = s.snapshot()
	if not check(s.alpha_view().appraisal.public_standing.withdrawn_slots==["wear_detail"]
		and after_withdrawal.alpha_shop.appraisal.visits.visit_g01.offers[0]==offer,
		"standing changes while the earlier quote and its public facts remain immutable"): return false
	var dir := "user://zt_rebuild/rx341_speech_"+str(Time.get_ticks_usec())
	var repo := Repo.new(dir)
	var old_save: Dictionary = repo.save_session(s,"speech")
	if not check(old_save.ok,"first exact generation saved"): return false
	var old_path := dir.path_join("speech."+str(old_save.generation)+".json")
	var old_bytes := FileAccess.get_file_as_string(old_path)
	if not check(_say(s,"fact","wear_detail","reaffirm"),"the same observed fact is explicitly restated"): return false
	var reaffirmed: Dictionary = s.snapshot()
	var new_save: Dictionary = repo.save_session(s,"speech")
	if not check(new_save.ok and new_save.generation!=old_save.generation
		and FileAccess.get_file_as_string(old_path)==old_bytes,"new speech saves atomically while preserving former generation bytes"): return false
	var cold := fresh()
	if not check(cold!=null and repo.load_session(cold,"speech").ok and cold.snapshot()==reaffirmed
		and cold.alpha_view()==s.alpha_view() and Format.fits(reaffirmed),"cold exact replay and snapshot capacity"): return false
	var bad := reaffirmed.duplicate(true)
	bad.alpha_shop.appraisal.visits.visit_g01.statements[0].reading.value = "forged"
	if not check(not cold.restore(bad) and cold.snapshot()==reaffirmed,"restore rejects forged immutable statement state"): return false
	var damaged := FileAccess.open(dir.path_join("speech."+str(new_save.generation)+".json"),FileAccess.WRITE)
	if not check(damaged!=null,"open newest isolated generation for corruption witness"): return false
	damaged.store_string("{damaged")
	damaged.close()
	if not check(repo.load_session(cold,"speech").ok and cold.snapshot()==after_withdrawal
		and FileAccess.get_file_as_string(old_path)==old_bytes,"damaged A/B recovery restores the earlier exact withdrawal"): return false
	var legacy := _enter()
	if not check(legacy!=null and go(legacy,"alpha_inspect",{"slot":"wear_detail"})
		and go(legacy,"alpha_card_toggle",{"slot":"wear_detail","selected":true})
		and go(legacy,"alpha_price_offer",{"amount":95}) and go(s,"alpha_price_offer",{"amount":95}),
		"legacy selected evidence and the same directly spoken fact admit the same existing offer"): return false
	var agreed: Dictionary = s.snapshot()
	if not check(not s.alpha_view().appraisal.accepted.is_empty() and not legacy.alpha_view().appraisal.accepted.is_empty()
		and s.alpha_view().appraisal.accepted.amount==legacy.alpha_view().appraisal.accepted.amount
		and s.alpha_view().appraisal.accepted.amount==95 and agreed.ledger==opening.ledger
		and deny(s,"alpha_statement_speak",fact),"accepted offer is protected and payment is separate"): return false
	var fit: Dictionary = s.spatial_fit("R001","player_stock")
	if not check(fit.get("ok",false),"fixture has a legitimate source-checked stock placement"): return false
	var payment := {"visit_id":"visit_g01","item_id":"R001","seller":"G01","buyer":"player","currency":"VKC",
		"amount":95,"inventory":"player_stock","x":fit.x,"y":fit.y,"rotated":fit.rotated}
	var settle := command(s,"alpha_trade",payment)
	if not check(s.execute(settle).ok,"ordinary settlement executes separately"): return false
	var paid: Dictionary = s.snapshot()
	var settled: Dictionary = s.alpha_item_history("R001").records[0].offer_reference
	return check(paid.ledger.size()==agreed.ledger.size()+1 and settled.statement_basis.size()==2
		and s.execute(settle).ok and s.snapshot()==paid,"settled receipt resolves the offer's immutable speech IDs once")

func _known_claim_route() -> bool:
	for seed: int in range(101,117):
		var source: Dictionary = Week.content(seed)
		source.alpha_profile["battery_market"] = "late_delivery"
		var s := CampaignPlay.fresh(source)
		if s==null or not go(s,"alpha_open") or not CampaignPlay.advance(s): return false
		if not CampaignPlay.reach(s,"battery_buy"): continue
		var opening: Dictionary = s.snapshot()
		if not go(s,"alpha_hypothesis",{"slot":"condition_detail","judgment":"inoperable"}): return false
		if not _say(s,"hypothesis","condition_detail","present"): return false
		var event: Dictionary = s.alpha_view().npc_context.latest_spoken
		if not check(event.get("reply",{}).get("text_key")=="b2.claim.g06_current"
			and _same_trade_state(opening,s.snapshot()),"G06 repeats a real existing claim without changing the quote"): return false
		if not _say(s,"hypothesis","condition_detail","withdraw") or not _say(s,"hypothesis","condition_detail","reaffirm"): return false
		if not check(not s.alpha_view().npc_context.latest_spoken.has("reply"),"same claim conflict does not award a second rebuttal"): return false
		if not go(s,"alpha_finish_customer"): return false
		var history: Dictionary = s.alpha_item_history("BAT02")
		return check(history.prior_offers.is_empty() and history.prior_statements.size()==3,
			"actual no-offer speech persists without creating a trade or an offer")
	return false

func _mixed_and_bounded() -> bool:
	var s := _enter()
	if s==null or not go(s,"alpha_inspect",{"slot":"wear_detail"}) or not go(s,"alpha_card_toggle",{"slot":"wear_detail","selected":true}): return false
	if not go(s,"alpha_price_offer",{"amount":94}): return false
	var note: Dictionary = s.snapshot().alpha_shop.appraisal.visits.visit_g01
	var legacy: Dictionary = note.offers[0]
	if not check(_action(s,"fact","wear_detail","withdraw").get("previous_id")==legacy.action_id,
		"the typed command can reference an older offer-only disclosure"): return false
	for index: int in range(8):
		if not _say(s,"fact","wear_detail","withdraw" if index%2==0 else "reaffirm"): return false
	var full: Dictionary = s.snapshot().alpha_shop.appraisal.visits.visit_g01
	return check(full.statements.size()==8 and full.offers[0]==legacy and _action(s,"fact","wear_detail","withdraw").is_empty(),
		"the shared eight-event cap preserves earlier offers and stops more speech")
