extends RefCounted
## RX3 lookups use public actor IDs and model IDs. Domain records and source
## hashes never read this catalog.
const ROOT := "res://assets/art/rx3/"
const REAR = preload("res://assets/art/rx3/shop_rear.png")
const COUNTER = preload("res://assets/art/rx3/shop_counter.png")
const TITLE = preload("res://assets/art/rx3/title_shop.png")
const HARBOR = preload("res://assets/art/rx3/intro_port.png")
const INTRO_LEDGER = preload("res://assets/art/rx3/intro_ledger.png")
const WORK_ROOM = preload("res://assets/art/rx3/work_room.png")
const CLINIC = preload("res://assets/art/rx3/intro_clinic.png")
const LENS = preload("res://assets/art/rx3/lens.png")
const GUIDE = preload("res://assets/art/rx3/guide.png")
const PAPER = preload("res://assets/art/rx3/paper_slip.png")
const PHONE = preload("res://assets/art/rx3/phone.png")
const CELL = preload("res://assets/art/rx3/stock_cell.png")
const TRAY_CELL = preload("res://assets/art/rx3/tray_cell.png")
const BOOK_SPREAD = preload("res://assets/art/rx34_counter/book.png")
const WORK_MAT = preload("res://assets/art/rx34_counter/work_mat.png")
const GAUGE = preload("res://assets/art/rx34_counter/gauge.png")
const TESTER = preload("res://assets/art/rx34_counter/tester.png")
const LOUPE = preload("res://assets/art/rx34_counter/loupe.png")
const PORTRAIT_BOX := Rect2(442,96,310,369)
const SCENES := {
	"REAR":REAR,"COUNTER":COUNTER,"HARBOR":HARBOR,"WORK_ROOM":WORK_ROOM,"INTRO_LEDGER":INTRO_LEDGER,"CLINIC":CLINIC,
	"GUIDE":GUIDE,"PAPER":PAPER,"PHONE":PHONE,"LENS":LENS,"CELL":CELL,"TRAY_CELL":TRAY_CELL,"WORK_MAT":WORK_MAT,
	"PORTRAIT_BOX":PORTRAIT_BOX,
}

static func portrait(actor: String) -> Texture2D:
	return _texture("actors",actor)

static func instrument(slot: String) -> Texture2D:
	match slot:
		"identity","batch_detail": return GUIDE
		"casing_detail": return GAUGE
		"display_damage_detail","material_detail": return LOUPE
		"function_detail","condition_detail","basic_function_v1": return TESTER
		_: return LENS

# Front artwork follows the model key in both the inventory and the counter.
static func article(model: String, _item: String, rear: bool) -> Texture2D:
	var key := model
	if rear:
		if key!="fictional_watch_p2": return null
		key += "_back"
	return _texture("items",key)

static func _texture(group: String, key: String) -> Texture2D:
	if key.is_empty() or not key.is_valid_identifier(): return null
	var path := ROOT+group+"/"+key+".png"
	return load(path) as Texture2D if ResourceLoader.exists(path,"Texture2D") else null
