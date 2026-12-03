extends RefCounted
## Read-only cash movements and realized merchandise margins have different
## meanings. Every value below comes from an actual journal/settlement.
const CURRENCIES := ["VKC","USD"]

static func project(state: Dictionary, day: int) -> Dictionary:
	var shop: Dictionary = state.alpha_shop
	var result := {"cash_in":money(),"cash_out":money(),"margin":money(),"margin_missing":money(),"merchandise_sales":0,
		"last_sale":{},"work_paid":money(),"shelf":shop.displayed.size(),"stock":0,"custody":0}
	var counted := {}
	for receipt: Dictionary in state.ledger:
		if int(receipt.game_minutes/1440)+1!=day: continue
		if receipt.from!="player" and receipt.to!="player": continue
		_post(result,counted,receipt.event_id,receipt.amounts,receipt.from=="player")
		if receipt.to=="player" and not receipt.root_ids.is_empty() and state.visits.get(receipt.visit_id,{}).get("scope",{}).get("kind")=="ordinary":
			result.merchandise_sales += 1
			result.last_sale = receipt
			for currency: String in CURRENCIES:
				if receipt.basis[currency]==null:
					result.margin_missing[currency]+=1
				else:
					result.margin[currency]+=int(receipt.amounts[currency])-int(receipt.basis[currency])
	for event: Dictionary in shop.get("contracts",{}).get("settlements",[]):
		if int(event.day)==day and event.kind=="payment":
			_post(result,counted,event.action_id,event.amount,true)
	for order: Dictionary in shop.get("outbound",{}).values():
		for payment: Dictionary in order.payments:
			if int(payment.day)==day:
				_post(result,counted,payment.action_id,_one(payment.currency,int(payment.amount)),payment.from=="player")
	for event: Dictionary in shop.get("week_pawn",{}).get("events",[]):
		if int(event.day)==day and event.has("amount"):
			_post(result,counted,event.action,event.amount,event.payer=="player")
	for transfer: Dictionary in shop.get("fx",{}).get("settlements",{}).values():
		if int(transfer.day)==day:
			_post(result,counted,"fx-pay/"+str(transfer.event_id),_one(transfer.give_currency,int(transfer.give_amount)),true)
			_post(result,counted,"fx-receive/"+str(transfer.event_id),_one(transfer.receive_currency,int(transfer.receive_amount)),false)
	var actions_today := _action_ids(shop.commands,day)
	for event: Dictionary in state.object_events:
		if event.type=="restore_item" and event.event_id in actions_today:
			_post(result,counted,event.event_id,event.expenses,true)
			_add(result.work_paid,event.expenses)
	for job: Dictionary in shop.get("services",{}).get("jobs",{}).values():
		if job.status=="delivered" and job.return_action in actions_today:
			_post(result,counted,job.return_action,job.paid,false)
	for item: Dictionary in state.items.values():
		if not item.parent_id.is_empty() or item.custodian_id!="player": continue
		if item.owner_id=="player" and item.inventory=="player_stock": result.stock+=1
		if item.owner_id!="player" and item.inventory=="service_grid": result.custody+=1
	return result

static func money() -> Dictionary:
	return {"VKC":0,"USD":0}

static func _one(currency: String, amount: int) -> Dictionary:
	var value := money()
	value[currency] = amount
	return value

static func _action_ids(commands: Array, wanted_day: int) -> Dictionary:
	var result := {}
	var day := 1
	for command: Dictionary in commands:
		if command.type=="alpha_prepare_day": day+=1
		if day>wanted_day: break
		if day==wanted_day: result[command.action_id]=true
	return result

static func _post(result: Dictionary,counted: Dictionary,id: String,amount: Dictionary,paid: bool) -> void:
	if counted.has(id): return
	counted[id]=true
	_add(result.cash_out if paid else result.cash_in,amount)

static func _add(total: Dictionary, amount: Dictionary) -> void:
	for currency: String in CURRENCIES: total[currency]+=int(amount[currency])
