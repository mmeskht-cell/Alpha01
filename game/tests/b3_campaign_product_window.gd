extends "res://tests/b3_r2_product_integration_window.gd"
const Slots = preload("res://src/content/b3_campaign_slots.gd")
const Catalog = preload("res://src/domain/b3_integrated_catalog.gd")
const Play = preload("res://tests/fixtures/b3_campaign_play.gd")
const TitlePreferences = preload("res://src/presentation/ui_preferences.gd")
const LegacyCounter = preload("res://scenes/app/b3_campaign_shop.tscn")
const DayReceipt = preload("res://src/presentation/b3_rx_day_receipt.gd")
const RXCounterHost = preload("res://src/presentation/b3_rx_shop.gd")
const TARGETS := {"food":"CS01","essentials":"CS05","hardware":"CS20","sealed":"CS17"}
const TEST_SIZES := {"720":Vector2i(1280,720),"1080":Vector2i(1920,1080)}
var title: Control

class RefusedSave extends RefCounted:
	func save_session(_session: RefCounted,_slot: String) -> Dictionary:
		return {"ok":false,"error":"test_write_refusal"}

func boot_title(location: String, use_historical_counter: bool=false) -> bool:
	var scene: String = ProjectSettings.get_setting("application/run/main_scene")
	if not check(scene=="res://scenes/app/main_menu.tscn","use production project entry"):
		return false
	title = (load(scene) as PackedScene).instantiate()
	title.set("save_directory_override",location)
	if use_historical_counter: title.set("campaign_scene_override",LegacyCounter)
	root.add_child(title)
	current_scene = title
	await frames()
	return check(title.find_child("menu_new",true,false)!=null and title.find_child("menu_f5_counter",true,false)==null
		and title.find_child("menu_civilian_supply",true,false)==null and title.find_child("menu_spatial_week",true,false)==null
		and title.find_child("technical_profiles",true,false)==null,"one product campaign in the real title")

func wait_for_shop(action_id: String) -> bool:
	if not await click_navigation(title,action_id): return false
	await create_timer(0.32).timeout
	await frames()
	host = current_scene as Control
	return check(is_instance_valid(host) and host.name=="B3CampaignShop" and host.session!=null and not host._blocked and host._slot()==Slots.KEY,"real title action opens regular B3 campaign")

func to_title() -> bool:
	if not await click_navigation(host,"preferences") or not await click_navigation(host,"return_title"):
		return false
	await create_timer(0.32).timeout
	await frames()
	title = current_scene as Control
	return check(is_instance_valid(title) and title.find_child("menu_new",true,false)!=null and title.find_child("menu_civilian_supply",true,false)==null,"counter returns to the same product title")

func damaged_slot(location: String,index: int) -> String:
	var path := Slots.directory(location,index)
	if DirAccess.make_dir_recursive_absolute(path)!=OK: return ""
	path = path.path_join(Slots.KEY+".a.json")
	var file := FileAccess.open(path,FileAccess.WRITE)
	if file==null: return ""
	file.store_string("{damaged")
	file.close()
	return path

func verify_title_settings(size: Vector2i,location: String,locale: String) -> bool:
	if not await click_navigation(title,"menu_settings"): return false
	var reading := title.find_child("title_reading",true,false) as ScrollContainer
	for expected: int in [16,20,24]:
		if not await click_navigation(title,"menu_reading_scale"): return false
		var focus := root.gui_get_focus_owner() as Button
		if not check(focus!=null and focus.name=="menu_reading_scale"
			and reading.get_global_rect().encloses(focus.get_global_rect())
			and TitlePreferences.read(Slots.preferences_path(location)).font_size==expected,
			"the rebuilt title retains the reading-size focus and persists "+str(expected)): return false
	for expected: String in ["en" if locale=="ko" else "ko",locale]:
		if not await click_navigation(title,"menu_language"): return false
		var focus := root.gui_get_focus_owner()
		if not check(focus!=null and focus.name=="menu_language"
			and TitlePreferences.read(Slots.preferences_path(location)).language==expected,
			"changing language preserves focus on its control"): return false
	await capture("campaign_title_settings_150_"+str(size.y)+"_"+locale,size)
	if not await click_navigation(title,"menu_settings_back"): return false
	var focus := root.gui_get_focus_owner()
	return check(focus!=null and focus.name=="menu_settings","return from settings restores the previous menu action")

func intro_reading_witness(size: Vector2i,beat: int,step: int,opening: Dictionary,expected: Array,line: Dictionary) -> bool:
	var scroll := host.find_child("intro_reading",true,false) as ScrollContainer
	var heading := host.find_child("intro_heading",true,false) as Label
	var body := host.find_child("intro_body",true,false) as Label
	var speaker := host.find_child("intro_speaker",true,false) as Label
	if not check(host._intro and host._intro_page==beat and host.intro_step_index==step and scroll!=null and heading!=null and body!=null and speaker!=null
		and heading.text==expected[beat] and body.text==line.text and speaker.text==line.name and speaker.get_meta("speaker_id","")==line.speaker
		and speaker.position.y>=heading.position.y+heading.size.y and body.position.y>=speaker.position.y+speaker.size.y
		and scroll.get_global_rect().has_area() and body.position.y>=heading.position.y+heading.size.y
		and body.size.y>=body.get_combined_minimum_size().y and host.session.snapshot()==opening,
		"approved localized intro beat keeps readable text and state "+str(beat)): return false
	if not check(scroll.get_global_rect().encloses(body.get_global_rect()),"whole staged utterance is visible without scrolling at the selected reading size"): return false
	for id: String in ["intro_motion","intro_mute","intro_skip","intro_next"]:
		var target := host.find_child(id,true,false) as Button
		if not check(target!=null and target.size.y>=44 and root.get_visible_rect().encloses(target.get_global_rect())
			and not scroll.get_global_rect().intersects(target.get_global_rect()),"reading area clears every intro action "+id): return false
	if beat in [1,2]:
		var insert := host.find_child("intro_insert_title",true,false) as Label
		if not check(insert!=null and insert.text.contains("Kravensk" if host.counter_language=="en" else "크라벤스크"),
			"paper inscription uses the active intro language"): return false
		var insert_body := host.find_child("intro_insert_body",true,false) as Label
		var insert_sheet := insert.get_parent() as Control
		if not check(insert_body!=null,"intro paper has its actual body"): return false
		if not check(insert_sheet.get_global_rect().encloses(insert.get_global_rect())
			and insert_sheet.get_global_rect().encloses(insert_body.get_global_rect())
			and not insert.get_global_rect().intersects(insert_body.get_global_rect()),
			"intro paper heading and body fit without overlap at selected reading size"):
			print("INTRO_GEOMETRY ",insert_sheet.get_global_rect()," / ",insert.get_global_rect()," / ",insert_body.get_global_rect())
			await capture("campaign_intro_geometry_failure_"+str(beat)+"_"+str(size.y)+"_"+host.counter_language,size)
			return false
		for inscription: Label in [insert,insert_body]:
			var font := inscription.get_theme_font("font")
			var points := inscription.get_theme_font_size("font_size")
			var lines := inscription.text.split("\n")
			for inscription_line: String in lines:
				if not check(font.get_string_size(inscription_line,HORIZONTAL_ALIGNMENT_LEFT,-1,points).x<=inscription.size.x,
					"actual intro inscription line fits without horizontal clipping"): return false
			if not check(inscription.get_combined_minimum_size().y<=inscription.size.y,
				"actual intro inscription fits vertically"): return false
	if beat==3 and step>0:
		if not check(visible_action("intro_phone"),"Sora communication uses the counter phone prop"): return false
	await capture("campaign_intro_"+str(beat)+"_"+str(step)+"_"+str(size.y)+"_"+host.counter_language,size)
	return true

func verify_feedback_geometry(expected: String) -> bool:
	var paper := host.find_child("committed_feedback",true,false) as Control
	var caption := host.find_child("committed_feedback_caption",true,false) as Label
	if not check(paper!=null and caption!=null and caption.text==expected and caption.is_visible_in_tree(),
		"actual confirmed event has the correct localized caption"): return false
	var font := caption.get_theme_font("font")
	var points := caption.get_theme_font_size("font_size")
	return check(paper.get_global_rect().encloses(caption.get_global_rect())
		and font.get_string_size(caption.text,HORIZONTAL_ALIGNMENT_LEFT,-1,points).x<=caption.size.x
		and font.get_height(points)<=caption.size.y,
		"actual feedback text fits its paper with no clipping or displaced label")

