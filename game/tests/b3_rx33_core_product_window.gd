extends "res://tests/b3_rx32_product_reading_window.gd"
## Args: out 720|1080 ko|en 100 (fixed) main|lab|work|work-resale|documents|quick-main|quick-lab|speech-save.
## Additional native space/environment modes: window-main|window-lab.
## Sample mode: ... sample-main|sample-lab coverage.json material grade SHA.
const Composite = preload("res://src/domain/b3_f3_composite_trial.gd")
const MainSource = preload("res://src/content/b3_integrated_campaign_seed.gd")
const SurfaceFraming = preload("res://src/presentation/b3_surface_context.gd")

func run() -> void:
	var args := OS.get_cmdline_user_args()
	var sample_mode := args.size()==9 and args[4] in ["sample-main","sample-lab"]
	var standard := args.size()==5 and args[4] in ["main","lab","work","work-resale","documents","quick-main","quick-lab","speech-save","window-main","window-lab"]
	if not (sample_mode or standard) or not TEST_SIZES.has(args[1]) or args[2] not in ["ko","en"] or args[3] not in ["100"]:
		quit(2)
		return
	out = args[0]
	if DirAccess.make_dir_recursive_absolute(out)!=OK:
		quit(2)
		return
	var limit: Vector2i = TEST_SIZES[args[1]]
	var prefs := TitlePreferences.defaults()
	prefs.language = args[2]
	prefs.motion = args[4].begins_with("window-")
	prefs.sound = false
	var location := "user://zt_rebuild/rx33_%s_%d"%[args[4],Time.get_ticks_usec()]
	if check(await configure_native_window(limit),"native RX3.3 window"):
		var success := false
		if sample_mode:
			success = await _sample_route(location,prefs,limit,args)
		elif args[4]=="documents":
			success = await _closing_pledge(location,prefs,limit)
		elif args[4] in ["work","work-resale"]:
			success = await _work_route(location,prefs,limit,args[4]=="work-resale")
		elif args[4]=="speech-save":
			success = await _speech_save_route(location,prefs,limit)
		elif args[4].begins_with("quick-"):
			success = await _quick_trade_route(location,prefs,limit,args[4]=="quick-lab")
		elif args[4].begins_with("window-"):
			if await _open_trade(location,prefs,args[4]=="window-lab"):
				success = await _window_route(limit)
		elif await _open_trade(location,prefs,args[4]=="lab"):
			success = await _counter_route(limit,args[4]=="lab")
			if success and args[4]=="lab":
				success = await _lab_service(limit,location+"_service",prefs)
		check(success,"RX3.3 production witness "+args[4])
	if is_instance_valid(title) and title==current_scene:
		title.get("_sound").shutdown_audio()
		await create_timer(0.25).timeout
		title.queue_free()
		await frames()
	await release_host()
	print("B3_RX33_CORE_PRODUCT_WINDOW: ",checks," checks, ",failures," failures")
	Node.print_orphan_nodes()
	call_deferred("quit",0 if checks>0 and failures==0 else 1)

func _quick_trade_route(location: String,prefs: Dictionary,limit: Vector2i,lab: bool) -> bool:
	if not await _open_trade(location+"_decline",prefs,lab): return false
	var before: Dictionary = host.session.snapshot()
	if not check(visible_action("rx_specimen") and visible_action("rx_make_offer")
		and visible_action("alpha_finish_customer") and not visible_action("rx_condition_book"),
		"the active visitor presents an article, an offer and a decline without opening the guide"): return false
	await capture("rx34_quick_desk",limit)
	if not await click("alpha_finish_customer","CUSTOMER_EXIT"): return false
	if not check(host.session.snapshot().ledger==before.ledger and host.session.snapshot().wallets==before.wallets,
		"declining leaves cash and ledger intact"): return false
	await release_host()
	if not await _open_trade(location+"_offer",prefs,lab): return false
	before = host.session.snapshot()
	if not await rx_press("rx_make_offer"): return false
	var offers: Array = host.session.alpha_view().appraisal.offers
	if not check(offers.size()==1,"one price offer is recorded"): return false
	var offer: Dictionary = offers[0]
	if not check(offer.public_cards.is_empty() and host.session.snapshot().wallets==before.wallets
		and host.session.snapshot().items==before.items and host.session.snapshot().ledger==before.ledger,
		"one-step offer with no investigation or disclosure still requires a separate settlement"): return false
	await capture("rx34_quick_reply",limit)
	if lab and visible_action("rx_accept_counter") and not await rx_press("rx_accept_counter"): return false
	if not await rx_press("rx_settle_trade"): return false
	return check(host.session.snapshot().ledger.size()==before.ledger.size()+1,
		"explicit settlement creates the receipt that the decline branch did not")

