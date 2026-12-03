extends "res://src/presentation/alpha_b1_host.gd"
## Inherit only the B3 session/save transport and contextual document actions.
const CounterView = preload("res://src/presentation/b3_counter_view.gd")
const RX3Layout = preload("res://src/presentation/b3_rx3_layout.gd")
const PaperProp = preload("res://src/presentation/b3_paper_prop.gd")
const COUNTER_WOOD := "res://assets/art/shop_r2_candidate/counter.png"
const APPRAISAL_MAT := Rect2(313,120,477,451)
const FULL_APPRAISAL_MAT := Rect2(313,120,936,451)
const APPRAISAL_BOOK := Rect2(802,51,463,600)
const OVERHEAD_LENS := Rect2(44,103,238,238)
const OVERHEAD_TOOLS := [Rect2(35,443,255,58),Rect2(35,506,255,58),Rect2(35,569,255,58)]
const COUNTER_PRICE := Rect2(789,536,453,172)
const FRONT_NEWS := Rect2(280,429,127,78)
const EVIDENCE_TRAY := Rect2(32,559,411,44)
const CUSTOMER_EXIT_ACTION := Rect2(505,653,258,44)
const DeskProp = preload("res://src/presentation/b3_desk_prop.gd")
const COPY_PATH = "res://data/alpha_b3/w19_desk_ko.json"
var desk_copy: Dictionary
var phone_contact := ""
var phone_view: PhoneDesk
var dock_slots: Array = []
var book_choice := false
var index_group := -1
var index_page := 0
const Art = preload("res://src/presentation/native_v23_art.gd")
const R2Art = preload("res://src/presentation/b3_r2_preview_art.gd")
@export var r2_review_mode: bool = false
@export var overhead_table_art: Texture2D
@export var counter_portraits: Dictionary = {}
var r2_layers: Dictionary = {}
var r2_phone_art: Texture2D
var r2_room_active: bool = false
const R2Controls = preload("res://src/presentation/b3_r2_counter_controls.gd")
const R2Book = preload("res://src/presentation/b3_r2_reference_desk.gd")
const AttachmentPocket = preload("res://src/presentation/b3_attachment_pocket.gd")
var r2_controls := R2Controls.new()
var workspaces := R2Controls.new()
const ReadingSheet = preload("res://src/presentation/b3_reading_sheet.gd")
const ProductDocuments = preload("res://src/presentation/b3_product_documents.gd")
const PhoneDesk = preload("res://src/presentation/b3_phone_desk.gd")
const StockObjects = preload("res://src/domain/object_schema.gd")
var workspace_offsets: Dictionary = {}
var inventory_drop: Dictionary = {}
var inventory_drag_preview: Control
var inventory_drag_selection := ""
var inventory_drag_turn := false
var stock_pending: Dictionary = {}
var settings_return := ""
var hover_ticket := ""
const WorkTray = preload("res://src/presentation/b3_work_tray.gd")
const PlacementMark = preload("res://src/presentation/b3_placement_mark.gd")
var inventory_art_crops: Dictionary = {}
const WeekPawn = preload("res://src/domain/alpha_b3_week_pawn.gd")
var r2_book: R2Book
var r2_book_content_key := ""
var r2_drag_source: Button
const KnownEstimate = preload("res://src/domain/known_estimate.gd")
const CardPrice = preload("res://src/domain/b3_card_price.gd")
const RatioQuote = preload("res://src/presentation/b3_ratio_offer.gd")
const RatioControl = preload("res://src/presentation/b3_ratio_offer_control.gd")
const CounterSubtitle = preload("res://src/presentation/b3_counter_subtitle.gd")
enum CounterStep { PRESENTED, APPRAISAL, NEGOTIATION }
var counter_step := CounterStep.PRESENTED
var appraisal_return := CounterStep.PRESENTED
var market_leaf := false
var terms_page := 0
var counter_reply := ""
var counter_language := "ko"
const CounterDialogue = preload("res://src/presentation/b3_counter_dialogue.gd")
const CampaignMarket = preload("res://src/domain/b3_f2_market.gd")
const CampaignCatalog = preload("res://src/domain/b3_integrated_catalog.gd")
const SurfaceVisuals = preload("res://src/presentation/surface_visuals.gd")
const SurfaceLeaf = preload("res://src/presentation/b3_surface_leaf.gd")
const INTRO_FILE = "res://data/alpha_b3/spatial_intro_ko.json"
const INTRO_EN_FILE = "res://data/alpha_b3/spatial_intro_en.json"
const BEATS = ["port","ledger","clinic","shutter","counter"]
const CommitFeedback = preload("res://src/presentation/commit_feedback.gd")
var sound: CommitFeedback
var stage: Control
var shop_world: Control
var scenery: Control
var counter_view: CounterView
var interaction: Control
var feedback: Control
var mounting: Control
var room_key := ""
var drag_origin: Button
const SpecimenSurface = preload("res://src/presentation/b3_specimen_surface.gd")
var counter_item: SpecimenSurface
var standing_actor: TextureRect
var offer_editor: RatioControl
var editor_used := false
var offer_basis: Dictionary = {}
var offer_ratio: int = 1000
var provisional_amount: int = 1
var captions: Dictionary
var intro_shutter_seen := false
var intro_scroll_offset := 0
var intro_step_index := 0
var drawer := ""
var zoom := false
var reverse := false
var chosen_tool := ""
var selected := ""
var storage := "player_stock"
var rx3_choose_cell := false
var _work_pick: Dictionary = {}
var rotated := false
var hand_page := 0
var tool_page := 0
var last_visit := ""
var reduce_motion := false
var motion_subjects: Dictionary = {}
const COMMITTED_CUES := {
	"alpha_open":"door", "alpha_next_customer":"door", "alpha_prepare_day":"door",
	"alpha_ack_entry":"placement", "alpha_trade":"placement", "alpha_display":"placement",
	"alpha_withdraw_display":"placement", "spatial_move":"placement",
	"alpha_ack_exit":"departure",
	"alpha_inspect":"observation",
	"alpha_close":"closing", "alpha_settle":"closing", "alpha_next_day":"closing",
	"alpha_contract_decline":"cancel", "alpha_service_decline":"cancel", "alpha_commission_decline":"cancel",
	"alpha_commission_cancel":"cancel",
	"spatial_attach":"component", "spatial_detach":"component",
	"alpha_service_repair":"service", "spatial_restore_item":"service",
	"alpha_reprice_display":"paper", "alpha_exchange_contact":"paper", "alpha_contract_accept":"paper",
	"alpha_contract_pay":"paper", "alpha_contract_extend":"paper", "alpha_commission_accept":"paper",
	"alpha_commission_reserve":"paper", "alpha_commission_deliver":"paper", "alpha_service_accept":"paper",
	"alpha_service_deliver":"paper", "alpha_service_return_unpaid":"paper", "alpha_fx_trade":"paper",
	"alpha_salvage_dispatch":"paper", "alpha_salvage_cancel":"paper", "week_pledge":"paper",
	"week_redeem":"paper", "week_extend":"paper", "spatial_discard":"paper",
	"alpha_composite_consent":"paper", "alpha_card_toggle":"paper", "alpha_price_offer":"paper",
	"alpha_hypothesis":"paper", "alpha_statement_retract":"paper", "alpha_statement_reaffirm":"paper",
	"alpha_claim_challenge":"paper", "alpha_statement_speak":"paper", "alpha_rx2_accept_counter":"paper", "alpha_rx2_select_item":"paper",
}
const CASH_COMMANDS := ["alpha_trade","alpha_service_deliver","alpha_commission_deliver","alpha_contract_pay",
	"alpha_fx_trade","week_pledge","week_redeem","alpha_salvage_dispatch","alpha_salvage_cancel"]
var last_motion_event := ""
var feedback_revision := -1
var feedback_copy := ""
var pending_save := false
var _leaving_title := false
var hint := ""
var draft: Dictionary = {}
var papers_open := false
var receipt_id := ""
var compact_layout := false
var drawer_scroll := 0
var placement_hint: Label
var hover_ghost: Control
var reading_scale := 100
var reference_model := ""
var private_model := ""
var appraisal_context := ""
var lens_open := false
var surface_slot := ""
var reference_material := "metal"
var reference_variant := 0
var book_tab := 0
var previous_book_scroll := 0
var layout_after_drag := false
var pending_counter_drop: Dictionary = {}
var tag_draft: Dictionary = {}

func _actor_label(actor_id: String) -> String:
	if actor_id=="player": return _text("spatial.shop")
	var key := "alpha.named."+actor_id
	return _text(key) if _strings.has(key) else _text("spatial.visitor")

func _slot() -> String:
	return "spatial_week_v1"

func _week_source(seed_value: int) -> Dictionary:
	return preload("res://src/content/b3_spatial_week_seed.gd").content(seed_value)

func _product_art() -> Dictionary:
	return {}

func _article_texture(model: String, role: String, item: String = "", rear: bool = false) -> Texture2D:
	return Art.ITEMS.model_texture(model,role,item,rear)

func _visitor_texture(actor: String) -> Texture2D:
	return counter_portraits.get(actor) as Texture2D

# Allocate only for the final ready script, not during inherited scene construction.
# F5 calls this before applying preferences; legacy hosts call it directly in _ready.
func _ensure_feedback() -> void:
	if not is_instance_valid(sound):
		sound = CommitFeedback.new()

func _ready() -> void:
	_ensure_feedback()
	if r2_review_mode:
		var pixel_art := _product_art()
		if not pixel_art.is_empty():
			r2_layers = {
				"rear":pixel_art.REAR,"counter":pixel_art.COUNTER,
				"book_closed":pixel_art.GUIDE,"lens":pixel_art.LENS,
			}
			r2_phone_art = pixel_art.PHONE
		else:
			r2_layers = R2Art.load_layers()
			var phone_path := "res://assets/art/shop_r2_candidate/phone.png"
			if not r2_layers.is_empty() and ResourceLoader.exists(phone_path,"Texture2D"):
				r2_phone_art = load(phone_path) as Texture2D
	desk_copy = JSON.parse_string(FileAccess.get_file_as_string(COPY_PATH))
	if save_directory_override.is_empty():
		save_directory_override = "user://zt_rebuild/r2_art_review" if r2_review_mode else "user://zt_rebuild/spatial_week"
	var continuing := FileAccess.file_exists(save_directory_override.path_join(_slot()+".a.json")) or FileAccess.file_exists(save_directory_override.path_join(_slot()+".b.json"))
	captions = _intro_captions()
	resized.connect(_viewport_changed)
	super._ready()
	if theme!=null: theme.merge_with(preload("res://src/presentation/b3_shop_theme.tres"))
	add_child(sound)
	sound.set_motion(not reduce_motion)
	if session != null:
		sound.prime(int(session.snapshot().revision))
		# Resume the current ambient mix; loading never emits a transaction cue.
		sound.set_phase("workshop" if session.alpha_view().get("phase","")=="EVENING_WORK" else "shop")
	if continuing and not _blocked and (launch_intent!="load" or int(session.snapshot().revision)>0):
		_intro = false
		refresh()

func _viewport_changed() -> void:
	if not is_inside_tree(): return
	var compact := size.x < size.y * 1.5
	if get_viewport().gui_is_dragging():
		layout_after_drag = compact != compact_layout
		_scale_stage()
		return
	if compact != compact_layout and is_instance_valid(stage):
		compact_layout = compact
		refresh()
	else:
		compact_layout = compact
		_scale_stage()

func _notification(what: int) -> void:
	if what==NOTIFICATION_WM_GO_BACK_REQUEST and _human_playtest_ux():
		_mobile_back.call_deferred()
		return
	if what==NOTIFICATION_DRAG_END and not inventory_drop.is_empty():
		_flush_inventory_drop.call_deferred()
	if what==NOTIFICATION_DRAG_END and drawer=="stock":
		_clear_hover()
	if what==NOTIFICATION_DRAG_END and r2_review_mode and is_instance_valid(drag_origin):
		inventory_drag_preview = null
		if not get_viewport().gui_is_drag_successful():
			if selected==inventory_drag_selection and rotated!=inventory_drag_turn:
				refresh.call_deferred()
			selected = inventory_drag_selection
			rotated = inventory_drag_turn
			_clear_hover()
	if what==NOTIFICATION_DRAG_END and is_instance_valid(r2_drag_source):
		r2_drag_source.self_modulate = Color.WHITE
		r2_drag_source = null
	if what==NOTIFICATION_DRAG_END and not pending_counter_drop.is_empty():
		_flush_counter_drop.call_deferred()
	if what==NOTIFICATION_DRAG_END and is_instance_valid(drag_origin):
		drag_origin.self_modulate = Color.WHITE
		drag_origin = null
	if what==NOTIFICATION_DRAG_END and layout_after_drag:
		layout_after_drag = false
		_viewport_changed.call_deferred()

func _scale_stage() -> void:
	if is_instance_valid(stage):
		var available := Rect2(Vector2.ZERO,size) if _product_art().is_empty() else RX3Layout.safe_content(self)
		var design := RX3Layout.STAGE
		var factor := minf(available.size.x/design.x,available.size.y/design.y)
		stage.scale = Vector2.ONE*factor
		stage.position = available.get_center()-design*factor*0.5

func place(node: Control, x: float,y: float,w: float,h: float) -> void:
	mounting.add_child(node)
	node.position = Vector2(x,y)
	node.size = Vector2(w,h)

func pic(tex: Texture2D,x: float,y: float,w: float,h: float,fill: bool=false) -> TextureRect:
	var node := TextureRect.new()
	node.texture = tex
	node.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	node.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	node.stretch_mode = TextureRect.STRETCH_SCALE if fill else TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	node.mouse_filter = Control.MOUSE_FILTER_IGNORE
	place(node,x,y,w,h)
	return node

func paper(x: float,y: float,w: float,h: float,tint: Color=Color("#242322ed")) -> ColorRect:
	var node := ColorRect.new()
	node.color = tint
	place(node,x,y,w,h)
	return node

func words(value: String,x: float,y: float,w: float,h: float,points: int=20) -> Label:
	var label := Label.new()
	label.text = value
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.add_theme_font_size_override("font_size",roundi(float(points)*reading_scale/100.0))
	label.add_theme_constant_override("outline_size",4)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	place(label,x,y,w,h)
	return label

func action(id: String,caption: String,x: float,y: float,w: float,h: float,callback: Callable) -> Button:
	var button := Button.new()
	button.name = id
	button.text = caption
	button.add_theme_font_size_override("font_size",roundi(16.0*reading_scale/100.0))
	button.pressed.connect(func()->void:
		if button.is_inside_tree() and not _leaving_title: callback.call())
	place(button,x,y,w,h)
	return button

func command_button(kind: String,caption: String,x: float,y: float,w: float,payload: Dictionary={}) -> Button:
	if r2_review_mode and not _intro:
		return _workspace_action(kind,caption,Rect2(x,y,w,44),func()->void:_submit(kind,payload))
	return action(kind,caption,x,y,w,42,func()->void: _submit(kind,payload))

func open_drawer(which: String) -> void:
	var previous_drawer := drawer
	if drawer=="stock":
		_clear_hover()
		rx3_choose_cell = false
		_work_pick.clear()
		stock_pending = draft
	if which=="settings":
		settings_return = drawer if drawer in ["stock","item_history","ledger","news","phone"] else ""
	if drawer=="notes": previous_book_scroll = drawer_scroll
	elif r2_review_mode: workspace_offsets[drawer] = drawer_scroll
	drawer_scroll = previous_book_scroll if which=="notes" else int(workspace_offsets.get(which,0))
	draft = stock_pending if which=="stock" else {}
	if which=="stock":
		stock_pending = {}
		if not draft.is_empty() and draft.result.get("ok",false) and draft.result.revision!=session.snapshot().revision:
			draft.result = session.spatial_action_preview(draft.kind,draft.payload)
	drawer = which
	if which=="notes" and counter_step==CounterStep.APPRAISAL and not book_choice: book_tab = 1
	hint = ""
	refresh()
	if which!=previous_drawer and which in ["notes","ledger","item_history","news"]:
		sound.local_page()
		if which=="notes": _slide(_motion_subject("book"),Vector2(8,0),0.18)

func _layer(parent: Control) -> Control:
	var layer := Control.new()
	layer.size = Vector2(1280,720)
	layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(layer)
	return layer

func _clear_layer(layer: Control) -> void:
	for node in layer.get_children():
		layer.remove_child(node)
		node.queue_free()

func _room(index: int,npc: bool) -> void:
	var actor: String = str(session.alpha_view().active.get("actor_id","")) if npc else ""
	var pixel_art := _product_art()
	var use_r2: bool = r2_review_mode and not r2_layers.is_empty() and (not _intro or not pixel_art.is_empty()) and index in [1,5]
	var phase := "" if _intro else str(session.alpha_view().phase)
	var light_phase := phase if phase in ["DAY_PREP","CLOSE_SETTLE","EVENING_WORK","NEXT_DAY","COMPLETE"] else "open"
	var key := str([_intro,index,last_visit,npc,reduce_motion,use_r2,light_phase])
	r2_room_active = use_r2
	if key == room_key:
		if is_instance_valid(standing_actor): motion_subjects["actor"] = standing_actor
		return
	room_key = key
	_clear_layer(scenery)
	standing_actor = null
	mounting = scenery
	if use_r2:
		var rear := pic(r2_layers.rear,0,0,1280,720,true)
		rear.name = "r2_rear"
		if not pixel_art.is_empty():
			rear.name = "rx3_shop_rear"
			var ambient := ShaderMaterial.new()
			ambient.shader = preload("res://src/presentation/rx31_shop_ambient.gdshader")
			ambient.set_shader_parameter("after_hours",index==5 or light_phase in ["CLOSE_SETTLE","COMPLETE"])
			rear.material = ambient
		elif index==5: rear.modulate = Color("#8e9ab3")
	else:
		pic(Art.WINDOWS[index],0,0,1280,720,true)
		pic(Art.ROOM,0,0,1280,720,true)
	if not _intro and light_phase in ["DAY_PREP","CLOSE_SETTLE","NEXT_DAY","COMPLETE"]:
		var quiet_light := paper(0,0,1280,410,Color("#1b25352b") if light_phase in ["DAY_PREP","NEXT_DAY"] else Color("#2d241c24"))
		quiet_light.name = "shift_light"
		quiet_light.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if npc:
		var portrait: TextureRect
		var portrait_art := _visitor_texture(actor)
		if use_r2 and pixel_art.is_empty() and actor=="G01": portrait_art = r2_layers.visitor
		if portrait_art==null and pixel_art.is_empty(): portrait_art = Art.customer_texture(actor)
		if not pixel_art.is_empty():
			var bounds: Rect2 = pixel_art.PORTRAIT_BOX
			portrait = pic(portrait_art,bounds.position.x,bounds.position.y,bounds.size.x,bounds.size.y)
			portrait.name = "rx3_visitor"
		elif use_r2:
			portrait = pic(portrait_art,470,112,340,314,true)
			portrait.name = "r2_visitor"
		else:
			portrait = pic(portrait_art,525,70,260,395)
		standing_actor = portrait
		motion_subjects["actor"] = portrait
		if not reduce_motion:
			portrait.pivot_offset = Vector2(portrait.size.x*0.5,portrait.size.y)
			var breath := portrait.create_tween().set_loops().set_trans(Tween.TRANS_SINE)
			breath.tween_property(portrait,"scale:y",1.004,1.65)
			breath.tween_property(portrait,"scale:y",1.0,1.65)
	if use_r2:
		var counter := pic(r2_layers.counter,0,0,1280,720,true)
		counter.name = "r2_counter"
		if not pixel_art.is_empty(): counter.name = "rx3_shop_counter"
		if index==5: counter.modulate = Color("#d2bb9d")
	else:
		pic(Art.COUNTER,0,0,1280,720,true)
		pic(Art.AMBER,0,0,1280,720,true)
		pic(Art.LAMP,0,0,1280,720,true)
	mounting = interaction

func _intro_captions() -> Dictionary:
	var base: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(INTRO_FILE))
	if counter_language!="en" or not FileAccess.file_exists(INTRO_EN_FILE): return base
	var translated: Variant = JSON.parse_string(FileAccess.get_file_as_string(INTRO_EN_FILE))
	if not translated is Dictionary: return base
	for key: String in BEATS:
		var beat: Variant = translated.get(key)
		if beat is Array and beat.size()==2 and beat[0] is String and beat[1] is String and not beat[0].is_empty() and not beat[1].is_empty():
			base[key] = beat
	for key: String in ["g01","reply"]:
		var line: Variant = translated.get(key)
		if line is String and not line.is_empty(): base[key] = line
	# Never carry Korean staged dialogue into a translated page on validation failure.
	if _valid_intro_stages(translated.get("stages")):
		base["stages"] = translated.stages
	else:
		base.erase("stages")
	return base

func _staged_intro_enabled() -> bool:
	# Legacy F5 reference profiles keep the historical five-page witness.
	return false

func _valid_intro_stages(stages: Variant) -> bool:
	if not stages is Dictionary or stages.size()!=BEATS.size(): return false
	for key: String in BEATS:
		var rows: Variant = stages.get(key)
		if not rows is Array or rows.is_empty() or rows.size()>8: return false
		for row: Variant in rows:
			if not row is Dictionary or row.size()!=3: return false
			if row.get("speaker","") not in ["narrator","news","record","sister","ian","thought","sora","alexei"]: return false
			for field: String in ["name","text"]:
				var value: Variant = row.get(field)
				if not value is String or value.strip_edges().is_empty() or value.length()>256: return false
	return true

func _intro_sequence() -> Array:
	if not _staged_intro_enabled(): return []
	var stages: Variant = captions.get("stages",{})
	if not _valid_intro_stages(stages): return []
	return stages[BEATS[_intro_page]]

func intro_next() -> void:
	var sequence := _intro_sequence()
	if intro_step_index+1<sequence.size():
		intro_step_index += 1
	elif _intro_page == BEATS.size()-1:
		intro_skip()
		return
	else:
		_intro_page += 1
		intro_step_index = 0
	intro_scroll_offset = 0
	sound.local_page()
	refresh()

func _intro_scene() -> void:
	var pixel_art := _product_art()
	if not pixel_art.is_empty() and _intro_page<3:
		var beats: Array[Texture2D] = [pixel_art.HARBOR,pixel_art.INTRO_LEDGER,pixel_art.CLINIC]
		pic(beats[_intro_page],0,0,1280,720,true).name = "rx3_intro_plate"
	elif not pixel_art.is_empty():
		_room(1,false)
		if _intro_page==4:
			var marcus := _visitor_texture("marcus")
			if marcus!=null: pic(marcus,517,52,246,282).name = "rx31_intro_supplier"
			pic(pixel_art.PAPER,772,249,158,79).name = "rx3_intro_counter_receipt"
	else:
		_legacy_intro_plate()
	if _intro_page==3 and not intro_shutter_seen:
		intro_shutter_seen = true
		if not reduce_motion:
			var shutter := paper(0,0,1280,410,Color("#24292c"))
			shutter.mouse_filter = Control.MOUSE_FILTER_IGNORE
			var lift := shutter.create_tween()
			lift.tween_property(shutter,"position:y",-420,0.65)
			lift.tween_callback(shutter.queue_free)
	var sequence := _intro_sequence()
	var staged := not sequence.is_empty()
	var line: Dictionary = sequence[intro_step_index] if staged else {}
	if _intro_page in [1,2]: _intro_insert(_intro_page==1)
	if staged:
		# Only actual adopted portraits can be used; never substitute a different actor.
		var portrait := _visitor_texture(str(line.speaker)) if pixel_art.is_empty() or str(line.speaker)=="ian" else null
		if portrait!=null:
			pic(portrait,946,45,310,280).name = "intro_actor"
		if _intro_page==3 and intro_step_index>0:
			if r2_phone_art!=null:
				pic(r2_phone_art,504,155,272,168).name = "intro_phone"
			else:
				_prop(interaction,"phone",Rect2(504,155,272,168)).name = "intro_phone"
	var beat: Array = captions[BEATS[_intro_page]]
	var panel_top := 337 # Preserve the validated full-utterance reading area.
	var frame := paper(56,panel_top,1168,697-panel_top,Color("#202725f1") if not pixel_art.is_empty() else Color("#1c1b18f2"))
	frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var rule := paper(82,panel_top+14,1116,2,Color("#a38660"))
	rule.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var scroll := ScrollContainer.new()
	scroll.name = "intro_reading"
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.follow_focus = true
	scroll.focus_mode = Control.FOCUS_ALL
	place(scroll,90,panel_top+28,1095,599-(panel_top+28))
	scroll.set_deferred("scroll_vertical",intro_scroll_offset)
	scroll.get_v_scroll_bar().value_changed.connect(func(value:float)->void:
		if scroll.is_inside_tree(): intro_scroll_offset = roundi(value))
	var page := VBoxContainer.new()
	page.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	page.add_theme_constant_override("separation",8)
	scroll.add_child(page)
	var heading := _board_line(page,"intro_heading",str(beat[0]),true)
	heading.add_theme_font_size_override("font_size",roundi((17.0 if staged else 28.0)*reading_scale/100.0))
	heading.add_theme_color_override("font_color",Color("#eddbba"))
	if staged:
		var speaker := _board_line(page,"intro_speaker",str(line.name),true)
		speaker.set_meta("speaker_id",str(line.speaker))
		speaker.add_theme_font_size_override("font_size",roundi(20.0*reading_scale/100.0))
		speaker.add_theme_color_override("font_color",Color("#e9b97f"))
	var body := _board_line(page,"intro_body",str(line.text) if staged else str(beat[1]))
	body.add_theme_font_size_override("font_size",roundi(18.0*reading_scale/100.0))
	body.add_theme_constant_override("line_spacing",5)
	body.add_theme_color_override("font_color",Color("#efebe2"))
	var motion := _counter_copy("동작 · 줄임","Motion · Reduced") if reduce_motion else _counter_copy("동작 · 켜짐","Motion · On")
	var mute := _counter_copy("소리 · 꺼짐","Sound · Off") if not sound.sound_enabled else _counter_copy("소리 · 켜짐","Sound · On")
	_intro_action("intro_motion",motion,Rect2(90,626,221,48),_toggle_counter_motion)
	_intro_action("intro_mute",mute,Rect2(321,626,199,48),_toggle_counter_sound)
	_intro_action("intro_skip",_counter_copy("건너뛰기","Skip intro"),Rect2(778,626,183,48),intro_skip)
	if staged:
		var progress := words("%d/5 · %d/%d"%[_intro_page+1,intro_step_index+1,sequence.size()],536,632,222,38,13)
		progress.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var next := _counter_copy("개점 준비","Prepare to open") if _intro_page==BEATS.size()-1 and intro_step_index+1>=sequence.size() else _counter_copy("다음","Next")
	_intro_action("intro_next",next,Rect2(974,626,211,48),intro_next,true)

func _legacy_intro_plate() -> void:
	match _intro_page:
		0:
			var street := preload("res://src/presentation/menu_street.gd").new()
			street.animated = not reduce_motion
			place(street,0,0,1280,720)
		1: pic(Art.OFFICE_ROOM,0,0,1280,720,true)
		2:
			pic(Art.OFFICE_ROOM,0,0,1280,720,true)
			pic(Art.OFFICE_FOREGROUND,0,0,1280,720,true)
			pic(Art.OFFICE_LAMP,0,0,1280,720,true)
		_: _room(0,false)

func _intro_insert(ledger: bool) -> void:
	# Paper inscriptions are short authored lines, not the scrolling narration.
	# Configure non-wrapping labels before sizing; the generic wrapped label
	# can acquire an oversized minimum height while its initial width is zero.
	var sheet := _desk_paper("file" if ledger else "intake",Rect2(135,54,810,264))
	var title := _counter_copy("크라벤스크   /   중고상점 영업부","Kravensk   /   Secondhand Shop Ledger") if ledger else _counter_copy("크라벤스크   /   진료 기록","Kravensk   /   Medical Record")
	var inscription := _counter_copy("7.26   재고 0   /   미결 정리\n7.28   이송 승인 취소","July 26   Stock: 0\nOutstanding contracts closed out\nJuly 28   Transfer approval revoked") if ledger else _counter_copy("10.31   알렉세이 바린 · 38세\nRAD-1   1회분","October 31   Alexei Barin · age 38\nRAD-1   One dose")
	if _staged_intro_enabled() and ledger and intro_step_index==0:
		inscription = _counter_copy("7.26   재고 0   /   미결 정리","July 26   Stock: 0\nOutstanding contracts closed out")
	elif _staged_intro_enabled() and ledger and intro_step_index==1:
		inscription = _counter_copy("7.28   이송 승인 취소","July 28   Transfer approval revoked")
	_intro_paper_label(sheet,"intro_insert_title",title,Rect2(34,17,735,64),18)
	_intro_paper_label(sheet,"intro_insert_body",inscription,Rect2(34,86,735,153),16)

func _intro_paper_label(sheet: Control,id: String,value: String,rect: Rect2,points: int) -> void:
	var label := Label.new()
	label.name = id
	label.text = value
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.autowrap_mode = TextServer.AUTOWRAP_OFF
	label.add_theme_constant_override("outline_size",0)
	label.add_theme_color_override("font_color",PaperProp.INK)
	label.add_theme_font_size_override("font_size",roundi(float(points)*reading_scale/100.0))
	sheet.add_child(label)
	label.position = rect.position
	label.size = rect.size

func _intro_action(id: String,caption: String,rect: Rect2,activate: Callable,primary: bool=false) -> void:
	var button := action(id,caption,rect.position.x,rect.position.y,rect.size.x,rect.size.y,activate)
	_paper_face(button,primary)
	button.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART

func refresh() -> void:
	var focused := get_viewport().gui_get_focus_owner()
	var field := str(focused.name) if focused else ""
	var editor := focused as LineEdit
	var caret := editor.caret_column if editor else 0
	var preserve_button := focused is BaseButton and not field.begins_with("@")
	var context := appraisal_context
	var stock_id := selected
	var workspace := drawer
	editor_used = false
	r2_controls.begin()
	workspaces.begin()
	_rebuild_stage()
	r2_controls.finish()
	workspaces.finish()
	if is_instance_valid(offer_editor): offer_editor.visible = editor_used
	if context!=appraisal_context or stock_id!=selected or workspace!=drawer or field.is_empty(): return
	if field=="Amount":
		var replacement := stage.find_child(field,true,false) as LineEdit
		if replacement and replacement.is_visible_in_tree() and not replacement.has_focus():
			replacement.grab_focus()
			replacement.caret_column = mini(caret,replacement.text.length())
	elif preserve_button and get_viewport().gui_get_focus_owner()==null and (r2_review_mode or drawer=="notes" or _intro):
		var replacement := stage.find_child(field,true,false) as BaseButton
		if replacement and replacement.is_visible_in_tree() and not replacement.disabled and replacement.focus_mode!=Control.FOCUS_NONE:
			replacement.grab_focus()

