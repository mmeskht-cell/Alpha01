extends "res://tests/fixtures/assertion_harness.gd"
const Marks = preload("res://src/presentation/b3_marking_reference.gd")
const Surface = preload("res://src/presentation/surface_visuals.gd")
const Profiles = preload("res://src/domain/appraisal_surface_profiles.gd")
const Trade = preload("res://src/domain/alpha_card_trade.gd")
const Copy = preload("res://src/presentation/b3_card_price_copy.gd")
const COUNTS := {"firearm":12,"optics":6,"electronics_communications":5,"watch":4,
	"jewelry":4,"tools":4,"military_personal_gear":4,"food":4,"medical_hygiene":3,"household":3}

func _initialize() -> void:
	_mark_catalog()
	_surface_catalog()
	print("B3_PA_F1_REFERENCE: ",checks," checks, ",failures," failures")
	quit(0 if checks>0 and failures==0 else 1)

func _mark_catalog() -> void:
	var categories := Marks.categories()
	check(categories.size()==COUNTS.size(),"ten public categories")
	var remaining := COUNTS.duplicate()
	var ids := {}
	var images := {}
	var hashes := {}
	for category: Dictionary in categories:
		check(category.makers.size()==remaining.get(category.id,-1),"approved group size "+str(category.id))
		remaining.erase(category.id)
		for maker: Dictionary in category.makers:
			var label := str(maker.id)
			check(maker.size()==4 and maker.has_all(["id","name","note","image"]) and not ids.has(label)
				and not images.has(maker.image),"unique public-only entry "+label)
			ids[label] = true
			images[maker.image] = true
			for locale: String in ["ko","en"]:
				check(not str(maker.name.get(locale,"")).is_empty() and not str(maker.note.get(locale,"")).is_empty(),
					"localized "+label+" "+locale)
			var texture := Marks.plate(maker.image)
			if not check(texture!=null,"actual PNG "+label): continue
			var image := texture.get_image()
			if not check(image!=null and not image.is_empty(),"decoded image "+label): continue
			if image.is_compressed() and not check(image.decompress()==OK,"decompress "+label): continue
			var hash := image.get_data().hex_encode().sha256_text()
			check(not hashes.has(hash) and image.detect_alpha()!=Image.ALPHA_NONE,"distinct transparent mark "+label)
			hashes[hash] = true
	check(remaining.is_empty() and ids.size()==49 and hashes.size()==49,"49 distinct self-contained marks")
	check(Marks.reading_texture("batch_detail",{"current":true,"value":"K-7"})!=null,"authorized reading has a text plate")
	check(Marks.reading_texture("batch_detail",{"current":false,"value":"K-7"})==null
		and Marks.reading_texture("identity",{"current":true,"value":"K-7"})==null
		and Marks.reading_texture("casing_detail",{"current":true,"value":"— ? —"})==null,"unsupported readings make no image")

func _surface_catalog() -> void:
	check(Surface.MATERIALS==Profiles.FAMILIES and Trade.SURFACE_CHOICES.material.slice(1)==Surface.MATERIALS,
		"existing observation and judgment allowlists agree")
	check(Surface.REFERENCE_MATERIALS==["metal","plastic","paper","fabric","glass","wood","rubber","leather","ceramic"],
		"ordered guide materials")
	var images := {}
	for family: String in Surface.REFERENCE_MATERIALS:
		for locale: String in ["ko","en"]:
			check(not Copy.text(family,locale).is_empty() and not Copy.surface_note(family,locale).is_empty(),
				"localized surface "+family+" "+locale)
		for grade: int in range(3):
			for variant: int in range(4):
				var sample := Surface.reference_sample(family,grade,variant)
				var again := Surface.reference_sample(family,grade,variant)
				var plate := Surface.rx_texture(sample)
				var label := "%s/%d/%d"%[family,grade,variant]
				if not check(sample==again and plate!=null,"reproducible guide print "+label): continue
				var image := plate.get_image()
				if not check(image!=null and not image.is_empty(),"guide pixels "+label): continue
				var hash := image.get_data().hex_encode().sha256_text()
				check(not images.has(hash),"independent print "+label)
				images[hash] = true
	check(images.size()==108,"60 original plus 48 new prints")
	for family: String in Surface.REFERENCE_ONLY:
		var forged := Surface.observed([{"slot":"material_detail","value":family}],"material_detail",1,
			{"material_detail":{"family":family,"target":"test"}})
		check(forged.is_empty() and Surface.rx_texture({"base":family})==null,"no actual observation authority "+family)