func _window_route(limit: Vector2i) -> bool:
	var shop := host as RXCounterHost
	var room = shop.get("_counter_room")
	if not check(is_instance_valid(room) and visible_action("rx_inspect") and not visible_action("rx_condition_book"),
		"production window and closed book are present before observation"): return false
	var start: Dictionary = shop.session.snapshot()
	if not await rx_press("rx_edit_price"): return false
	var input := _control("rx_price_input") as LineEdit
	if not check(input!=null,"physical price ticket opens a numeric editor"): return false
	var quoted_text := input.text
	input.grab_focus()
	await counter_key(KEY_SPACE)
	if not check(is_zero_approx(room.gaze) and shop.session.snapshot()==start,"the active price editor receives Space before the gaze shortcut"): return false
	input = _control("rx_price_input") as LineEdit
	input.text = quoted_text
	input.text_changed.emit(quoted_text)
	input.release_focus()

	room._rng.seed = 3501
	room._remaining = 0.0
	await frames()
	var kind := int(room._effect)
	if not check(kind>0,"the active room schedules a decor-only effect"): return false
	await counter_key(KEY_SPACE)
	await create_timer(0.26).timeout
	if not check(is_equal_approx(room.gaze,1.0) and visible_action("rx_inspect_close")
		and shop.session.snapshot()==start,"Space lowers the same counter without visiting or inspecting"): return false
	if not check(not visible_action("stockroom") and visible_action("rx_tool_wear_detail"),
		"lowered tools are visible without management shortcuts covering their input area"): return false
	var hidden_at := float(room._elapsed)
	await create_timer(0.16).timeout
	if not check(is_equal_approx(room._elapsed,hidden_at) and room._effect==kind,"an occluded pane retains the same effect and position"): return false
	if not await rx_press("rx_compare") or not await rx_press("rx_reference_next"): return false
	var print_texture := (_control("rx_reference_sample") as TextureRect).texture
	if not await rx_press("rx_inspect_close"): return false
	await create_timer(0.26).timeout
	if not check(is_zero_approx(room.gaze) and not visible_action("rx_condition_book")
		and room._effect==kind and room._elapsed>hidden_at
		and (_control("rx_price_input") as LineEdit).text==quoted_text,
		"look-up restores the draft and resumes the same pane effect"): return false
	if not check(visible_action("stockroom"), "upright counter restores the stockroom shortcut"): return false
	var effect_at := float(room._elapsed)
	paused = true
	await create_timer(0.16).timeout
	paused = false
	if not check(is_equal_approx(room._elapsed,effect_at),"scene pause freezes the decorative clock"): return false
	shop.refresh()
	await frames()
	if not check(shop.get("_counter_room")==room and room._effect==kind and room._elapsed>=effect_at,
		"ordinary scene redraw retains the same ambient clock"): return false
	if not await rx_press("rx_inspect"): return false
	await create_timer(0.26).timeout
	if not check(visible_action("rx_condition_book") and (_control("rx_reference_sample") as TextureRect).texture==print_texture
		and shop.session.snapshot()==start,"the same book stays open on the same independent specimen"): return false
	await capture("rx35_closed_window_guide",limit)
	var held: Dictionary = shop.session.snapshot()
	shop.reduce_motion = true
	shop.refresh()
	await frames()
	if not await rx_press("rx_inspect_close"): return false
	return check(is_zero_approx(room.gaze) and room._effect==0 and shop.session.snapshot()==held,
		"reduced-motion mode moves immediately with only static panes")

