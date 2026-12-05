extends "res://src/presentation/b3_campaign_shop.gd"
## RX1.1 and RX2 share the desk presentation. The campaign host still owns
## commands, saves and receipts for the selected campaign.
const RXDayReceipt = preload("res://src/presentation/b3_rx_day_receipt.gd")
const CardExchange = preload("res://src/presentation/b3_card_exchange.gd")
const CardPriceCopy = preload("res://src/presentation/b3_card_price_copy.gd")
const RXGuide = preload("res://src/presentation/b3_rx_model_guide.gd")
const RXCounter = preload("res://src/presentation/b3_rx_counter.gd")
const PixelArt = preload("res://src/presentation/b3_rx3_art.gd")
const CounterRoom = preload("res://src/presentation/b3_rx35_room.gd")
const SurfaceContext = preload("res://src/presentation/b3_surface_context.gd")
const MarkingReference = preload("res://src/presentation/b3_marking_reference.gd")
const TOOL_ORDER := ["wear_detail","material_detail","display_damage_detail","identity",
	"casing_detail","batch_detail","function_detail","condition_detail","basic_function_v1","f3_configuration","f3_part_a","f3_part_b"]
var rx_counter: RXCounter
var _rx_mounted := false
var _counter_room: CounterRoom

func _product_art() -> Dictionary:
	return PixelArt.SCENES

func _visitor_texture(actor: String) -> Texture2D:
	return PixelArt.portrait(actor)

func _article_texture(model: String, _role: String, item: String = "", rear: bool = false) -> Texture2D:
	return PixelArt.article(model,item,rear)

func _week_source_for_selection(seed_value: int,selection: Dictionary) -> Dictionary:
	if launch_intent=="new" and selection.get("new",false):
		return Campaign.content(seed_value,Campaign.GUIDE_DECK_VERSION)
	return super._week_source_for_selection(seed_value,selection)

func _connect_shop_session() -> void:
	var selection := ShopConnection.select_seed(save_directory_override,_slot(),launch_intent)
	if not selection.get("ok",false):
		_blocked = true
		_message = selection.message
		return
	_mount_shop_session(_week_source_for_selection(int(selection.seed),selection),save_directory_override,true)

func _rebuild_stage() -> void:
	_rx_mounted = false
	super._rebuild_stage()
	if is_instance_valid(rx_counter):
		rx_counter.visible = _rx_mounted
	if not is_instance_valid(_counter_room):
		return
	var phase := "" if _intro or _blocked or session==null else str(session.alpha_view().phase)
	if not _rx_mounted:
		var actor_on_stage := phase in ["CUSTOMER_ENTER","CUSTOMER_ACTIVE","CUSTOMER_EXIT"]
		_counter_room.sync_portrait_visibility(actor_on_stage and is_instance_valid(standing_actor) and standing_actor.visible)
		_counter_room.look(false, true, Callable())
	_counter_room.present(phase, phase.is_empty() or drawer not in ["", "stock"],
		reduce_motion, phase == "EVENING_WORK" or drawer == "stock", phase == "CUSTOMER_ACTIVE")

func _room(index: int, npc: bool) -> void:
	super._room(index, npc)
	if _intro or index not in [1, 5]:
		return
	if not is_instance_valid(_counter_room):
		_counter_room = CounterRoom.new()
		add_child(_counter_room)
	_counter_room.mount_room(scenery.get_node_or_null("rx3_shop_rear") as TextureRect, standing_actor,
		scenery.get_node_or_null("rx3_shop_counter") as TextureRect, index == 5)

func _drawer(v: Dictionary) -> void:
	super._drawer(v)
	if is_instance_valid(_counter_room):
		_counter_room.mount_workspace(interaction.get_node_or_null("rx3_workspace") as TextureRect)

func _look_at_counter(down: bool) -> void:
	if is_instance_valid(_counter_room):
		_counter_room.look(down, reduce_motion, rx_counter.move_with_gaze)

func _store_counter_preferences() -> void:
	counter_preferences.language = counter_language
	super._store_counter_preferences()

func _counter(v: Dictionary) -> void:
	if not is_instance_valid(rx_counter):
		rx_counter = RXCounter.new()
		rx_counter.name = "RXCounter"
		stage.add_child(rx_counter)
		stage.move_child(rx_counter,feedback.get_index())
		rx_counter.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		rx_counter.intent.connect(_rx_intent)
		rx_counter.workspace_requested.connect(open_drawer)
		rx_counter.reference_opened.connect(sound.local_page)
		rx_counter.model_requested.connect(_rx_open_model)
		rx_counter.gaze_requested.connect(_look_at_counter)
	_rx_mounted = true
	if is_instance_valid(_counter_room):
		# The parent has just resolved phase and legacy overhead visibility.
		_counter_room.sync_portrait_visibility(is_instance_valid(standing_actor) and standing_actor.visible)
	rx_counter.show()
	var model := _rx_view(v)
	rx_counter.bind(model)
	_look_at_counter(rx_counter.looking_down())
	if is_instance_valid(rx_counter.article_image): motion_subjects["item"] = rx_counter.article_image
	if is_instance_valid(rx_counter.sample_image): motion_subjects["observation"] = rx_counter.sample_image


# A local lens/book/price redraw replaces the actual image without a session
# refresh. Resolve it live so the next command retains the real transfer art.
func _motion_subject(key: String) -> Control:
	if _rx_mounted and is_instance_valid(rx_counter):
		if key=="item":
			return rx_counter.article_image if is_instance_valid(rx_counter.article_image) else null
		if key=="observation":
			return rx_counter.sample_image if is_instance_valid(rx_counter.sample_image) else null
		if key=="terms":
			return rx_counter.live_terms()
		if key.begins_with("card_"):
			return rx_counter.find_child("rx_evidence_"+key.trim_prefix("card_"),true,false) as Control
	return super._motion_subject(key)

