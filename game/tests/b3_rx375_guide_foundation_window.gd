extends "res://tests/b3_rx374_document_gaze_window.gd"
## Args: out, 720|1080, ko|en, 100 (fixed), checkout SHA, game tree, capture|verify.
## The inherited capture-only route retains the RX374 paper/viewport checks.
## Verify is scheduled separately for all 12 window, language and reading combinations.
const GUIDE_MARKS = preload("res://src/presentation/b3_marking_reference.gd")
const GUIDE_SURFACE = preload("res://src/presentation/surface_visuals.gd")
const FUNCTION := "function_detail"
const FUNCTION_HYPOTHESIS := "rx371_deck_hypothesis_function_detail"
const FUNCTION_FACT := "rx371_deck_fact_function_detail"
const GRADES := ["minimal","moderate","severe"]

func run() -> void:
	var args := OS.get_cmdline_user_args()
	if not _fixed_window_args(args, 7, ["capture","verify"]):
		return
	if args[6]=="capture":
		await super.run()
		return
	if not _fixed_window_output(args[0]):
		return
	var size: Vector2i = TEST_SIZES[args[1]]
	var preferences := _fixed_window_preferences(args[2], false)
	var location := "user://zt_rebuild/rx375_%d"%Time.get_ticks_usec()
	var ready := await configure_native_window(size)
	if ready: ready = await _open_deck_counter(location,preferences)
	if ready: ready = await rx_press("rx_inspect")
	if ready: ready = await _all_surface_prints(size)
	if ready: ready = await _identification_sources(size)
	if ready: ready = await _function_documents(size)
	if ready: ready = await _pa_f1_reference_routes(size)
	check(ready,"G06–G12: original guide, observation, filing and submission")
	var report := FileAccess.open(out.path_join("rx375_witness.json"),FileAccess.WRITE)
	if report:
		report.store_string(JSON.stringify({"checkout":args[4],"game_tree":args[5],"height":size.y,
			"language":args[2],"reading":args[3],"checks":checks,"failures":failures},"\t")+"\n")
		report.close()
	else:
		check(false,"record exact native candidate identity")
	await _fixed_window_release(false)
	print("B3_RX375_GUIDE_FOUNDATION_WINDOW: ",checks," checks, ",failures," failures")
	call_deferred("quit",0 if ready and failures==0 else 1)

func _all_surface_prints(size: Vector2i) -> bool:
	var initial: Dictionary = host.session.snapshot()
	var prints := {}
	for material: String in GUIDE_SURFACE.MATERIALS:
		if not await _choose_printed_option("rx375_material_index",material): return false
		for _tab: int in 4:
			var variant := int(host.rx_counter.get("_variant"))
			for grade: int in GRADES.size():
				var source := _control("rx375_wear_print_"+GRADES[grade])
				if not check(source!=null and source.get_meta("card_key")=="hypothesis/exterior/"+GRADES[grade]
					and source.get_meta("guide_origin")=={"material":material,"grade":grade,"variant":variant},
					"G09 all three grades are directly accessible for each material and variant"): return false
				var plate := source.get_meta("plate_control") as TextureRect
				if not check(plate!=null and plate.texture!=null,"G09 original reference texture"): return false
				var hash := plate.texture.get_image().get_data().hex_encode().sha256_text()
				prints[hash] = true
			if not await rx_press("rx_reference_next"): return false
	if not check(prints.size()==60 and host.session.snapshot()==initial,"G07/G09 sixty distinct original prints, no write from browsing"): return false
	if not _layout(["rx_reference_label"],["rx375_chapter_index","rx375_material_index",
		"rx375_expand_minimal","rx375_expand_moderate","rx375_expand_severe"]): return false
	await capture("g09_original_comparison",size)
	if not await rx_apply_tool("wear_detail") or not await rx_press("rx375_expand_severe"): return false
	var print_plate := _control("rx_reference_sample")
	var observation := _control("rx_observed_sample")
	if not check(print_plate!=null and observation!=null and print_plate.size.y>=192
		and observation.size.y>=216 and not print_plate.get_global_rect().intersects(observation.get_global_rect()),
		"G07/G12 independent 192 print and 216 observed surface"): return false
	if not _layout(["rx_sample_condition","rx_observed_label","rx375_surface_note"],
		["rx371_surface_material","rx375_compare","rx371_deposit"]): return false
	var source := _control("rx371_surface_exterior")
	var origin: Dictionary = source.get_meta("guide_origin")
	if not await drag_between(source,_control("rx371_deposit")): return false
	var counter: Control = host.rx_counter
	if not check(counter.get("_reference_faces").get("hypothesis/exterior/severe",{}).get("origin")==origin,
		"G09 expanded print files its exact material, wear and variant"): return false
	if not await rx_press(EXTERIOR) or not await rx_press("rx371_remove_hypothesis_exterior"): return false
	if not await rx_press("rx375_compare"): return false
	var direct := _control("rx375_wear_print_minimal")
	var direct_origin: Dictionary = direct.get_meta("guide_origin")
	if not await drag_between(direct,_control("rx371_deposit")): return false
	return check(counter.get("_reference_faces").get("hypothesis/exterior/minimal",{}).get("origin")==direct_origin
		and host.session.alpha_view().appraisal.surface_judgments.exterior=="minimal","G09 direct comparison extraction retains its own source")