func skip_and_save_feedback(size: Vector2i,location: String,prefs: Dictionary) -> bool:
	if not check(TitlePreferences.write(Slots.preferences_path(location),prefs),"independent new-game skip and save fixture preferences"): return false
	if not await to_title(): return false
	title.set("save_directory_override",location)
	if not await wait_for_shop("menu_new"): return false
	if not check(host is RXCounterHost,"normal New Game uses the RX product path"): return false
	var opening: Dictionary = host.session.snapshot()
	var initial: Dictionary = host.sound.diagnostic_view()
	if not await click_navigation(host,"intro_skip"): return false
	if not check(not host._intro and host.session.snapshot()==opening and host.sound.diagnostic_view().presented==initial.presented,
		"actual New Game skip preserves day and starting state"): return false
	var repo: RefCounted = host._repo
	host._repo = RefusedSave.new()
	if not await click("alpha_open","OPEN_IDLE"): return false
	var in_memory: Dictionary = host.session.snapshot()
	if not check(host._blocked and host.pending_save and host.sound.diagnostic_view().presented==initial.presented
		and host.sound.diagnostic_view().played==initial.played and not visible_action("committed_feedback"),
		"unsaved real commit cannot present a successful cue"): return false
	host._repo = repo
	if not await click_navigation(host,"retry_save"): return false
	if not check(not host._blocked and host.session.snapshot()==in_memory and host.sound.diagnostic_view().presented==initial.presented,
		"retry saves the same revision and does not replay the failed-save cue"): return false
	host._submit("alpha_open")
	if not check(host.session.snapshot()==in_memory and host.sound.diagnostic_view().presented==initial.presented,
		"an actual rejected command emits no feedback"): return false
	if not await click("alpha_next_customer","CUSTOMER_ENTER"): return false
	return check(host.sound.diagnostic_view().presented==initial.presented+1 and host.sound.diagnostic_view().last_cue=="door",
		"the next persisted real commit presents after save retry at "+str(size.y))

func menu_route(size: Vector2i,location: String) -> bool:
	var corrupt := damaged_slot(location,0)
	if not check(not corrupt.is_empty(),"fixture contains an occupied corrupt slot"): return false
	var prefs := TitlePreferences.defaults()
	prefs.font_size = 24
	prefs.motion = false
	prefs.sound = false
	prefs.language = "ko" if size.y==720 else "en"
	if not check(TitlePreferences.write(Slots.preferences_path(location),prefs),"title settings fixture"): return false
	if not await boot_title(location): return false
	var resume := title.find_child("menu_continue",true,false) as Button
	if not check(resume!=null and resume.disabled,"continue requires strictly valid save"): return false
	for key: String in ["menu_new","menu_continue","menu_load","menu_settings","menu_quit"]:
		var button := title.find_child(key,true,false) as Button
		if not check(button!=null and root.get_visible_rect().encloses(button.get_global_rect()) and button.size.y>=48,"title pointer target "+key): return false
	await capture("campaign_title_"+str(size.y)+"_"+str(prefs.language),size)
	if not await verify_title_settings(size,location,str(prefs.language)): return false
	if not await click_navigation(title,"menu_load"): return false
	var bad := title.find_child("menu_slot_1",true,false) as Button
	if not check(bad!=null and bad.disabled,"unusable generation is labelled and disabled"): return false
	if not await click_navigation(title,"menu_slot_back") or not await wait_for_shop("menu_new"): return false
	var initial: Dictionary = host.session.snapshot()
	if not check(host.save_directory_override==Slots.directory(location,1) and host.reading_scale==150 and host.counter_language==prefs.language and host.reduce_motion,"new campaign skips occupied damage and receives title preferences"): return false
	if not check(initial.alpha_shop.profile.integrated_catalog==1 and not initial.alpha_shop.profile.has("civilian_supply") and not initial.alpha_shop.profile.has("visit_plan_policy") and initial.wallets.player.VKC==180 and initial.alpha_shop.profile.get("card_price_policy")=="rx371_guide_deck_v1","normal opening uses original integrated content with the RX3.7.1 guide-deck profile"): return false
	if not check(AudioServer.is_bus_mute(0) and not host.sound.diagnostic_view().sound,"title mute reaches counter audio authority"): return false
	if not await click_navigation(host,"intro_mute"): return false
	var music_bus := AudioServer.get_bus_index("ZT Music")
	var sfx_bus := AudioServer.get_bus_index("ZT SFX")
	if not check(music_bus>=0 and sfx_bus>=0 and not AudioServer.is_bus_mute(0) and not AudioServer.is_bus_mute(music_bus)
		and not AudioServer.is_bus_mute(sfx_bus) and host.sound.diagnostic_view().sound and TitlePreferences.read(Slots.preferences_path(location)).sound,"intro unmute restores channels and persists"): return false
	if not await click_navigation(host,"intro_motion"): return false
	if not check(not host.reduce_motion and host.sound.diagnostic_view().motion and TitlePreferences.read(Slots.preferences_path(location)).motion,"intro motion preference persists"): return false
	if not await click_navigation(host,"intro_motion"): return false
	if not check(host.reduce_motion and not host.sound.diagnostic_view().motion and not TitlePreferences.read(Slots.preferences_path(location)).motion,"intro reduced motion restored on disk"): return false
	var headings := ["크라벤스크 항만 기록","7.26  마지막 장부","10.31  진료 기록","11.1  08:00    EXIT NOT INCLUDED","카운터 위의 약속"] if prefs.language=="ko" else ["Kravensk Port Records","July 26 · Final Ledger","October 31 · Medical Record","November 1 · 08:00 · EXIT NOT INCLUDED","An Agreement at the Counter"]
	var intro_catalog: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/alpha_b3/spatial_intro_"+str(prefs.language)+".json"))
	var beats := ["port","ledger","clinic","shutter","counter"]
	var expected_speakers := [["narrator","news","news","news"],["record","record","sister","narrator"],["record","ian","record","thought"],["narrator","sora","alexei","sora"],["thought"]]
	for beat in range(5):
		var authored: Array = intro_catalog.stages[beats[beat]]
		if not check(authored.size()==expected_speakers[beat].size(),"approved scene has its complete authored sequence"): return false
		for step in range(authored.size()):
			if not check(authored[step].speaker==expected_speakers[beat][step],"approved speaker order remains intact"): return false
			if not await intro_reading_witness(size,beat,step,initial,headings,authored[step]): return false
			if not await click_navigation(host,"intro_next"): return false
	if not check(not host._intro and host.session.snapshot()==initial,"all 17 staged lines preserve exact opening state"): return false
	if not await click("alpha_open","OPEN_IDLE"): return false
	if not await click("alpha_next_customer","CUSTOMER_ENTER") or not await click("alpha_ack_entry","CUSTOMER_ACTIVE"): return false
	if not check(host.session.alpha_view().active.id=="alpha_marcus_intro" and visible_action("alpha_contract_decline"),"intro hands off to the real first supply agreement without automatic acceptance"): return false
	var agreement := host.find_child("alpha_contract_rad1_first",true,false) as Label
	var accept := host.find_child("alpha_contract_accept",true,false) as Button
	var decline := host.find_child("alpha_contract_decline",true,false) as Button
	if not check(agreement!=null and accept!=null and decline!=null and agreement.text.contains("Marcus · Terms offered" if prefs.language=="en" else "마르쿠스 · 제안받음") and agreement.text.contains("RAD-1 supply agreement" if prefs.language=="en" else "RAD-1 공급 계약") and accept.text==("Accept terms" if prefs.language=="en" else "조건 수락") and decline.text==("Decline" if prefs.language=="en" else "거절"),"actual supply terms and both choices follow the selected locale"): return false
	await capture("campaign_intro_live_contract_"+str(size.y),size)
	if not await actions([["alpha_contract_decline","CUSTOMER_ACTIVE"],["alpha_finish_customer","CUSTOMER_EXIT"],["alpha_ack_exit","OPEN_IDLE"],["alpha_next_customer","CUSTOMER_ENTER"]]): return false
	if not check(host.session.alpha_view().active.actor_id=="G01" and host.standing_actor.is_visible_in_tree() and visible_action("counter_subtitle"),"first real customer appears and speaks at the counter"): return false
	if not check(host._speech_seed()==int(initial.alpha_shop.profile.visit_random.seed),"live dialogue reads the actual saved campaign seed"): return false
	await capture("campaign_intro_live_customer_"+str(size.y),size)
	if not await click("alpha_ack_entry","CUSTOMER_ACTIVE"): return false
	var pre_radio: Dictionary = host.session.snapshot()
	if not await rx_press("rx_specimen"): return false
	if not check(host.session.alpha_view().appraisal.item_id=="R001" and host.session.snapshot()==pre_radio
		and visible_action("rx_tool_help"),"RX: the real opening radio is the directly inspectable object"): return false
	if not await rx_apply_tool("function_detail"): return false
	var radio_fact: Dictionary = host.session.snapshot()
	if not await rx_apply_tool("function_detail"): return false
	if not check(radio_fact.revision==pre_radio.revision+1 and radio_fact.wallets==pre_radio.wallets and host.session.snapshot()==radio_fact,
		"RX: the opening radio uses one fact command and reopens it without expense"): return false
	if not check(not visible_action("alpha_finish_customer"),"RX: the private appraisal hides trade controls") or not await rx_press("rx_inspect_close"): return false
	await reveal_action("alpha_finish_customer")
	if not await actions([["alpha_finish_customer","CUSTOMER_EXIT"],["alpha_ack_exit","OPEN_IDLE"]]): return false
	var settings_revision: int = host.session.snapshot().revision
	if not await click_navigation(host,"preferences") or not await click_navigation(host,"mute"): return false
	if not check(AudioServer.is_bus_mute(0) and AudioServer.is_bus_mute(sfx_bus) and not host.sound.diagnostic_view().sound
		and not TitlePreferences.read(Slots.preferences_path(location)).sound,"counter mute updates both authorities and disk"): return false
	if not await click_navigation(host,"mute"): return false
	if not check(not AudioServer.is_bus_mute(0) and not AudioServer.is_bus_mute(sfx_bus) and host.sound.diagnostic_view().sound
		and host.session.snapshot().revision==settings_revision,"counter unmute restores channel without gameplay mutation"): return false
	if not await click_navigation(host,"close_drawer"): return false
	var progressed: Dictionary = host.session.snapshot()
	if not await to_title() or not await wait_for_shop("menu_continue"): return false
	if not check(host.session.snapshot()==progressed and not host._intro,"continue cold-replays actual played snapshot"): return false
	if not await to_title() or not await click_navigation(title,"menu_load"): return false
	var played_slot := title.find_child("menu_slot_2",true,false) as Button
	if not check(played_slot!=null and not played_slot.disabled and played_slot.text.contains("1일차" if prefs.language=="ko" else "Day 1"),"load menu displays actual restored day"): return false
	if not await wait_for_shop("menu_slot_2"): return false
	if not check(host.session.snapshot()==progressed and FileAccess.get_file_as_string(corrupt)=="{damaged","explicit load replays and preserves damaged slot bytes"): return false
	await capture("campaign_continued_"+str(size.y),size)
	# Seed an explicit versioned fixture in the third slot. Loading it uses
	# the same real title/counter; no trial-mode button is exposed.
	var v2_source: Dictionary = preload("res://src/content/b3_integrated_campaign_seed.gd").content(105,2)
	var v2 := Play.fresh(v2_source)
	if not check(v2!=null and Play.go(v2,"alpha_open"),"versioned integrated fixture opens"): return false
	var v2_state: Dictionary = v2.snapshot()
	var v2_disk := ProductRepo.new(Slots.directory(location,2))
	if not check(v2_disk.save_session(v2,Slots.KEY).get("ok",false),"versioned product fixture saved"): return false
	if not await to_title(): return false
	if not await click_navigation(title,"menu_load") or not await wait_for_shop("menu_slot_3"): return false
	if not check(host.session.snapshot()==v2_state and host.session.snapshot().alpha_shop.profile.get("visit_plan_policy")==2
		and not host._intro,"same product title selects correct versioned source"): return false
	if not await to_title() or not await click_navigation(title,"menu_load") or not await wait_for_shop("menu_slot_2"): return false
	if not check(host.session.snapshot()==progressed and not host.session.snapshot().alpha_shop.profile.has("visit_plan_policy"),"previous v1 slot remains exactly loadable"): return false
	# Separate save root keeps the prior v1/v2/corrupt slot witness intact.
	var retry_location := location+"_retry"
	var retry := Play.fresh(preload("res://src/content/b3_integrated_campaign_seed.gd").content(105,3))
	if not check(retry!=null and Play.go(retry,"alpha_open"),"v3 fixture opens"): return false
	var retry_state: Dictionary = retry.snapshot()
	if not check(TitlePreferences.write(Slots.preferences_path(retry_location),prefs)
		and ProductRepo.new(Slots.directory(retry_location,0)).save_session(retry,Slots.KEY).get("ok",false),"isolated v3 product fixture saved"): return false
	if not await to_title(): return false
	title.set("save_directory_override",retry_location)
	# Opening the load list refreshes actual slot metadata from disk.
	if not await click_navigation(title,"menu_load") or not await wait_for_shop("menu_slot_1"): return false
	if not check(host.session.snapshot()==retry_state and host.session.snapshot().alpha_shop.profile.get("visit_plan_policy")==3,"real product loads v3 source without default activation"): return false
	# Actual integrated contact and recovery order, not a separate technical scene.
	if not await actions([["alpha_next_customer","CUSTOMER_ENTER"],["alpha_ack_entry","CUSTOMER_ACTIVE"],["alpha_contract_decline","CUSTOMER_ACTIVE"],["alpha_finish_customer","CUSTOMER_EXIT"],["alpha_ack_exit","OPEN_IDLE"],["alpha_next_customer","CUSTOMER_ENTER"],["alpha_ack_entry","CUSTOMER_ACTIVE"]]): return false
	if not check(host.session.alpha_view().active.actor_id=="G01","real opening contact in integrated product"): return false
	if not await actions([["alpha_exchange_contact","CUSTOMER_ACTIVE"],["alpha_finish_customer","CUSTOMER_EXIT"],["alpha_ack_exit","OPEN_IDLE"],["alpha_close","CLOSE_SETTLE"],["alpha_settle","EVENING_WORK"]]): return false
	if not await phone_route(size,true): return false
	var after_phone: Dictionary = host.session.snapshot()
	if not await to_title() or not await wait_for_shop("menu_continue"): return false
	if not check(host.session.snapshot()==after_phone,"integrated product recovery advance and refund survive cold replay"): return false
	if not await integrated_pledge_route(size,location+"_pledge",prefs): return false
	if not await integrated_service_route(size,location+"_service",prefs): return false
	if not await rx_contract_extension(location+"_contract",prefs): return false
	return await skip_and_save_feedback(size,location+"_skip",prefs)

