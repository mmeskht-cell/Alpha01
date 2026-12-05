extends Control
## Presentation only. The host supplies public facts and accepts visit-scoped
## intents. All unsubmitted work lives here, across guide/settings/stock views.
signal intent(kind: String, payload: Dictionary, visit: String, item: String, revision: int)
signal workspace_requested(workspace: String)
signal reference_opened
signal model_requested(definition: String)
signal gaze_requested(down: bool)

const GuideBook = preload("res://src/presentation/b3_guide_book.gd")
const Marks = preload("res://src/presentation/b3_marking_reference.gd")
const CardFace = preload("res://src/presentation/b3_guide_card_face.gd")
const DocumentStack = preload("res://src/presentation/b3_document_stack.gd")
const CardPriceCopy = preload("res://src/presentation/b3_card_price_copy.gd")
const Surface = preload("res://src/presentation/surface_visuals.gd")
const SurfaceContext = preload("res://src/presentation/b3_surface_context.gd")
const LENS_GLASS = preload("res://src/presentation/b3_rx35_lens.gdshader")
const MAX_PRICE_DIGITS := 8
const WEAR_GRADES := ["minimal","moderate","severe"]
const FUNCTION_SLOTS := ["function_detail","condition_detail","basic_function_v1","f3_part_a","f3_part_b"]
const Art = preload("res://src/presentation/b3_rx3_art.gd")
const RatioQuote = preload("res://src/presentation/b3_ratio_offer.gd")
const Paper = preload("res://src/presentation/b3_paper_prop.gd")
const PAPER_INK := Color("#332e27")
const Layout = preload("res://src/presentation/b3_rx3_layout.gd")
const STAGE := Layout.STAGE

var _view: Dictionary
var _scope := ""
var _inspecting := false
var _emitted_gaze := false
var _gaze := 0.0
var _front_cards := false
var _held_card: Dictionary = {}
var _held_reference: Dictionary = {}
var _book_cards: Dictionary = {}
var _trade_cards: Dictionary = {}
var _reference_faces: Dictionary = {}
var _document_layer: Control
var _documents: DocumentStack
var _deposit_target: Button
var _customer_target: Button
var _held_document: Dictionary = {}
var _drag_generation := 0
var _outgoing_document: Dictionary = {}
var _flying_document: Control
var _paper_slide: Tween
var _guide_book := GuideBook.new()
var _book_chapter: String:
	get: return _guide_book.chapter
	set(value): _guide_book.chapter = value
var _identity_leaf := 0
var _prior_leaf := 0
var _surface_expanded := false
var _observation_nav: HBoxContainer
var _deck_log := false
var _log_leaf := 0
var _exchange_stage := 0
var _exchange_epoch := 0

var _card_category := ""
var _model_candidate := ""
var _card_page := 0
var _prepared_mode := "hypothesis"
var _omit_evidence: Dictionary = {}
var _card_mat: VBoxContainer
var _card_mat_back: Panel
var _prepared: VBoxContainer
var _present_target: HBoxContainer

var _last_placed_slot := ""
var _view_focus := ["", ""]
var _pending_focus := ""
var _guide := false
var _slot := ""
var _held_tool := ""
var _tool_page := 0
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
var _price_editing := false
var _last_focus := ""
var _price_caret := 0
var _price_field: LineEdit
var _send: Button
var _funds: Label
var _notice_label: Label
var _dialogue_desk: ScrollContainer
var _tabs: HBoxContainer
var _quote_reading: ScrollContainer
var _draft_controls: VBoxContainer
var _notice_reading: ScrollContainer
var _casework: VBoxContainer
var _case_detail: ScrollContainer
var _case_actions: VBoxContainer
var _terms := false
var _request_page := 0
var _response_page := 0
var _status: VBoxContainer
var _decisions: VBoxContainer
var _slip_backing: Control
var _book_backing: Control
var _dialogue_backing: Panel
var _observation_backing: Panel
var _book_spread: TextureRect
var _tool_label: VBoxContainer
var _lens_nav: HBoxContainer
var _plates: VBoxContainer
var _guide_page: VBoxContainer
var _guide_prop: HBoxContainer
var _look_control: HBoxContainer
var _card_dock: HBoxContainer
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

func _enter_tree() -> void:
	get_viewport().gui_focus_changed.connect(_remember_focus)

func _exit_tree() -> void:
	var viewport := get_viewport()
	if viewport and viewport.gui_focus_changed.is_connected(_remember_focus):
		viewport.gui_focus_changed.disconnect(_remember_focus)
	if _paper_slide and _paper_slide.is_valid(): _paper_slide.kill()

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	visibility_changed.connect(_reset_hidden_exchange)
	_slip_backing = _paper("rx3_live_receipt","receipt",Layout.PRICE_SLIP)
	_dialogue_backing = _felt_label_backing(Layout.DIALOGUE)
	_dialogue_desk = _reading(Layout.DIALOGUE)
	_dialogue_desk.name = "rx_dialogue_desk"
	_dialogue_desk.set_drag_forwarding(Callable(),_can_drop.bind("speech"),_receive_drop.bind("speech"))
	_dialogue = _pages(_dialogue_desk)
	_tabs = HBoxContainer.new()
	_fit(_tabs,Layout.DESK_TABS)
	_quote_reading = _reading(Layout.QUOTE_BODY)
	_offer = _pages(_quote_reading)
	_draft_controls = _box(Layout.DRAFT_CONTROLS,4)
	_case_detail = _reading(Layout.TERMS_BODY)
	_casework = _pages(_case_detail)
	_case_actions = _box(Layout.TERMS_ACTIONS,2)
	_notice_reading = _reading(Layout.DESK_NOTICE)
	_status = _pages(_notice_reading)
	_decisions = _box(Layout.DESK_DECISIONS,4)
	_book_backing = _paper("rx_judgment_paper","notes",Rect2(28,189,441,422))
	_book_spread = _texture(self,Art.BOOK_SPREAD,0)
	_book_spread.name = "rx_condition_book"
	_book_spread.stretch_mode = TextureRect.STRETCH_SCALE
	_occupy(_book_spread,Layout.OPEN_GUIDE)
	_lens_nav = HBoxContainer.new()
	_fit(_lens_nav,Layout.LENS_NAV)
	_guide_page = _box(Layout.GUIDE_SAMPLE, 4)
	_observation_nav = HBoxContainer.new()
	_observation_nav.name = "rx_paf1_observation_nav"
	_observation_nav.add_theme_constant_override("separation",6)
	_fit(_observation_nav,Layout.GUIDE_OBSERVATION_NAV)
	_observation_backing = _felt_label_backing(Layout.LENS_CAPTION)
	_plates = _box(Layout.LENS_PLATES,4)
	_variants = HBoxContainer.new()
	_fit(_variants,Layout.LENS_SELECTORS)
	_evidence = _box(Layout.LENS_EVIDENCE,4)
	_lens = _reading(Layout.LENS_DETAIL)
	_inspection = _pages(_lens)
	_article = _box(Layout.ARTICLE_AREA,4)
	move_child(_article,_observation_backing.get_index())
	_guide_prop = HBoxContainer.new()
	_fit(_guide_prop, Layout.CLOSED_GUIDE)
	_look_control = HBoxContainer.new()
	_fit(_look_control, Layout.LOOK_CONTROL)
	_card_dock = HBoxContainer.new()
	_fit(_card_dock, Rect2(482,592,325,48))
	_tools = HBoxContainer.new()
	_fit(_tools,Layout.TOOL_RACK)
	_tool_label = _box(Layout.TOOL_LABEL,2)
	_shelf_options = _box(Rect2(487,568,307,49))
	_card_mat_back = _felt_label_backing(Layout.APPRAISAL_MAT.grow(10))
	_card_mat = _box(Layout.APPRAISAL_MAT,5)
	_card_mat.name = "rx37_appraisal_mat"
	_prepared = _box(Layout.PREPARED_CARDS,4)
	_prepared.name = "rx37_prepared"
	_present_target = HBoxContainer.new()
	_fit(_present_target,Layout.CARD_PRESENT_TARGET)
	_document_layer = Control.new()
	_document_layer.name = "rx373_document_layer"
	_fit(_document_layer,Layout.GUIDE_FOLDER)
	_shelf = HBoxContainer.new()
	_fit(_shelf,Rect2(33,650,425,51))

func _fit(node: Control, area: Rect2) -> void:
	add_child(node)
	_occupy(node,area)
	node.mouse_filter = Control.MOUSE_FILTER_IGNORE

func _occupy(node: Control, area: Rect2) -> void:
	node.set_anchor(SIDE_LEFT,area.position.x/STAGE.x,true)
	node.set_anchor(SIDE_TOP,area.position.y/STAGE.y,true)
	node.set_anchor(SIDE_RIGHT,area.end.x/STAGE.x,true)
	node.set_anchor(SIDE_BOTTOM,area.end.y/STAGE.y,true)
	for side in [SIDE_LEFT,SIDE_TOP,SIDE_RIGHT,SIDE_BOTTOM]:
		node.set_offset(side,0.0)

func _box(area: Rect2, space: int=6) -> VBoxContainer:
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation",space)
	_fit(box,area)
	return box

func _paper(id: String,form: String,area: Rect2) -> Control:
	var sheet := Paper.new()
	sheet.name = id
	sheet.form = form
	_fit(sheet,area)
	return sheet

func _felt_label_backing(area: Rect2) -> Panel:
	var panel := Panel.new()
	var backing := StyleBoxFlat.new()
	backing.bg_color = Color("#182019e8")
	backing.border_color = Color("#85917670")
	backing.border_width_left = 2
	backing.shadow_size = 3
	backing.shadow_color = Color("#12140fa8")
	panel.add_theme_stylebox_override("panel",backing)
	_fit(panel,area)
	return panel

func _on_slip(node: Control) -> bool:
	for column: Control in [_tabs,_offer,_draft_controls,_casework,_case_actions,_decisions,
		_guide_page,_variants,_inspection]:
		if column==node or column.is_ancestor_of(node):
			return bool(column.get_meta("receipt_ink",true))
	return false

func bind(view: Dictionary) -> void:
	var scope := str([view.visit,view.item,view.get("direction",""),view.get("currency","")])
	if scope!=_scope:
		_scope = scope
		_inspecting = false
		_front_cards = false
		_held_card = {}
		_held_reference.clear()
		_reference_faces.clear()
		_guide_book.reset()
		_identity_leaf = 0
		_prior_leaf = 0
		_surface_expanded = false
		if view.get("guide_deck",false):
			_material = "metal"
			_reference_grade = 1
			_variant = 0
		_deck_log = false
		_log_leaf = 0
		_reset_exchange()
		_card_category = ""
		_model_candidate = ""
		_card_page = 0
		_prepared_mode = "hypothesis"
		_omit_evidence.clear()
		_last_placed_slot = ""
		_view_focus = ["", ""]
		_pending_focus = ""
		_guide = false
		_detail = ""
		_back_face = false
		_slot = ""
		_held_tool = ""
		_tool_page = 0
		_terms = false
		_request_page = 0
		_response_page = 0
		var quote: Dictionary = view.quote
		_price = str(quote.amount) if not quote.is_empty() and quote.currency==view.currency else ""
		_model_id = ""
		_model_sheet = {}
		_estimates.clear()
		_opening_scroll = true
		_last_focus = ""
		_price_caret = 0
		_price_editing = false
	if _view.get("language",view.language)!=view.language:
		_model_id = ""
		_model_sheet = {}
	if exchange_busy() and (view.get("reduce_motion",false)
		or view.get("exchange",{}).get("id")!=_view.get("exchange",{}).get("id")):
		_reset_exchange()
	_view = view
	_draw()

func show_model(info: Dictionary) -> void:
	_model_sheet = info
	_draw()

func take_back() -> bool:
	if exchange_busy():
		_finish_exchange()
		return true
	if guide_deck_active() and (not _held_reference.is_empty() or not _held_document.is_empty()
			or get_viewport().gui_is_dragging() or (is_instance_valid(_documents) and _documents.preview_open())):
		_held_reference.clear()
		_held_document.clear()
		if get_viewport().gui_is_dragging(): get_viewport().gui_cancel_drag()
		_draw()
		return true
	if guide_deck_active() and not looking_down() and _deck_log:
		_toggle_deck_log()
		return true
	if _terms and not str(_view.direction).is_empty():
		_terms = false
	elif card_price_active() and _inspecting and not _held_card.is_empty():
		_held_card = {}
	elif card_price_active() and _inspecting and not _card_category.is_empty():
		_card_category = ""
	elif _front_cards and not _inspecting:
		_front_cards = false
	elif _inspecting and not _detail.is_empty():
		_detail = ""
	elif not _held_card.is_empty():
		_held_card = {}
	elif _inspecting and _guide:
		_guide = false
	elif not _held_tool.is_empty():
		_held_tool = ""
	elif _inspecting:
		_toggle_inspection()
		return true
	elif _price_editing and _view.get("accepted",{}).is_empty():
		_price_editing = false
	else:
		return false
	_draw()
	return true

func _copy(ko: String,en: String) -> String:
	return en if _view.language=="en" else ko

func _points(base: int) -> int:
	return base

