extends "res://src/presentation/b3_civilian_supply_shop.gd"
## Same physical counter and command transport as F5, with a new source and slot.
const Campaign = preload("res://src/content/b3_integrated_campaign_seed.gd")
const Slots = preload("res://src/content/b3_campaign_slots.gd")
var campaign_save_root := Slots.ROOT

func _staged_intro_enabled() -> bool:
	return true

func _slot() -> String:
	return Slots.KEY

func _week_source(seed_value: int) -> Dictionary:
	return Campaign.content(seed_value)

func _week_source_for_selection(seed_value: int,selection: Dictionary) -> Dictionary:
	# New Game remains v1 until the comparative planner trial is accepted.
	# Load uses the existing save's actual source, never today's default.
	var version: int = Campaign.DEFAULT_VERSION if selection.get("new",false) else int(selection.get("campaign_version",1))
	return Campaign.content(seed_value,version)

func _counter_preferences_path() -> String:
	return Slots.preferences_path(campaign_save_root)

func _ready() -> void:
	if save_directory_override.is_empty():
		save_directory_override = Slots.directory(campaign_save_root,0)
	if title_preferences.is_empty() and FileAccess.file_exists(_counter_preferences_path()):
		title_preferences = Preferences.read(_counter_preferences_path())
	super._ready()

func _title_destination() -> Node:
	var scene := load("res://scenes/app/main_menu.tscn") as PackedScene
	var title := scene.instantiate()
	title.set("save_directory_override",campaign_save_root)
	return title

func _text(key: String) -> String:
	if counter_language=="en":
		match key:
			"b2.value.serviceable": return "Functional in this check"
			"b2.value.inoperable": return "Fault in this check"
			"b2.inspect.identity": return "Item identification"
			"b2.inspect.wear_detail": return "Wear inspection"
			"b2.inspect.casing_detail": return "Surface markings"
			"b2.inspect.material_detail": return "Material inspection"
			"b2.inspect.batch_detail": return "Identification marks"
			"b2.inspect.function_detail": return "Function check"
			"b2.inspect.display_damage_detail": return "Surface damage inspection"
			"b2.inspect.condition_detail": return "Usability check"
			# Existing KO catalog labels on the witnessed product routes; no rule changes.
			"spatial.shop": return "Shop"
			"spatial.visitor": return "Customer"
			"spatial.basis": return "Item basis · %s VKC / %s USD"
			"b2.item.fictional_watch_p2": return "Wristwatch"
			"b2.item.demo_service_10": return "Equipment for repair"
			"b2.service.repair": return "Repair in evening work · Actual expense"
			"b2.service.status.unoffered": return "Waiting"
			"b2.service.status.offered": return "Terms offered"
			"b2.service.status.accepted": return "In custody · Before repair"
			"b2.service.status.repaired": return "Repaired · Awaiting return"
			"b2.service.status.delivered": return "Returned · Fee settled"
			"b2.service.status.returned_unpaid": return "Returned unpaid"
			"b2.service.status.declined": return "Request declined"
			"b2.service.status.missed": return "Request not accepted"
			"b2.service.status.overdue_custody": return "Return delayed · Customer retains ownership"
			"b2.service.recovery.note": return "Uncollected customer property. Keep it in actual custody until the customer's return on D%d."
			"week.dispatch": return "Tool recovery · 10 VKC travel fee, D4 item quote of 60 VKC. The fee is spent if the return is empty; a full refund applies if cancelled before return."
			"week.cancel": return "Cancel order · 10 VKC refunded before return"
			"week.dispatched": return "Dispatched"
			"week.delayed": return "Return delayed"
			"week.goods_offered": return "Goods arrived"
			"week.received": return "Purchased"
			"week.empty": return "Returned empty"
			"week.missed": return "Collection opportunity ended"
			"week.declined": return "Purchase declined"
			"week.cancelled": return "Cancelled · Refunded"
			"week.unreachable": return "Contact lost"
			"week.pledged": return "Held in custody"
			"week.forfeited": return "Forfeited at maturity"
			"week.redeemed": return "Redeemed"
	return super._text(key)
