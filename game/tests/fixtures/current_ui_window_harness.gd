extends "res://tests/fixtures/native_window_harness.gd"
## Shared native product witness: exact real pointer, capture, lifecycle and domain-facing navigation.
## Legacy F2/F5 migration routes use the same pointer contract until their remaining witnesses are replaced.
const ProductRepo = preload("res://src/persistence/save_repository.gd")
const CounterArt = preload("res://src/presentation/native_v23_art.gd")
var host: Control
var out: String

func _initialize() -> void:
	run.call_deferred()

func capture(name: String, expected: Vector2i) -> void:
	await frames()
	await RenderingServer.frame_post_draw
	var pixels: Image = root.get_texture().get_image()
	if not check(pixels != null and not pixels.is_empty(), "rendered viewport " + name):
		return
	check(pixels.get_size() == expected, "real pixel dimensions " + name)
	check(pixels.save_png(out.path_join(name + ".png")) == OK, "screenshot " + name)

func click(name: String, phase: String) -> bool:
	var button := host.find_child(name, true, false) as Button
	if not check(button != null and button.is_visible_in_tree() and not button.disabled, "action visible " + name):
		return false
	var point: Vector2 = button.get_global_transform_with_canvas() * (button.size * 0.5)
	if not check(root.get_visible_rect().has_point(point), "button inside visible viewport " + name):
		return false
	var before: int = int(host.session.snapshot().revision)
	for down: bool in [true, false]:
		var event := InputEventMouseButton.new()
		event.button_index = MOUSE_BUTTON_LEFT
		event.pressed = down
		event.button_mask = MOUSE_BUTTON_MASK_LEFT if down else 0
		event.position = point
		event.global_position = point
		root.push_input(event, true)
	await frames()
	if name == "intro_skip":
		return check(not host._intro and host.session.snapshot().revision == before, "skip intro without state effect")
	return check(host.session.snapshot().revision == before + 1 and host.session.snapshot().alpha_shop.phase == phase, "pointer advances " + name + " to " + phase)

## Navigation pointers do not issue a shop command or increment the revision.

func click_navigation(scene: Control, button_id: String) -> bool:
	var button := scene.find_child(button_id,true,false) as Button
	if not check(button != null and button.is_visible_in_tree() and not button.disabled,
			"navigation control visible " + button_id):
		return false
	var point: Vector2=button.get_global_transform_with_canvas() * (button.size * 0.5)
	if not check(root.get_visible_rect().has_point(point),
			"navigation pointer within 720p " + button_id):
		return false
	for down: bool in [true,false]:
		var event := InputEventMouseButton.new()
		event.button_index=MOUSE_BUTTON_LEFT
		event.pressed=down
		event.button_mask=MOUSE_BUTTON_MASK_LEFT if down else 0
		event.position=point
		event.global_position=point
		root.push_input(event,true)
	await frames()
	return true

func run() -> void:
	printerr("FAIL: shared harness is not a test entrypoint")
	quit(2)

func release_host() -> void:
	if not is_instance_valid(host):
		return
	if is_instance_valid(host.sound):
		host.sound.shutdown_audio()
		await create_timer(0.25).timeout
	if is_instance_valid(host):
		host.queue_free()
	await frames()

func finish() -> void:
	await release_host()
	print("B3_SPATIAL_WEEK_WINDOW: ", checks, " checks, ", failures, " failures")
	# All nested await continuations must unwind before SceneTree teardown.
	# Keep the CI leak detector strict: never suppress the engine warning.
	Node.print_orphan_nodes()
	call_deferred("quit", 0 if failures == 0 else 1)

func visible_action(id: String) -> bool:
	var action_node := host.find_child(id,true,false) as Control
	return action_node!=null and action_node.is_visible_in_tree()

func counter_key(key: Key) -> void:
	for pressed: bool in [true,false]:
		var event := InputEventKey.new()
		event.keycode = key
		event.pressed = pressed
		root.push_input(event,true)
	await frames()

func wait_for_counter_view() -> void:
	if not host.reduce_motion: await create_timer(0.30).timeout
	await frames()

