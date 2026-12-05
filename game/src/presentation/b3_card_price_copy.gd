extends RefCounted
## Counter-owned KO/EN strings. The speech journal stores reason keys.
const LINES := {
	"model_reference":["기본 시세","Model reference"],
	"opening_quote":["기준 호가 · 시세 자료 부족","Quote · No market price"],
	"accepted":["인정","Accepted"],
	"rebutted":["반박","Disputed"],
	"held":["보류","Held"],
	"withdrawn":["철회","Withdrawn"],
	"direct_observation":["직접 관찰","Direct observation"],
	"no_evidence":["제시한 근거 부족","No evidence"],
	"surface_observation":["공개한 표면 관찰","Shared surface"],
	"matching_observation":["관찰과 일치","Matches observation"],
	"conflicting_observation":["공개 관찰과 다름","Reading conflict"],
	"customer_claim":["손님이 앞서 한 말과 다름","Claim conflict"],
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
	"wood":["목재","Wood"],
	"rubber":["고무","Rubber"],
	"leather":["가죽","Leather"],
	"ceramic":["세라믹","Ceramic"],
	"serviceable":["정상","Working"],
	"inoperable":["이상","Faulty"],
	"complete":["완전","Complete"],
	"missing":["누락","Missing parts"],
	"surface_observed":["확대 표면","Observed surface"],
}

static func text(key: String,language: String) -> String:
	var pair: Array = LINES.get(key,[])
	return "" if pair.is_empty() else str(pair[int(language=="en")])

## These notes describe the original prints, not a specimen or grading thresholds.
const SURFACE_NOTES := {
	"metal":["바탕의 광택과 긁힘 주변의 색 차이를 살피세요.","Compare sheen near scratches."],
	"plastic":["알갱이 무늬 위에서 밝은 마모 가장자리를 찾으세요.","Look for pale wear edges."],
	"paper":["종이 결이 끊기는 곳과 찢어진 가장자리를 보세요.","Look for torn grain and edges."],
	"fabric":["짜임이 벌어진 곳과 바깥으로 이어진 실을 보세요.","Look for gaps and loose threads."],
	"glass":["반사 띠와 갈라진 선의 위치를 따로 살피세요.","Compare reflections and cracks."],
	"wood":["나뭇결을 따라 이어지는 밝은 긁힘과 어두운 홈을 살피세요.","Look for light scratches and dark grooves that run with the grain."],
	"rubber":["눌린 테두리와 그 주변의 밝은 마찰 자국을 비교하세요.","Compare the depressed rim with pale scuffs around it."],
	"leather":["겹친 주름의 융기와 가장자리의 표면 마모를 살피세요.","Look for raised creases and wear along their edges."],
	"ceramic":["밝은 긁힘과 국소적으로 깨진 부분의 어두운 단면을 비교하세요.","Compare pale scratches with the darker interior of a local chip."],
}
const GUIDE_CRITERIA := {
	"serviceable":["검사에서 작동이 확인된 경우.","The test shows operation."],
	"inoperable":["검사에서 작동 이상이 확인된 경우.","The test shows a fault."],
	"complete":["관찰 범위에서 확인한 구성품이 모두 있는 경우.","Checked parts are present."],
	"missing":["관찰 범위에서 확인한 구성품이 빠진 경우.","A checked part is missing."],
}

static func surface_note(material: String,language: String) -> String:
	var pair: Array = SURFACE_NOTES.get(material,[])
	return "" if pair.is_empty() else str(pair[int(language=="en")])

static func guide_criterion(value: String,language: String) -> String:
	var pair: Array = GUIDE_CRITERIA.get(value,[])
	return "" if pair.is_empty() else str(pair[int(language=="en")])