func _rebuild_stage() -> void:
	motion_subjects.clear()
	if not is_instance_valid(stage):
		stage = Control.new()
		stage.size = Vector2(1280,720)
		stage.clip_contents = true
		add_child(stage)
		shop_world = _layer(stage)
		scenery = _layer(shop_world)
		counter_view = CounterView.new()
		counter_view.front = scenery
		# The actual specimen workspace supplies the fitted mat, not a second backing pad.
		counter_view.draw_legacy_pad = false
		counter_view.overhead_wood = overhead_table_art
		counter_view.wood = r2_layers.get("counter")
		if counter_view.wood==null and ResourceLoader.exists(COUNTER_WOOD,"Texture2D"):
			counter_view.wood = load(COUNTER_WOOD) as Texture2D
		shop_world.add_child(counter_view)
		counter_view.size = stage.size
		counter_view.hide()
		interaction = _layer(stage)
		feedback = _layer(stage)
	counter_view.clear_carry()
	for child in interaction.get_children():
		if child != offer_editor and child != counter_item and not child.has_meta("r2_desk_control"):
			interaction.remove_child(child)
			child.queue_free()
	if is_instance_valid(counter_item): counter_item.hide()
	mounting = interaction
	var same_shop := drawer in ["","notes","phone"] or (r2_review_mode and drawer in ["ledger","news","stock","item_history"])
	shop_world.visible = not _blocked and session != null and ((_intro and _intro_page>=3) or (not _intro and same_shop))
	shop_world.process_mode = Node.PROCESS_MODE_INHERIT if shop_world.visible else Node.PROCESS_MODE_DISABLED
	if _blocked or reduce_motion or not drawer.is_empty(): _clear_layer(feedback)
	_scale_stage()
	if _blocked or session == null:
		var message := _message
		if pending_save:
			message = _counter_copy("현재 작업은 처리됐지만 저장에 실패했습니다. 저장만 다시 시도할 수 있습니다.","The action was applied, but the save failed. You can retry saving it.")
		words(message,70,320,1120,90)
		if pending_save: action("retry_save",_counter_copy("현재 상태 저장 다시 시도","Retry saving"),70,438,380,48,_retry_save)
		action("leave_blocked",_counter_copy("제목으로","Back to title"),480,438,190,48,_return_to_title)
		return
	if _intro:
		_intro_scene()
		return
	var v: Dictionary = session.alpha_view()
	var visit: String = str(v.active.get("id",""))
	var context := visit + "/" + str(v.appraisal.get("item_id","")) + "/" + str(v.appraisal.get("we_buy","")) + "/" + str(v.appraisal.get("offer_currency",""))
	if context != appraisal_context:
		r2_controls.scope(context)
		counter_step = CounterStep.PRESENTED if v.appraisal.get("offers",[]).is_empty() else CounterStep.NEGOTIATION
		appraisal_return = CounterStep.PRESENTED
		market_leaf = false
		terms_page = 0
		counter_reply = ""
		papers_open = false
		r2_book_content_key = ""
		appraisal_context = context
		offer_basis.clear()
		offer_ratio = 1000
		provisional_amount = 1
		dock_slots.clear()
		book_choice = false
		index_group = -1
		index_page = 0
		lens_open = false
		surface_slot = ""
		previous_book_scroll = 0
		book_tab = 0
		reference_material = "metal"
		reference_variant = 0
		if drawer == "notes": drawer = ""
		if visit == last_visit:
			private_model = ""
			reference_model = ""
			chosen_tool = ""
			hand_page = 0
			reverse = false
			zoom = false
	if visit != last_visit:
		draft.clear()
		papers_open = false
		reference_model = ""
		private_model = ""
		tool_page = 0
		last_visit = visit
		zoom = false
		reverse = false
		chosen_tool = ""
		hand_page = 0
		hint = ""
	if not v.appraisal.get("accepted",{}).is_empty():
		counter_step = CounterStep.NEGOTIATION
		zoom = false
		papers_open = false
		if drawer=="notes": drawer = ""
	_room(5 if v.phase == "EVENING_WORK" else 1,not v.active.is_empty())
	if r2_review_mode and r2_layers.is_empty() and not zoom: words("R2 검토 자산 누락 · 기존 화면",660,64,490,36,15)
	var overhead: bool = v.phase=="CUSTOMER_ACTIVE" and counter_step==CounterStep.APPRAISAL
	if is_instance_valid(standing_actor): standing_actor.visible = not overhead
	counter_view.aim(overhead,reduce_motion)
	if overhead:
		paper(16,6,450,39,Color("#1a171399")).mouse_filter = Control.MOUSE_FILTER_IGNORE
	var cash: Dictionary = session.snapshot().wallets.player
	if r2_review_mode:
		_shift_heading(v,cash)
	else:
		words(_text("spatial.cash") % [v.day,cash.VKC,cash.USD],30,12,660,38)
	action("preferences",_counter_copy("설정","Settings"),1142,10,110,44,func()->void: open_drawer("settings")).flat = true
	if _message.is_empty() and session.snapshot().revision==feedback_revision: _show_committed_caption()
	if drawer.is_empty() and not zoom:
		var due: PackedStringArray = []
		for contract: Dictionary in v.contracts.values():
			if contract.get("status")=="accepted" and int(contract.due_day)<=int(v.day)+1: due.append("D"+str(contract.due_day))
		if v.phase=="OPEN_IDLE": words(_counter_copy("남은 방문 %d","Visits left %d")%v.remaining,553,12,160,38,17)
		if not due.is_empty(): words(_counter_copy("계약 기한 ","Contracts due ")+", ".join(due),931,12,223,38,17)
	if drawer=="notes" and (v.appraisal.is_empty() or v.phase!="CUSTOMER_ACTIVE" or counter_step==CounterStep.PRESENTED): drawer = ""
	if drawer=="phone" and v.phase!="EVENING_WORK": drawer = ""
	if not drawer.is_empty():
		_drawer(v)
		return
	if not _message.is_empty() or not hint.is_empty():
		if overhead:
			_surface_caption_label(_visible_notice(),Rect2(505,574,283,59),"appraisal_notice")
		elif v.phase=="CUSTOMER_ACTIVE" and not v.appraisal.is_empty():
			if _product_art().is_empty():
				words(_visible_notice(),461,606,314,45,14).max_lines_visible = 2
		else:
			words(_visible_notice(),28,660,940,48)
	match v.phase:
		"DAY_PREP": command_button("alpha_open",_counter_copy("셔터 올리기","Open shop"),520,514,240)
		"OPEN_IDLE":
			if v.remaining > 0: command_button("alpha_next_customer",_counter_copy("문 열어 손님 맞기","Admit next customer"),485,400,310)
			elif r2_room_active:
				var quiet := words(_counter_copy("오늘 남은 방문 없음","No visits left today"),440,390,400,48,19)
				quiet.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			command_button("alpha_close",_counter_copy("영업 마감","Close shop"),1010,580,205)
		"CUSTOMER_ENTER":
			_desk_action("alpha_ack_entry",str(captions.reply) if visit=="visit_g01" else _counter_copy("어서 오세요","Come in"),Rect2(514,451,250,44),func()->void: _submit("alpha_ack_entry")).flat = true
			if visit=="visit_g01":
				_counter_caption(str(captions.g01),str(v.active.actor_id))
			elif str(v.active.get("actor_id","")) in CounterDialogue.REGULAR_BANKS:
				_counter_caption(CounterDialogue.arrival(v.get("npc_context",{}),str(v.active.actor_id),counter_language,_speech_scope(v),_speech_seed()),str(v.active.actor_id))
		"CUSTOMER_EXIT":
			_desk_action("alpha_ack_exit",_counter_copy("손님 배웅","See customer out"),CUSTOMER_EXIT_ACTION,func()->void: _submit("alpha_ack_exit")).flat = true
			var exit_state: Dictionary = session.snapshot()
			var records: Array = exit_state.ledger
			var speech_key := "exit_farewell"
			var paid_items: bool = not records.is_empty() and records.back().visit_id==visit and not records.back().get("root_ids",[]).is_empty()
			var card_trade := CardPrice.ordinary(exit_state.alpha_shop.profile,visit,exit_state.visits.get(visit,{}))
			if paid_items and (card_trade or v.npc_context.get("current_offer",{}).get("response","")=="accepted"):
				speech_key = "exit_purchase" if records.back().to=="player" else "exit_delivered"
			_counter_caption(CounterDialogue.situation(speech_key,str(v.active.get("actor_id","")),counter_language,_speech_scope(v),_speech_seed()),str(v.active.get("actor_id","")))
			if not records.is_empty() and records.back().visit_id==visit:
				var receipt: Dictionary = records.back()
				var docket := _desk_paper("receipt",Rect2(817,449,391,144))
				_ink_label(docket,_counter_copy("거래 영수증   /   %d일차","Receipt   /   Day %d")%v.day,Rect2(21,11,345,41),17)
				var direction := _counter_copy("지출","Paid") if receipt.from=="player" else (_counter_copy("수입","Received") if receipt.to=="player" else _counter_copy("거래액","Amount"))
				_ink_label(docket,"%s  %s"%[direction,_document_money(receipt.amounts)],Rect2(21,64,343,56),21)
				motion_subjects["receipt"] = docket
		"CUSTOMER_ACTIVE": _counter(v)
		"CLOSE_SETTLE": command_button("alpha_settle",_counter_copy("장부 마감 · 저녁으로","Settle and start evening"),496,400,290)
		"EVENING_WORK": command_button("alpha_next_day",_counter_copy("하루 마치기","End day"),995,560,225)
		"NEXT_DAY": command_button("alpha_prepare_day",_counter_copy("다음 날 아침","Start next morning"),520,435,240)
		"COMPLETE":
			var closing := _desk_paper("receipt",Rect2(486,446,351,129))
			_ink_label(closing,_counter_copy("첫 주 장부 마감","First week closed"),Rect2(21,22,300,53),19)
			_ink_label(closing,_counter_copy("%d일차","Day %d")%v.day,Rect2(21,78,300,31),14)
	if v.phase in ["CLOSE_SETTLE","EVENING_WORK"] and v.has("local_trade_flow"):
		if r2_review_mode:
			_day_statement(v)
		else:
			var flow: Dictionary = v.local_trade_flow
			words(desk_copy.close_flow%[flow.bought,flow.sold,flow.VKC,flow.USD],480,180,665,58,18)
	if v.phase == "CUSTOMER_ENTER":
		var greet := action("greet_visitor","",535,92,225,242,func()->void:_submit("alpha_ack_entry"))
		greet.flat = true
		greet.tooltip_text = _actor_label(v.active.actor_id)
		# Ordinary arrival speech has already been bound above. Do not overwrite
		# its seed-selected register with generic purpose copy.
		if r2_room_active and visit!="visit_g01" and str(v.active.actor_id) not in CounterDialogue.REGULAR_BANKS:
			var purpose_key := str(v.active.get("purpose_key",""))
			if _strings.has(purpose_key): _counter_caption(_text(purpose_key),str(v.active.actor_id))

	if not overhead: _front_desk_links(v)
	if v.phase == "EVENING_WORK":
		_desk_object("phone","phone",_counter_copy("전화기","Telephone"),Rect2(942,403,178,149) if r2_room_active else Rect2(944,336,177,148),func()->void:open_drawer("phone"))
		_desk_object("address_book","book",_counter_copy("연락처 수첩","Address book"),Rect2(741,417,170,124) if r2_room_active else Rect2(721,350,178,132),func()->void:open_drawer("phone"))

func _front_desk_links(v: Dictionary) -> void:
	_desk_object("stockroom","drawer",_counter_copy("재고","Stock"),Rect2(31,425,111,82),func()->void: open_drawer("stock"))
	_desk_object("ledger","book",_counter_copy("장부","Ledger"),Rect2(151,417,119,90),func()->void:open_drawer("ledger"))
	if v.phase in ["DAY_PREP","OPEN_IDLE","EVENING_WORK","CUSTOMER_ACTIVE"]:
		_desk_object("news","news",_counter_copy("신문","News"),FRONT_NEWS,func()->void: open_drawer("news"))

func _visible_notice() -> String:
	if _message.is_empty(): return hint
	if not r2_review_mode or not _message.begins_with("입력 거절: "): return _message
	var reason := _message.trim_prefix("입력 거절: ")
	var key := "spatial.error."+reason
	if _strings.has(key): return _text(key)
	var guidance := {
		"alpha_offer_duplicate":_counter_copy("이미 같은 조건을 제안했습니다. 비율이나 제시할 근거를 바꾸세요.","You already made that offer. Change the ratio or the evidence."),
		"alpha_offer_shape_or_limit":_counter_copy("이 방문에서는 더 제안할 수 없습니다. 응대를 마치세요.","No more offers are available during this visit."),
		"week_pawn_funds":_counter_copy("담보 거래에 필요한 현금이 부족합니다.","There is not enough cash for the pledge."),
		"week_pawn_space":_counter_copy("담보를 보관할 자리가 부족합니다.","There is no room to hold the pledge.")}
	return str(guidance.get(reason,_counter_copy("지금 이 조건으로는 처리할 수 없습니다. 물품과 전표를 확인하세요.","The action could not be completed. Check the item and the slip.")))

func _shift_heading(v: Dictionary,wallet: Dictionary) -> void:
	var phases := {"DAY_PREP":"개점 준비","OPEN_IDLE":"영업 중","CUSTOMER_ENTER":"손님 맞이","CUSTOMER_ACTIVE":"응대 중","CUSTOMER_EXIT":"배웅","CLOSE_SETTLE":"마감","EVENING_WORK":"저녁 작업","NEXT_DAY":"다음 날 준비","COMPLETE":"첫 주 마감"}
	if counter_language=="en":
		phases = {"DAY_PREP":"Opening","OPEN_IDLE":"Open","CUSTOMER_ENTER":"Arrival","CUSTOMER_ACTIVE":"At the counter","CUSTOMER_EXIT":"Departure","CLOSE_SETTLE":"Closing","EVENING_WORK":"Evening work","NEXT_DAY":"Next day","COMPLETE":"Week closed"}
	var label := workspaces.mount(interaction,"r2_shift_heading",Rect2(30,9,675,45),func()->Control:
		var heading := Label.new()
		heading.mouse_filter = Control.MOUSE_FILTER_IGNORE
		heading.add_theme_constant_override("outline_size",4)
		return heading) as Label
	if counter_step==CounterStep.APPRAISAL and v.phase=="CUSTOMER_ACTIVE":
		label.text = _counter_copy("%d일차  /  %d VKC  ·  %d USD","Day %d  /  %d VKC  ·  %d USD")%[v.day,wallet.VKC,wallet.USD]
	else:
		label.text = _counter_copy("%d일차 · %s   |   %d VKC / %d USD","Day %d · %s   |   %d VKC / %d USD")%[v.day,phases.get(v.phase,""),wallet.VKC,wallet.USD]
	label.add_theme_font_size_override("font_size",roundi(19*reading_scale/100.0))

func _day_statement(v: Dictionary) -> void:
	var state: Dictionary = session.snapshot()
	var inflow := {"VKC":0,"USD":0}
	var outflow := {"VKC":0,"USD":0}
	var counted: Dictionary = {}
	for entry: Dictionary in state.ledger:
		if int(entry.game_minutes/1440)+1!=int(v.day): continue
		if entry.to=="player" or entry.from=="player":
			var row := inflow if entry.to=="player" else outflow
			for currency: String in ["VKC","USD"]: row[currency] += int(entry.amounts[currency])
			counted[entry.event_id] = true
	for order: Dictionary in state.alpha_shop.get("outbound",{}).values():
		for payment: Dictionary in order.payments:
			if payment.day!=v.day or counted.has(payment.action_id): continue
			var row := outflow if payment.from=="player" else inflow
			row[payment.currency] += int(payment.amount)
	for transfer: Dictionary in state.alpha_shop.get("fx",{}).get("settlements",{}).values():
		if transfer.day!=v.day or counted.has(transfer.event_id): continue
		outflow[transfer.give_currency] += int(transfer.give_amount)
		inflow[transfer.receive_currency] += int(transfer.receive_amount)
	for event: Dictionary in state.alpha_shop.week_pawn.events:
		if event.day!=v.day or not event.has("amount") or counted.has(event.action): continue
		var row := outflow if event.payer=="player" else inflow
		for currency: String in ["VKC","USD"]: row[currency] += int(event.amount[currency])
	var due := PackedStringArray()
	for offer: Dictionary in v.contracts.values():
		if offer.status=="reserved": due.append(_counter_copy("계약 %d일차","Contract D%d")%offer.due_day)
	for job: Dictionary in v.services.entries:
		if job.status in ["accepted","custody","overdue_custody","repaired"]:
			due.append(_counter_copy("수탁 %d일차","Custody D%d")%job.due_day)
	var pawn: Dictionary = state.alpha_shop.week_pawn
	if pawn.status=="pledged": due.append(_counter_copy("담보 %d일차","Pledge D%d")%pawn.due)
	var page := paper(420,145,445,213,Color("#45382ceb"))
	page.mouse_filter = Control.MOUSE_FILTER_IGNORE
	words(_counter_copy("오늘의 장부","Today’s accounts"),438,153,406,40,20).name = "day_statement_title"
	words(_counter_copy("거래·이체 유입   %d VKC / %d USD\n거래·이체 유출   %d VKC / %d USD","Cash in   %d VKC / %d USD\nCash out   %d VKC / %d USD")%[inflow.VKC,inflow.USD,outflow.VKC,outflow.USD],438,202,405,81,17)
	words(_counter_copy("미결 기한 · ","Outstanding · ")+(_counter_copy("없음","None") if due.is_empty() else ", ".join(due)),438,292,405,61,16)


func _customer_requests(v: Dictionary) -> Array[String]:
	var actor := str(v.active.get("actor_id",""))
	var purposes: Array[String] = []
	if v.get("fx",{}).get("at_counter",false) and not v.fx.get("settled",false):
		purposes.append("fx")
	for entry: Dictionary in v.get("services",{}).get("entries",[]):
		if entry.actor_id!=actor: continue
		if entry.get("can_accept",false): purposes.append("service_intake")
		elif entry.get("can_deliver",false) or entry.get("can_return",false): purposes.append("service_return")
	for entry: Dictionary in v.get("commissions",{}).get("entries",[]):
		if entry.actor_id!=actor: continue
		if entry.get("can_accept",false): purposes.append("commission_intake")
		elif entry.get("can_deliver",false): purposes.append("commission_return")
	for contract: Dictionary in v.get("contracts",{}).values():
		if contract.supplier==actor and (contract.can_accept or contract.can_pay or contract.can_extend):
			purposes.append("contract")
	return purposes

func _counter(v: Dictionary) -> void:
	var a: Dictionary = v.appraisal
	var actor := str(v.active.actor_id)
	var purposes := _customer_requests(v)
	var pawn_available: bool = v.active.id=="watch_a" and session.snapshot().alpha_shop.week_pawn.status=="available"
	if pawn_available: purposes.append("pawn")
	if counter_step!=CounterStep.APPRAISAL: _counter_caption(_counter_speech(v,purposes),actor)
	if v.active.id=="alpha_marcus_intro":
		var sheet := _terms_sheet(_counter_copy("공급 계약서","Supply agreement"),"contract")
		_add_contract_actions(sheet,v)
		_finish_terms_sheet(sheet,v)
	elif not a.is_empty() and not papers_open:
		_specimen(v,a)
		match counter_step:
			CounterStep.PRESENTED:
				_appraisal_hint()
				_open_bargaining_action(v)
				if not purposes.is_empty(): words(_counter_copy("별도 매매 물품","Separate trade item"),475,548,310,26,15).horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			CounterStep.APPRAISAL:
				_appraisal_controls(v)
			CounterStep.NEGOTIATION:
				if a.accepted.is_empty(): _evidence_hand(v,a)
				_offer_docket(v,a,str(a.item_id))
	elif purposes.has("service_intake") or purposes.has("service_return"):
		for job: Dictionary in v.services.entries:
			if job.actor_id!=actor or not (job.can_accept or job.can_deliver or job.can_return): continue
			var sample: Texture2D = _article_texture(str(job.def_id),"counter",str(job.item_id))
			if sample!=null: pic(sample,476,356,300,163)
			break
	elif _human_playtest_ux() and purposes.has("commission_return"):
		for request: Dictionary in v.commissions.entries:
			if request.actor_id!=actor or not request.can_deliver: continue
			var item: Dictionary = session.snapshot().items.get(str(request.item_id),{})
			if item.is_empty(): continue
			var goods := _article_texture(str(item.def_id),"counter",str(request.item_id))
			if goods!=null:
				var delivered_article := pic(goods,476,356,300,163)
				delivered_article.name = "request_handover_article"
			break

	if counter_step==CounterStep.APPRAISAL: return
	if v.active.id!="alpha_marcus_intro" and a.get("accepted",{}).is_empty():
		var has_papers: bool = v.get("fx",{}).get("at_counter",false)
		for group: Array in [v.services.entries,v.commissions.entries]:
			for entry: Dictionary in group:
				if entry.actor_id==actor: has_papers = true
		for contract: Dictionary in v.contracts.values():
			if contract.supplier==actor: has_papers = true
		if has_papers: _counter_papers(v,purposes)
	if v.can_exchange and a.get("accepted",{}).is_empty():
		_desk_action("alpha_exchange_contact",_counter_copy("연락처 받기","Exchange contacts"),Rect2(247,510,192,44),func()->void:
			_submit("alpha_exchange_contact",{"actor_id":actor,"accepted":true})).flat = true
	if pawn_available and not papers_open:
		_pawn_ticket(session.snapshot(),counter_step==CounterStep.NEGOTIATION)
	if v.active.id!="alpha_marcus_intro" or not v.contracts.get("rad1_first",{}).get("can_accept",false):
		_finish_counter(v)

func _counter_copy(ko: String,en: String) -> String:
	return en if counter_language=="en" else ko

func _human_playtest_ux() -> bool:
	return false

func _preferred_surface_tool(a: Dictionary) -> String:
	for slot: String in ["wear_detail","material_detail","display_damage_detail"]:
		if _surface_side_matches(a,slot) and (a.tools.any(func(tool: Dictionary)->bool: return tool.id==slot) or a.cards.any(func(card: Dictionary)->bool: return card.slot==slot)):
			return slot
	return ""

func _appraisal_hint() -> void:
	var entry := _desk_action("enter_appraisal",_counter_copy("물건 살펴보기  ·  Space","Look closer  ·  Space"),Rect2(491,566,297,48),_start_appraisal)
	entry.flat = true
	if _human_playtest_ux(): entry.text = _counter_copy("물건 살펴보기","Inspect item")
	if last_visit=="visit_g01" and session.alpha_view().appraisal.get("offers",[]).is_empty():
		entry.tooltip_text = _counter_copy("물건을 살펴보고 도감과 비교할 수 있습니다. 조사하지 않고 바로 흥정해도 됩니다.","Inspect the item and compare it with the guide, or bargain without further inspection.")


func _open_bargaining_action(v: Dictionary) -> void:
	var quote := _public_offer_basis(v)
	var caption := _counter_copy("가격 제안하기","Discuss price")
	if not quote.is_empty():
		caption = _counter_copy("손님과 흥정 · %d %s","Bargain · %d %s")%[quote.amount,quote.currency]
	var slip := _desk_paper("price",Rect2(805,550,421,63))
	slip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var start := _desk_action("start_bargaining",caption,Rect2(815,557,400,48),func()->void:
		counter_step = CounterStep.NEGOTIATION
		if offer_basis.is_empty() and not quote.is_empty(): _choose_offer_basis(quote)
		else: refresh())
	PaperProp.ink_action(start,true)

func _appraisal_controls(v: Dictionary) -> void:
	_desk_paper("card",Rect2(946,653,295,61))
	var finish := _desk_action("finish_appraisal",_counter_copy("카운터로 복귀  [F]","Back to counter  [F]"),Rect2(953,659,281,48),_finish_appraisal)
	PaperProp.ink_action(finish,true)
	if _human_playtest_ux(): finish.text = _counter_copy("가격 이야기하기","Discuss price")
	if drawer.is_empty():
		_desk_object("notes","book",_counter_copy("감정 도감","Appraisal guide"),Rect2(804,573,137,135),func()->void:
			open_drawer("notes"))
		if _human_playtest_ux():
			var back := _desk_action("appraisal_back",_counter_copy("뒤로","Back"),Rect2(314,15,112,44),_mobile_back)
			back.flat = true
	if drawer=="notes" and book_tab==1:
		var judgment := _desk_action("surface_judgment_open",_counter_copy("내 감정 판단","My assessment"),Rect2(513,578,274,44),func()->void:
			var target := r2_book.pages.find_child("exterior_unknown",true,false) as Button
			if target:
				target.grab_focus()
				r2_book.scroll.ensure_control_visible(target))
		judgment.flat = true
		judgment.tooltip_text = _counter_copy("표본을 대조한 뒤 재질과 외관에 대한 내 판단을 기록합니다.","Compare the samples and record your material and wear assessment.")
	var a: Dictionary = v.appraisal
	if _human_playtest_ux() and drawer.is_empty():
		var surface := _preferred_surface_tool(a)
		if not surface.is_empty():
			var acquired := SurfaceVisuals.observation_slots(a.cards)
			var comparison_ready := lens_open and surface_slot in acquired
			var quick := _desk_action("quick_surface",_counter_copy("도감과 대조하기","Compare with guide") if comparison_ready else _counter_copy("확대경으로 표면 보기","Examine surface"),Rect2(513,578,274,44),func()->void:
				if comparison_ready:
					book_choice = true
					book_tab = 1
					previous_book_scroll = 0
					open_drawer("notes")
				else: _inspect_drop(surface))
			quick.flat = true
	if a.get("composite_access","")=="not_requested":
		var consent := _desk_action("f3_consent",_counter_copy("안쪽도 봐도 될까요?","May I look inside?"),Rect2(504,69,282,44),func()->void:_submit("alpha_composite_consent"))
		consent.flat = true
		consent.tooltip_text = _counter_copy("손님의 허락을 받아 안쪽을 살핍니다.","Ask the customer for permission to look inside.")
	elif a.get("composite_access","") in ["granted","denied"]:
		words(_counter_copy("안쪽도 보세요.","You can look inside.") if a.composite_access=="granted" else _counter_copy("겉만 봐 주세요.","Only the outside, please."),504,69,282,44,16)
	if not a.cards.is_empty():
		var recorded: Dictionary = a.cards.back()
		var record := _desk_paper("card",Rect2(313,634,477,73))
		_ink_label(record,_counter_copy("최근 관찰 기록","Latest observation"),Rect2(17,5,443,25),14)
		var fact := _ink_label(record,_observation_line(recorded),Rect2(17,29,443,40),14)
		fact.max_lines_visible = 2
		record.tooltip_text = _observation_line(recorded)
		motion_subjects["observation"] = record

func _start_appraisal() -> void:
	if _blocked or _intro or _leaving_title or session==null or not drawer.is_empty() or papers_open: return
	var live: Dictionary = session.alpha_view()
	if live.phase!="CUSTOMER_ACTIVE" or live.appraisal.is_empty() or not live.appraisal.accepted.is_empty(): return
	if counter_step==CounterStep.APPRAISAL: return
	var old_item := _counter_item_rect()
	appraisal_return = counter_step
	counter_step = CounterStep.APPRAISAL
	zoom = true
	hint = ""
	refresh()
	_carry_counter_item(old_item)

func _finish_appraisal() -> void:
	if counter_step!=CounterStep.APPRAISAL: return
	var old_item := _counter_item_rect()
	if drawer=="notes":
		previous_book_scroll = drawer_scroll
		drawer = ""
	counter_step = CounterStep.NEGOTIATION
	chosen_tool = ""
	zoom = false
	hint = ""
	# Same explicit public starting quote as the direct bargaining route.
	# Never reset a prior draft or manufacture an estimate from hidden truth.
	if _human_playtest_ux() and offer_basis.is_empty():
		var quote := _public_offer_basis(session.alpha_view())
		if not quote.is_empty():
			offer_basis = quote.duplicate(true)
			offer_ratio = 1000
	refresh()
	_carry_counter_item(old_item)

func _counter_item_rect() -> Rect2:
	if not is_instance_valid(counter_item) or not counter_item.is_visible_in_tree(): return Rect2()
	return Rect2(counter_item.position,counter_item.size*counter_item.scale)

func _carry_counter_item(previous: Rect2) -> void:
	if reduce_motion or not is_instance_valid(counter_item) or not counter_item.is_visible_in_tree(): return
	var targets: Array[Control] = [counter_item]
	for id: String in ["specimen","apply_tool","r2_contact_shadow"]:
		var target := interaction.get_node_or_null(id) as Control
		if target and target.is_visible_in_tree(): targets.append(target)
	counter_view.carry(previous,counter_item,targets)


func _pawn_ticket(state: Dictionary,minimized: bool) -> void:
	var pawn: Dictionary = state.alpha_shop.week_pawn
	if pawn.status!="available": return
	if minimized:
		# Keep the same visit-scoped control on a physical slip alongside
		# the other request papers, not floating in front of the customer.
		var slip := _desk_paper("pawn",Rect2(246,507,198,47))
		slip.name = "pledge_counter_slip"
		slip.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var shortcut := _desk_action("week_pledge",_counter_copy("담보 · %d VKC","Pledge · %d VKC")%WeekPawn.PRINCIPAL.VKC,Rect2(250,508,190,44),func()->void: _submit("week_pledge"))
		PaperProp.ink_action(shortcut,false,4.0)
		shortcut.tooltip_text = _counter_copy("갚을 돈 %d VKC · %d일차까지","Repayment %d VKC · by day %d")%[WeekPawn.REPAYMENT.VKC,pawn.due]
		return
	var sheet := _desk_paper("pawn",Rect2(32,555,314,144))
	_ink_label(sheet,"시계 담보  ·  %d VKC"%WeekPawn.PRINCIPAL.VKC,Rect2(20,11,272,38),17)
	_ink_label(sheet,"갚을 돈 %d VKC · %d일차까지"%[WeekPawn.REPAYMENT.VKC,pawn.due],Rect2(20,53,272,44),15)
	var pledge := _desk_action("week_pledge",_counter_copy("담보로 받기","Accept pledge"),Rect2(51,649,271,44),func()->void:_submit("week_pledge"))
	pledge.tooltip_text = ""
	PaperProp.ink_action(pledge)

func _finish_counter(v: Dictionary) -> void:
	var caption := _counter_copy("정중히 거절","Decline") if not v.appraisal.is_empty() and v.appraisal.accepted.is_empty() else _counter_copy("응대 마치기","End visit")
	var finish := _desk_action("alpha_finish_customer",caption,CUSTOMER_EXIT_ACTION,func()->void:
		_submit("alpha_finish_customer"))
	finish.flat = true

func _visit_paper_title(purposes: Array[String]) -> String:
	if purposes.is_empty(): return "의뢰서와 전표"
	return str({"fx":"환전 전표","service_intake":"수리 접수증","service_return":"수리품 인도증","commission_intake":"의뢰서","commission_return":"의뢰품 인도증","contract":"계약서"}.get(purposes[0],"의뢰서와 전표"))

func _counter_papers(v: Dictionary,purposes: Array[String]) -> void:
	var title := _visit_paper_title(purposes)
	var label := _counter_copy("서류 접기","Fold papers") if papers_open else title
	if _human_playtest_ux() and not papers_open and not purposes.is_empty():
		match purposes[0]:
			"service_intake": label = _counter_copy("수리 부탁 듣기","Discuss repair")
			"service_return": label = _counter_copy("물건 돌려주기","Return equipment")
			"commission_intake": label = _counter_copy("부탁 듣기","Hear request")
			"commission_return": label = _counter_copy("부탁한 물건 건네기","Hand over goods")
	var envelope_area := Rect2(31,509,210,48)
	_desk_paper("file",envelope_area)
	var envelope := _workspace_action("visitor_papers",label,Rect2(36,511,200,44),func()->void:
		papers_open = not papers_open
		terms_page = 0
		refresh()
		if papers_open: _slide(_motion_subject("terms"),Vector2(0,8),0.16))
	PaperProp.ink_action(envelope,papers_open)
	if not papers_open:
		if _human_playtest_ux() and counter_step==CounterStep.PRESENTED:
			_request_reply_actions(v,purposes)
		return
	var terms := _terms_sheet(title,purposes[0] if not purposes.is_empty() else _completed_document_kind(v))
	_add_contract_actions(terms,v)
	_add_b2_commission_actions(terms,v)
	_add_b2_service_actions(terms,v)
	_add_b3_fx_actions(terms,v)
	_finish_terms_sheet(terms,v)