func _counter_route(limit: Vector2i,lab: bool) -> bool:
	if not await rx_press("rx_edit_price"): return false
	if not await rx_press("rx_specimen") or not await rx_choose_tool("wear_detail"): return false
	var opened: int = host.session.snapshot().revision
	_control("rx_tool_wear_detail").grab_focus()
	await counter_key(KEY_ENTER)
	if not check(host.session.snapshot().revision==opened and root.gui_get_focus_owner()==_control("rx_specimen"),
		"keyboard picks up the instrument and focuses its real target without observing yet"): return false
	await counter_key(KEY_ENTER)
	if not check(host.session.snapshot().revision==opened+1,"keyboard applies one authorized observation"): return false
	if not await rx_press("rx_compare"): return false
	var start: Dictionary = host.session.snapshot()
	var article := _control("rx_observed_sample") as TextureRect
	var guide := _control("rx_reference_sample") as TextureRect
	var reading := _layout(["rx_observed_label","rx_reference_label","rx_observation"],
		["rx_compare","rx_guess_tab","rx_reference_next","rx_evidence_wear_detail","rx_price_input"])
	await capture("rx33_counter_pair",limit)
	if not check(reading and article!=null and guide!=null and article.size.y>=192 and guide.size.y>=192,
		"independent comparison with usable targets"): return false
	var print_texture := guide.texture
	var article_texture := article.texture
	_control("rx_reference_next").grab_focus()
	await counter_key(KEY_ENTER)
	guide = _control("rx_reference_sample") as TextureRect
	article = _control("rx_observed_sample") as TextureRect
	if not check(guide!=null and article!=null and guide.texture!=print_texture and article.texture==article_texture
		and host.session.snapshot()==start,"keyboard guide change leaves physical specimen and revision unchanged"): return false
	if not await rx_press("rx_guess_tab"): return false
	var notes := _layout(["rx_private_exterior","rx_private_material"],["rx_judge_exterior_minimal","rx_judge_material_metal"])
	await capture("rx33_counter_notes",limit)
	if not notes: return false
	var assessment_base: Dictionary = host.session.snapshot()
	if not await drag_with_result(_control("rx_judge_exterior_minimal"),_control("rx_private_material"),false): return false
	if not check(host.session.snapshot()==assessment_base,"a judgment cannot be placed on a different card's target"): return false
	for judgment: String in ["minimal","severe","unknown","moderate"]:
		var id := "rx_judge_exterior_"+judgment
		if judgment=="severe":
			if not await drag_between(_control(id),_control("rx_private_exterior")): return false
		else:
			var unheld: Dictionary = host.session.snapshot()
			if not await rx_press(id): return false
			if not check(host.session.snapshot()==unheld,"picking up a private card does not submit it"): return false
			if not await rx_press("rx_place_judgment_exterior"): return false
		var local: Dictionary = host.session.alpha_view().appraisal
		if not check(local.surface_judgments.get("exterior","unknown")==judgment and local.offers.is_empty()
			and not local.cards.any(func(row:Dictionary)->bool:return row.public_active)
			and host.session.snapshot().items==assessment_base.items
			and host.session.snapshot().wallets==assessment_base.wallets and host.session.snapshot().ledger==assessment_base.ledger,
			"an arbitrary private card can change or defer without disclosure, transfer or response"): return false
	if not await rx_press("rx_judge_material_metal") or not await rx_press("rx_place_judgment_material"): return false
	if not await rx_press("rx_speak_judgment_exterior"): return false
	var judgment: Dictionary = host.session.alpha_view().npc_context.latest_spoken
	if not check(judgment.statement_kind=="hypothesis" and judgment.value=="moderate"
		and host.session.alpha_view().appraisal.offers.is_empty(),"the selected judgment can be explicitly spoken before an offer"): return false
	if not await rx_press("rx_withdraw_judgment_exterior") or not await rx_press("rx_guess_tab"): return false
	var card_base: int = host.session.snapshot().revision
	if not await drag_between(_control("rx_evidence_wear_detail"),_control("rx_dialogue_desk")): return false
	var live: Dictionary = host.session.alpha_view()
	if not check(host.session.snapshot().revision==card_base+1 and live.appraisal.offers.is_empty()
		and live.appraisal.cards.any(func(row:Dictionary)->bool:return row.slot=="wear_detail" and not row.selected and row.public_active)
		and live.npc_context.latest_spoken.statement_kind=="fact",
		"dragging to the visitor speaks the observation without queuing price or transferring money"): return false
	await capture("rx341_spoken_before_price",limit)
	if not await rx_press("rx_attached_facts"): return false
	if not check(visible_action("rx_review_wear_detail"),"the same card spread provides access to the original observation"): return false
	await capture("rx33_counter_attached",limit)
	if not await rx_press("rx_review_wear_detail") or not await rx_press("rx_use_quote"): return false
	var price := _control("rx_price_input") as LineEdit
	if not check(price!=null and price.text.is_valid_int(),"public quote populates the working draft"): return false
	var amount := int(price.text)
	if amount>1 and not await rx_press("rx_price_down"): return false
	price = _control("rx_price_input") as LineEdit
	price.grab_focus()
	await counter_key(KEY_ENTER)
	live = host.session.alpha_view()
	if not check(not live.appraisal.offers.is_empty() and host.session.snapshot().ledger==start.ledger
		and host.session.snapshot().wallets==start.wallets,"a submitted offer receives an actual response without settlement"): return false
	var offer: Dictionary = live.appraisal.offers.back()
	var disclosed: Array = offer.get("statement_basis",[])
	if not check(offer.public_cards.is_empty() and disclosed.size()==1 and disclosed[0].slot=="wear_detail"
		and live.appraisal.surface_judgments.material=="metal" and disclosed[0].statement_kind=="fact"
		and live.appraisal.cards.any(func(row:Dictionary)->bool:return row.slot=="wear_detail" and row.public_active),
		"offer records the earlier active observation once; withdrawn or unspoken judgments do not enter its basis"): return false
	await capture("rx33_counter_reply",limit)
	if visible_action("rx_accept_counter"):
		if not check(lab,"counteroffer remains isolated to the lab") or not await rx_press("rx_accept_counter"): return false
	elif not visible_action("rx_settle_trade") and amount>1:
		if not await rx_press("rx_use_quote") or not await rx_press("rx_make_offer"): return false
	if not check(visible_action("rx_settle_trade") and visible_action("rx_attached_facts"),"agreement retains the evidence slip and requires settlement"): return false
	await capture("rx33_counter_agreement",limit)
	if not await rx_press("rx_settle_trade") or not await click("alpha_ack_exit","OPEN_IDLE"): return false
	return check(host.session.snapshot().ledger.size()==start.ledger.size()+1,"the actual agreement is settled once")

func _speech_save_route(location: String,prefs: Dictionary,limit: Vector2i) -> bool:
	if not await _open_trade(location,prefs,false): return false
	if not await rx_press("rx_specimen") or not await rx_apply_tool("wear_detail"): return false
	var before: Dictionary = host.session.snapshot()
	var av: Dictionary = host.sound.diagnostic_view()
	var repo: RefCounted = host._repo
	host._repo = RefusedSave.new()
	if not await rx_press("rx_evidence_wear_detail"): return false
	var pending: Dictionary = host.session.snapshot()
	if not check(host._blocked and host.pending_save and pending.revision==before.revision+1
		and host.sound.diagnostic_view().presented==av.presented
		and host.session.alpha_view().appraisal.public_statements.size()==1,
		"speech applied once but presentation is blocked by failed save"): return false
	host._repo = repo
	if not await click_navigation(host,"retry_save"): return false
	if not check(not host._blocked and host.session.snapshot()==pending
		and host.sound.diagnostic_view().presented==av.presented,
		"retry saves exactly the same speech without replaying the cue"): return false
	if not await to_title() or not await wait_for_shop("menu_continue"): return false
	if not check(host.session.snapshot()==pending and visible_action("rx_spoken"),
		"cold resume restores the exact spoken record and projected dialogue"): return false
	await capture("rx341_spoken_restored",limit)
	return true

