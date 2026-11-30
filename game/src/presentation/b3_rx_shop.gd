extends "res://src/presentation/b3_campaign_shop.gd"
## RX1.1 and RX2 share the desk presentation. The campaign host still owns
## commands, saves and receipts for the selected campaign.
const RXDayReceipt = preload("res://src/presentation/b3_rx_day_receipt.gd")
const RXGuide = preload("res://src/presentation/b3_rx_model_guide.gd")
const RXCounter = preload("res://src/presentation/b3_rx_counter.gd")
const PixelArt = preload("res://src/presentation/b3_rx3_art.gd")
var rx_counter: RXCounter
var _rx_mounted := false

func _product_art() -> Dictionary:
	return PixelArt.SCENES

func _visitor_texture(actor: String) -> Texture2D:
	var portrait := PixelArt.portrait(actor)
	return portrait if portrait else super._visitor_texture(actor)

func _article_texture(model: String, role: String, item: String = "", rear: bool = false) -> Texture2D:
	var next := PixelArt.article(model,item,rear)
	return next if next else super._article_texture(model,role,item,rear)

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
	if is_instance_valid(rx_counter): rx_counter.visible = _rx_mounted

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
	_rx_mounted = true
	rx_counter.show()
	var model := _rx_view(v)
	rx_counter.bind(model)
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
	var receipt := RXDayReceipt.project(session.snapshot(),int(v.day))
	var heading := _counter_copy("오늘의 영업 전표","Today's shop receipt")
	var sheet := _desk_paper("receipt",Rect2(392,116,496,275))
	sheet.name = "rx_day_receipt"
	sheet.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ink_label(sheet,heading,Rect2(16,12,461,41),18)
	var cash := _counter_copy("입금 %s  /  지출 %s","In %s  /  Out %s")%[_document_money(receipt.cash_in),_document_money(receipt.cash_out)]
	_ink_label(sheet,cash,Rect2(16,58,461,58),15).name = "rx_day_cash"
	var margin := _counter_copy("오늘 체결한 상품 판매 없음","No merchandise sales today")
	if receipt.merchandise_sales>0:
		margin = _counter_copy("확인된 상품 매매 차액 %d VKC / %d USD","Known merchandise margin %d VKC / %d USD")%[receipt.margin.VKC,receipt.margin.USD]
		if receipt.margin_missing.VKC+receipt.margin_missing.USD>0:
			margin += " · "+_counter_copy("일부 원가 미상","Some basis unknown")
	_ink_label(sheet,margin,Rect2(16,118,461,61),15).name = "rx_day_margin"
	_ink_label(sheet,_counter_copy("정비 지출 %s","Work expenses %s")%_document_money(receipt.work_paid),Rect2(16,181,461,34),14)
	_ink_label(sheet,_counter_copy("창고 %d · 매대 %d · 수탁 %d","Stock %d · Shelf %d · Custody %d")%[receipt.stock,receipt.shelf,receipt.custody],Rect2(16,220,461,43),14).name = "rx_day_stock"
	_rx_due_slip(v)