func _request_reply_actions(v: Dictionary,purposes: Array[String]) -> void:
	if purposes.is_empty(): return
	var actor := str(v.active.actor_id)
	var primary := purposes[0]
	for job: Dictionary in v.services.entries:
		if job.actor_id!=actor: continue
		var job_id := str(job.job_id)
		if primary=="service_intake" and job.can_accept:
			_direct_reply("reply_service_accept",_counter_copy("맡겨 주세요","Leave it with me"),"alpha_service_accept",{"job_id":job_id},0)
			_direct_reply("reply_service_decline",_counter_copy("어렵겠습니다","I cannot"),"alpha_service_decline",{"job_id":job_id},1)
			return
		if primary=="service_return" and (job.can_deliver or job.can_return):
			if job.can_deliver: _direct_reply("reply_service_deliver",_counter_copy("수리품 건네기","Hand it back"),"alpha_service_deliver",{"job_id":job_id},0)
			if job.can_return: _direct_reply("reply_service_return",_counter_copy("그대로 돌려주기","Return as is"),"alpha_service_return_unpaid",{"job_id":job_id},1 if job.can_deliver else 0)
			return
	for request: Dictionary in v.commissions.entries:
		if request.actor_id!=actor: continue
		var request_id := str(request.request_id)
		if primary=="commission_intake" and request.can_accept:
			_direct_reply("reply_commission_accept",_counter_copy("구해 보겠습니다","I will look for it"),"alpha_commission_accept",{"request_id":request_id},0)
			_direct_reply("reply_commission_decline",_counter_copy("어렵겠습니다","I cannot"),"alpha_commission_decline",{"request_id":request_id},1)
			return
		if primary=="commission_return" and request.can_deliver:
			_direct_reply("reply_commission_deliver",_counter_copy("부탁한 물건 건네기","Hand over goods"),"alpha_commission_deliver",{"request_id":request_id},0)
			return

func _direct_reply(id: String,caption: String,kind: String,payload: Dictionary,column: int) -> void:
	var reply := _desk_action(id,caption,Rect2(798+column*220,188,214,52),func()->void: _submit(kind,payload))
	PaperProp.ink_action(reply,true)

func _completed_document_kind(v: Dictionary) -> String:
	if v.get("fx",{}).get("at_counter",false): return "fx"
	for entry: Dictionary in v.services.entries:
		if entry.actor_id==v.active.actor_id: return "service_intake"
	for entry: Dictionary in v.commissions.entries:
		if entry.actor_id==v.active.actor_id: return "commission_intake"
	return "contract"

func _terms_sheet(title: String,kind: String) -> VBoxContainer:
	var rect := Rect2(799,374,444,300)
	var form := "contract"
	match kind:
		"fx":
			rect = Rect2(819,429,415,239)
			form = "exchange"
			title = _counter_copy("환전 전표","Exchange slip")
		"service_intake","service_return":
			rect = Rect2(808,401,425,263)
			form = "intake"
			if kind=="service_return": title = _counter_copy("수리품 인도증","Repair collection")
			else: title = _counter_copy("수리 접수증","Repair intake")
		"commission_intake","commission_return":
			rect = Rect2(810,397,429,271)
			form = "order"
	var cover := _desk_paper(form,rect)
	_ink_label(cover,title,Rect2(24,12,rect.size.x-50,44),19)
	motion_subjects["terms"] = cover
	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.follow_focus = true
	place(scroll,rect.position.x+24,rect.position.y+63,rect.size.x-50,rect.size.y-121)
	var terms := VBoxContainer.new()
	terms.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	terms.add_theme_constant_override("separation",12)
	terms.set_meta("document_rect",rect)
	terms.set_meta("document_form",form)
	scroll.add_child(terms)
	return terms

func _document_money(amounts: Dictionary) -> String:
	var parts := PackedStringArray()
	for currency: String in ["VKC","USD"]:
		if int(amounts.get(currency,0))!=0: parts.append("%d %s"%[int(amounts[currency]),currency])
	return "0 VKC" if parts.is_empty() else " / ".join(parts)

func _format_visit_rows(terms: VBoxContainer,v: Dictionary) -> void:
	for id: String in v.contracts:
		var row := terms.get_node_or_null("alpha_contract_"+id) as Label
		if not row: continue
		var contract: Dictionary = v.contracts[id]
		row.text = "%s · %s\n%s\n%s   /   %s"%[
			_actor_label(str(contract.supplier)),_text("alpha.contract.status."+str(contract.status)),_text("alpha.contract.header"),
			_document_money(contract.price),_counter_copy("기한 %d일차","Due day %d")%contract.due_day]
	for entry: Dictionary in v.services.entries:
		var row := terms.get_node_or_null("b2_service_status_"+str(entry.job_id)) as Label
		if not row: continue
		row.text = "%s\n%s   /   %s\n%s"%[
			_text("b2.item."+str(entry.def_id)),_counter_copy("인도 %d일차","Due day %d")%entry.due_day,
			_counter_copy("공임 ","Fee ")+_document_money(entry.fee),_text("b2.service.status."+str(entry.status))]
		if entry.status=="overdue_custody" and int(entry.recovery_day)>0:
			row.text += "\n"+_text("b2.service.recovery.note")%int(entry.recovery_day)
	var quote := terms.get_node_or_null("b3_fx_quote") as Label
	if quote:
		var fx: Dictionary = v.fx
		quote.text = _counter_copy("건넬 돈    %d %s\n받을 돈    %d %s","Give    %d %s\nReceive    %d %s")%[
			fx.give_amount,fx.give_currency,fx.receive_amount,fx.receive_currency]

func _finish_terms_sheet(terms: VBoxContainer,v: Dictionary) -> void:
	_format_visit_rows(terms,v)
	var form := str(terms.get_meta("document_form"))
	for line: Label in terms.find_children("*","Label",false,false):
		line.add_theme_color_override("font_color",PaperProp.INK)
		var points := 18.0 if form=="exchange" and line.name=="b3_fx_quote" else 16.0
		line.add_theme_font_size_override("font_size",roundi(points*reading_scale/100.0))
	var buttons := terms.find_children("*","Button",false,false)
	if buttons.is_empty(): return
	var footer := HBoxContainer.new()
	var rect: Rect2 = terms.get_meta("document_rect")
	place(footer,rect.position.x+24,rect.end.y-54,rect.size.x-50,44)
	var page_count := ceili(buttons.size()/2.0)
	terms_page = mini(terms_page,page_count-1)
	for i in range(buttons.size()):
		var button := buttons[i] as Button
		button.reparent(footer)
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		button.custom_minimum_size = Vector2(44,44)
		button.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		button.add_theme_font_size_override("font_size",roundi(15.0*reading_scale/100.0))
		button.visible = floori(i/2.0)==terms_page
		PaperProp.ink_action(button)
	if page_count>1:
		var turn := Button.new()
		turn.name = "next_paper_action"
		turn.text = "%d/%d ›"%[terms_page+1,page_count]
		turn.custom_minimum_size = Vector2(64,44)
		footer.add_child(turn)
		PaperProp.ink_action(turn)
		turn.pressed.connect(func()->void:
			terms_page = (terms_page+1)%page_count
			refresh())

func _preview(kind: String,payload: Dictionary) -> void:
	var result: Dictionary = session.spatial_action_preview(kind,payload)
	draft = {"kind":kind,"payload":payload.duplicate(true),"result":result}
	refresh()

func _draft_controls(x: float,y: float,id: String,footer: HBoxContainer=null) -> void:
	if draft.is_empty(): return
	var result: Dictionary = draft.result
	var on_stock := drawer=="stock" and r2_review_mode
	var height := 48 if on_stock else 42
	var button_y := y if on_stock else y+39
	if result.ok:
		if not on_stock: words(_text("spatial.preview_cash")%[result.VKC,result.USD],x,y,404,36,17)
		var button := action(id,_counter_copy("영구 폐기 확정","Confirm discard") if draft.kind=="spatial_discard" else _text("spatial.confirm"),x,button_y,168,height,func()->void:
			if draft.is_empty() or not draft.result.ok: return
			if session.snapshot().revision != draft.result.revision:
				_preview(draft.kind,draft.payload)
				return
			_submit(draft.kind,draft.payload))
		button.focus_mode = Control.FOCUS_ALL
		if on_stock:
			_paper_face(button,true)
			button.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		if footer: _mount_preview_button(button,footer)
	elif not on_stock:
		var key := "spatial.error."+str(result.error)
		words(_text(key if _strings.has(key) else "spatial.error.permission"),x,y,410,48,17)
	var cancel := action("discard_draft",_text("spatial.cancel"),x+180,button_y,138,height,func()->void:
		_discard_preview()
		refresh())
	if on_stock:
		_paper_face(cancel)
		cancel.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	if footer: _mount_preview_button(cancel,footer)

func _mount_preview_button(button: Button,footer: HBoxContainer) -> void:
	button.reparent(footer,false)
	button.custom_minimum_size = Vector2(44,52)
	button.size_flags_horizontal = Control.SIZE_EXPAND_FILL

func _paper_face(button: Button,marked: bool=false) -> void:
	for state: String in ["normal","hover","pressed"]:
		var style := StyleBoxFlat.new()
		style.bg_color = Color("#dfceb0") if state=="hover" else (Color("#d4bb8d") if marked else Color("#c7b89a"))
		style.border_color = Color("#806644") if marked else Color("#91836c")
		style.border_width_left = 5 if marked else 1
		style.border_width_bottom = 2
		style.content_margin_left = 7
		style.content_margin_right = 7
		button.add_theme_stylebox_override(state,style)
	for key: String in ["font_color","font_hover_color","font_pressed_color","font_focus_color"]:
		button.add_theme_color_override(key,Color("#302c25"))

func _prop(parent: Control,kind: String,rect: Rect2) -> Control:
	var prop := DeskProp.new()
	prop.kind = kind
	prop.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(prop)
	prop.position = rect.position
	prop.size = rect.size
	return prop

func _desk_paper(form: String,rect: Rect2) -> Control:
	var sheet := PaperProp.new()
	sheet.form = form
	place(sheet,rect.position.x,rect.position.y,rect.size.x,rect.size.y)
	return sheet

func _ink_label(parent: Control,value: String,rect: Rect2,points: int) -> Label:
	var label := Label.new()
	label.text = value
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.add_theme_color_override("font_color",PaperProp.INK)
	label.add_theme_font_size_override("font_size",roundi(float(points)*reading_scale/100.0))
	parent.add_child(label)
	label.position = rect.position
	label.size = rect.size
	return label

func _r2_action(id: String, caption: String, rect: Rect2, callback: Callable) -> Button:
	var button := r2_controls.button(interaction,id,rect,caption,callback)
	button.add_theme_font_size_override("font_size",roundi(16.0*reading_scale/100.0))
	button.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return button

func _desk_action(id: String, caption: String, rect: Rect2, callback: Callable) -> Button:
	return _r2_action(id,caption,rect,callback)

func _r2_object_image(key: String) -> TextureRect:
	var image := TextureRect.new()
	image.name = "r2_"+key
	var pixel_art := _product_art()
	match key:
		"phone": image.texture = r2_phone_art
		"news": image.texture = pixel_art.PAPER
		"stockroom": image.texture = pixel_art.CELL
		_: image.texture = r2_layers.get(key) as Texture2D
	image.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	image.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	image.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	image.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return image

func _r2_hand_visual(slot: String, extent: Vector2) -> Control:
	var held: Control
	if slot=="wear_detail":
		held = _r2_object_image("lens")
	else:
		var prop := DeskProp.new()
		prop.kind = slot
		held = prop
	held.size = extent
	held.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return held


func _desk_object(id: String,kind: String,caption: String,rect: Rect2,callback: Callable) -> Button:
	var button := _desk_action(id,"",rect,callback) if (id=="notes" or id.begins_with("tool_")) else action(id,"",rect.position.x,rect.position.y,rect.size.x,rect.size.y,callback)
	button.flat = true
	button.tooltip_text = caption
	button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	var art_key := ""
	if r2_room_active and id in ["notes","ledger","phone_ledger","address_book"]: art_key = "book_closed"
	elif r2_room_active and id=="phone" and r2_phone_art!=null: art_key = "phone"
	elif not _product_art().is_empty() and id in ["news","stockroom"]: art_key = id
	elif r2_room_active and id.begins_with("tool_") and kind=="wear_detail": art_key = "lens"
	var prop := button.get_node_or_null("DeskVisual") as Control
	var label := button.get_node_or_null("ObjectName") as Label
	if not prop:
		if not art_key.is_empty():
			var image := _r2_object_image(art_key)
			if art_key=="lens" and kind!="wear_detail": image.name = "r2_lens_"+kind
			prop = Control.new()
			prop.mouse_filter = Control.MOUSE_FILTER_IGNORE
			button.add_child(prop)
			prop.add_child(image)
		elif kind=="news":
			var notice := PaperProp.new()
			notice.form = "news"
			prop = notice
			button.add_child(prop)
		else:
			prop = _prop(button,kind,Rect2())
		prop.name = "DeskVisual"
		label = Label.new()
		label.name = "ObjectName"
		label.mouse_filter = Control.MOUSE_FILTER_IGNORE
		label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		label.add_theme_constant_override("outline_size",4)
		button.add_child(label)
		button.mouse_entered.connect(func()->void: prop.modulate=Color("#ffdfab"))
		button.mouse_exited.connect(func()->void: prop.modulate=Color.WHITE)
	var is_tool := id.begins_with("tool_")
	var font_size := roundi((15.0 if zoom else 14.0)*reading_scale/100.0)
	var caption_height := font_size+7
	if zoom and id=="notes":
		# Use the actual font line metrics, including Korean/English fallback.
		# Leave a lower margin inside the real hit target at enlarged reading scales.
		var line_height := label.get_theme_font("font").get_height(font_size)
		caption_height = ceili(2.0*line_height)+label.get_theme_constant("line_spacing")+10
	var settling := prop.get_meta("shop_slide") as Tween if prop.has_meta("shop_slide") else null
	if settling and settling.is_valid(): settling.kill()
	prop.position = Vector2(0,-7 if kind==chosen_tool else 0)
	prop.size = Vector2(rect.size.x,rect.size.y-caption_height)
	if is_tool:
		prop.position = Vector2(10,0 if kind==chosen_tool else 4)
		prop.size = Vector2(68,50)
	if not art_key.is_empty():
		var sprite := prop.get_child(0) as Control
		sprite.size = prop.size
	label.text = caption
	if zoom and id=="notes":
		label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		label.text_overrun_behavior = TextServer.OVERRUN_NO_TRIMMING
	else:
		label.autowrap_mode = TextServer.AUTOWRAP_OFF
		label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	label.add_theme_font_size_override("font_size",font_size)
	label.position = Vector2(0,rect.size.y-caption_height)
	label.size = Vector2(rect.size.x,caption_height-4 if zoom and id=="notes" else caption_height)
	if zoom and id=="notes":
		label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	if is_tool:
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		label.position = Vector2(88,(rect.size.y-caption_height)/2.0)
		label.size = Vector2(rect.size.x-94,caption_height)
		label.add_theme_color_override("font_color",Color("#f2d7ac") if kind==chosen_tool else Color("#eee7d8"))
	return button

func _specimen(v: Dictionary,a: Dictionary) -> void:
	var id: String = a.item_id
	var texture: Texture2D = _article_texture(str(a.def_id),"inspection",id,reverse and zoom)
	var angle: Texture2D = _article_texture(str(a.def_id),"overhead",id,reverse) if zoom else null

	if not is_instance_valid(counter_item):
		counter_item = SpecimenSurface.new()
		interaction.add_child(counter_item)
	var item_area := Rect2(470,385,314,167) if r2_room_active else Rect2(324,390,460,166)
	if r2_room_active and str(a.item_id)=="R001": item_area = Rect2(498,365,248,188)
	if zoom:
		var mat := FULL_APPRAISAL_MAT if drawer.is_empty() else APPRAISAL_MAT
		var rim := paper(mat.position.x,mat.position.y,mat.size.x,mat.size.y,Color("#6d5842"))
		rim.name = "appraisal_mat"
		rim.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var lining := mat.grow(-3)
		paper(lining.position.x,lining.position.y,lining.size.x,lining.size.y,Color("#302b26")).mouse_filter = Control.MOUSE_FILTER_IGNORE
		item_area = mat.grow(-minf(mat.size.x,mat.size.y)*0.055)
		var facing := _counter_copy("뒷면","Back") if reverse else _counter_copy("앞면","Front")
		_surface_caption_label(facing,Rect2(314,69,168,44),"specimen_face")
	counter_item.set_meta("overhead_art",angle!=null)
	counter_item.present(angle if angle!=null else texture,item_area,zoom)
	interaction.move_child(counter_item,-1)
	var specimen := counter_item
	if specimen.texture==null and str(a.def_id).begins_with("f3_"):
		var missing := words(_text("b2.item."+str(a.def_id))+"\n제품 이미지 준비 중",specimen.position.x+12,specimen.position.y+24,specimen.size.x-24,70,18)
		missing.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	if not zoom:
		var shadow_rect := Rect2(specimen.position.x+9,specimen.position.y+specimen.size.y-6,maxf(1,specimen.size.x-10),9)
		if r2_room_active:
			r2_controls.mount(interaction,"r2_contact_shadow",shadow_rect,_make_r2_contact_shadow)
		else:
			paper(shadow_rect.position.x,shadow_rect.position.y,shadow_rect.size.x,7,Color("#28251fb8")).mouse_filter = Control.MOUSE_FILTER_IGNORE
	interaction.move_child(specimen,-1)
	motion_subjects["item"] = specimen
	specimen.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if counter_step==CounterStep.NEGOTIATION: return
	if counter_step==CounterStep.PRESENTED:
		if papers_open: return
		var entry := _desk_action("specimen","",Rect2(specimen.position,specimen.size),_start_appraisal)
		entry.flat = true
		entry.tooltip_text = _counter_copy("물품 살펴보기 · Space","Appraise item · Space")
		entry.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		return
	if chosen_tool.is_empty():
		var focus_item := _desk_action("specimen","",Rect2(specimen.position,specimen.size),func()->void:
			var surface := _preferred_surface_tool(a) if _human_playtest_ux() else ""
			if not surface.is_empty():
				_inspect_drop(surface)
			else:
				hint = _counter_copy("도구를 골라 물품에 대세요.","Pick up a tool and use it on the item.")
				refresh())
		focus_item.set_drag_forwarding(Callable(),func(at:Vector2,data:Variant)->bool:
			return _tool_drop_allowed(at/focus_item.size,data,v,a),func(at:Vector2,data:Variant)->void:
			if _tool_drop_allowed(at/focus_item.size,data,v,a): _queue_counter_drop("inspect",str(data.tool),v,a))
		focus_item.flat = true
		focus_item.tooltip_text = _counter_copy("도구를 선택해 물품에 적용","Pick a tool to inspect the item")
		focus_item.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	_appraisal_surface(a)
	if id!="R003" and Art.ITEMS.model_art.get(str(a.def_id),{}).has("back"):
		_desk_action("turn_item",_counter_copy("뒤집기","Turn over"),Rect2(318,578,168,44),func()->void:
			reverse = not reverse
			if not _surface_side_matches(a,chosen_tool):
				chosen_tool = ""
			refresh()).flat = true
	for row: Dictionary in a.tools:
		if not dock_slots.has(row.id): dock_slots.append(row.id)
	for card: Dictionary in a.cards:
		if not dock_slots.has(card.slot): dock_slots.append(card.slot)
	var page_count := maxi(1,ceili(dock_slots.size()/3.0))
	tool_page = mini(tool_page,page_count-1)
	for index in range(dock_slots.size()):
		var slot: String = dock_slots[index]
		var caption := _tool_caption(slot)
		if slot in ["f3_part_a","f3_part_b"]: caption = _counter_copy("모듈 A","Module A") if slot=="f3_part_a" else _counter_copy("모듈 B","Module B")
		var tool_rect: Rect2 = OVERHEAD_TOOLS[index%OVERHEAD_TOOLS.size()]
		var tool := _desk_object("tool_"+slot,slot,caption,tool_rect,func()->void:
			if chosen_tool==slot:
				_release_appraisal_tool()
				return
			_select_appraisal_tool(slot)
			refresh()
			var selected_tool := interaction.get_node_or_null("tool_"+slot) as Control
			if selected_tool:
				_slide(selected_tool.get_node_or_null("DeskVisual"),Vector2(0,7),0.13))
		tool.visible = floori(index/3.0)==tool_page
		tool.disabled = not _surface_side_matches(a,slot)
		tool.modulate = Color("#93918c") if tool.disabled else (Color("#f4d5a7") if chosen_tool==slot else Color.WHITE)
		tool.tooltip_text = caption+(_counter_copy(" · 반대면에서 사용"," · use on opposite face") if tool.disabled else (_counter_copy(" · 들고 있음"," · in use") if chosen_tool==slot else _counter_copy(" · 물건에 대기"," · apply to the item")))
		motion_subjects["tool_"+slot] = tool
		tool.set_drag_forwarding(func(_at:Vector2)->Variant:
			var held := _r2_hand_visual(slot,Vector2(88,76)*stage.scale) if r2_room_active else _prop_drag_preview(slot)
			held.position = -held.size*0.5
			if r2_room_active:
				r2_drag_source = tool
				tool.self_modulate = Color(1,1,1,0.4)
			tool.set_drag_preview(held)
			return {"tool":slot,"visit":v.active.id,"item":a.item_id},Callable(),Callable())

	if page_count>1:
		_desk_action("more_tools",_counter_copy("다른 도구   %d/%d ›","More tools   %d/%d ›")%[tool_page+1,page_count],Rect2(41,646,239,45),func()->void:
			tool_page = (tool_page+1)%page_count
			refresh()).flat = true
	if not chosen_tool.is_empty() and chosen_tool in dock_slots:
		var apply := _desk_action("apply_tool","",Rect2(specimen.position,specimen.size),func()->void:
			_inspect_drop(chosen_tool))
		var held := apply.get_node_or_null("HeldPreview") as Control
		if is_instance_valid(held) and str(held.get_meta("slot"))!=chosen_tool:
			apply.remove_child(held)
			held.queue_free()
			held = null
		if r2_room_active:
			if not is_instance_valid(held):
				held = _r2_hand_visual(chosen_tool,Vector2(78,56))
				held.name = "HeldPreview"
				held.set_meta("slot",chosen_tool)
				held.hide()
				apply.add_child(held)
			if not apply.has_meta("r2_follows_pointer"):
				apply.set_meta("r2_follows_pointer",true)
				apply.gui_input.connect(func(event:InputEvent)->void:
					var preview := apply.get_node_or_null("HeldPreview") as Control
					if preview and event is InputEventMouseMotion:
						preview.position = event.position+Vector2(8,-36)
						preview.visible = not get_viewport().gui_is_dragging())
				apply.mouse_exited.connect(func()->void:
					var preview := apply.get_node_or_null("HeldPreview") as Control
					if preview: preview.hide())
		else:
			if not is_instance_valid(held):
				var prop := DeskProp.new()
				prop.name = "HeldPreview"
				prop.set_meta("slot",chosen_tool)
				prop.kind = chosen_tool
				prop.follow_target = true
				prop.size = Vector2(64,50)
				prop.hide()
				apply.add_child(prop)
		apply.flat = true
		apply.mouse_default_cursor_shape = Control.CURSOR_CROSS
		apply.tooltip_text = _counter_copy("선택한 도구로 살펴보기","Inspect with the selected tool")
		apply.set_drag_forwarding(Callable(),func(at:Vector2,data:Variant)->bool:
			return _tool_drop_allowed(at/apply.size,data,v,a),func(at:Vector2,data:Variant)->void:
			if _tool_drop_allowed(at/apply.size,data,v,a): _queue_counter_drop("inspect",str(data.tool),v,a))


func _surface_side_matches(a: Dictionary,slot: String) -> bool:
	if slot not in SurfaceVisuals.SLOTS: return true
	for entry: Dictionary in a.tools+a.cards:
		if entry.get("id",entry.get("slot",""))==slot:
			return entry.get("surface_side","front")==("back" if reverse else "front")
	return not reverse

func _appraisal_surface(a: Dictionary) -> void:
	var face_cards: Array = a.cards.filter(func(card: Dictionary)->bool:
		return _surface_side_matches(a,str(card.slot)))
	var available := SurfaceVisuals.observation_slots(face_cards)
	# Keep an untried selected lens on its own target until it is applied.
	var awaiting_reading := surface_slot==chosen_tool and surface_slot in SurfaceVisuals.SLOTS and _surface_side_matches(a,surface_slot)
	if surface_slot not in available and not awaiting_reading:
		surface_slot = str(available[0]) if not available.is_empty() else ""
	var reading := SurfaceVisuals.observed(face_cards,surface_slot,int(a.surface_seed),a.get("surface_profiles",{})) if lens_open else {}
	var image := SurfaceVisuals.texture_for(reading)
	var title := _counter_copy("관찰 도구","Inspection tools")
	var index := available.find(surface_slot)
	if lens_open and not surface_slot.is_empty():
		title = _tool_caption(surface_slot)
	if lens_open and index>=0 and available.size()>1:
		var turn := _desk_action("surface_next",title+"  %d/%d ›"%[index+1,available.size()],Rect2(36,54,254,44),func()->void:
			surface_slot = str(available[(index+1)%available.size()])
			refresh())
		turn.flat = true
	else:
		_surface_caption_label(title,Rect2(36,54,254,44),"surface_target")

	if image:
		var plate := r2_controls.mount(interaction,"r2_observed_sample",OVERHEAD_LENS,func()->Control:
			var mount := DeskProp.new()
			mount.kind = "surface_plate"
			mount.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
			return mount) as DeskProp
		plate.sample = image
		plate.queue_redraw()
		motion_subjects["sample"] = plate
		_surface_caption_label(str(reading.caption_en if counter_language=="en" else reading.caption),Rect2(36,347,254,44))
	else:
		_appraisal_tool_result(face_cards,not reading.is_empty())

	if (lens_open and not surface_slot.is_empty()) or not available.is_empty():
		var toggle := _desk_action("lens",_counter_copy("표본 접기","Fold") if lens_open else _counter_copy("표본 보기","Show"),Rect2(36,394,119,44),func()->void:
			lens_open = not lens_open
			refresh()
			_slide(_motion_subject("sample"),Vector2(0,5),0.14))
		toggle.flat = true
		toggle.autowrap_mode = TextServer.AUTOWRAP_OFF
		toggle.size = Vector2(119,44)
		toggle.tooltip_text = _counter_copy("표본 접기","Fold surface plate") if lens_open else _counter_copy("표본 보기","Show surface plate")
	if not chosen_tool.is_empty():
		var release := _desk_action("close_mat",_counter_copy("도구 놓기","Release"),Rect2(157,394,133,44),_release_appraisal_tool)
		release.flat = true
		release.autowrap_mode = TextServer.AUTOWRAP_OFF
		release.size = Vector2(133,44)

func _appraisal_tool_result(cards: Array, missing_image: bool) -> void:
	var title := _counter_copy("물품 살펴보기","Inspect the item")
	var result := _counter_copy("도구를 선택하고 물품에 대세요.","Choose a tool and apply it to the item.")
	if not chosen_tool.is_empty():
		title = _tool_caption(chosen_tool)
		result = _counter_copy("선택한 도구를 물품에 대세요.","Apply the selected tool to the item.")
		for card: Dictionary in cards:
			if card.slot!=chosen_tool: continue
			title = _counter_copy("기록된 관찰","Recorded observation")
			result = _observation_line(card)
			break
	if missing_image:
		title = _counter_copy("확대 이미지 자료 없음","Image unavailable")
	var note := _desk_paper("card",Rect2(36,119,254,218))
	note.name = "appraisal_tool_result"
	note.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var heading := _ink_label(note,title,Rect2(14,10,226,40),14)
	var detail := _ink_label(note,result,Rect2(14,53,226,151),15)
	heading.name = "tool_result_title"
	detail.name = "tool_result_text"
	detail.tooltip_text = result

# Label's automatic wrapping initially measures against an unset width and
# can leave its actual rect hundreds of pixels high after the text reflows.
# Measure at the real font size and explicitly break words before setting
# text. No clipping, smaller font, or hidden overflow is used.
func _surface_caption_label(caption: String,rect: Rect2,id: String = "surface_caption") -> void:
	var label := Label.new()
	label.name = id
	if id=="appraisal_notice": label.max_lines_visible = 2
	label.autowrap_mode = TextServer.AUTOWRAP_OFF
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override("font_size",roundi(15.0*reading_scale/100.0))
	label.add_theme_constant_override("outline_size",4)
	label.add_theme_constant_override("line_spacing",2)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	place(label,rect.position.x,rect.position.y,rect.size.x,rect.size.y)
	var font := label.get_theme_font("font")
	var points := label.get_theme_font_size("font_size")
	var lines := PackedStringArray()
	for paragraph: String in caption.split("\n"):
		var line := ""
		for word: String in paragraph.split(" ",false):
			var candidate := word if line.is_empty() else line+" "+word
			if not line.is_empty() and font.get_string_size(candidate,HORIZONTAL_ALIGNMENT_LEFT,-1,points).x>rect.size.x-8.0:
				lines.append(line)
				line = word
			else:
				line = candidate
		lines.append(line)
	label.text = "\n".join(lines)
	label.size = rect.size

func _select_appraisal_tool(slot: String) -> void:
	chosen_tool = slot
	lens_open = slot in SurfaceVisuals.SLOTS
	if lens_open: surface_slot = slot

func _release_appraisal_tool() -> void:
	chosen_tool = ""
	lens_open = false
	refresh()

func _tool_caption(slot: String) -> String:
	match slot:
		"identity": return _counter_copy("대조 수첩","Model guide")
		"casing_detail": return _counter_copy("각인 자","Marking gauge")
		"batch_detail": return _counter_copy("로트 표본","Batch index")
		"wear_detail": return _counter_copy("외장 렌즈","Wear lens")
		"display_damage_detail": return _counter_copy("표시부 렌즈","Display loupe")
		"material_detail": return _counter_copy("재질경","Material lens")
		"function_detail","condition_detail","basic_function_v1": return _counter_copy("기능 검사기","Function tester")
	return str(desk_copy.tool_names.get(slot,_text("b2.inspect."+slot)))

func _make_r2_contact_shadow() -> Control:
	var shadow := TextureRect.new()
	shadow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	shadow.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	var fade := Gradient.new()
	fade.set_color(0,Color("#251d16aa"))
	fade.set_color(1,Color("#251d1600"))
	var image := GradientTexture2D.new()
	image.gradient = fade
	image.width = 64
	image.height = 16
	image.fill = GradientTexture2D.FILL_RADIAL
	image.fill_from = Vector2(0.5,0.5)
	image.fill_to = Vector2(1.0,0.5)
	shadow.texture = image
	return shadow

func _prop_drag_preview(slot: String) -> Control:
	var prop := DeskProp.new()
	prop.kind = slot
	prop.custom_minimum_size = Vector2(88,76)*stage.scale
	prop.size = prop.custom_minimum_size
	prop.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return prop



func _evidence_hand(v: Dictionary,a: Dictionary) -> void:
	if a.cards.is_empty(): return
	var count := 2
	var last_page := ceili(float(a.cards.size())/count)-1
	hand_page = clampi(hand_page,0,last_page)
	var width := 209.0
	var first := hand_page*count
	for index in range(first,mini(first+count,a.cards.size())):
		var card: Dictionary = a.cards[index]
		var slot := str(card.slot)
		var fact := _card_caption(card)
		var marked := bool(card.selected)
		var stamp := _counter_copy("값과 함께 제시","Send with offer") if marked else _counter_copy("내 관찰","Private observation")
		if card.public_active: stamp = _counter_copy("공개됨 · 다시 제시","Shown · send again") if marked else _counter_copy("손님에게 공개됨","Shown to customer")
		elif card.get("ever_disclosed",false) and not marked: stamp = _counter_copy("철회함","Withdrawn")
		# The short face stamp is distinct from the full tooltip explanation.
		var face_stamp := _counter_copy("제시 예정","Attached") if marked else _counter_copy("내 관찰","Private")
		if card.public_active: face_stamp = _counter_copy("공개 · 재제시","Shared · resend") if marked else _counter_copy("공개됨","Shared")
		elif card.get("ever_disclosed",false) and not marked: face_stamp = _counter_copy("철회함","Withdrawn")
		# Keep the full fact in the tooltip and the observation book, and give
		# the physical card a bounded, measured face instead of overflowing it.
		var rect := Rect2(35+(index-first)*width,605,width-7,102)
		var note := _r2_action("fact_"+slot,"",rect,func()->void:
			_submit("alpha_card_toggle",{"slot":slot,"selected":not marked}))
		var points := roundi(14.0*reading_scale/100.0)
		note.add_theme_font_size_override("font_size",points)
		note.alignment = HORIZONTAL_ALIGNMENT_LEFT
		note.autowrap_mode = TextServer.AUTOWRAP_OFF
		note.clip_text = true
		note.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		var caption := _bounded_card_face(note.get_theme_font("font"),points,face_stamp,fact,rect.size)
		note.text = caption
		note.size = rect.size
		_mark_evidence_card(note,"marked" if marked else ("shown" if card.public_active else "card"))
		note.tooltip_text = stamp+"\n"+_observation_line(card)
		motion_subjects["card_"+slot] = note
		note.set_drag_forwarding(func(_at:Vector2)->Variant:
			var preview := Button.new()
			preview.text = caption
			preview.alignment = HORIZONTAL_ALIGNMENT_LEFT
			preview.autowrap_mode = TextServer.AUTOWRAP_OFF
			preview.clip_text = true
			preview.add_theme_font_size_override("font_size",points)
			preview.custom_minimum_size = note.size*stage.scale
			preview.position = -preview.custom_minimum_size*0.5
			preview.mouse_filter = Control.MOUSE_FILTER_IGNORE
			_mark_evidence_card(preview,"marked")
			note.set_drag_preview(preview)
			r2_drag_source = note
			note.self_modulate = Color(1,1,1,0.4)
			return {"slot":slot,"visit":v.active.id,"item":a.item_id},Callable(),Callable())
	if last_page>0:
		var more := _r2_action("more_facts","›",Rect2(454,640,44,44),func()->void:
			hand_page = (hand_page+1)%(last_page+1)
			refresh())
		more.tooltip_text = _counter_copy("감정 카드 %d/%d","Evidence cards %d/%d")%[hand_page+1,last_page+1]

