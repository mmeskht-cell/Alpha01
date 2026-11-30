extends Control
## Presentation only. The host supplies public facts and accepts visit-scoped
## intents. All unsubmitted work lives here, across guide/settings/stock views.
signal intent(kind: String, payload: Dictionary, visit: String, item: String, revision: int)
signal workspace_requested(workspace: String)
signal reference_opened
signal model_requested(definition: String)

const Surface = preload("res://src/presentation/surface_visuals.gd")
const MAX_PRICE_DIGITS := 8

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
var _dialogue_desk: ScrollContainer
var _slip: ScrollContainer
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
	_lens = _column(Rect2(0.02,0.20,0.475,0.665))
	_inspection = _pages(_lens)
	_dialogue_desk = _column(Rect2(0.713,0.105,0.267,0.325))
	_dialogue = _pages(_dialogue_desk)
	_slip = _column(Rect2(0.713,0.46,0.267,0.485),true)
	_offer = _pages(_slip)
	_article = VBoxContainer.new()
	_article.alignment = BoxContainer.ALIGNMENT_END
	_article.mouse_filter = Control.MOUSE_FILTER_IGNORE
	anchor_area(_article,Rect2(0.392,0.47,0.305,0.405))
	_shelf = HBoxContainer.new()
	_shelf.mouse_filter = Control.MOUSE_FILTER_IGNORE
	anchor_area(_shelf,Rect2(0.022,0.89,0.36,0.085))

func anchor_area(node: Control, area: Rect2) -> void:
	add_child(node)
	node.anchor_left = area.position.x
	node.anchor_top = area.position.y
	node.anchor_right = area.end.x
	node.anchor_bottom = area.end.y

func bind(view: Dictionary) -> void:
	var scope := str([view.visit,view.item,view.get("direction",""),view.get("currency","")])
	if scope!=_scope:
		_scope = scope
		_inspecting = false
		_guide = false
		_detail = ""
		_back_face = false
		_slot = ""
		var quote: Dictionary = view.quote
		_price = str(quote.amount) if not quote.is_empty() and quote.currency==view.currency else ""
		_model_id = ""
		_model_sheet = {}
		_estimates.clear()
		_opening_scroll = true
	_view = view
	_draw()

func show_model(info: Dictionary) -> void:
	_model_sheet = info
	_draw()

func take_back() -> bool:
	if not _detail.is_empty():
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

func _column(area: Rect2, slip: bool=false) -> ScrollContainer:
	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.follow_focus = true
	var background := StyleBoxFlat.new()
	background.bg_color = Color("#3b2f21f9") if slip else Color("#252019ed")
	background.border_color = Color("#ab8b5d") if slip else Color("#8b7150")
	background.set_border_width_all(1)
	background.content_margin_left = 12.0
	background.content_margin_right = 12.0
	background.content_margin_top = 10.0
	background.content_margin_bottom = 10.0
	scroll.add_theme_stylebox_override("panel",background)
	anchor_area(scroll,area)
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
	var offer_scroll := 0 if starts_visit else _slip.scroll_vertical
	var dialogue_scroll := 0 if starts_visit else _dialogue_desk.scroll_vertical
	var lens_scroll := 0 if starts_visit else _lens.scroll_vertical
	_opening_scroll = false
	var focused := get_viewport().gui_get_focus_owner()
	var focus_id := str(focused.name) if not starts_visit and focused and is_ancestor_of(focused) else ""
	var caret := (focused as LineEdit).caret_column if focused is LineEdit else 0
	for box: Control in [_article,_inspection,_dialogue,_offer,_shelf]:
		_clear(box)
	article_image = null
	sample_image = null
	_send = null
	_funds = null
	_price_field = null
	_lens.visible = _inspecting and not str(_view.item).is_empty()
	_article.anchor_left = 0.505 if _lens.visible else 0.392
	_draw_article()
	if _lens.visible: _draw_inspection()
	_draw_slip()
	for link: Dictionary in _view.links:
		_button(_shelf,str(link.node),str(link.caption),_request_workspace.bind(str(link.id)))
	_slip.set_deferred("scroll_vertical",offer_scroll)
	_dialogue_desk.set_deferred("scroll_vertical",dialogue_scroll)
	_lens.set_deferred("scroll_vertical",lens_scroll)
	if not focus_id.is_empty():
		var replacement := find_child(focus_id,true,false) as Control
		if replacement and replacement.is_visible_in_tree() and not (replacement is Button and replacement.disabled):
			replacement.grab_focus()
			if replacement is LineEdit: replacement.caret_column = mini(caret,replacement.text.length())