func _rx_due_slip(v: Dictionary) -> void:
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
	if due.is_empty(): return
	due.sort_custom(func(a:Dictionary,b:Dictionary)->bool:return int(a.day)<int(b.day))
	var paper_slip := _desk_paper("notes",Rect2(901,118,338,271))
	paper_slip.name = "rx_day_obligations"
	paper_slip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var summary := PackedStringArray()
	for i: int in range(mini(2,due.size())): summary.append(str(due[i].text))
	if due.size()>2: summary.append(_counter_copy("나머지는 장부에서","More in the ledger"))
	_ink_label(paper_slip,"\n".join(summary),Rect2(14,9,307,94),14)
	for i: int in range(mini(2,contractual.size())):
		var row: Dictionary = contractual[i]
		var button := _desk_action(str(row.id),str(row.caption),Rect2(915,229+i*56,309,49),func()->void:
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

func _cancel_local() -> bool:
	if _rx_mounted and rx_counter.take_back(): return true
	return super._cancel_local()

func _rx_view(v: Dictionary) -> Dictionary:
	var a: Dictionary = v.appraisal
	var can_trade := not a.is_empty()
	var actor := str(v.active.actor_id)
	var snapshot: Dictionary = session.snapshot()
	var requests := _rx_requests(v,snapshot)
	var subject := _rx_subject(a,requests)
	var purposes := _customer_requests(v)
	var speech := _counter_speech(v,purposes)
	var notice := _visible_notice()
	if _message.begins_with("입력 거절: ") and _message.ends_with("insufficient_funds"):
		notice = _counter_copy("거래에 필요한 돈이 부족합니다.","There is not enough money to settle.")
	if speech==str(v.active.get("purpose_key")):
		speech = _counter_copy("무엇을 도와드릴까요?","What can I do for you?")
	var model := {
		"visit":str(v.active.id),"item":str(subject.get("item","")),"revision":int(snapshot.revision),
		"speaker":_actor_label(actor),"dialogue":speech,"notice":notice,"wallet":snapshot.wallets.player,
		"language":counter_language,"reading_scale":reading_scale,"requests":requests,
		"article":subject.get("texture"),"article_back":subject.get("back"),"article_label":str(subject.get("label","")),
		"inspectable":can_trade,"direction":("buy" if a.we_buy else "sell") if can_trade else "",
		"currency":str(a.get("offer_currency","")),"quote":_public_offer_basis(v) if can_trade else {},
		"accepted":a.get("accepted",{}),"last_offer":a.offers.back() if can_trade and not a.offers.is_empty() else {},
		"tools":[],"observations":{},"claims":[],"judgments":a.get("surface_judgments",{}),"hypotheses":[],
		"reference_models":[],"model_index":_rx_model_index() if can_trade else [],"actions":[],
		"links":[{"id":"stock","node":"stockroom","icon":PixelArt.CELL,"caption":_counter_copy("재고","Stock")},{"id":"ledger","node":"ledger","icon":PixelArt.GUIDE,"caption":_counter_copy("장부","Ledger")},{"id":"news","node":"news","icon":PixelArt.PAPER,"caption":_counter_copy("신문","News")}],
	}
	if can_trade:
		_rx_appraisal(model,a)
	if can_trade and a.get("accepted",{}).is_empty() and v.active.id=="watch_a" and snapshot.alpha_shop.week_pawn.status=="available":
		var due := _counter_copy("담보 %d VKC · 상환 %d VKC / %d일차","Pledge %d VKC · Repay %d VKC by D%d")%[WeekPawn.PRINCIPAL.VKC,WeekPawn.REPAYMENT.VKC,snapshot.alpha_shop.week_pawn.due]
		requests.append({"id":"rx_pledge_terms","caption":due,"actions":[_rx_action("week_pledge",_counter_copy("담보로 받기","Accept pledge"))]})
	if v.can_exchange and a.get("accepted",{}).is_empty():
		model.actions.append(_rx_action("alpha_exchange_contact",_counter_copy("연락처 받기","Exchange contacts"),{"actor_id":actor,"accepted":true}))
	# The protected opening contract must receive a response before departure.
	if not v.contracts.get("rad1_first",{}).get("can_accept",false) or v.active.id!="alpha_marcus_intro":
		var caption := _counter_copy("응대 마치기","End visit")
		if can_trade and a.accepted.is_empty() and purposes.is_empty():
			caption = _counter_copy("거래 없이 보내기","Decline trade")
		model.actions.append(_rx_action("alpha_finish_customer",caption))
	return model

func _rx_subject(a: Dictionary, requests: Array) -> Dictionary:
	if not a.is_empty():
		var id := str(a.item_id)
		var model := str(a.def_id)
		var back: Texture2D = null
		if id!="R003" and Art.ITEMS.model_art.get(model,{}).has("back"):
			back = _article_texture(model,"inspection",id,true)
		return {"item":id,"texture":_article_texture(model,"inspection",id),"back":back}
	for request: Dictionary in requests:
		if request.has("item"):
			return {"item":request.item,"texture":request.get("article"),"label":request.get("name","")}
	return {}

func _rx_appraisal(model: Dictionary, a: Dictionary) -> void:
	var rows: Array = model.tools
	for tool: Dictionary in a.tools:
		var slot := str(tool.id)
		rows.append({"slot":slot,"caption":_tool_caption(slot),"back":tool.get("surface_side","front")=="back","acquired":false})
	for card: Dictionary in a.cards:
		var slot := str(card.slot)
		var title := _tool_caption(slot)
		var surface: bool = slot in SurfaceVisuals.SLOTS
		var image: Texture2D = null
		var caption := _observation_line(card)
		if surface:
			var data := SurfaceVisuals.observed(a.cards,slot,int(a.surface_seed),a.surface_profiles)
			image = SurfaceVisuals.texture_for(data,PixelArt.ROOT+"surfaces/",96)
			caption = _counter_copy("표면 관찰","Surface observation")
			if not card.get("surface_current",true):
				caption = _counter_copy("이전 관찰","Earlier observation")
			elif image==null:
				caption = _counter_copy("표면 관찰 이미지가 없습니다.","No image is available for this surface.")
		var fact := {"caption":caption,"short_caption":title,"texture":image,"selected":card.selected,"public":card.public_active,"reobserve":card.get("reobserve",false)}
		if card.public_active:
			fact.retract = _rx_action("alpha_statement_retract",_counter_copy("공개한 근거 철회","Withdraw statement"),{"slot":slot},"rx_retract_"+slot)
		elif card.ever_disclosed:
			fact.reaffirm = _rx_action("alpha_statement_reaffirm",_counter_copy("이 근거 다시 제시","Reaffirm statement"),{"slot":slot},"rx_reaffirm_"+slot)
		model.observations[slot] = fact
		if not rows.any(func(tool:Dictionary)->bool:return tool.slot==slot):
			rows.append({"slot":slot,"caption":title,"back":card.get("surface_side","front")=="back","acquired":true})
		# Reference follows independently acquired identity, never the hidden model.
		if slot=="identity":
			model.reference_models.append(_rx_public_model(str(card.value)))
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

func _rx_model_index() -> Array:
	return RXGuide.index(session.public_model_index(),_text,counter_language=="en")

func _rx_public_model(model: String) -> Dictionary:
	var nameplate := RXGuide.label(model,_text,counter_language=="en")
	var description := ""
	var entry := CampaignCatalog.model_reference(model)
	if not entry.is_empty():
		description = _counter_copy("기본 점유 · %d × %d칸","Base footprint · %d × %d cells")%[entry.width,entry.height]
	# Only independently authored public guide entries are eligible here.
	var price_book := _public_offer_catalog({"def_id":model,"offer_currency":"VKC"})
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
	if not _rx_mounted or model not in session.public_model_index(): return
	rx_counter.show_model(_rx_public_model(model))

func _rx_requests(v: Dictionary, state: Dictionary) -> Array:
	var actor := str(v.active.actor_id)
	var rows: Array = []
	for id: String in v.contracts:
		var contract: Dictionary = v.contracts[id]
		if contract.supplier!=actor: continue
		var title := "%s · %s\n%s\n%s / %s"%[_actor_label(actor),_text("alpha.contract.status."+str(contract.status)),_text("alpha.contract.header"),_document_money(contract.price),_counter_copy("기한 %d일차","Due day %d")%contract.due_day]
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
		elif not fx.settled:
			terms += " · "+_counter_copy("자금 부족","Insufficient funds")
		rows.append({"id":"rx_fx_terms","caption":terms,"actions":commands})
	return rows

func _rx_service(job: Dictionary) -> Dictionary:
	var commands: Array = []
	var model := _text("b2.item."+str(job.def_id))
	var status := _text("b2.service.status."+str(job.status))
	var terms := _counter_copy("%s · 공임 %s · %d일차 반환","%s · Fee %s · Return D%d")%[model,_document_money(job.fee),job.due_day]
	var payload := {"job_id":str(job.job_id)}
	if job.can_accept:
		commands.append(_rx_action("alpha_service_accept",_counter_copy("맡겨 주세요","Leave it with me"),payload,"reply_service_accept"))
		commands.append(_rx_action("alpha_service_decline",_counter_copy("수리는 어렵겠습니다","I cannot repair it"),payload,"reply_service_decline"))
	if job.can_deliver:
		commands.append(_rx_action("alpha_service_deliver",_counter_copy("수리품 건네고 공임 받기","Hand it back and collect fee"),payload,"reply_service_deliver"))
	if job.can_return and not job.can_deliver:
		commands.append(_rx_action("alpha_service_return_unpaid",_counter_copy("공임 없이 돌려주기","Return without fee"),payload,"reply_service_return"))
	var row := {"id":"rx_service_terms","caption":terms+"\n"+status,"actions":commands}
	if job.can_accept or job.can_deliver or job.can_return:
		row.item = str(job.item_id)
		row.name = model
		row.article = _article_texture(str(job.def_id),"counter",row.item)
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
	var row := {"id":"rx_commission_terms","caption":caption,"actions":commands}
	if request.can_deliver:
		commands.append(_rx_action("alpha_commission_deliver",_counter_copy("부탁한 물건 건네기","Hand over goods"),payload,"reply_commission_deliver"))
		row.item = str(request.item_id)
		var def_id := str(state.items[row.item].def_id)
		row.name = _text("b2.item."+def_id)
		row.article = _article_texture(def_id,"counter",row.item)
	return row

func _rx_action(kind: String, caption: String, payload: Dictionary={}, id: String="") -> Dictionary:
	return {"id":kind if id.is_empty() else id,"kind":kind,"caption":caption,"payload":payload}

func _rx_intent(kind: String,payload: Dictionary,visit: String,item: String,revision: int) -> void:
	if _blocked or _leaving_title or not _rx_mounted or not drawer.is_empty(): return
	var live: Dictionary = session.alpha_view()
	if live.phase!="CUSTOMER_ACTIVE" or live.active.id!=visit or int(session.snapshot().revision)!=revision: return
	# The visit action and drop were captured at one specific revision.
	if kind=="settle":
		if live.appraisal.get("item_id")!=item: return
		_settle_counter_trade(visit,item)
	else:
		_submit(kind,payload)

func _retry_save() -> void:
	if not pending_save or session==null: return
	if ShopConnection.retry_save(session,_repo,_slot()):
		pending_save = false
		_blocked = false
		_message = ""
		sound.prime(int(session.snapshot().revision))
		_sync_feedback_phase()
	refresh()
