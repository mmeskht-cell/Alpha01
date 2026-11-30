extends Control
## The default title owns no gameplay or checkpoint. The selected shop does.
const Slots = preload("res://src/content/b3_campaign_slots.gd")
const Preferences = preload("res://src/presentation/ui_preferences.gd")
const ThemeSource = preload("res://src/presentation/ui_theme.gd")
const Street = preload("res://src/presentation/menu_street.gd")
const Feedback = preload("res://src/presentation/commit_feedback.gd")
const Locale = preload("res://src/presentation/localization_service.gd")
const Shop = preload("res://scenes/app/b3_rx_shop.tscn")
const PixelArt = preload("res://src/presentation/b3_rx3_art.gd")
const RX3Layout = preload("res://src/presentation/b3_rx3_layout.gd")
# A separately mounted compatibility title can keep the historical counter.
@export var campaign_scene_override: PackedScene
var save_directory_override := ""
var _prefs: Dictionary
var _locale := Locale.new()
var _sound: Feedback
var _street: Control
var _backing: ColorRect
var _reading: ScrollContainer
var _column: VBoxContainer
var _title: Label
var _context_label: Label
var _actions: VBoxContainer
var _status: Label
var _slots: Array = []
var _page := "main"
var _leaving := false
var _localized := false

func _ready() -> void:
	if not ThemeSource.apply_to(self):
		return
	ThemeSource.apply_native(theme)
	_prefs = Preferences.read(Slots.preferences_path(_save_root()))
	if not FileAccess.file_exists(Slots.preferences_path(_save_root())):
		_prefs = Preferences.read("user://zt_rebuild/demo7/civilian_condition_v2/ui_preferences.json")
	_localized = _locale.initialize()
	if _localized: _locale.select_language(_prefs.language)
	AudioServer.set_bus_mute(0,not _prefs.sound)
	_sound = Feedback.new()
	_sound.configure_preferences(_prefs)
	add_child(_sound)
	_mount_backdrop()
	_backing = ColorRect.new()
	_backing.color = Color("#1b2022e3")
	_backing.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_backing)
	_reading = ScrollContainer.new()
	_reading.name = "title_reading"
	_reading.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_reading.follow_focus = true
	add_child(_reading)
	_column = VBoxContainer.new()
	_column.name = "title_column"
	_column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_column.add_theme_constant_override("separation",12)
	_reading.add_child(_column)
	_title = Label.new()
	_title.text = "EXIT NOT\nINCLUDED"
	_title.add_theme_color_override("font_color",Color("#e3d9c3"))
	_title.add_theme_color_override("font_shadow_color",Color("#171a1d"))
	_title.add_theme_constant_override("shadow_offset_x",2)
	_title.add_theme_constant_override("shadow_offset_y",3)
	_column.add_child(_title)
	var rule := ColorRect.new()
	rule.color = Color("#967754")
	rule.custom_minimum_size.y = 2
	rule.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_column.add_child(rule)
	_context_label = Label.new()
	_context_label.name = "menu_page_heading"
	_context_label.add_theme_color_override("font_color",Color("#e1c99f"))
	_column.add_child(_context_label)
	_actions = VBoxContainer.new()
	_actions.add_theme_constant_override("separation",4)
	_column.add_child(_actions)
	_status = Label.new()
	_status.name = "menu_status"
	_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_status.add_theme_color_override("font_color",Color("#e3d9c3"))
	_column.add_child(_status)
	resized.connect(_layout_title)
	_layout_title()
	_read_slots()
	_build("main")
	print("ZT_MAIN_MENU_READY")
	print("ZT_B3_CAMPAIGN_TITLE_READY")

func _mount_backdrop() -> void:
	if campaign_scene_override and campaign_scene_override.resource_path not in [
		Shop.resource_path,"res://scenes/app/b3_rx2_shop.tscn"]:
		_street = Street.new()
		_street.name = "street_background"
		add_child(_street)
		_street.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		_street.animated = _prefs.motion
		return
	var facade := TextureRect.new()
	facade.name = "rx3_title_shop"
	facade.texture = PixelArt.TITLE
	facade.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	facade.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	facade.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	facade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(facade)
	facade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

func _save_root() -> String:
	return Slots.ROOT if save_directory_override.is_empty() else save_directory_override

func _exit_tree() -> void:
	if _localized: _locale.shutdown()