func start_counter_appraisal(use_space: bool = false) -> bool:
	var before: Dictionary = host.session.snapshot()
	if use_space:
		await counter_key(KEY_SPACE)
	else:
		if not await click_navigation(host,"specimen"): return false
	await wait_for_counter_view()
	return (check(host.counter_view.is_visible_in_tree() and is_equal_approx(host.counter_view.pitch,1.0) and not host.scenery.is_visible_in_tree(),"physical tabletop fills the downward view")
		and check(host.zoom and not visible_action("offer") and host.session.snapshot()==before,"appraisal input changes the view only, with no offer control"))

func leave_counter_appraisal(use_key: bool = false) -> bool:
	var before: Dictionary = host.session.snapshot()
	if use_key:
		await counter_key(KEY_F)
	else:
		if not await click_navigation(host,"finish_appraisal"): return false
	await wait_for_counter_view()
	return (check(host.scenery.is_visible_in_tree() and not host.counter_view.is_visible_in_tree(),"raise head to the front room")
		and check(not host.zoom and visible_action("counter_offer") and host.session.snapshot()==before,"return to the same customer and specimen without an authority change"))

## Same protected 100 VKC fixture; actual native pointer controls only.

func configure_native_window(resolution: Vector2i) -> bool:
	root.mode = Window.MODE_WINDOWED
	root.borderless = true
	var screen: int = root.current_screen
	var origin: Vector2i = DisplayServer.screen_get_position(screen)
	var screen_size: Vector2i = DisplayServer.screen_get_size(screen)
	if not check(screen_size.x>=resolution.x and screen_size.y>=resolution.y,"physical screen fits requested resolution"): return false
	root.position = origin
	root.size = resolution
	root.position = origin
	for frame in range(12):
		await process_frame
		if root.size==resolution and root.position==origin: break
	await frames()
	print("W20_WINDOW requested=",resolution," size=",root.size," position=",root.position," screen_origin=",origin," screen_size=",screen_size," viewport=",root.get_visible_rect()," scale=",root.get_screen_transform())
	if not check(root.size==resolution,"actual native window resolution"): return false
	if not check(Rect2i(origin,screen_size).encloses(Rect2i(root.position,root.size)),"whole native client inside physical screen"): return false
	var visible: Rect2 = root.get_visible_rect()
	# Verify near each corner in the logical input coordinate space before
	# installing the host. Do not silently select a different drag endpoint.
	for fraction: Vector2 in [Vector2(0.05,0.05),Vector2(0.95,0.05),Vector2(0.05,0.95),Vector2(0.95,0.95)]:
		if not check(await sync_pointer(visible.position+visible.size*fraction),"native pointer reaches viewport corner"): return false
	return true

# Root Viewport native drop validation may read the display-server pointer,
# rather than the coordinates of a synthetic push_input event. Keep both
# positions in sync, and fail rather than bypass native hit testing.

func sync_pointer(point: Vector2) -> bool:
	root.warp_mouse(point)
	for frame in range(8):
		await process_frame
		if root.get_mouse_position().distance_to(point)<=2.0: return true
	print("W20_POINTER_MISMATCH requested=",point," actual=",root.get_mouse_position()," window=",root.position," size=",root.size," display_pointer=",DisplayServer.mouse_get_position()," viewport=",root.get_visible_rect())
	return false

func drag_between(source: Control,target: Control) -> bool:
	return await drag_with_result(source,target,true)