func _day_statement(v: Dictionary) -> void:
	var state: Dictionary = session.snapshot()
	var receipt := RXDayReceipt.project(state,int(v.day))
	var heading := _counter_copy("오늘의 영업 전표","Today's shop receipt")
	var paper_receipt := _desk_paper("receipt",Rect2(316,99,565,287))
	var sheet := VBoxContainer.new()
	sheet.name = "rx_day_receipt"
	sheet.mouse_filter = Control.MOUSE_FILTER_IGNORE
	paper_receipt.add_child(sheet)
	sheet.position = Vector2(17,13)
	sheet.size = Vector2(529,258)
	sheet.add_theme_constant_override("separation",4)
	_order_line(sheet,"rx_day_heading",heading,18)
	_order_line(sheet,"rx_day_cash",_counter_copy("입금 · %s\n지출 · %s","Cash received · %s\nCash paid · %s")%[_document_money(receipt.cash_in),_document_money(receipt.cash_out)],15)
	var margin := _counter_copy("오늘 상품 판매 없음","No merchandise sales today")
	if receipt.merchandise_sales>0:
		margin = _counter_copy("확인된 매매 차액 · %d VKC / %d USD","Known trade margin · %d VKC / %d USD")%[receipt.margin.VKC,receipt.margin.USD]
		if receipt.margin_missing.VKC+receipt.margin_missing.USD>0:
			margin += " · "+_counter_copy("일부 원가 미상","Some basis unknown")
	_order_line(sheet,"rx_day_margin",margin,15)
	_order_line(sheet,"rx_day_work",_counter_copy("정비 지출 · %s","Work expenses · %s")%_document_money(receipt.work_paid),15)
	_order_line(sheet,"rx_day_stock",_counter_copy("창고 %d · 매대 %d · 수탁 %d","Stock %d · Shelf %d · Custody %d")%[receipt.stock,receipt.shelf,receipt.custody],15)
	var flow: Dictionary = v.get("local_trade_flow",{})
	if not flow.is_empty():
		_order_line(sheet,"rx_day_trade_flow",_counter_copy("원장 · 입고 %d개 · 출고 %d개",
			"Ledger · %d articles in · %d out")%[flow.bought,flow.sold],15)
	if v.phase=="CLOSE_SETTLE":
		_rx_closing_articles(receipt.last_sale,state)
	_rx_due_slip(v,state)

func _rx_closing_articles(sale: Dictionary, state: Dictionary) -> void:
	if not sale.is_empty():
		var item_id := str(sale.root_ids[0])
		var article: Dictionary = state.items.get(item_id,{})
		if not article.is_empty():
			var slip := _desk_paper("receipt",Rect2(353,486,493,188))
			var model := str(article.def_id)
			var texture := _article_texture(model,"stock",item_id)
			if texture:
				var art := TextureRect.new()
				art.name = "rx_day_sold_article"
				art.texture = _stock_crop(texture)
				art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
				art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
				art.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
				art.mouse_filter = Control.MOUSE_FILTER_IGNORE
				slip.add_child(art)
				art.position = Vector2(15,52)
				art.size = Vector2(111,76)
			var lines := VBoxContainer.new()
			lines.mouse_filter = Control.MOUSE_FILTER_IGNORE
			slip.add_child(lines)
			lines.position = Vector2(139,11)
			lines.size = Vector2(331,158)
			_order_line(lines,"rx_day_latest_sale",_counter_copy("최근 판매","Latest sale"),16)
			_order_line(lines,"rx_day_sold_name",_text("b2.item."+model))
			_order_line(lines,"rx_day_sold_value",_document_money(sale.amounts),15)
			var basis := _basis_values(sale.basis)
			_order_line(lines,"rx_day_sold_basis",_counter_copy("확정 원가 %s VKC / %s USD","Recorded basis %s VKC / %s USD")%basis)
	var component_ids: Array[String] = []
	for item_id: String in state.items:
		var part: Dictionary = state.items[item_id]
		if part.inventory=="player_stock" and part.owner_id=="player" and part.custodian_id=="player" \
			and part.parent_id.is_empty() and session.spatial_tag(item_id) in ["f3_module_a","f3_module_b"]:
			component_ids.append(item_id)
	if component_ids.is_empty():
		return
	var parts := _paper_reading("notes",Rect2(901,485,338,137),"rx_day_stock_parts")
	parts.line("rx_day_parts_heading",_counter_copy("창고의 분리 부품","Loose parts in stock"),roundi(15.0*reading_scale/100.0))
	var counts := {}
	for item_id: String in component_ids:
		var model := str(state.items[item_id].def_id)
		counts[model] = int(counts.get(model,0))+1
	for model: String in counts:
		parts.line("rx_day_loose_"+model,_text("b2.item."+model)+" × "+str(counts[model]),roundi(14.0*reading_scale/100.0))