## Use the real default source and the first actual D2 plan with the
## authored watch visit. No synthetic money, item, plan or journal.
func rx_contract_extension(location: String,prefs: Dictionary) -> bool:
	var source: Dictionary = preload("res://src/content/b3_integrated_campaign_seed.gd").content(105)
	var fixture := Play.fresh(source)
	if not check(fixture!=null and Play.go(fixture,"alpha_open") and Play.next_customer(fixture)
		and fixture.alpha_view().active.id=="alpha_marcus_intro","open the actual Marcus agreement"): return false
	if not Play.go(fixture,"alpha_contract_accept",{"contract_id":"rad1_first"}): return false
	if not Play.sequence(fixture,["alpha_finish_customer","alpha_ack_exit"]): return false
	var original: Dictionary = fixture.alpha_view().contracts.rad1_first
	for day: int in range(1,int(original.due_day)):
		if not Play.advance(fixture): return false
	if not Play.go(fixture,"alpha_close"): return false
	var close: Dictionary = fixture.snapshot()
	if not check(fixture.alpha_view().contracts.rad1_first.can_extend
		and not fixture.alpha_view().contracts.rad1_first.can_pay,
		"actual unfunded due-day appointment allows its existing extension"): return false
	if not check(TitlePreferences.write(Slots.preferences_path(location),prefs)
		and ProductRepo.new(Slots.directory(location,0)).save_session(fixture,Slots.KEY).get("ok",false),
		"save the real due-day contract state"): return false
	if not await to_title(): return false
	title.set("save_directory_override",location)
	if not await click_navigation(title,"menu_load") or not await wait_for_shop("menu_slot_1"): return false
	if not check(host is RXCounterHost and visible_action("rx_day_obligations")
		and visible_action("alpha_contract_extend") and not visible_action("alpha_contract_pay"),
		"actual close hides unavailable payment and exposes the authorized extension"): return false
	if not await click("alpha_contract_extend","CLOSE_SETTLE"): return false
	var extended: Dictionary = host.session.snapshot()
	if not check(extended.revision==close.revision+1 and extended.wallets==close.wallets
		and extended.alpha_shop.contracts.rows.rad1_first.extended
		and extended.alpha_shop.contracts.rows.rad1_first.due_day>original.due_day
		and not visible_action("alpha_contract_extend"),"one actual extension changes only the existing deadline"): return false
	if not await to_title() or not await wait_for_shop("menu_continue"): return false
	return check(host.session.snapshot()==extended,"extended due date survives actual title cold load")

