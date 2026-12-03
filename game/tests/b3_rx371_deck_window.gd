extends "res://tests/b3_rx33_core_product_window.gd"
## Args: capture dir, 720|1080, ko|en, 100|125|150, checkout SHA.
const PricePolicy = preload("res://src/domain/b3_card_price.gd")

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
	var location := "user://zt_rebuild/rx371_native_%d"%Time.get_ticks_usec()
	var ready := false
	if check(await configure_native_window(size),"real native window"):
		ready = await _open_deck_counter(location,preferences)
		if ready: ready = await _guide_to_deck(size)
		if ready: ready = await _deck_to_customer(size,args[4])
	check(ready,"RX3.7.1 complete native guide, deck, dialogue and settlement")
	if is_instance_valid(title) and title==current_scene:
		title.get("_sound").shutdown_audio()
		await create_timer(0.25).timeout
		title.queue_free()
		await frames()
	await release_host()
	print("B3_RX371_DECK_WINDOW: ",checks," checks, ",failures," failures")
	call_deferred("quit",0 if checks>0 and failures==0 else 1)

func _open_deck_counter(location: String,preferences: Dictionary) -> bool:
	if not TitlePreferences.write(Slots.preferences_path(location),preferences) or not await boot_title(location) or not await wait_for_shop("menu_new"):
		return false
	if not check(PricePolicy.guide_deck(host.session.snapshot().alpha_shop.profile)
		and host.counter_language==preferences.language and host.reading_scale==roundi(preferences.font_size*6.25),
		"the actual default product selects the guide-deck profile, language and reading settings"): return false
	return await actions([["intro_skip","DAY_PREP"],["alpha_open","OPEN_IDLE"],["alpha_next_customer","CUSTOMER_ENTER"],
		["alpha_ack_entry","CUSTOMER_ACTIVE"],["alpha_contract_decline","CUSTOMER_ACTIVE"],["alpha_finish_customer","CUSTOMER_EXIT"],
		["alpha_ack_exit","OPEN_IDLE"],["alpha_next_customer","CUSTOMER_ENTER"],["alpha_ack_entry","CUSTOMER_ACTIVE"]]) and (
		host.session.alpha_view().active.id=="visit_g01" and visible_action("rx_settle_trade") and not visible_action("rx_make_offer"))

func _touch(id: String) -> bool:
	var control := _control(id)
	if not check(control!=null and control.is_visible_in_tree(),"real tap source "+id): return false
	var at := _document_point(control)
	if not check(at.is_finite(),"exposed physical touch point "+id): return false
	for down: bool in [true,false]:
		var event := InputEventScreenTouch.new()
		event.index = 0
		event.position = root.get_screen_transform()*at
		event.pressed = down
		Input.parse_input_event(event)
	await frames()
	return true

func _choose_printed_option(id: String,key: String) -> bool:
	var picker := _control(id) as OptionButton
	if picker!=null and picker.is_visible_in_tree():
		for index: int in picker.item_count:
			if str(picker.get_popup().get_item_metadata(index))==key:
				picker.select(index)
				picker.item_selected.emit(index)
				await frames()
				return true
	return check(false,"direct printed option is available: "+id+" / "+key)

func _money_unchanged(initial: Dictionary,active: Dictionary) -> bool:
	return initial.wallets==active.wallets and initial.ledger==active.ledger and initial.items==active.items