func _layout_title() -> void:
	var available := RX3Layout.safe_content(self)
	var left := maxf(24.0,available.size.x*0.075)
	var top := maxf(24.0,available.size.y*0.070)
	var width := maxf(1.0,minf(clampf(available.size.x*0.39,390.0,590.0),available.size.x-left-24.0))
	var height := maxf(1.0,available.size.y-2.0*top)
	_reading.position = available.position+Vector2(left,top)
	_reading.size = Vector2(width,height)
	_backing.position = _reading.position-Vector2(18,12)
	_backing.size = _reading.size+Vector2(36,24)
	_title.add_theme_font_size_override("font_size",40 if size.y<670 else 52)

func _copy(ko: String,en: String) -> String:
	return en if _prefs.language=="en" else ko

func _label(key: String) -> String:
	return _locale.text("menu."+key) if _localized else key

func _button(id: String,label: String,action: Callable,disabled: bool=false,primary: bool=false) -> Button:
	var button := Button.new()
	button.name = id
	button.text = label
	button.alignment = HORIZONTAL_ALIGNMENT_LEFT
	button.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	button.custom_minimum_size = Vector2(44,48)
	button.add_theme_font_size_override("font_size",int(_prefs.font_size)+3)
	button.disabled = disabled
	button.pressed.connect(func()->void:
		if not _leaving: action.call())
	_actions.add_child(button)
	for state: String in ["normal","hover","pressed","disabled"]:
		var style := StyleBoxFlat.new()
		style.content_margin_left = 14
		style.content_margin_right = 14
		style.content_margin_top = 5
		style.content_margin_bottom = 5
		var fill := Color("#ccb185") if primary else Color("#302d27")
		style.bg_color = Color("#272725") if state=="disabled" else (fill.lightened(0.12) if state in ["hover","pressed"] else fill)
		style.border_color = Color("#997d57")
		style.border_width_bottom = 1
		button.add_theme_stylebox_override(state,style)
	if primary:
		for state: String in ["font_color","font_hover_color","font_pressed_color","font_focus_color"]:
			button.add_theme_color_override(state,Color("#2c241b"))
	button.add_theme_color_override("font_disabled_color",Color("#b9afa0"))
	return button

func _inspect_slot(index: int) -> Dictionary:
	return Slots.inspect(_save_root(),index)

func _read_slots() -> void:
	_slots.clear()
	for i: int in range(Slots.COUNT):
		_slots.append(_inspect_slot(i))

func _slot_with(status: String) -> int:
	var result := -1
	for i: int in range(_slots.size()):
		if _slots[i].status==status and (result<0 or int(_slots[i].stamp)>int(_slots[result].stamp)):
			result = i
	return result

