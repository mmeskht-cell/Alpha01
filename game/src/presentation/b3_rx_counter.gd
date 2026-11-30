extends Control
## Presentation only. The host supplies public facts and accepts visit-scoped
## intents. All unsubmitted work lives here, across guide/settings/stock views.
signal intent(kind: String, payload: Dictionary, visit: String, item: String, revision: int)
signal workspace_requested(workspace: String)
signal reference_opened
signal model_requested(definition: String)

const Surface = preload("res://src/presentation/surface_visuals.gd")
const MAX_PRICE_DIGITS := 8
const Art = preload("res://src/presentation/b3_rx3_art.gd")
const Paper = preload("res://src/presentation/b3_paper_prop.gd")
const PAPER_INK := Color("#332e27")
const Layout = preload("res://src/presentation/b3_rx3_layout.gd")
const STAGE := Layout.STAGE

var _view: Dictionary
var _scope := ""
var _inspecting := false
var _guide := false
var _slot := ""
var _opening_scroll := true
var _back_face := false
var _material := "metal"
var _model_id := ""
var _model_sheet: Dictionary
var _estimates: Dictionary = {}
var _history_filter := ""
var _variant := 0
var _reference_grade := 1
var _detail := ""
var _price := ""
var _price_field: LineEdit
var _send: Button
var _funds: Label
var _notice_label: Label
var _dialogue_desk: ScrollContainer
var _tabs: HBoxContainer
var _casework: VBoxContainer
var _case_detail: ScrollContainer
var _case_actions: VBoxContainer
var _terms := false
var _request_page := 0
var _response_page := 0
var _status: VBoxContainer
var _decisions: VBoxContainer
var _slip_backing: Control
var _book_backing: Panel
var _lens_nav: HBoxContainer
var _plates: VBoxContainer
var _evidence: VBoxContainer
var _tools: HBoxContainer
var _variants: HBoxContainer
var _shelf_options: VBoxContainer
var _lens: ScrollContainer
var _inspection: VBoxContainer
var _dialogue: VBoxContainer
var _offer: VBoxContainer
var _article: VBoxContainer
var _shelf: HBoxContainer
var article_image: TextureRect
var sample_image: TextureRect

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_frame(Rect2(815,65,431,128),"#262d2c","#777363")
	_slip_backing = _slip_board()
	_dialogue_desk = _reading(Rect2(831,73,401,120))
	_dialogue = _pages(_dialogue_desk)
	_tabs = HBoxContainer.new()
	_fit(_tabs,Rect2(831,198,401,46))
	_offer = _box(Rect2(831,253,401,263),5)
	_case_detail = _reading(Rect2(831,250,401,162))
	_casework = _pages(_case_detail)
	_case_actions = _box(Rect2(831,418,401,101),4)
	_status = _box(Rect2(831,522,401,64),3)
	_decisions = _box(Rect2(831,586,401,105),4)
	_book_backing = _frame(Rect2(25,70,452,576),"#2c3533","#85836d")
	_lens_nav = HBoxContainer.new()
	_fit(_lens_nav,Rect2(37,82,428,47))
	_plates = _box(Rect2(37,136,428,256),4)
	_variants = HBoxContainer.new()
	_fit(_variants,Rect2(37,394,428,48))
	_evidence = _box(Rect2(37,446,428,50),4)
	_lens = _reading(Rect2(37,501,428,132))
	_inspection = _pages(_lens)
	_article = _box(Rect2(485,421,321,144),4)
	_tools = HBoxContainer.new()
	_fit(_tools,Rect2(485,572,321,58))
	_shelf_options = _box(Rect2(491,369,308,49))
	_shelf = HBoxContainer.new()
	_fit(_shelf,Rect2(33,650,436,51))

func _fit(node: Control, area: Rect2) -> void:
	add_child(node)
	node.set_anchor(SIDE_LEFT,area.position.x/STAGE.x,true)
	node.set_anchor(SIDE_TOP,area.position.y/STAGE.y,true)
	node.set_anchor(SIDE_RIGHT,area.end.x/STAGE.x,true)
	node.set_anchor(SIDE_BOTTOM,area.end.y/STAGE.y,true)
	for side in [SIDE_LEFT,SIDE_TOP,SIDE_RIGHT,SIDE_BOTTOM]:
		node.set_offset(side,0.0)
	node.mouse_filter = Control.MOUSE_FILTER_IGNORE

func _box(area: Rect2, space: int=6) -> VBoxContainer:
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation",space)
	_fit(box,area)
	return box