func _guide_to_deck(size: Vector2i) -> bool:
	var initial: Dictionary = host.session.snapshot()
	_control("rx_inspect").grab_focus()
	await counter_key(KEY_SPACE)
	await create_timer(0.32).timeout
	if visible_action("rx375_compare") and not await rx_press("rx375_compare"): return false
	if not check(visible_action("rx375_wear_print_moderate") and visible_action("rx371_surface_material")
		and visible_action("rx_condition_book") and visible_action("rx371_deposit")
		and not visible_action("rx37_category_exterior") and not visible_action("rx37_model_choice")
		and not visible_action("rx37_current") and not visible_action("rx_dialogue") and not visible_action("rx_settle_trade")
		and host.session.snapshot()==initial,"lowered real open guide, private deck, and no price or negotiation controls"):
		return false
	if not await rx_apply_tool("wear_detail") or not await rx_press("rx375_expand_moderate"): return false
	var plate := _control("rx_reference_sample") as TextureRect
	var observed := _control("rx_observed_sample") as TextureRect
	if not check(plate!=null and observed!=null and plate.size.y>=192 and observed.size.y>=216
		and not plate.get_global_rect().intersects(observed.get_global_rect()),"216px observation and independent 192px print"): return false
	var before_drag: Dictionary = host.session.snapshot()
	await capture("rx371_book_and_observation",size)
	if (not await drag_with_result(_control("rx371_surface_exterior"),_control("rx_specimen"),false)
		or not check(host.session.snapshot()==before_drag,"the actual item is a wrong drop target for a private card")):
		return false
	if not await rx_press("rx371_turn_grade"): return false
	var reference := _control("rx371_surface_exterior")
	var key := str(reference.get_meta("card_key"))
	if not check(key=="hypothesis/exterior/severe","grade change turns the physical print"): return false
	if not await drag_between(reference,_control("rx371_deposit")): return false
	var card := _control("rx371_deck_hypothesis_exterior")
	if not check(card!=null and card.get_meta("card_key")==key
		and host.session.snapshot().revision==before_drag.revision+1
		and host.session.alpha_view().appraisal.public_statements.is_empty(),"same print becomes one private card without a statement"):
		return false
	var material_start: Dictionary = host.session.snapshot()
	if not await rx_press("rx371_turn_material"): return false
	if not check(_control("rx371_surface_exterior").get_meta("card_key")==key and host.session.snapshot()==material_start,
		"turning to another material keeps the independent exterior judgment"): return false
	if not await _touch("rx371_surface_material") or not check(root.gui_get_focus_owner()==_control("rx371_deposit"),
		"touch picks up the printed material label without placing it"):
		return false
	await counter_key(KEY_ENTER)
	if not check(host.session.alpha_view().appraisal.surface_judgments.material=="plastic"
		and host.session.alpha_view().appraisal.surface_judgments.exterior=="severe","keyboard places the actual touch-picked material"): return false
	if not await rx_press("rx371_deck_hypothesis_material") or not await rx_press("rx371_remove_hypothesis_material"): return false
	var after_remove: Dictionary = host.session.snapshot()
	if not await rx_press("rx371_surface_material"): return false
	await counter_key(KEY_ESCAPE)
	if not check(not visible_action("rx371_deck_hypothesis_material") and host.session.snapshot()==after_remove,
		"removal is private and cancel leaves the unplaced print out of the deck"):
		return false

	if not await rx_press("rx371_chapter_next"): return false
	if not await _file_acquired_identity(size): return false
	if not await rx_press("rx371_chapter_next"): return false
	var function := _control("rx371_supported_plate")
	if not check(function!=null and function.get_meta("card_slot")=="function_detail","existing function has a printed reference and no invented composition"): return false
	if not await drag_between(function,_control("rx371_deposit")): return false

	var private_state: Dictionary = host.session.snapshot()
	if not await rx_press("rx_inspect_close") or not check(
		not visible_action("rx371_deck_fact_wear_detail") and visible_action("rx371_deck_hypothesis_exterior")
		and not visible_action("rx37_tab_fact") and host.session.snapshot()==private_state,
		"the consolidated deck shows only prepared cards and no observation selection tab"):
		return false
	if not await rx_press("rx_inspect"): return false
	await create_timer(0.32).timeout
	if not await _choose_printed_option("rx375_observation_index","wear_detail"): return false
	if not await drag_between(_control("rx371_observed_wear_detail"),_control("rx371_deposit")): return false
	var admitted := _control("rx371_deck_fact_wear_detail")
	if not check(admitted!=null and admitted.get_meta("card_kind")=="fact"
		and _money_unchanged(initial,host.session.snapshot()),"dragging the inspected surface prepares a distinct fact"):
		return false
	await capture("rx371_fact_in_private_deck",size)
	await capture("rx371_guide_to_deck",size)
	return await rx_press("rx_inspect_close")

func _file_acquired_identity(size: Vector2i) -> bool:
	var before: Dictionary = host.session.snapshot()
	if not check(visible_action("rx375_unidentified") and not visible_action("rx371_model_plate")
		and not visible_action("rx371_model_search") and not host.rx_counter.get("_view").has("model_index"),
		"identification starts without model names, registry, search or art"): return false
	await capture("rx375_unidentified",size)
	if not await rx_apply_tool("identity"): return false
	var data: Dictionary = host.session.alpha_view().appraisal
	var plate := _control("rx371_model_plate")
	if not check(plate!=null and plate.get_meta("card_key")=="hypothesis/identity/portable_radio"
		and plate.get_meta("guide_origin").get("identification")=="current_identity"
		and visible_action("rx371_observed_identity") and data.surface_judgments.get("identity","unknown")=="unknown"
		and host.session.snapshot().revision==before.revision+1,
		"existing inspection reveals the acquired identity and its reference; filing is still manual"): return false
	await capture("rx375_acquired_identification",size)
	if not await drag_between(plate,_control("rx371_deposit")): return false
	return check(host.session.snapshot().revision==before.revision+2
		and host.session.alpha_view().appraisal.surface_judgments.get("identity")=="portable_radio",
		"explicit extraction files exactly one private model judgment")