func _reading(area: Rect2) -> ScrollContainer:
	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.follow_focus = true
	scroll.focus_mode = Control.FOCUS_ALL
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
	if not starts_visit and _pending_focus.is_empty() and focused and is_ancestor_of(focused):
		_remember_focus(focused)
	var focus_id := _last_focus if _pending_focus.is_empty() else _pending_focus
	_pending_focus = ""
	var caret := _price_caret
	var drag: Variant = get_viewport().gui_get_drag_data()
	if drag is Dictionary and drag.get("rx_drag") in ["guide_to_deck","deck_to_customer"]:
		get_viewport().gui_cancel_drag()
	_drag_generation += 1
	_held_reference.clear()
	_held_document.clear()
	_documents = null
	_deposit_target = null
	_customer_target = null
	_clear(_document_layer)
	_book_cards.clear()
	_trade_cards.clear()
	for box: Control in [_inspection,_dialogue,_offer,_draft_controls,_shelf,_tabs,_casework,_case_actions,
		_status,_decisions,_lens_nav,_plates,_guide_page,_guide_prop,_look_control,_card_dock,
		_variants,_evidence,_tools,_tool_label,_shelf_options,_card_mat,_prepared,_present_target,_observation_nav]:
		_clear(box)
	sample_image = null
	_send = null
	_funds = null
	_notice_label = null
	_price_field = null
	var working := looking_down()
	var trade := bool(_view.get("inspectable",false))
	var priced := card_price_active()
	var guide_deck := guide_deck_active()
	_book_spread.texture = GuideBook.BACKING if guide_deck else Art.BOOK_SPREAD
	_occupy(_book_spread,Layout.GUIDE_BOOK if guide_deck else Layout.OPEN_GUIDE)
	_occupy(_guide_page,Layout.GUIDE_BODY if guide_deck else Layout.GUIDE_SAMPLE)
	_occupy(_lens_nav,Layout.GUIDE_CHAPTERS if guide_deck else Layout.LENS_NAV)
	_occupy(_variants,Layout.GUIDE_PAGE_ACTIONS if guide_deck else Layout.LENS_SELECTORS)
	var front_notes := trade and not priced and not _terms and not working and _front_cards
	var detail_open := (working and not _detail.is_empty()) or front_notes
	# Ink is readable on paper only; exposed mat controls retain the desk theme.
	var card_spread := front_notes or (working and _detail=="cards")
	_inspection.set_meta("receipt_ink", detail_open and not card_spread)
	_variants.set_meta("receipt_ink", false)
	for layer: Control in [_lens_nav,_plates,_evidence]:
		layer.visible = working
	_book_backing.visible = detail_open and not card_spread
	_observation_backing.visible = working and not guide_deck and not detail_open and _view.observations.get(_slot,{}).get("texture")!=null
	_occupy(_plates, Layout.GUIDE_OBSERVATION if guide_deck and working else Layout.LENS_PLATES)
	_book_spread.visible = working and (guide_deck or _guide) and not detail_open
	_guide_page.visible = _book_spread.visible
	_observation_nav.visible = guide_deck and working
	_variants.visible = _book_spread.visible
	_lens.visible = (working and (not guide_deck or detail_open)) or front_notes
	var desk_tools := trade and not _terms
	_tools.visible = desk_tools and not front_notes and (not priced or working)
	_tool_label.visible = _tools.visible
	_look_control.visible = desk_tools
	_guide_prop.visible = not guide_deck and desk_tools and (not priced or working) and (not working or not _guide) and not detail_open
	_card_dock.visible = desk_tools and not working and not priced
	_card_mat.visible = priced and working
	_card_mat_back.visible = _card_mat.visible and not guide_deck
	_document_layer.visible = guide_deck and desk_tools
	_prepared.visible = priced and not working and not _terms
	_present_target.visible = _prepared.visible
	_shelf.visible = not (priced and working)
	var target_area := Layout.GUIDE_CUSTOMER_TARGET if guide_deck else Layout.CARD_PRESENT_TARGET
	if guide_deck and not _view.get("exchange",{}).is_empty(): target_area = Layout.GUIDE_EXCHANGE_TARGET
	_occupy(_present_target,target_area)
	_occupy(_shelf_options,Rect2(830,177,395,50) if working else Rect2(487,585,307,51))
	_occupy(_lens,Layout.LENS_OPEN_DETAIL if detail_open else Layout.LENS_DETAIL)
	_occupy(_book_backing,Rect2(28,190,444,420))
	if front_notes:
		_occupy(_lens,Layout.FRONT_CARD_SPREAD)
	_draw_article()
	if desk_tools:
		_draw_counter_props(working)
	if working:
		if guide_deck:
			_draw_guide_inspection()
			_draw_guide_deck(_card_mat,true)
		else:
			_draw_inspection()
			if priced: _draw_card_mat()
	elif _prepared.visible:
		if guide_deck: _draw_guide_deck(_prepared,false)
		else: _draw_prepared_cards()
	elif front_notes:
		_draw_judgments(Surface.MATERIALS,_material_names())
		_draw_observation_cards()
		_draw_spoken_record()
	move_with_gaze(_gaze)
	if _emitted_gaze != working:
		_emitted_gaze = working
		gaze_requested.emit(working)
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
		if (replacement and replacement.is_visible_in_tree()
			and not focus_id.begins_with("rx371_deck_") and not focus_id.begins_with("rx371_remove_")
			and not focus_id.begins_with("rx371_evidence_") and not (replacement is Button and replacement.disabled)):
			replacement.grab_focus()
			if replacement is LineEdit: replacement.caret_column = mini(caret,replacement.text.length())
		else:
			var settle_visible: bool = (priced and not working) or not _view.accepted.is_empty()
			var fallback := find_child("rx_settle_trade" if settle_visible else "rx_specimen",true,false) as Control
			if fallback and fallback.is_visible_in_tree(): fallback.grab_focus()

func looking_down() -> bool:
	return _inspecting and not _terms and not str(_view.get("item","")).is_empty()

func _interpolate_rect(from: Rect2, to: Rect2, amount: float) -> Rect2:
	return Rect2(from.position.lerp(to.position, amount), from.size.lerp(to.size, amount))

func move_with_gaze(amount: float) -> void:
	_gaze = amount
	# The stock/news/management shortcuts occupy the lower tool rack while looking down.
	# Restore them only on the upright counter, after the moving tools clear the shelf.
	_shelf.visible = not looking_down() and amount <= 0.001
	var article_focus := Layout.GUIDE_FOCUSED_ARTICLE if guide_deck_active() else Layout.FOCUSED_ARTICLE
	_occupy(_article, _interpolate_rect(Layout.ARTICLE_AREA, article_focus, amount))
	_occupy(_look_control, _interpolate_rect(Layout.LOOK_CONTROL, Layout.LOWERED_LOOK_CONTROL, amount))
	_occupy(_tools, _interpolate_rect(Layout.TOOL_RACK, Layout.LOWERED_TOOLS, amount))
	_occupy(_guide_prop, _interpolate_rect(Layout.CLOSED_GUIDE, Layout.LOWERED_CLOSED_GUIDE, amount))
	if is_instance_valid(article_image) and article_image.name != "request_handover_article":
		_fit_article_pixels(article_image, amount)

func _remember_focus(node: Control) -> void:
	if node==null or not is_ancestor_of(node): return
	_last_focus = str(node.name)
	if _last_focus not in ["rx_inspect", "rx_inspect_close", "rx_guide_book"]:
		_view_focus[int(_inspecting)] = _last_focus
	if node is LineEdit and _last_focus=="rx_price_input": _price_caret = node.caret_column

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
	if _on_slip(parent):
		color = PAPER_INK
	else:
		label.add_theme_color_override("font_outline_color",Color("#191a1def"))
		label.add_theme_constant_override("outline_size",6)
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
	button.custom_minimum_size = Vector2(44,48)
	button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	button.add_theme_font_size_override("font_size",_points(15))
	button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	if callback.is_valid(): button.pressed.connect(callback)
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
		_clear(_article)
		article_image = null
		if request.get("id")!="rx_pledge_terms": art = request.get("article")
		var nameplate := str(request.get("name",""))
		if art:
			var mount := Control.new()
			mount.custom_minimum_size.y = 172
			mount.mouse_filter = Control.MOUSE_FILTER_IGNORE
			_article.add_child(mount)
			article_image = _resting_article(mount,art)
			article_image.name = "request_handover_article"
		if not nameplate.is_empty(): _label(_article,"rx_article_name",nameplate,16,true)
		return
	if str(_view.item).is_empty() or not _view.get("inspectable",false):
		_clear(_article)
		article_image = null
		return
	var item := _article.get_node_or_null("rx_specimen") as Button
	# This target uses live tool and visit data. Keep the same specimen and
	# contact shadow through local edits while _draw still invalidates all drops.
	if (not is_instance_valid(item) or item.get_meta("specimen_scope","") != _scope or item.is_pressed()
			or not is_instance_valid(article_image) or article_image.texture != art):
		_clear(_article)
		item = _button(_article,"rx_specimen","",_touch_article)
		item.set_meta("specimen_scope",_scope)
		item.size_flags_vertical = Control.SIZE_EXPAND_FILL
		item.custom_minimum_size.y = 164.0
		item.flat = true
		var focus := StyleBoxFlat.new()
		focus.bg_color = Color.TRANSPARENT
		focus.border_color = Color("#a7a98d")
		focus.border_width_bottom = 2
		item.add_theme_stylebox_override("focus",focus)
		article_image = _resting_article(item,art)
		item.set_drag_forwarding(Callable(),_can_drop.bind("tool"),_receive_drop.bind("tool"))
	if art==null:
		item.text = _copy("물품 이미지 준비 중","Item image unavailable")
		item.add_theme_font_size_override("font_size",_points(15))
	var caption := _copy("물품 살펴보기","Inspect item")
	item.tooltip_text = caption if _held_tool.is_empty() else _copy("도구를 실물에 대기","Apply held tool to the item")
	item.accessibility_name = item.tooltip_text
	item.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND if _held_tool.is_empty() else Control.CURSOR_CROSS

func _resting_article(parent: Control,art: Texture2D) -> TextureRect:
	var shadow := Panel.new()
	shadow.name = "rx_article_contact"
	shadow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	shadow.hide()
	var ink := StyleBoxFlat.new()
	ink.bg_color = Color("#191918a8")
	ink.set_corner_radius_all(3)
	shadow.add_theme_stylebox_override("panel",ink)
	parent.add_child(shadow)
	var image := _texture(parent,art,0)
	_fit_article_pixels(image,0.0)
	return image

func _fit_article_pixels(image: TextureRect, amount: float) -> void:
	if image.texture == null:
		return
	var pixels := image.texture.get_size()
	var document_view := guide_deck_active()
	var width := lerpf(292.0,264.0 if document_view else 392.0,amount)
	var baseline := lerpf(158.0,149.0 if document_view else 234.0,amount)
	var factor := minf(width/pixels.x,(baseline-1.0)/pixels.y)
	# Keep both axes on the 640 px art grid while the hit target stays logical.
	var extent := ((pixels*factor)*0.5).floor()*2.0
	var focus_width := Layout.GUIDE_FOCUSED_ARTICLE.size.x if document_view else Layout.FOCUSED_ARTICLE.size.x
	var center := lerpf(Layout.ARTICLE_AREA.size.x,focus_width,amount)*0.5
	var x := floorf(center-extent.x*0.5)
	var shadow := image.get_parent().get_node("rx_article_contact") as Panel
	shadow.show()
	shadow.position = Vector2(x+extent.x*0.12,baseline-4).snapped(Vector2(2,2))
	shadow.size = Vector2(extent.x*0.76,8).snapped(Vector2(2,2))
	image.position = Vector2(x,baseline-extent.y).snapped(Vector2(2,2))
	image.size = extent

func _touch_article() -> void:
	if not _held_tool.is_empty():
		_inspect(_held_tool)
	elif not _inspecting:
		_toggle_inspection()

func _hold_tool(slot: String) -> void:
	_held_tool = "" if _held_tool==slot else slot
	_draw()
	if not _held_tool.is_empty():
		var target := find_child("rx_specimen",true,false) as Control
		if target: target.grab_focus()

func toggle_lens() -> bool:
	if not _view.get("inspectable",false) or _terms: return false
	_toggle_inspection()
	return true

func _toggle_inspection() -> void:
	if guide_deck_active():
		_held_reference.clear()
		_reset_exchange()
	_inspecting = not _inspecting
	var previous := str(_view_focus[int(_inspecting)])
	_pending_focus = previous if not previous.is_empty() else "rx_specimen"
	_draw()

func _draw_counter_props(working: bool) -> void:
	var label := _copy("시선 들기","Look up") if working else _copy("시선 내리기","Look down")
	var look := _button(_look_control,"rx_inspect_close" if working else "rx_inspect",label,_toggle_inspection)
	look.tooltip_text = label+"  ·  Space"
	if _tools.visible: _draw_tool_tray()
	if _guide_prop.visible:
		var book := _button(_guide_prop,"rx_guide_book",_copy("도감","Guide"),_open_book)
		_tool_icon(book,Art.GUIDE)
		book.flat = true
	if not working and not card_price_active():
		var notes := _button(_card_dock,"rx_front_cards",_counter_card_caption(),func()->void:
			_front_cards = not _front_cards
			_draw())
		Paper.desk_card(notes,_front_cards,false)
		if not _last_placed_slot.is_empty():
			var statement := _speech_action("hypothesis",_last_placed_slot)
			if not statement.is_empty():
				var speak := _button(_card_dock,"rx_speak_from_counter",str(statement.caption),
					_emit.bind(str(statement.kind),statement.payload))
				Paper.desk_card(speak,false,false)
				speak.set_drag_forwarding(_drag_payload.bind("speech",_last_placed_slot,speak,"hypothesis"),Callable(),Callable())

func _counter_card_caption() -> String:
	if not _held_card.is_empty():
		return _copy("들고 있는 카드","Card in hand")
	match _last_placed_slot:
		"exterior":
			var index := ["unknown","minimal","moderate","severe"].find(_view.judgments.get("exterior","unknown"))
			return _copy("외관 · ","Wear · ")+str(_grades()[maxi(index,0)])
		"material":
			var index := Surface.MATERIALS.find(_view.judgments.get("material","unknown"))
			return _copy("재질 · ","Material · ")+str(_material_names()[index] if index>=0 else _grades()[0])
		_:
			return _copy("판정 카드","Judgment cards")

func _open_book() -> void:
	_inspecting = true
	_guide = true
	_detail = ""
	_pending_focus = "rx_compare"
	_redraw_reference_page()

func _redraw_reference_page() -> void:
	reference_opened.emit()
	_draw()

func _tool_on_face(slot: String) -> bool:
	for row: Dictionary in _view.tools:
		if row.slot==slot and row.back==_back_face: return true
	return false

