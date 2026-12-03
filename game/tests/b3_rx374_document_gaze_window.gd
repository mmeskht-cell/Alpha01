extends "res://tests/b3_rx373_document_window.gd"
## Args: out, 720|1080, ko|en, 100|125|150, checkout SHA, game tree, capture|verify.

func run() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size()!=7 or not TEST_SIZES.has(args[1]) or args[2] not in ["ko","en"] or args[3] not in ["100","125","150"] or args[4].length()!=40 or args[5].length()!=40 or args[6] not in ["capture","verify"]:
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
	var location := "user://zt_rebuild/rx374_%d"%Time.get_ticks_usec()
	var ready := await configure_native_window(size)
	if ready: ready = await _open_deck_counter(location,preferences)
	if ready:
		if args[6]=="capture":
			ready = await _screenshot_route(size)
		else:
			ready = await _gaze_layers(size)
			if ready: ready = await _extract_witness(size)
			if ready: ready = await _guide_to_deck(size)
			if ready: ready = await _read_documents(size)
			if ready: ready = await _receiving_spot()
			if ready: ready = await _dense_pile()
			if ready: ready = await _deck_to_customer(size,args[4])
			await release_host()
			if ready: await _save_failure(location+"_retry",preferences)
	check(ready,"RX374 "+args[6]+" route")
	var report := FileAccess.open(out.path_join("rx374_witness.json"),FileAccess.WRITE)
	if report:
		report.store_string(JSON.stringify({"checkout":args[4],"game_tree":args[5],"height":size.y,
			"language":args[2],"reading":args[3],"mode":args[6],"checks":checks,"failures":failures},"\t")+"\n")
		report.close()
	else:
		check(false,"exact candidate witness persisted")
	if is_instance_valid(title) and title==current_scene:
		title.get("_sound").shutdown_audio()
		await create_timer(0.25).timeout
		title.queue_free()
		await frames()
	await release_host()
	print("B3_RX374_DOCUMENT_GAZE_WINDOW: ",args[6]," ",checks," checks, ",failures," failures")
	call_deferred("quit",0 if ready and failures==0 else 1)

func _screenshot_route(size: Vector2i) -> bool:
	await capture("00_counter",size)
	if not await rx_press("rx_inspect"): return false
	await create_timer(0.27).timeout
	await capture("01_guide_folder",size)
	if not await rx_apply_tool("wear_detail"): return false
	await capture("02_lens_and_item",size)
	if not await rx_press("rx375_expand_severe"): return false
	await capture("02a_expanded_wear_print",size)
	if not await _capture_extract(size): return false
	if not await rx_press("rx371_turn_material"): return false
	if not await drag_between(_control("rx371_surface_material"),_control("rx371_deposit")): return false
	if not await drag_between(_control("rx371_observed_wear_detail"),_control("rx371_deposit")): return false
	if not await rx_press("rx371_chapter_next"): return false
	if not await rx_apply_tool("casing_detail"): return false
	await capture("04_mark_read_unidentified",size)
	if not await _file_acquired_identity(size): return false
	if not await rx_press("rx371_chapter_next"): return false
	await capture("04a_text_test_criteria",size)
	if not await drag_between(_control("rx371_supported_plate"),_control("rx371_deposit")): return false
	if not await rx_apply_tool("function_detail"): return false
	await capture("04b_actual_test_reading",size)
	await _pointer(Vector2(811,625))
	await create_timer(0.32).timeout
	await capture("05_folder_fan",size)
	if not await rx_press("rx_inspect_close"): return false
	await create_timer(0.27).timeout
	await _pointer(Vector2(480,625))
	await create_timer(0.32).timeout
	await capture("06_counter_fan",size)
	var document := _control(EXTERIOR)
	if not check(document!=null,"exterior document present before hover"): return false
	var point := _document_point(document)
	if not check(point.is_finite(),"capture has an exposed paper edge"): return false
	if not await _pointer(point): return false
	await create_timer(0.17).timeout
	await capture("07_same_document_raised",size)
	# A screenshot is not accepted if the physical paper leaves the viewport
	# or if its printed information escapes its own page.
	if not check(root.get_visible_rect().encloses(document.get_global_rect()),"capture raised paper remains in viewport"): return false
	if not _detail_fits(): return false
	if not await drag_between(document,_control("rx371_customer_target")): return false
	if visible_action("rx373_presented_document"): await capture("08_paper_transfer",size)
	await create_timer(0.18).timeout
	await capture("09_speech",size)
	if visible_action("rx371_skip_exchange") and not await rx_press("rx371_skip_exchange"): return false
	await capture("10_price_and_reply",size)
	if not await rx_press("rx_inspect"): return false
	await create_timer(0.27).timeout
	await capture("11_lowered_after_speech",size)
	if not await rx_press("rx_inspect_close"): return false
	await create_timer(0.27).timeout
	await capture("12_restored_counter",size)
	return true