func _bounded_card_face(font: Font,points: int,stamp: String,fact: String,extent: Vector2) -> String:
	var available := extent.x-24.0
	var budget := maxi(1,mini(2,floori((extent.y-8.0)/font.get_height(points))-1))
	var lines: Array[String] = []
	var remaining := fact.replace("\n"," ").strip_edges()
	while not remaining.is_empty() and lines.size()<budget:
		var count := 0
		while count<remaining.length() and font.get_string_size(remaining.left(count+1),HORIZONTAL_ALIGNMENT_LEFT,-1,points).x<=available:
			count += 1
		if count==0: break
		if count==remaining.length():
			lines.append(remaining)
			remaining = ""
			break
		if lines.size()==budget-1:
			while count>0 and font.get_string_size(remaining.left(count)+"…",HORIZONTAL_ALIGNMENT_LEFT,-1,points).x>available:
				count -= 1
			lines.append(remaining.left(count).strip_edges()+"…")
			break
		var split := remaining.left(count).rfind(" ")
		if split>0: count = split
		lines.append(remaining.left(count).strip_edges())
		remaining = remaining.substr(count).strip_edges()
	return stamp+"\n"+"\n".join(lines)

func _mark_evidence_card(button: Button,form: String) -> void:
	var sheet := button.get_node_or_null("NotePaper") as PaperProp
	if not sheet:
		sheet = PaperProp.new()
		sheet.name = "NotePaper"
		sheet.show_behind_parent = true
		button.add_child(sheet)
	sheet.size = button.size.max(button.custom_minimum_size)
	sheet.form = form
	sheet.queue_redraw()
	PaperProp.ink_action(button,form!="card")

func _basis_caption(base: Dictionary) -> String:
	if base.is_empty(): return _counter_copy("어떤 값으로 시작할까요?","Choose a starting price")
	var labels := {"appraisal_range":_counter_copy("내 감정가","My appraisal"),
		"catalog_reference":_counter_copy("도감 참고가","Guide price"),"posted_ask":_counter_copy("매대 표시가","Shelf price"),
		"personal_provisional":_counter_copy("내가 보는 값","My estimate"),"public_quote":_counter_copy("손님이 부른 값","Customer's price")}
	var caption: String = labels.get(str(base.source),_counter_copy("평가 기준","Price basis"))
	if base.get("reference_source")=="customer_at_counter": caption = labels.public_quote
	if base.source=="appraisal_range":
		return "%s · %d–%d %s"%[caption,base.low,base.high,base.currency]
	if base.source=="catalog_reference" and base.get("judgment","unknown")!="unknown": caption = _counter_copy("도감 기반 내 감정가","My appraisal from guide")
	return "%s · %d %s"%[caption,base.amount,base.currency]

func _known_offer_basis(v: Dictionary) -> Dictionary:
	var a: Dictionary = v.appraisal
	var history: Dictionary = session.alpha_item_history(str(a.item_id),last_visit)
	return RatioQuote.basis(KnownEstimate.evaluate(history,a,private_model,int(v.day)),str(a.offer_currency))

# Same catalogue source used by the explicit price-book selection.
func _public_offer_catalog(a: Dictionary) -> Dictionary:
	var path: String = {"portable_radio":"res://data/campaign/gate2/demo_radio_catalog.json","fictional_watch_p2":"res://data/campaign/gate2/watch_public_catalog.json"}.get(str(a.def_id),"")
	if path.is_empty(): return {}
	var data: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	return data if data is Dictionary and data.get("currency")==a.offer_currency else {}

func _updated_offer_basis(v: Dictionary) -> Dictionary:
	if offer_basis.is_empty(): return {}
	var a: Dictionary = v.appraisal
	var fresh: Dictionary = _known_offer_basis(v)
	if fresh.is_empty() and offer_basis.get("source")=="catalog_reference":
		var catalog := _public_offer_catalog(a)
		for slot: Dictionary in catalog.get("slots",[]):
			if slot.get("effect")!="base": continue
			for candidate: Dictionary in slot.get("candidates",[]):
				if candidate.get("id")==offer_basis.get("model"):
					fresh = RatioQuote.catalog_basis(catalog,candidate,str(a.surface_judgments.get("exterior","unknown")),str(a.offer_currency))
	if fresh.is_empty() or fresh==offer_basis: return {}
	return fresh

func _apply_updated_basis(base: Dictionary) -> void:
	if base.is_empty() or RatioQuote.amount(base,offer_ratio)<=0: return
	# Keep the chosen percentage; actual prior submitted offers remain unchanged.
	offer_basis = base.duplicate(true)
	refresh()

func _choose_offer_basis(base: Dictionary) -> void:
	if base.is_empty(): return
	offer_basis = base.duplicate(true)
	offer_ratio = 1000
	refresh()

func _open_offer_basis() -> void:
	book_choice = true
	book_tab = 2
	previous_book_scroll = 0
	drawer_scroll = 0
	open_drawer("notes")

func _speech_seed() -> int:
	# Use the actual saved source seed, never a new draw or mutable revision.
	return int(session.snapshot().alpha_shop.profile.get("visit_random",{}).get("seed",0))

func _speech_scope(v: Dictionary) -> String:
	var actor := str(v.active.get("actor_id",""))
	if actor not in CounterDialogue.REGULAR_BANKS: return ""
	# Public visit identity and actual submitted offer count. Private inspections
	# and opening drawers cannot change the sentence or select a new variant.
	return str(v.active.get("id",""))+"/"+str(v.appraisal.get("offers",[]).size())

func _counter_speech(v: Dictionary,purposes: Array[String] = []) -> String:
	var a: Dictionary = v.appraisal
	var actor := str(v.active.actor_id)
	var public_context: Dictionary = v.get("npc_context",{})
	var speech_scope := _speech_scope(v)
	if not counter_reply.is_empty() and (a.is_empty() or counter_step==CounterStep.PRESENTED or papers_open): return counter_reply
	if a.get("accepted",{}).is_empty() and not purposes.is_empty():
		if papers_open or (counter_step==CounterStep.PRESENTED and public_context.get("current_offer",{}).is_empty()):
			if _human_playtest_ux():
				var request_line := _human_request_line(v,purposes[0])
				if not request_line.is_empty(): return request_line
			return CounterDialogue.situation("purpose_"+purposes[0],actor,counter_language,speech_scope,_speech_seed())
	if a.is_empty():
		var original := _b2_npc_line(v)
		return original if not original.is_empty() else _text(v.active.purpose_key)
	if v.has("customer_bid_vkc") and public_context.get("current_offer",{}).is_empty() and public_context.get("latest_spoken",{}).is_empty():
		var visit_id := str(v.active.id)
		var state: Dictionary = session.snapshot()
		var item_id := CampaignCatalog.visit_item(state.alpha_shop.profile,visit_id)
		if not item_id.is_empty() and visit_id==CampaignCatalog.retry_id(item_id):
			# Only acknowledge a previous encounter if it actually happened.
			var prior_visit := CampaignCatalog.visit_id(item_id,false)
			if state.alpha_shop.outcomes.get(prior_visit,"")=="departed":
				return CounterDialogue.bid("catalog_retry",int(v.customer_bid_vkc),actor,counter_language,speech_scope,_speech_seed())
		if public_context.get("prior",{}).get("outcome","")=="departed":
			return CounterDialogue.bid("bid_return",int(v.customer_bid_vkc),actor,counter_language,speech_scope,_speech_seed())
		return CounterDialogue.bid("bid_open",int(v.customer_bid_vkc),actor,counter_language,speech_scope,_speech_seed())
	if v.has("customer_ask_vkc") and public_context.get("current_offer",{}).is_empty() and public_context.get("latest_spoken",{}).is_empty():
		var quote := CounterDialogue.bid("catalog_ask",int(v.customer_ask_vkc),actor,counter_language,speech_scope,_speech_seed())
		if actor in CounterDialogue.REGULAR_BANKS and bool(a.get("we_buy",false)) and CounterDialogue.previously_bought_here(session.snapshot().ledger,actor,str(a.get("item_id","")),str(v.active.id)):
			return CounterDialogue.situation("return_article",actor,counter_language,speech_scope,_speech_seed())+" "+quote
		return quote
	if counter_step==CounterStep.NEGOTIATION and public_context.get("current_offer",{}).is_empty() and public_context.get("latest_spoken",{}).is_empty():
		# Contextual transition, not a repeat of the opening purpose or a fabricated quote.
		return CounterDialogue.situation("negotiation_prompt",actor,counter_language,speech_scope,_speech_seed())
	if r2_room_active and v.active.id=="visit_g01":
		if public_context.get("current_offer",{}).is_empty() and public_context.get("latest_spoken",{}).is_empty() and public_context.get("prior",{}).is_empty():
			return str(captions.g01)
	return CounterDialogue.line(public_context,bool(a.we_buy),actor,counter_language,speech_scope,_speech_seed())


func _human_request_line(v: Dictionary,purpose: String) -> String:
	var actor := str(v.active.actor_id)
	for entry: Dictionary in v.services.entries:
		if entry.actor_id!=actor: continue
		var model := _text("b2.item."+str(entry.def_id))
		if purpose=="service_intake" and entry.can_accept:
			return _counter_copy("%s 좀 봐주시겠어요? %d일차에 찾으러 올게요. 공임은 %s 드리겠습니다.","Could you look at my %s? I will collect it on day %d. I can pay %s.")%[model,entry.due_day,_document_money(entry.fee)]
		if purpose=="service_return" and (entry.can_deliver or entry.can_return):
			return _counter_copy("맡겨 둔 %s 찾으러 왔습니다.","I am here for the %s I left with you.")%model
	for entry: Dictionary in v.commissions.entries:
		if entry.actor_id!=actor: continue
		if purpose=="commission_intake" and entry.can_accept:
			return _text(str(entry.text_key))+" "+_counter_copy("%d일차까지 부탁합니다. %s 드릴게요.","By day %d, please. I can pay %s.")%[entry.due_day,_document_money(entry.price)]
		if purpose=="commission_return" and entry.can_deliver:
			return _counter_copy("지난번 부탁한 물건, 준비됐습니까?","Did you find what I asked for last time?")
	return ""

func _counter_caption(speech: String,actor: String) -> void:
	if not speech.is_empty():
		var speaker_name := _actor_label(actor)
		if counter_language=="en":
			speaker_name = str({"marcus":"Marcus","ian":"Ian","player":"Shop","sora":"Sora","tan":"Tan","jack":"Jack","viktor":"Viktor"}.get(actor,"Customer"))
		if actor in CounterDialogue.REGULAR_BANKS and not session.alpha_view().get("npc_context",{}).get("prior",{}).is_empty():
			speaker_name = _counter_copy("재방문 손님","Returning customer")
		var speaker := words(speaker_name,796,49,342,26,14)
		speaker.name = "counter_speaker"
		speaker.add_theme_color_override("font_color",Color("#f2d7ac"))
	var subtitle := r2_controls.mount(interaction,"counter_subtitle",Rect2(796,76,434,106),func()->Control:
		return CounterSubtitle.new()) as CounterSubtitle
	subtitle.bind(speech,reading_scale,_counter_copy("다음 대사","Next subtitle"),_counter_copy("다시 읽기","Read again"))
	subtitle.visible = not speech.is_empty()


func _drop_card_at_counter(slot: String) -> void:
	if _blocked or _leaving_title or session==null: return
	var live: Dictionary = session.alpha_view()
	if live.phase!="CUSTOMER_ACTIVE" or live.appraisal.is_empty(): return
	_queue_counter_drop("attach",slot,live,live.appraisal)


func _public_offer_basis(v: Dictionary) -> Dictionary:
	var currency := str(v.appraisal.offer_currency)
	if v.has("customer_bid_vkc") or v.has("customer_ask_vkc"):
		var amount: int = int(v.get("customer_bid_vkc",v.get("customer_ask_vkc",0)))
		return RatioQuote.basis({},currency,{"kind":"public_quote","source":"customer_at_counter","amount":amount,"currency":"VKC"})
	if not v.appraisal.we_buy:
		var tag: Dictionary = Alpha.displayed_ask(session.snapshot(),str(v.appraisal.item_id))
		return RatioQuote.basis({},currency,{"kind":"posted_ask","source":"player_displayed_ask","amount":tag.get("amount",0),"currency":tag.get("currency","")})
	return {}

func _offer_docket(v: Dictionary,a: Dictionary,id: String) -> void:
	if not a.accepted.is_empty():
		var paper_slip := _desk_paper("receipt",COUNTER_PRICE)
		_ink_label(paper_slip,_counter_copy("합의가   %d %s","Agreed price   %d %s")%[a.accepted.amount,a.accepted.currency],Rect2(22,15,411,49),21).name = "agreed_price"
		_ink_label(paper_slip,_counter_copy("거래 확정 전","Awaiting settlement"),Rect2(22,58,411,34),14).name = "settlement_status"
		var confirm := _desk_action("settle_trade",_counter_copy("이 값에 거래하기","Settle at this price"),Rect2(814,640,394,48),func()->void:
			_settle_counter_trade(v.active.id,id))
		PaperProp.ink_action(confirm,true)
		return

	var paper_slip := _desk_paper("price",COUNTER_PRICE)
	var status := _counter_copy("내 가격 제안","My offer")
	if not a.offers.is_empty():
		var last: Dictionary = a.offers.back()
		status = _counter_copy("직전 제안 %d %s · 거절","Last offer %d %s · declined")%[last.amount,last.currency] if last.response=="declined" else _counter_copy("직전 제안 %d %s","Last offer %d %s")%[last.amount,last.currency]
	_ink_label(paper_slip,status,Rect2(26,1,400,24),14).name = "negotiation_status"
	if not a.cards.is_empty():
		var pocket := r2_controls.mount(interaction,"attachment_pocket",EVIDENCE_TRAY,func()->Control:
			var target := AttachmentPocket.new()
			target.use_desk_finish = true
			target.attach.connect(_drop_card_at_counter)
			return target) as AttachmentPocket
		var slips := {}
		for card: Dictionary in a.cards:
			slips[str(card.slot)] = {"caption":_card_caption(card),"selected":card.selected,"public":card.public_active}
		pocket.bind(str(v.active.id),slips,id,counter_language)

	if drawer!="notes":
		var actual := _public_offer_basis(v)
		if not actual.is_empty():
			var quote := _desk_action("use_counter_quote",_basis_caption(actual),Rect2(806,435,216,55),func()->void: _choose_offer_basis(actual))
			quote.flat = true
			quote.tooltip_text = _counter_copy("제시된 값을 전표에 옮기기","Use this price on the offer slip")
		_desk_object("notes","book",_counter_copy("도감·손님 말","Book and claims"),Rect2(1033,415,195,104),func()->void: open_drawer("notes"))
	var reappraise := _desk_action("reappraise",_counter_copy("다시 살펴보기","Inspect again") if _human_playtest_ux() else _counter_copy("다시 보기   [Space]","Look again   [Space]"),Rect2(510,565,253,44),_start_appraisal)
	reappraise.flat = true
	reappraise.disabled = drawer=="notes"

	var denomination := str(a.offer_currency)
	var updated := _updated_offer_basis(v)
	var title := _basis_caption(offer_basis)
	if not updated.is_empty():
		title += _counter_copy(" · 새 %d"," · New %d")%updated.amount
	var basis_button := _desk_action("counter_offer",title,Rect2(817,561,394,44),_open_offer_basis)
	basis_button.autowrap_mode = TextServer.AUTOWRAP_OFF
	basis_button.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	basis_button.tooltip_text = _basis_caption(offer_basis)
	if not updated.is_empty():
		basis_button.tooltip_text += "\n"+_counter_copy("도감에서 새 기준 적용","Apply the new basis in the guide")+" · "+_basis_caption(updated)
	PaperProp.ink_action(basis_button)
	if not is_instance_valid(offer_editor):
		offer_editor = RatioControl.new()
		place(offer_editor,815,605,400,54)
		offer_editor.ratio_changed.connect(func(value:int)->void: offer_ratio=value)
	offer_editor.present_as_receipt(true,reading_scale,counter_language)
	offer_editor.move_ink = not reduce_motion
	offer_editor.bind(offer_basis,offer_ratio)
	editor_used = true
	offer_editor.show()
	interaction.move_child(offer_editor,-1)
	var send_offer := _desk_action("offer",(_counter_copy("매입 제안","Make buy offer") if a.we_buy else _counter_copy("판매 제안","Make sell offer"))+" · "+denomination,Rect2(815,660,400,44),func()->void:
		var proposed: int = RatioQuote.amount(offer_basis,offer_ratio)
		if proposed>0 and offer_basis.get("currency")==denomination:
			_submit("alpha_price_offer",{"amount":proposed}))
	PaperProp.ink_action(send_offer,true)
	send_offer.disabled = RatioQuote.amount(offer_basis,offer_ratio)<=0 or offer_basis.get("currency")!=denomination

func _settle_counter_trade(visit_id: String,id: String) -> void:
	var live: Dictionary = session.alpha_view()
	var a: Dictionary = live.appraisal
	if live.phase!="CUSTOMER_ACTIVE" or live.active.id!=visit_id or a.get("item_id")!=id: return
	var terms: Dictionary = a.get("card_price",a.accepted)
	if terms.is_empty(): return
	var trade: Dictionary = session.snapshot().visits[visit_id]
	var dest: String = "player_stock" if a.we_buy else str(trade.buyer)+"_grid"
	var fit: Dictionary = session.spatial_fit(id,dest)
	if fit.get("ok",false):
		_submit("alpha_trade",{"visit_id":visit_id,"item_id":id,"seller":trade.seller,"buyer":trade.buyer,"currency":terms.currency,"amount":terms.amount,"inventory":dest,"x":fit.x,"y":fit.y,"rotated":fit.rotated})
	else:
		hint = "물건을 놓을 빈 공간이 없습니다."
		refresh()

# A native drop callback must not remove the source or target while Godot is
# still finishing the GUI drag. Defer the existing authority command, never
# fabricate a second inspection or attachment. Revalidate the live context.
func _queue_counter_drop(kind: String, slot: String, v: Dictionary, a: Dictionary) -> void:
	if _blocked or _leaving_title or session==null or not pending_counter_drop.is_empty(): return
	var live: Dictionary = session.alpha_view()
	if live.phase!="CUSTOMER_ACTIVE" or live.active.get("id","")!=v.active.id or live.appraisal.get("item_id","")!=a.item_id: return
	pending_counter_drop = {"kind":kind,"slot":slot,"visit":v.active.id,"item":a.item_id,"revision":int(session.snapshot().revision)}
	_flush_counter_drop.call_deferred()

func _flush_counter_drop() -> void:
	if pending_counter_drop.is_empty(): return
	if not is_inside_tree():
		pending_counter_drop.clear()
		return
	if get_viewport().gui_is_dragging(): return
	var drop: Dictionary = pending_counter_drop
	pending_counter_drop = {}
	if _blocked or _leaving_title or session==null: return
	if int(session.snapshot().revision)!=int(drop.revision): return
	var live: Dictionary = session.alpha_view()
	if live.phase!="CUSTOMER_ACTIVE" or live.active.get("id","")!=drop.visit or live.appraisal.get("item_id","")!=drop.item: return
	if drawer not in ["","notes"]: return
	var a: Dictionary = live.appraisal
	var slot: String = str(drop.slot)
	match str(drop.kind):
		"inspect":
			if counter_step!=CounterStep.APPRAISAL: return
			if a.tools.any(func(tool:Dictionary)->bool:return tool.id==slot) or a.cards.any(func(card:Dictionary)->bool:return card.slot==slot):
				_inspect_drop(slot)
		"attach":
			if counter_step!=CounterStep.NEGOTIATION or not a.accepted.is_empty(): return
			if a.cards.any(func(card:Dictionary)->bool:return card.slot==slot and not card.selected):
				_submit("alpha_card_toggle",{"slot":slot,"selected":true})

func _inspect_drop(slot: String) -> void:
	if counter_step!=CounterStep.APPRAISAL or not _surface_side_matches(session.alpha_view().appraisal,slot): return
	_select_appraisal_tool(slot)
	if session.alpha_view().appraisal.cards.any(func(card:Dictionary)->bool:return card.slot==slot):
		refresh()
		return
	_submit("alpha_inspect",{"slot":slot})

func _tool_drop_allowed(relative:Vector2,data:Variant,v:Dictionary,a:Dictionary) -> bool:
	if counter_step!=CounterStep.APPRAISAL: return false
	if not data is Dictionary or data.get("visit")!=v.active.id or data.get("item")!=a.item_id or not data.has("tool"): return false
	if not a.tools.any(func(tool:Dictionary)->bool:return tool.id==data.tool) and not a.cards.any(func(card:Dictionary)->bool:return card.slot==data.tool): return false
	if not _surface_side_matches(a,str(data.tool)): return false
	return Rect2(0,0,1,1).has_point(relative)

func _drawer(v: Dictionary) -> void:
	var pixel_art := _product_art()
	var current: Dictionary = session.snapshot()
	if drawer=="notes":
		_specimen(v,v.appraisal)
		if counter_step==CounterStep.APPRAISAL:
			_appraisal_controls(v)
		else:
			_counter_caption(_counter_speech(v,_customer_requests(v)),str(v.active.actor_id))
			_front_desk_links(v)
			_evidence_hand(v,v.appraisal)
			_offer_docket(v,v.appraisal,str(v.appraisal.item_id))
			_finish_counter(v)
		_show_r2_book(v)
		return
	elif drawer=="phone":
		if r2_room_active and r2_phone_art!=null:
			pic(r2_phone_art,498,405,254,166).name = "r2_phone_receiver"
		else:
			_prop(interaction,"phone",Rect2(520,350,225,185))
		_desk_object("phone_ledger","book",_counter_copy("영업 장부","Shop ledger"),Rect2(382,571,134,103) if r2_room_active else Rect2(555,540,168,100),func()->void:open_drawer("ledger"))
	elif not pixel_art.is_empty() and drawer in ["stock","settings"]:
		var workroom := pic(pixel_art.WORK_ROOM,0,0,1280,720,true)
		workroom.name = "rx3_workspace"
		interaction.move_child(workroom,0)
	elif not r2_room_active or drawer=="settings":
		pic(Art.STOCK_ROOM if drawer=="stock" else Art.OFFICE_ROOM,0,0,1280,720,true)
	if drawer not in ["notes","phone"]:
		if r2_room_active and drawer!="settings":
			var scrim := paper(45,115 if drawer!="stock" else 63,1190,560 if drawer!="stock" else 623,Color("#242c29d9") if not pixel_art.is_empty() else Color("#241f1dde"))
			if drawer=="stock" and not pixel_art.is_empty():
				scrim.color = Color("#171d1880")
				scrim.position.y = 151
				scrim.size.y = 534
			scrim.mouse_filter = Control.MOUSE_FILTER_IGNORE
		else:
			paper(44,50,1192,625,Color("#241f1deb"))
	var destination := "stock" if drawer=="item_history" else (settings_return if drawer=="settings" else "")
	var back_caption := _counter_copy("카운터로","Back to counter") if destination.is_empty() else _counter_copy("돌아가기","Back")
	action("close_drawer",back_caption,1045,64,165,44,func()->void:open_drawer(destination))
	if r2_review_mode and drawer in ["ledger","item_history","news"]:
		_product_document_workspace(v,current)
		return
	if drawer=="ledger":
		_ledger_workspace(v,current)
		return
	if drawer=="phone":
		_phone_workspace(v)
		return
	if drawer=="stock":
		_inventory(v,current)
		return
	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	place(scroll,84,126,1100,510)
	motion_subjects["book"] = scroll
	var pages := VBoxContainer.new()
	pages.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(pages)
	pages.add_theme_font_size_override("font_size",roundi(16.0*reading_scale/100.0))
	scroll.set_deferred("scroll_vertical",drawer_scroll)
	scroll.get_v_scroll_bar().value_changed.connect(func(value:float)->void:
		if is_instance_valid(scroll) and scroll.is_inside_tree(): drawer_scroll=roundi(value))
	match drawer:
		"item_history":
			_history_lines(pages,selected)
		"news":
			_board_line(pages,"news_day",desk_copy.region%v.day,true)
			for notice: Dictionary in v.news:
				_board_line(pages,str(notice.id),_text("alpha.news."+str(notice.text_key)))
			if v.news.is_empty(): _board_line(pages,"empty",_text("spatial.quiet"))
		"settings":
			if not pixel_art.is_empty():
				_button(pages,"rx3_counter_language",_counter_copy("언어 · 한국어","Language · English"),_change_counter_language)
			for percent: int in [100,125,150]:
				var option := _button(pages,"font_"+str(percent),_counter_copy("글자 크기 · %d%%","Reading size · %d%%")%percent,func()->void:
					reading_scale = percent
					_store_counter_preferences()
					refresh())
				option.toggle_mode = true
				option.set_pressed_no_signal(reading_scale==percent)
			var motion := _counter_copy("동작 · 줄임","Motion · Reduced") if reduce_motion else _counter_copy("동작 · 켜짐","Motion · On")
			_button(pages,"motion",motion,_toggle_counter_motion)
			var sound_label := _counter_copy("소리 · 켜짐","Sound · On") if sound.sound_enabled else _counter_copy("소리 · 꺼짐","Sound · Off")
			_button(pages,"mute",sound_label,_toggle_counter_sound)
			_button(pages,"return_title",_counter_copy("제목 화면","Title screen"),_return_to_title)
			for button: Button in pages.find_children("*","Button",true,false):
				button.custom_minimum_size.y = 44
				button.add_theme_font_size_override("font_size",roundi(16.0*reading_scale/100.0))

func _record_alias(state: Dictionary, actor: String) -> String:
	var label := _actor_label(actor)
	if label!=_text("spatial.visitor"): return label
	var book: Dictionary = state.alpha_shop.get("contacts",{})
	var ids := book.keys()
	var index := ids.find(actor)
	return _counter_copy("수첩의 연락처 %02d","Contact %02d")%(index+1) if index>=0 else label

func _product_document_workspace(v: Dictionary,state: Dictionary) -> void:
	var name_key := drawer
	var folio := workspaces.mount(interaction,"folio_"+name_key,Rect2(62,127,1156,540),func()->Control:
		return ProductDocuments.new()) as ProductDocuments
	var groups: Dictionary = {}
	var header := ""
	match drawer:
		"ledger":
			header = _counter_copy("장부   /   보유 현금 %d VKC · %d USD","Ledger   /   Cash %d VKC · %d USD")%[state.wallets.player.VKC,state.wallets.player.USD]
			groups = _ledger_groups(v,state)
		"news":
			header = _counter_copy("크라벤스크 게시판 · %d일차","Kravensk bulletin · Day %d")%v.day
			var notices: Array = []
			if v.has("market_bulletin"):
				var public_rows := CampaignMarket.public_market_rows(state,counter_language)
				if public_rows.is_empty():
					notices.append_array(_market_document_rows(str(v.market_bulletin),int(v.day)))
				else:
					for report: Dictionary in public_rows:
						var supply := _counter_copy("%s · %d일차 · 지역 납품 공지: %s","%s · Day %d · Regional supply: %s")%[report.label,report.day,report.supply]
						var trades := _counter_copy("상점 거래장(전일까지 %d건): %s","Shop ledger (%d trades before today): %s")%[report.trade_count,report.trend]
						notices.append({"key":"market_notice_"+str(notices.size()),"caption":supply,"metadata":_counter_copy("지역 공급 공지 · 크라벤스크","Regional supply notice · Kravensk"),"sections":[{"heading":_counter_copy("공급 공지","Supply notice"),"body":supply},{"heading":_counter_copy("상점의 실제 거래 기록","Shop transaction record"),"body":trades}]})
			for notice: Dictionary in v.news:
				var stamp := _counter_copy("게시일 %d일차","Published day %d")%int(notice.day) if notice.has("day") else _counter_copy("게시일 기록 없음","Publication date not recorded")
				var notice_text := _text("alpha.news."+str(notice.text_key))
				notices.append({"key":"bulletin_"+str(notice.id),"caption":stamp+" · "+notice_text.replace("\n"," ").left(90),
					"sections":[{"heading":_counter_copy("공개 공지","Public notice"),"body":notice_text},{"heading":_counter_copy("게시 정보","Publication"),"body":stamp+" · "+_counter_copy("게시처 미기록","Publisher not recorded")}]})
			groups["news"] = {"caption":_counter_copy("게시된 소식","Published news"),"detail_title":_counter_copy("선택 기사","Selected notice"),"rows":notices,"empty":_text("spatial.quiet")}
		"item_history":
			var item: Dictionary = state.items.get(selected,{})
			header = _counter_copy("물품 이력   /   ","Item history   /   ")+_text("b2.item."+str(item.get("def_id","")))
			var id := selected
			groups["item"] = {"caption":_counter_copy("같은 물품의 거래와 작업","Trades and work on this item"),"rows":[{"key":"history_"+id,"caption":_text("b2.item."+str(item.get("def_id",""))),"detail":_counter_copy("공개된 거래 사실과 당시 판단 기록","Disclosed trade facts and past assessments")}],"render":func(page:VBoxContainer)->void:_history_lines(page,id)}
	folio.open(header,groups,reading_scale,JSON.stringify([state.revision,reading_scale,counter_language,selected if drawer=="item_history" else ""]),counter_language)

## The existing bulletin already distinguishes public supply reports from
## the player's completed transactions. Preserve every source line, never
## turn the latter into a forecast or fabricate a market price.
func _market_document_rows(bulletin: String,day: int) -> Array:
	var rows: Array = []
	var lines := bulletin.split("\n",false)
	var index := 0
	while index<lines.size():
		var report: String = lines[index]
		var caption := _legacy_market_line(report,day)
		var sections: Array = [{"heading":_counter_copy("공급 공지","Supply notice"),"body":caption}]
		if index+1<lines.size() and (lines[index+1].begins_with("상점 거래장") or lines[index+1].begins_with("상점 전지 거래장")):
			sections.append({"heading":_counter_copy("상점의 실제 거래 기록","Shop transaction record"),"body":_legacy_market_line(lines[index+1],day)})
			index += 1
		rows.append({"key":"market_notice_"+str(rows.size()),"caption":caption,"metadata":_counter_copy("항구 납품 공지","Port delivery bulletin"),"sections":sections})
		index += 1
	return rows

func _legacy_market_line(line: String,day: int) -> String:
	if counter_language!="en": return line
	var terms := {
		"항구 납품 공지":"Port delivery bulletin",
		"전지 납품 지연":"Battery delivery delayed",
		"전지 정상 공급":"Normal battery deliveries",
		"상점 전지 거래장 · 전일까지":"Shop battery ledger · through the previous day",
		"누적 순매입":"Net purchases",
		"누적 순매출":"Net sales",
		"순거래량 변동 없음":"No net trade movement",
	}
	for token: String in terms: line = line.replace(token,terms[token])
	return line.replace("%d일차"%day,"Day %d"%day)