func _draw_inspection() -> void:
	var showing_guide := _guide and _detail.is_empty()
	var compare := _button(_lens_nav,"rx_compare",_copy("도감 닫기","Close guide") if showing_guide else _copy("도감 펼치기","Open guide"),_toggle_guide)
	compare.tooltip_text = _copy("도감 닫기","Hide guide") if showing_guide else _copy("도감과 대조","Compare with guide")
	if not card_price_active():
		_button(_lens_nav,"rx_guess_tab",_copy("판정 카드","Cards"),_show_detail.bind("cards"))
	var observed: Dictionary = _view.observations.get(_slot,{})
	if _detail.is_empty():
		if not observed.is_empty() or _guide:
			_label(_plates,"rx_observed_label",_copy("실물 확대","Observed"),15,true)
			_draw_observation(_plates,observed,216)
		if _guide:
			_draw_comparison()
	if _detail not in ["cards","context"]:
		var selectors := _row(_inspection)
		_button(selectors,"rx_models_tab",_copy("모델 도감","Model guide"),_show_detail.bind("models"))
		if card_price_active():
			if not _view.get("prior_checks",[]).is_empty():
				_button(selectors,"rx_prior_checks_tab",_copy("이전 확인","Prior checks"),_show_detail.bind("checks"))
		else:
			_button(selectors,"rx_claim_tab",_copy("고객 주장","Claims"),_show_detail.bind("claims"))
			if not _view.get("trade_history",[]).is_empty():
				_button(selectors,"rx_history_tab",_copy("거래 이력","History"),_show_detail.bind("history"))
	match _detail:
		"cards":
			_draw_judgments(Surface.MATERIALS,_material_names())
			_draw_observation_cards()
			_draw_spoken_record()
		"facts":
			_draw_observation_cards()
			_draw_spoken_record()
		"models":
			for row: Dictionary in _view.reference_models:
				_label(_inspection,"rx_identified_model",_copy("확인한 모델 · ","Identified model · ")+str(row.name))
			_draw_model_index()
		"claims":
			_draw_claims()
		"history":
			_draw_trade_history()
		"checks":
			for check: String in _view.get("prior_checks",[]):
				_label(_inspection,"rx_prior_check",check)
		"context":
			_label(_inspection,"rx_context_heading",_copy("가격을 정하기 전에","Before making an offer"),17,true)
			for line: String in _view.get("trade_context",[]):
				_label(_inspection,"rx_context_entry",line)
			if not _view.claims.is_empty():
				_label(_inspection,"rx_context_claims",_copy("손님 주장","Customer claims"),16,true)
				_draw_claims()
			if not _view.get("trade_history",[]).is_empty():
				_draw_trade_history()

func _draw_claims() -> void:
	if _view.get("consent",{}).has("kind"): _action(_inspection,_view.consent)
	if _view.has("consent_reply"): _label(_inspection,"rx_consent_reply",str(_view.consent_reply))
	for claim: Dictionary in _view.claims:
		_label(_inspection,"rx_claim",str(claim.caption))
		if claim.has("action"): _action(_inspection,claim.action)
	if _view.claims.is_empty() and not _view.has("consent") and not _view.has("consent_reply"):
		_label(_inspection,"rx_no_claim",_copy("기록된 주장이 없습니다.","No recorded claims."))

func _draw_trade_history() -> void:
	_label(_inspection,"rx_history_heading",_copy("이 물품의 과거 거래","Past trades for this item"),17,true)
	for row: Dictionary in _view.trade_history:
		_label(_inspection,"rx_history_receipt",str(row.receipt),15,true)
		if not str(row.facts).is_empty(): _label(_inspection,"rx_history_disclosed",str(row.facts))

func _review_evidence(slot: String) -> void:
	for tool: Dictionary in _view.tools:
		if tool.slot==slot:
			_back_face = bool(tool.back)
			break
	_slot = slot
	_detail = ""
	_draw()

func _toggle_guide() -> void:
	_guide = not _guide or not _detail.is_empty()
	_detail = ""
	if _guide: reference_opened.emit()
	_draw()

func _draw_tool_tray() -> void:
	var tools: Array = []
	for row: Dictionary in _view.tools:
		if row.back==_back_face and (row.acquired or _view.accepted.is_empty()):
			tools.append(row)
	var turnable: bool = _view.get("article_back")!=null
	var per_page := 2
	var pages := maxi(1,ceili(float(tools.size())/per_page))
	_tool_page = clampi(_tool_page,0,pages-1)
	for row: Dictionary in tools.slice(_tool_page*per_page,(_tool_page+1)*per_page):
		var slot := str(row.slot)
		var tool := _button(_tools,"rx_tool_"+slot,str(row.handle),_hold_tool.bind(slot))
		tool.custom_minimum_size.x = 58
		tool.flat = _held_tool!=slot
		tool.tooltip_text = str(row.caption)
		tool.toggle_mode = true
		tool.set_pressed_no_signal(_held_tool==slot)
		_instrument_icon(tool,Art.instrument(slot))
		tool.set_drag_forwarding(_drag_payload.bind("tool",slot,tool),Callable(),Callable())
		if _held_tool==slot:
			_label(_tool_label,"rx_held_tool",_copy("%s · 실물에 대기","%s · Apply to item")%row.caption,15,true)
	if _held_tool.is_empty() and not tools.is_empty():
		_label(_tool_label,"rx_tool_help",_copy("도구를 집어 실물에 대세요.","Pick a tool, then touch the item."),15)
	if pages>1:
		var page := _button(_tools,"rx_tools_next","›",func()->void:
			_tool_page = (_tool_page+1)%pages
			_held_tool = ""
			_draw())
		page.custom_minimum_size.x = 45
		page.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		page.tooltip_text = _copy("다음 도구","Next tools")
	if turnable:
		var turn := _button(_tools,"rx_turn_item",_copy("앞면","Front") if _back_face else _copy("뒷면","Back"),func()->void:
			_back_face = not _back_face
			if not guide_deck_active(): _slot = ""
			_held_tool = ""
			_tool_page = 0
			_draw())
		turn.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		turn.custom_minimum_size.x = 54

func _instrument_icon(button: Button,texture: Texture2D) -> void:
	button.icon = texture
	button.expand_icon = true
	button.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	button.vertical_icon_alignment = VERTICAL_ALIGNMENT_TOP
	button.add_theme_constant_override("icon_max_width",32)
	button.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST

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
		if observed.get("is_surface",false):
			_mount_observation_lens(sample_image,observed.get("context",{}),false)
	# Keep the 192 px comparison plate stable at large reading sizes.
	# A long localized observation remains fully readable in its own scroll.
	var caption_parent: Control = parent
	var texture_present: bool = observed.get("texture")!=null
	if texture_present:
		var spacer := Control.new()
		spacer.mouse_filter = Control.MOUSE_FILTER_IGNORE
		spacer.custom_minimum_size.y = 76
		parent.add_child(spacer)
	if texture_present:
		var reading := ScrollContainer.new()
		reading.name = "rx_observation_reading"
		reading.custom_minimum_size.y = 61
		reading.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		reading.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
		reading.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
		reading.follow_focus = true
		reading.focus_mode = Control.FOCUS_ALL
		parent.add_child(reading)
		caption_parent = reading
	_label(caption_parent,"rx_observation",str(observed.caption),14,true)
	_draw_fact_action(_evidence,slot,observed,true)

func _draw_observation_cards() -> void:
	_label(_inspection,"rx_fact_heading",_copy("관찰과 공개","Observations and disclosure"),17,true)
	if _view.observations.is_empty():
		_label(_inspection,"rx_no_facts",_copy("아직 확인한 단서가 없습니다.","No observations yet."))
	for slot: String in _view.observations:
		var fact: Dictionary = _view.observations[slot]
		var row := _row(_inspection)
		var title := _button(row,"rx_review_"+slot,str(fact.short_caption),_review_evidence.bind(slot))
		title.alignment = HORIZONTAL_ALIGNMENT_LEFT
		_tool_icon(title,Art.PAPER)
		_draw_fact_action(row,slot,fact,false)

func _draw_spoken_record() -> void:
	var statements: Array = _view.get("public_statements",[])
	if statements.is_empty(): return
	_label(_inspection,"rx_public_record",_copy("손님에게 한 말","Spoken at the counter"),17,true)
	for event: Dictionary in statements:
		_label(_inspection,"rx_public_record_line",str(event.caption),15,bool(event.active))

func _draw_fact_action(parent: Control,slot: String,fact: Dictionary,full: bool) -> void:
	var row := _row(parent) if full else parent
	if fact.get("reobserve",false):
		_label(row,"rx_fact_stale_"+slot,_copy("다시 확인 필요","Recheck needed"),14)
	elif fact.get("public",false):
		_label(row,"rx_fact_shared_"+slot,_copy("말한 관찰","Spoken fact"),14,true)
	elif _view.accepted.is_empty() and fact.get("selected",false):
		_button(row,"rx_unqueue_"+slot,_copy("제안 공개 예약 취소","Cancel queued disclosure"),
			_emit.bind("alpha_card_toggle",{"slot":slot,"selected":false}))
	else:
		_label(row,"rx_fact_private_"+slot,_copy("비공개","Private"),14)
	if not card_price_active() or not looking_down():
		for action: Dictionary in fact.get("speech",[]):
			_speech_button(row,action)

func _speech_button(parent: Control,action: Dictionary) -> void:
	var button := _button(parent,str(action.id),str(action.caption),_emit.bind(str(action.kind),action.payload))
	if action.payload.op=="withdraw": return
	button.tooltip_text = _copy("누르거나 대화로 끌어 발언","Press or drag to the dialogue to speak")
	button.set_drag_forwarding(_drag_payload.bind("speech",str(action.payload.slot),button,str(action.payload.statement_kind)),Callable(),Callable())

func _draw_comparison() -> void:
	if _material not in Surface.MATERIALS:
		_material = Surface.MATERIALS[0]
	var spread := _row(_guide_page)
	spread.add_theme_constant_override("separation",20)
	var sample := Surface.rx_texture(Surface.reference_sample(_material,_reference_grade,_variant))
	if sample!=null:
		var plate := _texture(spread,sample,192)
		plate.name = "rx_reference_sample"
		plate.custom_minimum_size.x = 192
	var print_column := VBoxContainer.new()
	print_column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	spread.add_child(print_column)
	_label(print_column,"rx_reference_label",_copy("도감 표본","Guide sample"),15,true)
	if sample==null:
		_label(print_column,"rx_reference_missing",_copy("표본 없음","No sample"))
	var family_name := str(_material_names()[Surface.MATERIALS.find(_material)])
	_label(print_column,"rx_sample_condition",family_name+" · "+str(_grades()[_reference_grade+1]),14)
	_label(print_column,"rx_sample_page","%d / 4"%(_variant+1),14)
	var family := _picker(_variants,"rx_reference_family",Surface.MATERIALS,_material_names(),_material,func(value:String)->void:
		_material = value
		_redraw_reference_page())
	family.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var grade := _picker(_variants,"rx_grade_picker",["0","1","2"],_grades().slice(1),str(_reference_grade),func(value:String)->void:
		_select_reference_grade(value.to_int()))
	grade.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var next_sample := _button(_variants,"rx_reference_next",_copy("다음","Next"),func()->void:
		_variant = (_variant+1)%4
		_redraw_reference_page())
	next_sample.tooltip_text = _copy("다른 도감 표본","Next guide sample")

func _select_reference_grade(grade: int) -> void:
	_reference_grade = grade
	_draw()

func _show_detail(detail: String) -> void:
	_detail = "" if _detail==detail else detail
	_lens.scroll_vertical = 0
	_draw()
	_scroll_detail.call_deferred()

func _scroll_detail() -> void:
	var first := find_child("rx_exterior" if _detail=="cards" else "rx_model_index",true,false) as Control
	if is_instance_valid(first) and _lens.is_ancestor_of(first):
		_lens.ensure_control_visible(first)

func _draw_judgments(families: Array,material_names: Array) -> void:
	var judgments: Dictionary = _view.judgments
	var heading := _label(_inspection,"rx_judgment_privacy",_copy("내 판단 · 비공개","My judgment · Private"),17,true)
	heading.tooltip_text = _copy("판정 카드를 놓은 뒤, 말할 판단만 따로 고르세요.","Choose a judgment, then decide whether to say it.")
	_judgment_cards("exterior",_copy("외관","Wear"),["unknown","minimal","moderate","severe"],_grades(),str(judgments.get("exterior","unknown")),4)
	_judgment_cards("material",_copy("재질","Material"),["unknown"]+families,[_grades()[0]]+material_names,str(judgments.get("material","unknown")),3)
	for guess: Dictionary in _view.hypotheses:
		_judgment_cards(str(guess.slot),str(guess.caption),["unknown","serviceable","inoperable"],
			[_grades()[0],_copy("작동","Works"),_copy("작동 이상","Faulty")],str(guess.judgment),3)

func _judgment_cards(slot: String,caption: String,values: Array,captions: Array,current: String,columns: int) -> void:
	var group := VBoxContainer.new()
	group.name = "rx_"+slot if slot in ["exterior","material"] else "rx_guess_"+slot
	group.add_theme_constant_override("separation",4)
	(_card_mat if card_price_active() else _inspection).add_child(group)
	group.set_drag_forwarding(Callable(),
		func(at:Vector2,data:Variant)->bool:
			return _can_drop(at,data,"judgment") and data.get("slot")==slot and data.get("choice") in values,
		func(at:Vector2,data:Variant)->void:
			if _can_drop(at,data,"judgment") and data.get("slot")==slot and data.get("choice") in values:
				_receive_drop(at,data,"judgment"))
	var current_index := values.find(current)
	var placed := _card_value(slot,current) if card_price_active() else (str(captions[current_index]) if current_index>=0 else str(captions[0]))
	_label(group,"rx_private_"+slot,caption+"  ·  "+placed,15,true)
	var row: HBoxContainer
	for index: int in range(values.size()):
		if index%columns==0: row = _row(group)
		var value := str(values[index])
		var selected := current==value
		var held: bool = _held_card.get("slot") == slot and _held_card.get("choice") == value
		var card := _button(row,"rx_judge_"+slot+"_"+value,str(captions[index]),_pick_card.bind(slot,value))
		card.toggle_mode = true
		card.set_pressed_no_signal(selected or held)
		card.tooltip_text = _copy("선택해 집기, 판정 칸에 놓기","Pick up, then place on the judgment mat")
		card.disabled = not _view.accepted.is_empty()
		Paper.desk_card(card,selected,held)
		card.set_drag_forwarding(_drag_payload.bind("judgment",slot,card,value),Callable(),Callable())
	var actions: Array = _view.get("judgment_speech",{}).get(slot,[])
	if _held_card.get("slot") == slot:
		var place_card := _button(group,"rx_place_judgment_"+slot,_copy("판정 칸에 놓기","Place on judgment mat"),_place_card.bind(slot))
		Paper.desk_card(place_card,true,true)
	if not card_price_active() and not actions.is_empty():
		var choices := _row(group)
		for action: Dictionary in actions: _speech_button(choices,action)

