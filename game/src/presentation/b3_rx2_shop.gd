extends "res://src/presentation/b3_rx_shop.gd"
const Values = preload("res://src/domain/b3_rx2_public_value.gd")
const Trial = preload("res://src/content/b3_rx2_campaign_seed.gd")
const TRIAL_TITLE := "res://scenes/app/b3_rx2_title.tscn"

func _ready() -> void:
	if save_directory_override.is_empty():
		campaign_save_root = Trial.ROOT
	super._ready()

func _slot() -> String:
	return Trial.SLOT

func _week_source_for_selection(seed_value: int,_selection: Dictionary) -> Dictionary:
	return Trial.content(seed_value)

func _title_destination() -> Node:
	var scene := load(TRIAL_TITLE) as PackedScene
	var title := scene.instantiate()
	title.set("save_directory_override",campaign_save_root)
	return title

func _rx_view(v: Dictionary) -> Dictionary:
	var model := super._rx_view(v)
	model["rx2_estimate"] = true
	var options: Array = v.get("rx2_shelf_items",[])
	if options.size()>1:
		model["rx2_shelf"] = []
		for option: Dictionary in options:
			model.rx2_shelf.append({"id":option.item_id,"name":RXGuide.label(str(option.def_id),_text,counter_language=="en")})
		var need := {
			"market_food":_counter_copy("식료품","food"),
			"market_medical":_counter_copy("생활·위생 물자","household supplies"),
			"workshop_tools":_counter_copy("공구류","tools"),
			"port_electronics":_counter_copy("전자용품","electronics"),
		}
		var category := str(need.get(v.get("rx2_need"),_counter_copy("동종 물품","goods of this kind")))
		if str(model.spoken).is_empty():
			model.dialogue = _counter_copy("진열해 둔 %s을 보고 싶습니다.","I'd like to see the %s on your shelf.")%category
	var last: Dictionary = model.last_offer
	if last.get("response")=="countered" and str(model.spoken).is_empty():
		if model.accepted.is_empty():
			model.dialogue = _counter_copy("%d %s이면 거래하겠습니다.","I can deal at %d %s.")%[last.counter_amount,last.currency]
		else:
			model.dialogue = _counter_copy("그 값에 합의했습니다.","We have an agreement.")
	return model

func _rx_open_model(model: String) -> void:
	if not _rx_mounted or model not in session.public_model_index(): return
	var page := _rx_public_model(model)
	var view: Dictionary = session.alpha_view()
	var direction := "purchase" if view.appraisal.get("we_buy",true) else "sale"
	var side := _counter_copy("매입","Purchase") if direction=="purchase" else _counter_copy("판매","Sale")
	var denomination := str(view.appraisal.get("offer_currency","VKC"))
	var guide := Values.guide(model,direction,denomination)
	var lines := PackedStringArray()
	if not guide.is_empty():
		var assumptions := {
			"intact_packaging":_counter_copy("겉포장 양호 사례","Intact packaging"),
			"observed_working":_counter_copy("작동 확인 사례","Observed working"),
			"usable":_counter_copy("사용 가능한 사례","Usable condition"),
		}
		lines.append(_counter_copy("11월 초 항구 게시판 · %s %d–%d %s","Early November port bulletin · %s %d–%d %s")%[side,guide.low,guide.high,denomination])
		lines.append(str(assumptions.get(guide.condition,"")))
	else:
		lines.append(_counter_copy("공개 시세 자료 부족","No matching public guide price"))
	if not lines.is_empty(): page.description += "\n"+"\n".join(lines)
	var samples := Values.samples(session.snapshot(),model,direction,denomination)
	page["historical"] = {}
	for condition: String in ["","serviceable","inoperable","exterior_minimal","exterior_moderate","exterior_severe"]:
		var history := Values.comparable_band(samples,condition)
		page.historical[condition] = _rx_historical_text(history,denomination)
	rx_counter.show_model(page)

func _rx_historical_text(history: Dictionary,denomination: String) -> String:
	if history.has("low"):
		return _counter_copy("실제 체결 · %d–%d %s · %d건 · D%d–D%d","Actual trades · %d–%d %s · %d samples · D%d–D%d")%[history.low,history.high,denomination,history.count,history.first,history.day]
	if history.has("sample"):
		return _counter_copy("실제 체결 한 사례 · %d %s · D%d","One settled example · %d %s · D%d")%[history.sample,denomination,history.day]
	return _counter_copy("이 조건의 체결 기록이 없습니다.","No matching settled trades.")
