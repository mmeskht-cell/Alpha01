extends SceneTree
## Source-tree witness for the grouped validation candidate.
const Art = preload("res://src/presentation/b3_rx3_art.gd")
const Campaign = preload("res://src/content/b3_integrated_campaign_seed.gd")
const Lab = preload("res://src/content/b3_rx2_campaign_seed.gd")
const Catalog = preload("res://src/domain/b3_integrated_catalog.gd")
const REQUIRED_SCENES := [
	"shop_rear","shop_counter","title_shop","intro_port","intro_ledger","intro_clinic","work_room",
	"lens","guide","paper_slip","phone","stock_cell","tray_cell",
]
const INTRO_ACTORS := ["alexei","sora","ian","marcus"]
var failures := 0
var checks := 0

func _initialize() -> void:
	_run.call_deferred()

func _run() -> void:
	var document: Variant = JSON.parse_string(FileAccess.get_file_as_string(Art.ROOT+"manifest.json"))
	if _check(document is Dictionary and document.get("assets") is Dictionary,"art registry is present"):
		_registry(document.assets)
		_runtime_keys(document.assets)
	_rx35_plates()
	print("B3_RX31_ART_CONTRACT: ",checks," checks, ",failures," failures")
	quit(0 if failures==0 else 1)

func _rx35_plates() -> void:
	var root_path := "res://assets/art/rx35/"
	var source: Variant = JSON.parse_string(FileAccess.get_file_as_string(root_path+"manifest.json"))
	if not _check(source is Dictionary and source.get("assets",{}).size()==3,"three approved environment plates registered"):
		return
	for name: String in ["counter.png","workroom.png","window_masks.png"]:
		var entry: Dictionary = source.assets.get(name,{})
		var path := root_path+name
		_check(FileAccess.get_sha256(path)==entry.get("sha256"),"approved environment bytes "+name)
		var texture := load(path) as Texture2D
		var expected := Vector2(640,720 if name=="window_masks.png" else 360)
		_check(texture!=null and texture.get_size()==expected,"environment pixel dimensions "+name)

func _registry(assets: Dictionary) -> void:
	var paths := {}
	var digests := {}
	var on_disk: Array[String] = []
	_png_paths(Art.ROOT,"",on_disk)
	for key: String in assets:
		var row: Dictionary = assets[key]
		var path := str(row.path)
		var digest := str(row.sha256)
		_check(path==key+".png" and not paths.has(path),"unique registered path: "+key)
		_check(not digests.has(digest),"distinct bytes from "+str(digests.get(digest,""))+": "+key)
		_check(FileAccess.get_sha256(Art.ROOT+path)==digest,"source SHA256: "+key)
		paths[path] = true
		digests[digest] = key
		var texture := load(Art.ROOT+path) as Texture2D if ResourceLoader.exists(Art.ROOT+path,"Texture2D") else null
		_check(texture!=null and Vector2i(texture.get_size())==Vector2i(int(row.size[0]),int(row.size[1])),"imported size: "+key)
		_check(row.get("production",{}).has("editable_source"),"documented source: "+key)
	_check(on_disk.size()==paths.size() and on_disk.all(func(path: String)->bool: return paths.has(path)),
		"all runtime PNGs are registered")

func _png_paths(root: String, relative: String, collected: Array[String]) -> void:
	var directory := DirAccess.open(root.path_join(relative))
	if directory==null: return
	for name: String in directory.get_files():
		if name.ends_with(".png"): collected.append(relative.path_join(name))
	for name: String in directory.get_directories():
		_png_paths(root,relative.path_join(name),collected)

func _runtime_keys(assets: Dictionary) -> void:
	var models := {}
	var actors := {}
	var specimens := {}
	for art_key: String in REQUIRED_SCENES:
		_check(assets.has(art_key),"production scene or prop "+art_key)
	for actor: String in INTRO_ACTORS:
		actors[actor] = true
	for row: Dictionary in Catalog.models().values():
		models[str(row.model)] = true
	for seed_value: int in range(101,113):
		for version: int in [1,2,3]:
			_collect(Campaign.content(seed_value,version),models,actors,specimens)
		_collect(Lab.content(seed_value),models,actors,specimens)
	for actor: String in actors:
		_check(assets.has("actors/"+actor) and Art.portrait(actor)!=null,"portrait route "+actor)
	for model: String in models:
		_check(assets.has("items/"+model) and Art.article(model,"",false)!=null,"model route "+model)
	for item: String in specimens:
		_check(Art.article(str(specimens[item]),item,false)!=null,"physical item view "+item)
	_check(Art.article("portable_radio","R003",false)==Art.article("portable_radio","R001",false),
		"same-model radios share their basic artwork regardless of unit ID")
	_check(Art.article("fictional_watch_p2","WAT02",true)!=null
		and Art.article("food_01_sardines","CS01",true)==null,"registered caseback and no fabricated food reverse")
	_check(Art.portrait("unknown_actor")==null and Art.article("unknown_item","",false)==null,"unknown keys have no legacy substitution")

func _collect(source: Dictionary,models: Dictionary,actors: Dictionary,specimens: Dictionary) -> void:
	if not _check(not source.is_empty(),"bound campaign seed can be read"): return
	# GameSession's public model index exposes the source definition IDs.
	for model: String in source.defs:
		models[model] = true
	for day: Array in source.alpha_profile.days:
		for row: Dictionary in day:
			var actor := str(row.get("actor_id",""))
			if not actor.is_empty(): actors[actor] = true
	for item: String in source.state.items:
		var model := str(source.state.items[item].def_id)
		models[model] = true
		specimens[item] = model

func _check(condition: bool, description: String) -> bool:
	checks += 1
	if not condition:
		failures += 1
		push_error(description)
	return condition
