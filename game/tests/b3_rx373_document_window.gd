extends "res://tests/b3_rx372_card_dialogue_window.gd"
## Args: capture dir, 720|1080, ko|en, 100|125|150, checkout SHA, game tree.
const Stack = preload("res://src/presentation/b3_document_stack.gd")
const EXTERIOR := "rx371_deck_hypothesis_exterior"
const IDENTITY := "rx371_deck_hypothesis_identity"
const FACT := "rx371_deck_fact_wear_detail"

class SaveProbe extends RefCounted:
	var backing: RefCounted
	var calls := 0
	var refuse := false

	func save_session(session: RefCounted, slot: String) -> Dictionary:
		calls += 1
		if refuse: return {"ok":false,"error":"rx373_test_write_refusal"}
		return backing.save_session(session,slot)

func run() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size()!=6 or not TEST_SIZES.has(args[1]) or args[2] not in ["ko","en"] or args[3] not in ["100","125","150"] or args[4].length()!=40 or args[5].length()!=40:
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
	var location := "user://zt_rebuild/rx373_%d"%Time.get_ticks_usec()
	var ready := check(await configure_native_window(size),"F04 native viewport "+args[1])
	if ready: ready = await _open_deck_counter(location,preferences)
	if ready: ready = await _extract_witness(size)
	if ready: ready = await _guide_to_deck(size)
	if ready: ready = await _read_documents(size)
	if ready: ready = await _dense_pile()
	if ready: ready = await _deck_to_customer(size,args[4])
	check(ready,"F01–F08 concrete product route, negotiation and final settlement")
	await release_host()
	preferences.motion = false
	var rebuttal := {}
	if ready:
		rebuttal = await _record_bank(location+"_rebuttal",size,preferences,106)
		check(not rebuttal.is_empty(),"F06 seeded rebuttal, exact lines, two languages")
	await release_host()
	if ready: await _save_failure(location+"_retry",preferences)
	var witness := FileAccess.open(out.path_join("rx373_window.json"),FileAccess.WRITE)
	if witness:
		witness.store_string(JSON.stringify({"checkout":args[4],"game_tree":args[5],"viewport":args[1],
			"language":args[2],"reading":args[3],"checks":checks,"failures":failures,"rebuttal":rebuttal},"\t")+"\n")
		witness.close()
	else:
		check(false,"exact candidate window witness persisted")
	if is_instance_valid(title) and title==current_scene:
		title.get("_sound").shutdown_audio()
		await create_timer(0.25).timeout
		title.queue_free()
		await frames()
	await release_host()
	print("B3_RX373_DOCUMENT_WINDOW: ",checks," checks, ",failures," failures")
	call_deferred("quit",0 if failures==0 and checks>0 else 1)

func _point(node: Control) -> Vector2:
	return node.get_global_transform_with_canvas()*(node.size*0.5)

func _pointer(at: Vector2, mask: int=0) -> bool:
	var previous := root.get_mouse_position()
	if not await sync_pointer(at): return false
	var move := InputEventMouseMotion.new()
	move.relative = at-previous
	move.position = at
	move.global_position = at
	move.button_mask = mask
	root.push_input(move,true)
	await process_frame
	return true

func _left(at: Vector2, down: bool) -> void:
	var press := InputEventMouseButton.new()
	press.position = at
	press.global_position = at
	press.button_index = MOUSE_BUTTON_LEFT
	press.button_mask = MOUSE_BUTTON_MASK_LEFT if down else 0
	press.pressed = down
	root.push_input(press,true)

