extends "res://tests/b3_rx33_core_product_window.gd"
## CP10/CP12. Args: out-dir 720|1080 ko|en 100|125|150 checkout-sha.
const RX37SourceHost = preload("res://tests/fixtures/b3_rx37_source_host.tscn")
const CardPrice = preload("res://src/domain/b3_card_price.gd")

func run() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size()!=5 or not TEST_SIZES.has(args[1]) or args[2] not in ["ko","en"] or args[3] not in ["100","125","150"] or args[4].length()!=40:
		quit(2)
		return
	out = args[0]
	if DirAccess.make_dir_recursive_absolute(out)!=OK:
		quit(2)
		return
	var resolution: Vector2i = TEST_SIZES[args[1]]
	var prefs := TitlePreferences.defaults()
	prefs.language = args[2]
	prefs.font_size = roundi(float(args[3])*0.16)
	prefs.motion = false
	prefs.sound = false
	var location := "user://zt_rebuild/rx37_native_%d"%Time.get_ticks_usec()
	if check(await configure_native_window(resolution),"RX3.7 real native window"):
		var direct := await _open_new_radio(location+"_direct",prefs)
		if direct:
			var before: Dictionary = host.session.snapshot()
			await capture("rx37_opening_price",resolution)
			direct = await rx_press("rx_settle_trade")
			if direct:
				var after: Dictionary = host.session.snapshot()
				direct = check(after.ledger.size()==before.ledger.size()+1
					and after.ledger.back().amounts==before.visits.visit_g01.prices.R001,
					"an actual New Game can settle the first article with no appraisal")
		check(direct,"uninspected path")
		await release_host()
		var card := await _open_new_radio(location+"_card",prefs)
		if card:
			card = await _card_route(resolution,location+"_card",args[4])
		check(card,"full native card-price path")
	if is_instance_valid(title) and title==current_scene:
		title.get("_sound").shutdown_audio()
		await create_timer(0.25).timeout
		title.queue_free()
		await frames()
	await release_host()
	print("B3_RX37_CARD_PRICE_WINDOW: ",checks," checks, ",failures," failures")
	call_deferred("quit",0 if checks>0 and failures==0 else 1)

func _open_new_radio(location: String,prefs: Dictionary) -> bool:
	if not TitlePreferences.write(Slots.preferences_path(location),prefs) or not await boot_title(location):
		return false
	title.set("campaign_scene_override",RX37SourceHost)
	if not await wait_for_shop("menu_new"): return false
	if not check(host is RXCounterHost and host.counter_language==prefs.language and host.reading_scale==roundi(prefs.font_size*6.25)
		and host.session.snapshot().alpha_shop.profile.get(CardPrice.PROFILE)==CardPrice.ID,"production title New Game binds the selected locale and v4"):
		return false
	return await actions([["intro_skip","DAY_PREP"],["alpha_open","OPEN_IDLE"],["alpha_next_customer","CUSTOMER_ENTER"],
		["alpha_ack_entry","CUSTOMER_ACTIVE"],["alpha_contract_decline","CUSTOMER_ACTIVE"],["alpha_finish_customer","CUSTOMER_EXIT"],
		["alpha_ack_exit","OPEN_IDLE"],["alpha_next_customer","CUSTOMER_ENTER"],["alpha_ack_entry","CUSTOMER_ACTIVE"]]) and (
		host.session.alpha_view().active.id=="visit_g01" and visible_action("rx37_current") and not visible_action("rx_make_offer"))

func _touch_card_category(id: String) -> bool:
	var button := _control(id) as Button
	if not check(button!=null and button.is_visible_in_tree(),"touch category is visible"): return false
	var at := button.get_global_transform_with_canvas()*(button.size*0.5)
	for down: bool in [true,false]:
		var event := InputEventScreenTouch.new()
		event.index = 0
		event.position = root.get_screen_transform()*at
		event.pressed = down
		Input.parse_input_event(event)
	await frames()
	return true