func _draw_model_index() -> void:
	var index: Array = _view.get("model_index",[])
	if index.is_empty(): return
	var model_ids: Array = [""]
	var names: Array = [_copy("모델 도감 펼치기","Browse model guide")]
	for option: Dictionary in index:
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
		picker.get_popup().set_item_metadata(i,values[i])
	picker.select(maxi(0,values.find(current)))
	picker.item_selected.connect(func(index:int)->void: choose.call(str(values[index])))
	parent.add_child(picker)
	return picker

func _guide_picker(parent: Control,id: String,values: Array,names: Array,current: String,choose: Callable) -> OptionButton:
	var picker := _picker(parent,id,values,names,current,choose)
	picker.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	picker.alignment = HORIZONTAL_ALIGNMENT_LEFT
	_style_guide_tab(picker)
	var popup := picker.get_popup()
	var sheet := StyleBoxFlat.new()
	sheet.bg_color = Color("#decbab")
	sheet.border_color = Color("#857255")
	sheet.set_border_width_all(2)
	for side: Side in [SIDE_LEFT,SIDE_TOP,SIDE_RIGHT,SIDE_BOTTOM]:
		sheet.set_content_margin(side,8.0)
	popup.add_theme_stylebox_override("panel",sheet)
	var highlight := StyleBoxFlat.new()
	highlight.bg_color = Color("#bdab8d")
	popup.add_theme_stylebox_override("hover",highlight)
	popup.add_theme_color_override("font_color",PAPER_INK)
	popup.add_theme_color_override("font_hover_color",PAPER_INK)
	popup.add_theme_constant_override("v_separation",12)
	return picker

func _style_guide_tab(button: Button) -> void:
	Paper.ink_action(button,true)
	for state: String in ["normal","hover","pressed"]:
		var tab := button.get_theme_stylebox(state) as StyleBoxFlat
		tab.bg_color = Color("#cfb896") if state=="normal" else Color("#e2cfac")

func card_price_active() -> bool:
	return not _view.get("card_price",{}).is_empty()

func _card_word(key: String) -> String:
	return CardPriceCopy.text(key,str(_view.language))

func _card_value(slot: String,value: String) -> String:
	if slot=="identity" and value!="unknown":
		if guide_deck_active():
			return str(_view.get("identity_names",{}).get(value,_copy("모델 정보 없음","Model unavailable")))
		for model: Dictionary in _view.get("model_index",[]):
			if model.id==value: return str(model.caption)
	var word := _card_word(value)
	return value if word.is_empty() else word

func _card_topic(slot: String) -> String:
	var word := _card_word(slot)
	return str(_view.observations.get(slot,{}).get("short_caption",slot)) if word.is_empty() else word

func _open_card_category(slot: String) -> void:
	_card_category = "" if _card_category==slot else slot
	_held_card = {}
	_draw()

func _select_card_model(value: String) -> void:
	_model_candidate = value
	_held_card = {}
	_draw()

func _draw_card_mat() -> void:
	var slots: Dictionary = _view.card_slots
	_label(_card_mat,"rx37_private_report",_copy("개인 감정서","Private appraisal"),18,true)
	var slot_order := ["identity","material","exterior","function_detail","condition_detail","basic_function_v1",
		"batch_detail","f3_configuration","f3_part_a","f3_part_b"]
	var choice_row: HBoxContainer
	var index := 0
	for slot: String in slot_order:
		if not slots.has(slot): continue
		if index%2==0: choice_row = _row(_card_mat)
		index += 1
		var judgment := str(_view.judgments.get(slot,"unknown"))
		var caption := _card_topic(slot)
		if judgment!="unknown": caption += " · "+_card_value(slot,judgment)
		var label := _button(choice_row,"rx37_category_"+slot,caption,_open_card_category.bind(slot))
		label.toggle_mode = true
		label.set_pressed_no_signal(_card_category==slot)
		Paper.desk_card(label,judgment!="unknown",_card_category==slot)
	if _view.get("consent",{}).has("kind"):
		_action(_card_mat,_view.consent)
	elif _view.has("consent_reply"):
		_label(_card_mat,"rx37_consent",str(_view.consent_reply),14)
	if not slots.has(_card_category): return
	var values: Array = slots[_card_category].duplicate()
	if _card_category=="identity":
		var ids: Array = [""]
		var captions: Array = [_copy("도감에서 후보 고르기","Choose a guide model")]
		for model: Dictionary in _view.get("model_index",[]):
			ids.append(model.id)
			captions.append(model.caption)
		_picker(_card_mat,"rx37_model_choice",ids,captions,_model_candidate,_select_card_model)
		values = ["unknown"]
		if not _model_candidate.is_empty(): values.append(_model_candidate)
	var labels: Array = []
	for value: String in values: labels.append(_card_value(_card_category,value))
	_judgment_cards(_card_category,_card_topic(_card_category),values,labels,
		str(_view.judgments.get(_card_category,"unknown")),3)

func _speech_choices(kind: String,slot: String) -> Array:
	return _view.get("judgment_speech",{}).get(slot,[]) if kind=="hypothesis" else _view.observations.get(slot,{}).get("speech",[])

func _choose_prepared(mode: String) -> void:
	_prepared_mode = mode
	_card_page = 0
	_draw()

func _toggle_card_evidence(slot: String) -> void:
	_omit_evidence[slot] = not _omit_evidence.get(slot,false)
	_draw()

func _draw_prepared_cards() -> void:
	var judgments: Dictionary = _view.judgments
	var facts: Dictionary = _view.observations
	var tabs := _row(_prepared)
	var copies := {
		"hypothesis":_copy("판단 카드","Judgments"), "fact":_copy("관찰 카드","Observations"),
		"log":_copy("공개 기록","Spoken record"),
	}
	var modes := ["hypothesis","fact"]
	if not _view.get("public_statements",[]).is_empty(): modes.append("log")
	for mode: String in modes:
		var tab := _button(tabs,"rx37_tab_"+mode,str(copies[mode]),_choose_prepared.bind(mode))
		tab.toggle_mode = true
		tab.set_pressed_no_signal(_prepared_mode==mode)
	if _prepared_mode=="log":
		_draw_spoken_page()
		return
	var kind := _prepared_mode
	var slots: Array = facts.keys() if kind=="fact" else judgments.keys()
	if kind=="hypothesis":
		for slot: String in _view.get("judgment_speech",{}):
			if not slot in slots: slots.append(slot)
	if slots.is_empty():
		var caption := _copy("아직 관찰 카드가 없습니다.","No observations yet.") if kind=="fact" else _copy("감정서에 놓은 카드가 없습니다.","No judgments on the appraisal yet.")
		_label(_prepared,"rx37_empty_cards",caption,14)
		return
	var per_page := 3
	var pages := ceili(float(slots.size())/per_page)
	_card_page = clampi(_card_page,0,pages-1)
	var page: Array = slots.slice(_card_page*per_page,(_card_page+1)*per_page)
	for slot: String in page:
		_draw_prepared_card(kind,slot)
	_card_page_control(pages)
	if page.any(func(slot: String)->bool: return not _speech_action(kind,slot).is_empty()):
		var target := _button(_present_target,"rx37_present_target",_copy("카드를 손님에게 놓기","Lay card before customer"),func()->void:
			for slot: String in page:
				var card := find_child("rx37_present_"+kind+"_"+slot,true,false) as Button
				if is_instance_valid(card) and not card.disabled:
					card.grab_focus()
					break)
		target.set_drag_forwarding(Callable(),_can_drop.bind("speech"),_receive_drop.bind("speech"))

func _draw_spoken_page() -> void:
	var events: Array = _view.get("public_statements",[]).duplicate()
	events.reverse()
	var per_page := 3
	var pages := maxi(1,ceili(float(events.size())/per_page))
	_card_page = clampi(_card_page,0,pages-1)
	for event: Dictionary in events.slice(_card_page*per_page,(_card_page+1)*per_page):
		_label(_prepared,"rx37_statement",str(event.caption),15,bool(event.active))
	_card_page_control(pages)

func _card_page_control(pages: int) -> void:
	if pages<=1: return
	var advance := _button(_prepared,"rx37_more_cards",_copy("다음 카드 · %d/%d","More cards · %d/%d")%[_card_page+1,pages],func()->void:
		_card_page = (_card_page+1)%pages
		_draw())
	advance.size_flags_horizontal = Control.SIZE_SHRINK_END

func _draw_prepared_card(kind: String,slot: String) -> void:
	var row := _row(_prepared)
	var choices := _speech_choices(kind,slot)
	var selected := _speech_action(kind,slot)
	var topic := _card_topic(slot)
	var title := topic
	if kind=="hypothesis":
		var value := str(_view.judgments.get(slot,"unknown"))
		title += " · "+_card_value(slot,value)
	var card_id := "rx37_present_"+kind+"_"+slot
	if selected.is_empty():
		var resting := _button(row,card_id,title,Callable())
		resting.disabled = true
		Paper.desk_card(resting,true,false)
	else:
		var presentation := selected.duplicate()
		presentation["id"] = card_id
		presentation["caption"] = title
		_speech_button(row,presentation)
		var button := row.get_node(card_id) as Button
		Paper.desk_card(button,true,false)
		var fact_line := str(_view.observations.get(slot,{}).get("caption","")) if kind=="fact" else ""
		button.tooltip_text = (fact_line+" · " if not fact_line.is_empty() else "")+str(selected.caption)+" · "+_copy("클릭 또는 손님에게 놓기","Press or lay before the customer")
	if kind=="hypothesis" and _view.card_evidence.has(slot) and not choices.is_empty():
		var attached: bool = not _omit_evidence.get(slot,false)
		var source := _button(row,"rx37_source_"+slot,_copy("근거 포함","With evidence") if attached else _copy("근거 제외","Without evidence"),_toggle_card_evidence.bind(slot))
		source.tooltip_text = _copy("함께 공개할 근거 · ","Evidence shown · ")+_card_topic(str(_view.card_evidence[slot]))
		source.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	for action: Dictionary in choices:
		if action.payload.op=="withdraw":
			var undo := _button(row,"rx37_withdraw_"+kind+"_"+slot,_copy("철회","Withdraw"),_emit.bind(str(action.kind),action.payload))
			undo.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
			break

func guide_deck_active() -> bool:
	return bool(_view.get("guide_deck",false))

func _guide_chapters() -> Array[String]:
	var slots: Dictionary = _view.card_slots
	var chapters: Array[String] = []
	if slots.has("material") or slots.has("exterior"): chapters.append("surface")
	for slot: String in ["identity","function_detail","condition_detail","basic_function_v1",
		"f3_configuration","batch_detail","f3_part_a","f3_part_b"]:
		if slots.has(slot): chapters.append(slot)
	chapters.append("marking")
	return chapters

func _chapter_title(chapter: String) -> String:
	match chapter:
		"surface": return _copy("표면 도감","Surface guide")
		"identity": return _copy("식별·기록","Identification & records")
		"marking": return _copy("각인","Markings")
		_: return _card_topic(chapter)

func _turn_chapter(direction: int) -> void:
	var chapters := _guide_chapters()
	if not chapters.is_empty():
		_select_chapter(chapters[posmod(chapters.find(_book_chapter)+direction,chapters.size())])

func _select_chapter(chapter: String) -> void:
	if chapter not in _guide_chapters(): return
	_book_chapter = chapter
	_detail = ""
	_redraw_reference_page()

func _select_material(material: String) -> void:
	if material not in Surface.REFERENCE_MATERIALS: return
	_material = material
	_redraw_reference_page()

func _open_surface_grade(grade: int) -> void:
	_reference_grade = grade
	_surface_expanded = true
	_redraw_reference_page()

func _toggle_surface_spread() -> void:
	_surface_expanded = not _surface_expanded
	_redraw_reference_page()

func _turn_surface(part: String) -> void:
	match part:
		"material":
			var family := Surface.REFERENCE_MATERIALS
			_select_material(str(family[(family.find(_material)+1)%family.size()]))
			return
		"exterior":
			_open_surface_grade((_reference_grade+1)%3)
			return
		"print": _variant = (_variant+1)%4
	_redraw_reference_page()

func _draw_guide_inspection() -> void:
	var chapters := _guide_chapters()
	if not chapters.is_empty() and _book_chapter not in chapters: _book_chapter = chapters[0]
	var title := _label(_lens_nav,"rx_paf1_guide_title",_copy("감정 도감","Guide"),14,true)
	title.autowrap_mode = TextServer.AUTOWRAP_OFF
	title.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	title.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	if chapters.size()>1:
		_guide_arrow(_lens_nav,"rx371_chapter_back","‹",_copy("이전 장","Previous chapter"),_turn_chapter.bind(-1))
	if not chapters.is_empty():
		var names := chapters.map(_chapter_title)
		var chapter := _guide_picker(_lens_nav,"rx375_chapter_index",chapters,names,_book_chapter,_select_chapter)
		chapter.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		chapter.accessibility_name = _copy("도감 장","Guide chapter")
	if chapters.size()>1:
		_guide_arrow(_lens_nav,"rx371_chapter_next","›",_copy("다음 장","Next chapter"),_turn_chapter.bind(1))
	_draw_guide_observations(chapters)
	match _book_chapter:
		"surface": _draw_surface_leaf()
		"identity": _draw_identification_leaf()
		"marking": _guide_book.draw_marking(_guide_page,str(_view.language),_guide_picker,_redraw_reference_page)
		"": pass
		_: _draw_supported_leaf()

func _guide_arrow(parent: Control,id: String,caption: String,hint: String,callback: Callable) -> Button:
	var control := _button(parent,id,caption,callback)
	_style_guide_tab(control)
	control.custom_minimum_size.x = 44.0
	control.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	control.tooltip_text = hint
	control.accessibility_name = hint
	return control

