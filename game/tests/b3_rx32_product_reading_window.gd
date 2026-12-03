extends "res://tests/b3_rx3_lab_product_window.gd"
## Native additive witness. Args: out-dir 720|1080 ko|en 100|125|150 main|lab.
const Plates = preload("res://src/presentation/surface_visuals.gd")

func run() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size()!=5 or not TEST_SIZES.has(args[1]) or args[2] not in ["ko","en"] or args[3] not in ["100","125","150"] or args[4] not in ["main","lab"]:
		quit(2)
		return
	out = args[0]
	if DirAccess.make_dir_recursive_absolute(out)!=OK:
		quit(2)
		return
	var resolution: Vector2i = TEST_SIZES[args[1]]
	var location := "user://zt_rebuild/rx32_reading_%s_%d"%[args[4],Time.get_ticks_usec()]
	var prefs := TitlePreferences.defaults()
	prefs.language = args[2]
	prefs.font_size = roundi(float(args[3])*0.16)
	prefs.motion = false
	prefs.sound = false
	var lab: bool = args[4]=="lab"
	_plate_registry()
	if check(await configure_native_window(resolution),"native window for RX3.2 reading witness"):
		var ready := await _open_trade(location,prefs,lab)
		if ready:
			ready = check(host.counter_language==args[2] and host.reading_scale==args[3].to_int(),"requested font and locale on the actual host")
			if ready: ready = await _reading_route(resolution,lab)
		check(ready,"RX3.2 complete native reading and input route")
		if ready and lab:
			check(await _lab_service(resolution,location+"_service",prefs),"live lab repair terms, custody, repair and cold load")
	if is_instance_valid(title) and title==current_scene:
		title.get("_sound").shutdown_audio()
		await create_timer(0.25).timeout
		title.queue_free()
		await frames()
	await release_host()
	print("B3_RX32_PRODUCT_READING_WINDOW: ",checks," checks, ",failures," failures")
	Node.print_orphan_nodes()
	call_deferred("quit",0 if checks>0 and failures==0 else 1)

func _open_trade(location: String,prefs: Dictionary,lab: bool) -> bool:
	var fixture: RefCounted
	if lab:
		fixture = _lab_trade_fixture()
	else:
		var route := Play.trade_witness(TRADE_ITEM)
		if route.is_empty(): return false
		fixture = Play.fresh(route.source)
		if fixture==null or not fixture.restore(route.buy): return false
	if fixture==null or not TitlePreferences.write(Slots.preferences_path(location),prefs): return false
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
	return check(host is RXCounterHost and host.session.snapshot()==fixture.snapshot(),"actual persisted visit in its own production campaign")

