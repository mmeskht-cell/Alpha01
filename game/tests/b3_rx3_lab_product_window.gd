extends "res://tests/b3_campaign_product_window.gd"
## Native visual and authority witness for the isolated RX2 source using RX3.
## Follow-up arguments: output directory, 720|1080, ko|en, 100|125|150.
const Lab = preload("res://src/content/b3_rx2_campaign_seed.gd")
const LabTitle = preload("res://scenes/app/b3_rx2_title.tscn")
const LabShop = preload("res://src/presentation/b3_rx2_shop.gd")
const LabShopScene = preload("res://scenes/app/b3_rx2_shop.tscn")
const TRADE_ITEM := "CS01"
const SERVICE_ITEM := "W002S"

func run() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size()!=4 or not TEST_SIZES.has(args[1]) or args[2] not in ["ko","en"] or args[3] not in ["100","125","150"]:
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
	preferences.font_size = roundi(float(args[3])*0.16)
	preferences.motion = false
	preferences.sound = false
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
	var beats := [4,4,4,4,1]
	for beat: int in range(beats.size()):
		for step: int in range(beats[beat]):
			if not check(host._intro and host._intro_page==beat and host.intro_step_index==step
				and host.session.snapshot()==opening and visible_action("intro_body"),"approved intro beat %d/%d"%[beat,step]): return false
			if step==0:
				var asset := "rx3_intro_plate" if beat<3 else "rx3_shop_rear"
				if not check(visible_action(asset),"authored art installed on intro beat %d"%beat): return false
				await capture("rx3_lab_intro_%d"%beat,resolution)
			if not await click_navigation(host,"intro_next"): return false
	return check(not host._intro and host.session.snapshot()==opening and host.reading_scale==int(prefs.font_size)*100/16
		and host.counter_language==prefs.language and host.reduce_motion,"same opening state, language, reading size and motion")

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
	await capture("rx3_lab_counter",resolution)
	if not await rx_press("rx_specimen") or not await rx_choose_tool("wear_detail"): return false
	if not await drag_between(host.find_child("rx_tool_wear_detail",true,false),host.find_child("rx_specimen",true,false)): return false
	var observed: Dictionary = host.session.snapshot()
	if not check(observed.revision==before.revision+1 and observed.items==before.items
		and observed.ledger==before.ledger and observed.wallets==before.wallets,"physical tool applies one observable fact"): return false
	if not await rx_press("rx_compare"): return false
	var sample := host.find_child("rx_observed_sample",true,false) as TextureRect
	var guide := host.find_child("rx_reference_sample",true,false) as TextureRect
	if not check(sample!=null and sample.texture!=null and guide!=null and guide.texture!=null
		and sample.size.y>=190 and not sample.get_global_rect().intersects(guide.get_global_rect())
		and not host.standing_actor.get_global_rect().intersects(guide.get_global_rect()),"labeled sample and comparison leave the face clear"): return false
	var sample_id := sample.texture.get_instance_id()
	if not await rx_press("rx_tool_wear_detail"): return false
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
	if not await rx_press("rx_settle_trade") or not await click("alpha_ack_exit","OPEN_IDLE"): return false
	var bought: Dictionary = host.session.snapshot()
	if not check(bought.ledger.size()==before.ledger.size()+1 and bought.items[TRADE_ITEM].owner_id=="player"
		and bought.items[TRADE_ITEM].provenance_id==before.items[TRADE_ITEM].provenance_id,
		"settlement transfers the same actual article once"): return false
	if not await click_navigation(host,"stockroom") or not await click_navigation(host,"stock_"+TRADE_ITEM): return false
	if not await click_navigation(host,"tab_storefront_grid") or not await click_navigation(host,"rx3_place_on_grid"): return false
	if not await click_navigation(host,"cell_0_0"): return false
	if not check(host.draft.result.ok and host.session.snapshot()==bought,"tap placement is a read-only preview"): return false
	await capture("rx3_lab_stock_preview",resolution)
	if not await click_navigation(host,"discard_draft"): return false
	if not check(host.session.snapshot()==bought,"discarding placement preserves the same state"): return false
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
	await capture("rx3_lab_service_preview",resolution)
	if not await click("confirm_work","EVENING_WORK"): return false
	var repaired: Dictionary = host.session.snapshot()
	if not check(repaired.items[SERVICE_ITEM].functional and repaired.items[SERVICE_ITEM].owner_id=="G04"
		and repaired.items[SERVICE_ITEM].provenance_id==custody.items[SERVICE_ITEM].provenance_id,
		"confirmed repair affects the exact customer article"): return false
	await capture("rx3_lab_service_completed",resolution)
	if not await click_navigation(host,"close_drawer") or not await to_title() or not await _open_lab("menu_continue"): return false
	return check(host.session.snapshot()==repaired,"lab title cold-load retains the actual repair")