func integrated_pledge_route(size: Vector2i,location: String,prefs: Dictionary) -> bool:
	var fixture: RefCounted
	var source: Dictionary = {}
	for seed_value: int in range(101,125):
		var candidate: Dictionary = preload("res://src/content/b3_integrated_campaign_seed.gd").content(seed_value)
		var session := Play.fresh(candidate)
		if session==null or not Play.go(session,"alpha_open") or not Play.advance(session): return false
		if "watch_a" not in session.snapshot().alpha_shop.random_visits.plan: continue
		if not Play.reach(session,"watch_a"): continue
		fixture=session
		source=candidate
		break
	if not check(fixture!=null and not source.is_empty(),"integrated v1 actual pledge visit exists"): return false
	var before: Dictionary = fixture.snapshot()
	if not check(TitlePreferences.write(Slots.preferences_path(location),prefs)
		and ProductRepo.new(Slots.directory(location,0)).save_session(fixture,Slots.KEY).get("ok",false),"pledge witness is a real source-bound saved visit"): return false
	if not await to_title(): return false
	title.set("save_directory_override",location)
	if not await click_navigation(title,"menu_load") or not await wait_for_shop("menu_slot_1"): return false
	if not check(host.session.snapshot()==before and host.session.alpha_view().active.id=="watch_a","actual title loads pledge witness"): return false
	if not await rx_reveal_terms("week_pledge") or not await click("week_pledge","CUSTOMER_EXIT"): return false
	if not check(host.sound.diagnostic_view().last_cue=="settlement" and visible_action("committed_feedback"),
		"pledge principal triggers settlement only after the actual transfer"): return false
	if not verify_feedback_geometry("Pledge accepted" if prefs.language=="en" else "담보 인수"): return false
	if not await click("alpha_ack_exit","OPEN_IDLE"): return false
	var pledged: Dictionary = host.session.snapshot()
	if not check(pledged.items.WAT02.owner_id=="G04" and pledged.items.WAT02.custodian_id=="player"
		and pledged.items.WAT02.inventory=="pawn_grid" and pledged.wallets.player.VKC==before.wallets.player.VKC-40,"actual product custody and principal"): return false
	if not await next_morning() or not await next_morning() or not await click("alpha_close","CLOSE_SETTLE"): return false
	if not await click_navigation(host,"ledger") or not await click_navigation(host,"folio_contracts"): return false
	var paid := host.find_child("pledge_actual_paid",true,false) as Label
	var received := host.find_child("pledge_actual_received",true,false) as Label
	if not check(paid!=null and received!=null and paid.text.contains("40 VKC") and received.text.contains("0 VKC"),"pledge document distinguishes actual cash from agreed amount"): return false
	var before_redeem: Dictionary = host.session.snapshot()
	await reveal_action("week_redeem")
	if not await click("week_redeem","CLOSE_SETTLE"): return false
	var redeemed: Dictionary = host.session.snapshot()
	received=host.find_child("pledge_actual_received",true,false) as Label
	if not check(redeemed.alpha_shop.week_pawn.status=="redeemed" and redeemed.items.WAT02.owner_id=="G04"
		and redeemed.items.WAT02.custodian_id=="G04" and redeemed.items.WAT02.provenance_id==before.items.WAT02.provenance_id
		and redeemed.wallets.player.VKC==before_redeem.wallets.player.VKC+45 and redeemed.ledger==before_redeem.ledger
		and received!=null and received.text.contains("45 VKC"),"actual repayment, same property return and recorded receipt"): return false
	await capture("campaign_pledge_redeemed_"+str(size.y),size)
	if not await click_navigation(host,"close_drawer") or not await click("alpha_settle","EVENING_WORK"): return false
	var final: Dictionary = host.session.snapshot()
	if not await to_title() or not await wait_for_shop("menu_continue"): return false
	return check(host.session.snapshot()==final,"pledge history and custody cold-replay through real title")

## Ordinary customer-owned property: real intake, permitted workshop
## operation, protected return visit, fee and actual receipt.
func integrated_service_route(size: Vector2i,location: String,prefs: Dictionary) -> bool:
	var fixture: RefCounted
	for seed_value: int in range(101,125):
		var source: Dictionary = preload("res://src/content/b3_integrated_campaign_seed.gd").content(seed_value)
		var session := Play.fresh(source)
		if session==null or not Play.go(session,"alpha_open") or not Play.advance(session): return false
		if "watch_a" not in session.snapshot().alpha_shop.random_visits.plan: continue
		if not Play.reach(session,"watch_a"): continue
		var view: Dictionary = session.alpha_view()
		if not view.services.entries.any(func(job:Dictionary)->bool:return job.job_id=="service_w002s" and job.can_accept): continue
		fixture=session
		break
	if not check(fixture!=null,"integrated v1 actual service intake exists"): return false
	var before: Dictionary = fixture.snapshot()
	if not check(TitlePreferences.write(Slots.preferences_path(location),prefs)
		and ProductRepo.new(Slots.directory(location,0)).save_session(fixture,Slots.KEY).get("ok",false),"source-bound service visit saved"): return false
	if not await to_title(): return false
	title.set("save_directory_override",location)
	if not await click_navigation(title,"menu_load") or not await wait_for_shop("menu_slot_1"): return false
	if not check(host.session.snapshot()==before,"actual product service witness loads"): return false
	if not await rx_reveal_terms("reply_service_accept"): return false
	if not check(visible_action("reply_service_decline"),"actual service request supports direct spoken replies"): return false
	await reveal_action("reply_service_accept")
	if not await click("reply_service_accept","CUSTOMER_ACTIVE"): return false
	var accepted: Dictionary = host.session.snapshot()
	if not check(host.sound.diagnostic_view().last_cue=="paper" and visible_action("committed_feedback"),
		"actual intake presents the paperwork cue before any service payment"): return false
	if not verify_feedback_geometry("Service accepted" if prefs.language=="en" else "수리 접수"): return false
	if not check(accepted.items.W002S.owner_id=="G04" and accepted.items.W002S.custodian_id=="player"
		and accepted.items.W002S.inventory=="service_grid" and accepted.wallets==before.wallets and accepted.ledger==before.ledger,"intake changes custody without charge or ownership"): return false
	await reveal_action("alpha_finish_customer")
	if not await actions([["alpha_finish_customer","CUSTOMER_EXIT"],["alpha_ack_exit","OPEN_IDLE"],["alpha_close","CLOSE_SETTLE"],["alpha_settle","EVENING_WORK"]]): return false
	if not await click_navigation(host,"stockroom") or not await click_navigation(host,"tab_service_grid") or not await click_navigation(host,"stock_W002S"): return false
	var before_work: Dictionary = host.session.snapshot()
	var before_work_feedback: Dictionary = host.sound.diagnostic_view()
	if not check(visible_action("inventory_property") and not visible_action("inventory_basis")
		and not visible_action("repair") and not visible_action("f3_discard"),"custody display exposes no shop basis or owner-only operation"): return false
	var custody_label := host.find_child("inventory_custody",true,false) as Label
	var repair_action := host.find_child("b2_service_repair",true,false) as Button
	if not check(custody_label!=null and repair_action!=null and custody_label.text.contains("Custodian Shop" if prefs.language=="en" else "보관 상점")
		and repair_action.text.begins_with("Repair in evening work" if prefs.language=="en" else "저녁 작업대에서 정비"),
		"actual custody and repair action use the selected product language"): return false
	await capture("campaign_service_custody_"+str(size.y),size)
	if not await click_navigation(host,"tab_storefront_grid") or not await click_navigation(host,"cell_0_0"): return false
	if not check(not host.draft.result.get("ok",false) and host.session.snapshot()==before_work
		and not visible_action("confirm_work"),"custody placement cannot put the owner's equipment up for sale"): return false
	if not await click_navigation(host,"discard_draft") or not await click_navigation(host,"tab_service_grid"): return false
	if not await click_navigation(host,"b2_service_repair"): return false
	if not check(host.draft.result.ok and host.session.snapshot()==before_work,"actual customer work preview is read-only"): return false
	if not check(not visible_action("component_preview_after"),"repair preview never fabricates component changes"): return false
	var expense: int = int(host.draft.result.VKC)
	var original_draft: Dictionary = host.draft.duplicate(true)
	var preference := "font_125" if host.reading_scale!=125 else "font_150"
	if not await click_navigation(host,"preferences") or not await click_navigation(host,preference) or not await click_navigation(host,"close_drawer"): return false
	if not check(host.drawer=="stock" and host.storage=="service_grid" and host.selected=="W002S" and host.draft==original_draft
		and host.session.snapshot()==before_work,"reading settings preserve the live custody preview without committing"): return false
	if not await click_navigation(host,"discard_draft"): return false
	if not check(host.session.snapshot()==before_work and host.sound.diagnostic_view().presented==before_work_feedback.presented,
		"cancel preserves custody, cash and the confirmed feedback cursor"): return false
	if not await click_navigation(host,"b2_service_repair") or not await click("confirm_work","EVENING_WORK"): return false
	if not check(host.session.snapshot().wallets.player.VKC==before_work.wallets.player.VKC+expense
		and host.sound.diagnostic_view().last_cue=="service" and visible_action("committed_feedback"),
		"actual work expense and work cue exactly once"): return false
	if not verify_feedback_geometry("Repair complete" if prefs.language=="en" else "수리 완료"): return false
	await capture("campaign_service_work_confirmed_"+str(size.y),size)
	if not await click_navigation(host,"close_drawer"): return false
	var repaired: Dictionary = host.session.snapshot()
	if not check(repaired.items.W002S.functional and repaired.items.W002S.owner_id=="G04" and repaired.items.W002S.custodian_id=="player","permitted repair of same customer property"): return false
	if not await actions([["alpha_next_day","NEXT_DAY"],["alpha_prepare_day","DAY_PREP"],["alpha_open","OPEN_IDLE"]]): return false
	if not await serve_until("alpha_service_g04_return_d3"): return false
	var before_return: Dictionary = host.session.snapshot()
	if not await rx_reveal_terms("reply_service_deliver"): return false
	if not await click("reply_service_deliver","CUSTOMER_EXIT"): return false
	var delivered: Dictionary = host.session.snapshot()
	if not check(host.sound.diagnostic_view().last_cue=="settlement" and visible_action("committed_feedback"),
		"paid service delivery presents actual settlement"): return false
	if not verify_feedback_geometry("Fee received" if prefs.language=="en" else "공임 수령"): return false
	if not check(delivered.items.W002S.owner_id=="G04" and delivered.items.W002S.custodian_id=="G04"
		and delivered.items.W002S.provenance_id==before.items.W002S.provenance_id
		and delivered.wallets.player.VKC==before_return.wallets.player.VKC+40
		and delivered.wallets.G04.VKC==before_return.wallets.G04.VKC-40
		and delivered.ledger==before_return.ledger,"actual paid return transfers only the contracted fee and custody"): return false
	if not await click("alpha_ack_exit","OPEN_IDLE"): return false
	var final: Dictionary = host.session.snapshot()
	if not await click_navigation(host,"ledger") or not await click_navigation(host,"folio_inbound") or not await click_navigation(host,"service_service_w002s"): return false
	var paid := host.find_child("section_body_3",true,false) as Label
	var work_expense := host.find_child("section_body_4",true,false) as Label
	if not check(paid!=null and paid.text.contains("40 VKC") and work_expense!=null
		and work_expense.text.contains("%d VKC"%(-expense)) and host.session.snapshot()==final,
		"receipt separates actual settled service fee from the matching work expense without mutation"): return false
	await capture("campaign_service_delivered_"+str(size.y),size)
	if not await click_navigation(host,"close_drawer") or not await to_title() or not await wait_for_shop("menu_continue"): return false
	return check(host.session.snapshot()==final,"integrated service settlement cold-replays exactly")

