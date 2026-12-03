extends "res://tests/b3_rx375_guide_foundation_window.gd"
## Args: out 720|1080 ko|en 100 (fixed) checkout-sha game-tree normal|reduced.
## Same native title and fixed-seed storage probe for each isolated sample.
const StableWitness = preload("res://tests/fixtures/b3_stable_witness.gd")
const PROFILE_SEED := 105
const ROUNDS := 5
var _profile_samples: Array[float] = []
var _profile_segments := {}
var _profile_start := 0
var _previous_frame := 0
var _profile_peak := {}

func run() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size()!=7 or not TEST_SIZES.has(args[1]) or args[2] not in ["ko","en"] or args[3] not in ["100"] or args[4].length()!=40 or args[5].length()!=40 or args[6] not in ["normal","reduced"]:
		quit(2)
		return
	out = args[0]
	if DirAccess.make_dir_recursive_absolute(out)!=OK:
		quit(2)
		return
	var size: Vector2i = TEST_SIZES[args[1]]
	var prefs := TitlePreferences.defaults()
	prefs.language = args[2]
	prefs.motion = args[6]=="normal"
	prefs.sound = false
	var location := "user://zt_rebuild/stable_s3_profile_%d" % Time.get_ticks_usec()
	var passed := await configure_native_window(size)
	var specimen_reused := 0
	var storage := {}
	process_frame.connect(_profile_frame)
	if passed:
		_profile_begin()
		passed = await _open_deck_counter(location,prefs)
		_profile_end("new_game_to_counter")
	if passed:
		await frames()
		var counter: Control = host.rx_counter
		var specimen := counter.find_child("rx_specimen",true,false) as Button
		var specimen_id := specimen.get_instance_id() if is_instance_valid(specimen) else 0
		var before: Dictionary = host.session.snapshot()
		_profile_begin()
		for round_index: int in ROUNDS:
			var generation := int(counter.get("_drag_generation"))
			if not await _guide_round():
				passed = false
				break
			var next := counter.find_child("rx_specimen",true,false) as Button
			if is_instance_valid(next) and next.get_instance_id()==specimen_id:
				specimen_reused += 1
			if not check(int(counter.get("_drag_generation"))>generation and host.session.snapshot()==before,
					"read-only guide and gaze round invalidates previous drops: %d" % round_index):
				passed = false
				break
		_profile_end("guide_gaze_rounds")
	if passed:
		await reveal_action("alpha_finish_customer")
		_profile_begin()
		passed = await actions([["alpha_finish_customer","CUSTOMER_EXIT"],["alpha_ack_exit","OPEN_IDLE"],
			["alpha_close","CLOSE_SETTLE"],["alpha_settle","EVENING_WORK"]])
		_profile_end("evening_entry")
	if passed:
		passed = await _profile_drawers()
	if passed:
		var before: Dictionary = host.session.snapshot()
		_profile_begin()
		passed = await to_title()
		_profile_end("return_title")
		if passed:
			_profile_begin()
			passed = await wait_for_shop("menu_continue")
			_profile_end("cold_continue")
			passed = check(passed and host.session.snapshot()==before,"cold Continue restores the evening snapshot")
	if passed:
		storage = _profile_storage(location.path_join("io"))
		passed = not storage.is_empty()
	check(passed,"complete native S3 route and fixed-seed storage sample")
	_profile_begin()
	if is_instance_valid(title) and title==current_scene:
		title.get("_sound").shutdown_audio()
		await create_timer(0.25).timeout
		title.queue_free()
		await frames()
	await release_host()
	await frames()
	_profile_end("release")
	process_frame.disconnect(_profile_frame)
	for segment: Dictionary in _profile_segments.values():
		check(segment.frames>0,"each recorded native segment has frame samples")
	Node.print_orphan_nodes()
	var details := {"height":size.y,"language":args[2],"reading":args[3],"motion":args[6],
		"engine":Engine.get_version_info(),"os":OS.get_name(),"renderer":RenderingServer.get_current_rendering_method(),
		"adapter":RenderingServer.get_video_adapter_name(),"vsync_mode":DisplayServer.window_get_vsync_mode(),
		"viewport":str(root.get_visible_rect().size),"rounds":ROUNDS,"specimen_reused_rounds":specimen_reused,
		"segments":_profile_segments,"storage":storage,"checks":checks,"failures":failures}
	if not StableWitness.write(out.path_join("b3_stable_s3_profile.json"),args[4],args[5],details):
		check(false,"write performance witness for the exact checkout")
	print("B3_STABLE_S3_PROFILE: ",checks," checks, ",failures," failures")
	call_deferred("quit",0 if passed and checks>0 and failures==0 else 1)