func _ledger_groups(v: Dictionary,state: Dictionary) -> Dictionary:
	var trade_rows: Array = []
	var inbound: Array = []
	var outbound: Array = []
	var contracts: Array = []
	var incoming := {"VKC":0,"USD":0}
	var outgoing := {"VKC":0,"USD":0}
	for entry: Dictionary in state.ledger:
		var paid: bool = entry.from=="player"
		if not paid and entry.to!="player": continue
		var money: Dictionary = entry.amounts
		var flow := outgoing if paid else incoming
		for currency: String in ["VKC","USD"]: flow[currency] += int(money[currency])
		var party := _record_alias(state,str(entry.to if paid else entry.from))
		var names := _receipt_items(state,entry.root_ids)
		var stamp := _counter_copy("%d일차","Day %d")%[int(entry.game_minutes/1440)+1]
		var amount := "%d VKC · %d USD"%[money.VKC,money.USD]
		var direction := _counter_copy("지출","Paid") if paid else _counter_copy("입금","Received")
		var facts := PackedStringArray([stamp+" · "+party,direction+" "+amount,names if not names.is_empty() else _counter_copy("물품 이체 기록 없음","No item transfer")])
		if not paid and not entry.root_ids.is_empty():
			for currency: String in ["VKC","USD"]:
				var basis: Variant = entry.basis[currency]
				if basis!=null: facts.append(_counter_copy("%s 원가 %d · 차액 %d","%s basis %d · difference %d")%[currency,int(basis),int(money[currency])-int(basis)])
				else: facts.append(currency+_counter_copy(" 원가 자료 부족"," basis unknown"))
		var sections: Array = [{"heading":_counter_copy("체결 전표","Settled transaction"),"body":facts[0]+"\n"+facts[2]},
			{"heading":_counter_copy("실제 결제","Actual payment"),"body":facts[1]}]
		if facts.size()>3:
			sections.append({"heading":_counter_copy("원가 및 차액","Cost and difference"),"body":"\n".join(facts.slice(3))})
		trade_rows.push_front({"key":"r_"+str(entry.event_id),"revision":int(entry.revision),"caption":stamp+" · "+party+" · "+direction+" "+amount+"\n"+names,"sections":sections})
	# The journal is the authority for all paid maintenance and terminal
	# stock losses, not only the original receiver prototype.
	var maintenance := {"VKC":0,"USD":0}
	var discarded_basis := {"VKC":0,"USD":0}
	var unknown_basis := {"VKC":0,"USD":0}
	if state.alpha_shop.profile.has("f3_composite_trial"):
		for event: Dictionary in state.object_events:
			if event.type not in ["discard","restore_item"]: continue
			if event.item_ids.is_empty(): continue
			var is_discard: bool = event.type=="discard"
			var title: String = (_counter_copy("폐기 · ","Discard · ") if is_discard else _counter_copy("정비 · ","Maintenance · "))+_receipt_items(state,event.item_ids)
			var cost: Dictionary = event.basis if is_discard else event.expenses
			var vk := str(cost.VKC) if cost.VKC!=null else _counter_copy("미상","Unknown")
			var usd := str(cost.USD) if cost.USD!=null else _counter_copy("미상","Unknown")
			var detail: String = title+"\n"+(_counter_copy("원가 손실","Basis loss") if is_discard else _counter_copy("실제 정비 비용","Actual repair expense"))+" · %s VKC / %s USD"%[vk,usd]
			var totals: Dictionary = discarded_basis if is_discard else maintenance
			for currency: String in ["VKC","USD"]:
				if cost[currency]==null: unknown_basis[currency]+=1
				else: totals[currency]+=int(cost[currency])
			# Discarded groups carry only their recorded aggregate basis.
			# Do not attribute that cost to each component or count it as cash.
			if event.item_ids.size()==1:
				var history: Dictionary = session.alpha_item_history(str(event.item_ids[0]))
				for offer: Dictionary in history.get("prior_offers",[]):
					detail+="\n"+_counter_copy("당시 제안 %d %s","Past offer %d %s")%[offer.amount,offer.currency]
					for fact: Dictionary in offer.facts:
						detail+="\n"+_text("b2.inspect."+str(fact.slot))+" · "+_fact_caption(fact.slot,fact.value)
			trade_rows.push_front({"key":"work_"+str(event.event_id),"revision":int(event.revision),"caption":title,"metadata":_counter_copy("기록 ID · ","Record ID · ")+str(event.event_id),"detail":detail})
	for transfer: Dictionary in state.alpha_shop.get("fx",{}).get("settlements",{}).values():
		var change := _counter_copy("%d %s 지급 · %d %s 수령","Paid %d %s · Received %d %s")%[transfer.give_amount,transfer.give_currency,transfer.receive_amount,transfer.receive_currency]
		var stamp := _counter_copy("%d일차 · 환전","Day %d · Exchange")%transfer.day
		var revision := 0
		for command: Dictionary in state.alpha_shop.commands:
			if command.action_id==transfer.event_id:
				revision=int(command.expected_revision)+1
				break
		trade_rows.push_front({"key":"fx_"+str(transfer.event_id),"revision":revision,"caption":stamp+" · "+change,"sections":[
			{"heading":_counter_copy("환전 전표","Exchange receipt"),"body":stamp+"\n"+_record_alias(state,str(transfer.counterparty))},
			{"heading":_counter_copy("실제 지급","Actually paid"),"body":"%d %s"%[transfer.give_amount,transfer.give_currency]},
			{"heading":_counter_copy("실제 수령","Actually received"),"body":"%d %s"%[transfer.receive_amount,transfer.receive_currency]}]})
		outgoing[transfer.give_currency] += int(transfer.give_amount)
		incoming[transfer.receive_currency] += int(transfer.receive_amount)
	trade_rows.sort_custom(func(left: Dictionary,right: Dictionary)->bool:
		if left.revision!=right.revision: return int(left.revision)>int(right.revision)
		return str(left.key)<str(right.key))
	var held_basis := {"VKC":0,"USD":0}
	var held_unknown := {"VKC":0,"USD":0}
	var held_count := 0
	for item: Dictionary in state.items.values():
		# Individually recorded basis, including attached components, once
		# each. Exclude collateral and any property held for another owner.
		if item.owner_id!="player" or item.custodian_id!="player": continue
		var location: Dictionary = item
		if not item.parent_id.is_empty():
			location=state.items.get(item.parent_id,{})
		# A nested item belongs to the stock totals only if its real host
		# chain ends in one of the two merchandise grids.
		var seen_hosts: Dictionary = {}
		while not location.is_empty():
			var grid: Dictionary = state.inventories.get(location.inventory,{})
			var host := str(grid.get("host_item",""))
			if host.is_empty(): break
			if seen_hosts.has(host):
				location={}
				break
			seen_hosts[host]=true
			location=state.items.get(host,{})
		if location.is_empty() or location.inventory not in ["player_stock","storefront_grid"] or location.owner_id!="player" or location.custodian_id!="player": continue
		held_count+=1
		for currency: String in ["VKC","USD"]:
			if item.basis[currency]==null: held_unknown[currency]+=1
			else: held_basis[currency]+=int(item.basis[currency])
	for job: Dictionary in v.services.entries:
		var title := _text("b2.item."+str(job.def_id))
		var status := _text("b2.service.status."+str(job.status))
		var sections: Array = [
			{"heading":_counter_copy("수탁 물품","Customer property"),"body":title+" · "+_record_alias(state,str(job.actor_id))},
			{"heading":_counter_copy("기한 및 상태","Due date and status"),"body":_counter_copy("%d일차 · %s","Day %d · %s")%[job.due_day,status]},
			{"heading":_counter_copy("약정 수리 대금","Agreed service fee"),"body":_document_money(job.fee)}
		]
		for settlement: Dictionary in state.alpha_shop.get("services",{}).get("settlements",[]):
			if settlement.job_id!=job.job_id: continue
			sections.append({"heading":_counter_copy("실제 인도 정산","Actual delivery settlement"),"body":_document_money(settlement.paid)})
		var work_id := str(state.alpha_shop.services.jobs.get(job.job_id,{}).get("work_action",""))
		for event: Dictionary in state.object_events:
			if event.event_id!=work_id or event.type!="restore_item" or job.item_id not in event.item_ids: continue
			sections.append({"heading":_counter_copy("실제 정비 지출","Actual repair expense"),"body":_document_money(event.expenses)})
			break
		var property_row: Dictionary = state.items.get(job.item_id,{})
		if not property_row.is_empty():
			sections.append({"heading":_counter_copy("현재 소유 및 보관","Current owner and custodian"),"body":_record_alias(state,str(property_row.owner_id))+" / "+_record_alias(state,str(property_row.custodian_id))})
		inbound.append({"key":"service_"+str(job.job_id),"caption":_record_alias(state,str(job.actor_id))+" · "+title+" · "+status,"sections":sections})
	for request: Dictionary in v.commissions.entries:
		var caption := _text("b2.commission.status."+str(request.status))
		inbound.append({"key":"request_"+str(request.request_id),"caption":_record_alias(state,str(request.actor_id))+" · "+caption,"sections":[{"heading":_counter_copy("의뢰 내용","Requested work"),"body":_text(request.text_key)},{"heading":_counter_copy("기한 및 상태","Due date and status"),"body":_counter_copy("%d일차 · %s","Day %d · %s")%[request.due_day,caption]}]})
	for id: String in state.alpha_shop.get("outbound",{}):
		var order: Dictionary = state.alpha_shop.outbound[id]
		var receipt := _outbound_receipt(state,id,order)
		outbound.append({"key":"order_"+id,"caption":receipt.caption,"sections":receipt.sections})
	for id: String in v.contracts:
		var offer: Dictionary = v.contracts[id]
		if v.phase=="CUSTOMER_ACTIVE" and v.active.actor_id!=offer.supplier: continue
		var status := _text("alpha.contract.status."+str(offer.status))
		contracts.append({"key":"contract_"+id,"caption":_record_alias(state,str(offer.supplier))+" · "+status,
			"sections":[{"heading":_text("alpha.contract.header"),"body":_record_alias(state,str(offer.supplier))+" · "+status},
				{"heading":_counter_copy("약정 금액","Agreed amount"),"body":_document_money(offer.price)},
				{"heading":_counter_copy("약정 기한","Agreed due date"),"body":_counter_copy("%d일차","Day %d")%offer.due_day}]})
	var pledge: Dictionary = state.alpha_shop.get("week_pawn",{})
	if pledge.get("status","available")!="available":
		contracts.push_front({"key":"pledge_receipt","caption":_counter_copy("담보 전표 · ","Pledge receipt · ")+_receipt_items(state,["WAT02"]),
			"render":func(page:VBoxContainer)->void:_pawn_folio(page,v,state)})
	var overview := [
		{"key":"ledger_cash_overview","caption":_counter_copy("현금 집계","Cash flows"),
			"render":func(page:VBoxContainer)->void:
				_ledger_total_heading(page)
				_board_line(page,"cash_in",_counter_copy("거래·환전 유입 · %d VKC / %d USD","Trade and FX inflow · %d VKC / %d USD")%[incoming.VKC,incoming.USD])
				_board_line(page,"cash_out",_counter_copy("거래·환전 유출 · %d VKC / %d USD","Trade and FX outflow · %d VKC / %d USD")%[outgoing.VKC,outgoing.USD])
				_board_line(page,"maintenance_total",_counter_copy("정비 지출 · %d VKC / %d USD","Maintenance expense · %d VKC / %d USD")%[maintenance.VKC,maintenance.USD])},
		{"key":"ledger_stock_overview","caption":_counter_copy("재고 원가 집계","Stock basis"),
			"render":func(page:VBoxContainer)->void:
				_ledger_total_heading(page)
				_board_line(page,"held_basis",_counter_copy("보유 재고 %d개 · 확인 원가 %d VKC / %d USD","Held stock %d objects · Known basis %d VKC / %d USD")%[held_count,held_basis.VKC,held_basis.USD])
				_board_line(page,"discarded_basis",_counter_copy("확인된 폐기 원가 손실 · %d VKC / %d USD","Known discarded stock basis · %d VKC / %d USD")%[discarded_basis.VKC,discarded_basis.USD])
				if held_unknown.VKC>0 or held_unknown.USD>0:
					_board_line(page,"held_unknown",_counter_copy("재고 원가 미상 · VKC %d개 / USD %d개","Unknown stock basis · VKC %d / USD %d")%[held_unknown.VKC,held_unknown.USD])
				if unknown_basis.VKC>0 or unknown_basis.USD>0:
					_board_line(page,"discarded_unknown",_counter_copy("원가 미상 기록 · VKC %d건 / USD %d건","Unknown basis records · VKC %d / USD %d")%[unknown_basis.VKC,unknown_basis.USD])},
	]
	return {
		"trades":{"caption":_counter_copy("거래","Trades"),"detail_title":_counter_copy("선택한 전표","Selected receipt"),"rows":trade_rows},
		"inbound":{"caption":_counter_copy("받은 의뢰","Incoming jobs"),"rows":inbound,"render":func(page:VBoxContainer)->void:
			if v.phase in ["OPEN_IDLE","EVENING_WORK"]: _add_b2_commission_actions(page,v)},
		"outbound":{"caption":_counter_copy("맡긴 의뢰","Outgoing jobs"),"rows":outbound},
		"contracts":{"caption":_counter_copy("계약·담보","Contracts & pledges"),"rows":contracts,"render":func(page:VBoxContainer)->void:
			if v.phase!="CUSTOMER_ACTIVE": _add_contract_actions(page,v,v.contracts.size()>1)},
		"overview":{"caption":_counter_copy("집계","Totals"),"detail_title":_counter_copy("상점 장부","Shop ledger"),"rows":overview},
	}

func _ledger_total_heading(page: VBoxContainer) -> void:
	var totals := _board_line(page,"ledger_totals_heading",_counter_copy("전체 장부 집계","All ledger totals"),true)
	totals.set_meta("document_heading",true)

func _pawn_folio(page: VBoxContainer,v: Dictionary,state: Dictionary) -> void:
	var pawn: Dictionary = state.alpha_shop.week_pawn
	if pawn.status=="available": return
	var title := _receipt_items(state,["WAT02"])
	var divider := HSeparator.new()
	page.add_child(divider)
	var heading := _board_line(page,"pledge_heading",_counter_copy("담보 전표","Pledge receipt"),true)
	heading.set_meta("document_heading",true)
	_board_line(page,"pledge",title+" · "+_text("week."+str(pawn.status)))
	_board_line(page,"pledge_party",_counter_copy("계약 상대 · ","Counterparty · ")+_record_alias(state,"G04"))
	_board_line(page,"pledge_principal",_counter_copy("약정 담보 원금 · %d VKC","Agreed principal · %d VKC")%WeekPawn.PRINCIPAL.VKC)
	_board_line(page,"pledge_terms",_counter_copy("약정 상환액 · %d VKC","Agreed repayment · %d VKC")%WeekPawn.REPAYMENT.VKC)
	_board_line(page,"pledge_due",_counter_copy("약정 기한 · %d일차","Agreed due date · Day %d")%pawn.due)
	var received := {"VKC":0,"USD":0}
	var paid := {"VKC":0,"USD":0}
	for event: Dictionary in pawn.events:
		if not event.has("amount"): continue
		var flow: Dictionary = paid if event.payer=="player" else received
		for currency: String in ["VKC","USD"]: flow[currency]+=int(event.amount[currency])
	_board_line(page,"pledge_actual_paid",_counter_copy("실제 지급 · ","Actually paid · ")+_document_money(paid))
	_board_line(page,"pledge_actual_received",_counter_copy("실제 상환 수령 · ","Repayment received · ")+_document_money(received))
	# Terms and executed cash are distinct. Forfeiture does not create a
	# second cash payment, and an extension does not count as repayment.
	for event: Dictionary in pawn.events:
		var stamp := _counter_copy("%d일차","Day %d")%event.day
		var caption := ""
		match str(event.kind):
			"week_pledge": caption=_counter_copy("담보 인수 · ","Pledge accepted · ")+_document_money(event.amount)
			"week_redeem": caption=_counter_copy("상환 및 반환 · ","Redeemed and returned · ")+_document_money(event.amount)
			"extension": caption=_counter_copy("기한 연장","Due date extended")
			"forfeited": caption=_counter_copy("미상환 귀속 · 추가 현금 변동 없음","Forfeiture · no additional cash movement")
		if not caption.is_empty(): _board_line(page,"pledge_event_"+str(event.action),stamp+" · "+caption)
	var pledge_item: Dictionary = state.items.get("WAT02",state.tombstones.get("WAT02",{}))
	var image := _article_texture(str(pledge_item.get("def_id","")),"inspection")
	if image:
		var specimen := TextureRect.new()
		specimen.name = "pledge_specimen"
		specimen.texture = image
		specimen.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		specimen.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		specimen.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		specimen.custom_minimum_size.y = 80
		specimen.mouse_filter = Control.MOUSE_FILTER_IGNORE
		page.add_child(specimen)
	if pawn.status=="pledged" and v.phase=="CLOSE_SETTLE" and v.day==pawn.due:
		_button(page,"week_redeem",_text("week.redeem"),func()->void:_submit("week_redeem"))
		if pawn.due==4: _button(page,"week_extend",_text("week.extend"),func()->void:_submit("week_extend"))

func _outbound_receipt(state: Dictionary,id: String,order: Dictionary) -> Dictionary:
	var status := _text("week."+str(order.status))
	var actor := _record_alias(state,str(order.actor_id))
	var sections: Array = [
		{"key":"order_status_"+id,"heading":_counter_copy("회수 의뢰 상태","Recovery order status"),"body":actor+" · "+status},
	]
	var payments := PackedStringArray()
	for payment: Dictionary in order.payments:
		var verb := _counter_copy("선금 지급","Advance paid") if payment.from=="player" else _counter_copy("환급 수령","Refund received")
		payments.append(_counter_copy("%d일차 · %s · %d %s","Day %d · %s · %d %s")%[payment.day,verb,payment.amount,payment.currency])
	if not payments.is_empty():
		sections.append({"key":"order_payments_"+id,"heading":_counter_copy("실제 지급 및 환급","Actual payments and refunds"),"body":"\n".join(payments)})
	var item_id := str(order.get("item_id",""))
	if order.status=="goods_offered" and not item_id.is_empty():
		sections.append({"key":"order_delivery_"+id,"heading":_counter_copy("인수 대기","Awaiting purchase"),"body":_receipt_items(state,[item_id])})
	elif order.status=="received" and not item_id.is_empty():
		for entry: Dictionary in state.ledger:
			if entry.visit_id!=order.get("visit_id","") or entry.to!="player" or item_id not in entry.root_ids: continue
			var label := _counter_copy("%d일차 · %s · 실제 지급 %s","Day %d · %s · Actually paid %s")%[int(entry.game_minutes/1440)+1,_receipt_items(state,[item_id]),_document_money(entry.amounts)]
			sections.append({"key":"order_delivery_"+id,"heading":_counter_copy("카운터 인수 전표","Counter purchase receipt"),"body":label})
			break
	return {"caption":actor+" · "+status,"sections":sections}

func _ledger_workspace(v: Dictionary,current: Dictionary) -> void:
	var ledger := preload("res://src/presentation/b3_ledger_spread.gd").new()
	place(ledger,62,126,1154,520)
	var rows: Array = []
	for entry: Dictionary in current.ledger:
		var names := _receipt_items(current,entry.root_ids)
		var amount := "%d VKC  /  %d USD"%[entry.amounts.VKC,entry.amounts.USD]
		var day := "D"+str(entry.day) if entry.has("day") else "날짜 미기록"
		var facts := PackedStringArray([day,names, _actor_label(entry.from)+" → "+_actor_label(entry.to),amount])
		if entry.from!="player" and entry.to=="player":
			for currency: String in ["VKC","USD"]:
				var basis: Variant = entry.basis[currency]
				if basis!=null: facts.append("원가 %d · 실현손익 %d %s"%[int(basis),int(entry.amounts[currency])-int(basis),currency])
				else: facts.append(currency+" 원가 자료 부족")
		rows.append({"key":str(entry.event_id),"caption":day+"   "+names+"   "+amount,"facts":"\n".join(facts)})
	var pages := ledger.open(current.wallets.player,rows,receipt_id)
	ledger.receipt_selected.connect(func(key:String)->void:receipt_id=key)
	if v.phase!="CUSTOMER_ACTIVE": _add_contract_actions(pages,v)
	for contract: Dictionary in v.contracts.values():
		if v.phase!="CUSTOMER_ACTIVE": break
		_board_line(pages,"contract_record",_text("alpha.contract.header")+" · "+_text("alpha.contract.status."+str(contract.status))+" · D"+str(contract.due_day))
	for job: Dictionary in v.services.entries:
		_board_line(pages,"service_record",_text("b2.service.receipt")%[_text("b2.item."+str(job.def_id)),job.due_day,job.fee.VKC,_text("b2.service.status."+str(job.status))])
	if v.phase in ["OPEN_IDLE","EVENING_WORK"]:
		_add_b2_commission_actions(pages,v)
	else:
		for request: Dictionary in v.commissions.entries:
			_board_line(pages,"commission_record",_text(request.text_key)+" · D"+str(request.due_day)+" · "+_text("b2.commission.status."+str(request.status)))
	var pawn: Dictionary = current.alpha_shop.week_pawn
	if pawn.status != "available":
		_board_line(pages,"pledge",_text("b2.item."+str(current.items.get("WAT02",current.get("tombstones",{}).get("WAT02",{})).get("def_id","watch")))+" · "+_text("week."+str(pawn.status))+" · D"+str(pawn.due))
		if pawn.status=="pledged" and v.phase=="CLOSE_SETTLE" and v.day==pawn.due:
			_button(pages,"week_redeem",_text("week.redeem"),func()->void:_submit("week_redeem"))
			if pawn.due==4: _button(pages,"week_extend",_text("week.extend"),func()->void:_submit("week_extend"))
	for order: Dictionary in current.alpha_shop.get("outbound",{}).values():
		_board_line(pages,"order",_text("week.order")%_text("week."+str(order.status)))
		for payment: Dictionary in order.payments:
			_board_line(pages,"p_"+str(payment.action_id),"D%d · %s → %s · %d %s"%[payment.day,_actor_label(payment.from),_actor_label(payment.to),payment.amount,payment.currency])

func _show_r2_book(v: Dictionary) -> void:
	# Preserve the 376-unit readable page plus the spine, outer margins and scrollbar.
	var book_rect := APPRAISAL_BOOK if zoom else Rect2(796,184,465,351)
	r2_book = r2_controls.mount(interaction,"r2_reference_desk",book_rect,func()->Control:
		var desk := R2Book.new()
		desk.closed.connect(func()->void:
			open_drawer("")
			var cover := interaction.get_node_or_null("notes") as Button
			if cover and cover.is_visible_in_tree(): cover.grab_focus())
		desk.page_requested.connect(func(index:int)->void:
			book_choice = true
			if book_tab==index: return
			sound.local_page()
			book_tab = index
			drawer_scroll = 0
			refresh())
		desk.ready.connect(func()->void:
			desk.scroll.get_v_scroll_bar().value_changed.connect(func(value:float)->void:
				if desk.is_visible_in_tree() and drawer=="notes": drawer_scroll = roundi(value)))
		return desk) as R2Book
	if r2_book_content_key!=_r2_book_key(v):
		_refresh_r2_book_body(r2_book.pages,v,drawer_scroll)
	motion_subjects["book"] = r2_book

func _r2_book_key(v: Dictionary) -> String:
	# Proposal ratio affects the live slip, not the reference or model leaf.
	var price_state := [offer_basis,offer_ratio,market_leaf] if book_tab==2 else []
	return JSON.stringify([reading_scale,counter_language,book_tab,counter_step,v.day,v.appraisal,price_state,reference_material,reference_variant])

func _refresh_r2_book_body(pages: VBoxContainer,v: Dictionary, offset: int) -> void:
	r2_book_content_key = _r2_book_key(v)
	_clear_layer(pages)
	r2_book.select_page(book_tab,reading_scale,counter_language,counter_step==CounterStep.NEGOTIATION)
	_book_body(pages,v)
	for button: Button in pages.find_children("*","Button",true,false):
		button.add_theme_font_size_override("font_size",roundi(16.0*reading_scale/100.0))
		button.autowrap_mode = TextServer.AUTOWRAP_OFF if button.has_meta("book_single_line") else TextServer.AUTOWRAP_WORD_SMART
		button.custom_minimum_size.y = maxf(44,button.custom_minimum_size.y)
		PaperProp.ink_action(button,button.toggle_mode and button.button_pressed,4.0 if button.has_meta("book_tab") else 8.0)
	for label: Label in pages.find_children("*","Label",true,false):
		label.autowrap_mode = TextServer.AUTOWRAP_OFF if label.has_meta("book_single_line") else TextServer.AUTOWRAP_WORD_SMART
		label.add_theme_font_size_override("font_size",roundi(16.0*reading_scale/100.0))
	drawer_scroll = offset
	r2_book.scroll.set_deferred("scroll_vertical",offset)

func _refresh_book(pages: VBoxContainer) -> void:
	if drawer!="notes" or not is_instance_valid(r2_book) or pages!=r2_book.pages: return
	var focus := get_viewport().gui_get_focus_owner()
	var local_id := str(focus.name) if focus and pages.is_ancestor_of(focus) else ""
	var offset := r2_book.scroll.scroll_vertical
	_refresh_r2_book_body(pages,session.alpha_view(),offset)
	if not local_id.is_empty():
		var replacement := pages.find_child(local_id,true,false) as Control
		if replacement: replacement.grab_focus.call_deferred()

func _book_body(pages: VBoxContainer,v: Dictionary) -> void:
	match book_tab:
		0:
			_book_chapter(pages,_counter_copy("품목 색인","Model index"))
			_model_page(pages)
		1: _surface_page(pages,v)
		2:
			_book_chapter(pages,_counter_copy("값을 참고할 때","Price references"))
			_price_page(pages,v)
	for label in pages.find_children("*","Label",true,false):
		label.add_theme_color_override("font_color",Color("#322e28"))

func _model_page(pages: VBoxContainer) -> void:
	var entries: Dictionary = Art.ITEMS.reference_entries()
	for model: String in Art.ITEMS.model_art: entries[model] = _text("b2.item."+model)
	if _human_playtest_ux():
		for model: String in session.public_model_index(): entries[model] = _text("b2.item."+model)
		for model: String in entries: entries[model] = _text("b2.item."+model)
	# Include the actual known trial model without duplicating its art key in the general index.
	for card: Dictionary in session.alpha_view().appraisal.cards:
		if card.slot=="identity" and (_human_playtest_ux() or str(card.value).begins_with("f3_")):
			entries[str(card.value)] = _text("b2.item."+str(card.value))
	var keys := PackedStringArray()
	if index_group<0:
		for card: Dictionary in session.alpha_view().appraisal.cards:
			if card.slot=="identity" and entries.has(str(card.value)): keys.append(str(card.value))
		if not keys.is_empty(): _board_line(pages,"known_index",desk_copy.known)
		elif _human_playtest_ux():
			# Show public reference entries, never the hidden specimen identity.
			for model: String in entries: keys.append(model)
	else:
		for model: String in entries:
			var group := 1 if model.begins_with("food_") else (2 if model.begins_with("medical_") else (3 if model.begins_with("utility_") else 0))
			if group==index_group: keys.append(model)
	if _human_playtest_ux():
		keys.sort()
		index_page = clampi(index_page,0,maxi(0,ceili(keys.size()/3.0)-1))
	var groups := GridContainer.new()
	groups.columns = 2
	pages.add_child(groups)
	for group in range(4):
		var link := Button.new()
		link.name = "model_group_"+str(group)
		link.text = ["Other","Food","Medical","Utilities"][group] if counter_language=="en" else str(desk_copy.groups[group])
		groups.add_child(link)
		link.pressed.connect(func()->void:
			index_group=group
			index_page=0
			reference_model=""
			_refresh_book(pages))
	var strips := HBoxContainer.new()
	pages.add_child(strips)
	for k in range(index_page*3,mini(index_page*3+3,keys.size())):
		var model := keys[k]
		var tile := Button.new()
		tile.name = "guide_"+model
		tile.custom_minimum_size = Vector2(0,78)
		tile.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		tile.icon = _article_texture(model,"inspection")
		if _human_playtest_ux() and tile.icon==null:
			tile.text = _counter_copy("그림 없음","No image")
		tile.expand_icon = true
		tile.tooltip_text = str(entries[model])
		_paper_face(tile,model==reference_model)
		var leaf := VBoxContainer.new()
		leaf.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		strips.add_child(leaf)
		leaf.add_child(tile)
		var nameplate := Label.new()
		nameplate.text = str(entries[model])
		nameplate.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		leaf.add_child(nameplate)
		tile.pressed.connect(func()->void:
			reference_model=model
			_refresh_book(pages))
	if keys.size()>3:
		_button(pages,"next_models","›  %d / %d"%[index_page+1,ceili(keys.size()/3.0)],func()->void:
			index_page=(index_page+1)%ceili(keys.size()/3.0)
			_refresh_book(pages))
	if not reference_model.is_empty():
		var plate := TextureRect.new()
		plate.texture = _article_texture(reference_model,"inspection")
		plate.custom_minimum_size = Vector2(0,112)
		plate.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		plate.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		plate.mouse_filter = Control.MOUSE_FILTER_IGNORE
		pages.add_child(plate)
		if _human_playtest_ux() and plate.texture==null:
			_board_line(pages,"model_image_unavailable",_counter_copy("이 모델의 참고 그림은 아직 없습니다.","No reference image is available for this model."))
		var features := PackedStringArray()
		for source: Dictionary in preload("res://src/domain/alpha_card_trade.gd").config().specimen_sources:
			if source.def_id != reference_model: continue
			var doc: Variant = JSON.parse_string(FileAccess.get_file_as_string(source.path))
			if not doc is Dictionary: continue
			for tool: Dictionary in doc.get("profiles",{}).get(reference_model,{}).get("tools",[]):
				var feature := _text("b2.inspect."+str(tool.id))
				if feature not in features: features.append(feature)
		var guide := CampaignCatalog.model_reference(reference_model)
		if not guide.is_empty():
			_board_line(pages,"catalog_guide_heading",_counter_copy("모델 참고 · 실물 확인 필요","Model reference · inspect the actual article"),true)
			var materials := {"metal":"Metal","plastic":"Plastic","paper":"Paper","fabric":"Fabric","glass":"Glass"} if counter_language=="en" else {"metal":"금속","plastic":"플라스틱","paper":"종이","fabric":"직물","glass":"유리"}
			var material := str(materials.get(guide.surface_family,_counter_copy("미확정","Not specified")))
			_board_line(pages,"catalog_guide_surface",_counter_copy("참고 외부 재질 · %s","Reference exterior material · %s")%material)
			if _human_playtest_ux() and not str(guide.surface_family).is_empty():
				var family := str(guide.surface_family)
				_button(pages,"compare_model_surface",_counter_copy("이 재질의 손상 표본 보기","Compare wear for this material"),func()->void:
					reference_material = family
					book_tab = 1
					book_choice = true
					drawer_scroll = 0
					refresh())
			_board_line(pages,"catalog_guide_size",_counter_copy("기본 점유 · %d × %d칸","Base footprint · %d × %d cells")%[guide.width,guide.height])
			features.append(_text("b2.inspect.identity"))
			if not guide.surface_family.is_empty():
				features.append(_text("b2.inspect.wear_detail"))
			if guide.function_check:
				features.append(_text("b2.inspect.function_detail"))
			_board_line(pages,"catalog_guide_work",_counter_copy("가상 작업장 정비 대상 모델","Model supported by fictional workshop") if guide.workshop_supported else _counter_copy("별도 정비 대상 아님","Not a workshop repair model"))
			_board_line(pages,"catalog_guide_limit",_counter_copy("도감은 개체 상태·진위·내용물 안전성·실제 가격을 보증하지 않습니다.","Reference does not certify condition, authenticity, contents, safety or actual price."))
		if not features.is_empty(): _board_line(pages,"reference_features",_counter_copy("확인할 항목 · ","Checks · ")+", ".join(features))
		if Art.ITEMS.model_art.has(reference_model) or (_human_playtest_ux() and reference_model in session.public_model_index()):
			_button(pages,"record_model",_counter_copy("이 모델로 추정","Select as my model hypothesis"),func()->void:
				private_model = reference_model
				_refresh_book(pages))
	if not private_model.is_empty():
		_button(pages,"clear_model",_counter_copy("내 가설 · ","My hypothesis · ")+_text("b2.item."+private_model)+"  ×",func()->void:
			private_model = ""
			_refresh_book(pages))