func _rx_due_slip(v: Dictionary, state: Dictionary) -> void:
	var contractual: Array = []
	var due: Array[Dictionary] = []
	for id: String in v.contracts:
		var entry: Dictionary = v.contracts[id]
		if entry.status!="reserved": continue
		due.append({"text":_text("alpha.contract.header")+" · "+_counter_copy("%d일차","D%d")%entry.due_day+" · "+_document_money(entry.price),"day":entry.due_day})
		if entry.can_pay:
			contractual.append(_rx_action("alpha_contract_pay",_text("alpha.contract.pay"),{"contract_id":id}))
		if entry.can_extend:
			contractual.append(_rx_action("alpha_contract_extend",_text("alpha.contract.extend"),{"contract_id":id}))
	for job: Dictionary in v.services.entries:
		if job.status not in ["accepted","repaired","overdue_custody"]: continue
		var day: int = int(job.recovery_day) if job.status=="overdue_custody" and job.recovery_day>0 else int(job.due_day)
		due.append({"text":_counter_copy("수리품 반환","Return repair")+" · "+_counter_copy("%d일차","D%d")%day,"day":day})
	for request: Dictionary in v.commissions.entries:
		if request.status in ["accepted","ready"]:
			due.append({"text":_counter_copy("의뢰 납품","Order delivery")+" · "+_counter_copy("%d일차","D%d")%request.due_day,"day":request.due_day})
	var pledged: Dictionary = state.alpha_shop.get("week_pawn",{})
	if pledged.get("status")=="pledged":
		var amount := _document_money(WeekPawn.REPAYMENT)
		due.append({"text":_counter_copy("담보 상환 · %s · %d일차","Pledge repayment · %s · D%d")%[amount,pledged.due],"day":pledged.due})
		if v.phase=="CLOSE_SETTLE" and v.day==pledged.due and contractual.size()<2:
			contractual.append(_rx_action("week_redeem",_counter_copy("상환 받고 반환","Collect and return"),{},"rx33_redeem_due"))
			if pledged.due==4 and contractual.size()<2:
				contractual.append(_rx_action("week_extend",_counter_copy("기한 연장","Extend due date"),{},"rx33_extend_due"))
	if due.is_empty(): return
	due.sort_custom(func(a:Dictionary,b:Dictionary)->bool:return int(a.day)<int(b.day))
	var paper_slip := _desk_paper("notes",Rect2(901,118,338,271))
	var reading := ReadingSheet.new()
	reading.name = "rx_day_obligations"
	paper_slip.add_child(reading)
	reading.position = Vector2(14,8)
	reading.size = Vector2(307,128 if not contractual.is_empty() else 248)
	reading.line("rx_day_due_heading",_counter_copy("미결 약속","Outstanding commitments"),roundi(15.0*reading_scale/100.0))
	for i: int in range(due.size()):
		reading.line("rx_day_due_"+str(i),str(due[i].text),roundi(14.0*reading_scale/100.0))
	for i: int in range(mini(2,contractual.size())):
		var row: Dictionary = contractual[i]
		var button := _desk_action(str(row.id),str(row.caption),Rect2(915,256+i*56,309,49),func()->void:
			_submit(str(row.kind),row.payload))
		PaperProp.ink_action(button,i==0)

func _front_desk_links(v: Dictionary) -> void:
	if v.phase!="CUSTOMER_ACTIVE":
		super._front_desk_links(v)

func _input(event: InputEvent) -> void:
	if not _rx_mounted:
		super._input(event)
		return
	if not event is InputEventKey or not event.pressed or event.echo: return
	if event.keycode==KEY_ESCAPE and rx_counter.take_back():
		get_viewport().set_input_as_handled()
	elif event.keycode==KEY_SPACE:
		var focused := get_viewport().gui_get_focus_owner()
		var card_gaze := rx_counter.card_price_active() and not (focused is OptionButton or focused is LineEdit)
		if (focused==null or card_gaze) and rx_counter.toggle_lens():
			get_viewport().set_input_as_handled()

func _cancel_local() -> bool:
	if _rx_mounted and rx_counter.take_back(): return true
	return super._cancel_local()