func _frame(area: Rect2, fill: String, edge: String) -> Panel:
	var frame := Panel.new()
	var style := StyleBoxFlat.new()
	style.bg_color = Color(fill)
	style.border_color = Color(edge)
	style.set_border_width_all(2)
	style.shadow_size = 4
	style.shadow_color = Color("#171c20d9")
	frame.add_theme_stylebox_override("panel",style)
	_fit(frame,area)
	return frame

func _slip_board() -> Control:
	var sheet := Paper.new()
	sheet.name = "rx3_live_receipt"
	sheet.form = "receipt"
	_fit(sheet,Rect2(811,192,440,510))
	return sheet

func _on_slip(node: Control) -> bool:
	for column: Control in [_tabs,_offer,_casework,_case_actions,_status,_decisions]:
		if column==node or column.is_ancestor_of(node): return true
	return false

func bind(view: Dictionary) -> void:
	var scope := str([view.visit,view.item,view.get("direction",""),view.get("currency","")])
	if scope!=_scope:
		_scope = scope
		_inspecting = false
		_guide = false
		_detail = ""
		_back_face = false
		_slot = ""
		_terms = false
		_request_page = 0
		_response_page = 0
		var quote: Dictionary = view.quote
		_price = str(quote.amount) if not quote.is_empty() and quote.currency==view.currency else ""
		_model_id = ""
		_model_sheet = {}
		_estimates.clear()
		_opening_scroll = true
	if _view.get("language",view.language)!=view.language:
		_model_id = ""
		_model_sheet = {}
	_view = view
	_draw()

func show_model(info: Dictionary) -> void:
	_model_sheet = info
	_draw()

func take_back() -> bool:
	if _terms and not str(_view.direction).is_empty():
		_terms = false
	elif not _detail.is_empty():
		_detail = ""
	elif _guide:
		_guide = false
	elif _inspecting:
		_inspecting = false
	elif not _price.is_empty() and _view.get("accepted",{}).is_empty():
		_price = ""
	else:
		return false
	_draw()
	return true

func _copy(ko: String,en: String) -> String:
	return en if _view.language=="en" else ko

func _points(base: int) -> int:
	return roundi(base*float(_view.reading_scale)/100.0)

func _reading(area: Rect2) -> ScrollContainer:
	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.follow_focus = true
	_fit(scroll,area)
	scroll.mouse_filter = Control.MOUSE_FILTER_PASS
	return scroll

func _pages(parent: ScrollContainer) -> VBoxContainer:
	var box := VBoxContainer.new()
	box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	box.add_theme_constant_override("separation",8)
	parent.add_child(box)
	return box

func _clear(box: Control) -> void:
	for child in box.get_children():
		box.remove_child(child)
		child.queue_free()

func _draw() -> void:
	var starts_visit := _opening_scroll
	var dialogue_scroll := 0 if starts_visit else _dialogue_desk.scroll_vertical
	var lens_scroll := 0 if starts_visit else _lens.scroll_vertical
	var case_scroll := 0 if starts_visit else _case_detail.scroll_vertical
	_opening_scroll = false
	var focused := get_viewport().gui_get_focus_owner()
	var focus_id := str(focused.name) if not starts_visit and focused and is_ancestor_of(focused) else ""
	var caret := (focused as LineEdit).caret_column if focused is LineEdit else 0
	for box: Control in [_article,_inspection,_dialogue,_offer,_shelf,_tabs,_casework,_case_actions,
		_status,_decisions,_lens_nav,_plates,_variants,_evidence,_tools,_shelf_options]:
		_clear(box)
	article_image = null
	sample_image = null
	_send = null
	_funds = null
	_notice_label = null
	_price_field = null
	var working := _inspecting and not _terms and not str(_view.item).is_empty()
	for layer: Control in [_book_backing,_lens,_lens_nav,_plates,_variants,_evidence,_tools]:
		layer.visible = working
	_draw_article()
	if working: _draw_inspection()
	_draw_slip()
	for link: Dictionary in _view.links:
		var handle := _button(_shelf,str(link.node),str(link.caption),_request_workspace.bind(str(link.id)))
		var icon: Texture2D = link.get("icon")
		if icon: _tool_icon(handle,icon)
	_dialogue_desk.set_deferred("scroll_vertical",dialogue_scroll)
	_lens.set_deferred("scroll_vertical",lens_scroll)
	_case_detail.set_deferred("scroll_vertical",case_scroll)
	if not focus_id.is_empty():
		var replacement := find_child(focus_id,true,false) as Control
		if replacement and replacement.is_visible_in_tree() and not (replacement is Button and replacement.disabled):
			replacement.grab_focus()
			if replacement is LineEdit: replacement.caret_column = mini(caret,replacement.text.length())

