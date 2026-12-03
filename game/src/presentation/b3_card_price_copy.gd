extends RefCounted
## Counter-owned KO/EN strings. The speech journal stores reason keys.
const LINES := {
	"model_reference":["기본 시세","Model reference"],
	"opening_quote":["기준 호가 · 시세 자료 부족","Opening quote · No published price"],
	"accepted":["인정","Accepted"],
	"rebutted":["반박","Disputed"],
	"held":["보류","Held"],
	"withdrawn":["철회","Withdrawn"],
	"direct_observation":["직접 관찰","Direct observation"],
	"no_evidence":["제시한 근거 부족","No supporting evidence"],
	"surface_observation":["공개한 표면 관찰","Shared surface observation"],
	"matching_observation":["관찰과 일치","Matches observation"],
	"conflicting_observation":["공개 관찰과 다름","Conflicts with shown evidence"],
	"customer_claim":["손님이 앞서 한 말과 다름","Conflicts with the customer's account"],
	"identity":["모델","Model"],
	"exterior":["외관","Wear"],
	"material":["재질","Material"],
	"function_detail":["기능","Function"],
	"condition_detail":["기능","Function"],
	"basic_function_v1":["기능","Function"],
	"batch_detail":["표식","Marking"],
	"f3_configuration":["구성","Configuration"],
	"f3_part_a":["모듈 A","Module A"],
	"f3_part_b":["모듈 B","Module B"],
	"unknown":["보류","Defer"],
	"minimal":["경미","Light"],
	"moderate":["보통","Medium"],
	"severe":["심각","Heavy"],
	"metal":["금속","Metal"],
	"plastic":["플라스틱","Plastic"],
	"paper":["종이","Paper"],
	"fabric":["직물","Fabric"],
	"glass":["유리","Glass"],
	"serviceable":["정상","Working"],
	"inoperable":["이상","Faulty"],
	"complete":["완전","Complete"],
	"missing":["누락","Missing parts"],
	"surface_observed":["확대 표면","Observed surface"],
}

static func text(key: String,language: String) -> String:
	var pair: Array = LINES.get(key,[])
	return "" if pair.is_empty() else str(pair[int(language=="en")])