func _rx_view(v: Dictionary) -> Dictionary:
	var a: Dictionary = v.appraisal
	var can_trade := not a.is_empty()
	var pricing: Dictionary = a.get("card_price",{})
	var actor := str(v.active.actor_id)
	var snapshot: Dictionary = session.snapshot()
	var requests := _rx_requests(v,snapshot)
	var subject := _rx_subject(a,requests)
	var purposes := _customer_requests(v)
	var speech := _counter_speech(v,purposes)
	var memory: Dictionary = v.get("npc_context",{})
	var latest: Dictionary = memory.get("latest_spoken",{})
	var guide_deck: bool = a.get("guide_deck",false)
	var spoken := ""
	if not guide_deck and latest.has("statement_kind") and a.get("accepted",{}).is_empty():
		var key := str(latest.get("card_result",latest.get("reply",{})).get("text_key",""))
		speech = _text(key) if not key.is_empty() else _counter_copy("들었습니다.","I hear you.")
		if latest.has("card_result") and key.is_empty():
			speech = CardPriceCopy.text(str(latest.card_result.response),counter_language)
		spoken = _history_statement_caption(latest)
	var notice := _visible_notice()
	if _message.begins_with("입력 거절: ") and _message.ends_with("insufficient_funds"):
		notice = _counter_copy("거래에 필요한 돈이 부족합니다.","There is not enough money to settle.")
	if _message.ends_with("alpha_statement_limit"):
		notice = _counter_copy("이 방문에서는 더 말할 수 없습니다.","No more cards can be presented this visit.")
	if speech==str(v.active.get("purpose_key")):
		speech = _counter_copy("무엇을 도와드릴까요?","What can I do for you?")
	var model := {
		"visit":str(v.active.id),"item":str(subject.get("item","")),"revision":int(snapshot.revision),
		"speaker":_record_alias(snapshot,actor),"dialogue":speech,"spoken":spoken,"notice":notice,"wallet":snapshot.wallets.player,
		"language":counter_language,"reading_scale":reading_scale,"requests":requests,
		"guide_deck":guide_deck,"reduce_motion":reduce_motion,
		"article":subject.get("texture"),"article_back":subject.get("back"),"article_label":str(subject.get("label","")),
		"inspectable":can_trade,"direction":("buy" if a.we_buy else "sell") if can_trade else "",
		"currency":str(a.get("offer_currency","")),"quote":_public_offer_basis(v) if can_trade and pricing.is_empty() else {},
		"card_price":pricing,"card_slots":a.get("card_slots",{}),"card_evidence":a.get("card_evidence",{}),"card_statement_limit":a.get("card_statement_limit",false),
		"accepted":a.get("accepted",{}),"last_offer":a.offers.back() if can_trade and not a.offers.is_empty() else {},
		"tools":[],"observations":{},"claims":[],"judgments":a.get("surface_judgments",{}),"hypotheses":[],
		"reference_models":[],"actions":[],
		"links":[{"id":"stock","node":"stockroom","icon":PixelArt.CELL,"caption":_counter_copy("재고","Stock")},{"id":"ledger","node":"ledger","icon":PixelArt.GUIDE,"caption":_counter_copy("장부","Ledger")},{"id":"news","node":"news","icon":PixelArt.PAPER,"caption":_counter_copy("신문","News")}],
	}
	if can_trade:
		if not guide_deck:
			model["model_index"] = _rx_model_index()
		_rx_appraisal(model,a)
		if guide_deck:
			var statements: Array = a.get("public_statements",[])
			if not statements.is_empty():
				var seed := int(snapshot.alpha_shop.profile.get("visit_random",{}).get("seed",0))
				var exchange := _rx_exchange(statements.back(),pricing,bool(a.we_buy),actor,str(v.active.id),seed)
				if not exchange.is_empty(): model["exchange"] = exchange
		if pricing.is_empty(): model.trade_context = _rx_trade_context(snapshot,v,a)
		else:
			var item_history: Dictionary = session.alpha_item_history(str(a.item_id),str(v.active.id))
			model["prior_checks"] = []
			var prior: Array = item_history.get("prior_statements",[])
			for event: Dictionary in prior:
				model.prior_checks.append(_history_statement_caption(event))
			if guide_deck:
				_rx_guide_identification(model,prior,a.get("public_statements",[]))
		model.public_statements = []
		for event: Dictionary in a.get("public_statements",[]):
			model.public_statements.append({"caption":_history_statement_caption(event),"active":event.active,
				"statement_kind":event.statement_kind,"slot":event.slot,"value":event.value})
		if not a.we_buy and pricing.is_empty():
			model.trade_history = _rx_trade_history(str(a.item_id),str(v.active.id))
	if spoken.is_empty() and memory.get("current_offer",{}).is_empty():
		match str(memory.get("prior",{}).get("outcome","")):
			"service_delivered": model["prior_note"] = _counter_copy("이 손님에게 수리품을 돌려준 기록이 있습니다.","You previously returned a repaired item to this customer.")
			"commission_delivered": model["prior_note"] = _counter_copy("이 손님의 의뢰를 납품한 기록이 있습니다.","You previously fulfilled this customer's order.")
	if can_trade and a.get("accepted",{}).is_empty() and v.active.id=="watch_a" and snapshot.alpha_shop.week_pawn.status=="available":
		var due := _counter_copy("전당 · 시계 담보\n지급 %d VKC · 상환 %d VKC\n%d일차 마감까지","Watch pledge\nPay %d VKC · Receive %d VKC\nBy close of D%d")%[WeekPawn.PRINCIPAL.VKC,WeekPawn.REPAYMENT.VKC,snapshot.alpha_shop.week_pawn.due]
		requests.append({"id":"rx_pledge_terms","form":"pawn","caption":due,"actions":[_rx_action("week_pledge",_counter_copy("담보로 받기","Accept pledge"))]})
	if v.can_exchange and a.get("accepted",{}).is_empty():
		model.actions.append(_rx_action("alpha_exchange_contact",_counter_copy("연락처 받기","Exchange contacts"),{"actor_id":actor,"accepted":true}))
	# The protected opening contract must receive a response before departure.
	if not v.contracts.get("rad1_first",{}).get("can_accept",false) or v.active.id!="alpha_marcus_intro":
		var caption := _counter_copy("응대 마치기","End visit")
		if can_trade and a.accepted.is_empty() and (not pricing.is_empty() or purposes.is_empty()):
			caption = _counter_copy("거래 없이 보내기","Decline trade")
		model.actions.append(_rx_action("alpha_finish_customer",caption))
	return model

func _rx_subject(a: Dictionary, requests: Array) -> Dictionary:
	if not a.is_empty():
		var id := str(a.item_id)
		var model := str(a.def_id)
		var back: Texture2D = null
		for tool: Dictionary in a.tools+a.cards:
			if tool.get("surface_side","front")=="back":
				back = _article_texture(model,"inspection",id,true)
				break
		return {"item":id,"texture":_stock_crop(_article_texture(model,"inspection",id)),"back":_stock_crop(back)}
	for request: Dictionary in requests:
		if request.has("item"):
			return {"item":request.item,"texture":request.get("article"),"label":request.get("name","")}
	return {}