func _request_workspace(workspace: String) -> void:
	workspace_requested.emit(workspace)

func _label(parent: Control, id: String, caption: String, points: int=15, accent: bool=false) -> Label:
	var label := Label.new()
	label.name = id
	label.text = caption
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.add_theme_font_size_override("font_size",_points(points))
	label.add_theme_color_override("font_color",Color("#f4d8a4") if accent else Color("#e5d5bd"))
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
	if str(_view.item).is_empty(): return
	var art: Texture2D = _view.get("article_back") if _back_face else _view.get("article")
	var caption := _copy("물품 살펴보기","Inspect item") if _view.get("inspectable",false) else str(_view.get("article_label",""))
	if not _view.get("inspectable",false):
		article_image = _texture(_article,art,178)
		article_image.name = "request_handover_article"
		if art==null and not caption.is_empty(): _label(_article,"rx_article_name",caption,16,true)
		return
	var item := _button(_article,"rx_specimen","",_touch_article)
	item.custom_minimum_size.y = 178
	item.flat = true
	item.tooltip_text = caption
	article_image = _texture(item,art,0)
	article_image.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	if art==null: item.text = _copy("물품 이미지 준비 중","Item image unavailable")
	item.set_drag_forwarding(Callable(),_can_drop.bind("tool"),_receive_drop.bind("tool"))
	_button(_article,"rx_inspect",_copy("관찰 접기","Close inspection") if _inspecting else caption,_toggle_inspection)

func _touch_article() -> void:
	if _inspecting and not _slot.is_empty() and _tool_on_face(_slot):
		_inspect(_slot)
	elif _inspecting:
		var first := _first_surface()
		if not first.is_empty(): _inspect(first)
	else:
		_toggle_inspection()

func _toggle_inspection() -> void:
	_inspecting = not _inspecting
	if not _inspecting:
		_guide = false
		_detail = ""
	_draw()

func _first_surface() -> String:
	for slot: String in ["wear_detail","material_detail","display_damage_detail"]:
		if _tool_on_face(slot): return slot
	return ""

func _tool_on_face(slot: String) -> bool:
	for row: Dictionary in _view.tools:
		if row.slot==slot and row.back==_back_face: return true
	return false

func _draw_inspection() -> void:
	var nav := _row(_inspection)
	_button(nav,"rx_compare",_copy("도감 접기","Close guide") if _guide else _copy("도감과 대조","Compare guide"),func()->void:
		_guide = not _guide
		_detail = ""
		_lens.scroll_vertical = 0
		if _guide: reference_opened.emit()
		_draw())
	if _view.get("article_back")!=null:
		_button(nav,"rx_turn_item",_copy("앞면 보기","View front") if _back_face else _copy("뒷면 보기","View back"),func()->void:
			_back_face = not _back_face
			_slot = ""
			_draw())
	var observed: Dictionary = _view.observations.get(_slot,{})
	if _guide:
		_draw_comparison(observed)
	elif not observed.is_empty():
		_draw_observation(_inspection,observed)
	var tools := GridContainer.new()
	tools.columns = 3 if _points(15)<21 else 2
	_inspection.add_child(tools)
	for row: Dictionary in _view.tools:
		if row.back!=_back_face: continue
		var slot: String = row.slot
		var tool := _button(tools,"rx_tool_"+slot,str(row.caption),_inspect.bind(slot))
		tool.disabled = not row.acquired and not _view.accepted.is_empty()
		tool.toggle_mode = true
		tool.set_pressed_no_signal(_slot==slot)
		tool.set_drag_forwarding(_drag_payload.bind("tool",slot,tool),Callable(),Callable())
	if _view.get("consent",{}).has("kind"):
		_action(_inspection,_view.consent)
	if _view.has("consent_reply"):
		_label(_inspection,"rx_consent_reply",str(_view.consent_reply))
	for claim: Dictionary in _view.claims:
		_label(_inspection,"rx_claim",str(claim.caption))
		if claim.has("action"): _action(_inspection,claim.action)