func _extract_witness(size: Vector2i) -> bool:
	if not await rx_press("rx_inspect"): return false
	await create_timer(0.30).timeout
	if not await rx_press("rx375_expand_moderate"): return false
	var source := _control("rx371_surface_exterior")
	var target := _control("rx371_deposit")
	if not check(source!=null and target!=null,"F01 guide print and folder mouth"): return false
	var key := str(source.get_meta("card_key"))
	var before: Dictionary = host.session.snapshot()
	await capture("rx373_01_unaltered_guide",size)
	var start := _point(source)
	if not await _pointer(start): return false
	_left(start,true)
	for step in range(1,9):
		if not await _pointer(start+Vector2(8*step,step),MOUSE_BUTTON_MASK_LEFT): return false
	var ghost := root.find_child("rx373_drag_extract",true,false)
	if not check(root.gui_is_dragging() and ghost!=null and root.gui_get_drag_data().key==key
		and _control("rx371_surface_exterior")==source and host.session.snapshot()==before,
		"F01 live drag carries the extracted sheet and leaves its original guide print in place"): return false
	await capture("rx373_02_drag_extract",size)
	var original_plate: Texture2D = (source.get_meta("plate_control") as TextureRect).texture
	var original_origin: Dictionary = source.get_meta("guide_origin")
	var received := _point(target)
	if not await _pointer(received,MOUSE_BUTTON_MASK_LEFT): return false
	_left(received,false)
	await frames()
	var filed := _control(EXTERIOR)
	if not check(filed!=null and filed.get_meta("card_key")==key and _control("rx371_surface_exterior").get_meta("card_key")==key
		and host.rx_counter.get("_reference_faces").get(key,{}).get("texture")==original_plate
		and host.rx_counter.get("_reference_faces").get(key,{}).get("origin")==original_origin
		and host.session.snapshot().revision==before.revision+1,"F01 exactly one private document filed, with the same print identity and specimen"):
		return false
	await capture("rx373_03_filed",size)
	var inserted: Dictionary = host.session.snapshot()
	if not await drag_between(_control("rx371_surface_exterior"),_control("rx371_deposit")): return false
	if not check(host.session.snapshot()==inserted,"F01 same print has no duplicate command or state"): return false
	if not await rx_press(EXTERIOR) or not await rx_press("rx371_remove_hypothesis_exterior"): return false
	if not check(_control(EXTERIOR)==null,"F01 removal through the open sheet returns the judgment to unprepared"): return false
	return await rx_press("rx_inspect_close")

func _pile_keys() -> Array[String]:
	var keys: Array[String] = []
	var pile := _control("rx373_document_stack") as Stack
	if pile:
		for id: String in pile.get("_order"):
			var page := pile.get_node_or_null("FanLeaves/"+id) as Button
			if page: keys.append(str(page.get_meta("card_key")))
	return keys

func _raised() -> Button:
	var pile := _control("rx373_document_stack") as Stack
	return pile.raised_document() if pile else null

