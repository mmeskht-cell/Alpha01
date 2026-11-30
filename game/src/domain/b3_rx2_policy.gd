extends RefCounted
## A version-bound decision policy. The existing visit owns its quote, and
## GameSession still owns every mutation and makes every transfer.
const Rules = preload("res://src/domain/value_rules.gd")
const Catalog = preload("res://src/domain/b3_integrated_catalog.gd")
const ID := "rx2_ordinary_v1"
const APPRAISAL := "alpha_b2_cards_pilot_1"
const SLOT := "b3_rx2_lab_v1"
const TERMS := "res://data/alpha_b3/rx2/policy_v1.json"
const SURFACES := "res://data/alpha_b3/rx2/surfaces_v1.json"
const GUIDE := "res://data/alpha_b3/rx2/public_guide_v1.json"

static var _terms: Dictionary
static var _binding: Dictionary

static func binding() -> Dictionary:
	if not _binding.is_empty(): return _binding.duplicate()
	var hashes := {}
	for path: String in [TERMS,SURFACES,GUIDE,Catalog.PATH]:
		var contents := FileAccess.get_file_as_string(path)
		if contents.is_empty(): return {}
		hashes[path.get_file()] = contents.sha256_text()
	var reader := JSON.new()
	if reader.parse(FileAccess.get_file_as_string(TERMS))!=OK or not reader.data is Dictionary: return {}
	var values: Dictionary = reader.data
	if not Rules.keys(values,["version","default_flex_pct","max_flex_pct","urgency_pct","relationship_pct","evidence_pct","band_min_pct","band_max_pct","reply_distance_pct","max_offers"]): return {}
	if values.version!=1 or not Rules.integer(values.max_offers,1,3): return {}
	for name: String in ["default_flex_pct","max_flex_pct","urgency_pct","relationship_pct","evidence_pct","reply_distance_pct"]:
		if not Rules.integer(values[name],1,25): return {}
	if not Rules.integer(values.band_min_pct,50,100) or not Rules.integer(values.band_max_pct,100,150): return {}
	if values.default_flex_pct>values.max_flex_pct: return {}
	_terms = Rules.normalized(values)
	_binding = {"id":ID,"sources":hashes}
	return _binding.duplicate(true)

static func enabled(profile: Dictionary) -> bool:
	return profile.get("rx_policy",{}).get("id","")==ID

static func source_valid(profile: Dictionary) -> bool:
	var version := binding()
	return (not version.is_empty() and profile.get("rx_policy")==version and profile.get("integrated_catalog")==1
		and profile.get("appraisal_id")==APPRAISAL and profile.get("spatial_opening")==1
		and profile.has("visit_random") and not profile.has("civilian_supply") and not profile.has("visit_plan_policy"))

static func eligible(state: Dictionary,context: Dictionary) -> bool:
	var profile: Dictionary = state.alpha_shop.profile
	return (enabled(profile) and not Catalog.visit_item(profile,str(context.visit_id)).is_empty()
		and context.visit.scope.kind=="ordinary" and context.visit.scope.required_ids.is_empty()
		and not context.item.protected and not Catalog.specimen(profile,str(context.item_id),context.item).is_empty())

static func offer_limit() -> int:
	return int(_terms.get("max_offers",3))

static func spendable(state: Dictionary, visit: Dictionary, market: Dictionary, currency: String) -> int:
	var reserve := 0 if visit.buyer=="player" else int(market.get("reserve",0))
	return maxi(0,int(state.wallets[visit.buyer][currency])-reserve)

static func evaluate(state: Dictionary, context: Dictionary, row: Dictionary, market: Dictionary, amount: int, currency: String) -> Dictionary:
	var visit: Dictionary = context.visit
	var q: int = int(visit.prices[context.item_id][currency])
	var funds := spendable(state,visit,market,currency)
	if amount>funds or q<1: return {"response":"declined"}
	var bounds := _tolerance(state,context,row,market,q,funds)
	if _within(amount,bounds): return {"response":"accepted"}
	var distance := absi(amount-q)
	if distance>maxi(1,_portion(q,int(_terms.reply_distance_pct))) or not _within(q,bounds): return {"response":"declined"}
	# A midpoint can be proposed if it is already viable. Never clamp a
	# displayed counter to the private bound, which would disclose the limit.
	var compromise := roundi((q+amount)/2.0)
	if compromise==amount or compromise<1 or not _within(compromise,bounds):
		compromise = q
	return {"response":"countered","counter_amount":compromise}

static func _tolerance(state: Dictionary,context: Dictionary,row: Dictionary,market: Dictionary,q: int,funds: int) -> Dictionary:
	var visit: Dictionary = context.visit
	var buy: bool = visit.buyer=="player"
	var actor := str(visit.seller if buy else visit.buyer)
	var specimen := Catalog.specimen(state.alpha_shop.profile,str(context.item_id),context.item)
	var native_basis := int(specimen.purchase if buy else specimen.sale)
	var flex := int(_terms.default_flex_pct)
	var cash_pressure: bool = buy and int(state.wallets[actor].VKC)<native_basis*2
	if (cash_pressure and not market.get("shortage",false)) or (not buy and market.get("shortage",false)):
		flex += int(_terms.urgency_pct)
	var memory := signi(int(market.get("prior",0)))
	flex += memory*int(_terms.relationship_pct)
	if _supportive(context,row,buy):
		var expertise := ("%s/%s/%s"%[state.alpha_shop.profile.visit_random.seed,actor,specimen.market]).sha256_text().left(2).hex_to_int()%3
		flex += int(_terms.evidence_pct) if expertise>0 else maxi(1,int(_terms.evidence_pct/2))
	flex = clampi(flex,0,int(_terms.max_flex_pct))
	var room := _portion(native_basis, flex)
	var lower := maxi(1,mini(q,ceili(native_basis*int(_terms.band_min_pct)/100.0)))
	var upper := maxi(q,floori(native_basis*int(_terms.band_max_pct)/100.0))
	return {"low":maxi(lower,q-room) if buy else lower,"high":mini(q,funds) if buy else mini(funds,mini(upper,q+room))}