func _capture_extract(size: Vector2i) -> bool:
	var source := _control("rx371_surface_exterior")
	var target := _control("rx371_deposit")
	if not check(source!=null and target!=null,"original guide and folder opening"): return false
	var start := _point(source)
	var finish := _point(target)
	if not await _pointer(start): return false
	_left(start,true)
	for step in range(1,7):
		if not await _pointer(start.lerp(finish,float(step)/7),MOUSE_BUTTON_MASK_LEFT): return false
	if not check(root.gui_is_dragging(),"actual extract in flight"): return false
	await capture("03_drag_extract",size)
	if not await _pointer(finish,MOUSE_BUTTON_MASK_LEFT): return false
	_left(finish,false)
	await frames()
	if not check(visible_action(EXTERIOR),"actual extract filed"): return false
	await capture("04_filed_extract",size)
	return true

func _receiving_spot() -> bool:
	var zone := _control("rx371_customer_target") as Button
	var state: Dictionary = host.session.snapshot()
	if not check(zone!=null and zone.flat and zone.text.is_empty() and not zone.accessibility_name.is_empty()
		and zone.has_meta("counter_receiving_spot") and not bool(zone.get_meta("receiving_armed")),
		"G03 original counter has a quiet receiving mark and accessible hit area"): return false
	if not await _touch(EXTERIOR): return false
	if not check(zone==_control("rx371_customer_target") and bool(zone.get_meta("receiving_armed"))
		and root.gui_get_focus_owner()==zone and host.session.snapshot()==state,
		"G03 touch pickup highlights the physical spot without committing"): return false
	await counter_key(KEY_ESCAPE)
	var replacement := _control("rx371_customer_target")
	return check(replacement!=null and not bool(replacement.get_meta("receiving_armed"))
		and host.session.snapshot()==state,"G03 cancellation clears the mark without a statement or save")

func _gaze_layers(size: Vector2i) -> bool:
	await create_timer(0.46).timeout
	var initial: Dictionary = host.session.snapshot()
	var portrait := _control("rx3_visitor") as TextureRect
	var item_texture: Texture2D = host.rx_counter.article_image.texture
	if not check(portrait!=null and portrait.visible and is_instance_valid(item_texture),"G04 real original upright portrait and specimen"): return false
	var actor_texture := portrait.texture
	var actor_origin := portrait.position
	var locale: String = host.counter_language
	if not await rx_press("rx_inspect"): return false
	await create_timer(0.27).timeout
	if not _lowered_layer_contract(): return false
	if not await rx_apply_tool("wear_detail"): return false
	await frames()
	if not _lowered_layer_contract() or not _inside_glass(): return false
	await capture("verify_g04_lowered_geometry",size)
	var inspected: Dictionary = host.session.snapshot()
	if not check(inspected.revision==initial.revision+1 and _money_unchanged(initial,inspected),
		"G04 only actual inspection changed authority"): return false

	for down: bool in [false,true,false,true,false]:
		if not check(host.rx_counter.toggle_lens() and host.rx_counter.looking_down()==down,
			"G04 rapid reversal follows the same counter view"): return false
		await process_frame
	await create_timer(0.28).timeout
	if not _upright_layer_contract(actor_texture,actor_origin,item_texture,inspected): return false

	host.reduce_motion = true
	host.refresh()
	await frames()
	if not check(host.rx_counter.toggle_lens(),"G04 reduced-motion gaze enters"): return false
	if not _lowered_layer_contract(): return false
	host.counter_language = "en" if locale=="ko" else "ko"
	host.refresh()
	await frames()
	if not _lowered_layer_contract(): return false
	if not check(host.rx_counter.toggle_lens(),"G04 reduced-motion gaze returns"): return false
	if not _upright_layer_contract(actor_texture,actor_origin,item_texture,inspected): return false
	host.counter_language = locale
	host.reduce_motion = false
	host.refresh()
	await frames()
	return _upright_layer_contract(actor_texture,actor_origin,item_texture,inspected)

