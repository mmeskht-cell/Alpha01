extends "res://tests/b3_rx372_card_dialogue_test.gd"
## Args: report path, exact checkout SHA, exact game tree.
const Sheet = preload("res://src/presentation/b3_guide_card_face.gd")
const BASE_ASSETS := {
	"res://data/alpha_b3/dialogue_en.json":"a9390742ebd333747965f3b4da7425032f426080f2ff908415d904e50f6b82df",
	"res://data/alpha_b3/dialogue_ko.json":"e229a0e49710d5510da1d9435da48c6565e0d6fdd06d29248365b2a9666887db",
	"res://assets/art/rx33_surfaces/manifest.json":"a72aa50907e52d07de081fbbd12822c4de1c7ee89dd975648228cf014cd0c270",
	"res://assets/audio/Exit_Not_Included_Main_Theme.ogg":"7ee941b4ba57e6865ab24629b0d2dc1badcb5765b70843531532a3c601c8b595"
}

func _run() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size()!=3 or args[1].length()!=40 or args[2].length()!=40:
		quit(2)
		return
	var catalogs := _catalogs()
	if not catalogs.is_empty():
		_card_contracts(catalogs)
		_public_projection()
	var exchanges := _deck_route()
	_supported_composite_deck()
	var sale := _real_sale()
	_preserved_assets()
	_pixel_stock()
	_check(Format.SCHEMA_VERSION==3 and not Format.HAS_FIXED_BYTE_LIMIT,"F09 original save schema and no gameplay byte quota")
	_check(not catalogs.is_empty() and not exchanges.is_empty() and not sale.is_empty(),
		"F06/F09 existing authority, all 12 voice banks, both directions, and uninterrupted cold replay")
	var witness := FileAccess.open(args[0],FileAccess.WRITE)
	if witness==null:
		quit(2)
		return
	witness.store_string(JSON.stringify({"checkout":args[1],"game_tree":args[2],"checks":checks,"failures":failures,
		"assets":BASE_ASSETS,"buying":exchanges,"selling":sale},"\t")+"\n")
	witness.close()
	print("B3_RX373_DOCUMENT: ",checks," checks, ",failures," failures")
	quit(0 if failures==0 and checks>0 else 1)

func _preserved_assets() -> void:
	for path: String in BASE_ASSETS:
		_check(FileAccess.get_sha256(path)==BASE_ASSETS[path],"F09 original asset bytes "+path)

func _pixel_stock() -> void:
	var dir := "res://assets/art/rx373/"
	var catalog: Variant = JSON.parse_string(FileAccess.get_file_as_string(dir+"manifest.json"))
	if not _check(catalog is Dictionary and catalog.get("assets",{}).size()==3,"F09 three registered production paper props"): return
	var textures := {"folder":Sheet.FOLDER,"pocket":Sheet.POCKET,"leaf":Sheet.LEAF}
	for id: String in textures:
		var art: Texture2D = textures[id]
		var row: Dictionary = catalog.assets[id]
		_check(int(art.get_width())==int(row.pixels[0]) and int(art.get_height())==int(row.pixels[1])
			and FileAccess.get_sha256(dir+str(row.path))==row.sha256,"F09 actual paper pixels and their original hash "+id)
