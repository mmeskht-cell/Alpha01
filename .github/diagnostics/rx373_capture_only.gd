extends "res://tests/b3_rx373_document_window.gd"
# Capture-only route: no F01–F09, fixed, authority, turnover or matrix run.
func run() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size()!=1: quit(2); return
	out = args[0]
	DirAccess.make_dir_recursive_absolute(out)
	var size := Vector2i(1280,720)
	var preferences := TitlePreferences.defaults()
	preferences.language = "ko"
	preferences.font_size = 16
	preferences.motion = true
	preferences.sound = false
	var location := "user://zt_rebuild/rx373_capture_%d"%Time.get_ticks_usec()
	if await configure_native_window(size) and await _open_deck_counter(location,preferences):
		await _capture_route(size)
	await release_host()
	if is_instance_valid(title) and title==current_scene:
		title.get("_sound").shutdown_audio()
		await create_timer(0.25).timeout
		title.queue_free()
		await frames()
	quit(0)

func _capture_route(size: Vector2i) -> void:
	await capture("00_counter",size)
	if not await rx_press("rx_inspect"): return
	await create_timer(0.32).timeout
	await rx_apply_tool("wear_detail")
	await capture("01_guide_folder",size)
	var source := _control("rx371_surface_exterior")
	var target := _control("rx371_deposit")
	if source==null or target==null: return
	await rx_press("rx371_turn_grade")
	source = _control("rx371_surface_exterior")
	target = _control("rx371_deposit")
	var start := _point(source)
	if not await _pointer(start): return
	_left(start,true)
	for step in range(1,9):
		if not await _pointer(start+Vector2(8*step,step),MOUSE_BUTTON_MASK_LEFT): return
	await capture("02_drag_extract",size)
	if not await _pointer(_point(target),MOUSE_BUTTON_MASK_LEFT): return
	_left(_point(target),false)
	await frames()
	await capture("03_filed",size)
	if not await rx_press("rx371_turn_material"): return
	await drag_between(_control("rx371_surface_material"),_control("rx371_deposit"))
	if not await rx_press("rx371_chapter_next"): return
	var search := _control("rx371_model_search") as LineEdit
	if search==null: return
	search.text = "portable_radio"
	if not await rx_press("rx371_find_model"): return
	await drag_between(_control("rx371_model_plate"),_control("rx371_deposit"))
	if not await rx_press("rx371_chapter_next"): return
	await drag_between(_control("rx371_supported_plate"),_control("rx371_deposit"))
	await _pointer(Vector2(480,625))
	await create_timer(0.25).timeout
	await capture("04_folder_full",size)
	if not await rx_press("rx_inspect_close"): return
	await create_timer(0.35).timeout
	await _pointer(Vector2(480,625))
	await create_timer(0.25).timeout
	await capture("05_counter_deck",size)
	var card := _control("rx371_deck_hypothesis_exterior")
	if card==null: return
	await _pointer(_point(card))
	await create_timer(0.25).timeout
	await capture("06_hover_detail",size)
	await drag_between(card,_control("rx371_customer_target"))
	await capture("07_presented_document",size)
	await create_timer(0.3).timeout
	await capture("08_speech",size)
	await create_timer(1.6).timeout
	await capture("09_price_and_reply",size)