func _build(page: String,focus_id: String = "") -> void:
	var focused := get_viewport().gui_get_focus_owner()
	if focus_id.is_empty() and page==_page and focused and _actions.is_ancestor_of(focused):
		focus_id = str(focused.name)
	if page!=_page: _reading.scroll_vertical = 0
	_page = page
	for child: Node in _actions.get_children():
		_actions.remove_child(child)
		child.queue_free()
	_status.text = ""
	_status.add_theme_font_size_override("font_size",int(_prefs.font_size))
	_context_label.visible = page!="main"
	_context_label.text = _label("load" if page=="load" else "settings")
	_context_label.add_theme_font_size_override("font_size",int(_prefs.font_size)+3)
	var first: Button
	match page:
		"load":
			for i: int in range(Slots.COUNT):
				var status: String = _slots[i].status
				var caption := _copy("손상된 저장","Damaged save") if status=="damaged" else _label("occupied" if status=="valid" else "empty")
				if status=="valid":
					caption = _copy("완료","Complete") if _slots[i].phase=="COMPLETE" else _copy("%d일차","Day %d")%int(_slots[i].day)
					if _slots[i].recovered: caption += _copy(" · 복구"," · Recovered")
				var row := _button("menu_slot_"+str(i+1),"%s %d · %s"%[_label("slot"),i+1,caption],_launch.bind(i,false),status!="valid")
				if first==null and not row.disabled: first = row
			var back := _button("menu_slot_back",_label("back"),_build.bind("main","menu_load"))
			if first==null: first = back
		"settings":
			first = _button("menu_language",_copy("언어 · 한국어","Language · English"),func()->void: _change_preference("language","ko" if _prefs.language=="en" else "en"))
			_button("menu_reading_scale",_copy("글자 크기 · ","Reading size · ")+str(roundi(int(_prefs.font_size)*6.25))+"%",func()->void:
				_change_preference("font_size",16 if _prefs.font_size==24 else int(_prefs.font_size)+4))
			_button("menu_sound",_copy("소리 · ","Sound · ")+(_copy("켜짐","On") if _prefs.sound else _copy("꺼짐","Off")),func()->void: _change_preference("sound",not _prefs.sound))
			_button("menu_motion",_copy("화면 움직임 · ","Motion · ")+(_copy("켜짐","On") if _prefs.motion else _copy("줄임","Reduced")),func()->void: _change_preference("motion",not _prefs.motion))
			_button("menu_settings_back",_label("back"),_build.bind("main","menu_settings"))
		_:
			var can_continue := _slot_with("valid")>=0
			var can_load := not _slots.all(func(slot: Dictionary)->bool: return slot.status=="empty")
			var new_game := _button("menu_new",_label("new"),func()->void: _choose_slot("empty"),false,not can_continue)
			var resume := _button("menu_continue",_label("continue"),func()->void: _choose_slot("valid"),not can_continue,can_continue)
			if not can_continue:
				resume.text += " · "+_copy("유효한 저장 없음","No valid save")
			# Damaged generations remain visible in Load.
			var load_game := _button("menu_load",_label("load"),_open_load,not can_load)
			if not can_load: load_game.text += " · "+_copy("빈 슬롯만 있음","All slots empty")
			_button("menu_settings",_label("settings"),_build.bind("settings"))
			_button("menu_quit",_label("quit"),_quit)
			first = resume if can_continue else new_game
	var previous := _actions.get_node_or_null(focus_id) as Button if not focus_id.is_empty() else null
	if previous and not previous.disabled: first = previous
	first.grab_focus()

func _open_load() -> void:
	_read_slots()
	_build("load")

func _change_preference(key: String,value: Variant) -> void:
	var updated := _prefs.duplicate(true)
	updated[key] = value
	if not Preferences.write(Slots.preferences_path(_save_root()),updated):
		_status.text = _copy("설정을 저장하지 못했습니다.","Settings could not be saved.")
		return
	_prefs = updated
	if _localized: _locale.select_language(_prefs.language)
	AudioServer.set_bus_mute(0,not _prefs.sound)
	_sound.set_sound(_prefs.sound)
	_sound.set_motion(_prefs.motion)
	if is_instance_valid(_street): _street.animated = _prefs.motion
	_build("settings")

func _choose_slot(status: String) -> void:
	_read_slots()
	var index := _slot_with(status)
	if index<0:
		_build("main")
		_status.text = _label("full" if status=="empty" else "no_save")
		return
	_launch(index,status=="empty")

func _launch(index: int,new_game: bool) -> void:
	if _leaving: return
	var expected := "empty" if new_game else "valid"
	if _inspect_slot(index).status!=expected:
		_read_slots()
		_build(_page)
		_status.text = _label("blocked")
		return
	_leaving = true
	_sound.remember_score_position()
	_sound.shutdown_audio()
	await get_tree().create_timer(0.25).timeout
	if not is_inside_tree(): return
	var shop := (campaign_scene_override if campaign_scene_override!=null else Shop).instantiate()
	shop.set("campaign_scene_override",campaign_scene_override)
	shop.set("save_directory_override",Slots.directory(_save_root(),index))
	shop.set("campaign_save_root",_save_root())
	shop.set("title_preferences",_prefs.duplicate(true))
	shop.set("launch_intent","new" if new_game else "load")
	get_tree().change_scene_to_node(shop)

func _quit() -> void:
	if _leaving: return
	_leaving = true
	_sound.shutdown_audio()
	await get_tree().create_timer(0.25).timeout
	if is_inside_tree(): get_tree().quit()

func _notification(what: int) -> void:
	if what==NOTIFICATION_WM_GO_BACK_REQUEST and not _leaving and _page!="main":
		_build.call_deferred("main","menu_settings" if _page=="settings" else "menu_load")

func _unhandled_input(event: InputEvent) -> void:
	if not _leaving and _page!="main" and event.is_action_pressed("ui_cancel"):
		_build("main","menu_settings" if _page=="settings" else "menu_load")
		get_viewport().set_input_as_handled()
