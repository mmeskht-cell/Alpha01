extends "res://tests/b3_campaign_product_window.gd"
## Native visual and authority witness for the isolated RX2 source using RX3.
## Follow-up arguments: output directory, 720|1080, ko|en, 100 (fixed), [active-av].
const Lab = preload("res://src/content/b3_rx2_campaign_seed.gd")
const LabTitle = preload("res://scenes/app/b3_rx2_title.tscn")
const LabShop = preload("res://src/presentation/b3_rx2_shop.gd")
const LabShopScene = preload("res://scenes/app/b3_rx2_shop.tscn")
const LabRatio = preload("res://src/presentation/b3_ratio_offer.gd")
const TRADE_ITEM := "CS01"
const SERVICE_ITEM := "W002S"
var active_av := false

func run() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() not in [4,5] or not TEST_SIZES.has(args[1]) or args[2] not in ["ko","en"] or args[3] not in ["100"] or (args.size()==5 and args[4]!="active-av"):
		quit(2)
		return
	if DirAccess.make_dir_recursive_absolute(args[0])!=OK:
		quit(2)
		return
	out = args[0]
	var resolution: Vector2i = TEST_SIZES[args[1]]
	var location := "user://zt_rebuild/rx3_lab_native_%d"%Time.get_ticks_usec()
	var preferences := TitlePreferences.defaults()
	preferences.language = args[2]
	active_av = args.size()==5
	preferences.motion = active_av
	preferences.sound = active_av
	var unopened := LabShopScene.instantiate() as LabShop
	check(unopened.sound==null,"inherited scene does not allocate unattached feedback before ready")
	unopened.free()
	if await configure_native_window(resolution):
		var passed := await _lab_intro(resolution,location+"_intro",preferences)
		if passed: passed = await _lab_trade(resolution,location+"_trade",preferences)
		if passed: passed = await _lab_service(resolution,location+"_service",preferences)
		check(passed,"full RX3 laboratory native path")
	if is_instance_valid(title) and title==current_scene:
		title.get("_sound").shutdown_audio()
		await create_timer(0.25).timeout
		title.queue_free()
		await frames()
	await release_host()
	print("B3_RX3_LAB_PRODUCT_WINDOW: ",checks," checks, ",failures," failures")
	# Unwind awaited continuations before SceneTree teardown, as in the standard witness.
	Node.print_orphan_nodes()
	call_deferred("quit",0 if checks>0 and failures==0 else 1)

func _lab_intro(resolution: Vector2i, location: String, prefs: Dictionary) -> bool:
	if not check(TitlePreferences.write(Slots.preferences_path(location),prefs),"isolated lab title preferences"): return false
	title = LabTitle.instantiate()
	title.set("save_directory_override",location)
	root.add_child(title)
	current_scene = title
	await frames()
	if not check(title.find_child("rx3_title_shop",true,false)!=null,"lab title uses the shared authored pixel facade"): return false
	await capture("rx3_lab_title",resolution)
	if not await _open_lab("menu_new"): return false
	var opening: Dictionary = host.session.snapshot()
	var beats := ["port","ledger","clinic","shutter","counter"]
	var counts := [4,4,4,4,1]
	var authored: Dictionary = host.captions
	var headings: Array = []
	for beat: String in beats:
		headings.append(authored[beat][0])
	for beat: int in range(beats.size()):
		var utterances: Array = authored.stages[beats[beat]]
		if not check(utterances.size()==counts[beat],"approved utterance count for scene %d"%beat): return false
		for step: int in range(counts[beat]):
			if not await intro_reading_witness(resolution,beat,step,opening,headings,utterances[step]): return false
			if step==0:
				var asset := "rx3_intro_plate" if beat<3 else "rx3_shop_rear"
				if not check(visible_action(asset),"authored art installed on intro beat %d"%beat): return false
				await capture("rx3_lab_intro_%d"%beat,resolution)
			if not await click_navigation(host,"intro_next"): return false
	if not check(not host._intro and host.session.snapshot()==opening and host.reading_scale==100
		and host.counter_language==prefs.language and host.reduce_motion==(not active_av)
		and host.sound.diagnostic_view().sound==active_av,"same opening state, language, reading size and AV preferences"): return false
	if active_av: return await _lab_save_retry()
	return true

