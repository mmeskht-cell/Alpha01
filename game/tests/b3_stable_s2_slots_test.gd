extends "res://tests/b3_rx37_card_price_test.gd"
## Args: report-file checkout-sha game-tree. All changes are isolated fixture generations.
const Slots = preload("res://src/content/b3_campaign_slots.gd")
const Connection = preload("res://src/presentation/shop_session_connection.gd")
const FixedPrefs = preload("res://src/presentation/ui_preferences.gd")
const StableWitness = preload("res://tests/fixtures/b3_stable_witness.gd")


func _run() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() != 3 or args[1].length() != 40 or args[2].length() != 40:
		quit(2)
		return
	var root_dir := "user://zt_rebuild/stable_s2_slots_%d" % Time.get_ticks_usec()
	_fixed_preferences(root_dir)
	_profiles(root_dir)
	_generations(root_dir)
	if not StableWitness.write(args[0],args[1],args[2],
			{"checks":checks,"failures":failures}):
		_check(false, "write slot witness for the exact checkout")
	print("B3_STABLE_S2_SLOTS: ", checks, " checks, ", failures, " failures")
	quit(0 if checks > 0 and failures == 0 else 1)

func _put(path: String, text: String) -> bool:
	if DirAccess.make_dir_recursive_absolute(path.get_base_dir()) != OK:
		return false
	var file := FileAccess.open(path, FileAccess.WRITE)
	if file == null:
		return false
	file.store_string(text)
	file.flush()
	var success := file.get_error() == OK
	file.close()
	return success

func _fixed_preferences(root_dir: String) -> void:
	for previous_size: int in [16,20,24]:
		var legacy := FixedPrefs.defaults()
		legacy.font_size = previous_size
		legacy.language = "en"
		legacy.motion = false
		legacy.sound = false
		legacy.levels.music = 37
		var path := root_dir.path_join("legacy_preferences_%d.json" % previous_size)
		if not _check(_put(path,JSON.stringify(legacy)), "write isolated legacy reading preference"):
			continue
		var fixed := FixedPrefs.read(path)
		_check(fixed.font_size == 16 and fixed.language == "en" and not fixed.motion and not fixed.sound and fixed.levels.music == 37,
			"legacy reading choice discarded, other preferences preserved")
		_check(FixedPrefs.write(path,legacy) and FixedPrefs.read(path) == fixed,
			"persist fixed typography without changing other preferences")

func _profiles(root_dir: String) -> void:
	for version: int in [1, 2, 3, Campaign.CARD_PRICE_VERSION, Campaign.GUIDE_DECK_VERSION]:
		var location := root_dir.path_join("v%d" % version)
		var directory := Slots.directory(location, 0)
		var source := Campaign.content(105, version)
		var played := Play.fresh(source)
		if not _check(played != null and Play.go(played, "alpha_open") and SaveRepo.new(directory).save_session(played, Slots.KEY).get("ok", false), "write supported profile v%d under schema 3" % version):
			continue
		var selection := Connection.select_seed(directory, Slots.KEY, "load")
		var metadata := Slots.inspect(location, 0)
		var mounted := Connection.mount(source, directory, Slots.KEY, "load", true)
		_check(selection.get("campaign_version") == version and metadata.status == "valid"
			and metadata.get("revision") == played.snapshot().revision and metadata.get("generation") == "a"
			and mounted.message.is_empty() and mounted.session.snapshot() == played.snapshot(),
			"title metadata and live mount resolve the same supported v%d profile and state" % version)
	var lab_location := root_dir.path_join("lab")
	var lab_dir := Slots.directory(lab_location, 0)
	var lab_source := Lab.content(105)
	var lab := Play.fresh(lab_source)
	if _check(lab != null and Play.go(lab, "alpha_open") and SaveRepo.new(lab_dir).save_session(lab, Lab.SLOT).get("ok", false), "write isolated RX2 profile"):
		var mounted := Connection.mount(lab_source, lab_dir, Lab.SLOT, "load", true)
		_check(Slots.inspect(lab_location, 0, Lab.SLOT, Lab.content).status == "valid"
			and Slots.inspect(lab_location, 0).status == "empty" and mounted.message.is_empty()
			and mounted.session.snapshot() == lab.snapshot(), "RX2 slot and binding remain isolated")

