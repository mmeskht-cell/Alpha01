extends "res://src/presentation/b3_civilian_supply_shop.gd"
## Same physical counter and command transport as F5, with a new source and slot.
const Campaign = preload("res://src/content/b3_integrated_campaign_seed.gd")
const Slots = preload("res://src/content/b3_campaign_slots.gd")
var campaign_save_root := Slots.ROOT
var campaign_scene_override: PackedScene

func _human_playtest_ux() -> bool:
	return true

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
	title.set("campaign_scene_override",campaign_scene_override)
	return title

func _text(key: String) -> String:
	if counter_language=="en":
		match key:
			"alpha.named.ian": return "Ian"
			"alpha.named.marcus": return "Marcus"
			"alpha.contract.header": return "RAD-1 supply agreement"
			"alpha.contract.status.offered": return "Terms offered"
			"alpha.contract.status.reserved": return "Reserved · Payment due"
			"alpha.contract.status.paid": return "Paid"
			"alpha.contract.status.delivered": return "Delivery confirmed"
			"alpha.contract.status.missed": return "Offer closed"
			"alpha.contract.status.declined": return "Declined"
			"alpha.contract.status.defaulted": return "Payment overdue"
			"alpha.contract.accept": return "Accept terms"
			"alpha.contract.decline": return "Decline"
			"alpha.contract.pay": return "Pay agreed amount"
			"alpha.contract.extend": return "Request extension"
			"b2.commission.tool_g03": return "Find a tool for me. I'll collect it on the agreed day."
			"b2.commission.status.offered": return "Inquiry"
			"b2.commission.status.accepted": return "Accepted · Awaiting goods"
			"b2.commission.status.ready": return "Reserved · Checked"
			"b2.commission.status.fulfilled": return "Delivered · Settled"
			"b2.commission.status.declined": return "Declined"
			"b2.commission.status.missed": return "Not accepted"
			"b2.commission.status.cancelled": return "Cancelled"
			"b2.commission.status.expired": return "Expired"
			"b2.commission.accept": return "Accept order"
			"b2.commission.decline": return "Decline order"
			"b2.commission.reserve": return "Check and reserve"
			"b2.commission.deliver": return "Deliver and settle"
			"b2.commission.cancel": return "Cancel order"
			"b2.commission.pickup_pending": return "A customer is still due to collect an order today. Serve them or cancel the order before closing."
			"b2.commission.current_terms": return "Order terms · Due D%d · Fee %d %s · %s"
			"b2.commission.hygiene_ian": return "The clinic needs a hygiene supply pack. Can you prepare it by D5?"
			"b2.service.w001": return "Can I leave this equipment for inspection and repair?"
			"b2.service.return": return "I'm here to collect the equipment I left."
			"b2.service.receipt": return "Customer property: %s · Due D%d · Fee %d VKC · %s"
			"b2.service.offer": return "This equipment is faulty. Can I leave it for repair?"
			"b2.service.pickup": return "Have you finished repairing my %s?"
			"b2.service.unfinished": return "I'm here to collect my equipment. If it isn't repaired, I'll take it back as it is."
			"b2.service.accept": return "Accept repair"
			"b2.service.decline": return "Decline repair"
			"b2.service.deliver": return "Return and settle fee"
			"b2.service.return_unpaid": return "Return without fee"
			"b2.service.recovery.pickup": return "I'm here again to collect my %s."
			"b2.service.recovery.unpaid": return "I'm here to collect what I left. If it isn't repaired, I won't pay a fee."
			"b2.service.w002s": return "I'd like to leave equipment for repair. I'll return on the agreed day."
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
			"spatial.locked": return "Reserved"
			"spatial.place": return "Placement preview"
			"spatial.confirm": return "Confirm"
			"spatial.cancel": return "Cancel"
			"spatial.work_restore": return "Repair"
			"spatial.work_attach": return "Fit part"
			"spatial.work_detach": return "Remove part"
			"spatial.error.permission": return "This action requires permission over the item and storage."
			"spatial.error.inventory_placement": return "The item overlaps another item or extends beyond the grid."
			"spatial.error.move_ownership": return "Ownership or a contract prevents this move."
			"spatial.error.alpha_display_ownership": return "Only stock available for sale can go on the shelf."
			"spatial.error.restore_state": return "This item cannot be repaired in its current state."
			"spatial.error.restore_components": return "Required parts are missing or unsuitable."
			"spatial.error.insufficient_funds": return "There is not enough cash to pay for the work."
			"spatial.error.spatial_evening": return "Work on shop-owned stock during evening work."
			"spatial.error.alpha_display_phase": return "Change the shelf after the customer leaves."
			"spatial.error.spatial_storage": return "The item cannot be moved into this storage."
			"spatial.quiet": return "No notices have been posted."
			"b2.item.f3_receiver_v1": return "Modular receiver"
			"b2.item.f3_module_a": return "Receiver module A"
			"b2.item.f3_module_b": return "Receiver module B"
			"b2.item.portable_radio": return "Portable radio"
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