func _book_chapter(pages: VBoxContainer,title: String) -> void:
	var heading := _board_line(pages,"leaf_title",title,true)
	heading.add_theme_color_override("font_color",Color("#56402e"))

func _surface_page(pages: VBoxContainer,v: Dictionary) -> void:
	if counter_step==CounterStep.NEGOTIATION:
		_book_chapter(pages,_counter_copy("손님의 말과 건넨 근거","Claims and shared evidence"))
		_spoken_facts(pages,v.appraisal)
		if v.appraisal.get("customer_claims",[]).is_empty() and not v.appraisal.cards.any(func(card: Dictionary)->bool: return card.get("ever_disclosed",false)):
			_board_line(pages,"no_public_notes",_counter_copy("기록된 주장이나 공개한 근거가 없습니다.","No claims or shared evidence recorded."))
		return
	var leaf := SurfaceLeaf.new()
	pages.add_child(leaf)
	leaf.bind(reference_material,reference_variant,counter_language)
	leaf.plate_requested.connect(func(family:String,variant:int)->void:
		if family!=reference_material or variant!=reference_variant: sound.local_page()
		reference_material = family
		reference_variant = variant
		_refresh_book(pages))
	var a: Dictionary = v.appraisal
	var choices: Dictionary = preload("res://src/domain/alpha_card_trade.gd").SURFACE_CHOICES
	var judgments: Dictionary = a.surface_judgments
	var grades := [_counter_copy("보류","Defer"),_counter_copy("경미","Light"),_counter_copy("보통","Medium"),_counter_copy("심함","Heavy")]
	var exterior: Array = choices.exterior
	var grade_row := HBoxContainer.new()
	grade_row.add_theme_constant_override("separation",2)
	var exterior_label := Label.new()
	exterior_label.text = _counter_copy("외관","Wear")
	exterior_label.set_meta("book_single_line",true)
	grade_row.add_child(exterior_label)
	pages.add_child(grade_row)
	for i in range(exterior.size()):
		var value := str(exterior[i])
		_book_option(grade_row,"exterior_"+value,grades[i],value==judgments.get("exterior","unknown"),func()->void:
			_record_hypothesis("exterior",value))
		grade_row.get_child(i+1).set_meta("book_tab",true)
		grade_row.get_child(i+1).set_meta("book_single_line",true)
	var saved := str(judgments.get("material","unknown"))
	var material_row := HBoxContainer.new()
	pages.add_child(material_row)
	var sample_name := SurfaceLeaf.material_name(reference_material,counter_language)
	var write_caption := _counter_copy("재질 판단 · ","Guess: ")+sample_name
	_book_option(material_row,"material_write",write_caption,saved==reference_material,func()->void:
		_record_hypothesis("material",reference_material))
	var write_button := material_row.get_child(0) as Button
	write_button.tooltip_text = _counter_copy("현재 재질 판단 · ","Current material guess · ")+SurfaceLeaf.material_name(saved,counter_language)
	write_button.size_flags_stretch_ratio = 2.0
	_book_option(material_row,"material_hold",_counter_copy("보류","Defer"),saved=="unknown",func()->void:
		_record_hypothesis("material","unknown"))
	for control: Button in material_row.get_children():
		control.set_meta("book_single_line",true)
		control.set_meta("book_tab",true)
	for guess: Dictionary in a.get("hypotheses",[]):
		var slot: String = guess.slot
		_book_chapter(pages,_counter_copy("내 기능 판단 · ","My function assessment · ")+_tool_caption(slot))
		var functional := HBoxContainer.new()
		pages.add_child(functional)
		_book_option(functional,"guess_"+slot+"_serviceable",_counter_copy("사용 가능","Usable"),guess.judgment=="serviceable",func()->void:
			_record_hypothesis(slot,"serviceable"))
		_book_option(functional,"guess_"+slot+"_inoperable",_counter_copy("불가","Faulty"),guess.judgment=="inoperable",func()->void:
			_record_hypothesis(slot,"inoperable"))
		_book_option(functional,"guess_"+slot+"_unknown",_counter_copy("보류","Defer"),guess.judgment=="unknown",func()->void:
			_record_hypothesis(slot,"unknown"))

func _record_hypothesis(slot: String,value: String) -> void:
	var a: Dictionary = session.alpha_view().appraisal
	if not a.is_empty() and a.surface_judgments.get(slot,"unknown")!=value:
		_submit("alpha_hypothesis",{"slot":slot,"judgment":value})

func _book_option(row: HBoxContainer,id: String,caption: String,selected_now: bool,apply: Callable) -> void:
	var option := Button.new()
	option.name = id
	option.text = caption
	option.custom_minimum_size = Vector2(44,44)
	option.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	option.toggle_mode = true
	option.set_pressed_no_signal(selected_now)
	option.pressed.connect(func()->void:
		option.set_pressed_no_signal(selected_now)
		apply.call())
	row.add_child(option)

func _spoken_facts(pages: VBoxContainer,a: Dictionary) -> void:
	if not a.get("customer_claims",[]).is_empty():
		_book_chapter(pages,_counter_copy("손님 주장 · 확인 전 정보","Customer claims · unverified statements"))
	for claim: Dictionary in a.get("customer_claims",[]):
		_board_line(pages,"claim_"+str(claim.claim_key),_counter_copy("손님 주장 · ","Customer claim · ")+_text(claim.text_key))
		if claim.can_challenge:
			_button(pages,"query_"+str(claim.claim_key),_counter_copy("확인한 단서로 되묻기","Challenge with observed evidence"),func()->void:_submit("alpha_claim_challenge",{"claim_key":claim.claim_key}))
	if a.get("cards",[]).any(func(fact:Dictionary)->bool:return fact.ever_disclosed):
		_book_chapter(pages,_counter_copy("이미 공개한 관찰 근거","Previously shared observations"))
	for fact: Dictionary in a.get("cards",[]):
		if fact.ever_disclosed:
			var slot: String = fact.slot
			var kind := "alpha_statement_retract" if fact.public_active else "alpha_statement_reaffirm"
			_board_line(pages,"shared_"+slot,_counter_copy("공개 중 · ","Active · ")+_card_caption(fact) if fact.public_active else _counter_copy("철회됨 · ","Withdrawn · ")+_card_caption(fact))
			_button(pages,"spoken_"+slot,(_counter_copy("공개 진술 철회 · ","Withdraw · ") if fact.public_active else _counter_copy("진술 재확인 · ","Reaffirm · "))+_text(fact.text_key),func()->void: _submit(kind,{"slot":slot}))

func _price_page(pages: VBoxContainer,v: Dictionary) -> void:
	var a: Dictionary = v.appraisal
	var currency: String = str(a.offer_currency)
	if counter_step==CounterStep.APPRAISAL:
		_known_price(pages,a,int(v.day))
		_history_lines(pages,str(a.item_id))
		return
	var actual := _public_offer_basis(v)
	if not actual.is_empty():
		var action_id := "customer_bid" if actual.source=="public_quote" else "basis_posted"
		_button(pages,action_id,_basis_caption(actual)+_counter_copy(" 적용"," · Use"),func()->void: _choose_offer_basis(actual))
	_book_chapter(pages,_counter_copy("내가 선택한 제안 기준","My selected offer basis"))
	_board_line(pages,"basis_status",_basis_caption(offer_basis),true)
	if v.has("market_bulletin"):
		_button(pages,"market_leaf",_counter_copy("지역 시장 공지 접기","Hide regional notices") if market_leaf else _counter_copy("지역 시장 공지 펼치기","Show regional notices"),func()->void:
			market_leaf = not market_leaf
			_refresh_book(pages))
	var updated := _updated_offer_basis(v)
	if not updated.is_empty():
		_board_line(pages,"basis_update_notice",_counter_copy("새 평가 ","New assessment ")+_basis_caption(updated)+_counter_copy(" · 현재 제안 기준 유지 중"," · Current basis unchanged"))
		var apply_update := _button(pages,"basis_update",_counter_copy("새 평가 적용 · 비율 유지","Apply assessment · keep ratio"),func()->void: _apply_updated_basis(updated))
		apply_update.disabled = RatioQuote.amount(updated,offer_ratio)<=0
	var known := _known_offer_basis(v)
	if not known.is_empty():
		_button(pages,"basis_known",_counter_copy("내 감정가 적용 · %d %s","Use my estimate · %d %s")%[known.amount,currency],func()->void: _choose_offer_basis(known))
	# These are dated/provisional public catalogue candidates. Choosing one
	# does not identify the actual hidden model. No default is selected.
	var catalog := _public_offer_catalog(a)
	for slot: Dictionary in catalog.get("slots",[]):
		if slot.get("effect")!="base": continue
		for candidate: Dictionary in slot.get("candidates",[]):
			var base := RatioQuote.catalog_basis(catalog,candidate,str(a.surface_judgments.get("exterior","unknown")),currency)
			if base.is_empty(): continue
			_button(pages,"basis_catalog_"+str(candidate.id),(_counter_copy("도감 평가 · ","Guide assessment · ") if base.get("judgment","unknown")!="unknown" else _counter_copy("도감 참고 · ","Guide reference · "))+str({"selvar_r18":"셀바르 R18","selvar_r18s":"셀바르 R18S","meridian_12":"메리디언 12","meridian_12a":"메리디언 12A"}.get(str(candidate.id),_text(str(candidate.label_key))))+" · %d %s"%[base.amount,currency],func()->void: _choose_offer_basis(base))
	if market_leaf and v.has("market_bulletin"): _board_line(pages,"market_notice",v.market_bulletin)
	_board_line(pages,"provisional_caption",_counter_copy("내 임시 평가액 · 자료 부족 시 직접 판단 (시세 아님)","My provisional valuation · personal judgment, not a market price"))
	var provisional := Label.new()
	provisional.name = "provisional_amount"
	provisional.text = "%d %s"%[provisional_amount,currency]
	pages.add_child(provisional)
	for magnitude: int in [1,10,100,1000]:
		var row := HBoxContainer.new()
		pages.add_child(row)
		for delta: int in [-magnitude,magnitude]:
			var adjust := Button.new()
			adjust.name = "provisional_"+("minus_" if delta<0 else "plus_")+str(absi(delta))
			adjust.text = "%+d"%delta
			adjust.custom_minimum_size.y = 44
			adjust.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			row.add_child(adjust)
			adjust.pressed.connect(func()->void:
				provisional_amount = clampi(provisional_amount+delta,1,RatioQuote.MAX_AMOUNT)
				provisional.text = "%d %s"%[provisional_amount,currency])
	_button(pages,"basis_provisional",_counter_copy("내 임시 평가액 적용","Use my provisional valuation"),func()->void:
		_choose_offer_basis(RatioQuote.basis({},currency,{"kind":"personal_provisional","source":"player","amount":provisional_amount,"currency":currency})))
	_known_price(pages,a,int(v.day))
	_history_lines(pages,str(a.item_id))

func _phone_workspace(v: Dictionary) -> void:
	if v.phase!="EVENING_WORK": return
	var state: Dictionary = session.snapshot()
	var contacts: Array = []
	for contact: Dictionary in v.contacts:
		var actor := str(contact.actor_id)
		var alias := _record_alias(state,actor)
		contacts.append({"actor":actor,"alias":alias,"caption":alias+"\n"+_counter_copy("%d일차에 교환","Exchanged on day %d")%int(contact.acquired_day)})
	var options: Array = []
	for option: Dictionary in v.get("outbound_options",[]):
		options.append({"id":str(option.id),"actor":str(option.actor),"command":str(option.command),"body":_text(option.label)})
	var receipts: Dictionary = {}
	for id: String in state.alpha_shop.get("outbound",{}):
		var order: Dictionary = state.alpha_shop.outbound[id]
		var orders: Array = receipts.get(order.actor_id,[])
		orders.append(_outbound_receipt(state,id,order))
		receipts[order.actor_id] = orders
	var phone := workspaces.mount(interaction,"r2_phone_workspace",Rect2(0,0,1280,720),_make_phone_desk) as PhoneDesk
	phone_view = phone
	phone.populate(contacts,options,receipts,phone_contact,int(state.revision),reading_scale,counter_language)
	if not hint.is_empty() or not _message.is_empty(): words(_visible_notice(),783,587,442,74,16)

func _make_phone_desk() -> PhoneDesk:
	var phone := PhoneDesk.new()
	phone.mouse_filter = Control.MOUSE_FILTER_IGNORE
	phone.selected_contact.connect(func(actor:String)->void: phone_contact=actor)
	phone.confirm_order.connect(func(actor:String,id:String,command:String,revision:int)->void:
		var view: Dictionary = session.alpha_view()
		if view.phase!="EVENING_WORK" or revision!=int(session.snapshot().revision) or not view.get("outbound_options",[]).any(func(now:Dictionary)->bool:return now.id==id and now.actor==actor and now.command==command):
			hint=_counter_copy("의뢰 조건이 바뀌었습니다. 전표를 다시 확인하세요.","The order terms changed. Review the slip again.")
			refresh()
			return
		hint=""
		_submit(command,{"request_id":id})
		if not _blocked and int(session.snapshot().revision)==revision+1:
			phone.finish_preview(actor,id))
	return phone

func _observation_line(card: Dictionary) -> String:
	var slot := str(card.slot)
	var caption := _card_caption(card)
	if slot in SurfaceVisuals.SLOTS:
		var face := _counter_copy("뒷면","Back") if card.get("surface_side","front")=="back" else _counter_copy("앞면","Front")
		return "%s · %s · %s"%[face,_tool_caption(slot),caption]
	return "%s · %s"%[_tool_caption(slot),caption]

func _card_caption(card: Dictionary) -> String:
	var caption := _fact_caption(str(card.slot),card.value)
	if not card.get("surface_current",true):
		caption = _counter_copy("이전 관찰 · ","Earlier observation · ")+caption
	return caption

func _fact_caption(slot: String,value: Variant) -> String:
	var fact := str(value)
	if slot in ["f3_part_a","f3_part_b"]:
		var module_name := _counter_copy("모듈 A","Module A") if slot=="f3_part_a" else _counter_copy("모듈 B","Module B")
		var status := _counter_copy("확인 불가","Undetermined")
		if fact=="serviceable": status = _counter_copy("작동 신호 확인","Working in this check")
		if fact=="inoperable": status = _counter_copy("작동 이상 확인","Fault in this check")
		return module_name+" · "+status
	if slot in SurfaceVisuals.SLOTS:
		var sample: Dictionary = SurfaceVisuals.observed([{"slot":slot,"value":value}],slot,0)
		if not sample.is_empty(): return str(sample.caption_en if counter_language=="en" else sample.caption)
		return _counter_copy("확대 관찰 기록","Surface observation")
	for prefix: String in ["b2.value.","b2.item."]:
		if _strings.has(prefix+fact): return _text(prefix+fact)
	return fact

func _price_band_text(band: Dictionary,currency: String) -> String:
	var bounds: String = str(band.low) if band.low==band.high else "%d–%d"%[band.low,band.high]
	return _counter_copy("%s %s · D%d–D%d · %d건","%s %s · D%d–D%d · %d records")%[bounds,currency,band.first_day,band.last_day,band.count]

func _known_price(pages: VBoxContainer,appraisal: Dictionary,day: int) -> void:
	var history: Dictionary = session.alpha_item_history(str(appraisal.item_id),last_visit)
	var known: Dictionary = KnownEstimate.evaluate(history,appraisal,private_model,day)
	if known.estimate.is_empty():
		_board_line(pages,"personal_estimate",_counter_copy("내 감정 추정가 · 자료 부족","My estimate · insufficient records"))
	else:
		for currency: String in ["VKC","USD"]:
			if known.estimate.has(currency):
				_board_line(pages,"estimate_"+currency,_counter_copy("내 감정 추정가 · ","My estimate · ")+_price_band_text(known.estimate[currency],currency))
		_board_line(pages,"estimate_basis",_counter_copy("내 상점 장부 · 모델·판단·공개 단서가 일치한 과거 개별 매각 표본. 미확인 상태·현재 수요는 미반영.","Shop ledger · past individual sales with matching model, assessment and disclosed facts. Excludes unknown condition and current demand."))
	for currency: String in ["VKC","USD"]:
		if known.reference.has(currency):
			_board_line(pages,"known_"+currency,_counter_copy("과거 동일 물품 매각 · ","Past sales of the same article · ")+_price_band_text(known.reference[currency],currency))
	if known.reference.is_empty():
		_board_line(pages,"known_empty",_counter_copy("과거 동일 물품 개별 매각 기록 없음","No recorded individual sale of the same article"))
	elif known.omitted>0:
		_board_line(pages,"known_omitted",_counter_copy("최근 표시된 기록 기준 · 이전 기록 제외","Based on displayed recent records; earlier records excluded"))
	_board_line(pages,"market_source",_counter_copy("크라벤스크 D%d · 지역 예상 매각 범위 · 시장 자료 부족","Kravensk D%d · Regional sale range · Insufficient market data")%day)

func _history_lines(pages: VBoxContainer,id: String) -> void:
	var history: Dictionary = session.alpha_item_history(id,last_visit)
	_board_line(pages,"history_heading",_counter_copy("공개 거래 이력 · 최근 거래부터","Public trade history · newest first"),true)
	if history.records.is_empty(): _board_line(pages,"empty_history",_counter_copy("기록된 거래가 없습니다.","No recorded trades."))
	for row: Dictionary in history.records:
		var label := _counter_copy("매입","Purchase") if row.direction=="purchase" else _counter_copy("판매","Sale")
		var amounts: Variant = row.get("amounts")
		var price := "%d VKC / %d USD"%[amounts.VKC,amounts.USD] if amounts is Dictionary else _counter_copy("개별 체결가 미기록","Individual price not recorded")
		_board_line(pages,"record_"+str(row.event_id),"D%d · %s · %s"%[int(row.minute/1440)+1,label,price])
		var sheet: Dictionary = row.get("offer_reference",{})
		if not sheet.is_empty():
			var count: int = sheet.get("facts",[]).size()
			count += sheet.get("statement_basis",[]).filter(func(event:Dictionary)->bool:return event.statement_kind=="fact").size()
			_board_line(pages,"sheet_"+str(row.event_id),_counter_copy("실제 체결에 연결된 제안 · 공개 단서 %d건","Settled offer · %d disclosed facts")%count)
			for fact: Dictionary in sheet.get("facts",[]):
				var key := "b2.inspect."+str(fact.get("slot",""))
				if _strings.has(key): _board_line(pages,"historical_fact",_text(key)+" · "+_fact_caption(str(fact.slot),fact.get("value","")))
			for event: Dictionary in sheet.get("statement_basis",[]):
				var caption := _history_statement_caption(event)
				if not caption.is_empty(): _board_line(pages,"settled_statement",caption)
	var past: Array = history.prior_offers
	if r2_review_mode:
		_board_line(pages,"past_appraisal_heading",_counter_copy("당시의 제안과 내 판단","Past offers and assessments"),true)
		if past.is_empty(): _board_line(pages,"empty_appraisal",_counter_copy("이전 제안 기록이 없습니다.","No previous offers."))
	for offer: Dictionary in past:
		var response := _counter_copy("수락","Accepted") if offer.response=="accepted" else _counter_copy("거절","Declined")
		_board_line(pages,"past_offer",_counter_copy("당시 가격 제안 · %d %s · %s","Past offer · %d %s · %s")%[offer.amount,offer.currency,response])
		var terms := {"metal":"Metal","plastic":"Plastic","paper":"Paper","fabric":"Fabric","glass":"Glass","minimal":"Minimal","moderate":"Moderate","severe":"Severe"} if counter_language=="en" else {"metal":"금속","plastic":"플라스틱","paper":"종이","fabric":"직물","glass":"유리","minimal":"경미","moderate":"보통","severe":"심함"}
		for group: String in offer.assessment:
			_board_line(pages,"past_guess",(_counter_copy("당시 내 재질 추정 · ","Past material assessment · ") if group=="material" else _counter_copy("당시 내 외관 추정 · ","Past wear assessment · "))+str(terms.get(offer.assessment[group],_counter_copy("보류","Undecided"))))
		if not offer.assessment.is_empty():
			var known := PackedStringArray()
			for slot: String in offer.observed_slots: known.append(_text("b2.inspect."+slot))
			_board_line(pages,"past_basis",_counter_copy("당시 확인한 단서 · ","Facts observed then · ")+(_counter_copy("없음","None") if known.is_empty() else ", ".join(known)))
		for fact: Dictionary in offer.facts:
			_board_line(pages,"past_fact",_text("b2.inspect."+str(fact.slot))+" · "+_fact_caption(fact.slot,fact.value)+(" · "+(_counter_copy("관찰 후 변경 기록 없음","No recorded change since observation") if fact.current else _counter_copy("이전 관찰 · 재확인 필요","Past observation · recheck required")) if fact.has("current") else ""))
		for event: Dictionary in offer.get("statement_basis",[]):
			var caption := _history_statement_caption(event)
			if not caption.is_empty(): _board_line(pages,"past_statement",caption)
	for work: Dictionary in history.get("work_records",[]):
		var action_name := str(work.kind)
		var work_names := {"attach":"Component attached","detach":"Component detached","restore_item":"Restoration","discard":"Discard"} if counter_language=="en" else {"attach":"구성품 결합","detach":"구성품 분리","restore_item":"재생·정비 작업","discard":"폐기"}
		var title: String = work_names.get(action_name,_counter_copy("구성 또는 정비","Composition or maintenance"))
		var related := str(work.get("related_item_id",""))
		var names := _receipt_items(session.snapshot(),[related]) if not related.is_empty() else ""
		_board_line(pages,"work_"+str(work.event_id),_counter_copy("작업 기록 · ","Work record · ")+title+(" · "+names if not names.is_empty() else ""))
		if work.has("expense"): _board_line(pages,"work_cost",_counter_copy("정비 비용 · %s VKC / %s USD","Repair cost · %s VKC / %s USD")%[work.expense.VKC,work.expense.USD])
		if work.has("group_size"): _board_line(pages,"work_loss",_counter_copy("폐기 %d개 · ","Discarded %d · ")%work.group_size+(_counter_copy("%s VKC 손실","%s VKC loss")%work.loss.VKC if work.loss is Dictionary else _counter_copy("묶음 원가 손실","Group basis loss")))
	if r2_review_mode:
		_board_line(pages,"claim_boundary",_counter_copy("미확인 주장","Unverified claims"),true)
		_board_line(pages,"claim_data",_counter_copy("현재 물품 이력에는 확인되지 않은 주장 기록이 제공되지 않습니다.","Unverified claims are not included in this item history."))
	if int(history.get("omitted",0))>0: _board_line(pages,"older",_counter_copy("이전 거래는 전체 장부에서 확인","Older trades are in the full ledger"))
	if int(history.get("work_omitted",0))>0: _board_line(pages,"older_work",_counter_copy("이전 작업 기록 일부 생략","Some older work records omitted"))

func _history_statement_caption(_event: Dictionary) -> String:
	return ""

func _receipt_items(state: Dictionary, roots: Array) -> String:
	var names := PackedStringArray()
	for id: String in roots:
		var item: Dictionary = state.items.get(id,state.get("tombstones",{}).get(id,{}))
		if item.has("def_id"): names.append(_text("b2.item."+str(item.def_id)))
	return ", ".join(names)

func _workspace_action(id: String,caption: String,rect: Rect2,callback: Callable) -> Button:
	if not r2_review_mode:
		return action(id,caption,rect.position.x,rect.position.y,rect.size.x,rect.size.y,callback)
	var button := workspaces.button(interaction,id,rect,caption,callback)
	button.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	button.add_theme_font_size_override("font_size",roundi(16.0*reading_scale/100.0))
	return button

func _queue_inventory_drop(kind: String,destination: Variant,data: Variant) -> void:
	if not _inventory_cell_valid(data) or not inventory_drop.is_empty(): return
	var state: Dictionary = session.snapshot()
	var item: Dictionary = state.items.get(selected,{})
	if item.is_empty() or item.inventory!=data.get("origin"): return
	if kind=="attach":
		if drawer!="stock" or storage!="player_stock" or session.alpha_view().phase!="EVENING_WORK" or not destination is Dictionary: return
		if data.has("detach") or data.get("revision",-1)!=state.revision or destination.get("child_id")!=data.get("item"): return
		var live: Dictionary = session.composition_options(str(destination.get("root_id","")),"player_stock")
		var allowed := false
		for slot: Dictionary in live.get("slots",[]):
			if slot.get("attach",[]).has(destination):
				allowed = true
				break
		if not allowed: return
	inventory_drop = {"kind":kind,"value":destination,"item":selected,"revision":state.revision,"storage":storage,"detach":data.get("detach",{})}
	_flush_inventory_drop.call_deferred()

func _flush_inventory_drop() -> void:
	if inventory_drop.is_empty() or get_viewport().gui_is_dragging(): return
	var drop := inventory_drop
	inventory_drop = {}
	if _blocked or _leaving_title or drawer!="stock" or selected!=drop.item or storage!=drop.storage: return
	if session.snapshot().revision!=drop.revision: return
	match str(drop.kind):
		"cell":
			if drop.detach.is_empty():
				_place_selection(drop.value)
			else:
				var payload := _detachment_at(drop.detach,drop.value)
				if not payload.is_empty():
					_work_pick.clear()
					_preview("spatial_detach",payload)
		"tab":
			_work_pick.clear()
			storage = str(drop.value)
			draft.clear()
			refresh()
		"attach":
			var payload: Dictionary = drop.value
			selected = str(payload.root_id)
			_work_pick.clear()
			_preview("spatial_attach",payload)

func _attachment_rejection(root_id: String, child_id: String, revision: int) -> String:
	if drawer!="stock" or storage!="player_stock" or session==null: return ""
	var state: Dictionary = session.snapshot()
	if int(state.revision)!=revision or not state.items.has(child_id): return ""
	if state.items[child_id].inventory!="player_stock": return ""
	var result: Dictionary = session.spatial_action_preview("spatial_attach",{"actor":"player","root_id":root_id,"child_id":child_id})
	if result.get("ok",false): return _counter_copy("이 부품은 다른 자리에 맞습니다.","This component fits another slot.")
	if result.get("error") in ["attach_permission","composition_permission","spatial_evening"]:
		for id: String in [root_id,child_id]:
			var member: Dictionary = state.items.get(id,{})
			if member.get("protected",false): return _counter_copy("보호 물품은 장착 작업에 사용할 수 없습니다.","Protected stock cannot be used for attachment.")
			if not str(member.get("reservation_id","")).is_empty(): return _counter_copy("예약된 물품은 장착 작업에 사용할 수 없습니다.","Reserved stock cannot be used for attachment.")
	if counter_language=="en":
		return str({"inventory_placement":"Not enough room for the assembled article.","composition_compatibility":"Incompatible component.","duplicate_component":"The slot is already occupied.","attach_permission":"Attachment is not permitted now.","composition_permission":"No authority to work on this article.","spatial_evening":"Work on shop-owned stock in the evening.","spatial_work_permission":"This article cannot be worked on in stock."}.get(result.get("error",""),"Attachment is not permitted now."))
	return str({
		"inventory_placement":"조립 뒤 본체가 놓일 빈 칸이 부족합니다.",
		"composition_compatibility":"이 본체에 맞지 않는 부품입니다.",
		"duplicate_component":"같은 자리에 이미 부품이 있습니다.",
		"attach_permission":"지금은 이 부품을 장착할 수 없습니다.",
		"composition_permission":"이 본체를 정비할 권한이 없습니다.",
		"spatial_evening":"저녁에 상점 소유품으로 작업할 수 있습니다.",
		"spatial_work_permission":"이 물품은 창고에서 작업할 수 없습니다."
	}.get(result.get("error",""),"지금은 이 부품을 장착할 수 없습니다."))

func _inventory_cell_valid(data: Variant) -> bool:
	if not data is Dictionary or data.get("item")!=selected: return false
	if not data.has("detach"): return data.get("revision",session.snapshot().revision)==session.snapshot().revision
	return storage=="player_stock" and session.alpha_view().phase=="EVENING_WORK" and data.get("revision")==session.snapshot().revision

func _detachment_at(candidate: Dictionary,target: Vector2i) -> Dictionary:
	if candidate.get("root_id")!=selected or candidate.get("inventory")!=storage: return {}
	var payload := candidate.duplicate(true)
	payload.x = target.x
	payload.y = target.y
	return payload

func _inventory_origin() -> Vector2:
	return Vector2(47,153) if not _product_art().is_empty() else Vector2(76,160)

func _inventory_cell(spec: Dictionary) -> float:
	if not _product_art().is_empty():
		return minf(70.0,minf(690.0/float(spec.width),405.0/float(spec.height)))
	return minf(64.0,630.0/float(spec.width))

func _inventory_grid_art(s: Dictionary) -> void:
	if not r2_review_mode: return
	var grid: Dictionary = s.inventories.get(storage,{})
	if grid.is_empty(): return
	var origin := _inventory_origin()
	var cell := _inventory_cell(grid)
	var rim := paper(origin.x-10,origin.y-11,grid.width*cell+20,grid.height*cell+20,Color("#68513d"))
	rim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var bed := paper(origin.x-6,origin.y-7,grid.width*cell+12,grid.height*cell+12,Color("#282721"))
	bed.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var detail := paper(730,143,507,534,Color("#393026ec"))
	detail.mouse_filter = Control.MOUSE_FILTER_IGNORE

func _pixel_grid_button(button: Button, texture: Texture2D) -> void:
	button.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	var inset := StyleBoxTexture.new()
	inset.texture = texture
	button.add_theme_stylebox_override("normal",inset)
	var highlighted := inset.duplicate() as StyleBoxTexture
	highlighted.modulate_color = Color(1.22,1.20,1.13)
	button.add_theme_stylebox_override("hover",highlighted)
	button.add_theme_stylebox_override("pressed",highlighted)

func _stock_crop(texture: Texture2D) -> Texture2D:
	if texture==null or texture is AtlasTexture: return texture
	if not inventory_art_crops.has(texture):
		var crop: Texture2D = texture
		var pixels := texture.get_image()
		if pixels and not pixels.is_empty() and (not pixels.is_compressed() or pixels.decompress()==OK):
			var area := pixels.get_used_rect()
			if area.has_area() and area.size!=pixels.get_size():
				var atlas := AtlasTexture.new()
				atlas.atlas = texture
				atlas.region = area
				crop = atlas
		inventory_art_crops[texture] = crop
	return inventory_art_crops[texture] as Texture2D

func _mark_cells(area: Rect2i,cell_size: float,kind: int,id: String) -> Control:
	var mark := PlacementMark.new()
	mark.name = id
	mark.kind = kind
	mark.cell_size = cell_size
	var origin := _inventory_origin()
	place(mark,origin.x+area.position.x*cell_size,origin.y+area.position.y*cell_size,area.size.x*cell_size,area.size.y*cell_size)
	return mark

func _inventory_sprite(parent: Control,texture: Texture2D,bounds: Vector2,turned: bool) -> void:
	var sprite := parent.get_node_or_null("ItemArt") as Sprite2D
	if not sprite:
		sprite = Sprite2D.new()
		sprite.name = "ItemArt"
		sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		parent.add_child(sprite)
	sprite.texture = _stock_crop(texture)
	if not sprite.texture: return
	var art_size := sprite.texture.get_size()
	if turned: art_size = Vector2(art_size.y,art_size.x)
	var capacity := (bounds-Vector2(10,10)).max(Vector2.ONE)
	var fit := minf(capacity.x/art_size.x,capacity.y/art_size.y)
	if not _product_art().is_empty() and fit>=1.0:
		# Grid items can shrink below a source pixel when the footprint demands it.
		# In available space, keep a whole logical pixel scale for the artwork.
		fit = floorf(fit)
	sprite.scale = Vector2.ONE*fit
	sprite.position = bounds*0.5
	sprite.rotation = PI*0.5 if turned else 0.0