func _lowered_layer_contract() -> bool:
	var portrait := _control("rx3_visitor")
	var rear := _control("rx3_shop_rear") as TextureRect
	var front := _control("rx3_shop_counter") as TextureRect
	if not check(portrait!=null and rear!=null and front!=null,"G04 real mounted portrait, rear and counter"): return false
	var background := rear.material as ShaderMaterial
	var plane := front.material as ShaderMaterial
	if not check(plane!=null and background!=null,"G04 separate original image owners"): return false
	var rise := float(plane.get_shader_parameter("rise"))
	var article: TextureRect = host.rx_counter.article_image
	var counter := host.rx_counter as Control
	var hidden_contact_panel := counter.get("_observation_backing") as Control
	var legacy_item := host.get("counter_item") as Control
	var book := _control("rx_condition_book")
	return check(not portrait.is_visible_in_tree() and is_equal_approx(float(plane.get_shader_parameter("gaze")),1.0)
		and bool(background.get_shader_parameter("separate_counter")) and bool(plane.get_shader_parameter("mat_visible"))
		and front.texture==rear.texture and is_equal_approx(rear.position.y+470.0,(235.0-rise)*2.0)
		and article!=null and article.is_visible_in_tree() and not hidden_contact_panel.is_visible_in_tree()
		and (legacy_item==null or not legacy_item.is_visible_in_tree()) and book!=null and book.is_visible_in_tree(),
		"G04 one front wood owner at the seam, real lowered item, circular lens and guide with no upright portrait or backing")

func _inside_glass() -> bool:
	var lens := _control("rx_observed_sample") as TextureRect
	var item: TextureRect = host.rx_counter.article_image
	var edge := lens.get_node_or_null("rx_observed_context") as Control if lens else null
	if not check(lens!=null and edge!=null and item!=null and not lens.get_global_rect().intersects(item.get_global_rect()),
		"G04 observed surface and real item use separate geometry while retaining the existing subject strip"): return false
	var radius := minf(lens.size.x,lens.size.y)
	var center := lens.size*0.5
	var corners := [edge.position,edge.position+Vector2(edge.size.x,0),
		edge.position+Vector2(0,edge.size.y),edge.position+edge.size]
	for corner: Vector2 in corners:
		if not check(center.distance_to(corner)<radius*0.451,"G04 every context pixel stays within the glass"):
			return false
	return true

func _upright_layer_contract(actor: Texture2D, position: Vector2, item: Texture2D, expected: Dictionary) -> bool:
	var portrait := _control("rx3_visitor") as TextureRect
	var rear := _control("rx3_shop_rear")
	var front := _control("rx3_shop_counter") as TextureRect
	var plane := front.material as ShaderMaterial if front else null
	var article: TextureRect = host.rx_counter.article_image
	return check(portrait!=null and portrait.is_visible_in_tree() and portrait.position==position and portrait.texture==actor
		and rear!=null and is_zero_approx(rear.position.y) and plane!=null and is_zero_approx(float(plane.get_shader_parameter("rise")))
		and article!=null and article.texture==item and host.session.snapshot()==expected
		and visible_action("rx37_current") and not visible_action("rx_observed_sample"),
		"G04 original scene, subject, portrait and price return after gaze and remount")