func _card_route(resolution: Vector2i,location: String,sha: String) -> bool:
	var before: Dictionary = host.session.snapshot()
	var base: int = host.session.alpha_view().appraisal.card_price.base
	var specimen: TextureRect = host.rx_counter.article_image
	var front_texture: Texture2D = specimen.texture if is_instance_valid(specimen) else null
	var initial_targets := _layout(["rx37_base","rx37_current"],["rx_inspect","rx_settle_trade","alpha_finish_customer"])
	if not initial_targets: return false
	_control("rx_inspect").grab_focus()
	await counter_key(KEY_SPACE)
	if not check(visible_action("rx37_private_report") and visible_action("rx_inspect_close")
		and not visible_action("rx37_current") and not visible_action("rx_settle_trade")
		and not visible_action("alpha_finish_customer") and not visible_action("rx_dialogue")
		and host.session.snapshot()==before,"Space changes gaze and hides all trading and conversation controls"):
		return false
	var rx = host.rx_counter
	var actual_article: Texture2D = rx.article_image.texture if is_instance_valid(rx.article_image) else null
	if not check(front_texture!=null and front_texture==actual_article,"the same model image survives gaze"): return false
	if not await rx_apply_tool("wear_detail") or not await rx_press("rx_compare"): return false
	var observed := _control("rx_observed_sample") as TextureRect
	var reference := _control("rx_reference_sample") as TextureRect
	if not check(observed!=null and reference!=null and observed.size.y>=216 and reference.size.y>=192
		and not observed.get_global_rect().intersects(reference.get_global_rect()),"separate real and independent guide images"):
		return false
	var open: Dictionary = host.session.snapshot()
	var guide := reference.texture
	if not await rx_press("rx_reference_next") or not check((_control("rx_reference_sample") as TextureRect).texture!=guide
		and host.session.snapshot()==open,"browsing the printed specimens never changes data"):
		return false
	await capture("rx37_appraisal_guide",resolution)
	if not check(await _touch_card_category("rx37_category_exterior") and visible_action("rx_judge_exterior_moderate"),"touch opens exterior choices at native resolution"): return false
	_control("rx_judge_exterior_moderate").grab_focus()
	await counter_key(KEY_ENTER)
	if not check(host.session.snapshot()==open and visible_action("rx_place_judgment_exterior"),
		"keyboard or tap selects a private card without committing"):
		return false
	await counter_key(KEY_ENTER)
	if not check(host.session.alpha_view().appraisal.surface_judgments.exterior=="moderate"
		and host.session.alpha_view().appraisal.card_price.amount==base,
		"placing on the private mat changes only the appraisal"):
		return false
	if not await drag_between(_control("rx_judge_exterior_severe"),_control("rx_private_exterior")): return false
	if not check(host.session.alpha_view().appraisal.surface_judgments.exterior=="severe"
		and host.session.alpha_view().appraisal.public_statements.is_empty(),"pointer drag replaces the physical card privately"):
		return false
	await capture("rx37_private_card_mat",resolution)
	if not await rx_press("rx_inspect_close"): return false
	if not check(visible_action("rx37_present_hypothesis_exterior") and visible_action("rx37_present_target")
		and not visible_action("rx_edit_price") and not visible_action("rx_price_input") and not visible_action("rx_make_offer"),
		"looking back up exposes the same judgment with no manual price controls"):
		return false
	var speech_before: Dictionary = host.session.snapshot()
	if not await drag_between(_control("rx37_present_hypothesis_exterior"),_control("rx37_present_target")): return false
	var price: Dictionary = host.session.alpha_view().appraisal.card_price
	if not check(price.amount==CardPrice.amount(base,-25) and price.last.delta==price.amount-base
		and host.session.snapshot().wallets==speech_before.wallets and host.session.snapshot().ledger==speech_before.ledger,
		"presentation is the only action that changes the authoritative price before checkout"):
		return false
	if not _layout(["rx37_base","rx37_current","rx37_price_change"],["rx_settle_trade","alpha_finish_customer"]):
		return false
	await capture("rx37_presented_price",resolution)
	var slot_dir := Slots.directory(location,0)
	var selected: Dictionary = preload("res://src/content/alpha_b3_seed_authority.gd").select_seed(slot_dir,Slots.KEY)
	if not check(selected.get("campaign_version")==MainSource.CARD_PRICE_VERSION,"title slot recognises card-price profile"):
		return false
	var resumed := Play.fresh(MainSource.content(int(selected.seed),MainSource.CARD_PRICE_VERSION))
	if not check(resumed!=null and ProductRepo.new(slot_dir).load_session(resumed,Slots.KEY).get("ok",false)
		and resumed.alpha_view().appraisal.card_price==price and resumed.snapshot()==host.session.snapshot(),
		"cold restoration before checkout keeps the current signed result"):
		return false
	var repo: RefCounted = host._repo
	host._repo = RefusedSave.new()
	if not await rx_press("rx_settle_trade"): return false
	var after: Dictionary = host.session.snapshot()
	var cues: Dictionary = host.sound.diagnostic_view()
	if not check(host.pending_save and host._blocked and after.ledger.size()==before.ledger.size()+1
		and after.ledger.back().amounts.VKC==price.amount,
		"failed persistence follows one real negotiated transfer"):
		return false
	host._repo = repo
	if not await click_navigation(host,"retry_save"): return false
	if not check(not host.pending_save and host.session.snapshot()==after and host.sound.diagnostic_view().presented==cues.presented,
		"retry persists only, without another ledger entry or cash cue"):
		return false
	await capture("rx37_actual_receipt",resolution)
	var file := FileAccess.open(out.path_join("rx37_witness.json"),FileAccess.WRITE)
	if file==null: return false
	file.store_string(JSON.stringify({"checkout":sha,"seed":selected.seed,"locale":host.counter_language,
		"height":resolution.y,"reading_scale":host.reading_scale,"base":base,"price":price,"receipt":after.ledger.back()}))
	file.close()
	return true