func _evening_fixture(resale: bool) -> RefCounted:
	for seed_value: int in range(101,125):
		var s := Play.fresh(MainSource.content(seed_value))
		if s==null or not Play.go(s,"alpha_open"): return null
		if Composite.BUY not in s.snapshot().alpha_shop.random_visits.plan or not Play.reach(s,Composite.BUY): continue
		var state: Dictionary = s.snapshot()
		var visit: Dictionary = state.visits[Composite.BUY]
		var fit: Dictionary = s.spatial_fit(Composite.ROOT,"player_stock")
		if not fit.get("ok",false): continue
		var amount := int(visit.prices[Composite.ROOT].VKC)
		var transaction := {"visit_id":Composite.BUY,"item_id":Composite.ROOT,"seller":visit.seller,"buyer":"player",
			"currency":"VKC","amount":amount,"inventory":"player_stock","x":fit.x,"y":fit.y,"rotated":fit.rotated}
		if Play.go(s,"alpha_price_offer",{"amount":amount}) and Play.go(s,"alpha_trade",transaction) \
			and Play.sequence(s,["alpha_ack_exit","alpha_close","alpha_settle"]):
			if resale:
				var tomorrow := Play.fresh(MainSource.content(seed_value))
				if tomorrow==null or not tomorrow.restore(s.snapshot()) or not Play.sequence(tomorrow,["alpha_next_day","alpha_prepare_day","alpha_open"]): continue
				if Composite.SUPPLY not in tomorrow.snapshot().alpha_shop.random_visits.plan: continue
				if not _resale_plan_witness(tomorrow): continue
				print("RX341_RESALE_PLAN_WITNESS seed=",seed_value)
			return s
	return null

# A disposable authority-only continuation of the same day-one acquisition.
# Never insert visits or change planner weights. Prove supply, repair,
# pre-opening display and the actual finite buyer before selecting the
# native fixture; the real UI route must repeat those actions itself.
func _resale_plan_witness(s: RefCounted) -> bool:
	if not Play.reach(s,Composite.SUPPLY): return false
	var visit: Dictionary = s.snapshot().visits[Composite.SUPPLY]
	var fit: Dictionary = s.spatial_fit(Composite.SPARE,"player_stock")
	if not fit.get("ok",false): return false
	var amount: int = int(visit.prices[Composite.SPARE].VKC)
	if not Play.go(s,"alpha_price_offer",{"amount":amount}): return false
	if not Play.go(s,"alpha_trade",{"visit_id":Composite.SUPPLY,"item_id":Composite.SPARE,"seller":visit.seller,"buyer":"player",
		"currency":"VKC","amount":amount,"inventory":"player_stock","x":fit.x,"y":fit.y,"rotated":fit.rotated}): return false
	if not Play.sequence(s,["alpha_ack_exit","alpha_close","alpha_settle"]): return false
	var payload := _detach_payload(s,Composite.BAD)
	if payload.is_empty():
		print("RX341_RESALE_WITNESS no safe detach placement")
		return false
	if not Play.go(s,"spatial_detach",payload): return false
	var attach := {"actor":"player","root_id":Composite.ROOT,"child_id":Composite.SPARE}
	var attach_preview: Dictionary = s.spatial_action_preview("spatial_attach",attach)
	if not attach_preview.get("ok",false):
		print("RX341_RESALE_WITNESS attach preview ",attach_preview)
		return false
	if not Play.go(s,"spatial_attach",attach):
		print("RX341_RESALE_WITNESS attach invariant ",s.get("_validation_error"))
		return false
	if not Play.go(s,"spatial_restore_item",{"actor":"player","item_id":Composite.ROOT}): return false
	if not Play.display(s,Composite.ROOT): return false
	if not Play.sequence(s,["alpha_next_day","alpha_prepare_day","alpha_open"]): return false
	if Composite.SELL not in s.snapshot().alpha_shop.random_visits.plan: return false
	if not Play.reach(s,Composite.SELL) or s.alpha_view().get("customer_bid_vkc",0)!=100: return false
	var sale: Dictionary = s.snapshot().visits[Composite.SELL]
	var buyer_fit: Dictionary = s.spatial_fit(Composite.ROOT,str(sale.buyer)+"_grid")
	if not buyer_fit.get("ok",false): return false
	if not Play.go(s,"alpha_price_offer",{"amount":100}): return false
	return Play.go(s,"alpha_trade",{"visit_id":Composite.SELL,"item_id":Composite.ROOT,"seller":"player","buyer":sale.buyer,
		"currency":"VKC","amount":100,"inventory":str(sale.buyer)+"_grid","x":buyer_fit.x,"y":buyer_fit.y,"rotated":buyer_fit.rotated})