func _tool_icon(button: Button, icon: Texture2D) -> void:
	button.icon = icon
	button.expand_icon = true
	button.add_theme_constant_override("icon_max_width",32)
	button.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST

func _request_workspace(workspace: String) -> void:
	workspace_requested.emit(workspace)

func _label(parent: Control, id: String, caption: String, points: int=15, accent: bool=false) -> Label:
	var label := Label.new()
	label.name = id
	label.text = caption
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.add_theme_font_size_override("font_size",_points(points))
	var color := Color("#f4d8a4") if accent else Color("#e5d5bd")
	if _on_slip(parent): color = PAPER_INK
	label.add_theme_color_override("font_color",color)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	parent.add_child(label)
	return label

func _button(parent: Control, id: String, caption: String, callback: Callable) -> Button:
	var button := Button.new()
	button.name = id
	button.text = caption
	button.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	button.custom_minimum_size.y = 48
	button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	button.add_theme_font_size_override("font_size",_points(15))
	button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	button.pressed.connect(callback)
	parent.add_child(button)
	if _on_slip(parent):
		Paper.ink_action(button)
		var focus := StyleBoxFlat.new()
		focus.bg_color = Color.TRANSPARENT
		focus.border_color = Color("#635c49")
		focus.set_border_width_all(2)
		button.add_theme_stylebox_override("focus",focus)
	return button

func _row(parent: Control) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation",6)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(row)
	return row

func _texture(parent: Control, image: Texture2D, height: float) -> TextureRect:
	var art := TextureRect.new()
	art.texture = image
	art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	art.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	art.custom_minimum_size.y = height
	art.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	art.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(art)
	return art

func _draw_article() -> void:
	var requests: Array = _view.requests
	var show_request: bool = not requests.is_empty() and (_terms or not bool(_view.get("inspectable",false)))
	var request: Dictionary = requests[clampi(_request_page,0,requests.size()-1)] if show_request else {}
	var art: Texture2D = _view.get("article_back") if _back_face else _view.get("article")
	if show_request:
		if request.get("id")!="rx_pledge_terms": art = request.get("article")
		var nameplate := str(request.get("name",""))
		if art:
			article_image = _texture(_article,art,136)
			article_image.name = "request_handover_article"
		if not nameplate.is_empty(): _label(_article,"rx_article_name",nameplate,16,true)
		return
	if str(_view.item).is_empty() or not _view.get("inspectable",false): return
	var caption := _copy("물품 살펴보기","Inspect item")
	var item := _button(_article,"rx_specimen","",_touch_article)
	item.custom_minimum_size.y = 136
	item.flat = true
	item.tooltip_text = caption
	article_image = _texture(item,art,0)
	article_image.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	if art==null: item.text = _copy("물품 이미지 준비 중","Item image unavailable")
	item.set_drag_forwarding(Callable(),_can_drop.bind("tool"),_receive_drop.bind("tool"))
	if not _inspecting:
		var lens_button := _button(_article,"rx_inspect",caption,_toggle_inspection)
		_tool_icon(lens_button,Art.LENS)

func _touch_article() -> void:
	if _inspecting:
		var active := find_child("rx_tool_choose",true,false) as OptionButton
		if is_instance_valid(active) and active.is_visible_in_tree():
			var slots: Array = active.get_meta("slot_ids")
			_inspect(str(slots[active.selected]))
	else:
		_toggle_inspection()

func _toggle_inspection() -> void:
	_inspecting = not _inspecting
	if not _inspecting:
		_guide = false
		_detail = ""
	_draw()

func _first_tool() -> String:
	for slot: String in ["wear_detail","material_detail","display_damage_detail"]:
		if _tool_on_face(slot): return slot
	for tool: Dictionary in _view.tools:
		if tool.back==_back_face: return str(tool.slot)
	return ""

func _tool_on_face(slot: String) -> bool:
	for row: Dictionary in _view.tools:
		if row.slot==slot and row.back==_back_face: return true
	return false