func _draw_guide_observations(chapters: Array[String]) -> void:
	var slots: Array = [""]
	var names: Array = [_copy("실물 관찰","Item observations")]
	for tool: Dictionary in _view.tools:
		var slot := str(tool.slot)
		if slot in slots: continue
		slots.append(slot)
		var fact: Dictionary = _view.observations.get(slot,{})
		var state := _copy("미확인","Unchecked")
		if fact.get("current",false): state = _copy("현재","Current")
		elif not fact.is_empty(): state = _copy("이전","Earlier")
		names.append("%s · %s"%[tool.handle,state])
	if not _view.get("prior_checks",[]).is_empty():
		slots.append("prior")
		names.append(_copy("이전 방문 기록","Past visit records"))
	var pick := _guide_picker(_observation_nav,"rx375_observation_index",slots,names,_slot,_select_guide_observation)
	pick.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	pick.accessibility_name = _copy("실물 관찰 기록","Item observation record")
	var related := _related_chapter(_slot)
	if related in chapters and related!=_book_chapter:
		var link := _button(_observation_nav,"rx375_related_chapter",_copy("관련 장","Guide"),_select_chapter.bind(related))
		_style_guide_tab(link)
		link.size_flags_horizontal = Control.SIZE_SHRINK_END
		link.custom_minimum_size.x = 74
		link.autowrap_mode = TextServer.AUTOWRAP_OFF
		link.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		link.tooltip_text = _chapter_title(related)
	if _slot=="prior" and slots.has("prior"):
		var notes: Array = _view.prior_checks
		_prior_leaf = clampi(_prior_leaf,0,notes.size()-1)
		_label(_plates,"rx375_prior_heading",_copy("이전 방문에서 한 발언","Earlier visit statement"),15,true)
		_label(_plates,"rx_prior_check",str(notes[_prior_leaf]),14)
		if notes.size()>1:
			var pages := _row(_plates)
			_guide_arrow(pages,"rx375_prior_back","‹",_copy("이전 기록","Previous record"),_turn_prior.bind(-1))
			_label(pages,"rx375_prior_page","%d/%d"%[_prior_leaf+1,notes.size()],14)
			_guide_arrow(pages,"rx375_prior_next","›",_copy("다음 기록","Next record"),_turn_prior.bind(1))
		return
	var observed: Dictionary = _view.observations.get(_slot,{})
	if observed.get("current",false):
		var title := _copy("현재 실물 관찰","Current item observation")
		if _slot in Marks.SLOTS:
			title = _copy("현재 추출한 각인","Current extracted mark")
		_label(_plates,"rx_observed_label",title,15,true)
		_draw_observation_source(_slot,observed)
	elif not observed.is_empty():
		_label(_plates,"rx_observed_label",_copy("이전 관찰","Earlier observation"),15,true)
		_label(_plates,"rx371_stale_reading",str(observed.caption),14)
		_label(_plates,"rx375_stale_notice",_copy("현재 근거로 발췌할 수 없습니다.","Unavailable as current evidence."),14)
	else:
		_label(_plates,"rx_observe_hint",_copy("미확인 · 물건에 도구를 대보세요.","Unchecked · Apply a tool to the item."),14)
		if _book_chapter=="marking" and not _view.tools.any(func(tool: Dictionary)->bool: return tool.slot in Marks.SLOTS):
			_label(_plates,"rx_paf1_mark_unsupported",_copy("이 물품에는 지원되는 각인 판독이 없습니다.",
				"No supported mark reading for this item."),14)

func _select_guide_observation(slot: String) -> void:
	_slot = slot
	_held_tool = ""
	_draw()

func _turn_prior(direction: int) -> void:
	_prior_leaf = posmod(_prior_leaf+direction,_view.prior_checks.size())
	_draw()

func _related_chapter(slot: String) -> String:
	if slot in Surface.SLOTS: return "surface"
	if slot in Marks.SLOTS: return "marking"
	return slot

func _surface_card(slot: String,grade: int) -> Dictionary:
	var sample := Surface.rx_texture(Surface.reference_sample(_material,grade,_variant))
	var value := _material if slot=="material" else str(WEAR_GRADES[grade])
	var card := _deck_card("hypothesis",slot,value,sample)
	card.texture = sample
	card["origin"] = {"material":_material,"grade":grade,"variant":_variant}
	return card

func _surface_print(parent: Control,id: String,grade: int,extent: Vector2) -> void:
	var card := _surface_card("exterior",grade)
	if card.texture==null:
		_label(parent,id,_copy("표본 없음","Print unavailable"),14)
	elif _material in Surface.MATERIALS and _view.card_slots.has("exterior"):
		_reference_card(parent,id,card,extent,true)
	else:
		var fixed_print := _texture(parent,card.texture,extent.y)
		fixed_print.name = "rx_reference_sample" if id=="rx371_surface_exterior" else id
		fixed_print.custom_minimum_size.x = extent.x

func _draw_surface_leaf() -> void:
	var names := Surface.REFERENCE_MATERIALS.map(func(family: String)->String:
		return CardPriceCopy.text(family,str(_view.language)))
	var picker := _guide_picker(_guide_page,"rx375_material_index",Surface.REFERENCE_MATERIALS,names,_material,_select_material)
	picker.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	picker.accessibility_name = _copy("표본 재질","Print material")
	var can_file: bool = _material in Surface.MATERIALS and _view.card_slots.has("material")
	if _surface_expanded:
		var spread := _row(_guide_page)
		spread.add_theme_constant_override("separation",12)
		_surface_print(spread,"rx371_surface_exterior",_reference_grade,Vector2(192,192))
		var legend := VBoxContainer.new()
		legend.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		legend.mouse_filter = Control.MOUSE_FILTER_IGNORE
		spread.add_child(legend)
		_label(legend,"rx_reference_label",_copy("대표 표본","Reference print"),14,true)
		_label(legend,"rx_sample_condition","%s · %s · %d/4"%[_card_value("material",_material),
			_card_value("exterior",WEAR_GRADES[_reference_grade]),_variant+1],14)
		_label(legend,"rx375_surface_note",CardPriceCopy.surface_note(_material,str(_view.language)),14)
		if can_file:
			_reference_card(legend,"rx371_surface_material",_surface_card("material",_reference_grade),Vector2(126,54))
	else:
		var comparison := _row(_guide_page)
		for grade: int in WEAR_GRADES.size():
			var column := VBoxContainer.new()
			column.mouse_filter = Control.MOUSE_FILTER_IGNORE
			column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			comparison.add_child(column)
			_surface_print(column,"rx375_wear_print_"+WEAR_GRADES[grade],grade,Vector2(112,96))
			var open := _button(column,"rx375_expand_"+WEAR_GRADES[grade],
				_card_value("exterior",WEAR_GRADES[grade]),_open_surface_grade.bind(grade))
			open.custom_minimum_size.y = 44
			open.tooltip_text = _copy("흔적의 크기와 분포를 확대해 비교","Enlarge and compare the spread of marks")
		var legend := _row(_guide_page)
		var page := _label(legend,"rx_reference_label",_copy("대표 표본 · %d/4","Reference prints · %d/4")%(_variant+1),14,true)
		page.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		if can_file:
			var material := _reference_card(legend,"rx371_surface_material",_surface_card("material",_reference_grade),Vector2(150,48))
			material.size_flags_horizontal = Control.SIZE_SHRINK_END
	if _material in Surface.REFERENCE_ONLY:
		_label(_guide_page,"rx_paf1_material_reference_only",_copy("참고 표본 · 읽기 전용","Reference prints · Read only"),14)
	_guide_arrow(_variants,"rx371_turn_material","›",_copy("다음 재질","Next material"),_turn_surface.bind("material"))
	if _surface_expanded:
		_guide_arrow(_variants,"rx371_turn_grade","›",_copy("다음 외관 등급","Next wear grade"),_turn_surface.bind("exterior"))
		_button(_variants,"rx375_compare",_copy("비교","Compare"),_toggle_surface_spread)
	_button(_variants,"rx_reference_next",_copy("표본 %d/4 ›","Print %d/4 ›")%(_variant+1),_turn_surface.bind("print"))

func _draw_identification_leaf() -> void:
	var candidates: Array = _view.get("identity_candidates",[])
	var marks := PackedStringArray()
	for slot: String in ["casing_detail","batch_detail"]:
		var reading: Dictionary = _view.observations.get(slot,{})
		if reading.get("current",false):
			marks.append(str(reading.caption))
	if not marks.is_empty():
		_label(_guide_page,"rx375_marking_reading",_copy("현재 표식 · ","Current mark · ")+" / ".join(marks),14,true)
	if candidates.is_empty():
		_label(_guide_page,"rx375_unidentified",_copy("미식별","Unidentified"),17,true)
		_label(_guide_page,"rx375_identity_limit",_copy(
			"획득한 식별 단서나 이전 모델 기록이 없습니다. 판단을 보류할 수 있습니다.",
			"No acquired identification or earlier model record. You can defer judgment."),15)
		return
	_identity_leaf = clampi(_identity_leaf,0,candidates.size()-1)
	var candidate: Dictionary = candidates[_identity_leaf]
	var source := str(candidate.source)
	var record_status := str(candidate.get("record_status",""))
	var origin := _identity_origin(source,record_status)
	_label(_guide_page,"rx375_identity_origin",origin,14,true)
	var row := _row(_guide_page)
	var card := _deck_card("hypothesis","identity",str(candidate.id),candidate.texture)
	card["origin"] = {"identification":source}
	if not record_status.is_empty(): card.origin["record_status"] = record_status
	card["kind_label"] = _copy("수동 모델 가설","Manual model hypothesis")
	# A historical text candidate must never borrow current artwork for the same name.
	card.texture = candidate.texture
	var source_button := _reference_card(row,"rx371_model_plate",card,Vector2(180,56))
	source_button.tooltip_text += " · "+origin
	_label(_guide_page,"rx375_identity_limit",_copy("진위·개체 동일성은 미확인입니다.",
		"Authenticity and individual identity remain open."),14)
	if not str(candidate.note).is_empty():
		_label(_guide_page,"rx375_identity_reference",str(candidate.note),14)
	if candidates.size()>1:
		var names := candidates.map(func(entry: Dictionary)->String:
			return "%s · %s"%[entry.caption,_identity_origin(str(entry.source),str(entry.get("record_status","")))])
		var ids := range(candidates.size()).map(func(index: int)->String: return str(index))
		var picker := _guide_picker(_variants,"rx375_acquired_candidates",ids,names,str(_identity_leaf),_select_identity_candidate)
		picker.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		picker.accessibility_name = _copy("획득 단서와 이전 기록","Acquired clues and earlier records")

func _select_identity_candidate(index: String) -> void:
	_identity_leaf = int(index)
	_draw()

func _identity_origin(source: String,record_status: String="") -> String:
	var caption := ""
	match source:
		"current_identity": caption = _copy("획득한 현재 식별 관찰","Acquired current identification")
		"prior_fact": caption = _copy("이전 방문 관찰 기록","Earlier visit observation")
		"prior_hypothesis": caption = _copy("이전 방문 모델 가설","Earlier visit hypothesis")
		"recorded_fact": caption = _copy("제시 기록 · 관찰","Spoken record · Observation")
		"recorded_hypothesis": caption = _copy("제시 기록 · 가설","Spoken record · Hypothesis")
		"private_hypothesis": caption = _copy("기존 개인 모델 가설","Existing private model hypothesis")
	match record_status:
		"withdrawn": caption += _copy(" · 발언 철회됨"," · Statement withdrawn")
		"replaced": caption += _copy(" · 이후 발언으로 대체됨"," · Superseded by later statement")
	return caption

func _draw_supported_leaf() -> void:
	var function_page := _book_chapter in FUNCTION_SLOTS
	var heading := _copy("작동 판정 기준","Function criteria") if function_page else _copy("참고 기준","Reference criteria")
	_label(_guide_page,"rx375_reference_criteria",heading,15,true)
	var values: Array = _view.card_slots.get(_book_chapter,[])
	var count := 0
	for value: String in values:
		if value=="unknown": continue
		var line := _row(_guide_page)
		var card := _deck_card("hypothesis",_book_chapter,value)
		card.topic = ""
		var id := "rx371_supported_plate" if count==0 else "rx375_criterion_"+value
		var source := _reference_card(line,id,card,Vector2(112,48) if function_page else Vector2(154,52))
		source.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
		var criterion := CardPriceCopy.guide_criterion(value,str(_view.language))
		if not criterion.is_empty():
			var meaning := _label(line,"rx375_meaning_"+value,criterion,14)
			meaning.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
			source.tooltip_text += " · "+criterion
		count += 1
	var limit := _copy("미확인 · 발췌할 판독값이 없습니다.","Unchecked · No reading available to extract.")
	if count>0:
		if function_page:
			limit = _copy("내부 상태는 확인 범위 밖입니다.","Internal condition remains unknown.")
		else:
			limit = _copy("실물에서 얻은 관찰과 대조하세요.","Compare with the reading taken from the item.")
	_label(_guide_page,"rx375_criteria_limit",limit,14)
	_label(_guide_page,"rx375_defer",_copy("미확인 · 판단 보류","Unchecked · Defer judgment"),14)

func _draw_observation_source(slot: String,observation: Dictionary) -> void:
	var card := _deck_card("fact",slot,str(observation.value),observation.get("texture"))
	var id := "rx371_observed_"+slot
	if slot in Marks.SLOTS:
		var picture: Texture2D = observation.get("texture")
		card.title = str(observation.get("value",observation.get("caption","")))
		if picture!=null:
			card.texture = picture
			var print_card := _reference_card(_plates,id,card,Vector2(216,120),true)
			sample_image = print_card.get_meta("plate_control") as TextureRect
			sample_image.name = "rx_paf1_extracted_image"
		else:
			_reference_card(_plates,id,card,Vector2(216,58))
		_label(_plates,"rx_paf1_extracted_text",card.title,16,true)
		_label(_plates,"rx_paf1_extracted_limit",_copy("관찰한 문자 · 제조사와 진위 미확인",
			"Observed characters · Maker and authenticity unchecked"),14)
		return
	if observation.get("texture")!=null:
		var source := _reference_card(_plates,id,card,Vector2(216,216),true)
		source.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		sample_image = source.get_meta("plate_control") as TextureRect
		sample_image.name = "rx_observed_sample"
		if observation.is_surface:
			_mount_observation_lens(sample_image,observation.get("context",{}),true)
	else:
		card.title = str(observation.caption)
		var function_reading := slot in FUNCTION_SLOTS
		card.topic = "" if function_reading else card.kind_label
		_reference_card(_plates,id,card,Vector2(214,52) if function_reading else Vector2(214,74))
		return
	_label(_evidence,"rx_observation",str(observation.caption),14,true)

