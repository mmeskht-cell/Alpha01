extends RefCounted
## The regular campaign inherits the complete F5 source and adds the catalog.
const FirstWeek = preload("res://src/content/b3_f3_composite_seed.gd")
const CardPrice = preload("res://src/domain/b3_card_price.gd")
const Catalog = preload("res://src/domain/b3_integrated_catalog.gd")

# The title selects the guide-deck profile for new slots. Earlier sources remain replayable.
const PLANNER_TRIAL_KEY := "b3_campaign_planner_v2"
const RETRY_TRIAL_KEY := "b3_campaign_retry_v3"
const CARD_PRICE_VERSION := 4
const GUIDE_DECK_VERSION := 5
const DEFAULT_VERSION := 1

# Unversioned callers continue to bind to the original source.
static func content(seed_value: int,version: int=1) -> Dictionary:
	if version not in [1,2,3,CARD_PRICE_VERSION,GUIDE_DECK_VERSION]: return {}
	var source := Catalog.extend(FirstWeek.content(seed_value))
	if version==3:
		return Catalog.add_retry_opportunities(source)
	if version in [CARD_PRICE_VERSION,GUIDE_DECK_VERSION] and not source.is_empty():
		source.alpha_profile[CardPrice.PROFILE] = CardPrice.GUIDE_DECK_ID if version==GUIDE_DECK_VERSION else CardPrice.ID
	if version==2 and not source.is_empty():
		source.alpha_profile["visit_plan_policy"] = 2
	return source