func _lab_save_retry() -> bool:
	var before: Dictionary = host.sound.diagnostic_view()
	var repo: RefCounted = host._repo
	host._repo = RefusedSave.new()
	if not await click("alpha_open","OPEN_IDLE"): return false
	var applied: Dictionary = host.session.snapshot()
	if not check(host._blocked and host.pending_save and _av_counters_match(before)
		and not visible_action("committed_feedback"),"active AV stays quiet when a successful command cannot save"): return false
	host._repo = repo
	if not await click_navigation(host,"retry_save"): return false
	if not check(not host._blocked and host.session.snapshot()==applied and _av_counters_match(before),
		"retry writes the same state without applying or presenting the command again"): return false
	host._submit("alpha_open")
	if not check(host.session.snapshot()==applied and _av_counters_match(before),"a rejected duplicate remains quiet"): return false
	if not await click("alpha_next_customer","CUSTOMER_ENTER"): return false
	return _committed_av(before,"door")

func _av_counters_match(before: Dictionary) -> bool:
	var after: Dictionary = host.sound.diagnostic_view()
	return after.presented==before.presented and after.played==before.played and after.motions==before.motions

func _open_lab(button: String) -> bool:
	if not await click_navigation(title,button): return false
	await create_timer(0.32).timeout
	await frames()
	host = current_scene as Control
	return check(host is LabShop and host.session!=null and not host._blocked and host._slot()==Lab.SLOT
		and host.session.snapshot().alpha_shop.profile.has("rx_policy"),"actual lab title mounts its separate bound campaign") \
		and check(is_instance_valid(host.sound) and host.sound.get_parent()==host and host.sound.is_inside_tree(),"ready lab owns its feedback node")

func _lab_checkout(fixture: RefCounted, location: String, prefs: Dictionary) -> bool:
	if not check(fixture!=null,"eligible bound lab fixture"): return false
	if not check(TitlePreferences.write(Slots.preferences_path(location),prefs)
		and ProductRepo.new(Slots.directory(location,0)).save_session(fixture,Lab.SLOT).get("ok",false)
		and Slots.inspect(location,0).status=="empty","lab fixture does not appear in the standard slot"): return false
	if not await to_title(): return false
	title.set("save_directory_override",location)
	if not await click_navigation(title,"menu_load") or not await _open_lab("menu_slot_1"): return false
	return check(host.session.snapshot()==fixture.snapshot(),"real title cold-load reproduces the exact lab fixture")

func _lab_trade_fixture() -> RefCounted:
	var visit := Catalog.visit_id(TRADE_ITEM,true)
	for number: int in range(101,181):
		var source := Lab.content(number)
		if source.is_empty() or not source.state.items.has(TRADE_ITEM): continue
		var fixture := Play.fresh(source)
		if fixture==null or not Play.go(fixture,"alpha_open"): return null
		var day := int(float(source.state.visits[visit].opens)/1440.0)+1
		for previous: int in range(1,day):
			if not Play.advance(fixture): return null
		if visit in fixture.snapshot().alpha_shop.random_visits.plan and Play.reach(fixture,visit):
			return fixture
	return null