func _work_route(location: String,prefs: Dictionary,limit: Vector2i,resale: bool) -> bool:
	var fixture := _evening_fixture(resale)
	if not check(fixture!=null and TitlePreferences.write(Slots.preferences_path(location),prefs),"actual acquired civilian assembly fixture"): return false
	if not ProductRepo.new(Slots.directory(location,0)).save_session(fixture,Slots.KEY).get("ok",false): return false
	if not await boot_title(location) or not await wait_for_shop("menu_continue"): return false
	if not await click_navigation(host,"stockroom") or not await click_navigation(host,"stock_"+Composite.ROOT): return false
	var before: Dictionary = host.session.snapshot()
	var socket := "detach_"+Composite.BAD
	var work_actions := ["detach_F3R01_A",socket,"rotate"]
	if visible_action("repair"): work_actions.append("repair")
	var work_controls := _layout(["inventory_location","inventory_custody","inventory_basis"],work_actions)
	await capture("rx33_work_assembled",limit)
	if not work_controls or not await click_navigation(host,socket) or not await click_navigation(host,"rotate"): return false
	if not check(host.session.snapshot()==before and visible_action("rx33_work_pick"),"picked part and rotation remain local"): return false
	if not await click_navigation(host,"stock_"+Composite.ROOT): return false
	var denied: bool = not host.draft.result.get("ok",false) and not visible_action("confirm_work") and bool(host.draft.payload.get("rotated",false))
	await capture("rx33_work_collision",limit)
	if not check(denied and host.session.snapshot()==before,"cannot drop detached part onto the live receiver"): return false
	if not _work_order_reading(false): return false
	if not await click_navigation(host,"discard_draft") or not await click_navigation(host,socket): return false
	var target := _available_cell(Composite.BAD)
	if not check(not target.is_empty(),"existing stock has a valid component footprint"): return false
	if not await click_navigation(host,target): return false
	var preview := _work_order_reading(true)
	await capture("rx33_work_detach_preview",limit)
	if not check(preview and host.draft.result.get("ok",false) and host.session.snapshot()==before,"preview is separate from installed component"): return false
	if not await click_navigation(host,"discard_draft"): return false
	await capture("rx33_work_cancelled",limit)
	if not check(host.selected==Composite.ROOT and host.session.snapshot()==before,"cancel keeps the root, installed ID, and ledger"): return false
	if not await drag_between(_control(socket),_control(target)) or not await click("confirm_work","EVENING_WORK"): return false
	var detached: Dictionary = host.session.snapshot()
	if not check(detached.items[Composite.BAD].parent_id=="" and detached.items[Composite.BAD].basis==before.items[Composite.BAD].basis
		and detached.items[Composite.BAD].owner_id==before.items[Composite.BAD].owner_id and detached.ledger==before.ledger
		and detached.wallets==before.wallets and detached.items[Composite.BAD].provenance_id==before.items[Composite.BAD].provenance_id,
		"drag and confirm move the same component without settling a trade"): return false
	await capture("rx33_work_detached",limit)
	var socket_target := _control("work_socket_f3_module_b")
	var drag_data := {"item":Composite.BAD,"origin":"player_stock","revision":detached.revision}
	if not check(socket_target!=null and socket_target.call("accepts",drag_data),"RX socket accepts the exact detached part"):
		return false
	drag_data.revision -= 1
	if not check(not socket_target.call("accepts",drag_data) and host.session.snapshot()==detached,
		"RX socket rejects stale component drags without changing the assembly"): return false
	if not await drag_between(_control("stock_"+Composite.BAD),socket_target): return false
	await capture("rx33_work_attach_preview",limit)
	if not check(host.session.snapshot()==detached and host.draft.kind=="spatial_attach"
		and host.draft.payload.child_id==Composite.BAD and not host.draft.result.get("body_after",{}).is_empty(),
		"grid-to-socket drag projects the physical body and exact part without mutation"): return false
	if not _work_order_reading(true): return false
	if not await click("confirm_work","EVENING_WORK"): return false
	var attached: Dictionary = host.session.snapshot()
	if not check(attached.items[Composite.BAD].parent_id==Composite.ROOT and attached.wallets==before.wallets and attached.ledger==before.ledger,"confirmed part returns to its actual root"): return false
	await capture("rx33_work_refitted",limit)
	if not await click_navigation(host,"close_drawer") or not await to_title() or not await wait_for_shop("menu_continue"): return false
	if not check(host.session.snapshot()==attached,"cold resume preserves the exact confirmed assembly"): return false
	if resale: return await _work_resale(limit,attached)
	return true

func _work_order_reading(can_confirm: bool) -> bool:
	var docket := _control("rx36_work_order")
	var footer := _control("inventory_preview_footer")
	var details := _control("inventory_preview_difference") as Label
	if not check(docket!=null and footer!=null and details!=null and not details.text.is_empty()
		and not (details.get_parent() is ScrollContainer) and _control("inventory_preview_scroll")==null,
		"the actual work docket places numbers and the refusal reason outside scroll containers"): return false
	var press_ids := ["confirm_work","discard_draft"] if can_confirm else ["discard_draft"]
	var ids := ["inventory_preview_title","inventory_preview_action","inventory_location","inventory_custody",
		"inventory_basis","inventory_preview_difference"]
	for id: String in ids+press_ids:
		var field := _control(id)
		if not check(field!=null and docket.get_global_rect().encloses(field.get_global_rect()),"docket fully contains "+id): return false
	for id: String in press_ids:
		if not check(footer.is_ancestor_of(_control(id)) and not details.get_global_rect().intersects(_control(id).get_global_rect()),
			"work order footer has a separate target for "+id): return false
	return _layout(ids,press_ids)