func settle_quote() -> bool:
	return await click_navigation(host,"use_counter_quote") and await actions([["offer","CUSTOMER_ACTIVE"],["settle_trade","CUSTOMER_EXIT"],["alpha_ack_exit","OPEN_IDLE"]])

func check_quote_reply(size: Vector2i,ask: int) -> bool:
	var before: Dictionary = host.session.snapshot()
	if not await click_navigation(host,"ratio_plus_fine"): return false
	if not await click("offer","CUSTOMER_ACTIVE"): return false
	var declined: Dictionary = host.session.snapshot()
	var view: Dictionary = host.session.alpha_view()
	var status := host.find_child("negotiation_status",true,false) as Label
	if not check(view.npc_context.current_offer.response=="declined" and view.appraisal.offers.back().amount>ask
		and view.appraisal.accepted.is_empty() and not visible_action("settle_trade") and status!=null
		and status.text.contains(str(view.appraisal.offers.back().amount))
		and declined.ledger==before.ledger and declined.items==before.items and declined.wallets==before.wallets,
		"actual quote response rejects a higher purchase proposal without making a trade"): return false
	await capture("campaign_offer_declined_"+str(size.y),size)
	if not await click_navigation(host,"use_counter_quote") or not await click("offer","CUSTOMER_ACTIVE"): return false
	var accepted: Dictionary = host.session.snapshot()
	if not check(host.session.alpha_view().appraisal.accepted.get("amount",0)==ask
		and visible_action("agreed_price") and visible_action("settlement_status") and not visible_action("offer")
		and accepted.ledger==declined.ledger and accepted.items==declined.items and accepted.wallets==declined.wallets,
		"quote agreement is visible before actual settlement"): return false
	if not await click("settle_trade","CUSTOMER_EXIT"): return false
	if not check(not visible_action("settle_trade") and host.session.snapshot().ledger.size()==accepted.ledger.size()+1,
		"settling closes the confirmation and creates exactly one ledger entry"): return false
	return await click("alpha_ack_exit","OPEN_IDLE")

func appraise_model(target: String,row: Dictionary,model: Texture2D,size: Vector2i) -> bool:
	if not check(host.session.alpha_view().appraisal.item_id==target and visible_model(host.counter_item,model),"matching counter specimen "+target): return false
	if not await start_counter_appraisal(visible_action("reappraise")): return false
	if not check(visible_model(host.counter_item,model),"same physical article in inspection "+target) or not fitted_specimen(target): return false
	if row.functional:
		if not await click_navigation(host,"tool_function_detail") or not await click("apply_tool","CUSTOMER_ACTIVE"): return false
		if not check(host.session.alpha_view().appraisal.cards.any(func(card: Dictionary)->bool: return card.slot=="function_detail" and not card.public_active),"private function observation "+target): return false
		var recorded := host.find_child("tool_result_text",true,false) as Label
		if not check(recorded!=null and recorded.is_visible_in_tree() and not recorded.text.is_empty()
			and not visible_action("r2_observed_sample") and not visible_action("r2_surface_frame")
			and fitted_specimen(target+" with function tool"),"function-only item shows its recorded result and no empty surface plate"): return false
	if not str(row.family).is_empty():
		if not await inspect_product_surface("wear_detail",row.family): return false
		# Carry the earlier W19 repeat-observation invariant into the real campaign.
		var observed_once: Dictionary = host.session.snapshot()
		if not await click_navigation(host,"apply_tool"): return false
		if not check(host.session.snapshot()==observed_once,"reopening the same acquired surface is free and preserves the entire authority "+target): return false
		await frames()
		var caption := host.find_child("surface_caption",true,false) as Label
		var fold := host.find_child("lens",true,false) as Button
		var release := host.find_child("close_mat",true,false) as Button
		await capture("campaign_surface_geometry_"+target+"_"+str(size.y),size)
		if caption!=null and fold!=null and release!=null:
			print("B3_SURFACE_GEOMETRY ",JSON.stringify({"target":target,"caption":str(caption.get_global_rect()),"lines":caption.get_line_count(),"visible_lines":caption.get_visible_line_count(),"caption_min":str(caption.get_combined_minimum_size()),"caption_text":caption.text,"fold":str(fold.get_global_rect()),"release":str(release.get_global_rect()),"fold_min":str(fold.get_combined_minimum_size()),"release_min":str(release.get_combined_minimum_size())}))
		if not check(caption!=null and fold!=null and release!=null and caption.is_visible_in_tree() and fold.is_visible_in_tree() and release.is_visible_in_tree()
			and not caption.text.strip_edges().is_empty()
			and caption.get_visible_line_count()==caption.get_line_count()
			and caption.get_combined_minimum_size().x<=caption.size.x and caption.get_combined_minimum_size().y<=caption.size.y
			and caption.get_global_rect().position.x>=fold.get_global_rect().position.x-2.0
			and caption.get_global_rect().end.x<=release.get_global_rect().end.x+2.0
			and caption.get_global_rect().end.y<=minf(fold.get_global_rect().position.y,release.get_global_rect().position.y)
			and not fold.get_global_rect().intersects(release.get_global_rect()),"150 percent surface reading and lens actions remain separate "+target): return false
		# The integrated title uses the shared appraisal UI too. Verify the
		# open guide in the actual campaign, including read-only comparison.
		var before_guide: Dictionary = host.session.snapshot()
		if not await click_navigation(host,"quick_surface"): return false
		if not check(host.drawer=="notes" and host.book_tab==1 and host.session.snapshot()==before_guide,"direct comparison opens the surface guide without a new observation"): return false
		var book := host.find_child("r2_reference_desk",true,false) as Control
		var sample := host.find_child("r2_observed_sample",true,false) as Control
		if not check(book!=null and book.is_visible_in_tree() and sample!=null and sample.is_visible_in_tree()
			and not book.get_global_rect().intersects(sample.get_global_rect())
			and fitted_specimen(target+" beside guide") and host.session.snapshot()==before_guide,"real campaign guide coexists with observed article and does not change authority"): return false
		var scroll: ScrollContainer = host.r2_book.scroll
		scroll.scroll_vertical = 0
		await frames()
		for id: String in ["reference_base","reference_wear_0","reference_wear_1","reference_wear_2"]:
			var plate := host.find_child(id,true,false) as Control
			var swatch: Rect2 = plate.call("sample_rect") if plate else Rect2()
			if not check(plate!=null and plate.is_visible_in_tree() and swatch.size.x>=120 and is_equal_approx(swatch.size.x,swatch.size.y)
				and scroll.get_global_rect().encloses(plate.get_global_rect()),"real campaign square reference is visible: "+id): return false
		await capture("campaign_reference_comparison_"+target+"_"+str(size.y),size)
		var material := host.find_child("material_write",true,false) as Button
		if not check(material!=null and material.size.x>=44 and material.size.y>=44,"campaign material judgment has a readable target"): return false
		scroll.ensure_control_visible(material)
		await frames()
		if not check(scroll.get_global_rect().encloses(material.get_global_rect()),"campaign material judgment remains reachable"): return false
		if not await click_navigation(host,"close_drawer"): return false
		if not check(host.session.snapshot()==before_guide,"closing actual comparison preserves acquired facts"): return false
	elif not row.functional:
		if not await click_navigation(host,"tool_identity") or not await click("apply_tool","CUSTOMER_ACTIVE"): return false
		if not check(host.session.alpha_view().appraisal.surface_profiles.is_empty(),"uncertain sealed packaging has no fabricated specimen projection"): return false
	await capture("campaign_appraised_"+target+"_"+str(size.y),size)
	return await leave_counter_appraisal()