func _lab_trade(resolution: Vector2i, location: String, prefs: Dictionary) -> bool:
	if not await _lab_checkout(_lab_trade_fixture(),location,prefs): return false
	var before: Dictionary = host.session.snapshot()
	if not check(visible_action("rx3_shop_rear") and visible_action("rx3_shop_counter")
		and host.standing_actor.is_visible_in_tree() and visible_action("rx_specimen")
		and visible_action("rx3_live_receipt"),"physical lab counter with the actual visitor and sample"): return false
	if not await rx_press("rx_edit_price") or not _readable_desk(): return false
	var rear := host.find_child("rx3_shop_rear",true,false) as TextureRect
	if not check(rear!=null and rear.material is ShaderMaterial and host.standing_actor.material==null,
		"ambient material stays on rear plate, not the customer"): return false
	await capture("rx3_lab_counter",resolution)
	var public_quote: Dictionary = host.rx_counter._view.quote
	for ratio: int in [950,1050]:
		var shortcut_id := "rx_price_95" if ratio==950 else "rx_price_105"
		var expected := LabRatio.amount(public_quote,ratio)
		var shortcut := host.find_child(shortcut_id,true,false) as Button
		var unavailable := expected<=0 or expected==int(public_quote.amount) or str(expected).length()>8
		if not check(shortcut!=null and shortcut.disabled==unavailable,"rounded price shortcut availability"): return false
		if not unavailable:
			if not await rx_press(shortcut_id): return false
			var price := host.find_child("rx_price_input",true,false) as LineEdit
			if not check(price!=null and price.text.to_int()==expected and host.session.snapshot()==before,"price shortcuts edit only the current public-quote draft"): return false
	if not await rx_press("rx_specimen") or not await rx_choose_tool("wear_detail"): return false
	# Target coordinates move for 0.23s during the approved gaze transition.
	# Wait for actual settled geometry before the native drag; do not replace the drag with a click.
	if active_av: await create_timer(0.27).timeout
	if not await drag_between(host.find_child("rx_tool_wear_detail",true,false),host.find_child("rx_specimen",true,false)): return false
	var observed: Dictionary = host.session.snapshot()
	if not check(observed.revision==before.revision+1 and observed.items==before.items
		and observed.ledger==before.ledger and observed.wallets==before.wallets,"physical tool applies one observable fact"): return false
	if not await rx_press("rx_compare"): return false
	if active_av: await create_timer(0.25).timeout
	var sample := host.find_child("rx_observed_sample",true,false) as TextureRect
	var guide := host.find_child("rx_reference_sample",true,false) as TextureRect
	if not check(sample!=null and sample.texture!=null and guide!=null and guide.texture!=null
		and sample.size.y>=190 and not sample.get_global_rect().intersects(guide.get_global_rect())
		and host.standing_actor.get_global_rect().end.y < guide.get_global_rect().position.y,"lowered gaze takes the visitor above the two comparison plates"): return false
	var selectors: Control = host.rx_counter._variants
	var evidence: Control = host.rx_counter._evidence
	var plates: Control = host.rx_counter._plates
	if not check(not plates.get_global_rect().intersects(selectors.get_global_rect())
		and not selectors.get_global_rect().intersects(evidence.get_global_rect())
		and not sample.get_global_rect().intersects(selectors.get_global_rect())
		and not guide.get_global_rect().intersects(selectors.get_global_rect()),"comparison, selectors and evidence have separate bounds"):
		print("RX31_COMPARE_GEOMETRY plates=",plates.get_global_rect()," selectors=",selectors.get_global_rect()," evidence=",evidence.get_global_rect()," observed=",sample.get_global_rect()," reference=",guide.get_global_rect())
		return false
	var reading := host.find_child("rx_observation_reading",true,false) as ScrollContainer
	var caption := host.find_child("rx_observation",true,false) as Label
	if not check(reading!=null and caption!=null and reading.is_ancestor_of(caption) and reading.is_visible_in_tree() and not caption.text.is_empty() and reading.size.y>=48 and plates.get_global_rect().encloses(reading.get_global_rect()) and not reading.get_global_rect().intersects(selectors.get_global_rect()),"complete observed caption has an independent bounded reading area"): return false
	var sample_id := sample.texture.get_instance_id()
	if not await rx_apply_tool("wear_detail"): return false
	sample = host.find_child("rx_observed_sample",true,false) as TextureRect
	if not check(sample.texture.get_instance_id()==sample_id and host.session.snapshot()==observed,
		"re-observation reuses the same public sample without a new revision"): return false
	await capture("rx3_lab_surface_pair",resolution)
	if not await rx_press("rx_models_tab"): return false
	var models := host.find_child("rx_model_index",true,false) as OptionButton
	if not check(models!=null,"lab public model guide is available"): return false
	var public_model_ids: Array = models.get_meta("model_ids")
	var position := public_model_ids.find(str(before.items[TRADE_ITEM].def_id))
	if not check(position>0 and position<models.item_count,"lab public model guide opens independent of observations"): return false
	models.select(position)
	models.item_selected.emit(position)
	await frames()
	if not check(visible_action("rx_estimate_input") and visible_action("rx_actual_samples")
		and host.session.snapshot()==observed,"the public comparison and private estimate remain lab-only and read-only"): return false
	await reveal_action("rx_estimate_input")
	await capture("rx3_lab_guide_estimate",resolution)

	if not await rx_press("rx_use_quote") or not await rx_press("rx_price_up") or not await rx_press("rx_make_offer"): return false
	var last: Dictionary = host.session.alpha_view().appraisal.offers.back()
	if not check(last.response=="countered" and visible_action("rx_accept_counter") and host.session.snapshot().ledger==before.ledger,
		"the actual lab reply supplies a counteroffer without transfer"): return false
	await capture("rx3_lab_counteroffer",resolution)
	if not await rx_press("rx_accept_counter"): return false
	var agreed: Dictionary = host.session.snapshot()
	if not check(visible_action("rx_agreed_price") and agreed.wallets==before.wallets and agreed.items==before.items,
		"acceptance requires its separate explicit settlement"): return false
	await capture("rx3_lab_agreement",resolution)
	var av_before: Dictionary = host.sound.diagnostic_view()
	if not await rx_press("rx_settle_trade"): return false
	if active_av and not _committed_av(av_before,"settlement"): return false
	if not await click("alpha_ack_exit","OPEN_IDLE"): return false
	var bought: Dictionary = host.session.snapshot()
	if not check(bought.ledger.size()==before.ledger.size()+1 and bought.items[TRADE_ITEM].owner_id=="player"
		and bought.items[TRADE_ITEM].provenance_id==before.items[TRADE_ITEM].provenance_id,
		"settlement transfers the same actual article once"): return false
	if not await click_navigation(host,"stockroom") or not await click_navigation(host,"stock_"+TRADE_ITEM): return false
	if not await click_navigation(host,"tab_storefront_grid") or not await click_navigation(host,"rx3_place_on_grid"): return false
	if not await click_navigation(host,"cell_0_0"): return false
	if not check(host.draft.result.ok and host.session.snapshot()==bought,"tap placement is a read-only preview"): return false
	await capture("rx3_lab_stock_preview",resolution)
	var preview_av: Dictionary = host.sound.diagnostic_view()
	if not await click_navigation(host,"discard_draft"): return false
	if not check(host.session.snapshot()==bought,"discarding placement preserves the same state"): return false
	if active_av and not check(host.sound.diagnostic_view().played==preview_av.played
		and host.sound.diagnostic_view().motions==preview_av.motions,"cancelling placement does not present a commit"): return false
	if not await click_navigation(host,"tab_storefront_grid") or not await click_navigation(host,"cell_0_0"): return false
	if not await click("confirm_work","OPEN_IDLE"): return false
	if not check(host.session.snapshot().items[TRADE_ITEM].inventory=="storefront_grid","confirm moves the article to the display"): return false
	if not await click_navigation(host,"close_drawer") or not await click("alpha_close","CLOSE_SETTLE"): return false
	await capture("rx3_lab_day_receipt",resolution)
	return check(visible_action("rx_day_receipt"),"lab close uses the shared projected day receipt")