func _work_resale(limit: Vector2i,acquired: Dictionary) -> bool:
	if not await actions([["alpha_next_day","NEXT_DAY"],["alpha_prepare_day","DAY_PREP"],["alpha_open","OPEN_IDLE"]]): return false
	if not await serve_until(Composite.SUPPLY) or not await rx_press("rx_use_quote") or not await rx_press("rx_make_offer") or not await rx_press("rx_settle_trade"): return false
	if not await actions([["alpha_ack_exit","OPEN_IDLE"],["alpha_close","CLOSE_SETTLE"],["alpha_settle","EVENING_WORK"]]): return false
	if not await click_navigation(host,"stockroom") or not await click_navigation(host,"stock_"+Composite.ROOT): return false
	if not await click_navigation(host,"detach_"+Composite.BAD): return false
	var cell := _available_cell(Composite.BAD)
	if cell.is_empty() or not await click_navigation(host,cell) or not await click("confirm_work","EVENING_WORK"): return false
	if not await click_navigation(host,"work_socket_f3_module_b") or not await click_navigation(host,"stock_"+Composite.SPARE): return false
	if not await click("confirm_work","EVENING_WORK"): return false
	var before_repair: Dictionary = host.session.snapshot()
	if not await click_navigation(host,"repair"): return false
	if not check(host.draft.result.get("ok",false) and host.session.snapshot()==before_repair,
		"restoration preview quotes work without spending cash"): return false
	if not _work_order_reading(true): return false
	await capture("rx34_work_cost",limit)
	if not await click("confirm_work","EVENING_WORK") or not await click_navigation(host,"close_drawer"): return false
	var restored: Dictionary = host.session.snapshot()
	if not check(restored.items[Composite.SPARE].parent_id==Composite.ROOT and restored.items[Composite.ROOT].restored
		and restored.wallets.player.VKC<before_repair.wallets.player.VKC,"approved work uses the purchased part and records a real cost"): return false
	# Place the repaired root on the shelf in the evening, before the next
	# day's immutable finite customer plan is drawn at opening.
	if not await click_navigation(host,"stockroom") or not await click_navigation(host,"stock_"+Composite.ROOT): return false
	var shelf_fit: Dictionary = host.session.spatial_fit(Composite.ROOT,"storefront_grid")
	if not check(shelf_fit.get("ok",false),"real free shelf footprint before opening"): return false
	if not await click_navigation(host,"tab_storefront_grid"): return false
	if bool(shelf_fit.rotated)!=bool(host.rotated):
		if not await click_navigation(host,"rotate"): return false
	if not await click_navigation(host,"cell_%d_%d"%[int(shelf_fit.x),int(shelf_fit.y)]): return false
	if not check(host.draft.get("kind","")=="alpha_display" and host.draft.result.get("ok",false)
		and host.session.snapshot()==restored,"evening shelf preview is nonmutating"): return false
	if not await click("confirm_work","EVENING_WORK") or not await click_navigation(host,"close_drawer"): return false
	if not check(host.session.snapshot().items[Composite.ROOT].inventory=="storefront_grid","repaired root displayed before opening"): return false
	if not await actions([["alpha_next_day","NEXT_DAY"],["alpha_prepare_day","DAY_PREP"],["alpha_open","OPEN_IDLE"]]): return false
	if not check(Composite.SELL in host.session.snapshot().alpha_shop.random_visits.plan,"actual finite resale visitor is planned after evening display"): return false
	if not await serve_until(Composite.SELL): return false
	var resale_visit: Dictionary = host.session.snapshot()
	if not await rx_press("rx_trade_context"): return false
	if not check(visible_action("rx_context_entry") and host.session.snapshot()==resale_visit,
		"the price notes show known basis, repair expense and published market context without an offer"): return false
	await capture("rx36_trade_notes",limit)
	if not await rx_press("rx_inspect_close"): return false
	await capture("rx34_work_resale_quote",limit)
	if not await rx_press("rx_use_quote") or not await rx_press("rx_make_offer") or not await rx_press("rx_settle_trade"): return false
	var sold: Dictionary = host.session.snapshot()
	if not check(sold.items[Composite.ROOT].provenance_id==acquired.items[Composite.ROOT].provenance_id
		and sold.items[Composite.ROOT].owner_id!="player" and sold.items[Composite.SPARE].owner_id==sold.items[Composite.ROOT].owner_id
		and sold.items[Composite.BAD].owner_id=="player" and sold.ledger.back().root_ids==[Composite.ROOT],
		"the confirmed resale pays for the original body and transferred part, leaving the removed part in stock"): return false
	if not await actions([["alpha_ack_exit","OPEN_IDLE"],["alpha_close","CLOSE_SETTLE"]]): return false
	var closed: Dictionary = host.session.snapshot()
	var amount := _control("rx_day_sold_value") as Label
	var loose_part := "rx_day_loose_"+str(sold.items[Composite.BAD].def_id)
	if not check(amount!=null and amount.text.contains(str(sold.ledger.back().amounts.VKC))
		and visible_action(loose_part) and closed.ledger==sold.ledger and closed.items==sold.items,
		"the closing slip reads the actual sale and the actual retained part without a second movement"): return false
	if not _layout(["rx_day_sold_value","rx_day_sold_basis","rx_day_margin","rx_day_work",loose_part],[]): return false
	await capture("rx35_work_resale_close",limit)
	return true

# Use the same pre-detach occupancy rule for the native and disposable
# authority witness. Do not fill a cell that the original assembly covers:
# reconnecting a same-tag module expands the root back into that footprint.
func _detach_payload(s: RefCounted,part: String,require_visible: bool=false) -> Dictionary:
	var state: Dictionary = s.snapshot()
	var spec: Dictionary = state.inventories.player_stock
	var occupied := {}
	for id: String in state.items:
		var item: Dictionary = state.items[id]
		if item.inventory!="player_stock" or not str(item.parent_id).is_empty(): continue
		var dims: Array = s.spatial_dimensions(id)
		var width := int(dims[1] if item.rotated else dims[0])
		var height := int(dims[0] if item.rotated else dims[1])
		for y: int in range(int(item.y),int(item.y)+height):
			for x: int in range(int(item.x),int(item.x)+width):
				occupied[Vector2i(x,y)] = true
	for y: int in range(spec.height):
		for x: int in range(spec.width):
			if occupied.has(Vector2i(x,y)): continue
			if require_visible and not visible_action("cell_%d_%d"%[x,y]): continue
			var payload := {"actor":"player","root_id":Composite.ROOT,"child_id":part,"inventory":"player_stock","x":x,"y":y,"rotated":false}
			if s.spatial_action_preview("spatial_detach",payload).get("ok",false): return payload
	return {}