func _draw_inspection() -> void:
	var compare := _button(_lens_nav,"rx_compare",_copy("도감 닫기","Close guide") if _guide else _copy("도감 대조","Compare guide"),_toggle_guide)
	_tool_icon(compare,Art.GUIDE)
	_button(_lens_nav,"rx_guess_tab",_copy("내 판단","My assessment"),_show_detail.bind("guess"))
	_button(_lens_nav,"rx_inspect_close",_copy("접기","Close"),_toggle_inspection)
	var observed: Dictionary = _view.observations.get(_slot,{})
	if _guide:
		_draw_comparison(observed)
	else:
		_draw_observation(_plates,observed,192)
	_draw_tool_tray()
	var selectors := _row(_inspection)
	_button(selectors,"rx_models_tab",_copy("모델 도감","Model guide"),_show_detail.bind("models"))
	_button(selectors,"rx_claim_tab",_copy("고객 주장","Claims"),_show_detail.bind("claims"))
	match _detail:
		"attachments":
			for slot: String in _view.observations:
				var fact: Dictionary = _view.observations[slot]
				if fact.selected:
					_button(_inspection,"rx_review_"+slot,str(fact.short_caption),_review_evidence.bind(slot))
		"models":
			for row: Dictionary in _view.reference_models:
				_label(_inspection,"rx_identified_model",_copy("확인한 모델 · ","Identified model · ")+str(row.name))
			_draw_model_index()
		"guess":
			var families := Surface.MATERIALS
			_draw_judgments(families,_material_names())
		"claims":
			if _view.get("consent",{}).has("kind"): _action(_inspection,_view.consent)
			if _view.has("consent_reply"): _label(_inspection,"rx_consent_reply",str(_view.consent_reply))
			for claim: Dictionary in _view.claims:
				_label(_inspection,"rx_claim",str(claim.caption))
				if claim.has("action"): _action(_inspection,claim.action)
			if _view.claims.is_empty() and not _view.has("consent") and not _view.has("consent_reply"):
				_label(_inspection,"rx_no_claim",_copy("기록된 주장이 없습니다.","No recorded claims."))

func _review_evidence(slot: String) -> void:
	for tool: Dictionary in _view.tools:
		if tool.slot==slot:
			_back_face = bool(tool.back)
			break
	_slot = slot
	_detail = ""
	_draw()

func _toggle_guide() -> void:
	_guide = not _guide
	if _guide: reference_opened.emit()
	_draw()

func _draw_tool_tray() -> void:
	var slots: Array = []
	var names: Array = []
	for row: Dictionary in _view.tools:
		if row.back!=_back_face: continue
		if not row.acquired and not _view.accepted.is_empty(): continue
		slots.append(str(row.slot))
		names.append(str(row.caption))
	if not slots.is_empty():
		var active := _slot if _slot in slots else _first_tool()
		if active not in slots: active = str(slots[0])
		var selected_slot := _picker(_tools,"rx_tool_choose",slots,names,active,func(value:String)->void:
			_slot = value
			_draw())
		selected_slot.set_meta("slot_ids",slots)
		selected_slot.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var tool := _button(_tools,"rx_tool_"+active,"",_inspect.bind(active))
		tool.tooltip_text = _copy("도구를 물건에 끌거나 눌러 적용","Drag to the article or press to use")
		_tool_icon(tool,Art.LENS)
		tool.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		tool.custom_minimum_size.x = 48
		tool.set_drag_forwarding(_drag_payload.bind("tool",active,tool),Callable(),Callable())
	if _view.get("article_back")!=null:
		_button(_tools,"rx_turn_item",_copy("앞면","Front") if _back_face else _copy("뒷면","Back"),func()->void:
			_back_face = not _back_face
			_slot = ""
			_draw())

func _material_names() -> Array:
	return Surface.MATERIAL_NAMES if _view.language=="ko" else ["Metal","Plastic","Paper","Fabric","Glass"]

func _draw_observation(parent: Control, observed: Dictionary, extent: float) -> void:
	if observed.is_empty():
		_label(parent,"rx_observe_hint",_copy("물건에 도구를 대보세요.","Apply a tool to the article."))
		return
	var slot := _slot
	if observed.get("texture")!=null:
		sample_image = _texture(parent,observed.texture,extent)
		sample_image.name = "rx_observed_sample"
	_label(parent,"rx_observation",str(observed.caption),14,true)
	if not _view.accepted.is_empty() or observed.get("reobserve",false): return
	var label := _copy("근거로 첨부","Attach evidence")
	if observed.get("selected",false): label = _copy("첨부된 근거 빼기","Remove attached evidence")
	if observed.get("public",false): label = _copy("공개한 근거","Shared evidence")
	var controls := _row(_evidence)
	var evidence := _button(controls,"rx_evidence_"+slot,label,_toggle_evidence.bind(slot))
	evidence.set_drag_forwarding(_drag_payload.bind("evidence",slot,evidence),Callable(),Callable())
	if observed.get("public",false):
		evidence.disabled = true
		if observed.has("retract"): _action(controls,observed.retract)
	elif observed.has("reaffirm"):
		_action(controls,observed.reaffirm)