func product_route(target: String,size: Vector2i,location: String) -> bool:
	var route := Play.trade_witness(target)
	if not check(not route.is_empty(),"real opening plan produces both counterparties "+target): return false
	var session := Play.fresh(route.source)
	if not check(session!=null and session.restore(route.buy),"genuine pre-purchase replay fixture"): return false
	var prefs := TitlePreferences.defaults()
	prefs.language = "ko" if size.y==720 else "en"
	prefs.font_size = 24
	prefs.motion = false
	if not check(TitlePreferences.write(Slots.preferences_path(location),prefs) and ProductRepo.new(Slots.directory(location,0)).save_session(session,Slots.KEY).get("ok",false),"isolated profile and preferences ready"): return false
	if not await boot_title(location,true) or not await wait_for_shop("menu_continue"): return false
	if not check(host.session.snapshot()==route.buy and host.reading_scale==150 and host.counter_language==prefs.language,"product cold-load with 150% and chosen language"): return false
	var public_models: PackedStringArray = host.session.public_model_index()
	var expected_models := PackedStringArray()
	for model: String in route.source.defs: expected_models.append(model)
	expected_models.sort()
	if not check(public_models==expected_models,"reference index includes every actual source definition, no specimen IDs"): return false
	var row: Dictionary = Catalog.models()[target]
	var specimen: Texture2D = CounterArt.ITEMS.model_texture(row.model,"inspection",target)
	var ask: int = int(host.session.alpha_view().customer_ask_vkc)
	var public_view: Dictionary = host.session.alpha_view()
	if not check(host._counter_speech(public_view).contains(str(ask)),"actual asking amount in localized customer line"): return false
	if target=="CS01":
		var before_quick: Dictionary = host.session.snapshot()
		if not await click_navigation(host,"start_bargaining"): return false
		if not check(visible_action("offer") and host.offer_basis.get("amount",0)==ask
			and not host.zoom and host.session.snapshot()==before_quick,
			"a public quote starts an offer draft without requiring an appraisal"): return false
	if not await appraise_model(target,row,specimen,size): return false
	if not check(host.offer_basis.get("amount",0)==ask,"appraisal returns to the actual quote without another selection"): return false
	if target=="CS01":
		if not await check_quote_reply(size,ask): return false
	elif not await settle_quote(): return false
	var purchased: Dictionary = host.session.snapshot()
	if not check(purchased.items[target].owner_id=="player" and purchased.items[target].basis.VKC==ask,"physical purchase and cost basis"): return false
	if not await click_navigation(host,"stockroom") or not await click_navigation(host,"stock_"+target): return false
	var capacity := host.find_child("inventory_capacity",true,false) as Label
	if not check(capacity!=null and capacity.text.contains("/ 60") and capacity.text.contains("Occupied" if prefs.language=="en" else "사용"),"localized actual grid capacity"): return false
	var ownership := host.find_child("inventory_custody",true,false) as Label
	var basis_label := host.find_child("inventory_basis",true,false) as Label
	if not check(ownership!=null and basis_label!=null
		and ownership.text.contains("Owner Shop" if prefs.language=="en" else "소유 상점")
		and basis_label.text.begins_with("Item basis" if prefs.language=="en" else "물품 원가"),
		"actual ownership and cost basis use the selected product language"): return false
	var token := host.find_child("stock_"+target,true,false) as Control
	var sprite := token.get_node_or_null("ItemArt") as Sprite2D if token else null
	if not check(sprite!=null and sprite.is_visible_in_tree() and exact_model_face(sprite.texture,CounterArt.ITEMS.model_texture(row.model,"stock",target)),"stock image keeps exact same model "+target): return false
	# New click alternative is only a preview. Keep the original manual
	# placement route as a separate real pointer regression.
	if not await click_navigation(host,"preview_shelf_move"): return false
	if not check(host.session.snapshot()==purchased and host.draft.get("kind")=="alpha_display"
		and host.draft.result.ok and host.storage=="storefront_grid","shelf shortcut previews actual fit without mutation"): return false
	if not await click_navigation(host,"discard_draft"): return false
	if not check(host.session.snapshot()==purchased and host.draft.is_empty() and host.storage=="player_stock","cancel returns to original physical storage"): return false
	# Carry the earlier W18 manual preview/cancel witness into the actual campaign.
	if not await click_navigation(host,"tab_storefront_grid") or not await click_navigation(host,"cell_0_0"): return false
	if not check(not host.draft.is_empty() and host.draft.result.ok and host.session.snapshot()==purchased,"manual placement preview preserves item, cash and ledger "+target): return false
	if not await click_navigation(host,"discard_draft"): return false
	if not check(host.draft.is_empty() and host.selected==target and host.storage=="player_stock" and host.session.snapshot()==purchased,"manual preview cancellation preserves selection and authority "+target): return false
	if not await click_navigation(host,"tab_storefront_grid") or not await click_navigation(host,"cell_0_0") or not await click("confirm_work","OPEN_IDLE"): return false
	if not check(host.session.snapshot().items[target].inventory=="storefront_grid","the real shelf holds the purchased article"): return false
	if not verify_feedback_geometry("Placement done" if prefs.language=="en" else "배치 완료"): return false
	var displayed: Dictionary = host.session.snapshot()
	if not await click_navigation(host,"preview_stock_move"): return false
	if not check(host.session.snapshot()==displayed and host.draft.get("kind")=="alpha_withdraw_display" and host.draft.result.ok,"return shortcut remains read-only until confirmed"): return false
	if not await click("confirm_work","OPEN_IDLE"): return false
	var returned: Dictionary = host.session.snapshot()
	if not check(returned.items[target].inventory=="player_stock" and target not in returned.alpha_shop.displayed
		and returned.wallets==displayed.wallets and returned.ledger==displayed.ledger,"confirmed return preserves money and identity"): return false
	if not await click_navigation(host,"preview_shelf_move") or not await click("confirm_work","OPEN_IDLE"): return false
	var listed: Dictionary = host.session.snapshot()
	if not check(listed.items[target].inventory=="storefront_grid" and target in listed.alpha_shop.displayed
		and listed.wallets==returned.wallets and listed.ledger==returned.ledger,"confirmed shortcut re-lists the same physical stock"): return false
	await capture("campaign_display_"+target+"_"+str(size.y),size)
	if not await click_navigation(host,"close_drawer"): return false
	for day: int in range(int(purchased.alpha_shop.day),int(route.sale_day)):
		if not await next_morning(): return false
	if not await serve_until(Catalog.visit_id(target,false)): return false
	var bid: int = int(host.session.alpha_view().customer_bid_vkc)
	if not check(visible_model(host.counter_item,specimen),"repeat presentation preserves same specimen "+target): return false
	if not await start_counter_appraisal() or not await leave_counter_appraisal() or not await settle_quote(): return false
	var final: Dictionary = host.session.snapshot()
	var buyer: String = route.source.state.visits[Catalog.visit_id(target,false)].buyer
	if not check(final.items[target].owner_id==buyer and final.items[target].provenance_id==route.buy.items[target].provenance_id and final.items[target].basis.VKC==ask
		and final.wallets.player.VKC==route.buy.wallets.player.VKC-ask+bid
		and final.wallets[buyer].VKC==route.buy.wallets[buyer].VKC-bid+(ask if buyer==route.buy.items[target].owner_id else 0)
		and final.ledger.size()==route.buy.ledger.size()+2,"actual finite settlements and lineage for "+target): return false
	await capture("campaign_resold_"+target+"_"+str(size.y),size)
	if target=="CS20":
		return await maintenance_ledger_route(size,location)
	return true