func _read_documents(size: Vector2i) -> bool:
	var initial: Dictionary = host.session.snapshot()
	var keys := _pile_keys()
	if not check(keys.size()>=4 and keys.has("fact/wear_detail/surface_observed")
		and _control("rx371_deck_next")==null,"F02 no paging and all private documents on the counter"): return false
	if not await rx_press("rx_inspect"): return false
	if not check(_pile_keys()==keys,"F02 down and up keep identical sequence and card identity"): return false
	if not await rx_press(EXTERIOR) or not await rx_press("rx371_evidence_exterior"): return false
	if not await rx_press(EXTERIOR): return false
	var evidence := _control("rx373_document_detail") as Label
	var omitted := "Omitted when presented" if host.counter_language=="en" else "제시에서 제외"
	if not check(evidence!=null and evidence.text.contains(omitted) and host.session.snapshot()==initial,
		"F01 evidence can be omitted without prematurely speaking or altering the private hypothesis"): return false
	if not await rx_press("rx371_evidence_exterior") or not await rx_press("rx_inspect_close"): return false
	await create_timer(0.27).timeout
	var language: String = host.counter_language
	var reading: int = host.reading_scale
	host.counter_language = "en" if language=="ko" else "ko"
	host.reading_scale = 150 if reading!=150 else 100
	host.refresh()
	await frames()
	if not check(_pile_keys()==keys and host.session.snapshot()==initial,"F02 changing locale and reading size neither reorders nor prepares documents"): return false
	host.counter_language = language
	host.reading_scale = reading
	host.refresh()
	await frames()
	var exterior := _control(EXTERIOR)
	var neighbor := _control(IDENTITY)
	if not check(exterior!=null and neighbor!=null,"F03 two independent native tab targets"): return false
	var home := exterior.get_transform()
	var neighbor_home := neighbor.get_transform()
	await _pointer(Vector2(480,625))
	await create_timer(0.34).timeout
	await capture("rx373_04_counter_pile",size)
	var exposed := _document_point(exterior)
	if not check(exposed.is_finite(),"F03 real exposed point on the rotated exterior document"): return false
	if not await _pointer(exposed): return false
	await create_timer(0.19).timeout
	var leaf := _raised()
	if not check(leaf==exterior and leaf.get_transform()!=home and leaf.get_index()>neighbor.get_index()
		and neighbor.get_transform()==neighbor_home,
		"F03 the original hovered paper advances and the neighbor stays put"): return false
	if not _detail_fits(): return false
	var article := _control("rx_specimen")
	var price := _control("rx37_current")
	var customer := _control("rx_dialogue_desk")
	var confirm := _control("rx_settle_trade")
	for protected_control: Control in [article,price,customer,confirm]:
		if not check(protected_control!=null and not leaf.get_global_rect().intersects(protected_control.get_global_rect()),
			"F04 document clears article, dialogue, price and transaction controls"): return false
	await capture("rx373_05_pointer_detail",size)
	if not await _pointer(_point(leaf)): return false
	await create_timer(0.20).timeout
	if not check(_raised()==leaf,"F03 crossing from the old position to the sheet does not flicker"): return false
	await _pointer(Vector2(480,625))
	await create_timer(0.35).timeout
	if not check(_raised()==null and exterior.get_transform().is_equal_approx(home),
		"F03 pointer exit returns the same paper to its exact transform"): return false
	var neighbor_point := _document_point(neighbor)
	if not check(neighbor_point.is_finite(),"F03 the neighboring exposed paper has its own hit area"): return false
	if not await _pointer(neighbor_point): return false
	await create_timer(0.19).timeout
	if not check(_raised()==neighbor and exterior.get_transform().is_equal_approx(home),
		"F03 exactly one physical paper opens at a time"): return false
	await _pointer(Vector2(480,625))
	await create_timer(0.35).timeout
	exterior.grab_focus()
	await create_timer(0.18).timeout
	if not check(_raised().get_meta("card_key")==exterior.get_meta("card_key"),
		"F08 keyboard focus reveals the same exact document"): return false
	await capture("rx373_06_focus_detail",size)
	if not await _touch(FACT): return false
	await create_timer(0.18).timeout
	var fact_leaf := _raised()
	if not check(fact_leaf!=null and fact_leaf.get_meta("card_key")=="fact/wear_detail/surface_observed"
		and host.session.snapshot()==initial,"F08 tapping a distinct fact reads exact evidence and only picks it up"): return false
	await capture("rx373_07_touch_detail",size)
	await counter_key(KEY_ESCAPE)
	if not check(_raised()==null and host.session.snapshot()==initial,
		"F07 reading, focus, touch, locale, gaze and cancel change no authority"): return false
	if not await _touch(EXTERIOR): return false
	_control(IDENTITY).grab_focus()
	if not await rx_press("rx371_customer_target"): return false
	if not check(host.session.snapshot()==initial,"F08 focusing a different document disarms the previous selection"):
		return false
	if not _detail_rejects_hidden(): return false
	return await _invalid_drops()

func _detail_fits() -> bool:
	var label_ids := ["rx373_document_kind","rx373_document_title","rx373_document_detail"]
	var leaf := _raised()
	if not check(leaf!=null,"F04 has a raised document"): return false
	var paper := leaf.get_node("Paper") as Control
	return _layout(label_ids,[]) and check(leaf.get_global_rect().is_equal_approx(paper.get_global_rect())
		and leaf.is_ancestor_of(_control("rx373_document_detail"))
		and leaf.get_global_rect().encloses(_control("rx373_document_detail").get_global_rect()),
		"F04 paper face, complete detail and input use the same live transform")

func _detail_rejects_hidden() -> bool:
	var counter: Control = host.rx_counter
	var view: Dictionary = counter.get("_view").duplicate(true)
	var original := _pile_keys()
	view.observations.wear_detail["private_wear"] = "RX373_NEVER_PRINT"
	view["hidden_npc_limit"] = "RX373_NEVER_PRINT"
	counter.bind(view)
	var fact := _control(FACT)
	fact.grab_focus()
	var label := _control("rx373_document_detail") as Label
	var public_text := str(view.observations.wear_detail.caption)
	return check(label!=null and label.text.ends_with(public_text) and not label.text.contains("RX373_NEVER_PRINT")
		and _pile_keys()==original,"F07 detail has the exact published observation and does not copy hidden fields")