func _draw_comparison(observed: Dictionary) -> void:
	var samples := _row(_plates)
	var live := VBoxContainer.new()
	live.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	samples.add_child(live)
	var print_column := VBoxContainer.new()
	print_column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	samples.add_child(print_column)
	_label(live,"rx_observed_label",_copy("실물 확대","Article detail"),15,true)
	_draw_observation(live,observed,192)
	_label(print_column,"rx_reference_label",_copy("도감 표본","Guide sample"),15,true)
	var sample := Surface.texture_for(Surface.reference_sample(_material,_reference_grade,_variant),Art.ROOT+"surfaces/",96)
	if sample!=null:
		var plate := _texture(print_column,sample,192)
		plate.name = "rx_reference_sample"
	else:
		_label(print_column,"rx_reference_missing",_copy("참고 표본이 없습니다.","No reference sample."))
	_label(print_column,"rx_sample_condition",_grades()[_reference_grade+1],14)
	var family := _picker(_variants,"rx_reference_family",Surface.MATERIALS,_material_names(),_material,func(value:String)->void:
		_material = value
		reference_opened.emit()
		_draw())
	family.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var grade := _picker(_variants,"rx_grade_picker",["0","1","2"],_grades().slice(1),str(_reference_grade),func(value:String)->void:
		_select_reference_grade(value.to_int()))
	grade.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_button(_variants,"rx_reference_next",_copy("다른 표본","Next sample"),func()->void:
		_variant = (_variant+1)%4
		reference_opened.emit()
		_draw())

func _select_reference_grade(grade: int) -> void:
	_reference_grade = grade
	_draw()

func _show_detail(detail: String) -> void:
	_detail = "" if _detail==detail else detail
	_draw()
	_scroll_detail.call_deferred()

func _scroll_detail() -> void:
	var first := find_child("rx_exterior" if _detail=="guess" else "rx_model_index",true,false) as Control
	if is_instance_valid(first) and _lens.is_ancestor_of(first):
		_lens.ensure_control_visible(first)

func _draw_judgments(families: Array,material_names: Array) -> void:
	var judgments: Dictionary = _view.judgments
	_label(_inspection,"rx_private_exterior",_copy("내 외관 판단","My wear assessment"),15,true)
	_picker(_inspection,"rx_exterior",["unknown","minimal","moderate","severe"],_grades(),str(judgments.get("exterior","unknown")),_hypothesis.bind("exterior"))
	_label(_inspection,"rx_private_material",_copy("내 재질 판단","My material assessment"),15,true)
	_picker(_inspection,"rx_material",["unknown"]+families,[_grades()[0]]+material_names,str(judgments.get("material","unknown")),_hypothesis.bind("material"))
	for guess: Dictionary in _view.hypotheses:
		var slot := str(guess.slot)
		_label(_inspection,"rx_private_"+slot,str(guess.caption),15,true)
		_picker(_inspection,"rx_guess_"+slot,["unknown","serviceable","inoperable"],[_grades()[0],_copy("작동","Works"),_copy("작동 이상","Faulty")],str(guess.judgment),_hypothesis.bind(slot))

func _draw_model_index() -> void:
	if _view.model_index.is_empty(): return
	var model_ids: Array = [""]
	var names: Array = [_copy("모델 도감 펼치기","Browse model guide")]
	for option: Dictionary in _view.model_index:
		model_ids.append(str(option.id))
		names.append(str(option.caption))
	var picker := _picker(_inspection,"rx_model_index",model_ids,names,_model_id,_choose_model)
	picker.set_meta("model_ids",model_ids)
	if _model_sheet.is_empty(): return
	_label(_inspection,"rx_model_reference",_copy("도감 참고 · ","Guide reference · ")+str(_model_sheet.name),15,true)
	if _model_sheet.texture!=null:
		_texture(_inspection,_model_sheet.texture,94)
	else:
		_label(_inspection,"rx_model_image_missing",_copy("참고 그림이 없습니다.","No reference image."))
	if not str(_model_sheet.description).is_empty(): _label(_inspection,"rx_model_description",str(_model_sheet.description))
	if _model_sheet.has("historical"):
		var conditions := ["","serviceable","inoperable","exterior_minimal","exterior_moderate","exterior_severe"]
		var filters := [_copy("전체 체결","All trades"),_copy("작동 확인","Observed working"),_copy("작동 이상","Observed fault"),
			_copy("외관 경미 판단","Judged light wear"),_copy("외관 보통 판단","Judged medium wear"),_copy("외관 심함 판단","Judged heavy wear")]
		_picker(_inspection,"rx_history_filter",conditions,filters,_history_filter,func(value:String)->void:
			_history_filter = value
			_draw())
		_label(_inspection,"rx_actual_samples",str(_model_sheet.historical.get(_history_filter,"")))
	if _view.get("rx2_estimate",false):
		var estimate := LineEdit.new()
		estimate.name = "rx_estimate_input"
		estimate.text = str(_estimates.get(_model_id,""))
		estimate.placeholder_text = _copy("내 추정가 · ","My estimate · ")+str(_view.currency)
		estimate.max_length = MAX_PRICE_DIGITS
		estimate.virtual_keyboard_type = LineEdit.KEYBOARD_TYPE_NUMBER
		estimate.custom_minimum_size.y = 48
		estimate.add_theme_font_size_override("font_size",_points(15))
		var model := _model_id
		estimate.text_changed.connect(func(value:String)->void: _estimates[model] = value)
		_inspection.add_child(estimate)

