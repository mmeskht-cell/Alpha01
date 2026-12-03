extends "res://tests/b3_rx374_document_gaze_window.gd"
## Args: out, 720|1080, ko|en, 100|125|150, checkout SHA, game tree, capture|verify.
## The inherited capture-only route retains the RX374 paper/viewport checks.
## Verify is scheduled separately for all 12 window, language and reading combinations.
const GUIDE_SURFACE = preload("res://src/presentation/surface_visuals.gd")
const FUNCTION := "function_detail"
const FUNCTION_HYPOTHESIS := "rx371_deck_hypothesis_function_detail"
const FUNCTION_FACT := "rx371_deck_fact_function_detail"
const GRADES := ["minimal","moderate","severe"]

func run() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size()!=7 or not TEST_SIZES.has(args[1]) or args[2] not in ["ko","en"] or args[3] not in ["100","125","150"] or args[4].length()!=40 or args[5].length()!=40 or args[6] not in ["capture","verify"]:
		quit(2)
		return
	if args[6]=="capture":
		await super.run()
		return
	out = args[0]
	if DirAccess.make_dir_recursive_absolute(out)!=OK:
		quit(2)
		return
	var size: Vector2i = TEST_SIZES[args[1]]
	var preferences := TitlePreferences.defaults()
	preferences.language = args[2]
	preferences.font_size = roundi(float(args[3])*0.16)
	preferences.motion = false
	preferences.sound = false
	var location := "user://zt_rebuild/rx375_%d"%Time.get_ticks_usec()
	var ready := await configure_native_window(size)
	if ready: ready = await _open_deck_counter(location,preferences)
	if ready: ready = await rx_press("rx_inspect")
	if ready: ready = await _all_surface_prints(size)
	if ready: ready = await _identification_sources(size)
	if ready: ready = await _function_documents(size)
	check(ready,"G06–G12: original guide, observation, filing and submission")
	var report := FileAccess.open(out.path_join("rx375_witness.json"),FileAccess.WRITE)
	if report:
		report.store_string(JSON.stringify({"checkout":args[4],"game_tree":args[5],"height":size.y,
			"language":args[2],"reading":args[3],"checks":checks,"failures":failures},"\t")+"\n")
		report.close()
	else:
		check(false,"record exact native candidate identity")
	if is_instance_valid(title) and title==current_scene:
		title.get("_sound").shutdown_audio()
		title.queue_free()
		await frames()
	await release_host()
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