func _deck_to_customer(size: Vector2i,sha: String) -> bool:
	var before: Dictionary = host.session.snapshot()
	var original: Dictionary = host.session.alpha_view().appraisal.card_price
	var card := _control("rx371_deck_hypothesis_exterior")
	var key := str(card.get_meta("card_key")) if card else ""
	if not check(card!=null and key=="hypothesis/exterior/severe"
		and visible_action("rx371_customer_target") and not visible_action("rx_price_input"),
		"the same card is physically present after looking up"):
		return false
	if not await drag_between(card,_control("rx371_customer_target")): return false
	var first: Dictionary = host.session.snapshot()
	var price: Dictionary = host.session.alpha_view().appraisal.card_price
	if not check(first.revision==before.revision+1 and price.amount==PricePolicy.amount(int(original.amount),-25)
		and price.last.delta==price.amount-original.amount and _money_unchanged(before,first),
		"one drop commits one card, one signed price delta and no transfer"):
		return false
	if visible_action("rx373_presented_document"):
		await capture("rx373_presented_document",size)
	await create_timer(0.20).timeout
	var confirm := _control("rx_settle_trade") as Button
	if not check(host.rx_counter.exchange_busy() and confirm.disabled and not visible_action("rx37_current")
		and visible_action("rx371_alexei") and not visible_action("rx371_customer"),
		"the first line is Alexei's, with settlement locked during presentation"):
		return false
	await capture("rx371_alexei_speech",size)
	if not await rx_press("rx371_skip_exchange"): return false
	if not check(host.session.snapshot()==first and visible_action("rx371_customer") and visible_action("rx371_price_transition")
		and not host.rx_counter.exchange_busy() and not bool(_control("rx371_deck_hypothesis_exterior").get_meta("can_present")),
		"skipping reveals the real reply and final price with no replay and no duplicate disclosure"):
		return false
	var player_line := (_control("rx371_alexei") as Label).text
	var customer_line := (_control("rx371_customer") as Label).text
	var transition := (_control("rx371_price_transition") as Label).text
	if not check(player_line.contains("badly worn" if host.counter_language=="en" else "손상이 꽤 심해")
		and customer_line.contains("%d %s"%[price.amount,price.currency])
		and transition=="%d → %d %s"%[original.amount,price.amount,price.currency],
		"actual localized sentences and receipt agree with this exact disclosure"): return false
	if not _layout(["rx371_alexei","rx371_customer","rx371_price_transition","rx37_price_change"],
		["rx_settle_trade","alpha_finish_customer"]):
		return false
	await capture("rx371_customer_and_signed_price",size)
	if not await to_title() or not await wait_for_shop("menu_continue"): return false
	if not check(host.session.snapshot()==first and not host.rx_counter.exchange_busy() and visible_action("rx371_alexei")
		and visible_action("rx371_customer") and visible_action("rx371_price_transition"),
		"cold resume restores both turns and the final price without replay"):
		return false
	host.reduce_motion = true
	host.refresh()
	await frames()
	if not await rx_press("rx_inspect") or not await rx_press("rx375_expand_moderate"): return false
	var private_before: Dictionary = host.session.snapshot()
	if not await drag_between(_control("rx371_surface_exterior"),_control("rx371_deck_hypothesis_exterior")):
		return false
	var prepared: Dictionary = host.session.alpha_view().appraisal
	if not check(prepared.surface_judgments.exterior=="moderate" and prepared.card_price==price
		and _money_unchanged(private_before,host.session.snapshot()),"another guide print replaces only the private slot"):
		return false
	if not await rx_press("rx_inspect_close") or not await _present_with_keyboard("rx371_deck_hypothesis_exterior"): return false
	var corrected: Dictionary = host.session.alpha_view().appraisal.card_price
	if not check(corrected.amount==PricePolicy.amount(int(original.amount),-10) and corrected.last.op=="correct"
		and corrected.last.delta==corrected.amount-price.amount and not host.rx_counter.exchange_busy()
		and visible_action("rx371_alexei") and visible_action("rx371_customer"),
		"reduced motion shows both turns with the actual correction and no repeat input"):
		return false
	if not await rx_press("rx371_spoken_log"): return false
	await capture("rx373_public_statement_sheet",size)
	if not await rx_press("rx_withdraw_judgment_exterior"): return false
	var withdrawn: Dictionary = host.session.alpha_view().appraisal.card_price
	if not check(withdrawn.amount==original.amount and withdrawn.last.op=="withdraw"
		and withdrawn.last.delta==withdrawn.amount-corrected.amount,"explicit withdrawal in the record reverts only the public effect"):
		return false
	if not await rx_press("rx371_spoken_log"): return false
	var last_ids := ["rx371_deck_hypothesis_exterior","rx371_deck_hypothesis_identity",
		"rx371_deck_hypothesis_function_detail","rx371_deck_fact_wear_detail"]
	for id: String in last_ids:
		var tab := _control(id)
		if not check(tab!=null and tab.is_visible_in_tree() and _clip_to_view(tab).encloses(tab.get_global_rect()),
			"every original prepared document is now in the viewport together: "+id): return false
	var observation := _control("rx371_deck_fact_wear_detail")
	if not check(observation!=null and observation.get_meta("card_key")=="fact/wear_detail/surface_observed",
		"the prepared fact card is still in the same deck after cold load"):
		return false
	var before_fact: Dictionary = host.session.snapshot()
	if not await _present_with_keyboard("rx371_deck_fact_wear_detail"): return false
	var latest: Dictionary = host.session.alpha_view().appraisal.card_price
	if not check(host.session.snapshot().revision==before_fact.revision+1 and not host.rx_counter.exchange_busy()
		and visible_action("rx371_alexei") and visible_action("rx371_customer") and visible_action("rx37_price_change")
		and latest.amount==original.amount and latest.last.delta==0 and _money_unchanged(before,host.session.snapshot()),
		"the prepared observation is disclosed once and reports its truthful zero movement"):
		return false

	if not await rx_press("rx_settle_trade"): return false
	var after: Dictionary = host.session.snapshot()
	if not check(after.ledger.size()==before.ledger.size()+1 and after.ledger.back().amounts.VKC==latest.amount,
		"the transaction records exactly the final native receipt"):
		return false
	await capture("rx371_settled_receipt",size)
	var output := FileAccess.open(out.path_join("rx371_native.json"),FileAccess.WRITE)
	if output==null: return false
	output.store_string(JSON.stringify({"checkout":sha,"seed":before.alpha_shop.profile.visit_random.seed,
		"height":size.y,"language":host.counter_language,"scale":host.reading_scale,"card":key,
		"base":original,"first":price,"corrected":corrected,"withdrawn":withdrawn,"latest":latest,"receipt":after.ledger.back()}))
	output.close()
	return true