func _identification_sources(size: Vector2i) -> bool:
	if not await _choose_printed_option("rx375_chapter_index","identity"): return false
	var baseline: Dictionary = host.session.snapshot()
	var counter: Control = host.rx_counter
	var before: Dictionary = counter.get("_view")
	if not check(before.identity_candidates.is_empty() and before.identity_names.is_empty()
		and not before.has("model_index") and visible_action("rx375_unidentified")
		and not visible_action("rx371_model_plate"),"G10 hidden registry and undiscovered art never enter the guide"): return false
	var modified: Dictionary = host.session.alpha_view().duplicate(true)
	modified.appraisal.def_id = "RX375_UNDISCLOSED"
	var projected: Dictionary = host.call("_rx_view",modified)
	if not check(projected.identity_candidates==before.identity_candidates and projected.identity_names==before.identity_names
		and not projected.has("model_index") and host.session.snapshot()==baseline,
		"G10 changing concealed definition does not create a guide candidate"): return false
	if not await rx_apply_tool("casing_detail"): return false
	if not check(visible_action("rx375_marking_reading") and visible_action("rx375_unidentified")
		and not visible_action("rx371_model_plate"),"G10 an existing mark alone does not unlock a model"): return false
	await capture("g10_acquired_mark_unidentified",size)
	if not await _file_acquired_identity(size): return false
	var acquired: Dictionary = counter.get("_view")
	var candidates: Array = acquired.identity_candidates
	if not check(candidates.size()==1 and candidates[0].source=="current_identity"
		and candidates[0].id=="portable_radio" and not acquired.has("model_index"),
		"G10 reference lists the single independently acquired model"): return false
	var earlier := acquired.duplicate(true)
	host.call("_rx_guide_identification",earlier,[{"slot":"identity","value":"watch","kind":"present",
		"statement_kind":"hypothesis","private_truth":"RX375_UNDISCLOSED"}],[])
	earlier["prior_checks"] = ["Earlier visit hypothesis fixture"]
	counter.bind(earlier)
	await frames()
	if not await _choose_printed_option("rx375_acquired_candidates","1"): return false
	var old := _control("rx371_model_plate")
	if not check(old!=null and not old.has_meta("plate_control")
		and old.get_meta("guide_origin").get("identification")=="prior_hypothesis"
		and old.get_meta("card_key")=="hypothesis/identity/watch",
		"G10 an earlier opinion remains a text-only hypothesis candidate"): return false
	if not await _choose_printed_option("rx375_observation_index","prior"): return false
	if not check(visible_action("rx_prior_check") and not visible_action("rx371_observed_identity"),
		"G11 earlier visit record is readable without a current fact source"): return false
	host.refresh()
	await frames()
	if not await _choose_printed_option("rx375_observation_index","wear_detail"): return false
	var before_read: Dictionary = host.session.snapshot()
	if not check(visible_action("rx371_observed_wear_detail") and visible_action("rx375_related_chapter")
		and counter.get("_book_chapter")=="identity","G11 browsing acquired evidence does not choose a candidate or guide chapter"): return false
	var cards: Dictionary = counter.get("_book_cards")
	var token: Dictionary = counter.call("_deck_packet","guide_to_deck","rx371_observed_wear_detail",cards.rx371_observed_wear_detail)
	var forged := token.duplicate(true)
	forged.scope = "another item"
	if not check(not counter.call("_accept_guide_drop",Vector2.ZERO,forged,"",""),
		"G11 evidence for another scope is rejected"): return false
	var stale: Dictionary = counter.get("_view").duplicate(true)
	stale.observations.wear_detail.current = false
	counter.bind(stale)
	await frames()
	if not check(visible_action("rx371_stale_reading") and not visible_action("rx371_observed_wear_detail")
		and not counter.call("_accept_guide_drop",Vector2.ZERO,token,"","")
		and host.session.snapshot()==before_read,"G11 stale evidence can be read but cannot be filed"): return false
	host.refresh()
	await frames()
	if not await _choose_printed_option("rx375_observation_index","function_detail"): return false
	if not check(visible_action("rx_observe_hint") and not visible_action("rx371_observed_function_detail")
		and host.session.snapshot()==before_read,"G11 unchecked tool selection creates no observation"): return false
	return await rx_press("rx375_related_chapter")

