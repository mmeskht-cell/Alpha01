extends SceneTree
const Alpha = preload("res://src/domain/alpha_shop_cycle.gd")
const Dialogue = preload("res://src/presentation/b3_counter_dialogue.gd")
const Quote = preload("res://src/presentation/b3_ratio_offer.gd")
var checks := 0
var failures := 0

func check(ok: bool, label: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		printerr("FAIL: ",label)

func _initialize() -> void:
	var notes := {"offers":[{"action_id":"z_offer"}],"claim_challenges":[{"action_id":"a_challenge","slot":"function_detail","verified_reading":"SECRET"}],"statements":[{"action_id":"m_withdraw","kind":"withdraw","slot":"wear_detail"}]}
	var state := {"commands":[{"action_id":"z_offer"},{"action_id":"a_challenge"},{"action_id":"private_inspection"}]}
	var before := notes.duplicate(true)
	var newest := Alpha._latest_spoken_event(state,notes)
	check(newest=={"kind":"challenge","slot":"function_detail"},"journal order not lexical ID or private inspection")
	var context := {"latest_spoken":newest,"current_offer":{"response":"declined","public_slots":["wear_detail"]}}
	check(Dialogue.line(context,true).contains("작동 상태"),"new challenge outranks old offer")
	check(not Dialogue.line(context,true).contains("SECRET"),"no private reading rendered")
	state.commands.append({"action_id":"m_withdraw"})
	context.latest_spoken=Alpha._latest_spoken_event(state,notes)
	check(Dialogue.line(context,true).contains("취소"),"withdrawal follows later public event")
	notes.statements.append({"action_id":"aa_reaffirm","kind":"reaffirm","slot":"wear_detail"})
	state.commands.append({"action_id":"aa_reaffirm"})
	context.latest_spoken=Alpha._latest_spoken_event(state,notes)
	check(Dialogue.line(context,true).contains("아까 말씀대로"),"reaffirmation response")
	notes.offers.append({"action_id":"b_new_offer"})
	state.commands.append({"action_id":"b_new_offer"})
	context.latest_spoken=Alpha._latest_spoken_event(state,notes)
	check(context.latest_spoken=={"kind":"offer"} and Dialogue.line(context,true).contains("사용 흔적"),"later offer supersedes challenge and references submitted evidence")
	context.current_offer={"response":"declined","public_slots":[],"active_slots":["material_detail"]}
	check(Dialogue.line(context,true).contains("재질") and Dialogue.line(context,true).contains("기억"),"prior disclosed evidence remembered")
	context.current_offer={"response":"accepted"}
	check(Dialogue.line(context,true).contains("넘기죠") and Dialogue.line(context,false).contains("사겠습니다"),"actual response and trade direction")
	check(Alpha._latest_spoken_event(state,{}).is_empty(),"unrelated visitor sees no conversation")
	check(Dialogue.line({"current_offer":{"response":"declined","public_slots":[]},"private_reading":"SECRET"},true)==Dialogue.line({"current_offer":{"response":"declined","public_slots":[]}},true),"private facts cannot affect speech")
	var first := Quote.basis({"estimate":{"VKC":{"low":180,"high":220}}},"VKC")
	var revised := Quote.basis({"estimate":{"VKC":{"low":140,"high":180}}},"VKC")
	check(Quote.amount(first,500)==100 and Quote.amount(revised,500)==80 and first.amount==200,"new valuation does not mutate prior basis; same ratio preview")
	check(before.offers[0]==notes.offers[0] and before.claim_challenges==notes.claim_challenges,"old public event records preserved")
	var voices := {}
	var samples := {}
	for actor: String in ["G01","G02","G03","G04","G05","G06","G07","G08","G09","G10","G11","G12"]:
		voices[Dialogue.voice(actor)] = true
		samples[Dialogue.line({},true,actor)] = true
	check(voices.size()>1 and samples.size()>1,"stable visitor wording is varied")
	check(Dialogue.line({},true,"G01")==Dialogue.line({},true,"G01"),"same visitor stable after refresh")
	var public := {"current_offer":{"response":"declined","public_slots":["material_detail"]}}
	var secret := public.duplicate(true)
	secret["private_reading"]="SECRET"
	check(Dialogue.line(public,true,"G02")==Dialogue.line(secret,true,"G02") and Dialogue.line(public,true,"G02").contains("재질"),"variant remains grounded in public topic")
	var catalog: Variant = JSON.parse_string(FileAccess.get_file_as_string(Dialogue.PATH))
	check(Dialogue.validate(catalog),"external dialogue catalog schema valid")
	var extended: Dictionary = catalog.duplicate(true)
	extended.lines.opening_buy.append("추가 인사")
	check(Dialogue.validate(extended),"additional wording needs no code change")
	extended.actor_lines["G01"]={"opening_buy":["인물별 인사"]}
	check(Dialogue.validate(extended),"per-actor wording is supported by the data schema")
	var invalid_actor: Dictionary = extended.duplicate(true)
	invalid_actor.actor_lines.G01["challenge_topic"]=["잘못된 {amount}"]
	check(not Dialogue.validate(invalid_actor),"actor override must preserve the public substitution contract")
	extended.lines.challenge_topic=["관찰 {unknown}"]
	check(not Dialogue.validate(extended),"invalid substitution token rejected")
	var missing: Dictionary = catalog.duplicate(true)
	missing.lines.erase("accept_buy")
	check(not Dialogue.validate(missing),"required dialogue missing is rejected")
	check(Dialogue.bid("bid_open",123).contains("123 VKC"),"public quote renders actual amount")
	check(Dialogue.subject("f3_part_a")=="모듈 A 관찰","public civilian component topic retained")
	var en_catalog: Variant = JSON.parse_string(FileAccess.get_file_as_string("res://data/alpha_b3/dialogue_en.json"))
	check(Dialogue.validate(en_catalog),"expanded English dialogue catalog schema valid")
	for actor: String in ["G01","G02","G03","G04","G05","G06","G07","G08","G09","G10","G11","G12"]:
		for language: String in ["ko","en"]:
			var variants := {}
			var stable := true
			var quote_valid := true
			for index in range(24):
				var scope := "visit_"+str(index)+"/0"
				var spoken := Dialogue.line({},true,actor,language,scope)
				variants[spoken] = true
				stable = stable and not spoken.is_empty() and spoken==Dialogue.line({},true,actor,language,scope)
				quote_valid = quote_valid and Dialogue.bid("catalog_ask",123,actor,language,scope).contains("123 VKC")
			check(stable and quote_valid,"stable scoped wording and actual public quote")
			check(variants.size()>1,"same actor can speak differently on distinct visits")
	var scoped := {"current_offer":{"response":"declined","public_slots":["material_detail"]}}
	var scoped_secret := scoped.duplicate(true)
	scoped_secret["private_reading"]="SECRET"
	check(Dialogue.line(scoped,true,"G03","ko","visit_1/2")==Dialogue.line(scoped_secret,true,"G03","ko","visit_1/2"),"scoped speech ignores private evidence")
	for language: String in ["ko","en"]:
		for actor: String in ["marcus","ian","sora","tan","jack","viktor","alpha_broker"]:
			check(Dialogue.voice_bank(actor,101)==actor and Dialogue.voice_bank(actor,2026)==actor,"named and functional actors excluded from seeded bank assignment")
			check(Dialogue.situation("purpose_contract",actor,language,"",101)==Dialogue.situation("purpose_contract",actor,language,"",2026),"named dialogue unaffected by seed")
		var seed_variants := {}
		for seed_value in range(101,125):
			var bank := Dialogue.voice_bank("G02",seed_value)
			var scope := "visit_2/0"
			var utterance := Dialogue.bid("catalog_ask",37,"G02",language,scope,seed_value)
			seed_variants[utterance] = true
			check(bank==Dialogue.voice_bank("G02",seed_value) and utterance==Dialogue.bid("catalog_ask",37,"G02",language,scope,seed_value),"same seed and actor reproduce bank and public quote")
			check(Dialogue.line(scoped,true,"G02",language,scope,seed_value)==Dialogue.line(scoped_secret,true,"G02",language,scope,seed_value),"seeded speech ignores hidden evidence")
		check(seed_variants.size()>1,"same identity and visit can sound different in a different campaign")
	# Every reusable bank covers the actual counter/service/pawn/return contexts.
	var ordinary_keys := ["entry_greeting","opening_buy","opening_sell","catalog_ask","bid_open","accept_buy","accept_sell","decline_buy","decline_sell","challenge_topic","decline_topic","decline_remembered","withdraw_topic","reaffirm_topic","return_traded","return_declined","return_accepted","purpose_service_intake","purpose_service_return","purpose_commission_intake","purpose_commission_return","purpose_pawn","service_accepted","service_delivered","service_returned","commission_accepted","commission_delivered","request_declined","paper_settled","exit_purchase","exit_delivered","exit_farewell"]
	for bank_id: String in Dialogue.REGULAR_BANKS:
		var complete := true
		for speech_key: String in ordinary_keys:
			complete = complete and catalog.actor_lines[bank_id].has(speech_key) and en_catalog.actor_lines[bank_id].has(speech_key)
			if complete:
				complete = complete and catalog.actor_lines[bank_id][speech_key].size()==en_catalog.actor_lines[bank_id][speech_key].size()
		check(complete,"ordinary speech bank covers bilingual trade and service situations: "+bank_id)
		var service_line: String = Dialogue.situation("purpose_service_intake",bank_id,"ko","visit_1/0",101)
		check(service_line.contains("맡기"),"ordinary repair-intake speech opens with clear custody intent")
	# Informal registers are complete authored banks, not random suffix edits.
	for bank_id: String in ["G03","G06","G08","G09","G12"]:
		for speech_key: String in ["challenge_plain","withdraw_plain","reaffirm_plain","decline_withdrawn","return_service","return_commission","bid_return","catalog_retry"]:
			check(catalog.actor_lines[bank_id].has(speech_key) and en_catalog.actor_lines[bank_id].has(speech_key),"informal bank keeps its register in additional contexts")
		check(catalog.actor_lines[bank_id].purpose_service_intake[0].contains("맡기"),"informal repair line retains the custody intent")
	var prior_context := {"prior":{"outcome":"traded","offer":{}}}
	var arrival := Dialogue.arrival(prior_context,"G03","ko","visit_2/0",101)
	check(arrival==Dialogue.situation("return_traded","G03","ko","visit_2/0",101),"return greeting uses only confirmed prior outcome")
	check(Dialogue.arrival({},"G03","ko","visit_2/0",101)==Dialogue.situation("entry_greeting","G03","ko","visit_2/0",101),"new visitor never receives a fabricated history")
	var actual_ledger := [{"visit_id":"old","from":"G03","to":"player","root_ids":["R001"]}]
	check(Dialogue.previously_bought_here(actual_ledger,"G03","R001","new"),"exact root and actual prior buyer authorize return speech")
	check(not Dialogue.previously_bought_here(actual_ledger,"G03","R002","new") and not Dialogue.previously_bought_here(actual_ledger,"G02","R001","new") and not Dialogue.previously_bought_here(actual_ledger,"G03","R001","old"),"different item, actor and same visit cannot authorize return speech")
	for bank_id: String in Dialogue.REGULAR_BANKS:
		for speech_key: String in ["negotiation_prompt","return_article"]:
			check(catalog.actor_lines[bank_id].has(speech_key) and en_catalog.actor_lines[bank_id].has(speech_key),"transition and exact item return copy is available in every bank")
	print("B3_PUBLIC_DIALOGUE: ",checks," checks, ",failures," failures")
	quit(1 if failures>0 else 0)