func _lab_service_fixture() -> RefCounted:
	for number: int in range(101,125):
		var fixture := Play.fresh(Lab.content(number))
		if fixture==null or not Play.go(fixture,"alpha_open") or not Play.advance(fixture): return null
		if "watch_a" not in fixture.snapshot().alpha_shop.random_visits.plan or not Play.reach(fixture,"watch_a"): continue
		for job: Dictionary in fixture.alpha_view().services.entries:
			if job.item_id==SERVICE_ITEM and job.can_accept: return fixture
	return null

func _lab_service(resolution: Vector2i, location: String, prefs: Dictionary) -> bool:
	if not await _lab_checkout(_lab_service_fixture(),location,prefs): return false
	if not await rx_reveal_terms("reply_service_accept"): return false
	var terms := host.find_child("rx_service_terms",true,false) as Label
	var confirm := host.find_child("reply_service_accept",true,false) as Button
	if not check(terms!=null and confirm!=null,"service terms and response are present"): return false
	var terms_scroll := terms.get_parent().get_parent() as ScrollContainer
	if not check(terms_scroll!=null and terms_scroll.get_global_rect().encloses(terms.get_global_rect())
		and not terms.get_global_rect().intersects(confirm.get_global_rect())
		and root.get_visible_rect().encloses(confirm.get_global_rect()),
		"service due date, fee and decision are legible without scrolling"): return false
	await capture("rx3_lab_service_terms",resolution)
	if not await click("reply_service_accept","CUSTOMER_ACTIVE"): return false
	if not await actions([["alpha_finish_customer","CUSTOMER_EXIT"],["alpha_ack_exit","OPEN_IDLE"],
		["alpha_close","CLOSE_SETTLE"],["alpha_settle","EVENING_WORK"]]): return false
	if not await click_navigation(host,"stockroom") or not await click_navigation(host,"tab_service_grid"): return false
	if not await click_navigation(host,"stock_"+SERVICE_ITEM): return false
	var custody: Dictionary = host.session.snapshot()
	if not check(custody.items[SERVICE_ITEM].owner_id=="G04" and custody.items[SERVICE_ITEM].custodian_id=="player"
		and visible_action("rx3_custody_status"),"actual lab service custody remains customer-owned"): return false
	if not await click_navigation(host,"b2_service_repair"): return false
	if not check(host.draft.result.ok and host.session.snapshot()==custody,"service preview does not modify the property"): return false
	var docket := host.find_child("rx36_work_order",true,false) as Control
	var details := host.find_child("inventory_preview_difference",true,false) as Label
	var approve := host.find_child("confirm_work",true,false) as Button
	var ownership := host.find_child("inventory_custody",true,false) as Label
	if not check(docket!=null and details!=null and approve!=null and ownership!=null
		and docket.get_global_rect().encloses(details.get_global_rect())
		and docket.get_global_rect().encloses(ownership.get_global_rect())
		and details.get_visible_line_count()==details.get_line_count()
		and not details.get_global_rect().intersects(approve.get_global_rect()),
		"lab custody, actual repair quote and confirmation stay readable on the same docket"): return false
	await capture("rx3_lab_service_preview",resolution)
	var av_before: Dictionary = host.sound.diagnostic_view()
	if not await click("confirm_work","EVENING_WORK"): return false
	if active_av and not _committed_av(av_before,"service"): return false
	var repaired: Dictionary = host.session.snapshot()
	if not check(repaired.items[SERVICE_ITEM].functional and repaired.items[SERVICE_ITEM].owner_id=="G04"
		and repaired.items[SERVICE_ITEM].provenance_id==custody.items[SERVICE_ITEM].provenance_id,
		"confirmed repair affects the exact customer article"): return false
	await capture("rx3_lab_service_completed",resolution)
	if not await click_navigation(host,"close_drawer") or not await to_title() or not await _open_lab("menu_continue"): return false
	return check(host.session.snapshot()==repaired,"lab title cold-load retains the actual repair")