func _rx_appraisal(model: Dictionary, a: Dictionary) -> void:
	var rows: Array = model.tools
	for tool: Dictionary in a.tools:
		var slot := str(tool.id)
		rows.append(_rx_instrument(slot,tool,false))
	for card: Dictionary in a.cards:
		var slot := str(card.slot)
		var title := CardPriceCopy.text(slot,counter_language) if slot=="f3_configuration" else _tool_caption(slot)
		var surface: bool = slot in SurfaceVisuals.SLOTS
		var image: Texture2D = null
		var framing := {}
		var caption := _observation_line(card)
		if slot=="f3_configuration": caption = CardPriceCopy.text(str(card.value),counter_language)
		if surface:
			caption = _counter_copy("이전 관찰. 표면을 다시 확인할 수 있습니다.","Earlier observation. You can examine the surface again.")
			if card.get("surface_current",true):
				var data := SurfaceVisuals.observed(a.cards,slot,int(a.surface_seed),a.surface_profiles)
				image = SurfaceVisuals.rx_texture(data)
				var side := str(card.get("surface_side","front"))
				var target := str(a.surface_profiles.get(slot,{}).get("target",""))
				if image!=null:
					framing = SurfaceContext.frame(str(a.def_id),side,target,_article_texture(str(a.def_id),"inspection",str(a.item_id),side=="back"))
					caption = _rx_surface_caption(slot,side)
					if data.get("base") not in SurfaceVisuals.MATERIALS:
						caption += " · "+_counter_copy("재질 합성 미지원","No material-specific rendering")
				else:
					caption = _counter_copy("이 표면의 관찰 이미지가 없습니다.","No image is available for this surface.")
		elif SurfaceContext.MODULE_ART.has(slot):
			image = _stock_crop(_article_texture(str(SurfaceContext.MODULE_ART[slot]),"inspection"))
		var fact := {"caption":caption,"short_caption":title,"texture":image,"context":framing,"is_surface":surface,"selected":card.selected,"public":card.public_active,"reobserve":card.get("reobserve",false)}
		if model.get("guide_deck",false):
			fact["current"] = card.get("deck_current",false)
			fact["value"] = "surface_observed" if surface else str(card.value)
			if slot in MarkingReference.SLOTS and fact.current:
				fact["texture"] = MarkingReference.reading_texture(slot,fact)
		fact["speech"] = _rx_speech_actions("fact",slot,a.get("statement_actions",{}))
		model.observations[slot] = fact
		if not rows.any(func(tool:Dictionary)->bool:return tool.slot==slot):
			rows.append(_rx_instrument(slot,card,true))
		# Reference follows independently acquired identity, never the hidden model.
		if slot=="identity" and not model.guide_deck:
			model.reference_models.append(_rx_public_model(str(card.value)))
	rows.sort_custom(func(left:Dictionary,right:Dictionary)->bool:
		var a_order := TOOL_ORDER.find(left.slot)
		var b_order := TOOL_ORDER.find(right.slot)
		if a_order==b_order: return str(left.slot)<str(right.slot)
		if a_order<0: return false
		return b_order<0 or a_order<b_order)
	model["judgment_speech"] = {}
	for slot: String in a.get("statement_actions",{}).get("hypothesis",{}):
		model.judgment_speech[slot] = _rx_speech_actions("hypothesis",slot,a.statement_actions)
	for guess: Dictionary in a.hypotheses:
		model.hypotheses.append({"slot":guess.slot,"caption":_tool_caption(str(guess.slot)),"judgment":guess.judgment})
	for claim: Dictionary in a.customer_claims:
		var line := {"caption":_text(str(claim.text_key))}
		if claim.can_challenge and a.accepted.is_empty():
			line.action = _rx_action("alpha_claim_challenge",_counter_copy("관찰을 들어 확인 요청","Question with observation"),{"claim_key":claim.claim_key})
		model.claims.append(line)
	match str(a.get("composite_access","")):
		"not_requested":
			if a.accepted.is_empty():
				model.consent = _rx_action("alpha_composite_consent",_counter_copy("안쪽도 봐도 될까요?","May I look inside?"))
		"granted":
			model.consent_reply = _counter_copy("안쪽도 보세요.","You can look inside.")
		"denied":
			model.consent_reply = _counter_copy("겉만 봐 주세요.","Only the outside, please.")

# The live guide receives visit-local, acquired evidence and recorded speech only.
func _rx_guide_identification(view: Dictionary,prior: Array,spoken: Array) -> void:
	var observed: Dictionary = view.observations.get("identity",{})
	var names := {}
	var candidates: Array[Dictionary] = []
	var judgment := str(view.judgments.get("identity",""))
	if observed.get("current",false) and str(observed.get("value","")) not in ["","unknown"]:
		var value := str(observed.value)
		var reference := CampaignCatalog.model_reference(value)
		var note := ""
		if not reference.is_empty():
			note = _counter_copy("기본 점유 · %d × %d칸","Base footprint · %d × %d cells")%[reference.width,reference.height]
		names[value] = _rx_public_value("identity",value)
		candidates.append({"id":value,"caption":names[value],"source":"current_identity",
			"note":note,"texture":PixelArt.article(value,"",false)})
	for history: Dictionary in [{"events":spoken,"prefix":"recorded_"},{"events":prior,"prefix":"prior_"}]:
		var later_actions := {}
		var candidate_positions := {}
		for event: Dictionary in history.events:
			var previous := str(event.get("previous_id",""))
			if event.get("slot")=="identity" and not previous.is_empty():
				later_actions[previous] = "withdrawn" if event.get("kind")=="withdraw" else "replaced"
		for event: Dictionary in history.events:
			var value := str(event.get("value",""))
			if event.get("slot")!="identity" or value in ["","unknown"] or event.get("kind")=="withdraw":
				continue
			var source := str(history.prefix)+("fact" if event.get("statement_kind")=="fact" else "hypothesis")
			names[value] = _rx_public_value("identity",value)
			var candidate := {"id":value,"caption":names[value],"source":source,"note":"","texture":null,
				"record_status":later_actions.get(str(event.get("action_id","")),"")}
			# Keep the newest status for repeated readings without changing the book order.
			var key := source+"/"+value
			if candidate_positions.has(key):
				candidates[int(candidate_positions[key])] = candidate
			else:
				candidate_positions[key] = candidates.size()
				candidates.append(candidate)
	if judgment not in ["","unknown"] and not names.has(judgment):
		names[judgment] = _rx_public_value("identity",judgment)
		candidates.append({"id":judgment,"caption":names[judgment],"source":"private_hypothesis","note":"","texture":null})
	view["identity_candidates"] = candidates
	view["identity_names"] = names

	# Batch reference candidates in the authority can be model-dependent. The
	# book can quote an acquired, supported reading without exposing that list.
	var slots: Dictionary = view.card_slots.duplicate()
	if slots.has("batch_detail"):
		var batch: Dictionary = view.observations.get("batch_detail",{})
		var reading := str(batch.get("value",""))
		slots["batch_detail"] = [reading] if batch.get("current",false) and reading not in ["","unknown"] and reading in slots.batch_detail else []
	view.card_slots = slots