# Construct a real, paid workshop lifecycle in an isolated save and use
# the normal product title and document UI to read the resulting ledger.
func maintenance_ledger_route(size: Vector2i,location: String) -> bool:
	var route := Play.trade_witness("CS20",true)
	if not check(not route.is_empty(),"real faulty catalog hardware for ledger witness"): return false
	var fixture := Play.fresh(route.source)
	if not check(fixture!=null and fixture.restore(route.buy),"ledger fixture replay"): return false
	var trade := Play.transfer(fixture,"CS20")
	if not check(not trade.is_empty() and Play.go(fixture,"alpha_inspect",{"slot":"function_detail"})
		and Play.go(fixture,"alpha_card_toggle",{"slot":"function_detail","selected":true}),"ledger fixture discloses actual fault"): return false
	trade.amount -= clampi(roundi(int(trade.amount)*0.10),1,3)
	if not check(Play.go(fixture,"alpha_price_offer",{"amount":trade.amount}) and fixture.alpha_view().appraisal.accepted.get("amount")==trade.amount
		and Play.go(fixture,"alpha_trade",trade) and Play.sequence(fixture,["alpha_ack_exit","alpha_close","alpha_settle"]),"ledger fixture genuine trade and evening phase"): return false
	var cost: Dictionary = fixture.alpha_stock_restore_cost("CS20")
	if not check(cost.VKC==5 and Play.go(fixture,"spatial_restore_item",{"actor":"player","item_id":"CS20"}),"ledger fixture pays for catalog repair"): return false
	var repaired: Dictionary = fixture.snapshot()
	var disposal: Dictionary = fixture.alpha_discard_preview("CS20")
	if not check(not disposal.is_empty() and disposal.payload.confirmed_ids==["CS20"]
		and fixture.snapshot()==repaired,"ledger fixture uses real read-only family preview"): return false
	if not check(Play.go(fixture,"spatial_discard",disposal.payload),"ledger fixture disposes same physical hardware"): return false
	var final: Dictionary = fixture.snapshot()
	var repair_event: Dictionary = repaired.object_events.back()
	var discard_event: Dictionary = final.object_events.back()
	if not check(final.wallets==repaired.wallets and discard_event.basis.VKC==trade.amount+cost.VKC and repair_event.expenses==cost
		and final.tombstones.has("CS20"),"disposal basis is not another cash payment"): return false
	# Preserve the real repaired state in a separate slot, then execute the
	# same disposition through the player's physical stock drawer.
	var live_fixture := Play.fresh(route.source)
	if not check(live_fixture!=null and live_fixture.restore(repaired)
		and ProductRepo.new(Slots.directory(location,1)).save_session(live_fixture,Slots.KEY).get("ok",false),"repaired article fixture saved"): return false
	if not await to_title() or not await click_navigation(title,"menu_load") or not await wait_for_shop("menu_slot_2"): return false
	if not check(host.session.snapshot()==repaired,"actual product loads repaired specimen"): return false
	if not await click_navigation(host,"stockroom") or not await click_navigation(host,"stock_CS20") or not await click_navigation(host,"f3_discard"): return false
	if not check(host.session.snapshot()==repaired and host.draft.get("kind")=="spatial_discard","real disposal preview leaves game unchanged"): return false
	if not await click_navigation(host,"discard_draft"): return false
	if not check(host.session.snapshot()==repaired and host.draft.is_empty(),"cancel does not dispose"): return false
	if not await click_navigation(host,"f3_discard") or not await click("confirm_work","EVENING_WORK"): return false
	var actual: Dictionary = host.session.snapshot()
	if not check(actual.wallets==final.wallets and actual.tombstones.has("CS20") and not actual.items.has("CS20")
		and actual.tombstones.CS20.basis==final.tombstones.CS20.basis and actual.ledger==final.ledger,"real confirmed disposal matches authority result"): return false
	var actual_discard: Dictionary = actual.object_events.back()
	if not await click_navigation(host,"close_drawer") or not await to_title() or not await click_navigation(title,"menu_load") or not await wait_for_shop("menu_slot_2"): return false
	if not check(host.session.snapshot()==actual,"actual disposal history persists after title reload"): return false
	if not await click_navigation(host,"ledger"): return false
	var repair_key := "work_"+str(repair_event.event_id)
	var discard_key := "work_"+str(actual_discard.event_id)
	var repair_row := host.find_child(repair_key,true,false) as Button
	var discard_row := host.find_child(discard_key,true,false) as Button
	if not check(repair_row!=null and discard_row!=null and discard_row.get_index()<repair_row.get_index(),
		"individual receipts sort the later disposal before the repair"): return false
	await reveal_action(repair_key)
	if not await click_navigation(host,repair_key): return false
	var receipt := host.find_child("document_description",true,false) as Label
	if not check(receipt!=null and "5 VKC" in receipt.text and not visible_action("ledger_totals_heading")
		and host.session.snapshot()==actual,"selected repair receipt shows actual expense independently of the totals"): return false
	if not check(receipt.text.contains("Function check" if size.y==1080 else "기능 검사"),
		"selected maintenance receipt displays the actual disclosed function observation in the chosen language"): return false
	await capture("campaign_selected_receipt_"+str(size.y),size)
	if not await click_navigation(host,"folio_overview") or not await click_navigation(host,"ledger_cash_overview"): return false
	var paid := host.find_child("maintenance_total",true,false) as Label
	var totals := host.find_child("ledger_totals_heading",true,false) as Label
	if not check(paid!=null and "5 VKC" in paid.text and totals!=null
		and totals.text.contains("All ledger totals" if size.y==1080 else "전체 장부 집계")
		and not visible_action("discarded_basis"),"cash totals show actual non-F3 repair expenses separately from stock losses"): return false
	if not await click_navigation(host,"ledger_stock_overview"): return false
	var held := host.find_child("held_basis",true,false) as Label
	var lost := host.find_child("discarded_basis",true,false) as Label
	if not check(held!=null and held.text.contains("Held stock" if size.y==1080 else "보유 재고") and lost!=null
		and lost.text.contains("%d VKC"%int(discard_event.basis.VKC)) and not visible_action("maintenance_total")
		and host.session.snapshot()==actual,"stock basis and exact discard loss stay separate from actual cash"): return false
	await capture("campaign_maintenance_ledger_"+str(size.y),size)
	if not await click_navigation(host,"folio_trades"): return false
	repair_row = host.find_child(repair_key,true,false) as Button
	if not check(repair_row!=null and repair_row.is_pressed() and host.session.snapshot()==actual,
		"returning from the totals restores the actual selected receipt"): return false
	if not await click_navigation(host,"close_drawer") or not await click_navigation(host,"news"): return false
	var market := host.find_child("market_notice_0",true,false) as Button
	if not check(market!=null and market.text.contains("Regional supply" if size.y==1080 else "지역 납품 공지")
		and host.session.snapshot()==actual,"actual news presents localized public supply information read-only"): return false
	await capture("campaign_market_news_"+str(size.y),size)
	return true

