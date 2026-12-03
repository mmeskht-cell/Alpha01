extends RefCounted
## RX3.7 prices are a projection of public speech within one visit.
const PROFILE := "card_price_policy"
const ID := "rx37_card_price_v1"
const GUIDE_DECK_ID := "rx371_guide_deck_v1"
const CATALOG = preload("res://src/domain/b3_integrated_catalog.gd")
const Documents = preload("res://src/content/packaged_documents.gd")
const PUBLIC_GUIDE := "res://data/presentation/public_reference_guide.json"
const F3 = preload("res://src/domain/b3_f3_composite_trial.gd")

const ELEMENTS := {
	"wear_detail":"exterior", "display_damage_detail":"exterior",
	"material_detail":"material",
	"function_detail":"function", "condition_detail":"function", "basic_function_v1":"function",
	"f3_configuration":"configuration",
}
const RATES := {
	"exterior":{"minimal":0,"moderate":-10,"severe":-25},
	"function":{"serviceable":10,"inoperable":-25},
	"configuration":{"complete":0,"missing":-15},
}

static func enabled(profile: Dictionary) -> bool:
	return profile.get(PROFILE) in [ID,GUIDE_DECK_ID]

static func guide_deck(profile: Dictionary) -> bool:
	return profile.get(PROFILE)==GUIDE_DECK_ID

static func source_valid(profile: Dictionary) -> bool:
	return (enabled(profile) and CATALOG.enabled(profile) and profile.has("visit_random")
		and profile.get("content_version")=="b3-finite-market-fx-m3"
		and profile.get("appraisal_id")=="alpha_b2_cards_pilot_1"
		and profile.get("spatial_opening")==1 and not profile.has("rx_policy")
		and not profile.has("civilian_supply") and not profile.has("visit_plan_policy"))

static func ordinary(profile: Dictionary, visit_id: String, visit: Dictionary) -> bool:
	return (enabled(profile) and visit.get("scope",{}).get("kind")=="ordinary"
		and visit_id not in profile.visit_random.locked_ids)

## The ordinary single-currency opening quote remains frozen in the existing
## visit terms until settlement. Authored model prices precede fallback quotes.
static func base(profile: Dictionary,context: Dictionary,day: int) -> Dictionary:
	if not ordinary(profile,str(context.visit_id),context.visit) or context.item.protected:
		return {}
	var terms: Dictionary = context.visit.prices[context.item_id]
	var currency := "VKC" if terms.VKC>0 and terms.USD==0 else ("USD" if terms.USD>0 and terms.VKC==0 else "")
	if currency.is_empty(): return {}
	var published := CATALOG.price_basis(profile,str(context.visit_id)) if currency=="VKC" else 0
	# This model has an authored independent price; its legacy opening bid
	# uses the hidden live function signal and cannot seed the card price.
	if context.visit_id==F3.SELL and F3.enabled(profile) and currency=="VKC":
		published = int(F3.VISITS[F3.SELL][4])
	return {"base":published if published>0 else int(terms[currency]),"currency":currency,
		"source":"model_reference" if published>0 else "opening_quote","day":day}

## Existing fictional catalog samples, independent of the inspected specimen.
static func batch_candidates(model: String) -> Array:
	var chapter := "batch_id" if model=="portable_radio" else ("model_id" if model=="fictional_watch_p2" else "")
	if chapter.is_empty(): return []
	var guide := Documents.read_object(PUBLIC_GUIDE)
	if guide.get("version")!=1: return []
	var samples: Dictionary = guide.get("comparisons",{}).get(model+"/"+chapter,{}).get("samples",{})
	var result: Array = ["unknown"]
	for sample: Variant in samples.values():
		if sample is String and not sample.is_empty() and sample.length()<=32:
			result.append(sample)
	return result if result.size()>1 else []

static func element(slot: String) -> String:
	return str(ELEMENTS.get(slot,slot))

static func standing(events: Array) -> Dictionary:
	var latest := {}
	for event: Dictionary in events:
		if event.has("card_result"):
			latest[element(str(event.slot))] = event
	return latest

static func amount(opening: int, percent: int) -> int:
	@warning_ignore("integer_division")
	var rounded: int = (opening*(100+clampi(percent,-50,50))+50)/100
	return maxi(1,rounded)

static func _rate(event: Dictionary) -> int:
	if event.get("kind")=="withdraw" or event.card_result.response!="accepted":
		return 0
	var rates: Dictionary = RATES.get(element(str(event.slot)),{})
	return int(rates.get(event.reading.get("value"),0))

static func project(opening: Dictionary,events: Array) -> Dictionary:
	if opening.is_empty(): return {}
	var result := opening.duplicate()
	var latest := {}
	var sum := 0
	var current := int(opening.base)
	for event: Dictionary in events:
		if not event.has("card_result"): continue
		var key := element(str(event.slot))
		var before := current
		sum += _rate(event)
		if latest.has(key): sum -= _rate(latest[key])
		latest[key] = event
		current = amount(int(opening.base),sum)
		result["last"] = event.card_result.duplicate()
		result.last["delta"] = current-before
		result.last["slot"] = event.slot
		result.last["op"] = event.kind
	result["amount"] = current
	return result

static func response(kind: String,slot: String,reading: Dictionary,evidence: Dictionary,claim: Dictionary) -> Dictionary:
	if not claim.is_empty():
		return {"response":"rebutted","reason":"customer_claim","text_key":claim.text_key}
	if kind=="fact":
		return {"response":"accepted","reason":"direct_observation"}
	if evidence.is_empty():
		return {"response":"held","reason":"no_evidence"}
	# Visual appraisal relies on the player's interpretation of the public
	# surface. Numeric wear and the actual specimen grade never grade a guess.
	if slot=="exterior" or (slot=="material" and evidence.get("value") not in ["metal","plastic","paper","fabric","glass"]):
		return {"response":"accepted","reason":"surface_observation"}
	if reading.get("value")==evidence.get("value"):
		return {"response":"accepted","reason":"matching_observation"}
	return {"response":"rebutted","reason":"conflicting_observation","value":str(evidence.get("value"))}