func _generations(root_dir: String) -> void:
	var source := Campaign.content(105, Campaign.GUIDE_DECK_VERSION)
	var older := _open(source)
	if not _check(older != null, "seeded v5 active visit for the A/B matrix"):
		return
	var newer := Play.fresh(source)
	var fork := Play.fresh(source)
	if not _check(newer != null and fork != null and newer.restore(older.snapshot()) and fork.restore(older.snapshot())
		and _hypothesis(newer, "exterior", "moderate") and _hypothesis(fork, "exterior", "severe"), "two different genuine states at the same revision"):
		return
	var old_wire := Format.encode(older.snapshot(), Slots.KEY)
	var new_wire := Format.encode(newer.snapshot(), Slots.KEY)
	var future: Dictionary = JSON.parse_string(new_wire)
	future.schema_version = Format.SCHEMA_VERSION + 1
	var old_schema: Dictionary = JSON.parse_string(new_wire)
	old_schema.schema_version = Format.SCHEMA_VERSION - 1
	var checksum: Dictionary = JSON.parse_string(new_wire)
	checksum.payload += " "
	var invalid_replay: Dictionary = newer.snapshot()
	invalid_replay.wallets.player.VKC += 1
	var alternate_seed := _open(Campaign.content(106, Campaign.GUIDE_DECK_VERSION))
	var alternate_version := _open(Campaign.content(105, Campaign.CARD_PRICE_VERSION))
	if not _check(alternate_seed != null and alternate_version != null, "build valid alternate seed and profile generations"):
		return
	for row: Array in [
		["truncation_a","{truncated",old_wire,"b",true],
		["truncation_b",old_wire,"{truncated","a",true],
		["checksum",JSON.stringify(checksum),old_wire,"b",true],
		["invalid_replay",Format.encode(invalid_replay, Slots.KEY),old_wire,"b",true],
		["identical_tie",new_wire,new_wire,"a",false],
		["higher_revision",old_wire,new_wire,"b",false]]:
		var location := root_dir.path_join(str(row[0]))
		var directory := Slots.directory(location, 0)
		var a := directory.path_join(Slots.KEY + ".a.json")
		var b := directory.path_join(Slots.KEY + ".b.json")
		var recovered := bool(row[4])
		if not _check(_put(a, row[1]) and _put(b, row[2]), "write isolated A/B case "+row[0]):
			continue
		var metadata := Slots.inspect(location, 0)
		var mounted := Connection.mount(source, directory, Slots.KEY, "load", true)
		var expected: Dictionary = older.snapshot() if recovered else newer.snapshot()
		_check(metadata.status == "valid" and metadata.get("generation") == row[3] and metadata.get("recovered") == recovered
			and metadata.get("revision") == expected.revision and metadata.get("stamp") == int(FileAccess.get_modified_time(a if row[3] == "a" else b))
			and mounted.message.is_empty() and mounted.session.snapshot() == expected
			and FileAccess.get_file_as_string(a) == row[1]
			and FileAccess.get_file_as_string(b) == row[2], "same cold and title generation; original bytes retained: "+row[0])
	_blocked_case(root_dir, source, newer, "equal_revision_fork", new_wire, Format.encode(fork.snapshot(), Slots.KEY), "revision_conflict")
	_blocked_case(root_dir, source, newer, "future_schema", old_wire, JSON.stringify(future), "future_schema")
	_blocked_case(root_dir, source, newer, "unsupported_schema", old_wire, JSON.stringify(old_schema), "unsupported_schema")
	_blocked_case(root_dir, source, newer, "invalid_pair", "{truncated", JSON.stringify(checksum), "no_valid_save")
	_blocked_case(root_dir, source, newer, "registry", old_wire, new_wire, "registry_active")
	_source_conflict(root_dir, "seed_conflict", old_wire, Format.encode(alternate_seed.snapshot(), Slots.KEY), "seed_save_conflict")
	_source_conflict(root_dir, "profile_conflict", old_wire, Format.encode(alternate_version.snapshot(), Slots.KEY), "campaign_source_conflict")
	_interrupted_write(root_dir, source, newer, old_wire)

