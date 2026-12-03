extends SceneTree
## Read-only evidence collection over real visits, plus isolated art contracts.
## Arg: path for JSON coverage. Run on the exact candidate only after approval.
const Plates = preload("res://src/presentation/surface_visuals.gd")
const Play = preload("res://tests/fixtures/b3_campaign_play.gd")
const Main = preload("res://src/content/b3_integrated_campaign_seed.gd")
const Lab = preload("res://src/content/b3_rx2_campaign_seed.gd")
const Catalog = preload("res://src/domain/b3_integrated_catalog.gd")
const EXPECTED_ART := [
	"metal_base","metal_wear_1","metal_wear_2","metal_wear_3","metal_wear_4",
	"plastic_base","plastic_wear_2","paper_base","paper_wear_4",
	"fabric_base","fabric_wear_2","glass_base","glass_wear_2",
]
var failures := 0

func _initialize() -> void:
	_run.call_deferred()

func _run() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() not in [1,2] or (args.size()==2 and args[1] not in ["main","lab"]):
		quit(2)
		return
	_art()
	if failures>0:
		quit(1)
		return
	var coverage := {}
	var modes: Array = [args[1]] if args.size()==2 else ["main","lab"]
	for mode: String in modes:
		var lab := mode=="lab"
		var search := _collect(lab)
		var witnessed: Dictionary = search.observed
		var missing: Array[String] = []
		for family: String in Plates.MATERIALS:
			_check(witnessed.keys().any(func(key:String)->bool: return key.begins_with(family+"/")),
				"%s real %s observation"%[mode,family])
			for grade: int in range(3):
				var key := "%s/%d"%[family,grade]
				if not witnessed.has(key): missing.append(key)
		var unrepresented: Array[String] = []
		var not_seen: Array[String] = []
		for key: String in missing:
			if search.authored.has(key): not_seen.append(key)
			else: unrepresented.append(key)
		coverage[mode] = {"actual_observed":witnessed,"not_witnessed_in_seed_search":missing,
			"authored_in_seed_range":search.authored.keys(),"not_authored_in_seed_range":unrepresented,
			"authored_but_not_witnessed":not_seen,"seed_search":search.seeds}
		print("RX33_SURFACE_COVERAGE ",mode," observed=",witnessed.keys()," not_authored=",unrepresented," not_witnessed=",not_seen)
	var file := FileAccess.open(args[0],FileAccess.WRITE)
	_check(file!=null,"writable evidence path")
	if file: file.store_string(JSON.stringify(coverage,"\t",true)+"\n")
	quit(0 if failures==0 else 1)

func _art() -> void:
	var manifest: Variant = JSON.parse_string(FileAccess.get_file_as_string(Plates.RX33_BASE+"manifest.json"))
	if not _check(manifest is Dictionary and manifest.get("assets",{}).size()==EXPECTED_ART.size(),"registered RX3.3 PNG set"): return
	var hashes := {}
	for key: String in EXPECTED_ART:
		var entry: Dictionary = manifest.assets.get(key,{})
		var path := Plates.RX33_BASE+key+".png"
		var digest := FileAccess.get_sha256(path)
		var art := load(path) as Texture2D if ResourceLoader.exists(path,"Texture2D") else null
		# JSON numeric members are floats. Compare exact numeric coordinates, not
		# typed Array equality between JSON numbers and GDScript integer literals.
		_check(not digest.is_empty() and not hashes.has(digest) and entry.get("sha256")==digest,"unique exact PNG bytes: "+key)
		_check(entry.get("render_key")==key and entry.get("path")==key+".png","manifest identity: "+key)
		_check(_exact_pair(entry.get("size"),96) and _exact_pair(entry.get("pivot"),48),"exact manifest size and pivot: "+key)
		_check(art!=null and art.get_size()==Vector2(96,96),"actual imported texture dimensions: "+key)
		hashes[digest] = true
	for family: String in Plates.MATERIALS:
		var guides := {}
		for grade: int in range(3):
			for variant: int in range(4):
				var guide := _digest(Plates.rx_texture(Plates.reference_sample(family,grade,variant)))
				_check(not guide.is_empty() and not guides.has(guide),"independent guide print %s/%d/%d"%[family,grade,variant])
				guides[guide] = true
		# Deliberately artificial public DTOs only for the stale and unknown boundaries.
		var profile := {"wear_detail":{"family":family,"target":"test_surface"}}
		var stale := [{"slot":"wear_detail","value":"80","surface_current":false}]
		_check(Plates.observed(stale,"wear_detail",1,profile).is_empty(),"stale observation never renders")
		var unknown := Plates.observed([{"slot":"wear_detail","value":"80"}],"wear_detail",1)
		_check(unknown.get("base")=="neutral","no family inferred without a public profile")

func _exact_pair(value: Variant, expected: int) -> bool:
	if not value is Array or value.size()!=2: return false
	for component: Variant in value:
		if not (component is int or component is float) or float(component)!=float(expected): return false
	return true

