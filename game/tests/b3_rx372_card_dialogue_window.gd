extends "res://tests/b3_rx371_deck_window.gd"
## Args: capture directory, 720|1080, ko|en, 100|125|150, checkout SHA.
const Dialogue = preload("res://src/presentation/b3_counter_dialogue.gd")
const Copy = preload("res://src/presentation/b3_card_price_copy.gd")

func run() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size()!=5 or not TEST_SIZES.has(args[1]) or args[2] not in ["ko","en"] or args[3] not in ["100","125","150"] or args[4].length()!=40:
		quit(2)
		return
	out = args[0]
	if DirAccess.make_dir_recursive_absolute(out)!=OK:
		quit(2)
		return
	var size: Vector2i = TEST_SIZES[args[1]]
	var preferences := TitlePreferences.defaults()
	preferences.language = args[2]
	preferences.font_size = roundi(float(args[3])*0.16)
	preferences.motion = true
	preferences.sound = false
	var location := "user://zt_rebuild/rx372_window_%d"%Time.get_ticks_usec()
	var played := false
	var banks: Array = []
	if check(await configure_native_window(size),"RX3.7.2 native viewport"):
		played = await _open_deck_counter(location+"_product",preferences)
		if played: played = await _guide_to_deck(size)
		if played: played = await _deck_to_customer(size,args[4])
		await release_host()
		if played:
			preferences.motion = false
			for seed: int in [106,132]:
				var witness := await _record_bank(location+"_"+str(seed),size,preferences,seed)
				if not witness.is_empty(): banks.append(witness)
				await release_host()
	check(played and banks.size()==2,"actual product route plus two distinct seeded rebuttals")
	if banks.size()==2:
		check(banks[0].bank=="G06" and banks[1].bank=="G11" and banks[0].customer!=banks[1].customer,
			"brief and formal banks give distinct live answers")
	var file := FileAccess.open(out.path_join("rx372_banks.json"),FileAccess.WRITE)
	if file!=null:
		file.store_string(JSON.stringify({"checkout":args[4],"height":size.y,"locale":args[2],"reading":args[3],
			"checks":checks,"failures":failures,"banks":banks},"\t")+"\n")
		file.close()
	else:
		check(false,"native witness report saved")
	if is_instance_valid(title) and title==current_scene:
		title.get("_sound").shutdown_audio()
		await create_timer(0.25).timeout
		title.queue_free()
		await frames()
	await release_host()
	print("B3_RX372_CARD_DIALOGUE_WINDOW: ",checks," checks, ",failures," failures")
	call_deferred("quit",0 if failures==0 and checks>0 else 1)

func _seeded_rebuttal(seed: int) -> RefCounted:
	var session := Play.fresh(MainSource.content(seed,MainSource.GUIDE_DECK_VERSION))
	if session==null or not Play.go(session,"alpha_open") or not Play.reach(session,"visit_g01"): return null
	if not Play.go(session,"alpha_inspect",{"slot":"function_detail"}) or not Play.go(session,"alpha_card_toggle",{"slot":"function_detail","selected":true}):
		return null
	var app: Dictionary = session.alpha_view().appraisal
	var actions: Array = app.statement_actions.fact.get("function_detail",[])
	if actions.is_empty() or not Play.go(session,"alpha_statement_speak",actions[0]): return null
	if not Play.go(session,"alpha_hypothesis",{"slot":"function_detail","judgment":"inoperable"}): return null
	return session

func _record_bank(location: String,size: Vector2i,preferences: Dictionary,seed: int) -> Dictionary:
	var fixture := _seeded_rebuttal(seed)
	if not check(fixture!=null,"authoritative seeded active visit"): return {}
	if not TitlePreferences.write(Slots.preferences_path(location),preferences): return {}
	if not ProductRepo.new(Slots.directory(location,0)).save_session(fixture,Slots.KEY).get("ok",false): return {}
	if not await boot_title(location) or not await wait_for_shop("menu_continue"): return {}
	var before: Dictionary = host.session.snapshot()
	var old_price: Dictionary = host.session.alpha_view().appraisal.card_price
	if not check(before==fixture.snapshot() and visible_action("rx371_deck_hypothesis_function_detail"),"saved wrong guess survives into the real presentation"): return {}
	if not await drag_between(_control("rx371_deck_hypothesis_function_detail"),_control("rx371_customer_target")): return {}
	var after: Dictionary = host.session.snapshot()
	var view: Dictionary = host.session.alpha_view()
	var price: Dictionary = view.appraisal.card_price
	var event: Dictionary = view.appraisal.public_statements.back()
	if not check(after.revision==before.revision+1 and _money_unchanged(before,after)
		and price.last.response=="rebutted" and price.last.delta<0 and price.amount-price.last.delta==old_price.amount,
		"real customer rebuts a fact-based correction and removes the incumbent price contribution once"): return {}
	var actor := str(view.active.actor_id)
	var visit := str(view.active.id)
	var bank := Dialogue.voice_bank(actor,seed)
	var locale := str(preferences.language)
	var shown := _expect_live(actor,visit,seed,locale,event,price)
	if shown.is_empty() or not _layout(["rx371_alexei","rx371_customer","rx37_base","rx37_current","rx371_price_transition","rx37_price_change"],
		["rx_settle_trade","alpha_finish_customer"]):
		return {}
	await capture("rx372_rebuttal_"+bank,size)
	var alternative := "ko" if locale=="en" else "en"
	host.counter_language = alternative
	host.refresh()
	await frames()
	var translated := _expect_live(actor,visit,seed,alternative,event,price)
	if translated.is_empty() or not check(host.session.snapshot()==after,"locale redraw is presentation only"): return {}
	host.counter_language = locale
	host.refresh()
	await frames()
	var recollected := _expect_live(actor,visit,seed,locale,event,price)
	if not check(recollected==shown and host.session.snapshot()==after,"same committed event returns to exactly the same wording"): return {}
	return {"seed":seed,"bank":bank,"actor":actor,"visit":visit,"event":event.action_id,"alexei":shown.alexei,
		"customer":shown.customer,"translated":translated,"before":old_price.amount,"after":price.amount,"delta":price.last.delta}

func _expect_live(actor: String,visit: String,seed: int,locale: String,event: Dictionary,price: Dictionary) -> Dictionary:
	if not check(visible_action("rx371_alexei") and visible_action("rx371_customer"),"both natural utterances visible"): return {}
	var action := str(event.action_id)
	var known := Copy.text(str(price.last.value),locale)
	var dispute := Dialogue.card_line("card_reading_conflict",{"known_value":known},actor,locale,visit,action,seed)
	var amount := Dialogue.card_line("card_remove_down",{"amount":price.amount,"currency":price.currency},actor,locale,visit,action,seed)
	var player := Dialogue.card_line("card_player_correct",{},"alexei",locale,visit,action,seed)+" "+Dialogue.card_line(
		"card_player_function_bad_guess",{},"alexei",locale,visit,action,seed)
	var actual_player := (_control("rx371_alexei") as Label).text
	var actual_customer := (_control("rx371_customer") as Label).text
	if not check(not dispute.is_empty() and not amount.is_empty() and actual_customer.ends_with(dispute+" "+amount)
		and actual_player.ends_with(player),"rendered words are the existing seeded selector's exact public-event variants"): return {}
	return {"alexei":actual_player,"customer":actual_customer}