func drag_with_result(source: Control,target: Control,expected: bool) -> bool:
	if not check(is_instance_valid(source) and is_instance_valid(target),"drag endpoints exist"): return false
	if not check(source.is_visible_in_tree() and target.is_visible_in_tree(),"drag endpoints visible"): return false
	var start := source.get_global_transform_with_canvas()*(source.size*0.5)
	var end := target.get_global_transform_with_canvas()*(target.size*0.5)
	if not check(root.get_visible_rect().has_point(start) and root.get_visible_rect().has_point(end),"drag endpoints inside viewport"): return false
	if not check(await sync_pointer(start),"native pointer reaches drag source"): return false
	var begin := InputEventMouseMotion.new()
	begin.position=start
	begin.global_position=start
	root.push_input(begin,true)
	await frames()
	var hovered := root.gui_get_hovered_control()
	print("W20_DRAG_START source=",source.name," target=",target.name," start=",start," end=",end," hover=",str(hovered.get_path()) if is_instance_valid(hovered) else "none")
	var saw_drag := false
	var payload: Variant = null
	var prior := start
	for step in range(11):
		var point := start.lerp(end,float(step)/10)
		if not check(await sync_pointer(point),"native pointer matches drag motion"): return false
		var move := InputEventMouseMotion.new()
		move.position=point
		move.global_position=point
		move.relative=point-prior
		move.button_mask=0 if step==0 else MOUSE_BUTTON_MASK_LEFT
		root.push_input(move,true)
		if step==10:
			await process_frame
			var final_hover := root.gui_get_hovered_control()
			print("W20_DRAG_RELEASE requested=",point," actual=",root.get_mouse_position()," local=",target.get_local_mouse_position()," target_size=",target.size," hover=",str(final_hover.get_path()) if is_instance_valid(final_hover) else "none")
			if not check(Rect2(Vector2.ZERO,target.size).has_point(target.get_local_mouse_position()),"native release inside intended target"): return false
			if not check(root.gui_is_dragging(),"drag still active before native release"): return false
		if step==0 or step==10:
			var press := InputEventMouseButton.new()
			press.position=point
			press.global_position=point
			press.button_index=MOUSE_BUTTON_LEFT
			press.pressed=step==0
			press.button_mask=MOUSE_BUTTON_MASK_LEFT if step==0 else 0
			root.push_input(press,true)
		prior=point
		await process_frame
		if root.gui_is_dragging():
			saw_drag = true
			payload = root.gui_get_drag_data()
		if step==9:
			var over := root.gui_get_hovered_control()
			print("W20_DRAG_OVER dragging=",root.gui_is_dragging()," hover=",str(over.get_path()) if is_instance_valid(over) else "none"," payload=",payload," actual=",root.get_mouse_position()," target_local=",target.get_local_mouse_position())
	await frames()
	print("W20_DRAG_END started=",saw_drag," successful=",root.gui_is_drag_successful()," revision=",host.session.snapshot().revision)
	return check(saw_drag,"real GUI drag started") and check(root.gui_is_drag_successful()==expected,"real GUI drop accepted" if expected else "real GUI drop rejected")

func actions(steps: Array) -> bool:
	for step: Array in steps:
		if not await click(step[0],step[1]): return false
	return true

# The desk and stock views deliberately crop transparent margins. Validate the
# actual visible resource and its exact occupied bounds, not object identity alone.

func exact_model_face(shown: Texture2D, original: Texture2D) -> bool:
	if shown==null or original==null: return false
	var pixels := original.get_image()
	if pixels==null or pixels.is_empty(): return false
	var used := pixels.get_used_rect()
	if not used.has_area(): return false
	if used.size==pixels.get_size():
		return shown==original
	if not shown is AtlasTexture: return false
	var crop := shown as AtlasTexture
	return crop.atlas==original and crop.region==Rect2(used) and crop.margin==Rect2()