func _grade(intensity: float) -> int:
	return 0 if intensity<=25.0 else (1 if intensity<=65.0 else 2)

func _collect(lab: bool) -> Dictionary:
	var result := {}
	var authored := {}
	var seeds: Array = []
	# Catalog wear() is the same source-bound reading used by both hosts.
	# This is test-only planning, never evidence of an actual observation.
	# Scan the full original seed range; skip simulation only if all grades
	# of every selected catalog specimen have already been truly witnessed.
	for seed_value: int in range(101,133):
		var candidates := {}
		var profile := {"visit_random":{"seed":seed_value}}
		for row: Dictionary in Catalog.selected(seed_value):
			if row.family not in Plates.MATERIALS: continue
			var key := "%s/%d"%[row.family,_grade(Catalog.wear(profile,row))]
			candidates[str(row.id)] = key
			authored[key] = true
		if candidates.is_empty():
			_check(false,"source-bound selected catalog is empty")
			break
		if candidates.values().all(func(key:String)->bool:return result.has(key)):
			seeds.append({"seed":seed_value,"mode":"already_witnessed","candidates":candidates})
			continue
		print("RX33_SURFACE_SEED ",("lab" if lab else "main")," ",seed_value," observed=",result.size())
		var source := Lab.content(seed_value) if lab else Main.content(seed_value)
		var session := Play.fresh(source)
		if not _check(session!=null and Play.go(session,"alpha_open"),"real authored opening "+str(seed_value)): break
		seeds.append({"seed":seed_value,"mode":"actual_visits","candidates":candidates})
		for day: int in range(1,8):
			while int(session.alpha_view().remaining)>0:
				if not _check(Play.next_customer(session),"next actual visitor"):
					return {"observed":result,"authored":authored,"seeds":seeds}
				var view: Dictionary = session.alpha_view()
				var appraisal: Dictionary = view.get("appraisal",{})
				var item_id := str(appraisal.get("item_id",""))
				if appraisal.get("we_buy",false) and candidates.has(item_id) and not result.has(candidates[item_id]):
					_read_surface(session,seed_value,day,result)
				if not _check(Play.leave(session),"leave actual visitor"):
					return {"observed":result,"authored":authored,"seeds":seeds}
				if candidates.values().all(func(key:String)->bool:return result.has(key)): break
			if candidates.values().all(func(key:String)->bool:return result.has(key)): break
			if day<7 and not _check(Play.advance(session),"next actual trading day"):
				return {"observed":result,"authored":authored,"seeds":seeds}
	return {"observed":result,"authored":authored,"seeds":seeds}

func _read_surface(session: RefCounted,seed_value: int,day: int,found: Dictionary) -> void:
	var before: Dictionary = session.alpha_view()
	if not before.appraisal.tools.any(func(tool:Dictionary)->bool:return tool.id=="wear_detail" and tool.get("surface_side","front")=="front"): return
	if not _check(Play.go(session,"alpha_inspect",{"slot":"wear_detail"}),"current public wear observation"): return
	var read: Dictionary = session.alpha_view().appraisal
	var profiles: Dictionary = read.surface_profiles
	var profile: Dictionary = profiles.get("wear_detail",{})
	if profile.get("family","") not in Plates.MATERIALS: return
	for card: Dictionary in read.cards:
		if card.slot!="wear_detail" or not card.get("surface_current",true): continue
		var intensity := str(card.value).to_float()
		var grade := _grade(intensity)
		var key := "%s/%d"%[profile.family,grade]
		if found.has(key): return
		var sample := Plates.observed(read.cards,"wear_detail",int(read.surface_seed),profiles)
		var digest := _digest(Plates.rx_texture(sample))
		var state: Dictionary = session.snapshot()
		if not _check(not digest.is_empty() and session.restore(state),"real specimen can be restored: "+key): return
		var loaded: Dictionary = session.alpha_view().appraisal
		var restored := Plates.rx_texture(Plates.observed(loaded.cards,"wear_detail",int(loaded.surface_seed),loaded.surface_profiles))
		_check(digest==_digest(restored) and state==session.snapshot(),"identical public specimen pixels after exact restore: "+key)
		found[key] = {"seed":seed_value,"day":day,"visit":before.active.id,"item":read.item_id,"slot":"wear_detail","side":"front","digest":digest}
		return

func _digest(texture: Texture2D) -> String:
	if texture==null: return ""
	var image := texture.get_image()
	if image==null or (image.is_compressed() and image.decompress()!=OK): return ""
	image.convert(Image.FORMAT_RGBA8)
	var hashing := HashingContext.new()
	hashing.start(HashingContext.HASH_SHA256)
	hashing.update(image.get_data())
	return hashing.finish().hex_encode()

func _check(ok: bool,message: String) -> bool:
	if not ok:
		failures += 1
		printerr("FAIL: ",message)
	return ok