func _rx_speech_actions(kind: String,slot: String,available: Dictionary) -> Array:
	var result: Array = []
	for payload: Dictionary in available.get(kind,{}).get(slot,[]):
		var id := "rx_evidence_"+slot if kind=="fact" else "rx_speak_judgment_"+slot
		var caption := _counter_copy("관찰 말하기","State observation") if kind=="fact" else _counter_copy("추정으로 말하기","State as opinion")
		match str(payload.op):
			"withdraw":
				id = ("rx_retract_" if kind=="fact" else "rx_withdraw_judgment_")+slot
				caption = _counter_copy("철회","Withdraw")
			"reaffirm":
				caption = _counter_copy("다시 말하기","Restate")
			"correct":
				caption = _counter_copy("정정해 말하기","Correct")
		result.append(_rx_action("alpha_statement_speak",caption,payload,id))
	return result

func _rx_exchange(event: Dictionary,pricing: Dictionary,buying: bool,actor: String,visit: String,seed: int) -> Dictionary:
	var slot := str(event.slot)
	var topic := CardPriceCopy.text(slot,counter_language)
	if topic.is_empty(): topic = _tool_caption(slot)
	var result: Dictionary = event.get("card_result",{})
	var value := _rx_public_value(slot,str(event.value))
	var known_value := _rx_public_value(slot,str(result.get("value","")))
	return CardExchange.project(event,pricing,{"language":counter_language,"actor":actor,"visit":visit,"seed":seed,
		"buying":buying,"topic":topic,"value":value,"known_value":known_value})

func _rx_public_value(slot: String,value: String) -> String:
	if value.is_empty(): return ""
	if slot=="identity": return RXGuide.label(value,_text,counter_language=="en")
	var word := CardPriceCopy.text(value,counter_language)
	return value if word.is_empty() else word

func _history_statement_caption(event: Dictionary) -> String:
	var tone := _counter_copy("관찰","Observation") if event.statement_kind=="fact" else _counter_copy("추정","Opinion")
	var value := str(event.value)
	var topic := _tool_caption(str(event.slot))
	if event.has("card_result"):
		var translated := CardPriceCopy.text(value,counter_language)
		if not translated.is_empty(): value = translated
		elif event.slot=="identity": value = RXGuide.label(value,_text,counter_language=="en")
		var category := CardPriceCopy.text(str(event.slot),counter_language)
		if not category.is_empty(): topic = category
	elif event.statement_kind=="hypothesis":
		match value:
			"minimal": value = _counter_copy("경미","Light")
			"moderate": value = _counter_copy("보통","Medium")
			"severe": value = _counter_copy("심함","Heavy")
			"metal": value = _counter_copy("금속","Metal")
			"plastic": value = _counter_copy("플라스틱","Plastic")
			"paper": value = _counter_copy("종이","Paper")
			"fabric": value = _counter_copy("직물","Fabric")
			"glass": value = _counter_copy("유리","Glass")
			_: value = _fact_caption(str(event.slot),value)
	else:
		value = _fact_caption(str(event.slot),value)
	if event.statement_kind=="hypothesis" and event.slot=="exterior": topic = _counter_copy("외관","Wear")
	if event.statement_kind=="hypothesis" and event.slot=="material": topic = _counter_copy("재질","Material")
	var label := "%s · %s · %s"%[tone,topic,value]
	match str(event.kind):
		"withdraw": return _counter_copy("철회 · ","Withdrawn · ")+label
		"correct": return _counter_copy("정정 · ","Corrected · ")+label
		"reaffirm": return _counter_copy("재제시 · ","Restated · ")+label
	return label

func _rx_surface_caption(slot: String,side: String) -> String:
	if slot=="display_damage_detail": return _counter_copy("표시창 표면","Display surface")
	return _counter_copy("외장 뒷면","Rear exterior") if side=="back" else _counter_copy("외장 앞면","Front exterior")

func _rx_trade_context(state: Dictionary,view: Dictionary,appraisal: Dictionary) -> Array[String]:
	var lines: Array[String] = []
	var id := str(appraisal.item_id)
	if not appraisal.we_buy and state.items.get(id,{}).get("owner_id","")=="player":
		var family := StockObjects.family(state,id)
		var basis := _basis_values(StockObjects.basis(state,family).get("basis",{}))
		lines.append(_counter_copy("장부 원가 · %s VKC / %s USD","Book basis · %s VKC / %s USD")%basis)
		var history: Dictionary = session.alpha_item_history(id,str(view.active.id))
		for entry: Dictionary in history.get("work_records",[]):
			if entry.has("expense"):
				lines.append(_counter_copy("기록된 작업 지출 · %s","Recorded work expense · %s")%_document_money(entry.expense))
				break
	if view.has("market_bulletin"):
		var market := CampaignMarket.market_key(state.alpha_shop.profile,id)
		for row: Dictionary in CampaignMarket.public_market_rows(state,counter_language):
			if row.id!=market: continue
			lines.append(_counter_copy("%s · %d일차 · %s","%s · Day %d · %s")%[row.label,row.day,row.supply])
			lines.append(_counter_copy("전일까지 상점 거래 %d건 · %s","Shop ledger through yesterday · %d trades · %s")%[row.trade_count,row.trend])
			break
	return lines

