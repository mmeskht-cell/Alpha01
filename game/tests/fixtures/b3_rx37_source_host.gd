extends "res://src/presentation/b3_rx_shop.gd"
## Historical New Game source for the unchanged RX3.7 native witness.
func _week_source_for_selection(seed_value: int,selection: Dictionary) -> Dictionary:
	if launch_intent=="new" and selection.get("new",false):
		return Campaign.content(seed_value,Campaign.CARD_PRICE_VERSION)
	return super._week_source_for_selection(seed_value,selection)