func _function_documents(size: Vector2i) -> bool:
	var before: Dictionary = host.session.snapshot()
	var normal := _control("rx371_supported_plate")
	var faulty := _control("rx375_criterion_inoperable")
	if not check(normal!=null and faulty!=null and _no_print(normal) and _no_print(faulty)
		and visible_action("rx375_defer") and normal.get_meta("card_value")=="serviceable",
		"G06/G07 both actual functional criteria use text without an image or a defer card"): return false
	if not _layout(["rx375_reference_criteria","rx375_meaning_serviceable","rx375_meaning_inoperable","rx375_criteria_limit","rx375_defer"],
		["rx371_supported_plate","rx375_criterion_inoperable","rx371_deposit"]): return false
	await capture("g06_text_criteria",size)
	if not await _check_text_ghost(normal): return false
	if not check(host.session.snapshot()==before,"G06 canceled text extract does not inspect or write"): return false
	if not await rx_apply_tool(FUNCTION): return false
	var reading := _control("rx371_observed_function_detail")
	if not check(reading!=null and _no_print(reading) and reading.get_meta("card_kind")=="fact"
		and visible_action("rx_observed_label") and not visible_action("rx_observed_sample"),
		"G07 actual observation is a distinct image-free result"): return false
	await capture("g07_actual_function_reading",size)
	var value := str(reading.get_meta("card_value"))
	var valid := "rx371_supported_plate" if value=="serviceable" else "rx375_criterion_inoperable"
	var other := "rx375_criterion_inoperable" if value=="serviceable" else "rx371_supported_plate"
	if not await _touch(valid): return false
	await counter_key(KEY_ENTER)
	if not await drag_between(_control("rx371_observed_function_detail"),_control("rx371_deposit")): return false
	var hypothesis := _control(FUNCTION_HYPOTHESIS)
	var fact := _control(FUNCTION_FACT)
	if not check(hypothesis!=null and fact!=null and _no_print(hypothesis) and _no_print(fact)
		and hypothesis.get_meta("card_kind")=="hypothesis" and fact.get_meta("card_kind")=="fact",
		"G06 filing retains distinct text-only hypotheses and facts"): return false
	if not await rx_press(FUNCTION_HYPOTHESIS) or not _detail_fits() or not _no_print(_raised()): return false
	await capture("g08_same_text_document_raised",size)
	if not await rx_press("rx_inspect_close"): return false
	var unpublished: Dictionary = host.session.snapshot()
	var base: Dictionary = host.session.alpha_view().appraisal.card_price
	if not await drag_between(_control(FUNCTION_HYPOTHESIS),_control("rx371_customer_target")): return false
	var accepted: Dictionary = host.session.alpha_view().appraisal.card_price
	if not check(accepted.last.slot==FUNCTION and accepted.amount==PricePolicy.amount(int(base.amount),10 if value=="serviceable" else -25)
		and host.session.snapshot().revision==unpublished.revision+1 and _money_unchanged(unpublished,host.session.snapshot()),
		"G06 physical text submission uses exactly the existing function adjustment"): return false
	if not await rx_press("rx_inspect"): return false
	if not await drag_between(_control(other),_control("rx371_deposit")): return false
	if not await rx_press("rx_inspect_close"): return false
	if not await _present_with_keyboard(FUNCTION_HYPOTHESIS): return false
	var corrected: Dictionary = host.session.alpha_view().appraisal.card_price
	if not check(corrected.last.op=="correct" and corrected.amount==base.amount,
		"G06 conflicting correction removes only the prior supported contribution"): return false
	if not await rx_press("rx371_spoken_log"): return false
	var record := _control("rx371_record_line")
	if not check(record!=null and _no_print(record.get_parent()),"G07 functional spoken record is textual"): return false
	if not await rx_press("rx_withdraw_judgment_function_detail"): return false
	var withdrawn: Dictionary = host.session.snapshot()
	if not await to_title() or not await wait_for_shop("menu_continue"): return false
	return check(host.session.snapshot()==withdrawn and _no_print(_control(FUNCTION_HYPOTHESIS))
		and host.session.alpha_view().appraisal.card_price.last.op=="withdraw"
		and host.session.alpha_view().appraisal.card_price.amount==base.amount,
		"G06/G11 cold restore keeps the text document, withdrawal and actual price")