func _mount_observation_lens(image: TextureRect,context: Dictionary,inside_lens: bool) -> void:
	var lens := ShaderMaterial.new()
	lens.shader = LENS_GLASS
	image.material = lens
	image.clip_children = CanvasItem.CLIP_CHILDREN_AND_DRAW
	SurfaceContext.mount(image,context,inside_lens)

func _deck_card(kind: String,slot: String,value: String,texture: Texture2D=null) -> Dictionary:
	var key := "%s/%s/%s"%[kind,slot,value]
	var filed: Dictionary = _reference_faces.get(key,{})
	if texture==null: texture = filed.get("texture")
	if texture==null and filed.is_empty() and kind=="hypothesis":
		if slot=="material":
			texture = Surface.rx_texture(Surface.reference_sample(value,0,0))
		elif slot=="identity":
			for entry: Dictionary in _view.get("identity_candidates",[]):
				if entry.id==value and entry.source=="current_identity":
					texture = entry.texture
					break
	var kind_label := _copy("관찰 사실","Observation") if kind=="fact" else _copy("도감 가설","Guide hypothesis")
	var topic := _card_topic(slot)
	var title := _card_value(slot,value)
	return {"key":key,"kind":kind,"slot":slot,"value":value,"topic":topic,"kind_label":kind_label,
		"title":title,"summary":"%s · %s"%[topic,title],"texture":texture,"origin":filed.get("origin",{})}

func _guide_source_caption(card: Dictionary) -> String:
	var origin: Dictionary = card.get("origin",{})
	if origin.has("material"):
		return _copy("대표 표본 · %s · %s · %d/4","Reference print · %s · %s · %d/4")%[
			_card_value("material",str(origin.material)),_card_value("exterior",WEAR_GRADES[int(origin.grade)]),int(origin.variant)+1]
	if origin.has("identification"):
		return _identity_origin(str(origin.identification),str(origin.get("record_status","")))
	match str(card.slot):
		"material": return _copy("대표 재질 표본 · 원래 변형 미기록","Representative material print · Original variant unrecorded")
		"exterior": return _copy("외관 가설 · 원래 표본 미기록","Wear hypothesis · Original print unrecorded")
		"identity": return _copy("기록된 모델 가설 · 발췌 출처 미기록","Recorded model hypothesis · Extract source unrecorded")
		_: return _copy("도감 참고 기준","Guide reference criterion")

func _reference_card(parent: Control,id: String,card: Dictionary,extent: Vector2,plate: bool=false) -> Button:
	_book_cards[id] = card
	var button := _button(parent,id,"",_pick_reference.bind(id))
	button.custom_minimum_size = extent
	button.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN if plate else Control.SIZE_EXPAND_FILL
	var image := CardFace.mount(button,card,_points(14),str(_held_reference.get("id",""))==id,plate)
	# Give the inspection and guide plates stable witness nodes.
	if image!=null:
		if id=="rx371_surface_exterior": image.name = "rx_reference_sample"
		if id.begins_with("rx371_observed_"): image.name = "rx_observed_sample"
		button.set_meta("plate_control",image)
	button.set_meta("guide_origin",card.get("origin",{}).duplicate(true))
	button.set_drag_forwarding(_physical_drag.bind("guide_to_deck",id,button),Callable(),Callable())
	return button

func _deck_cards() -> Array:
	var cards: Array = []
	for slot: String in _view.card_slots:
		var judgment := str(_view.judgments.get(slot,"unknown"))
		if judgment!="unknown": cards.append(_deck_card("hypothesis",slot,judgment))
	for tool: Dictionary in _view.tools:
		var slot := str(tool.slot)
		var fact: Dictionary = _view.observations.get(slot,{})
		if fact.get("selected",false) and fact.get("current",false):
			cards.append(_deck_card("fact",slot,str(fact.value),fact.get("texture")))
	return cards

func _draw_guide_deck(parent: Control,working: bool) -> void:
	var area: Rect2 = Layout.GUIDE_FOLDER if working else Layout.COUNTER_DOCUMENTS
	_occupy(_document_layer,area)
	var record: Control
	if working:
		if _view.get("consent",{}).has("kind"):
			_action(parent,_view.consent)
		elif _view.has("consent_reply"):
			_label(parent,"rx371_consent",str(_view.consent_reply),14)
	elif not _view.get("public_statements",[]).is_empty():
		record = _document_target(_document_layer,"rx371_spoken_log",_copy("공개 기록","Spoken record"),_toggle_deck_log)
		record.position = Vector2(238,area.size.y-43)
		record.size = Vector2(161,38)
		if _deck_log:
			_draw_deck_log(area.size)
			_document_layer.move_child(record,-1)
			return
	var cards := _deck_cards()
	for card: Dictionary in cards:
		_describe_document(card,working)
	_documents = DocumentStack.new()
	_documents.name = "rx373_document_stack"
	_document_layer.add_child(_documents)
	_documents.size = area.size
	_documents.document_focused.connect(_document_focus_changed)
	var folder := "" if working else _copy("감정 서류철","Appraisal folder")
	_documents.mount(cards,area.size,_points(16),bool(_view.get("reduce_motion",false)),folder,
		_document_pressed,_drag_document,
		_accept_guide_drop if working else Callable(),_queue_guide_drop if working else Callable())
	# Keep the record tab above the folder, outside the exposed document tabs.
	if record: _document_layer.move_child(record,-1)
	if working:
		_deposit_target = _document_target(_documents,"rx371_deposit",_copy("도감 발췌를 서류철에 넣기","File a guide extract"),_place_held_reference)
		_deposit_target.position = Vector2(5,area.size.y-47)
		_deposit_target.custom_minimum_size.y = 44.0
		_deposit_target.size = Vector2(area.size.x-10,44)
		_deposit_target.set_drag_forwarding(Callable(),_accept_guide_drop.bind("",""),_queue_guide_drop.bind("",""))
	elif not _trade_cards.is_empty():
		_mount_receiving_spot()

func _describe_document(card: Dictionary,working: bool) -> void:
	var slot := str(card.slot)
	var kind := str(card.kind)
	var id := "rx371_deck_"+kind+"_"+slot
	card.id = id
	var fact: Dictionary = _view.observations.get(slot,{})
	var linked := str(_view.card_evidence.get(slot,"")) if kind=="hypothesis" else ""
	var excluded: bool = _omit_evidence.get(slot,false)
	var evidence: Dictionary = _view.observations.get(linked,{})
	var source := _guide_source_caption(card)
	if kind=="fact":
		source = _copy("현재 관찰 · ","Current observation · ")+str(fact.get("caption",""))
	elif not linked.is_empty():
		var evidence_caption := str(evidence.get("caption",_card_topic(linked)))
		source += "\n"+(_copy("제시에서 제외 · ","Omitted when presented · ") if excluded else _copy("연결 근거 · ","Linked evidence · "))+evidence_caption
	var published := false
	for entry: Dictionary in _view.get("public_statements",[]):
		if entry.active and entry.statement_kind==kind and entry.slot==slot and entry.value==card.value:
			published = true
	var action := _speech_action(kind,slot)
	var status := _copy("이미 공개한 문서","On the spoken record") if published else _copy("개인 서류","Private document")
	if not action.is_empty() and action.payload.op in ["correct","reaffirm"]:
		status = _copy("정정 또는 재제시 가능","May correct or present again")
	card.detail = status+"\n"+source
	card.can_drag = not working and not action.is_empty() and not exchange_busy()
	if card.can_drag: _trade_cards[id] = card
	card.controls = []
	if working:
		card.controls.append({"id":"rx371_remove_"+kind+"_"+slot,"caption":_copy("서류 빼기","Remove"),
			"invoke":_remove_deck_card.bind(kind,slot)})
		if not linked.is_empty():
			card.controls.append({"id":"rx371_evidence_"+slot,
				"caption":_copy("근거 포함","Link evidence") if excluded else _copy("근거 제외","Omit evidence"),
				"invoke":_toggle_card_evidence.bind(slot)})

func _document_target(parent: Control,id: String,caption: String,invoke: Callable) -> Button:
	var target := _button(parent,id,caption,invoke)
	target.custom_minimum_size = Vector2(44,38)
	target.autowrap_mode = TextServer.AUTOWRAP_OFF
	Paper.ink_action(target,true)
	target.add_theme_color_override("font_color",Color("#2d2116"))
	return target

func _mount_receiving_spot() -> void:
	_customer_target = _button(_present_target,"rx371_customer_target","",_place_held_document)
	_customer_target.flat = true
	_customer_target.accessibility_name = _copy("손님 앞 서류 놓는 자리","Place document before the customer")
	_customer_target.tooltip_text = _customer_target.accessibility_name
	_customer_target.set_meta("counter_receiving_spot",true)
	var mark := Control.new()
	mark.name = "ReceivingMark"
	mark.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_customer_target.add_child(mark)
	var ink := Color("#dfc497")
	var width := Layout.GUIDE_CUSTOMER_TARGET.size.x
	for edge: float in [6.0,width-19.0]:
		CardFace.rule(mark,ink,Rect2(edge,12,13,2))
		CardFace.rule(mark,ink,Rect2(edge,37,13,2))
		var x := edge if edge<20.0 else edge+11.0
		CardFace.rule(mark,ink,Rect2(x,12,2,11))
		CardFace.rule(mark,ink,Rect2(x,28,2,11))
	CardFace.rule(mark,ink,Rect2(width*0.5-13,36,26,2))
	CardFace.rule(mark,ink,Rect2(width*0.5-8,41,16,2))
	_customer_target.set_drag_forwarding(Callable(),_accept_present_drop,_queue_present_drop)
	_mark_receiving_spot(false)

func _mark_receiving_spot(armed: bool) -> void:
	if not is_instance_valid(_customer_target): return
	var mark := _customer_target.get_node("ReceivingMark") as Control
	mark.modulate.a = 1.0 if armed else 0.48
	_customer_target.set_meta("receiving_armed",armed)

func _drag_document(at: Vector2,id: String,source: Button) -> Variant:
	return _physical_drag(at,"deck_to_customer",id,source)

func _document_focus_changed(id: String) -> void:
	if not _held_document.is_empty() and _held_document.id!=id:
		_disarm_document()

func _disarm_document() -> void:
	_held_document.clear()
	_documents.pin("")
	_mark_receiving_spot(false)

func _document_pressed(id: String) -> void:
	if looking_down():
		if not _held_reference.is_empty():
			var tab := find_child(id,true,false) as Control
			if tab: _place_held_on(str(tab.get_meta("card_slot")),str(tab.get_meta("card_kind")))
		else:
			_documents.pin(id)
		return
	if not _trade_cards.has(id):
		_disarm_document()
		_documents.pin(id)
		return
	var packet := _deck_packet("deck_to_customer",id,_trade_cards[id])
	_held_document = {} if _held_document==packet else packet
	_documents.pin(id if not _held_document.is_empty() else "")
	if is_instance_valid(_customer_target):
		_mark_receiving_spot(not _held_document.is_empty())
		if not _held_document.is_empty(): _customer_target.grab_focus()

func _place_held_document() -> void:
	if _held_document.is_empty(): return
	_queue_present_drop(Vector2.ZERO,_held_document)

func _toggle_deck_log() -> void:
	_deck_log = not _deck_log
	_log_leaf = 0
	_draw()

func _draw_deck_log(area: Vector2) -> void:
	var events: Array = _view.public_statements.duplicate()
	events.reverse()
	if events.is_empty(): return
	_log_leaf = clampi(_log_leaf,0,events.size()-1)
	var entry: Dictionary = events[_log_leaf]
	CardFace.stock(_document_layer,CardFace.FOLDER,Rect2(Vector2.ZERO,area))
	CardFace.stock(_document_layer,CardFace.LEAF,Rect2(8,8,area.x-16,area.y-49))
	CardFace.stock(_document_layer,CardFace.POCKET,Rect2(0,area.y-47,area.x,47))
	CardFace.caption(_document_layer,_copy("공개 발언","Spoken statement"),_points(15),Rect2(25,19,350,29),false)
	var note := CardFace.caption(_document_layer,str(entry.caption),_points(16),Rect2(25,57,350,124),true)
	note.name = "rx371_record_line"
	if entry.active and not exchange_busy():
		for action: Dictionary in _speech_choices(str(entry.statement_kind),str(entry.slot)):
			if action.payload.op=="withdraw":
				var withdraw := _document_target(_document_layer,str(action.id),str(action.caption),
					_emit.bind(str(action.kind),action.payload))
				withdraw.position = Vector2(24,185)
				withdraw.size = Vector2(350,42)
				break
	if events.size()>1:
		var pages := _document_target(_document_layer,"rx371_next_record",
			_copy("다음 기록 · %d/%d","Next record · %d/%d")%[_log_leaf+1,events.size()],func()->void:
				_log_leaf = (_log_leaf+1)%events.size()
				_draw())
		pages.position = Vector2(12,area.y-43)
		pages.size = Vector2(214,38)

func _remove_deck_card(kind: String,slot: String) -> void:
	if not looking_down(): return
	if kind=="fact":
		_emit("alpha_card_toggle",{"slot":slot,"selected":false})
	else:
		_reference_faces.erase("%s/%s/%s"%[kind,slot,_view.judgments.get(slot,"unknown")])
		_omit_evidence.erase(slot)
		_hypothesis("unknown",slot)

func _deck_packet(type: String,id: String,card: Dictionary) -> Dictionary:
	return {"rx_drag":type,"scope":_scope,"revision":_view.revision,"generation":_drag_generation,"id":id,"key":card.key,
		"slot":card.slot,"kind":card.kind,"value":card.value,"origin":card.get("origin",{}).duplicate(true)}