func _rx_trade_history(item_id: String,visit_id: String) -> Array:
	var rows: Array = []
	var history: Dictionary = session.alpha_item_history(item_id,visit_id)
	for record: Dictionary in history.records:
		var direction := _counter_copy("매입","Purchase") if record.direction=="purchase" else _counter_copy("판매","Sale")
		var amounts: Variant = record.get("amounts")
		var price := _document_money(amounts) if amounts is Dictionary else _counter_copy("개별 체결가 미기록","Individual price unrecorded")
		var facts := PackedStringArray()
		for fact: Dictionary in record.get("offer_reference",{}).get("facts",[]):
			facts.append("%s · %s"%[_tool_caption(str(fact.slot)),_fact_caption(str(fact.slot),fact.value)])
		for event: Dictionary in record.get("offer_reference",{}).get("statement_basis",[]):
			facts.append(_history_statement_caption(event))
		rows.append({"receipt":_counter_copy("%d일차 · %s · %s","D%d · %s · %s")%[int(record.minute/1440)+1,direction,price],"facts":"\n".join(facts)})
	for event: Dictionary in history.get("prior_statements",[]):
		rows.append({"receipt":_counter_copy("이전 방문에서 한 발언","Statement from an earlier visit"),"facts":_history_statement_caption(event)})
	return rows

func _rx_instrument(slot: String,row: Dictionary,acquired: bool) -> Dictionary:
	var handle := _tool_caption(slot)
	match slot:
		"wear_detail": handle = _counter_copy("외관","Wear")
		"material_detail": handle = _counter_copy("재질","Material")
		"display_damage_detail": handle = _counter_copy("표시부","Display")
		"identity": handle = _counter_copy("대조","Match")
		"casing_detail": handle = _counter_copy("각인 추출기","Mark extractor")
		"batch_detail": handle = _counter_copy("로트 추출","Read lot mark")
		"function_detail","condition_detail","basic_function_v1":
			handle = _counter_copy("기능","Test")
		"f3_configuration": handle = CardPriceCopy.text(slot,counter_language)
		"f3_part_a": handle = _counter_copy("부품 A","Part A")
		"f3_part_b": handle = _counter_copy("부품 B","Part B")
	return {"slot":slot,"caption":_tool_caption(slot),"handle":handle,
		"back":row.get("surface_side","front")=="back","acquired":acquired}

func _rx_model_index() -> Array:
	return RXGuide.index(session.public_model_index(),_text,counter_language=="en")

func _rx_public_model(model: String) -> Dictionary:
	var nameplate := RXGuide.label(model,_text,counter_language=="en")
	var description := ""
	var entry := CampaignCatalog.model_reference(model)
	if not entry.is_empty():
		description = _counter_copy("기본 점유 · %d × %d칸","Base footprint · %d × %d cells")%[entry.width,entry.height]
	# Only independently authored public guide entries are eligible here.
	var price_book := {} if not session.alpha_view().appraisal.get("card_price",{}).is_empty() else _public_offer_catalog({"def_id":model,"offer_currency":"VKC"})
	var published := PackedStringArray()
	for slot: Dictionary in price_book.get("slots",[]):
		if slot.get("effect")!="base": continue
		for option: Dictionary in slot.get("candidates",[]):
			var label := _text(str(option.label_key))
			if label!=str(option.label_key): published.append("%s · %d VKC"%[label,int(option.value)])
	if not published.is_empty():
		if not description.is_empty(): description += "\n"
		description += _counter_copy("도감 참고가","Guide prices")+"\n"+"\n".join(published)
	return {"name":nameplate,"description":description,"texture":_article_texture(model,"inspection")}

func _rx_open_model(model: String) -> void:
	if not _rx_mounted or rx_counter.guide_deck_active() or model not in session.public_model_index(): return
	rx_counter.show_model(_rx_public_model(model))

func _rx_requests(v: Dictionary, state: Dictionary) -> Array:
	var actor := str(v.active.actor_id)
	var rows: Array = []
	for id: String in v.contracts:
		var contract: Dictionary = v.contracts[id]
		if contract.supplier!=actor: continue
		var title := "%s · %s\n%s\n%s · %s"%[_actor_label(str(contract.supplier)),_text("alpha.contract.status."+str(contract.status)),_text("alpha.contract.header"),_document_money(contract.price),_counter_copy("기한 %d일차","Due day %d")%contract.due_day]
		var commands: Array = []
		if contract.can_accept:
			commands.append(_rx_action("alpha_contract_accept",_text("alpha.contract.accept"),{"contract_id":id}))
			commands.append(_rx_action("alpha_contract_decline",_text("alpha.contract.decline"),{"contract_id":id}))
		if contract.can_pay:
			commands.append(_rx_action("alpha_contract_pay",_text("alpha.contract.pay"),{"contract_id":id}))
		if contract.can_extend:
			commands.append(_rx_action("alpha_contract_extend",_text("alpha.contract.extend"),{"contract_id":id}))
		rows.append({"id":"alpha_contract_"+id,"caption":title,"actions":commands})
	for job: Dictionary in v.services.entries:
		if job.actor_id==actor and job.status!="unoffered":
			rows.append(_rx_service(job))
	for request: Dictionary in v.commissions.entries:
		if request.actor_id==actor and request.status!="unoffered":
			rows.append(_rx_commission(request,state))
	var fx: Dictionary = v.fx
	if fx.get("at_counter",false):
		var terms := _counter_copy("환전 · %d %s 지급 / %d %s 수령","Exchange · Pay %d %s / Receive %d %s")%[fx.give_amount,fx.give_currency,fx.receive_amount,fx.receive_currency]
		var commands: Array = []
		if fx.can_exchange:
			commands.append(_rx_action("alpha_fx_trade",_counter_copy("환전하기","Exchange"),{"quote_id":str(fx.quote_id)},"b3_fx_accept"))
		elif fx.settled:
			terms += "\n"+_counter_copy("환전 완료","Exchanged")
		else:
			terms += " · "+_counter_copy("자금 부족","Insufficient funds")
		rows.append({"id":"rx_fx_terms","form":"exchange","caption":terms,"actions":commands})
	return rows