func _inventory(v: Dictionary,s: Dictionary) -> void:
	var pixel_art := _product_art()
	if not _work_pick.is_empty() and (_work_pick.revision!=s.revision or _work_pick.root!=selected or v.phase!="EVENING_WORK"):
		_work_pick.clear()
	_inventory_grid_art(s)
	placement_hint = words("",76,121,640,28,14)
	var grids := ["player_stock","storefront_grid","service_grid","pawn_grid"]
	for n: int in range(grids.size()):
		var destination: String = grids[n]
		if s.inventories.has(destination):
			var title := _storage_caption(destination)
			if not pixel_art.is_empty():
				if destination=="storefront_grid": title = _counter_copy("매대","Shelf")
				elif destination=="player_stock": title = _counter_copy("창고","Stock")
			var tab := _workspace_action("tab_"+destination,title,Rect2(76+n*165,77,152,44),func()->void:
				_work_pick.clear()
				storage = destination
				refresh())
			tab.tooltip_text = _storage_caption(destination)
			if r2_review_mode or destination==storage: _paper_face(tab,destination==storage)
			if destination==storage: tab.text = "▸ "+title
			tab.set_drag_forwarding(Callable(),func(_at:Vector2,data:Variant)->bool:
				return _inventory_cell_valid(data) and not data.has("detach"),func(_at:Vector2,data:Variant)->void:
				if r2_review_mode:
					_queue_inventory_drop("tab",destination,data)
				else:
					storage = destination
					draft.clear()
					refresh())
	var spec: Dictionary = s.inventories[storage]
	var cell := _inventory_cell(spec)
	var origin := _inventory_origin()
	var cell_texture: Texture2D = pixel_art.TRAY_CELL as Texture2D if not pixel_art.is_empty() and v.phase=="EVENING_WORK" else (pixel_art.CELL as Texture2D if not pixel_art.is_empty() else null)
	for y: int in range(int(spec.height)):
		for x: int in range(int(spec.width)):
			var target := Vector2i(x,y)
			var button := _workspace_action("cell_%d_%d"%[x,y],"",Rect2(origin.x+x*cell,origin.y+y*cell,cell-2,cell-2),func()->void: _place_selection(target))
			if cell_texture: _pixel_grid_button(button,cell_texture)
			if not button.has_meta("inventory_hover"):
				button.set_meta("inventory_hover",true)
				button.mouse_entered.connect(func()->void: _hover_inventory_cell(target))
				button.mouse_exited.connect(_clear_hover)
			button.set_drag_forwarding(Callable(),func(_at:Vector2,data:Variant)->bool:
				if not _inventory_cell_valid(data): return false
				if r2_review_mode: _hover_inventory_cell(target,data.get("detach",{}))
				return true,func(_at:Vector2,data:Variant)->void:
					if r2_review_mode: _queue_inventory_drop("cell",target,data)
					else: _place_selection(target))
	for id: String in s.items:
		var item: Dictionary = s.items[id]
		if item.inventory != storage or not item.parent_id.is_empty(): continue
		var dims: Array = session.spatial_dimensions(id)
		var w := int(dims[1] if item.rotated else dims[0])
		var h := int(dims[0] if item.rotated else dims[1])
		var token := _workspace_action("stock_"+id,"",Rect2(origin.x+item.x*cell,origin.y+item.y*cell,cell*w-2,cell*h-2),func()->void:
			if not _work_pick.is_empty():
				if _work_pick.detach.is_empty():
					_pick_work_input(id)
				else:
					_place_selection(Vector2i(item.x,item.y))
				return
			if rx3_choose_cell and not selected.is_empty() and selected!=id:
				_place_selection(Vector2i(item.x,item.y))
				return
			rx3_choose_cell = false
			draft.clear()
			selected = id
			rotated = item.rotated
			refresh())
		if r2_review_mode or id==selected: _paper_face(token,id==selected)
		var texture: Texture2D = _article_texture(str(item.def_id),"stock",id)
		token.icon = null if r2_review_mode else texture
		if r2_review_mode: _inventory_sprite(token,texture,token.size,item.rotated)
		motion_subjects["stock_"+id] = token
		token.expand_icon = true
		token.tooltip_text = _text("b2.item."+str(item.def_id))
		if not pixel_art.is_empty():
			token.tooltip_text += " · %d×%d"%[w,h]
			if not item.reservation_id.is_empty():
				token.tooltip_text += " · "+_text("spatial.locked")
			elif item.protected:
				token.tooltip_text += " · "+_counter_copy("보호품","Protected")
			elif item.owner_id!="player" or item.custodian_id!="player":
				token.tooltip_text += " · "+_counter_copy("고객 소유품","Customer property")
		if texture == null: token.text = token.tooltip_text
		token.set_drag_forwarding(func(_at:Vector2)->Variant:
			if not draft.is_empty(): return null
			_work_pick.clear()
			inventory_drag_selection = selected
			inventory_drag_turn = rotated
			rx3_choose_cell = false
			selected = id
			rotated = item.rotated
			drag_origin = token
			token.self_modulate = Color(1,1,1,0.42)
			var bounds := token.size*stage.scale
			if r2_review_mode:
				var preview := Control.new()
				preview.size = bounds
				preview.mouse_filter = Control.MOUSE_FILTER_IGNORE
				_inventory_sprite(preview,texture,bounds,rotated)
				if texture==null:
					var caption := Label.new()
					caption.text = token.tooltip_text
					caption.size = bounds
					caption.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
					caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
					caption.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
					caption.mouse_filter = Control.MOUSE_FILTER_IGNORE
					preview.add_child(caption)
				token.set_drag_preview(preview)
				inventory_drag_preview = preview
			else:
				var preview := TextureRect.new()
				preview.texture = texture
				preview.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
				preview.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
				preview.custom_minimum_size = bounds
				preview.mouse_filter = Control.MOUSE_FILTER_IGNORE
				token.set_drag_preview(preview)
			return {"item":id,"origin":item.inventory,"revision":int(s.revision)},func(at:Vector2,data:Variant)->bool:
				if not r2_review_mode or not _inventory_cell_valid(data): return false
				_hover_inventory_cell(Vector2i(item.x,item.y)+Vector2i((at/cell).floor()),data.get("detach",{}))
				return true,func(at:Vector2,data:Variant)->void:
					_queue_inventory_drop("cell",Vector2i(item.x,item.y)+Vector2i((at/cell).floor()),data))
	if r2_review_mode:
		var original: Dictionary = s.items.get(selected,{})
		if original.get("inventory")==storage and str(original.get("parent_id","")).is_empty():
			var footprint: Array = session.spatial_dimensions(selected)
			if footprint.size()==2:
				var cell_count := Vector2i(footprint[1],footprint[0]) if original.rotated else Vector2i(footprint[0],footprint[1])
				_mark_cells(Rect2i(Vector2i(original.x,original.y),cell_count),cell,PlacementMark.Kind.ORIGIN,"inventory_origin")
		var occupied := 0
		for id: String in s.items:
			var row: Dictionary = s.items[id]
			if row.inventory!=storage or not str(row.parent_id).is_empty(): continue
			var footprint: Array = session.spatial_dimensions(id)
			if footprint.size()==2: occupied += int(footprint[0])*int(footprint[1])
		var grid_caption := _counter_copy("%d×%d 보관 격자","%d×%d storage grid")%[spec.width,spec.height]
		var occupancy := _counter_copy("사용 %d / %d칸","Occupied %d / %d cells")%[occupied,int(spec.width)*int(spec.height)]
		if not pixel_art.is_empty():
			words(grid_caption+"  ·  "+occupancy,47,568,681,34,15).name = "inventory_capacity"
		else:
			words(grid_caption,76,557,642,34,16)
			words(occupancy,76,596,642,34,16).name = "inventory_capacity"
	if not s.items.has(selected) or s.items[selected].inventory not in grids or not str(s.items[selected].parent_id).is_empty():
		selected = ""
		draft.clear()
		words(_counter_copy("물건을 골라 살펴보세요.","Select an article to inspect."),760,211,400,84)
		if r2_review_mode:
			var help := words(_counter_copy("물건을 선택한 뒤 빈 칸에 놓거나 다른 보관함 탭으로 옮길 수 있습니다. 변경은 확정 전까지 적용되지 않습니다.","Select an article, then move it to an empty cell or another storage tab. Confirm to apply changes."),760,307,410,150,16)
			help.name="inventory_empty_help"
		return
	var item: Dictionary = s.items[selected]
	var history: Dictionary = session.alpha_item_history(selected,last_visit)
	var condition := _counter_copy("기능 관찰 기록 없음","No function observation recorded")
	for row: Dictionary in history.records:
		var known := false
		for fact: Dictionary in row.get("offer_reference",{}).get("facts",[]):
			if fact.slot in ["condition_detail","function_detail"]:
				condition = _counter_copy("거래 당시 기능 · ","Function at trade · ")+_fact_caption(str(fact.slot),fact.value)
				known = true
				break
		if known: break
	if not pixel_art.is_empty():
		words(condition,47,595,681,31,14).name = "rx3_stock_observation"
		if not _work_pick.is_empty():
			var detach: Dictionary = _work_pick.detach
			var instruction := _counter_copy("창고에서 장착할 부품 선택","Choose a stock part to fit")
			if not detach.is_empty():
				var part_name := _text("b2.item."+str(s.items[detach.child_id].def_id))
				var footprint := _footprint_caption(session.spatial_dimensions(str(detach.child_id)),bool(detach.get("rotated",false)))
				instruction = _counter_copy("%s · %s · 놓을 칸 선택","%s · %s · Choose a cell")%[part_name,footprint]
			words(instruction,355,618,357,55,15).name = "rx33_work_pick"
			_workspace_action("rx33_cancel_pick",_counter_copy("선택 취소","Cancel selection"),Rect2(47,626,295,44),func()->void:
				_work_pick.clear()
				refresh())
		elif draft.is_empty():
			var choose_cell := _workspace_action("rx3_place_on_grid",_counter_copy("배치 취소","Cancel placement") if rx3_choose_cell else _counter_copy("배치할 칸 선택","Choose destination"),Rect2(47,626,303,44),func()->void:
				rx3_choose_cell = not rx3_choose_cell
				refresh())
			_paper_face(choose_cell,rx3_choose_cell)
			if rx3_choose_cell:
				words(_counter_copy("이동할 칸을 누르세요.","Tap the destination cell."),361,630,348,42,15).name = "rx3_tap_destination"
	elif r2_review_mode:
		words(condition+" · "+_counter_copy("거래 이력 %d건","%d trade records")%(history.records.size()+int(history.omitted)),76,634,642,35,16)
	else:
		words(condition+"   /   거래 이력 %d건"%(history.records.size()+int(history.omitted)),76,560,642,42,16)
	var docket_open := not pixel_art.is_empty() and not draft.is_empty()
	var article := _text("b2.item."+str(item.def_id))
	var title := words(article,746,128 if docket_open else 140,314 if docket_open else 448,59 if docket_open else 49)
	title.name = "inventory_selected_name"
	title.max_lines_visible = 2
	var work_texture: Texture2D = _article_texture(str(item.def_id),"inspection",selected)
	var integrated_bench: bool = not pixel_art.is_empty() and v.phase=="EVENING_WORK" \
		and storage=="player_stock" and item.inventory=="player_stock"
	var active_bench := integrated_bench and draft.is_empty()
	var bench_area := Rect2(740,187,478,253) if active_bench else Rect2(746,189,448,102)
	var bench := paper(bench_area.position.x,bench_area.position.y,bench_area.size.x,bench_area.size.y,Color("#292d26"))
	bench.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if not pixel_art.is_empty():
		var backdrop := pixel_art.CELL as Texture2D
		if v.phase=="EVENING_WORK":
			backdrop = pixel_art.WORK_MAT as Texture2D if active_bench else pixel_art.TRAY_CELL as Texture2D
		var bed := pic(backdrop,bench_area.position.x,bench_area.position.y,bench_area.size.x,bench_area.size.y,true)
		bed.name = "rx3_article_bed"
		if not active_bench: bed.modulate = Color("#b7b6a5")
	if work_texture!=null and r2_review_mode and not draft.is_empty() and draft.result.get("ok",false) and draft.kind in ["spatial_attach","spatial_detach"] and s.items.has(str(draft.payload.get("child_id",""))):
		_component_visual_preview(s,work_texture)
	elif work_texture!=null:
		var extent := 103.0 if active_bench else 91.0
		if active_bench:
			paper(895,291,170,8,Color("#161a1599")).mouse_filter = Control.MOUSE_FILTER_IGNORE
		var image := pic(_stock_crop(work_texture),765,194,410,extent)
		image.name = "inventory_specimen"
		motion_subjects["work"] = image
	else:
		var unavailable := words(_counter_copy("제품 이미지 준비 중","Article image unavailable"),760,215,418,44,16)
		unavailable.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	if not docket_open:
		var property_bounds := Rect2(740,493,478,132) if active_bench else Rect2(740,292,478,154)
		_inventory_property(s,item,v,property_bounds if not pixel_art.is_empty() else Rect2(740,292,478,103))
	var pick_detach: Dictionary = _work_pick.get("detach",{})
	var orientation := _counter_copy("배치 방향 · ","Orientation · ")+("90°" if item.rotated else "0°")+(" → "+("90°" if rotated else "0°") if rotated!=item.rotated else "")
	if not pick_detach.is_empty():
		orientation = _counter_copy("부품 회전 · ","Turn part · ")+("90°" if pick_detach.get("rotated",false) else "0°")
	var rotation_area := Rect2(746,446 if active_bench else 397,226 if r2_review_mode else 400,44)
	var compact_rotate := not pixel_art.is_empty() and not active_bench
	if compact_rotate:
		rotation_area = Rect2(1071,129,141,49)
	var rotation_caption := orientation
	if compact_rotate:
		title.size.x = 314
		rotation_caption = ("90°" if rotated else "0°")+"  ↻"
	var rotation := _workspace_action("rotate",rotation_caption,rotation_area,func()->void:
		if _turn_work_pick():
			refresh()
			return
		draft.clear()
		rotated = not rotated
		refresh())
	rotation.tooltip_text = orientation
	if not draft.is_empty():
		var pending: Dictionary = draft.payload
		var target_storage := str(pending.get("inventory","storefront_grid" if draft.kind=="alpha_display" else "player_stock"))
		if target_storage==storage and pending.has("x") and pending.has("y") and draft.kind in ["alpha_display","alpha_withdraw_display","spatial_move","spatial_detach"]:
			# A detached civilian component occupies its own footprint, not the parent footprint.
			var preview_id := str(pending.child_id) if draft.kind=="spatial_detach" else selected
			var dims: Array = session.spatial_dimensions(preview_id)
			var preview_rotated := bool(pending.get("rotated",false))
			if dims.size()==2:
				var footprint := Vector2i(int(dims[1] if preview_rotated else dims[0]),int(dims[0] if preview_rotated else dims[1]))
				var visible := Rect2i(int(pending.x),int(pending.y),footprint.x,footprint.y).intersection(Rect2i(0,0,int(spec.width),int(spec.height)))
				if visible.has_area():
					var mark := _mark_cells(visible,cell,PlacementMark.Kind.DESTINATION if draft.result.ok else PlacementMark.Kind.BLOCKED,"inventory_destination")
					if draft.result.ok: _placement_silhouette(mark,s.items[preview_id],preview_id,preview_rotated)
		var projected: Dictionary = draft.result.get("body_after",{})
		if r2_review_mode and draft.result.ok and projected.get("inventory","")==storage and projected.get("item_id","")==selected:
			var area := Rect2i(int(projected.x),int(projected.y),int(projected.width),int(projected.height))
			_mark_cells(area,cell,PlacementMark.Kind.DESTINATION,"inventory_body_after")
		var summary := _work_label(draft.kind)
		if draft.kind=="spatial_discard":
			var loss:Dictionary=session.discard_preview(selected)
			var basis: Dictionary = loss.get("basis",{})
			var vk := str(basis.VKC) if basis.get("VKC")!=null else _counter_copy("미상","Unknown")
			var usd := str(basis.USD) if basis.get("USD")!=null else _counter_copy("미상","Unknown")
			summary=_counter_copy("영구 폐기 %d개 · 원가 %s VKC / %s USD 손실","Discard %d objects · Basis loss %s VKC / %s USD")%[pending.confirmed_ids.size(),vk,usd]
		var part_id := str(pending.get("child_id",""))
		if s.items.has(part_id):
			var part: Dictionary = s.items[part_id]
			summary += " · "+_text("b2.item."+str(part.def_id))
			if draft.kind=="spatial_attach" and part.inventory==storage and draft.result.ok:
				var dims: Array = session.spatial_dimensions(part_id)
				if dims.size()==2:
					var footprint := Vector2i(int(dims[1] if part.rotated else dims[0]),int(dims[0] if part.rotated else dims[1]))
					_mark_cells(Rect2i(Vector2i(int(part.x),int(part.y)),footprint),cell,PlacementMark.Kind.ORIGIN,"inventory_part_origin")
		if r2_review_mode:
			if docket_open:
				var footer := _inventory_work_order(s,item,pending,summary)
				_draft_controls(746,615,"confirm_work",footer)
			else:
				_inventory_preview_card(s,pending,summary)
				_draft_controls(746,615,"confirm_work")
		else:
			words(summary,746,455,445,38)
			_draft_controls(746,506,"confirm_work")
	elif r2_review_mode and v.phase=="OPEN_IDLE" and item.inventory=="player_stock" and storage=="player_stock" and item.owner_id=="player" and item.custodian_id=="player" and not item.protected and item.reservation_id.is_empty():
		var display_help := words(_counter_copy("외부 매대 · 판매할 물품 배치","Display shelf · Place goods for sale"),746,460,444,51,16)
		display_help.name="stock_display_help"
		_workspace_action("preview_shelf_move",_counter_copy("매대 배치 미리보기","Preview shelf placement"),Rect2(746,520,448,44),func()->void:_preview_storage_move("storefront_grid"))
	elif selected in v.displayed_items and storage=="storefront_grid":
		var tag: Dictionary = Alpha.displayed_ask(s,selected)
		words(_counter_copy("매대 표시가 · ","Shelf price · ")+("%d %s"%[tag.amount,tag.currency] if not tag.is_empty() else _counter_copy("미설정","Not set")),746,461,435,40)
		if v.phase in ["OPEN_IDLE","EVENING_WORK"]:
			var slip := preload("res://scenes/app/spatial_price_slip.tscn").instantiate() as HBoxContainer
			place(slip,746,515,420,48)
			var amount := slip.get_node("Amount") as LineEdit
			var currency := slip.get_node("Currency") as OptionButton
			var apply_button := slip.get_node("Apply") as Button
			amount.placeholder_text = _counter_copy("표시가","Price")
			if tag_draft.get("item") != selected or tag_draft.get("source") != tag:
				tag_draft = {"item":selected,"source":tag.duplicate(),"amount":str(tag.get("amount","")),"currency":str(tag.get("currency","VKC"))}
			amount.text = tag_draft.amount
			amount.text_changed.connect(func(value:String)->void: tag_draft.amount=value)
			currency.add_item("VKC")
			currency.add_item("USD")
			currency.select(1 if tag_draft.currency=="USD" else 0)
			currency.item_selected.connect(func(index:int)->void: tag_draft.currency=currency.get_item_text(index))
			apply_button.text = _counter_copy("가격표 갱신","Update price")
			apply_button.pressed.connect(func()->void:
				if amount.text.is_valid_int() and int(amount.text)>0:
					_submit("alpha_reprice_display",{"item_id":selected,"amount":int(amount.text),"currency":currency.get_item_text(currency.selected)}))
			if r2_review_mode:
				_workspace_action("preview_stock_move",_counter_copy("창고 회수 미리보기","Preview stock return"),Rect2(746,572,420,44),func()->void:_preview_storage_move("player_stock"))
	elif v.phase=="EVENING_WORK" and item.inventory=="player_stock" and storage=="player_stock":
		_inventory_work(s,selected,item,active_bench)
	if draft.is_empty() and v.phase=="EVENING_WORK" and item.status=="custody_service" and storage==item.inventory:
		for job: Dictionary in v.services.entries:
			if job.get("item_id")!=selected: continue
			if not pixel_art.is_empty():
				var due_day: int = int(job.get("recovery_day",0)) if job.status=="overdue_custody" else int(job.due_day)
				var status := _text("b2.service.status."+str(job.status))
				var handover := _counter_copy("반환 %d일차 · 약정 공임 %s","Return D%d · Agreed fee %s")%[due_day,_document_money(job.fee)] if due_day>0 else _counter_copy("약정 공임 %s","Agreed fee %s")%_document_money(job.fee)
				var work_ticket := _paper_reading("notes",Rect2(740,446,478,90),"rx32_custody_reading")
				work_ticket.line("rx3_custody_status",status,roundi(15.0*reading_scale/100.0))
				work_ticket.line("rx31_custody_handover",handover,roundi(14.0*reading_scale/100.0))
			if job.can_repair:
				var repair_y := 540 if not pixel_art.is_empty() else 459
				_workspace_action("b2_service_repair",_text("b2.service.repair"),Rect2(746,repair_y,448,66),func()->void:
					_preview("alpha_service_repair",{"job_id":job.job_id,"item_id":selected}))
	_workspace_action("item_history",_counter_copy("물품 이력","Item history"),Rect2(746,630 if r2_review_mode else 611,212,44),func()->void:open_drawer("item_history")).visible = not r2_review_mode or draft.is_empty()
	if draft.is_empty() and v.phase=="EVENING_WORK" and item.inventory=="player_stock" and s.alpha_shop.profile.has("f3_composite_trial"):
		var disposal:Dictionary=session.alpha_discard_preview(selected)
		if not disposal.is_empty():
			_workspace_action("f3_discard",_counter_copy("물품 폐기","Discard item"),Rect2(966,630 if r2_review_mode else 611,212,44),func()->void:_preview("spatial_discard",disposal.payload))
	if not _message.is_empty(): words(_visible_notice(),47 if not pixel_art.is_empty() else 74,673 if not pixel_art.is_empty() else (645 if r2_review_mode else 608),680 if not pixel_art.is_empty() else 650,43 if not pixel_art.is_empty() else 55,14 if not pixel_art.is_empty() else 16)

func _inventory_property_lines(state: Dictionary,item: Dictionary) -> Dictionary:
	var location := _storage_caption(str(item.inventory))
	var owner := _record_alias(state,str(item.owner_id))
	var custodian := _record_alias(state,str(item.custodian_id))
	var rights := _counter_copy("소유 %s · 보관 %s","Owner %s · Custodian %s")%[owner,custodian]
	var belongs_to_shop: bool = item.owner_id=="player"
	var basis := _basis_values(item.basis)
	var cost := _text("spatial.basis")%basis if belongs_to_shop else _counter_copy("고객 소유품","Customer property")
	var permission := _text("spatial.locked") if not str(item.reservation_id).is_empty() else ""
	var lines := {
		"inventory_location": _counter_copy("현재 보관 · ","Stored in · ")+location,
		"inventory_custody": rights
	}
	lines["inventory_basis" if belongs_to_shop else "inventory_property"] = cost
	if item.inventory!=storage:
		lines["inventory_viewing"] = _counter_copy("보고 있는 보관함 · ","Viewing · ")+_storage_caption(storage)
	if not permission.is_empty():
		lines["inventory_reserved"] = permission+(" · "+_counter_copy("보호품","Protected") if item.protected else "")
	elif item.protected:
		lines["inventory_protected"] = _counter_copy("보호품","Protected")
	return lines

func _inventory_property(state: Dictionary,item: Dictionary,v: Dictionary,area: Rect2) -> ReadingSheet:
	var lines := _inventory_property_lines(state,item)
	var sheet := _paper_reading("card",area,"inventory_property_reading")
	var points := roundi(14.0*reading_scale/100.0)
	for id: String in lines: sheet.line(id,str(lines[id]),points)
	if not _product_art().is_empty() and draft.is_empty():
		_inventory_options(sheet,state,item,v,points)
	return sheet

func _inventory_options(sheet: ReadingSheet,state: Dictionary,item: Dictionary,v: Dictionary,points: int) -> void:
	if item.owner_id!="player" or item.custodian_id!="player": return
	if item.protected or not str(item.reservation_id).is_empty(): return
	if item.inventory not in ["player_stock","storefront_grid"]: return
	var posted: Dictionary = Alpha.displayed_ask(state,selected) if selected in v.displayed_items else {}
	var sale := _counter_copy("현상 판매 · 매수 제안 없음","Sell as is · no buyer offer")
	if not posted.is_empty():
		sale = _counter_copy("현상 판매 · 게시가 %d %s","Sell as is · posted at %d %s")%[posted.amount,posted.currency]
	sheet.line("rx34_sale_option",sale,points)
	for request: Dictionary in v.commissions.entries:
		if request.status in ["accepted","ready"] and (request.get("item_id")==selected or selected in request.get("reserve_options",[])):
			sheet.line("rx34_order_option",_counter_copy("맡은 의뢰 · 보수 %s · %d일차까지","Accepted order · fee %s · due D%d")%[_document_money(request.price),request.due_day],points)
			break

func _paper_reading(form: String, area: Rect2, id: String) -> ReadingSheet:
	var paper_slip := _desk_paper(form,area)
	paper_slip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sheet := ReadingSheet.new()
	sheet.name = id
	paper_slip.add_child(sheet)
	sheet.position = Vector2(15,5)
	sheet.size = area.size-Vector2(30,10)
	return sheet

## Show only the real selected component and its validated planned slot change.
## Never draw a fabricated repaired texture or expose condition from a preview.
func _component_visual_preview(state: Dictionary,body: Texture2D) -> void:
	var child_id := str(draft.payload.child_id)
	var part: Dictionary = state.items[child_id]
	var texture: Texture2D = _article_texture(str(part.def_id),"inspection",child_id)
	var base_image := pic(_stock_crop(body),756,198,112,84)
	base_image.name = "inventory_specimen"
	motion_subjects["work"] = base_image
	for index in range(2):
		var x := 879.0+index*160.0
		var heading := words(_counter_copy("현재","Before") if index==0 else _counter_copy("예정","Preview"),x,193,145,25,12)
		heading.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		heading.name = "component_preview_before" if index==0 else "component_preview_after"
		var occupied: bool = (draft.kind=="spatial_detach" and index==0) or (draft.kind=="spatial_attach" and index==1)
		var tray: Control = paper(x,222,145,62,Color("#364139") if occupied else Color("#22241f"))
		var pixel_art := _product_art()
		if not pixel_art.is_empty():
			tray = pic(pixel_art.TRAY_CELL,x,222,145,62,true)
			tray.modulate = Color("#dbcfac") if occupied else Color("#9a9486")
		tray.mouse_filter = Control.MOUSE_FILTER_IGNORE
		tray.name = "component_preview_occupied" if occupied else "component_preview_empty"
		if occupied and texture!=null:
			pic(_stock_crop(texture),x+8,227,129,52).name = "component_preview_part"
		else:
			var caption := words(_counter_copy("이미지 없음","No image") if occupied else _counter_copy("빈 자리","Empty"),x+4,234,137,36,13)
			caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER

func _storage_caption(id: String) -> String:
	match id:
		"player_stock": return _counter_copy("창고","Stockroom")
		"storefront_grid": return _counter_copy("외부 매대","Display shelf")
		"service_grid": return _counter_copy("수탁 보관","Custody")
		"pawn_grid": return _counter_copy("담보 보관","Pledges")
		_: return _counter_copy("기타 보관","Other storage")

func _basis_values(basis: Dictionary) -> Array[String]:
	var unknown := _counter_copy("미상","Unknown")
	return [str(basis.VKC) if basis.get("VKC")!=null else unknown,str(basis.USD) if basis.get("USD")!=null else unknown]

func _inventory_work(state: Dictionary,root_id: String,item: Dictionary,active_bench: bool) -> void:
	var composition: Dictionary = session.composition_options(root_id,"player_stock")
	var catalog_campaign: bool = state.alpha_shop.profile.has("integrated_catalog")
	var restore: Dictionary = composition.get("restore_cost",{}) if r2_review_mode else {}
	if catalog_campaign: restore = session.alpha_stock_restore_cost(root_id)
	var repair_payload := {"actor":"player","item_id":root_id}
	var can_select_repair: bool = item.owner_id=="player" and item.custodian_id=="player" and not item.protected and str(item.reservation_id).is_empty()
	var has_repair: bool = can_select_repair and not restore.is_empty()
	if can_select_repair and not catalog_campaign and restore.is_empty():
		has_repair = not r2_review_mode or bool(session.spatial_action_preview("spatial_restore_item",repair_payload).get("ok",false))
	var copy := desk_copy.duplicate()
	if not _product_art().is_empty():
		copy.repair = _counter_copy("정비","Restore")
		copy.attach = _counter_copy("장착","Fit")
		copy.empty_slot = _counter_copy("빈 자리","Empty socket")
	if r2_review_mode and has_repair:
		_workspace_action("repair",WorkTray.repair_caption(str(copy.repair),restore),Rect2(979,446 if active_bench else 397,230,44),func()->void:
			_preview("spatial_restore_item",repair_payload))
	if composition.get("slots",[]).is_empty() and (r2_review_mode or not has_repair): return
	var tray: WorkTray
	if r2_review_mode:
		if not active_bench:
			var mount := paper(740,444,478,176,Color("#262522"))
			mount.mouse_filter = Control.MOUSE_FILTER_IGNORE
		if _product_art().is_empty():
			tray = workspaces.mount(interaction,"r2_work_tray",Rect2(748,450,460,165),func()->Control:return WorkTray.new()) as WorkTray
		else:
			var bounds := Rect2(748,303,460,138) if active_bench else Rect2(748,449,460,174)
			tray = workspaces.mount(interaction,"r2_work_tray",bounds,func()->Control:return WorkTray.new()) as WorkTray
	else:
		tray = WorkTray.new()
		place(tray,746,449,448,169)
	if not _product_art().is_empty():
		tray.part_texture = _article_texture
		tray.stage_pick = _stage_work_pick
		tray.staged = _work_pick
	tray.populate(root_id,composition,state.items,Art.ITEMS,copy,_text,func(kind:String,payload:Dictionary)->void:
		_work_pick.clear()
		selected = root_id
		_preview(kind,payload),restore,func(payload:Dictionary,data:Variant)->void:
			if r2_review_mode: _queue_inventory_drop("attach",payload,data)
			else:
				selected = root_id
				_preview("spatial_attach",payload),stage.scale.x,_attachment_rejection,not r2_review_mode and has_repair,counter_language,reading_scale,_stock_crop)

func _inventory_work_order(state: Dictionary,item: Dictionary,pending: Dictionary,summary: String) -> HBoxContainer:
	var bounds := RX3Layout.WORK_ORDER
	var paper_order := _desk_paper("notes",bounds)
	paper_order.name = "rx36_work_order"
	var page := VBoxContainer.new()
	page.name = "inventory_preview_reading"
	page.mouse_filter = Control.MOUSE_FILTER_IGNORE
	paper_order.add_child(page)
	page.position = Vector2(17,10)
	page.size = bounds.size-Vector2(36,23)
	page.add_theme_constant_override("separation",6)
	var title := _counter_copy("배치 미리보기","Placement preview") if draft.kind in ["alpha_display","alpha_withdraw_display","spatial_move"] else _counter_copy("작업 미리보기","Work preview")
	_order_line(page,"inventory_preview_title",title,16)
	_order_line(page,"inventory_preview_action",summary)
	var properties := VBoxContainer.new()
	properties.name = "inventory_property_reading"
	properties.mouse_filter = Control.MOUSE_FILTER_IGNORE
	properties.add_theme_constant_override("separation",2)
	page.add_child(properties)
	var lines := _inventory_property_lines(state,item)
	for id: String in lines:
		_order_line(properties,id,str(lines[id]))
	var details := _inventory_difference(state,pending)
	_order_line(page,"inventory_preview_difference",details)
	var space := Control.new()
	space.mouse_filter = Control.MOUSE_FILTER_IGNORE
	space.size_flags_vertical = Control.SIZE_EXPAND_FILL
	page.add_child(space)
	var footer := HBoxContainer.new()
	footer.name = "inventory_preview_footer"
	footer.add_theme_constant_override("separation",10)
	page.add_child(footer)
	return footer