func _physical_drag(_at: Vector2,type: String,id: String,source: Button) -> Variant:
	var cards := _book_cards if type=="guide_to_deck" else _trade_cards
	if not cards.has(id): return null
	var card: Dictionary = cards[id]
	if type=="guide_to_deck" and is_instance_valid(_deposit_target):
		Paper.desk_card(_deposit_target,false,true)
	var ghost := Control.new()
	ghost.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ghost.scale = Vector2.ONE*get_global_transform_with_canvas().get_scale().x
	ghost.add_child(CardFace.ghost(card,_points(14)))
	source.set_drag_preview(ghost)
	if type=="deck_to_customer" and is_instance_valid(_documents):
		_disarm_document()
		_documents.start_drag(id)
		_mark_receiving_spot(true)
	return _deck_packet(type,id,card)

func _notification(what: int) -> void:
	if what==NOTIFICATION_DRAG_END:
		if is_instance_valid(_deposit_target):
			Paper.ink_action(_deposit_target,true)
		_mark_receiving_spot(not _held_document.is_empty())

func _pick_reference(id: String) -> void:
	if not looking_down() or not _book_cards.has(id): return
	var packet := _deck_packet("guide_to_deck",id,_book_cards[id])
	_held_reference = {} if _held_reference==packet else packet
	if not is_instance_valid(_deposit_target): return
	if not _held_reference.is_empty():
		_deposit_target.text = _copy("발췌한 자료 넣기","File held extract")
		_deposit_target.grab_focus()
	else:
		_deposit_target.text = _copy("도감 발췌를 서류철에 넣기","File a guide extract")

func _place_held_reference() -> void:
	_place_held_on("","")

func _place_held_on(slot: String,kind: String) -> void:
	_queue_guide_drop(Vector2.ZERO,_held_reference,slot,kind)

func _live_deck_card(data: Variant,type: String,cards: Dictionary) -> Dictionary:
	if not data is Dictionary or data.get("rx_drag")!=type or data.get("scope")!=_scope or data.get("revision")!=_view.revision:
		return {}
	var card: Dictionary = cards.get(data.get("id"),{})
	if card.is_empty() or _deck_packet(type,str(data.id),card)!=data: return {}
	return card

func _accept_guide_drop(_at: Vector2,data: Variant,slot: String,kind: String) -> bool:
	if not guide_deck_active() or not looking_down() or not _view.accepted.is_empty(): return false
	var card := _live_deck_card(data,"guide_to_deck",_book_cards)
	return not card.is_empty() and (slot.is_empty() or (card.slot==slot and card.kind==kind))

func _queue_guide_drop(at: Vector2,data: Variant,slot: String,kind: String) -> void:
	if _accept_guide_drop(at,data,slot,kind):
		_apply_guide_drop.call_deferred(data.duplicate(),slot,kind)

func _apply_guide_drop(data: Dictionary,slot: String,kind: String) -> void:
	if not is_visible_in_tree() or not _accept_guide_drop(Vector2.ZERO,data,slot,kind): return
	var card: Dictionary = _book_cards[data.id]
	_held_reference = {}
	_deck_log = false
	if card.kind=="fact":
		if not _view.observations[card.slot].selected:
			_emit("alpha_card_toggle",{"slot":card.slot,"selected":true})
		else: _draw()
		return
	var current := str(_view.judgments.get(card.slot,"unknown"))
	if current==str(card.value):
		_reference_faces[card.key] = {"texture":card.texture,"origin":card.origin}
		_draw()
		return
	_reference_faces.erase("%s/%s/%s"%[card.kind,card.slot,current])
	_reference_faces[card.key] = {"texture":card.texture,"origin":card.origin}
	_hypothesis(str(card.value),str(card.slot))

func _accept_present_drop(_at: Vector2,data: Variant) -> bool:
	if not guide_deck_active() or looking_down() or _terms or _deck_log or exchange_busy(): return false
	var card := _live_deck_card(data,"deck_to_customer",_trade_cards)
	return not card.is_empty() and not _speech_action(str(card.kind),str(card.slot)).is_empty()

func _queue_present_drop(at: Vector2,data: Variant) -> void:
	if _accept_present_drop(at,data): _apply_present_drop.call_deferred(data.duplicate())

func _apply_present_drop(data: Dictionary) -> void:
	if is_visible_in_tree() and _accept_present_drop(Vector2.ZERO,data):
		_present_deck_card(_trade_cards[data.id])

func _present_deck_card(card: Dictionary) -> void:
	if looking_down() or _terms or exchange_busy(): return
	var action := _speech_action(str(card.kind),str(card.slot))
	if action.is_empty(): return
	var tab := find_child(str(card.id),true,false) as Control
	var origin := Layout.COUNTER_DOCUMENTS.position
	if tab: origin = get_global_transform().affine_inverse()*(tab.get_global_transform()*(tab.size*0.5))
	_outgoing_document = {"card":card,"origin":origin}
	_emit(str(action.kind),action.payload)
	_outgoing_document = {}

func outgoing_document() -> Dictionary:
	return _outgoing_document

func exchange_busy() -> bool:
	return _exchange_stage>0

## Only the host's saved, receipt-matched speech event starts this display.
func play_exchange(event_id: String,document: Dictionary={}) -> void:
	if not guide_deck_active() or looking_down() or _terms or _view.get("reduce_motion",false):
		return
	if _view.get("exchange",{}).get("id")!=event_id: return
	_exchange_epoch += 1
	var epoch := _exchange_epoch
	if not document.is_empty():
		_exchange_stage = 3
		_draw()
		_slide_document(document)
		await get_tree().create_timer(DocumentStack.LIFT_TIME).timeout
		if not _exchange_current(epoch,event_id): return
		_clear_moving_document()
	_exchange_stage = 1
	_draw()
	await get_tree().create_timer(0.75).timeout
	if not _exchange_current(epoch,event_id): return
	_exchange_stage = 2
	_draw()
	await get_tree().create_timer(0.65).timeout
	if _exchange_current(epoch,event_id): _finish_exchange()

func _slide_document(document: Dictionary) -> void:
	var prop := Control.new()
	prop.name = "rx373_presented_document"
	prop.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(prop)
	_flying_document = prop
	var sheet := CardFace.ghost(document.card,15)
	sheet.position = Vector2(-65,-26)
	prop.add_child(sheet)
	prop.position = document.origin
	prop.scale = Vector2(0.54,0.54)
	var destination := Layout.GUIDE_EXCHANGE_TARGET.get_center()
	# Follow the counter edge below the article and come up to the customer's spot.
	_paper_slide = create_tween()
	_paper_slide.tween_method(func(progress: float) -> void:
		var start: Vector2 = document.origin
		if progress<0.3:
			prop.position = start.lerp(Vector2(396,617),progress/0.3)
		elif progress<0.75:
			prop.position = Vector2(396,617).lerp(Vector2(861,617),(progress-0.3)/0.45)
		else:
			prop.position = Vector2(861,617).lerp(destination,(progress-0.75)/0.25),
		0.0,1.0,DocumentStack.LIFT_TIME)

func _clear_moving_document() -> void:
	if _paper_slide and _paper_slide.is_valid(): _paper_slide.kill()
	if is_instance_valid(_flying_document):
		remove_child(_flying_document)
		_flying_document.queue_free()
		_flying_document = null

func _exchange_current(epoch: int,event_id: String) -> bool:
	return (is_inside_tree() and is_visible_in_tree() and epoch==_exchange_epoch
		and _view.get("exchange",{}).get("id")==event_id)

func _reset_hidden_exchange() -> void:
	if is_visible_in_tree(): return
	_drag_generation += 1
	_held_reference.clear()
	_held_document.clear()
	if is_instance_valid(_documents): _documents.clear_preview()
	if exchange_busy(): _reset_exchange()

func _reset_exchange() -> void:
	_exchange_epoch += 1
	_exchange_stage = 0
	_clear_moving_document()

func _finish_exchange() -> void:
	_reset_exchange()
	_draw()

func _draw_exchange() -> bool:
	var exchange: Dictionary = _view.get("exchange",{})
	if not guide_deck_active() or exchange.is_empty(): return false
	if _exchange_stage!=3:
		_label(_dialogue,"rx371_alexei",_copy("알렉세이","Alexei")+"  ·  "+str(exchange.alexei),15,true)
		if _exchange_stage!=1:
			_label(_dialogue,"rx371_customer",str(_view.speaker)+"  ·  "+str(exchange.customer),15)
	if exchange_busy():
		_button(_present_target,"rx371_skip_exchange",_copy("대화 건너뛰기","Skip exchange"),_finish_exchange)
	return true

func _draw_card_price() -> void:
	var terms: Dictionary = _view.card_price
	var currency := str(terms.currency)
	_label(_offer,"rx37_base",_copy("%s · %d %s · %d일차","%s · %d %s · D%d")%[
		_card_word(str(terms.source)),terms.base,currency,terms.day],14)
	_label(_offer,"rx37_current",_copy("현재가  %d %s","Current  %d %s")%[terms.amount,currency],20,true).visible = not exchange_busy()
	if exchange_busy():
		_label(_offer,"rx371_listening",_copy("손님과 이야기하는 중","Speaking with the customer"),15,true)
	elif guide_deck_active() and _view.has("exchange"):
		var exchange: Dictionary = _view.exchange
		_label(_offer,"rx371_price_transition","%d → %d %s"%[exchange.before,exchange.after,currency],15)
	var last: Dictionary = terms.get("last",{})
	if not last.is_empty() and not exchange_busy():
		var delta := int(last.delta)
		var change := _copy("변동 없음","No change") if delta==0 else "%s%d %s"%["+" if delta>0 else "−",absi(delta),currency]
		var reason := _card_word(str(last.reason))
		if last.has("value"): reason += " · "+_card_value(str(last.slot),str(last.value))
		var caption := "%s · %s · %s"%[_card_word(str(last.response)),reason,change]
		if last.response=="withdrawn": caption = "%s · %s"%[_card_word("withdrawn"),change]
		_label(_offer,"rx37_price_change",caption,14,true)
	if _view.card_statement_limit:
		var limit := _copy("발언 한도에 도달했습니다.","Statement limit reached.")
		if not guide_deck_active(): limit = _copy("이 방문의 발언 한도에 도달했습니다.","This visit's statement limit has been reached.")
		_label(_offer,"rx37_limit",limit,14)
	var footer := _row(_decisions)
	var action := _copy("이 값에 매입","Buy at this price") if _view.direction=="buy" else _copy("이 값에 판매","Sell at this price")
	var confirm := _primary(footer,"rx_settle_trade",action,_emit.bind("settle",{}))
	confirm.disabled = exchange_busy()
	if _view.direction=="buy" and int(_view.wallet.get(currency,0))<int(terms.amount):
		confirm.disabled = true
		_label(_offer,"rx_funds",_copy("거래에 필요한 돈이 부족합니다.","There is not enough cash to settle."),14,true)

func _draw_slip() -> void:
	var priced := card_price_active()
	var private_view := priced and looking_down()
	_dialogue_desk.visible = not private_view
	_dialogue_backing.visible = not private_view
	_decisions.visible = not private_view
	if private_view:
		for form: Control in [_slip_backing,_tabs,_quote_reading,_draft_controls,_case_detail,_case_actions,_notice_reading]:
			form.hide()
		return
	var has_trade := not str(_view.get("direction","")).is_empty()
	var requests: Array = _view.requests
	var show_terms := not requests.is_empty() and (_terms or not has_trade)
	var has_paper := has_trade or not requests.is_empty()
	var compact: bool = has_trade and requests.is_empty() and not _price_editing and _view.accepted.is_empty()
	_slip_backing.visible = has_paper
	_tabs.visible = not compact or not requests.is_empty()
	var showing_exchange: bool = guide_deck_active() and not _view.get("exchange",{}).is_empty() and not show_terms
	var price_area := Layout.PRICE_SLIP_COMPACT if compact else Layout.PRICE_SLIP
	if priced and requests.is_empty(): price_area = Layout.GUIDE_EXCHANGE_PRICE_SLIP if showing_exchange else Layout.CARD_PRICE_SLIP
	_occupy(_slip_backing,Layout.REQUEST_SLIP if show_terms else price_area)
	_occupy(_tabs,Layout.TERMS_TABS if show_terms else Layout.DESK_TABS)
	var price_copy := Layout.CARD_PRICE_COPY if requests.is_empty() else Rect2(830,478,395,149)
	if showing_exchange and requests.is_empty(): price_copy = Layout.GUIDE_EXCHANGE_PRICE_COPY
	_offer.add_theme_constant_override("separation",2 if showing_exchange else 8)
	_occupy(_quote_reading,price_copy if priced else (Layout.QUOTE_COMPACT if compact else Layout.QUOTE_BODY))
	_occupy(_draft_controls,Layout.DRAFT_COMPACT if compact else Layout.DRAFT_CONTROLS)
	var dialogue_area := Rect2(822,201,405,128) if show_terms else Layout.DIALOGUE
	if priced and not show_terms: dialogue_area = Layout.GUIDE_DIALOGUE if guide_deck_active() else Rect2(861,207,354,122)
	if showing_exchange: dialogue_area = Layout.GUIDE_EXCHANGE_DIALOGUE
	_occupy(_dialogue_backing,dialogue_area.grow(8))
	_occupy(_dialogue_desk,dialogue_area)
	var active_form := "receipt"
	if show_terms:
		var request: Dictionary = requests[clampi(_request_page,0,requests.size()-1)]
		active_form = str(request.get("form","contract"))
	if _slip_backing.get("form")!=active_form:
		_slip_backing.set("form",active_form)
		_slip_backing.queue_redraw()
	_status.set_meta("receipt_ink",false)
	var notice_area := Rect2(822,145,405,52) if show_terms or priced else Layout.DESK_NOTICE
	if showing_exchange: notice_area = Layout.GUIDE_EXCHANGE_NOTICE
	_occupy(_notice_reading,notice_area)
	_decisions.set_meta("receipt_ink",has_paper)
	_quote_reading.visible = has_trade and not show_terms
	_draft_controls.visible = has_trade and not show_terms and not priced
	_case_detail.visible = show_terms
	_case_actions.visible = show_terms
	_dialogue.add_theme_constant_override("separation",2)
	if not _draw_exchange():
		var spoken := str(_view.get("spoken",""))
		if not spoken.is_empty():
			_label(_dialogue,"rx_spoken",spoken,14,true)
		_label(_dialogue,"rx_speaker",str(_view.speaker),15,true)
		_label(_dialogue,"rx_dialogue",str(_view.dialogue),16)
		var prior := str(_view.get("prior_note",""))
		if not prior.is_empty():
			_label(_dialogue,"rx_prior_visit",prior,14)
	if has_trade and not requests.is_empty():
		var trade := _button(_tabs,"rx_trade_tab",_copy("가격 전표","Price"),_choose_terms.bind(false))
		var terms := _button(_tabs,"rx_terms_tab",_copy("요청 조건","Terms"),_choose_terms.bind(true))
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
	if not show_terms: _draw_shelf_options()
	_notice_reading.visible = not str(_view.notice).is_empty()
	if not str(_view.notice).is_empty():
		_notice_label = _label(_status,"rx_notice",str(_view.notice),14,true)
	if show_terms: _draw_request(requests)
	elif priced: _draw_card_price()
	elif has_trade: _draw_offer(compact)
	var actions: HBoxContainer = _decisions.get_child(0) as HBoxContainer if _decisions.get_child_count()>0 else _row(_decisions)
	for entry: Dictionary in _view.actions:
		if entry.kind=="alpha_exchange_contact" and has_trade and not show_terms and not priced:
			var contact_row := _draft_controls.get_child(0) as Control if compact else _tabs
			_action(contact_row,entry)
		elif priced and entry.kind=="alpha_exchange_contact" and not show_terms:
			_action(_draft_controls,entry)
			_draft_controls.visible = true
			_occupy(_draft_controls,Rect2(488,583,302,48))
		else:
			_action(actions,entry)
			if exchange_busy() and entry.kind=="alpha_finish_customer":
				(actions.get_child(actions.get_child_count()-1) as Button).disabled = true