func _draw_observation(parent: Control, observed: Dictionary, extent: float=225) -> void:
	var slot := _slot
	if observed.get("texture")!=null:
		sample_image = _texture(parent,observed.texture,extent)
		sample_image.name = "rx_observed_sample"
	_label(parent,"rx_observation",str(observed.caption),15,true)
	if _view.accepted.is_empty() and not observed.get("reobserve",false):
		var label := _copy("근거로 제시","Use as evidence")
		if observed.get("selected",false): label = _copy("제안에 첨부됨 · 빼기","Attached · Remove")
		if observed.get("public",false): label = _copy("공개한 근거","Shared evidence")
		var evidence := _button(parent,"rx_evidence_"+slot,label,_toggle_evidence.bind(slot))
		evidence.set_drag_forwarding(_drag_payload.bind("evidence",slot,evidence),Callable(),Callable())
		if observed.get("public",false):
			evidence.disabled = true
			if observed.has("retract"): _action(parent,observed.retract)
		elif observed.has("reaffirm"):
			_action(parent,observed.reaffirm)

func _draw_comparison(observed: Dictionary) -> void:
	var samples := _row(_inspection)
	var live := VBoxContainer.new()
	live.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	samples.add_child(live)
	var print_column := VBoxContainer.new()
	print_column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	samples.add_child(print_column)
	_label(live,"rx_observed_label",_copy("실물 확대","Article detail"),15,true)
	if observed.is_empty():
		_label(live,"rx_observe_hint",_copy("렌즈를 물건에 대보세요.","Try the lens on the article."))
	else:
		_draw_observation(live,observed,206)
	_label(print_column,"rx_reference_label",_copy("도감 표본","Guide sample"),15,true)
	var sample := Surface.texture_for(Surface.reference_sample(_material,_reference_grade,_variant))
	if sample!=null:
		var plate := _texture(print_column,sample,206)
		plate.name = "rx_reference_sample"
	else:
		_label(print_column,"rx_reference_missing",_copy("참고 표본이 없습니다.","No reference sample."))
	var grade_row := _row(print_column)
	for grade: int in range(3):
		var choice := _button(grade_row,"rx_reference_"+str(grade),_grades()[grade+1],_select_reference_grade.bind(grade))
		choice.toggle_mode = true
		choice.set_pressed_no_signal(_reference_grade==grade)
	var selectors := _row(_inspection)
	_button(selectors,"rx_reference_next",_copy("다른 표본","More samples"),func()->void:
		_variant = (_variant+1)%4
		reference_opened.emit()
		_draw())
	_button(selectors,"rx_guess_tab",_copy("내 판단","My assessment"),_show_detail.bind("guess"))
	_button(selectors,"rx_models_tab",_copy("모델 도감","Model guide"),_show_detail.bind("models"))
	var families := Surface.MATERIALS
	var material_names := Surface.MATERIAL_NAMES if _view.language=="ko" else ["Metal","Plastic","Paper","Fabric","Glass"]
	_picker(_inspection,"rx_reference_family",families,material_names,_material,func(value:String)->void:
		_material = value
		reference_opened.emit()
		_draw())
	if _detail=="models":
		for row: Dictionary in _view.reference_models:
			_label(_inspection,"rx_identified_model",_copy("확인한 모델 · ","Identified model · ")+str(row.name))
		_draw_model_index()
	elif _detail=="guess":
		_draw_judgments(families,material_names)

func _select_reference_grade(grade: int) -> void:
	_reference_grade = grade
	_draw()