static func _supportive(context: Dictionary,row: Dictionary,buy: bool) -> bool:
	var item: Dictionary = context.item
	var versions: Dictionary = item.field_versions
	for slot: String in row.selected:
		var fact: Dictionary = row.observed.get(slot,{})
		if fact.get("kind")!="fact": continue
		var observed: Dictionary = fact.get("version",{})
		if (slot=="function_detail" and observed.get("functional",-1)==versions.functional
				and fact.get("value")==("inoperable" if buy else "serviceable")):
			return true
		if (buy and slot=="wear_detail" and observed.get("composition",-1)==versions.composition
				and typeof(fact.get("value")) in [TYPE_FLOAT,TYPE_INT] and float(fact.value)>=30.0):
			return true
	return false

static func _portion(amount: int, percentage: int) -> int:
	return floori(float(amount)*percentage/100.0)

static func _within(price: int,bounds: Dictionary) -> bool:
	return price>=int(bounds.low) and price<=int(bounds.high)

static func shelf_visit(state: Dictionary, visit_id: String) -> bool:
	var profile: Dictionary = state.alpha_shop.profile
	if not enabled(profile) or not visit_id.ends_with("_sale"): return false
	var template := Catalog.visit_item(profile,visit_id)
	var visit: Dictionary = state.visits.get(visit_id,{})
	return (not template.is_empty() and visit.get("seller")=="player" and visit.scope.kind=="ordinary"
		and not visit.scope.completed and visit.scope.required_ids.is_empty() and visit.prices.size()==1)


static func shelf_options(state: Dictionary, visit_id: String, market: Dictionary) -> Array:
	if not shelf_visit(state,visit_id): return []
	var shop: Dictionary = state.alpha_shop
	var template := Catalog.visit_item(shop.profile,visit_id)
	var market_key := Catalog.market_key(shop.profile,template)
	var visit: Dictionary = state.visits[visit_id]
	var selected: String = str(visit.prices.keys()[0])
	var models := Catalog.models()
	if not models.has(selected) or market_key.is_empty(): return []
	# The market has already set the day/actor quote. Apply its same bounded
	# adjustment to the substitute's own authored basis.
	var original_adjustment := int(visit.prices[selected].VKC)-int(models[selected].sale)
	var frozen: Dictionary = shop.appraisal.get("rx2_shelf_adjustments",{})
	var adjustment := int(frozen.get(visit_id,original_adjustment))
	var output: Array = []
	for id: String in shop.displayed:
		var item: Dictionary = state.items.get(id,{})
		if item.get("inventory")!="storefront_grid" or item.owner_id!="player" or item.custodian_id!="player": continue
		if item.status!="stock" or item.protected or not item.reservation_id.is_empty() or not item.parent_id.is_empty(): continue
		if Catalog.market_key(shop.profile,id)!=market_key or Catalog.specimen(shop.profile,id,item).is_empty(): continue
		var basis := int(models[id].sale)
		var minimum := maxi(1,ceili(basis*int(_terms.band_min_pct)/100.0))
		var maximum := maxi(minimum,floori(basis*int(_terms.band_max_pct)/100.0))
		var quote := clampi(basis+adjustment,minimum,maximum)
		if quote>spendable(state,visit,market,"VKC"): continue
		output.append({"item_id":id,"def_id":item.def_id,"quote":quote})
	output.sort_custom(func(a:Dictionary,b:Dictionary)->bool:
		if a.item_id==template: return b.item_id!=template
		if b.item_id==template: return false
		return str(a.item_id)<str(b.item_id))
	return output

static func open_shelf(state: Dictionary,visit_id: String,market: Dictionary) -> String:
	var original := Catalog.visit_item(state.alpha_shop.profile,visit_id)
	var actual: Dictionary = state.visits[visit_id].prices[original]
	var adjustment := int(actual.VKC)-Catalog.price_basis(state.alpha_shop.profile,visit_id)
	state.alpha_shop.appraisal.rx2_shelf_adjustments[visit_id] = adjustment
	return choose_shelf(state,visit_id,market)

static func choose_shelf(state: Dictionary, visit_id: String, market: Dictionary, item_id: String="") -> String:
	var available := shelf_options(state,visit_id,market)
	if available.is_empty(): return "alpha_rx2_shelf_unavailable"
	for option: Dictionary in available:
		if not item_id.is_empty() and option.item_id!=item_id: continue
		state.visits[visit_id].prices = {option.item_id:{"VKC":option.quote,"USD":0}}
		return ""
	return "alpha_rx2_shelf_unavailable"