func _rx_service(job: Dictionary) -> Dictionary:
	var commands: Array = []
	var model := _text("b2.item."+str(job.def_id))
	var status := _text("b2.service.status."+str(job.status))
	var due := int(job.recovery_day) if job.status=="overdue_custody" and int(job.get("recovery_day",0))>0 else int(job.due_day)
	var terms := _counter_copy("%s\n공임 %s · %d일차 반환","%s\nFee %s · Return D%d")%[model,_document_money(job.fee),due]
	var payload := {"job_id":str(job.job_id)}
	if job.can_accept:
		commands.append(_rx_action("alpha_service_accept",_counter_copy("맡겨 주세요","Leave it with me"),payload,"reply_service_accept"))
		commands.append(_rx_action("alpha_service_decline",_counter_copy("수리는 어렵겠습니다","I cannot repair it"),payload,"reply_service_decline"))
	if job.can_deliver:
		commands.append(_rx_action("alpha_service_deliver",_counter_copy("수리품 건네고 공임 받기","Hand it back and collect fee"),payload,"reply_service_deliver"))
	if job.can_return and not job.can_deliver:
		commands.append(_rx_action("alpha_service_return_unpaid",_counter_copy("공임 없이 돌려주기","Return without fee"),payload,"reply_service_return"))
	var row := {"id":"rx_service_terms","form":"intake","caption":terms+"\n"+status,"actions":commands}
	if job.can_accept or job.can_deliver or job.can_return:
		row.item = str(job.item_id)
		row.name = model
		row.article = _stock_crop(_article_texture(str(job.def_id),"counter",row.item))
	return row

func _rx_commission(request: Dictionary,state: Dictionary) -> Dictionary:
	var payload := {"request_id":str(request.request_id)}
	var commands: Array = []
	var title := _counter_copy("의뢰 · 보수 %s · %d일차까지","Order · Fee %s · Due D%d")%[_document_money(request.price),request.due_day]
	if request.can_accept:
		commands.append(_rx_action("alpha_commission_accept",_counter_copy("구해 보겠습니다","I will look for it"),payload,"reply_commission_accept"))
		commands.append(_rx_action("alpha_commission_decline",_counter_copy("어렵겠습니다","I cannot"),payload,"reply_commission_decline"))
	for id: String in request.reserve_options:
		var nameplate := _text("b2.item."+str(state.items[id].def_id))
		commands.append(_rx_action("alpha_commission_reserve",_counter_copy("예약 · ","Reserve · ")+nameplate,{"request_id":str(request.request_id),"item_id":id},"rx_reserve_"+id))
	var requested := _text(str(request.text_key)) if request.has("text_key") else ""
	var caption := title+"\n"+_text("b2.commission.status."+str(request.status))
	if not requested.is_empty() and requested!=str(request.get("text_key")): caption += "\n"+requested
	var row := {"id":"rx_commission_terms","form":"order","caption":caption,"actions":commands}
	if request.can_deliver:
		commands.append(_rx_action("alpha_commission_deliver",_counter_copy("부탁한 물건 건네기","Hand over goods"),payload,"reply_commission_deliver"))
		row.item = str(request.item_id)
		var def_id := str(state.items[row.item].def_id)
		row.name = _text("b2.item."+def_id)
		row.article = _stock_crop(_article_texture(def_id,"counter",row.item))
	return row

func _rx_action(kind: String, caption: String, payload: Dictionary={}, id: String="") -> Dictionary:
	return {"id":kind if id.is_empty() else id,"kind":kind,"caption":caption,"payload":payload}

func _rx_intent(kind: String,payload: Dictionary,visit: String,item: String,revision: int) -> void:
	if _blocked or _leaving_title or not _rx_mounted or not drawer.is_empty(): return
	var live: Dictionary = session.alpha_view()
	if live.phase!="CUSTOMER_ACTIVE" or live.active.id!=visit or int(session.snapshot().revision)!=revision: return
	if rx_counter.exchange_busy() and kind in ["settle","alpha_statement_speak","alpha_finish_customer"]: return
	# The visit action and drop were captured at one specific revision.
	if kind=="settle":
		if live.appraisal.get("item_id")!=item: return
		_settle_counter_trade(visit,item)
	else:
		var document := rx_counter.outgoing_document() if kind=="alpha_statement_speak" else {}
		_submit(kind,payload)
		if kind=="alpha_statement_speak" and live.appraisal.get("guide_deck",false) and not _blocked:
			var event: Dictionary = session.alpha_presentation_event(revision+1,kind,payload)
			if not event.is_empty(): rx_counter.play_exchange(str(event.event_id),document)

func _retry_save() -> void:
	if not pending_save or session==null: return
	if ShopConnection.retry_save(session,_repo,_slot()):
		pending_save = false
		_blocked = false
		_message = ""
		sound.prime(int(session.snapshot().revision))
		_sync_feedback_phase()
	refresh()