func _choose_model(value: String) -> void:
	_model_id = value
	_history_filter = ""
	if _model_id.is_empty():
		show_model({})
	else:
		reference_opened.emit()
		model_requested.emit(_model_id)

func _grades() -> Array:
	return [_copy("보류","Defer"),_copy("경미","Light"),_copy("보통","Medium"),_copy("심함","Heavy")]

func _picker(parent: Control,id: String,values: Array,names: Array,current: String,choose: Callable) -> OptionButton:
	var picker := OptionButton.new()
	picker.name = id
	picker.custom_minimum_size.y = 48
	picker.fit_to_longest_item = false
	picker.add_theme_font_size_override("font_size",_points(15))
	picker.get_popup().add_theme_font_size_override("font_size",_points(15))
	for i: int in range(values.size()):
		picker.add_item(names[i])
	picker.select(maxi(0,values.find(current)))
	picker.item_selected.connect(func(index:int)->void: choose.call(str(values[index])))
	parent.add_child(picker)
	return picker

func _draw_slip() -> void:
	var has_trade := not str(_view.get("direction","")).is_empty()
	var requests: Array = _view.requests
	var show_terms := not requests.is_empty() and (_terms or not has_trade)
	_slip_backing.visible = has_trade or not requests.is_empty() or not _view.actions.is_empty()
	_offer.visible = has_trade and not show_terms
	_case_detail.visible = show_terms
	_case_actions.visible = show_terms
	_label(_dialogue,"rx_speaker",str(_view.speaker),18,true)
	_label(_dialogue,"rx_dialogue",str(_view.dialogue),16)
	if has_trade and not requests.is_empty():
		var trade := _button(_tabs,"rx_trade_tab",_copy("가격 전표","Price slip"),_choose_terms.bind(false))
		var terms := _button(_tabs,"rx_terms_tab",_copy("요청 조건","Request terms"),_choose_terms.bind(true))
		trade.toggle_mode = true
		terms.toggle_mode = true
		trade.set_pressed_no_signal(not show_terms)
		terms.set_pressed_no_signal(show_terms)
	elif has_trade:
		var form := _row(_tabs)
		form.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var icon := _texture(form,Art.PAPER,42)
		icon.custom_minimum_size.x = 30
		icon.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		_label(form,"rx_slip_heading",_copy("가격 전표","Price slip"),18,true).vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_draw_shelf_options()
	if not str(_view.notice).is_empty():
		_notice_label = _label(_status,"rx_notice",str(_view.notice),14,true)
	if show_terms: _draw_request(requests)
	elif has_trade: _draw_offer()
	var actions := _row(_decisions)
	for entry: Dictionary in _view.actions:
		_action(actions,entry)

func _choose_terms(open: bool) -> void:
	_terms = open
	_draw()

func _draw_shelf_options() -> void:
	var shelf: Array = _view.get("rx2_shelf",[])
	if shelf.size()<=1: return
	var ids: Array = []
	var names: Array = []
	for option: Dictionary in shelf:
		ids.append(option.id)
		names.append(option.name)
	_picker(_shelf_options,"rx_shelf_choice",ids,names,str(_view.item),func(id:String)->void:
		if id!=_view.item: _emit("alpha_rx2_select_item",{"item_id":id}))