func _reading_route(resolution: Vector2i,lab: bool) -> bool:
	if not await rx_press("rx_edit_price") or not await rx_press("rx_specimen"): return false
	var before: Dictionary = host.session.snapshot()
	if not await rx_apply_tool("wear_detail") or not await rx_press("rx_compare"): return false
	var observed: Dictionary = host.session.snapshot()
	if not check(observed.revision==before.revision+1 and observed.items==before.items and observed.wallets==before.wallets and observed.ledger==before.ledger,"tool input records only one observation"): return false
	var copy := ["rx_observed_label","rx_reference_label","rx_observation","rx_sample_condition"]
	var actions_here := ["rx_compare","rx_guess_tab","rx_inspect_close","rx_tool_wear_detail","rx_evidence_wear_detail","rx_reference_family","rx_grade_picker","rx_reference_next","rx_use_quote","rx_price_input","rx_clear_price"]
	var legible := _layout(copy,actions_here)
	var actual := _control("rx_observed_sample") as TextureRect
	var reference := _control("rx_reference_sample") as TextureRect
	legible = check(actual!=null and reference!=null and actual.texture!=null and reference.texture!=null
		and minf(actual.size.x,actual.size.y)>=192 and minf(reference.size.x,reference.size.y)>=192
		and not actual.get_global_rect().intersects(reference.get_global_rect())
		and not actual.get_global_rect().intersects(_control("rx_observed_label").get_global_rect()),
		"both real specimen plates have separate label and image space") and legible
	await capture("rx32_surface_pair",resolution)
	if not legible: return false
	var actual_texture := actual.texture
	if not await rx_press("rx_reference_next") or not await rx_apply_tool("wear_detail"): return false
	var reacquired := _control("rx_observed_sample") as TextureRect
	if not check(reacquired!=null and reacquired.texture==actual_texture and host.session.snapshot()==observed,"reference browsing and reopening remain read-only"): return false
	if not await rx_press("rx_guess_tab"): return false
	var notes_ok := _layout(["rx_private_exterior","rx_private_material"],["rx_judge_exterior_minimal","rx_judge_material_metal"])
	await capture("rx32_private_assessment",resolution)
	if not notes_ok: return false
	var judgment := _control("rx_judge_exterior_minimal")
	judgment.grab_focus()
	await counter_key(KEY_TAB)
	var focused := root.gui_get_focus_owner()
	if not check(is_instance_valid(focused) and focused!=judgment and _clip_to_view(focused).has_area(),"keyboard advances to a reachable control"): return false
	if not await rx_press("rx_use_quote") or not await rx_press("rx_make_offer"): return false
	if lab and visible_action("rx_accept_counter") and not await rx_press("rx_accept_counter"): return false
	if not visible_action("rx_settle_trade") or not await rx_press("rx_settle_trade") or not await click("alpha_ack_exit","OPEN_IDLE"): return false
	var acquired: Dictionary = host.session.snapshot()
	if not await click_navigation(host,"stockroom") or not await click_navigation(host,"stock_"+TRADE_ITEM): return false
	if not await click_navigation(host,"tab_storefront_grid") or not await click_navigation(host,"rx3_place_on_grid"): return false
	if not await click_navigation(host,"cell_0_0"): return false
	var slip := _control("inventory_property_reading")
	var initial := _layout(["inventory_location","inventory_custody","inventory_basis","inventory_viewing",
		"inventory_preview_action","inventory_preview_difference"],["confirm_work","discard_draft"])
	var destination := _control("inventory_destination")
	var ghost := destination.get_node_or_null("ItemArt") as Sprite2D if destination else null
	initial = check(slip!=null and host.draft.result.ok and host.session.snapshot()==acquired
		and ghost!=null and ghost.texture!=null and ghost.rotation==0.0,"live placement previews the selected article inside its footprint without a commit") and initial
	if slip:
		initial = check(not (slip is ScrollContainer) and _control("inventory_preview_scroll")==null,
			"ownership, origin, destination, basis and actions are present together without scrolling") and initial
	await capture("rx32_stock_preview",resolution)
	if not initial: return false
	if not await click_navigation(host,"discard_draft") or not check(host.selected==TRADE_ITEM and host.session.snapshot()==acquired,"cancel keeps selection and item state"): return false
	if not await click_navigation(host,"tab_storefront_grid") or not await click_navigation(host,"cell_0_0"): return false
	if not await click("confirm_work","OPEN_IDLE") or not await click_navigation(host,"close_drawer"): return false
	if not await click("alpha_close","CLOSE_SETTLE"): return false
	var closing := _layout(["rx_day_cash","rx_day_margin","rx_day_work","rx_day_stock"],[])
	await capture("rx32_close_receipt",resolution)
	return closing

func _control(id: String) -> Control:
	return host.find_child(id,true,false) as Control

func _clip_to_view(control: Control) -> Rect2:
	var area := root.get_visible_rect().intersection(control.get_global_rect())
	var ancestor := control.get_parent()
	while ancestor is Control:
		if ancestor.clip_contents or ancestor is ScrollContainer:
			area = area.intersection(ancestor.get_global_rect())
		ancestor = ancestor.get_parent()
	return area