func _available_cell(part: String) -> String:
	var payload := _detach_payload(host.session,part,true)
	return "" if payload.is_empty() else "cell_%d_%d"%[int(payload.x),int(payload.y)]

func _closing_pledge(location: String,prefs: Dictionary,limit: Vector2i) -> bool:
	var fixture: RefCounted
	for seed_value: int in range(101,125):
		var candidate := Play.fresh(MainSource.content(seed_value))
		if candidate==null or not Play.go(candidate,"alpha_open") or not Play.advance(candidate): return false
		if "watch_a" not in candidate.snapshot().alpha_shop.random_visits.plan or not Play.reach(candidate,"watch_a"): continue
		fixture = candidate
		break
	if not check(fixture!=null and Play.go(fixture,"week_pledge") and Play.go(fixture,"alpha_ack_exit"),"real accepted watch pledge"): return false
	var due: int = int(fixture.snapshot().alpha_shop.week_pawn.due)
	for day: int in range(2,due):
		if not Play.advance(fixture): return false
	if not Play.go(fixture,"alpha_close"): return false
	if not TitlePreferences.write(Slots.preferences_path(location),prefs) or not ProductRepo.new(Slots.directory(location,0)).save_session(fixture,Slots.KEY).get("ok",false): return false
	if not await boot_title(location) or not await wait_for_shop("menu_continue"): return false
	var before: Dictionary = host.session.snapshot()
	var readability := _layout(["rx_day_due_heading","rx_day_due_0"],["rx33_redeem_due","rx33_extend_due"])
	await capture("rx33_pledge_due",limit)
	if not readability or not await click("rx33_redeem_due","CLOSE_SETTLE"): return false
	var after: Dictionary = host.session.snapshot()
	var returned: bool = after.alpha_shop.week_pawn.status=="redeemed" and after.revision==before.revision+1 \
		and after.wallets.player.VKC==before.wallets.player.VKC+45 and after.ledger==before.ledger \
		and after.items.WAT02.owner_id==before.items.WAT02.owner_id and after.items.WAT02.custodian_id=="G04" \
		and after.items.WAT02.provenance_id==before.items.WAT02.provenance_id and not visible_action("rx33_redeem_due")
	await capture("rx33_pledge_returned",limit)
	if not check(returned,"direct closing action settles once and returns the same watch"): return false
	return await rx_contract_extension(location+"_supply",prefs)

func _sample_route(location: String,prefs: Dictionary,limit: Vector2i,args: PackedStringArray) -> bool:
	var lab := args[4]=="sample-lab"
	var document: Variant = JSON.parse_string(FileAccess.get_file_as_string(args[5]))
	if not check(document is Dictionary and args[6] in Plates.MATERIALS and args[7] in ["0","1","2"],"valid actual surface coverage and family"): return false
	var rows: Dictionary = document.get("lab" if lab else "main",{}).get("actual_observed",{})
	var specimen: Dictionary = rows.get(args[6]+"/"+args[7],{})
	if not check(not specimen.is_empty(),"case was witnessed in the actual campaign"): return false
	var source := Lab.content(int(specimen.seed)) if lab else MainSource.content(int(specimen.seed))
	var fixture := Play.fresh(source)
	if fixture==null or not Play.go(fixture,"alpha_open"): return false
	for day: int in range(1,int(specimen.day)):
		if not Play.advance(fixture): return false
	if not Play.reach(fixture,str(specimen.visit)) or not TitlePreferences.write(Slots.preferences_path(location),prefs): return false
	var slot := Lab.SLOT if lab else Slots.KEY
	if not ProductRepo.new(Slots.directory(location,0)).save_session(fixture,slot).get("ok",false): return false
	if lab:
		title = LabTitle.instantiate()
		title.set("save_directory_override",location)
		root.add_child(title)
		current_scene = title
		await frames()
		if not await _open_lab("menu_continue"): return false
	elif not await boot_title(location) or not await wait_for_shop("menu_continue"):
		return false
	if not check(host.session.alpha_view().appraisal.item_id==specimen.item,"expected item in the real resumed visit"): return false
	if not await rx_press("rx_specimen") or not await rx_apply_tool("wear_detail") or not await rx_press("rx_compare"): return false
	var state: Dictionary = host.session.snapshot()
	var family := Plates.MATERIALS.find(args[6])
	if not await _select_sample_option("rx_reference_family",family) or not await _select_sample_option("rx_grade_picker",args[7].to_int()): return false
	var stem := "rx33_"+args[4]+"_"+args[6]+"_g"+args[7]
	var plate := _control("rx_observed_sample") as TextureRect
	if not check(plate!=null and plate.texture!=null,"the actual observed crop is present"): return false
	var appraisal: Dictionary = host.session.alpha_view().appraisal
	var target := str(appraisal.surface_profiles.get("wear_detail",{}).get("target",""))
	var uses_frame: bool = SurfaceFraming.VIEWS.get(appraisal.def_id,{}).has("front/"+target)
	var edge := plate.get_node_or_null("rx_observed_context") as TextureRect
	var guide := _control("rx_reference_sample") as TextureRect
	if not check(guide!=null and not guide.has_node("rx_observed_context")
		and (not uses_frame or (edge!=null and edge.texture is AtlasTexture
			and plate.get_global_rect().encloses(edge.get_global_rect()))),
		"only the actual subject may display its source-sprite framing; the guide remains independent"): return false
	var pixels := plate.texture.get_image()
	if pixels.is_compressed() and pixels.decompress()!=OK: return false
	pixels.convert(Image.FORMAT_RGBA8)
	var hasher := HashingContext.new()
	hasher.start(HashingContext.HASH_SHA256)
	hasher.update(pixels.get_data())
	if not check(hasher.finish().hex_encode()==specimen.digest,"actual cold-loaded observation matches coverage digest"): return false
	var blind_name := "rx33_blind_"+str(specimen.digest).left(16)+".png"
	var file := FileAccess.open(out.path_join(stem+".json"),FileAccess.WRITE)
	if not check(file!=null,"write actual specimen capture metadata"): return false
	file.store_string(JSON.stringify({"sha":args[8],"host":args[4],"language":args[2],"reading":args[3],
		"resolution":[limit.x,limit.y],"actual":specimen,"guide_variants":[0,1,2,3],"blind_crop":blind_name},"\t",true)+"\n")
	file.close()
	for index: int in range(4):
		await capture(stem+"_v%d"%index,limit)
		if index==0 and not _save_blind_crop(out.path_join(stem+"_v0.png"),out.path_join(blind_name)): return false
		if index<3 and not await rx_press("rx_reference_next"): return false
	return check(host.session.snapshot()==state,"all guide plates leave the actual observation and session unchanged")