func _order_line(parent: VBoxContainer,id: String,caption: String,points: int=14) -> void:
	var line := _board_line(parent,id,caption)
	line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	line.add_theme_color_override("font_color",PaperProp.INK)
	line.add_theme_font_size_override("font_size",roundi(float(points)*reading_scale/100.0))
	line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART

func _inventory_preview_card(state: Dictionary,pending: Dictionary,summary: String) -> void:
	var sheet := _desk_paper("notes",Rect2(739,445,482,226))
	var placement: bool = draft.kind in ["alpha_display","alpha_withdraw_display","spatial_move"]
	var heading := _text("spatial.place") if placement else _counter_copy("작업 미리보기","Work preview")
	_ink_label(sheet,heading,Rect2(18,5,438,29),15).name = "inventory_preview_title"
	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.follow_focus = true
	scroll.focus_mode = Control.FOCUS_ALL
	scroll.name = "inventory_preview_scroll"
	sheet.add_child(scroll)
	scroll.position = Vector2(18,37)
	scroll.size = Vector2(448,129)
	var page := VBoxContainer.new()
	page.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(page)
	var action_title := _board_line(page,"inventory_preview_action",summary,true)
	var detail := _board_line(page,"inventory_preview_difference",_inventory_difference(state,pending))
	for label: Label in [action_title,detail]:
		label.add_theme_color_override("font_color",PaperProp.INK)
		label.add_theme_font_size_override("font_size",roundi(16.0*reading_scale/100.0))
		label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART

## Optional click alternative to tab/cell drag. Only previews an actual fit;
## existing placement authority and explicit confirmation remain mandatory.
func _preview_storage_move(destination: String) -> void:
	if drawer!="stock" or not draft.is_empty() or destination not in ["player_stock","storefront_grid"]: return
	var state: Dictionary = session.snapshot()
	var item: Dictionary = state.items.get(selected,{})
	if item.is_empty() or item.owner_id!="player" or item.custodian_id!="player" or item.inventory==destination: return
	var fit: Dictionary = session.spatial_fit(selected,destination)
	if not fit.get("ok",false):
		if is_instance_valid(placement_hint):
			placement_hint.text=_counter_copy("대상 보관함에 빈 자리가 부족합니다.","No free space in the destination.")
		return
	storage=destination
	rotated=bool(fit.rotated)
	_place_selection(Vector2i(int(fit.x),int(fit.y)))

func _inventory_difference(state: Dictionary,pending: Dictionary) -> String:
	var item: Dictionary = state.items.get(selected,{})
	if item.is_empty(): return ""
	if not draft.result.get("ok",false):
		var key := "spatial.error."+str(draft.result.get("error",""))
		return _text(key if _strings.has(key) else "spatial.error.permission")
	if draft.kind in ["alpha_display","alpha_withdraw_display","spatial_move"]:
		var destination := str(pending.get("inventory","storefront_grid" if draft.kind=="alpha_display" else "player_stock"))
		var names := "%s → %s"%[_storage_caption(str(item.inventory)),_storage_caption(destination)]
		var dimensions: Array = session.spatial_dimensions(selected)
		var before := _footprint_caption(dimensions,bool(item.rotated))
		var after := _footprint_caption(dimensions,bool(pending.rotated))
		return names+"\n"+_counter_copy("%d행 %d열 (%s) → %d행 %d열 (%s)","R%d C%d (%s) → R%d C%d (%s)")%[int(item.y)+1,int(item.x)+1,before,int(pending.y)+1,int(pending.x)+1,after]
	var part_id := str(pending.get("child_id",""))
	if not part_id.is_empty():
		var part: Dictionary = state.items[part_id]
		var tag: String = session.spatial_tag(part_id)
		var slot := str({"f3_module_a":"A","f3_module_b":"B"}.get(tag,_counter_copy("부품","Part")))
		var dims: Array = session.spatial_dimensions(part_id)
		var text := ""
		if draft.kind=="spatial_attach":
			text = _counter_copy("빈 슬롯 %s → 장착 · 창고 %s 비움","Socket %s fitted · stock %s freed")%[slot,_footprint_caption(dims,bool(part.rotated))]
		elif draft.kind=="spatial_detach":
			text = _counter_copy("슬롯 %s 장착 → 창고 %d행 %d열 (%s)","Socket %s → stock R%d C%d (%s)")%[slot,int(pending.y)+1,int(pending.x)+1,_footprint_caption(dims,bool(pending.rotated))]
		var current := _footprint_caption(session.spatial_dimensions(selected),bool(item.rotated))
		var projected: Dictionary = draft.result.get("body_after",{})
		if projected.is_empty():
			text += "\n"+_counter_copy("본체 현재 점유 %s","Current body footprint %s")%current
		else:
			text += "\n"+_counter_copy("본체 점유 %s → %d×%d","Body footprint %s → %d×%d")%[current,int(projected.width),int(projected.height)]
		if item.owner_id!="player" or part.owner_id!="player": return text
		# The valid preview supplies the exact component ID. Reuse the same
		# family basis totaling rule with that component included or removed.
		var family := StockObjects.family(state,selected)
		var before := _basis_values(StockObjects.basis(state,family).get("basis",{}))
		if draft.kind=="spatial_attach": family.append(part_id)
		else: family.erase(part_id)
		var after := _basis_values(StockObjects.basis(state,family).get("basis",{}))
		return text+"\n"+_counter_copy("조립체 원가 (VKC / USD)\n%s / %s → %s / %s","Assembly basis (VKC / USD)\n%s / %s → %s / %s")%[before[0],before[1],after[0],after[1]]
	if draft.kind in ["spatial_restore_item","alpha_service_repair"]:
		# spatial_action_preview returns signed wallet deltas, not ending balances.
		var delta_vkc := int(draft.result.VKC)
		var delta_usd := int(draft.result.USD)
		var cash_caption := _counter_copy("작업비 %d VKC / %d USD","Work expense %d VKC / %d USD")%[-delta_vkc,-delta_usd] if delta_vkc<=0 and delta_usd<=0 else _counter_copy("현금 변동 %+d VKC / %+d USD","Cash change %+d VKC / %+d USD")%[delta_vkc,delta_usd]
		var wallet: Dictionary = state.wallets.player
		return cash_caption+"\n"+_counter_copy("현금 %s → %s","Cash %s → %s")%[_document_money(wallet),_document_money({"VKC":int(wallet.VKC)+delta_vkc,"USD":int(wallet.USD)+delta_usd})]
	if draft.kind=="spatial_discard": return _counter_copy("확정하면 물품은 영구 제거됩니다. 기존 거래와 작업 기록은 보존됩니다.","Confirm to remove the article permanently. Trade and work records remain.")
	return _counter_copy("작업 후 상태는 확정하면 기록됩니다.","Confirm to record the resulting state.")

func _footprint_caption(dimensions: Array,turned: bool) -> String:
	if dimensions.size()!=2: return "—"
	return "%d×%d"%[int(dimensions[1] if turned else dimensions[0]),int(dimensions[0] if turned else dimensions[1])]

func _placement_silhouette(mark: Control,item: Dictionary,id: String,turned: bool) -> void:
	if _product_art().is_empty(): return
	var texture := _article_texture(str(item.def_id),"stock",id)
	if texture==null: return
	_inventory_sprite(mark,texture,mark.size,turned)
	var sprite := mark.get_node("ItemArt") as Sprite2D
	sprite.self_modulate.a = 0.48

func _hover_inventory_cell(target: Vector2i,detach: Dictionary={}) -> void:
	if drawer!="stock": return
	if detach.is_empty() and not _work_pick.is_empty():
		detach = _work_pick.detach
		if detach.is_empty(): return
	var spec: Dictionary = session.snapshot().inventories.get(storage,{})
	if spec.is_empty(): return
	_hover_cell(target,spec,_inventory_cell(spec),detach)

func _placement(target: Vector2i) -> Dictionary:
	var items: Dictionary = session.snapshot().items
	if not items.has(selected): return {}
	var origin: String = items[selected].inventory
	var payload := {"item_id":selected,"x":target.x,"y":target.y,"rotated":rotated}
	var kind := "spatial_move"
	if origin=="player_stock" and storage=="storefront_grid":
		kind = "alpha_display"
	elif origin=="storefront_grid" and storage=="player_stock":
		kind = "alpha_withdraw_display"
	else:
		payload.actor = "player"
		payload.inventory = storage
	return {"kind":kind,"payload":payload,"result":session.spatial_action_preview(kind,payload)}

func _clear_hover() -> void:
	hover_ticket = ""
	if is_instance_valid(placement_hint): placement_hint.text = ""
	if is_instance_valid(hover_ghost):
		hover_ghost.hide()
		hover_ghost.queue_free()
	hover_ghost = null

func _hover_cell(target: Vector2i,spec: Dictionary,cell: float,detach: Dictionary) -> void:
	var child := str(detach.get("child_id",""))
	var key := "%s/%s/%s/%s/%s"%[storage,selected,target,rotated,child]
	if r2_review_mode and key==hover_ticket and is_instance_valid(hover_ghost): return
	_clear_hover()
	if selected.is_empty() or not draft.is_empty(): return
	var plan: Dictionary
	if child.is_empty():
		plan = _placement(target)
	else:
		var payload := _detachment_at(detach,target)
		if payload.is_empty(): return
		plan = {"payload":payload,"result":session.spatial_action_preview("spatial_detach",payload)}
	if plan.is_empty(): return
	hover_ticket = key
	var dims: Array = session.spatial_dimensions(selected if child.is_empty() else child)
	if dims.size()!=2: return
	var turned := bool(plan.payload.rotated)
	var footprint := Vector2i(int(dims[1] if turned else dims[0]),int(dims[0] if turned else dims[1]))
	if is_instance_valid(placement_hint):
		var reason := "spatial.error."+str(plan.result.get("error",""))
		placement_hint.text = (_counter_copy("배치 가능","Placement available") if plan.result.ok else _text(reason if _strings.has(reason) else "spatial.error.permission"))+" · %d×%d"%[footprint.x,footprint.y]
	var bounds := Rect2i(target,footprint).intersection(Rect2i(0,0,int(spec.width),int(spec.height)))
	if not bounds.has_area(): return
	hover_ghost = _mark_cells(bounds,cell,PlacementMark.Kind.DESTINATION if plan.result.ok else PlacementMark.Kind.BLOCKED,"inventory_hover")

func _place_selection(target: Vector2i) -> void:
	if not _work_pick.is_empty():
		if _work_pick.revision!=session.snapshot().revision:
			_work_pick.clear()
			refresh()
			return
		var payload := _detachment_at(_work_pick.detach,target)
		if payload.is_empty(): return
		_work_pick.clear()
		_preview("spatial_detach",payload)
		return
	var plan := _placement(target)
	if plan.is_empty(): return
	rx3_choose_cell = false
	draft = plan
	refresh()

## A held component/slot is local UI state. Candidate payloads come from
## the current composition read model; choosing a cell only opens a preview.
func _stage_work_pick(root: String,tag: String,detach: Dictionary) -> void:
	if drawer!="stock" or storage!="player_stock" or selected!=root or session.alpha_view().phase!="EVENING_WORK": return
	var revision: int = session.snapshot().revision
	if _work_pick.get("tag")==tag and _work_pick.get("revision")==revision:
		_work_pick.clear()
	else:
		_work_pick = {"root":root,"tag":tag,"detach":detach,"revision":revision}
	rx3_choose_cell = false
	refresh()

func _pick_work_input(child: String) -> void:
	if child==selected or _work_pick.get("revision")!=session.snapshot().revision: return
	var options: Dictionary = session.composition_options(selected,"player_stock")
	for slot: Dictionary in options.get("slots",[]):
		if str(slot.get("tag",""))!=_work_pick.tag: continue
		for payload: Dictionary in slot.get("attach",[]):
			if str(payload.child_id)!=child: continue
			_work_pick.clear()
			_preview("spatial_attach",payload.duplicate(true))
			return
	if is_instance_valid(placement_hint):
		placement_hint.text = _attachment_rejection(selected,child,int(options.get("revision",-1)))

func _turn_work_pick() -> bool:
	var detach: Dictionary = _work_pick.get("detach",{})
	if detach.is_empty(): return false
	detach["rotated"] = not bool(detach.get("rotated",false))
	_clear_hover()
	return true

func _work_label(kind: String) -> String:
	match kind:
		"spatial_restore_item","alpha_service_repair": return _text("spatial.work_restore")
		"spatial_attach": return _text("spatial.work_attach")
		"spatial_detach": return _text("spatial.work_detach")
		"spatial_discard": return _counter_copy("영구 폐기","Permanent disposal")
		"alpha_display": return _counter_copy("매대에 놓기","Move to shelf")
		"alpha_withdraw_display": return _counter_copy("창고로 회수","Return to stockroom")
		"spatial_move": return _counter_copy("물품 이동","Move article")
		_: return _text("spatial.place")

func _discard_preview() -> void:
	if draft.get("kind","") in ["spatial_move","alpha_display","alpha_withdraw_display"]:
		var item: Dictionary = session.snapshot().items.get(selected,{})
		if not item.is_empty():
			storage = str(item.inventory)
			rotated = bool(item.rotated)
	draft.clear()

func _mobile_back() -> void:
	if not is_inside_tree() or _intro or _blocked or _leaving_title or session==null: return
	var was_down := zoom
	var previous := _counter_item_rect()
	if not _cancel_local(): return
	refresh()
	if was_down and not zoom: _carry_counter_item(previous)

func _cancel_local() -> bool:
	if not draft.is_empty(): _discard_preview()
	elif drawer=="stock" and not _work_pick.is_empty(): _work_pick.clear()
	elif drawer=="stock" and rx3_choose_cell: rx3_choose_cell = false
	elif drawer=="phone" and is_instance_valid(phone_view) and phone_view.is_inside_tree() and not phone_view.preview.is_empty():
		phone_view.cancel_preview()
		return true
	elif (drawer.is_empty() or (r2_room_active and drawer=="notes")) and zoom and not chosen_tool.is_empty():
		chosen_tool = ""
		lens_open = false
	elif drawer=="item_history" or (drawer=="settings" and not settings_return.is_empty()):
		open_drawer("stock" if drawer=="item_history" else settings_return)
		return true
	elif not drawer.is_empty():
		if drawer=="notes": previous_book_scroll = drawer_scroll
		drawer = ""
	elif papers_open: papers_open = false
	elif counter_step==CounterStep.APPRAISAL:
		counter_step = appraisal_return
		zoom = false
	else: return false
	return true

func _input(event: InputEvent) -> void:
	if _intro or _blocked or _leaving_title or not is_visible_in_tree() or session==null or not event is InputEventKey: return
	if event.keycode not in [KEY_SPACE,KEY_F] or event.alt_pressed or event.ctrl_pressed or event.meta_pressed: return
	var focus := get_viewport().gui_get_focus_owner()
	if focus is LineEdit or focus is TextEdit or get_viewport().gui_is_dragging(): return
	if drawer not in ["","notes"] or session.alpha_view().phase!="CUSTOMER_ACTIVE": return
	if event.keycode==KEY_F and counter_step!=CounterStep.APPRAISAL: return
	if event.keycode==KEY_SPACE and (counter_step==CounterStep.APPRAISAL or drawer=="notes"): return
	# Claim Space before a focused price/settlement button can treat it as ui_accept.
	get_viewport().set_input_as_handled()
	if not event.pressed or event.echo: return
	if event.keycode==KEY_F:
		_finish_appraisal()
	elif drawer.is_empty():
		_start_appraisal()

func _unhandled_input(event: InputEvent) -> void:
	if _intro or _blocked or _leaving_title: return
	if event is InputEventMouseButton and event.button_index==MOUSE_BUTTON_RIGHT and event.pressed:
		var was_down := zoom
		var previous := _counter_item_rect()
		if _cancel_local():
			get_viewport().set_input_as_handled()
			refresh()
			if was_down and not zoom: _carry_counter_item(previous)

func _unhandled_key_input(event: InputEvent) -> void:
	if _leaving_title or _intro or _blocked or not event is InputEventKey or not event.pressed or event.echo: return
	if get_viewport().gui_get_focus_owner() is LineEdit and event.keycode!=KEY_ESCAPE: return
	if event.keycode == KEY_ESCAPE:
		var was_down := zoom
		var previous := _counter_item_rect()
		if not _cancel_local(): return
		get_viewport().set_input_as_handled()
		refresh()
		if was_down and not zoom: _carry_counter_item(previous)
		return
	elif event.keycode == KEY_R and drawer=="stock" and not selected.is_empty():
		if _turn_work_pick():
			get_viewport().set_input_as_handled()
			refresh()
			return
		rotated = not rotated
		draft.clear()
		if r2_review_mode and get_viewport().gui_is_dragging() and is_instance_valid(inventory_drag_preview):
			var previous := inventory_drag_preview.size
			inventory_drag_preview.size = Vector2(previous.y,previous.x)
			var image := inventory_drag_preview.get_node("ItemArt") as Sprite2D
			_inventory_sprite(inventory_drag_preview,image.texture,inventory_drag_preview.size,rotated)
			for child in inventory_drag_preview.get_children():
				if child is Label: child.size = inventory_drag_preview.size
			_clear_hover()
			get_viewport().set_input_as_handled()
			return
	else: return
	get_viewport().set_input_as_handled()
	refresh()

func _toggle_counter_sound() -> void:
	var enabled := AudioServer.is_bus_mute(0)
	AudioServer.set_bus_mute(0,not enabled)
	sound.set_sound(enabled)
	_store_counter_preferences()
	refresh()

func _toggle_counter_motion() -> void:
	reduce_motion = not reduce_motion
	if reduce_motion: _settle_visuals()
	sound.set_motion(not reduce_motion)
	_store_counter_preferences()
	refresh()

func _change_counter_language() -> void:
	counter_language = "ko" if counter_language=="en" else "en"
	captions = _intro_captions()
	_store_counter_preferences()
	refresh()

func _store_counter_preferences() -> void:
	pass

func _title_destination() -> Node:
	var scene := load("res://scenes/app/legacy_development_menu.tscn") as PackedScene
	return scene.instantiate()

func _return_to_title() -> void:
	if _leaving_title:
		return
	_leaving_title = true
	sound.remember_score_position()
	# Ogg stream playback is retired by the audio mixer asynchronously.
	# Stop while the scene is alive, then allow one bounded drain interval
	# before changing scenes (Godot audio teardown / CI leak regression).
	sound.shutdown_audio()
	await get_tree().create_timer(0.25).timeout
	if is_inside_tree():
		get_tree().change_scene_to_node(_title_destination())

# The RX counter can redraw local controls between committed commands.
# Never cast or pass a freed Object from the cached presentation dictionary.
func _motion_subject(key: String) -> Control:
	var node: Variant = motion_subjects.get(key)
	return node as Control if is_instance_valid(node) and node is Control else null

func _slide(node: Control, offset: Vector2, duration: float) -> void:
	if reduce_motion or not is_instance_valid(node): return
	var previous: Tween
	if node.has_meta("shop_slide"): previous = node.get_meta("shop_slide") as Tween
	var end: Vector2 = node.position
	if previous and previous.is_valid():
		end = node.get_meta("shop_slide_end")
		previous.kill()
	node.position = end + offset
	var slide := node.create_tween().set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	node.set_meta("shop_slide",slide)
	node.set_meta("shop_slide_end",end)
	slide.tween_property(node,"position",end,duration)

func _settle_visuals() -> void:
	if not is_instance_valid(stage): return
	counter_view.clear_carry()
	for node: Control in stage.find_children("*","Control",true,false):
		var slide := node.get_meta("shop_slide") as Tween if node.has_meta("shop_slide") else null
		if slide and slide.is_valid():
			slide.kill()
			node.position = node.get_meta("shop_slide_end")
		var glow := node.get_meta("commit_glow") as Tween if node.has_meta("commit_glow") else null
		if glow and glow.is_valid():
			glow.kill()
			node.modulate = node.get_meta("commit_glow_end")
	_clear_layer(feedback)

# Accent the committed control without moving its input target.
func _accent_commit(node: Control) -> void:
	if not is_instance_valid(node) or not node.is_visible_in_tree(): return
	var glow := node.get_meta("commit_glow") as Tween if node.has_meta("commit_glow") else null
	var finish := node.modulate
	if glow and glow.is_valid():
		finish = node.get_meta("commit_glow_end")
		glow.kill()
	node.modulate = finish*Color("#ffdfae")
	var tween := node.create_tween()
	node.set_meta("commit_glow",tween)
	node.set_meta("commit_glow_end",finish)
	tween.tween_property(node,"modulate",finish,0.20)

func _show_committed_caption() -> void:
	if feedback_copy.is_empty(): return
	var receipt := _desk_paper("card",Rect2(730,8,197,43))
	receipt.name = "committed_feedback"
	# Configure a single-line label before attaching and sizing it.
	var caption := Label.new()
	caption.name = "committed_feedback_caption"
	caption.text = feedback_copy
	caption.mouse_filter = Control.MOUSE_FILTER_IGNORE
	caption.autowrap_mode = TextServer.AUTOWRAP_OFF
	caption.clip_text = true
	caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	caption.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	caption.add_theme_color_override("font_color",PaperProp.INK)
	caption.add_theme_constant_override("outline_size",0)
	caption.add_theme_font_size_override("font_size",roundi(13.0*reading_scale/100.0))
	receipt.add_child(caption)
	caption.position = Vector2(9,4)
	caption.size = Vector2(179,33)
	motion_subjects["result"] = receipt

func _request_transfer_texture(kind: String,payload: Dictionary,view: Dictionary,state: Dictionary) -> Texture2D:
	var item_id := ""
	if kind in ["alpha_service_accept","alpha_service_deliver","alpha_service_return_unpaid"]:
		for job: Dictionary in view.services.entries:
			if job.job_id==payload.get("job_id") and job.actor_id==view.active.get("actor_id"):
				item_id = str(job.item_id)
				break
	elif kind=="alpha_commission_deliver":
		for request: Dictionary in view.commissions.entries:
			if request.request_id==payload.get("request_id") and request.actor_id==view.active.get("actor_id"):
				item_id = str(request.item_id)
				break
	var article: Dictionary = state.items.get(item_id,{})
	if article.is_empty(): return null
	return _article_texture(str(article.def_id),"counter",item_id)

func _committed_motion(kind: String,payload: Dictionary,previous_actor: Texture2D,previous_item: Texture2D) -> void:
	if reduce_motion: return
	var pixel_art := _product_art()
	var transfer_area := Rect2(492,350,290,124) if pixel_art.is_empty() else RX3Layout.ARTICLE_AREA
	match kind:
		"alpha_next_customer": _slide(_motion_subject("actor"),Vector2(-42,0),0.42)
		"alpha_ack_entry","alpha_rx2_select_item": _slide(_motion_subject("item"),Vector2(0,-19),0.19)
		"alpha_inspect": _slide(_motion_subject("observation"),Vector2(12,5),0.17)
		"alpha_service_accept","alpha_service_deliver","alpha_service_return_unpaid","alpha_commission_deliver":
			if _human_playtest_ux() and previous_item:
				var handed := pic(previous_item,transfer_area.position.x,transfer_area.position.y,transfer_area.size.x,transfer_area.size.y)
				handed.name = "confirmed_request_transfer"
				var transfer := handed.create_tween().set_parallel(true)
				var destination := transfer_area.position.y+(85 if kind=="alpha_service_accept" else -55)
				transfer.tween_property(handed,"position:y",destination,0.28)
				transfer.tween_property(handed,"modulate:a",0.0,0.28)
				transfer.chain().tween_callback(handed.queue_free)
			_accent_commit(_motion_subject("terms"))
		"alpha_contract_accept","alpha_contract_pay","alpha_contract_extend","alpha_commission_accept","alpha_commission_reserve","alpha_fx_trade","week_pledge","week_redeem","week_extend":
			_accent_commit(_motion_subject("terms"))
		"alpha_card_toggle": _accent_commit(_motion_subject("card_"+str(payload.get("slot",""))))
		"alpha_price_offer","alpha_claim_challenge": _slide(_motion_subject("actor"),Vector2(4,0),0.18)
		"alpha_ack_exit":
			if previous_actor:
				var original_pose: bool = r2_room_active and pixel_art.is_empty()
				var portrait_area := Rect2(470,112,340,314) if original_pose else Rect2(525,70,260,395)
				if not pixel_art.is_empty(): portrait_area = pixel_art.PORTRAIT_BOX
				var departing := pic(previous_actor,portrait_area.position.x,portrait_area.position.y,portrait_area.size.x,portrait_area.size.y,original_pose)
				departing.reparent(scenery,false)
				var foreground := scenery.get_node_or_null("r2_counter" if pixel_art.is_empty() else "rx3_shop_counter")
				scenery.move_child(departing,foreground.get_index() if foreground else mini(2,scenery.get_child_count()-1))
				var leave := departing.create_tween().set_parallel(true)
				leave.tween_property(departing,"position:x",departing.position.x-53,0.38)
				leave.tween_property(departing,"modulate:a",0.0,0.38)
				leave.chain().tween_callback(departing.queue_free)
		"alpha_trade":
			if previous_item:
				var handed := pic(previous_item,transfer_area.position.x,transfer_area.position.y,transfer_area.size.x,transfer_area.size.y)
				handed.name = "confirmed_trade_transfer"
				var transfer := handed.create_tween().set_parallel(true)
				var destination_y := transfer_area.position.y+46.0
				if r2_room_active: destination_y = transfer_area.position.y+(85.0 if payload.get("buyer")=="player" else -55.0)
				transfer.tween_property(handed,"position:y",destination_y,0.28)
				transfer.tween_property(handed,"modulate:a",0.0,0.28)
				transfer.chain().tween_callback(handed.queue_free)
			_slide(_motion_subject("receipt"),Vector2(17,7),0.22)
		"spatial_attach","spatial_detach","alpha_service_repair","spatial_restore_item":
			_slide(_motion_subject("work"),Vector2(8,0),0.30)
			if kind=="spatial_detach": _accent_commit(_motion_subject("stock_"+str(payload.get("child_id",""))))
		"spatial_move","alpha_display","alpha_withdraw_display": _accent_commit(_motion_subject("stock_"+str(payload.get("item_id",selected))))
		"alpha_open","alpha_close","alpha_settle","alpha_next_day","alpha_prepare_day":
			var shade := paper(0,0,1280,720,Color("#26211e3c"))
			shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
			var light := shade.create_tween()
			light.tween_property(shade,"modulate:a",0.0,0.64)
			light.tween_callback(shade.queue_free)

func _committed_caption(kind: String,cash_moved: bool) -> String:
	match kind:
		"alpha_trade": return _counter_copy("거래 확정","Trade settled")
		"alpha_rx2_accept_counter": return _counter_copy("역제안 수락","Counteroffer accepted")
		"alpha_fx_trade": return _counter_copy("환전 정산","Exchange settled") if cash_moved else ""
		"alpha_service_repair","spatial_restore_item": return _counter_copy("수리 완료","Repair complete")
		"alpha_service_deliver": return _counter_copy("공임 수령","Fee received") if cash_moved else _counter_copy("수리품 반환","Item returned")
		"alpha_service_return_unpaid": return _counter_copy("공임 없이 반환","Returned unpaid")
		"alpha_service_accept": return _counter_copy("수리 접수","Service accepted")
		"alpha_contract_accept","alpha_commission_accept": return _counter_copy("약정 기록","Terms recorded")
		"alpha_contract_pay": return _counter_copy("계약 대금 지급","Contract paid") if cash_moved else ""
		"alpha_commission_deliver": return _counter_copy("의뢰품 인도","Order delivered")
		"week_pledge": return _counter_copy("담보 인수","Pledge accepted")
		"week_redeem": return _counter_copy("상환 및 반환","Pledge redeemed")
		"week_extend","alpha_contract_extend": return _counter_copy("기한 연장","Due extended")
		"alpha_salvage_dispatch": return _counter_copy("선금 지급","Advance paid") if cash_moved else _counter_copy("의뢰 접수","Order placed")
		"alpha_salvage_cancel": return _counter_copy("취소 및 환급","Order refunded") if cash_moved else _counter_copy("의뢰 취소","Order cancelled")
		"spatial_attach": return _counter_copy("부품 장착","Part installed")
		"spatial_detach": return _counter_copy("부품 분리","Part removed")
		"spatial_move","alpha_display","alpha_withdraw_display": return _counter_copy("배치 완료","Placement done")
		"spatial_discard": return _counter_copy("폐기 완료","Item discarded")
		_: return ""

func _submit(kind: String,payload: Dictionary={}) -> void:
	if _blocked or _leaving_title or session == null: return
	var portrait := _motion_subject("actor") as TextureRect
	var item := _motion_subject("item") as TextureRect
	var previous_actor := portrait.texture if portrait else null
	var previous_item := item.texture if item else null
	var prior: Dictionary = session.snapshot()
	if _human_playtest_ux() and kind in ["alpha_service_accept","alpha_service_deliver","alpha_service_return_unpaid","alpha_commission_deliver"]:
		previous_item = _request_transfer_texture(kind,payload,session.alpha_view(),prior)
	var before: int = prior.revision
	super._submit(kind,payload)
	var confirmed: Dictionary = session.snapshot()
	var after: int = confirmed.revision
	if after != before+1: return
	if not draft.is_empty():
		draft.clear()
		refresh()
	var event: Dictionary = session.alpha_presentation_event(after,kind,payload) if not _blocked else {}
	if event.is_empty() or str(event.event_id)==last_motion_event:
		sound.committed_cue("",before,after,false)
		if _blocked:
			pending_save = true
			refresh()
		else:
			_sync_feedback_phase()
		return
	last_motion_event = str(event.event_id)
	# Cash cues require the matched public action receipt AND an actual wallet
	# change in this exact confirmed revision. Work costs keep the work cue.
	var cash_moved: bool = prior.wallets.player!=confirmed.wallets.player
	var cue := "settlement" if cash_moved and kind in CASH_COMMANDS else str(COMMITTED_CUES.get(kind,""))
	sound.committed_cue(cue,before,after,true)
	_sync_feedback_phase()
	feedback_revision = after
	feedback_copy = _committed_caption(kind,cash_moved)
	var reply: String = {"alpha_service_accept":"service_accepted","alpha_service_decline":"request_declined","alpha_service_deliver":"service_delivered","alpha_service_return_unpaid":"service_returned","alpha_commission_accept":"commission_accepted","alpha_commission_decline":"request_declined","alpha_commission_deliver":"commission_delivered","alpha_fx_trade":"paper_settled","week_pledge":"paper_settled","alpha_contract_accept":"commission_accepted","alpha_contract_decline":"request_declined"}.get(kind,"")
	if not reply.is_empty() and session.alpha_view().phase=="CUSTOMER_ACTIVE":
		counter_reply = CounterDialogue.situation(reply,str(session.alpha_view().active.actor_id),counter_language,_speech_scope(session.alpha_view()),_speech_seed())
		refresh()
	else:
		_show_committed_caption()
	mounting = feedback
	_committed_motion(kind,payload,previous_actor,previous_item)
	mounting = interaction
	if not reduce_motion: _accent_commit(_motion_subject("result"))

func _sync_feedback_phase() -> void:
	sound.set_phase("workshop" if session.alpha_view().phase=="EVENING_WORK" else "shop")

func _retry_save() -> void:
	if not pending_save or session==null: return
	var saved: Dictionary = _repo.save_session(session,_slot())
	if saved.get("ok",false):
		pending_save = false
		_blocked = false
		_message = ""
		sound.prime(int(session.snapshot().revision))
		_sync_feedback_phase()
	refresh()