func _no_print(node: Node) -> bool:
	return node!=null and node.find_children("*","TextureRect",true,false).is_empty()

func _check_text_ghost(source: Control) -> bool:
	var start := _point(source)
	if not await _pointer(start): return false
	_left(start,true)
	for step: int in range(1,9):
		if not await _pointer(start+Vector2(8*step,step),MOUSE_BUTTON_MASK_LEFT): return false
	var ghost := root.find_child("rx373_drag_extract",true,false)
	var okay := check(root.gui_is_dragging() and _no_print(ghost),"G06 functional extract ghost contains no picture")
	await counter_key(KEY_ESCAPE)
	_left(start,false)
	await frames()
	return okay


func _pa_f1_reference_routes(size: Vector2i) -> bool:
	if not await rx_press("rx_inspect"): return false
	var before: Dictionary = host.session.snapshot()
	if not await _choose_printed_option("rx375_chapter_index","marking"): return false
	var counter: Control = host.rx_counter
	var generation: int = counter.get("_drag_generation")
	var scroll := _control("rx_paf1_mark_scroll") as ScrollContainer
	if not check(scroll!=null and _control("rx_paf1_extracted_text")==null,"browse cannot reveal an unacquired mark"): return false
	var first := _control("rx_paf1_maker_kalinov") as Button
	if not check(first!=null,"public list shows markers before any observation"): return false
	first.grab_focus()
	await counter_key(KEY_DOWN)
	var focus := root.gui_get_focus_owner()
	if not check(focus!=null and focus!=first and scroll.is_ancestor_of(focus),
		"keyboard stays within the navigable maker list"): return false

	var wheel := InputEventMouseButton.new()
	wheel.button_index = MOUSE_BUTTON_WHEEL_DOWN
	wheel.pressed = true
	wheel.factor = 4.0
	wheel.position = _point(scroll)
	wheel.global_position = wheel.position
	root.push_input(wheel,true)
	await frames()
	if not check(scroll.scroll_vertical>0 and counter.get("_drag_generation")==generation and not root.gui_is_dragging(),
		"wheel changes only the independent list"): return false
	var book = counter.get("_guide_book")
	if not await _swipe_makers(scroll): return false
	if not check(book.selected.is_empty() and counter.get("_drag_generation")==generation
		and host.session.snapshot()==before and not root.gui_is_dragging(),"swipe never selects or files a maker"): return false
	var chosen := _control("rx_paf1_maker_precision_intl") as Button
	if not check(chosen!=null,"last entry is reachable by scrolling"): return false
	scroll.ensure_control_visible(chosen)
	await frames()
	if not await _touch(str(chosen.name)): return false
	var scroll_position := scroll.scroll_vertical
	if not check(book.selected=="precision_intl" and _control("rx_paf1_reference_image")!=null,
		"explicit choice opens a large public plate"): return false
	if not check(not counter.call("_accept_guide_drop",Vector2.ZERO,
		{"rx_drag":"guide_to_deck","id":"rx_paf1_maker_precision_intl","scope":counter.get("_scope")},"",""),
		"public maker row cannot masquerade as a filed observation"): return false
	await capture("paf1_public_mark_comparison",size)
	if not await _click_post_touch_gaze("rx_inspect_close"): return false
	if not check(not counter.looking_down() and visible_action("rx_inspect"),"mouse gaze closes after a touch selection"): return false
	if not await _click_post_touch_gaze("rx_inspect"): return false
	if not check(counter.looking_down(),"mouse gaze reopens after a touch selection"): return false
	var original: Dictionary = counter.get("_view").duplicate(true)
	var translated := original.duplicate(true)
	translated.language = "en" if original.language=="ko" else "ko"
	counter.bind(translated)
	await frames()
	scroll = _control("rx_paf1_mark_scroll") as ScrollContainer
	if not check(book.chapter=="marking" and book.category==0 and book.selected=="precision_intl"
		and scroll!=null and scroll.scroll_vertical==scroll_position and host.session.snapshot()==before,
		"chapter, selected maker, and scroll survive gaze and localized rebind without a session write"): return false
	counter.bind(original)
	await frames()
	var groups := GUIDE_MARKS.categories()
	for category: int in groups.size():
		if not await _choose_printed_option("rx_paf1_categories",str(category)): return false
		for maker: Dictionary in groups[category].makers:
			if not check(_control("rx_paf1_maker_"+str(maker.id))!=null,"public access to "+str(maker.id)): return false
	if not _layout(["rx_paf1_guide_title","rx_paf1_reference_caption"],
		["rx375_chapter_index","rx_paf1_categories","rx375_observation_index"]): return false

	if not await _choose_printed_option("rx375_chapter_index","surface"): return false
	for family: String in GUIDE_SURFACE.REFERENCE_ONLY:
		if not await _choose_printed_option("rx375_material_index",family): return false
		for grade: String in GRADES:
			var sample := _control("rx375_wear_print_"+grade) as TextureRect
			if not check(sample!=null and sample.texture!=null and not sample.has_meta("guide_origin"),
				"new surfaces are visible with no filing source "+family+"/"+grade): return false
		if not check(visible_action("rx_paf1_material_reference_only") and host.session.snapshot()==before,
			"read-only material browsing leaves authority untouched"): return false
	await capture("paf1_material_comparison",size)

	if not await rx_apply_tool("batch_detail"): return false
	var observed: Dictionary = host.session.snapshot()
	var marker := _control("rx371_observed_batch_detail")
	if not check(marker!=null and marker.get_meta("card_kind")=="fact" and visible_action("rx_paf1_extracted_text")
		and visible_action("rx_paf1_extracted_image") and observed.revision==before.revision+1
		and _money_unchanged(before,observed),"real lot reading is bound to one existing observation command"): return false
	if not await rx_apply_tool("batch_detail"): return false
	if not check(host.session.snapshot()==observed,"looking at the same extracted mark again emits no command"): return false
	if not await drag_between(_control("rx371_observed_batch_detail"),
		_control("rx371_deposit")): return false
	if not check(visible_action("rx371_deck_fact_batch_detail") and _money_unchanged(observed,host.session.snapshot()),
		"only the acquired marking files through existing fact authority"): return false
	await capture("paf1_acquired_mark_filed",size)
	var moved := original.duplicate(true)
	moved.item = "paf1_other_fixture"
	counter.bind(moved)
	await frames()
	var reset: bool = book.category==0 and book.selected.is_empty() and book.scroll_row==0 and book.chapter!="marking"
	host.refresh()
	return check(reset,"different item resets the local guide state")

