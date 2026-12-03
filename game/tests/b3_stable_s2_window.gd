extends "res://tests/b3_rx375_guide_foundation_window.gd"
## Args: out 720|1080 ko|en 100|125|150 checkout-sha game-tree.
## Existing product title, v5 campaign, deferred tool input and one failed trade save.

func run() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() != 6 or not TEST_SIZES.has(args[1]) or args[2] not in ["ko", "en"] or args[3] not in ["100", "125", "150"] or args[4].length() != 40 or args[5].length() != 40:
		quit(2)
		return
	out = args[0]
	if DirAccess.make_dir_recursive_absolute(out) != OK:
		quit(2)
		return
	var size: Vector2i = TEST_SIZES[args[1]]
	var prefs := TitlePreferences.defaults()
	prefs.language = args[2]
	prefs.font_size = roundi(float(args[3]) * 0.16)
	prefs.motion = false
	prefs.sound = false
	var location := "user://zt_rebuild/stable_s2_window_%d" % Time.get_ticks_usec()
	var passed := await configure_native_window(size)
	if passed:
		passed = await _open_deck_counter(location, prefs)
	if passed:
		passed = await _stale_tool_drop()
	if passed:
		passed = await _trade_save_retry(location)
	check(passed, "ST-01/02 product title, stale input, failed trade write and A/B recovery")
	if is_instance_valid(title) and title == current_scene:
		title.get("_sound").shutdown_audio()
		await create_timer(0.25).timeout
		title.queue_free()
		await frames()
	await release_host()
	var file := FileAccess.open(out.path_join("b3_stable_s2_window.json"), FileAccess.WRITE)
	if file == null:
		check(false, "record exact checkout and game tree")
	else:
		file.store_string(JSON.stringify({"checkout":args[4],"game_tree":args[5],
			"height":size.y,"language":args[2],"reading":args[3],"checks":checks,"failures":failures}, "\t")+"\n")
		file.close()
	print("B3_STABLE_S2_WINDOW: ",checks," checks, ",failures," failures")
	call_deferred("quit", 0 if passed and failures == 0 else 1)

func _stale_tool_drop() -> bool:
	if not await rx_press("rx_inspect"):
		return false
	var counter: Control = host.rx_counter
	var start: Dictionary = host.session.snapshot()
	var packet := {"rx_drag":"tool","scope":counter.get("_scope"),"revision":start.revision,
		"generation":counter.get("_drag_generation"),"slot":"wear_detail","choice":""}
	# Exercise the deferred landing race directly. Existing native routes still
	# exercise real physical tool drags and guide transfers.
	if not check(counter.call("_can_drop", Vector2.ZERO, packet, "tool"), "ST-02 current specimen and source accept tool"):
		return false
	counter.call("_receive_drop", Vector2.ZERO, packet, "tool")
	counter.call("_select_material", "paper")
	await frames()
	if not check(host.session.snapshot() == start and not counter.get("_view").observations.has("wear_detail")
		and not counter.call("_can_drop", Vector2.ZERO, packet, "tool"), "ST-02 same revision after redraw cannot execute the old tool request"):
		return false
	if not await rx_apply_tool("wear_detail"):
		return false
	if not check(host.session.snapshot().revision == start.revision + 1, "ST-02 a fresh actual tool applies exactly once"):
		return false
	return await rx_press("rx_inspect_close")

func _trade_save_retry(location: String) -> bool:
	var before: Dictionary = host.session.snapshot()
	var disk: RefCounted = host._repo
	var probe := SaveProbe.new()
	probe.backing = disk
	probe.refuse = true
	host._repo = probe
	var directory := Slots.directory(location, 0)
	var a_path := directory.path_join(Slots.KEY + ".a.json")
	var b_path := directory.path_join(Slots.KEY + ".b.json")
	var a_before := FileAccess.get_file_as_bytes(a_path)
	var b_before := FileAccess.get_file_as_bytes(b_path)
	var cues: Dictionary = host.sound.diagnostic_view()
	if not await rx_press("rx_settle_trade"):
		return false
	var settled: Dictionary = host.session.snapshot()
	var revision_ok: bool = settled.revision == before.revision + 1 and settled.ledger.size() == before.ledger.size() + 1
	if not check(revision_ok and settled.items.R001.owner_id == "player" and settled.items.R001.custodian_id == "player"
		and settled.wallets.player.VKC == before.wallets.player.VKC - int(settled.ledger.back().amounts.VKC)
		and probe.calls == 1 and host.pending_save and host._blocked
		and FileAccess.get_file_as_bytes(a_path) == a_before and FileAccess.get_file_as_bytes(b_path) == b_before
		and host.sound.diagnostic_view().presented == cues.presented,
		"ST-02 trade moves authority once, failed write preserves both generations and presents no success"):
		return false
	host._rx_intent("settle", {}, "visit_g01", "R001", int(before.revision))
	host._submit("alpha_ack_exit")
	if not check(host.session.snapshot() == settled and probe.calls == 1, "ST-02 stale settle and follow-on command blocked while save is pending"):
		return false
	probe.refuse = false
	if not await click_navigation(host, "retry_save"):
		return false
	if not check(probe.calls == 2 and not host.pending_save and not host._blocked
		and host.session.snapshot() == settled and host.sound.diagnostic_view().presented == cues.presented,
		"ST-02 retry persists existing revision without applying settlement or replaying a cue"):
		return false
	host._repo = disk
	var metadata := Slots.inspect(location, 0)
	if not check(metadata.status == "valid" and metadata.revision == settled.revision, "ST-01 title metadata selects persisted settlement"):
		return false
	if not await to_title() or not await wait_for_shop("menu_continue"):
		return false
	if not check(host.session.snapshot() == settled, "ST-01 cold v5 resume matches complete settled state"):
		return false
	if not await to_title():
		return false
	var latest_path := a_path if metadata.generation == "a" else b_path
	var truncated := FileAccess.open(latest_path, FileAccess.WRITE)
	if not check(truncated != null, "ST-01 open isolated test generation for truncation"):
		return false
	truncated.store_string("{truncated")
	truncated.close()
	var recovery := Slots.inspect(location, 0)
	if not check(recovery.status == "valid" and recovery.recovered and recovery.revision == before.revision
		and recovery.generation != metadata.generation, "ST-01 slot metadata selects exactly the previous valid generation"):
		return false
	if not await click_navigation(title, "menu_load") or not await wait_for_shop("menu_slot_1"):
		return false
	return check(host.session.snapshot() == before and FileAccess.get_file_as_string(latest_path) == "{truncated",
		"ST-01 title loads last valid snapshot while keeping damaged original bytes")