func _invalid_drops() -> bool:
	var exterior := _control(EXTERIOR)
	var start: Dictionary = host.session.snapshot()
	if not await drag_with_result(exterior,_control("rx_specimen"),false): return false
	if not check(host.session.snapshot()==start,"F05 item rejects negotiation drop, no revised authority"): return false
	var counter: Control = host.rx_counter
	var cards: Dictionary = counter.get("_trade_cards")
	var token: Dictionary = counter.call("_deck_packet","deck_to_customer",EXTERIOR,cards[EXTERIOR])
	var tampered := token.duplicate()
	tampered.value = "minimal"
	counter.call("_queue_present_drop",Vector2.ZERO,tampered)
	# Even an accepted queued intent is invalidated by a presentation generation change.
	counter.call("_queue_present_drop",Vector2.ZERO,token)
	host.refresh()
	await frames()
	return check(host.session.snapshot()==start and not counter.call("_accept_present_drop",Vector2.ZERO,token),
		"F05 forged payload and stale presentation generation cannot speak")

func _dense_pile() -> bool:
	var pile := Stack.new()
	root.add_child(pile)
	pile.size = Vector2(406,313)
	pile.position = Vector2(37,325)
	var states: Array = []
	for i in 18:
		states.append({"id":"dense_%d"%i,"key":"dense/%d"%i,"slot":"slot_%d"%i,"value":"sample",
			"kind":"hypothesis" if i<10 else "fact","kind_label":"Observation",
			"topic":"Component configuration","title":"Service condition",
			"summary":"Verified document","detail":"Current observation\n"+(
				"기존 봉인과 포장 바깥쪽에서 확인한 사항만 기록했습니다." if host.counter_language=="ko" else
				"The current reading was taken at the outside of the package and the original seal is still visible."),
			"can_drag":false})
	pile.mount(states,pile.size,roundi(host.reading_scale*0.16),true,"Appraisal folder",
		func(_id: String)->void: pass,Callable(),Callable(),Callable())
	var okay := true
	for id: String in pile.get("_order"):
		var document := pile.get_node("FanLeaves/"+id) as Control
		okay = check(_folio_point(document).is_finite(),"F08 every overlapped resting document has an exclusive hit point "+id) and okay
	for i in 18:
		var document := pile.get_node("FanLeaves/dense_%d"%i) as Control
		if i==0: document.grab_focus()
		else: await counter_key(KEY_TAB)
		var face := pile.raised_document()
		okay = check(pile.get_global_rect().encloses(document.get_global_rect()) and root.gui_get_focus_owner()==document
			and face==document and face.get_meta("card_key")=="dense/%d"%i,
			"F08 each dense paper is its own focusable raised face %d"%i) and okay
		if face:
			var printed := face.find_child("rx373_document_detail",true,false) as Label
			okay = _typeset(printed,printed.text,printed.size) and okay
			okay = check(face.get_global_rect().encloses(printed.get_global_rect()),"F04 full long detail lies inside the paper") and okay
	root.remove_child(pile)
	pile.queue_free()
	await frames()
	return okay

func _save_failure(location: String,preferences: Dictionary) -> void:
	var fixture := _seeded_rebuttal(106)
	if not check(fixture!=null and TitlePreferences.write(Slots.preferences_path(location),preferences),
		"F05 original title and a prepared saved document"): return
	if not check(ProductRepo.new(Slots.directory(location,0)).save_session(fixture,Slots.KEY).get("ok",false),
		"F05 persisted fixture for the write failure"): return
	if not await boot_title(location) or not await wait_for_shop("menu_continue"): return
	var before: Dictionary = host.session.snapshot()
	var probe := SaveProbe.new()
	probe.backing = host._repo
	probe.refuse = true
	host._repo = probe
	var feedback: Dictionary = host.sound.diagnostic_view()
	if not await _touch("rx371_deck_hypothesis_function_detail"): return
	if not check(host.session.snapshot()==before and probe.calls==0,"F08 touch pickup keeps both the command and save count unchanged"): return
	if not await _touch("rx371_customer_target"): return
	var committed: Dictionary = host.session.snapshot()
	if not check(probe.calls==1 and committed.revision==before.revision+1 and _money_unchanged(before,committed)
		and host.pending_save and host.sound.diagnostic_view().presented==feedback.presented
		and not visible_action("rx373_presented_document"),"F05 failed save attempts once, locks and emits no presentation"):
		return
	probe.refuse = false
	host._retry_save()
	await frames()
	check(probe.calls==2 and not host.pending_save and committed==host.session.snapshot()
		and not host.rx_counter.exchange_busy() and visible_action("rx371_price_transition"),
		"F05 retry saves the original event without another command, price move, or paper flight")
	host._repo = probe.backing