## The original geometry and legacy-specific routes remain above with all
## assertions. The actual title's default product gets this second witness.
func rx_trade_route(target: String,size: Vector2i,location: String) -> bool:
	var route := Play.trade_witness(target)
	if not check(not route.is_empty(),"RX: purchase and eligible shelf buyer use a real plan"): return false
	var fixture := Play.fresh(route.source)
	if not check(fixture!=null and fixture.restore(route.buy),"RX: load a real pre-purchase visit"): return false
	var prefs := TitlePreferences.defaults()
	prefs.language = "ko" if size.y==720 else "en"
	prefs.font_size = 24
	prefs.motion = false
	if not check(TitlePreferences.write(Slots.preferences_path(location),prefs)
		and ProductRepo.new(Slots.directory(location,0)).save_session(fixture,Slots.KEY).get("ok",false),"RX: save the actual seeded incoming visit"): return false
	if not await boot_title(location) or not await wait_for_shop("menu_continue"): return false
	if not check(host is RXCounterHost and host.session.snapshot()==route.buy and visible_action("rx_specimen")
		and not visible_action("visitor_papers") and not visible_action("start_bargaining"),"RX: production entry opens the new uninterrupted counter"): return false

	var opening: Dictionary = host.session.snapshot()
	var appraisal: Dictionary = host.session.alpha_view().appraisal
	var observation := "wear_detail" if appraisal.tools.any(func(tool:Dictionary)->bool: return tool.id=="wear_detail" and tool.get("surface_side","front")=="front") else "identity"
	if not await rx_press("rx_use_quote") or not await rx_press("rx_price_up"): return false
	var price := host.find_child("rx_price_input",true,false) as LineEdit
	var draft: String = price.text
	if not await rx_press("rx_specimen"): return false
	if not await rx_choose_tool(observation): return false
	if size.y==1080:
		if not await drag_between(host.find_child("rx_tool_"+observation,true,false),host.find_child("rx_specimen",true,false)): return false
	elif not await rx_apply_tool(observation): return false
	var inspected: Dictionary = host.session.snapshot()
	if not check(inspected.revision==opening.revision+1 and inspected.wallets==opening.wallets
		and inspected.ledger==opening.ledger and inspected.items==opening.items,"RX: one inspection command, no charge, movement or trade"): return false
	if not await rx_apply_tool(observation) or not await rx_press("rx_compare"): return false
	var grades := host.find_child("rx_grade_picker",true,false) as OptionButton
	if not check(host.session.snapshot()==inspected and grades!=null and grades.item_count==3
		and visible_action("rx_reference_family") and visible_action("rx_reference_sample"),"RX3: reopening an acquired fact and browsing three guide grades are read-only"): return false
	await capture("rx3_main_reference_"+target+"_"+str(size.y)+"_"+host.counter_language,size)
	if observation=="wear_detail":
		if not check(visible_action("rx_observed_sample") and host.standing_actor.is_visible_in_tree()
			and (host.find_child("rx_reference_sample",true,false) as Control).get_global_rect().end.x <
				(host.find_child("rx_observed_sample",true,false) as Control).get_global_rect().position.x
			and (host.find_child("rx_observed_sample",true,false) as Control).size.y>=190,
			"RX: independent book on the left and the same specimen in the center of the lowered counter"): return false
	if not await rx_press("rx_models_tab"): return false
	var model_index := host.find_child("rx_model_index",true,false) as OptionButton
	var public_models: PackedStringArray = host.session.public_model_index()
	if not check(model_index!=null and model_index.item_count==public_models.size()+1,
		"RX: all public definitions including missing art appear in the guide"): return false
	if not await rx_press("rx_models_tab"): return false
	var retained := host.find_child("rx_price_input",true,false) as LineEdit
	if not check(retained!=null and retained.text==draft and visible_action("rx_specimen"),"RX: guide and price preserve the same draft and physical article"): return false
	await counter_key(KEY_ESCAPE)
	if not check(not visible_action("rx_grade_picker") and visible_action("rx_evidence_"+observation)
		and host.session.snapshot()==inspected,"RX: Escape folds the guide without changing the shared observation"): return false
	if not await rx_press("rx_evidence_"+observation): return false
	var attached: Dictionary = host.session.snapshot()
	var disclosed: Dictionary = host.session.alpha_view().appraisal
	var selected_facts: Array = disclosed.cards.filter(func(card:Dictionary)->bool:return card.slot==observation and card.public_active and card.ever_disclosed and not card.selected)
	if not check(attached.revision==inspected.revision+1 and selected_facts.size()==1
		and disclosed.offers.is_empty() and disclosed.public_statements.size()==1
		and disclosed.public_statements[0].statement_kind=="fact" and disclosed.public_statements[0].slot==observation
		and attached.wallets==inspected.wallets and attached.items==inspected.items and attached.ledger==inspected.ledger,
		"RX: explicit speech publishes one observed fact without price or transfer"): return false

	if not await rx_press("rx_make_offer"): return false
	var declined: Dictionary = host.session.snapshot()
	if not check(host.session.alpha_view().appraisal.offers.back().response=="declined"
		and declined.wallets==attached.wallets and declined.items==attached.items and declined.ledger==attached.ledger
		and not visible_action("rx_settle_trade"),"RX: denied terms cannot move the article or funds"): return false
	var input := host.find_child("rx_price_input",true,false) as LineEdit
	input.text = str(maxi(int(draft)+1,int(declined.wallets.player.VKC)+1))
	input.text_changed.emit(input.text)
	if not check(visible_action("rx_funds"),"RX: an unaffordable draft shows the shop's cash constraint"): return false
	if not await rx_press("rx_make_offer"): return false
	var unaffordable: Dictionary = host.session.snapshot()
	if not check(host.session.alpha_view().appraisal.offers.back().response=="declined"
		and unaffordable.wallets==declined.wallets and unaffordable.items==declined.items and unaffordable.ledger==declined.ledger,
		"RX: an unaffordable offer cannot debit or move property"): return false
	if not await rx_press("rx_use_quote") or not await rx_press("rx_make_offer"): return false
	if not check(visible_action("rx_agreed_price") and host.session.snapshot().ledger==unaffordable.ledger,
		"RX: agreement needs an explicit settlement"): return false
	await capture("rx3_main_agreement_"+target+"_"+str(size.y),size)
	if not await rx_press("rx_settle_trade") or not await click("alpha_ack_exit","OPEN_IDLE"): return false
	var bought: Dictionary = host.session.snapshot()
	if not check(bought.items[target].owner_id=="player" and bought.items[target].inventory=="player_stock"
		and bought.ledger.size()==opening.ledger.size()+1,"RX: actual purchase of the inspected physical item"): return false

	if (not await click_navigation(host,"stockroom") or not await click_navigation(host,"stock_"+target)
		or not await click_navigation(host,"tab_storefront_grid") or not await click_navigation(host,"cell_0_0")): return false
	if not check(host.draft.result.ok and host.session.snapshot()==bought,"RX: stock placement preview has no game side effect"): return false
	await capture("rx3_main_display_preview_"+target+"_"+str(size.y),size)
	if not await click_navigation(host,"discard_draft"): return false
	if not check(host.selected==target and host.session.snapshot()==bought,"RX: placement cancellation keeps the selected item and the original grid"): return false
	if not await click_navigation(host,"tab_storefront_grid") or not await click_navigation(host,"cell_0_0") or not await click("confirm_work","OPEN_IDLE"): return false
	var displayed: Dictionary = host.session.snapshot()
	if not check(displayed.items[target].inventory=="storefront_grid" and target in displayed.alpha_shop.displayed,
		"RX: only the confirmed placement supplies the sale counter"): return false
	if not await click_navigation(host,"close_drawer"): return false
	for day: int in range(int(displayed.alpha_shop.day),int(route.sale_day)):
		if not await next_morning(): return false
	if not await serve_until(Catalog.visit_id(target,false)): return false
	if not await rx_press("rx_use_quote") or not await rx_press("rx_make_offer") or not await rx_press("rx_settle_trade"): return false
	var sold: Dictionary = host.session.snapshot()
	if not check(sold.items[target].owner_id!="player" and sold.items[target].provenance_id==bought.items[target].provenance_id
		and sold.ledger.size()==bought.ledger.size()+1 and sold.wallets.player.VKC>bought.wallets.player.VKC,
		"RX: resale uses the same acquired item and a real funded buyer"): return false
	var payout: Dictionary = sold.ledger.back()
	var accounts := DayReceipt.project(sold,int(sold.alpha_shop.day))
	if not check(accounts.merchandise_sales>=1 and accounts.cash_in.VKC>=payout.amounts.VKC
		and accounts.margin.VKC==int(payout.amounts.VKC)-int(payout.basis.VKC),
		"RX: sale margin is separate from cash flow and uses the transferred basis"): return false
	return await click("alpha_ack_exit","OPEN_IDLE")

func rx_choose_tool(slot: String) -> bool:
	var id := "rx_tool_"+slot
	for page: int in range(8):
		if visible_action(id): return true
		if not visible_action("rx_tools_next") or not await rx_press("rx_tools_next"): break
	return check(false,"RX3 physical tool is authorized and reachable on the current face: "+slot)

func rx_apply_tool(slot: String) -> bool:
	if not await rx_choose_tool(slot): return false
	var before: int = host.session.snapshot().revision
	if not await rx_press("rx_tool_"+slot): return false
	if not check(host.session.snapshot().revision==before and visible_action("rx_held_tool"),
		"Picking up a tool is local and identifies the held instrument"): return false
	return await rx_press("rx_specimen")

func rx_reveal_terms(id: String) -> bool:
	if visible_action(id): return true
	if visible_action("rx_terms_tab") and not await rx_press("rx_terms_tab"): return false
	for page: int in range(6):
		if visible_action(id): return true
		if not visible_action("rx_request_page") or not await rx_press("rx_request_page"): break
	return check(false,"RX3 actual request action is reachable: "+id)

func rx_press(id: String) -> bool:
	await reveal_action(id)
	return await click_navigation(host,id)

func run() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size()!=3 or not TEST_SIZES.has(args[1]) or (args[2]!="menu" and not TARGETS.has(args[2])) or DirAccess.make_dir_recursive_absolute(args[0])!=OK:
		quit(2)
		return
	out = args[0]
	var resolution: Vector2i = TEST_SIZES[args[1]]
	var location := "user://zt_rebuild/integrated_native_%s_%s_%d"%[args[1],args[2],Time.get_ticks_usec()]
	if await configure_native_window(resolution):
		var passed := false
		if args[2]=="menu":
			passed = await menu_route(resolution,location)
		else:
			passed = await product_route(TARGETS[args[2]],resolution,location)
			if passed:
				await release_host()
				passed = await rx_trade_route(TARGETS[args[2]],resolution,location+"_rx")
		check(passed,"complete native product route "+args[1]+"/"+args[2])
	if is_instance_valid(title) and title==current_scene:
		title.get("_sound").shutdown_audio()
		await create_timer(0.25).timeout
		title.queue_free()
		await frames()
	await release_host()
	print("B3_CAMPAIGN_PRODUCT_WINDOW: ",checks," checks, ",failures," failures")
	Node.print_orphan_nodes()
	call_deferred("quit",0 if checks>0 and failures==0 else 1)