func _blocked_case(root_dir: String, source: Dictionary, writer: RefCounted, name: String, a_text: String, b_text: String, error: String) -> void:
	var location := root_dir.path_join(name)
	var directory := Slots.directory(location, 0)
	var a := directory.path_join(Slots.KEY + ".a.json")
	var b := directory.path_join(Slots.KEY + ".b.json")
	if not _check(_put(a, a_text) and _put(b, b_text), "write isolated case "+name):
		return
	if name == "registry" and not _check(_put(directory.path_join(Slots.KEY+".registry.active"), "fixture"), "registry blocks schema 3"):
		return
	var cold := Play.fresh(source)
	var before: Dictionary = cold.snapshot()
	var disk := SaveRepo.new(directory)
	var load_error: Variant = disk.load_session(cold, Slots.KEY).get("error")
	var write_error: Variant = disk.save_session(writer, Slots.KEY).get("error")
	_check(load_error == error and write_error == error and cold.snapshot() == before
		and Slots.inspect(location, 0).status == "damaged" and FileAccess.get_file_as_string(a) == a_text
		and FileAccess.get_file_as_string(b) == b_text, "load and save fail closed without rewriting: "+name)

func _source_conflict(root_dir: String, name: String, a_text: String, b_text: String, error: String) -> void:
	var location := root_dir.path_join(name)
	var directory := Slots.directory(location, 0)
	var a := directory.path_join(Slots.KEY + ".a.json")
	var b := directory.path_join(Slots.KEY + ".b.json")
	if not _check(_put(a, a_text) and _put(b, b_text), "write conflicting source pair"):
		return
	_check(SeedAuthority.select_seed(directory, Slots.KEY).get("error") == error and Slots.inspect(location, 0).status == "damaged"
		and not Connection.select_seed(directory, Slots.KEY, "load").get("ok", false)
		and not Connection.select_seed(directory, Slots.KEY, "new").get("ok", false)
		and FileAccess.get_file_as_string(a) == a_text and FileAccess.get_file_as_string(b) == b_text, "source conflict blocks both launch intents: "+name)

func _interrupted_write(root_dir: String, source: Dictionary, writer: RefCounted, old_wire: String) -> void:
	var location := root_dir.path_join("interrupted")
	var directory := Slots.directory(location, 0)
	var a := directory.path_join(Slots.KEY + ".a.json")
	var b := directory.path_join(Slots.KEY + ".b.json")
	var temp := b + ".tmp"
	if not _check(_put(a, old_wire) and _put(temp, "{partial"), "put temporary incomplete generation"):
		return
	var disk := SaveRepo.new(directory)
	var cold := Play.fresh(source)
	var metadata := Slots.inspect(location, 0)
	_check(metadata.get("generation") == "a" and not metadata.get("recovered", true)
		and disk.load_session(cold, Slots.KEY).get("ok", false) and FileAccess.get_file_as_string(temp) == "{partial", "cold load ignores unfinished temp")
	var old_state: Dictionary = cold.snapshot()
	if not _check(DirAccess.remove_absolute(temp) == OK and DirAccess.make_dir_recursive_absolute(b) == OK, "block only isolated destination rename"):
		return
	_check(disk.save_session(writer, Slots.KEY).get("error") == "save_rename" and FileAccess.get_file_as_string(a) == old_wire
		and disk.load_session(cold, Slots.KEY).get("ok", false) and cold.snapshot() == old_state, "blocked rename preserves most recent valid generation")
	if not _check(DirAccess.remove_absolute(b) == OK, "unblock the isolated destination"):
		return
	_check(Connection.retry_save(writer, disk, Slots.KEY) and disk.load_session(cold, Slots.KEY).get("ok", false)
		and cold.snapshot() == writer.snapshot() and FileAccess.get_file_as_string(a) == old_wire, "retry persists exactly the pending state to the other generation")