func _save_blind_crop(from: String,to: String) -> bool:
	var plate := _control("rx_observed_sample") as TextureRect
	var output := Image.load_from_file(from)
	if not check(plate!=null and output!=null and not output.is_empty(),"rendered viewport exists for the blind crop"): return false
	var rect := plate.get_global_rect()
	# The saved viewport has native pixels; the control rect is logical.
	var visible := root.get_visible_rect()
	var native_scale := Vector2(output.get_size())/visible.size
	var native_size := rect.size*native_scale
	var native_center := (rect.get_center()-visible.position)*native_scale
	var edge := floori(minf(native_size.x,native_size.y))
	var start := Vector2i((native_center-Vector2.ONE*float(edge)*0.5).round())
	var region := Rect2i(start,Vector2i(edge,edge))
	if not check(Rect2i(Vector2i.ZERO,output.get_size()).encloses(region),"crop comes entirely from the rendered specimen"): return false
	return check(output.get_region(region).save_png(to)==OK,"unlabelled crop of actual viewport saved")

func _select_sample_option(id: String, index: int) -> bool:
	var picker := _control(id) as OptionButton
	if not check(picker!=null and index>=0 and index<picker.item_count,"actual option exists: "+id): return false
	if picker.selected==index: return true
	if not await rx_press(id): return false
	var popup := picker.get_popup()
	if not check(popup.visible,"native option menu opened: "+id): return false
	# PopupMenu consumes window input, not a generic Viewport.push_input.
	# Drive the real keyboard focus through the input dispatcher, never select()
	# or emit the selection signal. X11 native input is a diagnostic fallback.
	popup.grab_focus()
	await frames()
	for attempt: int in range(picker.item_count+1):
		if not is_instance_valid(popup) or not popup.visible:
			return check(false,"option menu stayed open while navigating: "+id)
		var focused := popup.get_focused_item()
		if focused==index: break
		await _sample_key(KEY_DOWN)
		if is_instance_valid(popup) and popup.visible and popup.get_focused_item()==focused:
			if not await _sample_x11_key("Down"): return false
		if not check(is_instance_valid(popup) and popup.visible and popup.get_focused_item()!=focused,
			"actual keyboard focus moved: "+id): return false
	if not check(is_instance_valid(popup) and popup.get_focused_item()==index,
		"requested option has keyboard focus: "+id): return false
	await _sample_key(KEY_ENTER)
	if is_instance_valid(popup) and popup.visible:
		if not await _sample_x11_key("Return"): return false
	var after := _control(id) as OptionButton
	return check(after!=null and after.selected==index,"keyboard accepts actual option: "+id)

func _sample_key(code: Key) -> void:
	for down: bool in [true,false]:
		var key := InputEventKey.new()
		key.keycode = code
		key.physical_keycode = code
		key.pressed = down
		Input.parse_input_event(key)
		Input.flush_buffered_events()
		await frames()

func _sample_x11_key(key: String) -> bool:
	var output: Array = []
	var result := OS.execute("xdotool",PackedStringArray(["key","--clearmodifiers",key]),output,true)
	print("RX33_POPUP_NATIVE_INPUT ",key," exit=",result," ",output)
	await frames()
	return check(result==0,"native X11 keyboard event dispatched: "+key)

## Shared fixed-reading witness setup. Each route owns its fixture and evidence.
func _fixed_window_args(args: PackedStringArray, count: int, modes: Array = []) -> bool:
	if args.size()!=count or not TEST_SIZES.has(args[1]) or args[2] not in ["ko","en"] or args[3] not in ["100"] or args[4].length()!=40:
		quit(2)
		return false
	if (count>=6 and args[5].length()!=40) or (count==7 and args[6] not in modes):
		quit(2)
		return false
	return true

func _fixed_window_output(directory: String) -> bool:
	out = directory
	if DirAccess.make_dir_recursive_absolute(out)!=OK:
		quit(2)
		return false
	return true

func _fixed_window_preferences(locale: String, motion_enabled: bool) -> Dictionary:
	var preferences := TitlePreferences.defaults()
	preferences.language = locale
	preferences.motion = motion_enabled
	preferences.sound = false
	return preferences

func _fixed_window_release(wait_for_audio: bool = true) -> void:
	if is_instance_valid(title) and title==current_scene:
		title.get("_sound").shutdown_audio()
		if wait_for_audio:
			await create_timer(0.25).timeout
		title.queue_free()
		await frames()
	await release_host()