# Unlike a mouse-only navigation route, touch injection changes the pointer
# source. Synchronize the real window cursor and deliver a normal motion
# before pressing. Never invoke the button callback directly.
func _click_post_touch_gaze(id: String) -> bool:
	var button := _control(id) as Button
	if not check(button!=null and button.is_visible_in_tree() and not button.disabled,
		"navigation control visible "+id): return false
	var at := _point(button)
	if not check(root.get_visible_rect().has_point(at),"post-touch gaze pointer inside viewport"): return false
	if not check(await _pointer(at),"native mouse moves to gaze after touch"): return false
	var hovered := root.gui_get_hovered_control()
	print("PAF1_GAZE_POINTER id=",id," at=",at," actual=",root.get_mouse_position(),
		" hover=",str(hovered.get_path()) if is_instance_valid(hovered) else "none",
		" mask=",Input.get_mouse_button_mask()," down=",host.rx_counter.looking_down())
	if not check(hovered==button or (is_instance_valid(hovered) and button.is_ancestor_of(hovered)),
		"native pointer actually hits gaze button "+id): return false
	# Exercise the actual X11 mouse device, not Viewport.push_input after
	# Input.parse_input_event touch emulation. Observe delivery without
	# invoking any product callback or changing focus by hand.
	button.gui_input.connect(func(event: InputEvent)->void:
		if event is InputEventMouseButton:
			print("PAF1_GAZE_GUI id=",id," event=",event.as_text()," device=",event.device))
	button.button_down.connect(func()->void: print("PAF1_GAZE_BUTTON_DOWN id=",id))
	button.button_up.connect(func()->void: print("PAF1_GAZE_BUTTON_UP id=",id))
	button.pressed.connect(func()->void: print("PAF1_GAZE_PRESSED id=",id))
	var output: Array = []
	var press_status := OS.execute("xdotool",PackedStringArray(["mousedown","1"]),output,true)
	await create_timer(0.12).timeout
	print("PAF1_GAZE_AFTER_DOWN id=",id," mask=",Input.get_mouse_button_mask(),
		" alive=",is_instance_valid(button))
	var release_status := OS.execute("xdotool",PackedStringArray(["mouseup","1"]),output,true)
	await create_timer(0.12).timeout
	await frames()
	print("PAF1_GAZE_RESULT id=",id," down=",host.rx_counter.looking_down(),
		" mask=",Input.get_mouse_button_mask()," x11=",press_status,"/",release_status," output=",output)
	return check(press_status==0 and release_status==0,"native X11 mouse press and release "+id)

func _swipe_makers(scroll: ScrollContainer) -> bool:
	scroll.scroll_vertical = 0
	await frames()
	var transform := root.get_screen_transform()
	var start := _point(scroll)+Vector2(0,60)
	var press := InputEventScreenTouch.new()
	press.index = 0
	press.position = transform*start
	press.pressed = true
	Input.parse_input_event(press)
	var position_at := press.position
	for step: int in range(1,7):
		var move := InputEventScreenDrag.new()
		move.index = 0
		move.position = transform*(start-Vector2(0,22*step))
		move.relative = move.position-position_at
		position_at = move.position
		Input.parse_input_event(move)
		await process_frame
	var release := InputEventScreenTouch.new()
	release.index = 0
	release.position = position_at
	Input.parse_input_event(release)
	await frames()
	return check(scroll.scroll_vertical>0,"touch swipe scrolls the maker list")