func _guide_round() -> bool:
	if not await rx_press("rx_inspect"):
		return false
	if not _layout([],["rx375_chapter_index","rx375_material_index","rx_reference_next","rx_inspect_close"]):
		return false
	return await rx_press("rx_reference_next") and await rx_press("rx_inspect_close")

func _profile_drawers() -> bool:
	for drawer: String in ["ledger","preferences"]:
		_profile_begin()
		var opened := true
		for _round_index: int in ROUNDS:
			if not await click_navigation(host,drawer) or not await click_navigation(host,"close_drawer"):
				opened = false
				break
			await frames()
		_profile_end(drawer+"_rounds")
		if not opened:
			return false
	return true

func _profile_storage(location: String) -> Dictionary:
	var source := MainSource.content(PROFILE_SEED,MainSource.GUIDE_DECK_VERSION)
	var session := Play.fresh(source)
	var cold := Play.fresh(source)
	if not check(session!=null and cold!=null and Play.go(session,"alpha_open"),"prepare one fixed v5 storage sample"):
		return {}
	var disk := ProductRepo.new(location)
	var started := Time.get_ticks_usec()
	var saved: Dictionary = disk.save_session(session,Slots.KEY)
	var save_ms := (Time.get_ticks_usec()-started)/1000.0
	started = Time.get_ticks_usec()
	var loaded: Dictionary = disk.load_session(cold,Slots.KEY)
	var load_ms := (Time.get_ticks_usec()-started)/1000.0
	started = Time.get_ticks_usec()
	var capacity: Dictionary = session.save_capacity_view()
	var capacity_ms := (Time.get_ticks_usec()-started)/1000.0
	if not check(saved.get("ok",false) and loaded.get("ok",false) and session.snapshot()==cold.snapshot()
			and capacity.fits,"profile fixture saves and cold loads exactly within the existing byte limit"):
		return {}
	return {"seed":PROFILE_SEED,"revision":session.snapshot().revision,"save_ms":save_ms,"load_ms":load_ms,
		"capacity_ms":capacity_ms,"capacity":capacity}

func _profile_counters() -> Dictionary:
	return {"nodes":Performance.get_monitor(Performance.OBJECT_NODE_COUNT),
		"orphans":Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT),
		"resources":Performance.get_monitor(Performance.OBJECT_RESOURCE_COUNT),
		"static_bytes":Performance.get_monitor(Performance.MEMORY_STATIC)}

func _profile_begin() -> void:
	_profile_samples.clear()
	_profile_start = Time.get_ticks_usec()
	_previous_frame = _profile_start
	_profile_peak = _profile_counters()

func _profile_frame() -> void:
	if _profile_start==0:
		return
	var now := Time.get_ticks_usec()
	_profile_samples.append((now-_previous_frame)/1000.0)
	_previous_frame = now
	var counters := _profile_counters()
	for metric: String in counters:
		_profile_peak[metric] = maxf(_profile_peak[metric],counters[metric])

func _profile_end(segment: String) -> void:
	var elapsed := (Time.get_ticks_usec()-_profile_start)/1000.0
	_profile_start = 0
	_profile_samples.sort()
	_profile_segments[segment] = {"elapsed_ms":elapsed,"frames":_profile_samples.size(),
		"p50_ms":_percentile(0.5),"p95_ms":_percentile(0.95),"p99_ms":_percentile(0.99),
		"max_ms":_profile_samples.back() if not _profile_samples.is_empty() else 0.0,
		"peak":_profile_peak,"end":_profile_counters()}

func _percentile(share: float) -> float:
	if _profile_samples.is_empty():
		return 0.0
	return _profile_samples[ceili(share*_profile_samples.size())-1]