func _show_detail(detail: String) -> void:
	_detail = "" if _detail==detail else detail
	_draw()
	var first := find_child("rx_exterior" if detail=="guess" else "rx_model_index",true,false) as Control
	if first!=null:
		_lens.ensure_control_visible.call_deferred(first)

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
	_picker(_inspection,"rx_model_index",model_ids,names,_model_id,_choose_model)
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

func _picker(parent: Control,id: String,values: Array,names: Array,current: String,choose: Callable) -> void:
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

func _draw_slip() -> void:
	var has_trade := not str(_view.get("direction","")).is_empty()
	_slip.visible = has_trade
	_dialogue_desk.anchor_bottom = 0.43 if has_trade else 0.945
	_label(_dialogue,"rx_speaker",str(_view.speaker),19,true)
	_label(_dialogue,"rx_dialogue",str(_view.dialogue),16)
	var shelf: Array = _view.get("rx2_shelf",[])
	if shelf.size()>1:
		var ids: Array = []
		var names: Array = []
		for option: Dictionary in shelf:
			ids.append(option.id)
			names.append(option.name)
		_picker(_dialogue,"rx_shelf_choice",ids,names,str(_view.item),func(id:String)->void:
			if id!=_view.item: _emit("alpha_rx2_select_item",{"item_id":id}))
	if not str(_view.notice).is_empty():
		_label(_offer if has_trade else _dialogue,"rx_notice",str(_view.notice),15,true)
	for request: Dictionary in _view.requests:
		_label(_dialogue,str(request.id),str(request.caption),15,true)
		var actions: Array = request.actions
		var response_area: Control = _row(_dialogue) if actions.size()==2 else _dialogue
		for entry: Dictionary in actions:
			_action(response_area,entry)
		if request.get("article")!=null and has_trade:
			_texture(_dialogue,request.article,66)
	if has_trade: _draw_offer()
	for entry: Dictionary in _view.actions:
		_action(_offer if has_trade else _dialogue,entry)

func _draw_offer() -> void:
	var currency := str(_view.currency)
	var direction := _copy("매입","Buy") if _view.direction=="buy" else _copy("판매","Sell")
	_label(_offer,"rx_price_heading",direction+"  ·  "+currency,18,true)
	var exact: Dictionary = _view.quote
	if not exact.is_empty():
		var source := _copy("손님 호가","Customer quote") if exact.get("reference_source")=="customer_at_counter" else _copy("매대 가격표","Shelf price")
		_button(_offer,"rx_use_quote","%s  ·  %d %s"%[source,exact.amount,exact.currency],func()->void: _set_price(str(exact.amount)))
	var accepted: Dictionary = _view.accepted
	if not accepted.is_empty():
		_label(_offer,"rx_agreed_price",_copy("합의가  %d %s · 확정 전","Agreed  %d %s · Unsettled")%[accepted.amount,accepted.currency],16,true)
		_button(_offer,"rx_settle_trade",_copy("이 값에 거래하기","Settle this trade"),_emit.bind("settle",{}))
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
		_label(_offer,"rx_attached_facts",_copy("제안에 첨부 · ","Attached · ")+", ".join(attached))
	if _view.direction=="buy":
		_funds = _label(_offer,"rx_funds",_copy("현재 가게 현금으로 지급할 수 없는 금액입니다.","The shop cannot afford this price."),15,true)
	_send = _button(_offer,"rx_make_offer",_copy("이 가격 제안하기","Make this offer"),_propose)
	_remember_price(_price)
	_send.set_drag_forwarding(Callable(),_can_drop.bind("evidence"),_receive_drop.bind("evidence"))

func _action(parent: Control, row: Dictionary) -> void:
	_button(parent,str(row.id),str(row.caption),_emit.bind(str(row.kind),row.payload))

func _remember_price(new_text: String) -> void:
	_price = new_text
	if is_instance_valid(_send): _send.disabled = not _valid_price()
	if is_instance_valid(_funds): _funds.visible = _price.to_int()>int(_view.wallet.get(_view.currency,0))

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
	preview.text = source.text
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
	intent.emit(kind,payload,str(_view.visit),str(_view.item),int(_view.revision))
