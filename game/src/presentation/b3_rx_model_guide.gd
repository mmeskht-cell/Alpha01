extends RefCounted
## The browse index comes entirely from the public definition registry.
## Missing labels/art remain discoverable without borrowing another model's art.
const FALLBACK_NAMES := {
	"abstract_module_a":["추상 규격 모듈 A","Abstract module A"],
	"abstract_module_b":["추상 규격 모듈 B","Abstract module B"],
	"canned_food":["통조림 식품","Canned food"],
	"rad1":["RAD-1 공급품","RAD-1 supplies"],
	"watch":["손목시계","Wristwatch"],
}

static func label(definition: String, translate: Callable, english: bool) -> String:
	var key := "b2.item."+definition
	var translated := str(translate.call(key))
	if translated!=key and not translated.is_empty(): return translated
	if FALLBACK_NAMES.has(definition): return FALLBACK_NAMES[definition][int(english)]
	return ("Untranslated · " if english else "번역 미등록 · ")+definition.replace("_"," ").capitalize()

static func index(definitions: PackedStringArray, translate: Callable, english: bool) -> Array:
	var rows: Array = []
	for definition: String in definitions:
		rows.append({"id":definition,"caption":label(definition,translate,english)})
	rows.sort_custom(func(a:Dictionary,b:Dictionary)->bool:
		return str(a.caption).naturalnocasecmp_to(str(b.caption))<0)
	return rows
