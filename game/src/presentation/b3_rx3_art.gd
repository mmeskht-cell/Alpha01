extends RefCounted
## RX3 lookups use public actor IDs and model IDs. Domain records and source
## hashes never read this catalog.
const ROOT := "res://assets/art/rx3/"
const REAR = preload("res://assets/art/rx3/shop_rear.png")
const COUNTER = preload("res://assets/art/rx3/shop_counter.png")
const TITLE = preload("res://assets/art/rx3/title_shop.png")
const HARBOR = preload("res://assets/art/rx3/intro_port.png")
const WORK_ROOM = preload("res://assets/art/rx3/work_room.png")
const CLINIC = preload("res://assets/art/rx3/intro_clinic.png")
const LENS = preload("res://assets/art/rx3/lens.png")
const GUIDE = preload("res://assets/art/rx3/guide.png")
const PAPER = preload("res://assets/art/rx3/paper_slip.png")
const PHONE = preload("res://assets/art/rx3/phone.png")
const CELL = preload("res://assets/art/rx3/stock_cell.png")
const TRAY_CELL = preload("res://assets/art/rx3/tray_cell.png")
const PORTRAIT_BOX := Rect2(504,96,264,326)
const SCENES := {
	"REAR":REAR,"COUNTER":COUNTER,"HARBOR":HARBOR,"WORK_ROOM":WORK_ROOM,"CLINIC":CLINIC,
	"GUIDE":GUIDE,"PAPER":PAPER,"PHONE":PHONE,"LENS":LENS,"CELL":CELL,"TRAY_CELL":TRAY_CELL,
	"PORTRAIT_BOX":PORTRAIT_BOX,
}

static func portrait(actor: String) -> Texture2D:
	return _texture("actors",actor)

static func article(model: String, item: String, rear: bool) -> Texture2D:
	var key := "radio_r003" if item=="R003" and model=="portable_radio" else model
	match key:
		"f3_receiver_v1": key = "utility_01_field_radio"
		"f3_module_b": key = "utility_10_control_module"
	return _texture("items",key+"_back" if rear else key)

static func _texture(group: String, key: String) -> Texture2D:
	if key.is_empty() or not key.is_valid_identifier(): return null
	var path := ROOT+group+"/"+key+".png"
	return load(path) as Texture2D if ResourceLoader.exists(path,"Texture2D") else null