func _layout(label_ids: Array, action_ids: Array) -> bool:
	var areas := {}
	var okay := true
	for id: String in label_ids+action_ids:
		var node := _control(id)
		if not check(node!=null and node.is_visible_in_tree(),"visible live node: "+id):
			okay = false
			continue
		var area := node.get_global_rect()
		var clip := _clip_to_view(node)
		print("RX32_READING ",id," rect=",area," clip=",clip," min=",node.get_combined_minimum_size())
		okay = check(clip.encloses(area),"viewport and parent clips enclose "+id) and okay
		for previous: String in areas:
			okay = check(not clip.intersects(areas[previous]),id+" clears "+previous) and okay
		areas[id] = clip
		if node is Label:
			okay = _typeset(node,node.text,node.size) and okay
			okay = check(node.get_visible_line_count()==node.get_line_count(),"all shaped label lines visible: "+id) and okay
		elif node is Button:
			var style := node.get_theme_stylebox("normal")
			var room: Vector2 = node.size-style.get_minimum_size()
			if node.icon!=null: room.x -= float(node.get_theme_constant("icon_max_width"))+node.get_theme_constant("h_separation")
			if node is OptionButton:
				var arrow := node.get_theme_icon("arrow")
				if arrow: room.x -= arrow.get_width()+node.get_theme_constant("arrow_margin")
			okay = _typeset(node,node.text,room) and okay
		if id in action_ids:
			okay = check(node.size.y>=44 and node.size.x>=44 and node.mouse_filter!=Control.MOUSE_FILTER_IGNORE,"usable hit rectangle: "+id) and okay
	return okay

func _typeset(node: Control,value: String,room: Vector2) -> bool:
	var points := node.get_theme_font_size("font_size")
	var font := node.get_theme_font("font")
	var paragraph := TextParagraph.new()
	paragraph.width = room.x
	paragraph.break_flags = TextServer.BREAK_MANDATORY
	if node is Label or (node is Button and node.autowrap_mode!=TextServer.AUTOWRAP_OFF):
		paragraph.break_flags |= TextServer.BREAK_WORD_BOUND | TextServer.BREAK_ADAPTIVE
	paragraph.add_string(value,font,points,host.counter_language)
	var okay := check(paragraph.get_size().y<=room.y+1.0 and points>=roundi(14.0*host.reading_scale/100.0),"actual wrapped font fits vertically: "+str(node.name))
	for line_index: int in range(paragraph.get_line_count()):
		okay = check(paragraph.get_line_width(line_index)<=room.x+1.0,"glyph line fits: "+str(node.name)) and okay
	if host.counter_language=="en":
		for index: int in range(value.length()):
			var code := value.unicode_at(index)
			if code>=0xAC00 and code<=0xD7A3:
				return check(false,"untranslated active text: "+str(node.name)+" "+value)
	return okay

func _plate_registry() -> void:
	var manifest: Variant = JSON.parse_string(FileAccess.get_file_as_string(Plates.RX32_BASE+"manifest.json"))
	if not check(manifest is Dictionary and manifest.get("assets",{}).size()==25,"RX3.2 surface art registry"): return
	for family: String in Plates.MATERIALS:
		for index: int in range(5):
			var key := family+("_base" if index==0 else "_wear_"+str(index))
			var entry: Dictionary = manifest.assets.get(key,{})
			var path := Plates.RX32_BASE+key+".png"
			check(entry.get("render_key")==key and FileAccess.get_sha256(path)==entry.get("sha256"),"asset bytes and render key: "+key)
		for grade: int in range(3):
			for variant: int in range(4):
				var sample := Plates.reference_sample(family,grade,variant)
				var texture := Plates.rx_texture(sample)
				check(texture!=null and texture.get_size()==Vector2(96,96),"rendered independent sample %s %d %d"%[family,grade,variant])
	check(Plates.rx_texture(Plates.observed([],"wear_detail",0))==null,"unobserved item supplies no surface image")
