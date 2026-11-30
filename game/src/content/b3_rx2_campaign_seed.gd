extends RefCounted
## Isolated policy binding. The original campaign constructor remains the
## only authority for the cast, merchandise, funds and protected schedule.
const Campaign = preload("res://src/content/b3_integrated_campaign_seed.gd")
const Policy = preload("res://src/domain/b3_rx2_policy.gd")
const ROOT := "user://zt_rebuild/b3_rx2_lab"
const SLOT := Policy.SLOT

static func content(seed_value: int) -> Dictionary:
	var version := Policy.binding()
	if version.is_empty(): return {}
	var source := Campaign.content(seed_value)
	if not source.is_empty(): source.alpha_profile["rx_policy"] = version
	return source