func _choose_terms(open: bool) -> void:
	if guide_deck_active(): _reset_exchange()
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
		var pager := _button(_tabs,"rx_request_page","%d/%d ›"%[_request_page+1,requests.size()],func()->void:
			_request_page = (_request_page+1)%requests.size()
			_response_page = 0
			_case_detail.scroll_vertical = 0
			_draw())
		pager.tooltip_text = _copy("다음 요청","Next request")
	_label(_casework,str(request.id),str(request.caption),16,true)
	var replies: Array = request.actions
	var pages := maxi(1,ceili(replies.size()/2.0))
	_response_page = clampi(_response_page,0,pages-1)
	var replies_row := _row(_case_actions)
	for reply: Dictionary in replies.slice(_response_page*2,_response_page*2+2):
		_action(replies_row,reply)
	if pages>1:
		_button(replies_row,"rx_request_actions",_copy("응답 %d/%d","Replies %d/%d")%[_response_page+1,pages],func()->void:
			_response_page = (_response_page+1)%pages
			_draw())

func _draw_offer(compact: bool) -> void:
	var currency := str(_view.currency)
	var direction := _copy("매입","Buy") if _view.direction=="buy" else _copy("판매","Sell")
	var exact: Dictionary = _view.quote
	var quote_row := _row(_offer)
	if exact.is_empty():
		_label(quote_row,"rx_price_heading",direction+"  ·  "+currency,18,true)
	else:
		var source := _copy("손님 호가","Quote") if exact.get("reference_source")=="customer_at_counter" else _copy("매대 가격표","Shelf price")
		var quote_text := "%s  ·  %s  ·  %d %s"%[direction,source,exact.amount,exact.currency]
		if _view.accepted.is_empty():
			var quote := _button(quote_row,"rx_use_quote",quote_text,_open_price.bind(str(exact.amount)))
			quote.size_flags_stretch_ratio = 2.9
		else:
			_label(quote_row,"rx_public_quote",quote_text,15)
	if not _view.get("trade_context",[]).is_empty() or not _view.claims.is_empty() or not _view.get("trade_history",[]).is_empty():
		var context := _button(quote_row,"rx_trade_context",_copy("기록","Notes"),_open_trade_context)
		context.tooltip_text = _copy("가격 전표의 참고 기록","Reference notes for this offer")
	var accepted: Dictionary = _view.accepted
	if not accepted.is_empty():
		_label(_draft_controls,"rx_agreed_price",_copy("합의가  %d %s · 확정 전","Agreed  %d %s · Unsettled")%[accepted.amount,accepted.currency],16,true)
		_draw_card_handle(_row(_draft_controls))
		_primary(_row(_decisions),"rx_settle_trade",_copy("이 값에 거래하기","Settle this trade"),_emit.bind("settle",{}))
		return
	var last: Dictionary = _view.last_offer
	var countered := str(last.get("response",""))=="countered"
	if countered:
		_draw_offer_status(_copy("손님의 역제안 · %d %s","Counteroffer · %d %s")%[last.counter_amount,last.currency])
	elif not last.is_empty():
		var response := _copy("거절","Declined") if last.response=="declined" else _copy("제안","Offered")
		_draw_offer_status(_copy("내 제안 %d %s · %s","Your offer %d %s · %s")%[last.amount,last.currency,response])
	if compact:
		var actions := _row(_draft_controls)
		_button(actions,"rx_edit_price",_copy("가격 편집","Edit price"),_open_price.bind(_price))
		if countered: _draw_counteroffer_button(actions,last)
		else: _draw_card_handle(actions)
	else:
		_draw_price_input(exact,currency,countered,last)
	if _view.direction=="buy":
		_funds = _label(_status,"rx_funds",_copy("현재 지급할 현금이 부족합니다.","Insufficient cash for this offer."),15,true)
	var footer := _row(_decisions)
	_send = _primary(footer,"rx_make_offer",_copy("이 가격 제안하기","Make this offer"),_propose)
	if compact and not _price.is_empty():
		_send.text = _copy("%s %s 제안","Offer %s %s")%[_price,currency]
	_remember_price(_price)

func _open_trade_context() -> void:
	_inspecting = true
	_pending_focus = "rx_trade_context"
	_show_detail("context")

func _open_price(value: String) -> void:
	if is_instance_valid(_price_field):
		_set_price(value)
		return
	_price = value
	_price_editing = true
	_pending_focus = "rx_price_input"
	_draw()

func _draw_counteroffer_button(parent: Control, last: Dictionary) -> void:
	_button(parent,"rx_accept_counter",_copy("역제안 받기","Accept counter"),
		_emit.bind("alpha_rx2_accept_counter",{"offer_action_id":last.offer_action_id}))

func _draw_price_input(exact: Dictionary, currency: String, countered: bool, last: Dictionary) -> void:
	var entry := _row(_draft_controls)
	if not exact.is_empty() and exact.currency==currency:
		_quote_step(entry,exact,950,"rx_price_95","95%")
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
	var editor := _price_field
	editor.focus_exited.connect(func()->void: _price_caret = editor.caret_column)
	_price_field.text_submitted.connect(func(_value:String)->void: _propose())
	entry.add_child(_price_field)
	_button(entry,"rx_price_up","+",_adjust.bind(1)).size_flags_stretch_ratio = 0.45
	if not exact.is_empty() and exact.currency==currency:
		_quote_step(entry,exact,1050,"rx_price_105","105%")
	var options := _row(_draft_controls)
	if countered:
		_draw_counteroffer_button(options,last)
	elif _view.requests.is_empty():
		_button(options,"rx_fold_price",_copy("접기","Fold"),func()->void:
			_price_editing = false
			_pending_focus = "rx_edit_price"
			_draw())
	_draw_card_handle(options)
	var clear := _button(options,"rx_clear_price",_copy("지우기","Clear"),_set_price.bind(""))
	clear.size_flags_stretch_ratio = 0.65

func _draw_offer_status(caption: String) -> void:
	if not is_instance_valid(_notice_label):
		_notice_label = _label(_status,"rx_offer_status",caption,15,true)
		_notice_reading.show()

func _draw_card_handle(parent: Control) -> void:
	if not _inspecting and _view.observations.is_empty(): return
	var queued := 0
	var shared := 0
	for fact: Dictionary in _view.observations.values():
		if fact.public: shared += 1
		elif fact.selected and not fact.reobserve: queued += 1
	for event: Dictionary in _view.get("public_statements",[]):
		if event.active and event.get("statement_kind")=="hypothesis": shared += 1
	var caption := _copy("판정 카드","Cards")
	if queued>0: caption = _copy("공개 예정 %d","To share %d")%queued
	elif shared>0: caption = _copy("공개됨 %d","Shared %d")%shared
	var handle := _button(parent,"rx_attached_facts",caption,_open_cards)
	_tool_icon(handle,Art.PAPER)

func _quote_step(parent: Control, basis: Dictionary, ratio: int, id: String, caption: String) -> void:
	var amount := RatioQuote.amount(basis,ratio)
	var button := _button(parent,id,caption,_set_price.bind(str(amount)))
	button.disabled = amount<=0 or amount==int(basis.get("amount",0)) or str(amount).length()>MAX_PRICE_DIGITS
	button.tooltip_text = _copy("반올림 후 기준가와 동일합니다.","Rounds to the same public quote.") if button.disabled and amount==int(basis.get("amount",0)) else _copy("공개 가격 기준 %s","%s of the public quote")%caption

func _primary(parent: Control, id: String, caption: String, callback: Callable) -> Button:
	var button := _button(parent,id,caption,callback)
	var pressed := button.get_theme_stylebox("pressed").duplicate() as StyleBoxFlat
	pressed.bg_color = Color("#b9a478")
	var normal := pressed.duplicate() as StyleBoxFlat
	normal.bg_color = Color("#c4ad7b")
	button.add_theme_stylebox_override("normal",normal)
	button.add_theme_stylebox_override("pressed",pressed)
	return button

func _open_cards() -> void:
	var target := "facts" if _view.get("accepted",{}).size()>0 else "cards"
	_inspecting = true
	_show_detail(target)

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
		_notice_reading.visible = _funds.visible or is_instance_valid(_notice_label)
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

func _pick_card(slot: String, value: String) -> void:
	if not _view.accepted.is_empty():
		return
	var choice := {"slot":slot,"choice":value}
	_held_card = {} if _held_card == choice else choice
	if not _held_card.is_empty():
		_pending_focus = "rx_place_judgment_"+slot
	_draw()

func _place_card(slot: String) -> void:
	if _held_card.get("slot") != slot:
		return
	_hypothesis(str(_held_card.choice),slot)

func _hypothesis(value: String, slot: String) -> void:
	if not _view.accepted.is_empty(): return
	var current := str(_view.judgments.get(slot,"unknown"))
	for guess: Dictionary in _view.hypotheses:
		if guess.slot==slot: current = str(guess.judgment)
	_held_card = {}
	_last_placed_slot = slot
	if current!=value:
		_emit("alpha_hypothesis",{"slot":slot,"judgment":value})
	else:
		_draw()

func _inspect(slot: String) -> void:
	if not _tool_on_face(slot): return
	_slot = slot
	_held_tool = ""
	_inspecting = true
	_detail = ""
	if _view.observations.has(slot) and (not _view.observations[slot].get("reobserve",false) or not _view.accepted.is_empty()):
		_draw()
	elif _view.accepted.is_empty():
		_emit("alpha_inspect",{"slot":slot})

func _speech_action(kind: String,slot: String) -> Dictionary:
	var choices := _speech_choices(kind,slot)
	for action: Dictionary in choices:
		if action.payload.op=="withdraw": continue
		if card_price_active() and kind=="hypothesis":
			var include: bool = _view.card_evidence.has(slot) and not _omit_evidence.get(slot,false)
			var attached := not str(action.payload.get("evidence_id","")).is_empty()
			if include!=attached: continue
		return action
	return {}

func _drag_payload(_at: Vector2,type: String,slot: String,source: Button,choice: String="") -> Variant:
	if not _view.accepted.is_empty(): return null
	var preview := PanelContainer.new()
	preview.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var ink := StyleBoxFlat.new()
	ink.bg_color = Color("#343d35") if type=="tool" else Color("#c8ae7f")
	ink.shadow_size = 3
	ink.shadow_offset = Vector2(3,4)
	ink.content_margin_left = 8
	ink.content_margin_right = 8
	ink.content_margin_top = 4
	ink.content_margin_bottom = 4
	preview.add_theme_stylebox_override("panel",ink)
	var caption := Label.new()
	caption.text = source.tooltip_text if source.text.is_empty() else source.text
	caption.add_theme_font_size_override("font_size",_points(15))
	if type!="tool": caption.add_theme_color_override("font_color",PAPER_INK)
	preview.add_child(caption)
	source.set_drag_preview(preview)
	return {"rx_drag":type,"scope":_scope,"revision":_view.revision,"generation":_drag_generation,
		"slot":slot,"choice":choice}

func _can_drop(_at: Vector2,data: Variant,type: String) -> bool:
	if (not data is Dictionary or data.get("rx_drag")!=type or data.get("scope")!=_scope
			or data.get("revision")!=_view.revision or data.get("generation")!=_drag_generation):
		return false
	if type=="tool": return _tool_on_face(str(data.slot))
	if type=="judgment": return _view.accepted.is_empty() and (not card_price_active() or looking_down())
	if guide_deck_active() or (card_price_active() and (looking_down() or _terms)): return false
	return type=="speech" and not _speech_action(str(data.choice),str(data.slot)).is_empty()

func _receive_drop(at: Vector2,data: Variant,type: String) -> void:
	if _can_drop(at,data,type): _apply_drop.call_deferred(data.duplicate(),type)

func _apply_drop(data: Dictionary,type: String) -> void:
	if not is_visible_in_tree() or not _can_drop(Vector2.ZERO,data,type): return
	if type=="tool": _inspect(str(data.slot))
	elif type=="judgment": _hypothesis(str(data.choice),str(data.slot))
	elif type=="speech":
		var action := _speech_action(str(data.choice),str(data.slot))
		if not action.is_empty(): _emit(str(action.kind),action.payload)

func _emit(kind: String,payload: Dictionary) -> void:
	if guide_deck_active():
		if exchange_busy() and kind in ["settle","alpha_statement_speak","alpha_finish_customer"]: return
		if kind=="alpha_card_toggle" and not looking_down(): return
	if card_price_active():
		if kind in ["settle","alpha_statement_speak"] and (looking_down() or _terms): return
		if kind=="alpha_finish_customer" and looking_down(): return
		if kind=="alpha_hypothesis" and not looking_down(): return
	if is_visible_in_tree(): intent.emit(kind,payload,str(_view.visit),str(_view.item),int(_view.revision))