func _draw_request(requests: Array) -> void:
	_request_page = clampi(_request_page,0,requests.size()-1)
	var request: Dictionary = requests[_request_page]
	if requests.size()>1:
		_button(_tabs,"rx_request_page",_copy("다른 요청 %d/%d","Request %d/%d")%[_request_page+1,requests.size()],func()->void:
			_request_page = (_request_page+1)%requests.size()
			_response_page = 0
			_case_detail.scroll_vertical = 0
			_draw())
	_label(_casework,str(request.id),str(request.caption),16,true)
	var replies: Array = request.actions
	var pages := maxi(1,ceili(replies.size()/2.0))
	_response_page = clampi(_response_page,0,pages-1)
	for reply: Dictionary in replies.slice(_response_page*2,_response_page*2+2):
		_action(_case_actions,reply)
	if pages>1:
		_button(_status,"rx_request_actions",_copy("다른 응답 %d/%d","Responses %d/%d")%[_response_page+1,pages],func()->void:
			_response_page = (_response_page+1)%pages
			_draw())

func _draw_offer() -> void:
	var currency := str(_view.currency)
	var direction := _copy("매입","Buy") if _view.direction=="buy" else _copy("판매","Sell")
	_label(_offer,"rx_price_heading",direction+"  ·  "+currency,18,true)
	var exact: Dictionary = _view.quote
	if not exact.is_empty():
		var source := _copy("손님 호가","Customer quote") if exact.get("reference_source")=="customer_at_counter" else _copy("매대 가격표","Shelf price")
		var quote_text := "%s  ·  %d %s"%[source,exact.amount,exact.currency]
		if _view.accepted.is_empty():
			_button(_offer,"rx_use_quote",quote_text,func()->void: _set_price(str(exact.amount)))
		else:
			_label(_offer,"rx_public_quote",quote_text,15)
	var accepted: Dictionary = _view.accepted
	if not accepted.is_empty():
		_label(_offer,"rx_agreed_price",_copy("합의가  %d %s · 확정 전","Agreed  %d %s · Unsettled")%[accepted.amount,accepted.currency],16,true)
		_primary(_decisions,"rx_settle_trade",_copy("이 값에 거래하기","Settle this trade"),_emit.bind("settle",{}))
		return
	var last: Dictionary = _view.last_offer
	if last.get("response")=="countered":
		_label(_offer,"rx_offer_status",_copy("손님의 역제안 · %d %s","Customer counter · %d %s")%[last.counter_amount,last.currency],15,true)
		_button(_offer,"rx_accept_counter",_copy("이 역제안 받기","Accept counteroffer"),
			_emit.bind("alpha_rx2_accept_counter",{"offer_action_id":last.offer_action_id}))
	elif not last.is_empty():
		var response := _copy("거절","Declined") if last.response=="declined" else _copy("제안","Offered")
		_label(_offer,"rx_offer_status","%d %s  ·  %s"%[last.amount,last.currency,response],15,true)
	var entry := _row(_offer)
	_button(entry,"rx_price_down","−",_adjust.bind(-1)).size_flags_stretch_ratio = 0.45
	_price_field = LineEdit.new()
	_price_field.name = "rx_price_input"
	_price_field.text = _price
	_price_field.max_length = MAX_PRICE_DIGITS
	_price_field.clear_button_enabled = true
	_price_field.placeholder_text = currency
	_price_field.virtual_keyboard_type = LineEdit.KEYBOARD_TYPE_NUMBER
	_price_field.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_price_field.custom_minimum_size = Vector2(94,48)
	_price_field.add_theme_font_size_override("font_size",_points(18))
	_price_field.text_changed.connect(_remember_price)
	_price_field.text_submitted.connect(func(_value:String)->void: _propose())
	entry.add_child(_price_field)
	_button(entry,"rx_price_up","+",_adjust.bind(1)).size_flags_stretch_ratio = 0.45
	var attached: PackedStringArray = []
	for slot: String in _view.observations:
		if _view.observations[slot].selected:
			attached.append(str(_view.observations[slot].short_caption))
	if not attached.is_empty():
		var summary := _button(_offer,"rx_attached_facts",_copy("첨부 근거 %d건","Attached evidence · %d")%attached.size(),_open_attachments)
		summary.tooltip_text = ", ".join(attached)
	if _view.direction=="buy":
		_funds = _label(_status,"rx_funds",_copy("현재 지급할 현금이 부족합니다.","Insufficient cash for this offer."),15,true)
	var footer := _row(_decisions)
	_send = _primary(footer,"rx_make_offer",_copy("이 가격 제안하기","Make this offer"),_propose)
	var clear := _button(footer,"rx_clear_price",_copy("입력 지우기","Clear price"),_set_price.bind(""))
	clear.size_flags_stretch_ratio = 0.65
	_remember_price(_price)
	_send.set_drag_forwarding(Callable(),_can_drop.bind("evidence"),_receive_drop.bind("evidence"))