func _present_with_keyboard(id: String) -> bool:
	var card := _control(id)
	if not check(card!=null and card.is_visible_in_tree(),"visible keyboard document "+id): return false
	var before: Dictionary = host.session.snapshot()
	card.grab_focus()
	await counter_key(KEY_ENTER)
	if not check(root.gui_get_focus_owner()==_control("rx371_customer_target") and host.session.snapshot()==before,
		"keyboard pickup only arms the customer drop target"): return false
	await counter_key(KEY_ENTER)
	await frames()
	return true

# Rotated leaves overlap by design. Find a point that belongs to the actual
# top paper for touch and use the raised face for the inherited native drag.
func _document_point(control: Control) -> Vector2:
	var transform := control.get_global_transform_with_canvas()
	if not str(control.name).begins_with("rx371_deck_"):
		return transform*(control.size*0.5)
	return _folio_point(control)

func _folio_point(control: Control) -> Vector2:
	var transform := control.get_global_transform_with_canvas()
	var siblings := control.get_parent().get_children()
	for y in range(9,int(control.size.y)-10,8):
		for x in range(10,int(control.size.x)-10,8):
			var candidate := transform*Vector2(x,y)
			var owned := true
			for n in range(control.get_index()+1,siblings.size()):
				var top := siblings[n] as Control
				if top and top.is_visible_in_tree() and Rect2(Vector2.ZERO,top.size).has_point(
						top.get_global_transform_with_canvas().affine_inverse()*candidate):
					owned = false
					break
			if owned: return candidate
	return Vector2.INF

func rx_press(id: String) -> bool:
	if id.begins_with("rx371_deck_"):
		var paper := _control(id)
		if paper:
			paper.grab_focus()
			await create_timer(0.17).timeout
	return await super.rx_press(id)

func drag_with_result(source: Control,target: Control,expected: bool) -> bool:
	for node: Control in [source,target]:
		if is_instance_valid(node) and str(node.name).begins_with("rx371_deck_"):
			node.grab_focus()
			await create_timer(0.17).timeout
	return await super.drag_with_result(source,target,expected)