func _committed_av(before: Dictionary,cue: String) -> bool:
	var after: Dictionary = host.sound.diagnostic_view()
	return check(after.sound and after.motion and after.last_cue==cue
		and after.played==before.played+1 and after.motions==before.motions+1
		and after.music_tracks==1 and after.music_starts==before.music_starts,
		"committed %s presents one sound and motion without restarting the score"%cue)

func _readable_desk() -> bool:
	var article := host.find_child("rx_specimen",true,false) as Button
	var input := host.find_child("rx_price_input",true,false) as LineEdit
	var submit := host.find_child("rx_make_offer",true,false) as Button
	var dialogue := host.find_child("rx_dialogue",true,false) as Label
	var portrait: Control = host.standing_actor
	if not check(article!=null and input!=null and submit!=null and dialogue!=null and portrait!=null,
		"live article, visitor, legible text and price input are present"): return false
	for control: Control in [article,input,submit,dialogue,portrait]:
		if not check(root.get_visible_rect().encloses(control.get_global_rect()),"visible safe-edge target "+str(control.name)): return false
	return check(article.size.y>=168 and submit.size.y>=44
		and not article.get_global_rect().intersects(input.get_global_rect())
		and not portrait.get_global_rect().intersects(dialogue.get_global_rect())
		and not input.get_global_rect().intersects(submit.get_global_rect()),
		"visitor, object and critical price controls have independent visible bounds")