func phone_route(resolution: Vector2i,refund: bool) -> bool:
	var before: Dictionary = host.session.snapshot()
	if not await verify_fixed_settings(): return false
	if not await click_navigation(host,"phone"): return false
	var desk := host.find_child("r2_phone_workspace",true,false) as Control
	if not await click_navigation(host,"contact_G01"): return false
	if not await click_navigation(host,"terms_tool_search"): return false
	var confirm := host.find_child("phone_tool_search",true,false) as Control
	if not check(confirm!=null and root.get_visible_rect().encloses(confirm.get_global_rect()),"scaled phone confirmation fits the actual window"): return false
	await capture("r2_c4_terms_"+str(resolution.y),resolution)
	if not check(host.session.snapshot()==before and visible_action("pending_order_title") and not visible_action("order_payments_tool_search"),
		"phone terms show a pending slip and no payment receipt"): return false
	if not await verify_fixed_settings(): return false
	if not check(host.drawer=="phone" and host.phone_contact=="G01" and host.session.snapshot()==before
		and visible_action("phone_tool_search") and visible_action("pending_order_terms"),
		"reading preferences preserve the contact, unconfirmed terms and same revision"): return false
	if not await click_navigation(host,"cancel_call"): return false
	if not check(host.session.snapshot()==before and not visible_action("pending_order_title"),"closing pending slip creates no receipt"): return false
	if not await click_navigation(host,"terms_tool_search") or not await click("phone_tool_search","EVENING_WORK"): return false
	var paid: Dictionary = host.session.snapshot()
	var paid_line := host.find_child("order_payments_tool_search",true,false) as Label
	if not check(paid.wallets.player.VKC==before.wallets.player.VKC-10 and host.sound.diagnostic_view().last_cue=="settlement" and paid_line!=null and "10 VKC" in paid_line.text
		and not visible_action("pending_order_title"),"recorded 10 VKC advance replaces the confirmed draft"): return false
	if not check(desk!=null and desk==host.find_child("r2_phone_workspace",true,false),"retained phone desk across payment"): return false
	await capture("r2_c4_advance_"+str(resolution.y),resolution)
	if refund:
		if not await click_navigation(host,"terms_tool_search"): return false
		if not await click("phone_tool_search","EVENING_WORK"): return false
		paid_line = host.find_child("order_payments_tool_search",true,false) as Label
		if not check(host.session.snapshot().wallets.player.VKC==before.wallets.player.VKC and host.sound.diagnostic_view().last_cue=="settlement"
			and paid_line!=null and paid_line.text.count("10 VKC")==2,"actual 10 VKC refund is recorded separately from the advance"): return false
		await capture("r2_c4_refund_"+str(resolution.y),resolution)
	if not await click_navigation(host,"close_drawer"): return false
	return await verify_fixed_settings()

func verify_fixed_settings() -> bool:
	var before: Dictionary = host.session.snapshot()
	if not await click_navigation(host,"preferences"): return false
	if not check(not visible_action("font_100") and not visible_action("font_125") and not visible_action("font_150"),"reading scale controls retired"): return false
	if not await click_navigation(host,"close_drawer"): return false
	return check(host.reading_scale==100 and host.session.snapshot()==before,"fixed typography and settings navigation preserve authority")

func next_morning() -> bool:
	return await actions([["alpha_close","CLOSE_SETTLE"],["alpha_settle","EVENING_WORK"],["alpha_next_day","NEXT_DAY"],["alpha_prepare_day","DAY_PREP"],["alpha_open","OPEN_IDLE"]])

func serve_until(visit_id: String) -> bool:
	for index in range(10):
		if not check(int(host.session.alpha_view().remaining)>0,"authored fixture still has a visit before "+visit_id):
			print("R2_PRODUCT_PLAN_DIAGNOSTIC day=",host.session.alpha_view().day," target=",visit_id," plan=",host.session.snapshot().alpha_shop.random_visits.plan)
			return false
		if not await actions([["alpha_next_customer","CUSTOMER_ENTER"],["alpha_ack_entry","CUSTOMER_ACTIVE"]]): return false
		var live: Dictionary = host.session.alpha_view()
		if live.active.id==visit_id: return true
		# Marcus requires an explicit contract decision before departure.
		# Use the same real decline control as the existing product route.
		if live.active.id=="alpha_marcus_intro" and live.contracts.get("rad1_first",{}).get("can_accept",false):
			if not await click("alpha_contract_decline","CUSTOMER_ACTIVE"): return false
		print("R2_VISIT_PASS day=",live.day," visit=",live.active.id," target=",visit_id)
		if not await actions([["alpha_finish_customer","CUSTOMER_EXIT"],["alpha_ack_exit","OPEN_IDLE"]]): return false
	return check(false,"fixture visit reached")

func reveal_action(id: String) -> void:
	var target := host.find_child(id,true,false) as Control
	if not target: return
	var ancestor := target.get_parent()
	while ancestor and not ancestor is ScrollContainer:
		ancestor = ancestor.get_parent()
	if ancestor is ScrollContainer:
		ancestor.ensure_control_visible(target)
		await frames()
