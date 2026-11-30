extends RefCounted
## Product slots use the same strict seed binding and A/B replay as the shop.
const Campaign = preload("res://src/content/b3_integrated_campaign_seed.gd")
const Seeds = preload("res://src/content/alpha_b3_seed_authority.gd")
const Session = preload("res://src/domain/game_session.gd")
const Repo = preload("res://src/persistence/save_repository.gd")
const ROOT := "user://zt_rebuild/b3_campaign"
const KEY := Seeds.PRODUCT_SLOT
const COUNT := 3

static func directory(root: String,index: int) -> String:
	return root.path_join("slot_"+str(index+1))

static func preferences_path(root: String) -> String:
	return root.path_join("ui_preferences.json")

static func inspect(root: String,index: int,key: String=KEY, factory: Callable=Callable()) -> Dictionary:
	var location := directory(root,index)
	var stamp := 0
	var occupied := FileAccess.file_exists(location.path_join(key+".registry.active"))
	for generation: String in ["a","b"]:
		var path := location.path_join(key+"."+generation+".json")
		if FileAccess.file_exists(path):
			occupied = true
			stamp = maxi(stamp,int(FileAccess.get_modified_time(path)))
	if not occupied:
		return {"status":"empty","stamp":0}
	var selected := Seeds.select_seed(location,key)
	if not selected.get("ok",false) or selected.new:
		return {"status":"damaged","stamp":stamp}
	var source: Dictionary = factory.call(int(selected.seed)) if factory.is_valid() else Campaign.content(int(selected.seed),int(selected.get("campaign_version",1)))
	var session := Session.new()
	if source.is_empty() or not session.initialize(source.defs,source.state,false,false,{},source.alpha_profile):
		return {"status":"damaged","stamp":stamp}
	var loaded: Dictionary = Repo.new(location).load_session(session,key,true)
	if not loaded.get("ok",false):
		return {"status":"damaged","stamp":stamp}
	var snapshot: Dictionary = session.snapshot()
	return {"status":"valid","stamp":int(loaded.stamp),"revision":int(loaded.revision),
		"day":int(snapshot.alpha_shop.day),"phase":str(snapshot.alpha_shop.phase),
		"recovered":bool(loaded.recovered),"generation":str(loaded.generation)}