func _primary(parent: Control, id: String, caption: String, callback: Callable) -> Button:
	var button := _button(parent,id,caption,callback)
	var pressed := button.get_theme_stylebox("pressed").duplicate() as StyleBoxFlat
	pressed.bg_color = Color("#b9a478")
	var normal := pressed.duplicate() as StyleBoxFlat
	normal.bg_color = Color("#c4ad7b")
	button.add_theme_stylebox_override("normal",normal)
	button.add_theme_stylebox_override("pressed",pressed)
	return button

func _open_attachments() -> void:
	_inspecting = true
	_detail = "attachments"
	_draw()

func live_terms() -> Control:
	for request: Dictionary in _view.get("requests",[]):
		var label := find_child(str(request.id),true,false) as Control
		if is_instance_valid(label) and label.is_visible_in_tree(): return label
	return null

func _action(parent: Control, row: Dictionary) -> void:
	_button(parent,str(row.id),str(row.caption),_emit.bind(str(row.kind),row.payload))

func _remember_price(new_text: String) -> void:
	_price = new_text
	if is_instance_valid(_send): _send.disabled = not _valid_price()
	if is_instance_valid(_funds):
		_funds.visible = _price.to_int()>int(_view.wallet.get(_view.currency,0))
		if is_instance_valid(_notice_label): _notice_label.visible = not _funds.visible

func _valid_price() -> bool:
	return not _price.is_empty() and _price.is_valid_int() and _price.to_int()>0

func _set_price(value: String) -> void:
	if is_instance_valid(_price_field):
		_price_field.text = value
		_remember_price(value)

func _adjust(delta: int) -> void:
	_set_price(str(clampi(_price.to_int()+delta,1,int(pow(10,MAX_PRICE_DIGITS))-1)))

func _propose() -> void:
	if _valid_price() and _view.accepted.is_empty():
		_emit("alpha_price_offer",{"amount":_price.to_int()})

func _hypothesis(value: String, slot: String) -> void:
	if not _view.accepted.is_empty(): return
	var current := str(_view.judgments.get(slot,"unknown"))
	for guess: Dictionary in _view.hypotheses:
		if guess.slot==slot: current = str(guess.judgment)
	if current!=value: _emit("alpha_hypothesis",{"slot":slot,"judgment":value})

func _inspect(slot: String) -> void:
	if not _tool_on_face(slot): return
	_slot = slot
	_inspecting = true
	if _view.observations.has(slot) and (not _view.observations[slot].get("reobserve",false) or not _view.accepted.is_empty()):
		_draw()
	elif _view.accepted.is_empty():
		_emit("alpha_inspect",{"slot":slot})

func _toggle_evidence(slot: String) -> void:
	var fact: Dictionary = _view.observations.get(slot,{})
	if _view.accepted.is_empty() and not fact.is_empty() and not fact.get("public",false) and not fact.get("reobserve",false):
		_emit("alpha_card_toggle",{"slot":slot,"selected":not fact.selected})

func _drag_payload(_at: Vector2, type: String, slot: String, source: Button) -> Variant:
	if not _view.accepted.is_empty(): return null
	var preview := Label.new()
	preview.text = source.tooltip_text if source.text.is_empty() else source.text
	preview.add_theme_font_size_override("font_size",_points(15))
	source.set_drag_preview(preview)
	return {"rx_drag":type,"scope":_scope,"revision":_view.revision,"slot":slot}

func _can_drop(_at: Vector2,data: Variant,type: String) -> bool:
	if not data is Dictionary or data.get("rx_drag")!=type or data.get("scope")!=_scope or data.get("revision")!=_view.revision:
		return false
	if type=="tool": return _tool_on_face(str(data.slot))
	var fact: Dictionary = _view.observations.get(str(data.slot),{})
	return not fact.is_empty() and not fact.selected and not fact.public and not fact.get("reobserve",false)

func _receive_drop(at: Vector2,data: Variant,type: String) -> void:
	if _can_drop(at,data,type): _apply_drop.call_deferred(data,type)

func _apply_drop(data: Dictionary,type: String) -> void:
	if not is_visible_in_tree() or not _can_drop(Vector2.ZERO,data,type): return
	if type=="tool": _inspect(str(data.slot))
	else: _toggle_evidence(str(data.slot))

func _emit(kind: String,payload: Dictionary) -> void:
	if is_visible_in_tree(): intent.emit(kind,payload,str(_view.visit),str(_view.item),int(_view.revision))
