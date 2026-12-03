extends Control
## A single transformed Control owns each document's paper, ink and hit area.
signal document_focused(id: String)

const Face = preload("res://src/presentation/b3_guide_card_face.gd")
const Paper = preload("res://src/presentation/b3_paper_prop.gd")
const LIFT_TIME := 0.15
const LEAVE_GRACE := 0.16
const LIFT_SCALE := 1.23

var _cards: Dictionary = {}
var _order: Array[String] = []
var _pages: Dictionary = {}
var _homes: Dictionary = {}
var _paper_layer: Control
var _lift: Tween
var _active := ""
var _returning := ""
var _pinned := ""
var _dragging := false
var _keyboard := false
var _outside := 0.0
var _hover_origin := Vector2.ZERO
var _return_origin := Vector2.ZERO
var _extent := Vector2.ZERO
var _points := 16
var _reduced := false
var _pick: Callable
var _drag: Callable
var _can_deposit: Callable
var _deposit: Callable

func _exit_tree() -> void:
	if _lift and _lift.is_valid(): _lift.kill()
	_lift = null

func mount(cards: Array, area: Vector2, points: int, reduced: bool, label: String,
		pick: Callable, drag: Callable, can_deposit: Callable, deposit: Callable) -> void:
	_extent = area
	_points = points
	_reduced = reduced
	_pick = pick
	_drag = drag
	_can_deposit = can_deposit
	_deposit = deposit
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var row_capacity := 4.0 if cards.size() <= 12 else 6.0
	var rows := maxi(1,ceili(float(cards.size())/row_capacity))
	var columns := maxi(1,ceili(float(cards.size())/rows))
	var paper_size := Vector2(142,145) if rows==1 else Vector2(130,133)
	var row_stride := minf(88.0,(_extent.y-paper_size.y-82.0)/maxi(rows-1,1))
	var deck_bottom := area.y-36.0
	var first_y := deck_bottom-paper_size.y-(rows-1)*row_stride
	var folder_top := deck_bottom-112.0
	Face.stock(self,Face.FOLDER,Rect2(4,folder_top,area.x-8,area.y-folder_top))
	_paper_layer = Control.new()
	_paper_layer.name = "FanLeaves"
	_paper_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_paper_layer)
	_paper_layer.size = area
	for index in cards.size():
		var row := floori(float(index)/columns)
		var column := index%columns
		var count := mini(columns,cards.size()-row*columns)
		var spacing := minf(81.0,(area.x-paper_size.x-32.0)/maxi(count-1,1))
		var lead := (area.x-paper_size.x-spacing*(count-1))*0.5
		var fan := 0.0 if count==1 else lerpf(-7.0,7.0,float(column)/(count-1))
		var origin := Vector2(lead+column*spacing,first_y+row*row_stride+absf(fan)*0.42)
		var exposed := paper_size.x if column==count-1 else spacing
		_mount_document(cards[index],Rect2(origin,paper_size),deg_to_rad(fan),exposed)
	_link_focus()
	var lip := Rect2(5,area.y-47.0,area.x-10,47)
	var pocket := Face.stock(self,Face.POCKET,lip)
	pocket.mouse_filter = Control.MOUSE_FILTER_STOP
	if not label.is_empty():
		Face.caption(self,label,points,Rect2(20,lip.position.y+3,212,39),false)
	set_process(false)

func _mount_document(card: Dictionary, home: Rect2, angle: float, exposed: float) -> void:
	var id := str(card.id)
	_cards[id] = card
	_order.append(id)
	var page := _action(_paper_layer,id,"",_pick.bind(id))
	page.accessibility_name = "%s · %s · %s"%[card.kind_label,card.topic,card.title]
	page.tooltip_text = page.accessibility_name
	page.set_meta("card_key",card.key)
	page.set_meta("card_kind",card.kind)
	page.set_meta("card_slot",card.slot)
	page.set_meta("card_value",card.value)
	page.set_meta("can_present",bool(card.can_drag))
	page.clip_contents = true
	_pages[id] = page
	_homes[id] = {"rect":home,"angle":angle,"index":_order.size()-1}
	_set_home(id)
	var stock := Face.stock(page,Face.LEAF,Rect2(Vector2.ZERO,home.size))
	stock.name = "Paper"
	stock.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var compact := Control.new()
	compact.name = "CompactPrint"
	compact.mouse_filter = Control.MOUSE_FILTER_IGNORE
	page.add_child(compact)
	_face_compact(compact,card,home.size,exposed)
	page.mouse_entered.connect(_hover.bind(id))
	page.focus_entered.connect(_focus.bind(id))
	if card.can_drag:
		page.set_drag_forwarding(_drag.bind(id,page),Callable(),Callable())
	elif _can_deposit.is_valid():
		page.set_drag_forwarding(Callable(),_can_deposit.bind(card.slot,card.kind),_deposit.bind(card.slot,card.kind))

func _face_compact(parent: Control, card: Dictionary, area: Vector2, exposed: float) -> void:
	var color := Face.stamp_color(card)
	Face.rule(parent,color,Rect2(6,9,3,29))
	# Reserve the edge that a neighboring sheet cannot cover at rest.
	var topic := Face.caption(parent,str(card.topic),_points,Rect2(12,7,maxf(18.0,exposed-19.0),27),false)
	topic.name = "DocumentTopic"
	Face.rule(parent,color,Rect2(12,38,area.x-24,2))
	if Face.has_specimen(card):
		Face.form_plate(parent,card,Rect2(16,46,area.x-32,area.y-89))
		Face.caption(parent,str(card.title),_points,Rect2(12,area.y-40,area.x-23,28),false)
	else:
		Face.print_block(parent,str(card.title),_points,Vector2(12,46),area.x-24)
		Face.caption(parent,str(card.kind_label),maxi(11,_points-2),Rect2(12,area.y-38,area.x-24,26),false)
	Face.rule(parent,color.darkened(0.05),Rect2(12,area.y-10,44,2))

func _link_focus() -> void:
	for index in _order.size():
		var page: Button = _pages[_order[index]]
		if index>0:
			page.focus_previous = NodePath("../"+_order[index-1])
			page.focus_neighbor_left = page.focus_previous
		if index+1<_order.size():
			page.focus_next = NodePath("../"+_order[index+1])
			page.focus_neighbor_right = page.focus_next

func _action(parent: Control, id: String, title: String, pressed: Callable) -> Button:
	var action := Button.new()
	action.name = id
	action.text = title
	action.flat = title.is_empty()
	action.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	Paper.ink_action(action)
	action.add_theme_stylebox_override("normal",StyleBoxEmpty.new())
	action.pressed.connect(pressed)
	parent.add_child(action)
	return action

func _focus(id: String) -> void:
	document_focused.emit(id)
	if Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT): return
	_keyboard = true
	_open(id)

func _hover(id: String) -> void:
	if _dragging or not _pinned.is_empty(): return
	# Moving a page can expose paper under a stationary pointer. The original
	# footprint remains a hover bridge during the lift and return.
	var pointer := get_local_mouse_position()
	if not _active.is_empty() and pointer.distance_squared_to(_hover_origin)<49.0: return
	if not _returning.is_empty() and pointer.distance_squared_to(_return_origin)<49.0: return
	_keyboard = false
	_open(id)

func pin(id: String) -> void:
	_pinned = id
	if not id.is_empty(): _open(id)

func start_drag(id: String) -> void:
	_open(id)
	_dragging = true

func _notification(what: int) -> void:
	if what==NOTIFICATION_DRAG_BEGIN: _dragging = true
	elif what==NOTIFICATION_DRAG_END: _dragging = false

func clear_preview() -> void:
	_pinned = ""
	_keyboard = false
	_dragging = false
	_finish_return()
	if not _active.is_empty():
		_forget_print(_active)
		_set_home(_active)
	_active = ""
	set_process(false)

func _open(id: String) -> void:
	if _dragging or id==_active or not _cards.has(id): return
	_finish_return()
	if not _active.is_empty():
		_forget_print(_active)
		_set_home(_active)
	_active = id
	_hover_origin = get_local_mouse_position()
	_outside = 0.0
	var page: Button = _pages[id]
	var card: Dictionary = _cards[id]
	var area := _print_details(page,card)
	_paper_layer.move_child(page,-1)
	var home: Rect2 = _homes[id].rect
	var visual_size := area*LIFT_SCALE
	var goal := Vector2(
		clampf(home.get_center().x-visual_size.x*0.5,9.0,_extent.x-visual_size.x-9.0),
		clampf(home.get_center().y-visual_size.y*0.77,6.0,maxf(6.0,_extent.y-48.0-visual_size.y)))
	page.set_meta("raised",true)
	page.get_node("CompactPrint").hide()
	_animate(page,goal,area,LIFT_SCALE,0.0)
	set_process(true)

func _print_details(page: Button, card: Dictionary) -> Vector2:
	var group := Control.new()
	group.name = "ExpandedPrint"
	group.mouse_filter = Control.MOUSE_FILTER_IGNORE
	page.add_child(group)
	var controls: Array = card.get("controls",[])
	# Typography compensates only for the live transform. At rest the
	# expanded printing meets the same reading preference as the counter.
	var text_size := ceili(_points/LIFT_SCALE)
	var available := (_extent.x-20.0)/LIFT_SCALE
	var width := minf(available,maxf(244.0,215.0+float(str(card.detail).length())*0.56))
	var heading_text := str(card.kind_label)+" · "+str(card.topic)
	var pictured := Face.has_specimen(card)
	var left := 71.0 if pictured else 13.0
	var heading_width := width-left-14.0
	var heading_height := Face.print_height(group,heading_text,text_size,heading_width)
	var value_height := Face.print_height(group,str(card.title),text_size+1,heading_width)
	var body_height := Face.print_height(group,str(card.detail),text_size,width-26.0)
	var illustration_height := 67.0 if pictured else 0.0
	var total := maxf(illustration_height,heading_height+value_height+21.0)+body_height+22.0
	if not controls.is_empty(): total += 41.0
	if total*LIFT_SCALE>_extent.y-54.0:
		width = available
		heading_width = width-left-14.0
		heading_height = Face.print_height(group,heading_text,text_size,heading_width)
		value_height = Face.print_height(group,str(card.title),text_size+1,heading_width)
		body_height = Face.print_height(group,str(card.detail),text_size,width-26.0)
	# Layout from the measured text so adjacent blocks stay within the sheet.
	var heading := Face.print_block(group,heading_text,text_size,Vector2(left,11),heading_width)
	heading.name = "rx373_document_kind"
	var value_y := 11.0+heading_height+3.0
	var value := Face.print_block(group,str(card.title),text_size+1,Vector2(left,value_y),heading_width)
	value.name = "rx373_document_title"
	if pictured:
		Face.form_plate(group,card,Rect2(12,14,48,47))
	var rule_y := maxf(illustration_height,value_y+value_height+7.0)
	Face.rule(group,Face.stamp_color(card),Rect2(12,rule_y,width-24,2))
	var detail_y := rule_y+9.0
	var detail := Face.print_block(group,str(card.detail),text_size,Vector2(13,detail_y),width-26.0)
	detail.name = "rx373_document_detail"
	var height := maxf(119.0,detail_y+body_height+13.0)
	if not controls.is_empty():
		var x := 12.0
		var action_width := (width-24.0)/controls.size()
		for command: Dictionary in controls:
			var button := _action(group,str(command.id),str(command.caption),command.invoke)
			button.add_theme_font_size_override("font_size",text_size)
			button.position = Vector2(x,height)
			button.size = Vector2(action_width-3,35)
			x += action_width
		height += 41.0
	return Vector2(width,height)

func _process(delta: float) -> void:
	if _active.is_empty() or _dragging or not _pinned.is_empty(): return
	var page: Button = _pages[_active]
	var focus := get_viewport().gui_get_focus_owner()
	if focus and (page.is_ancestor_of(focus) or (_keyboard and focus==page)): return
	if (Rect2(Vector2.ZERO,page.size).has_point(page.get_local_mouse_position())
			or get_local_mouse_position().distance_squared_to(_hover_origin)<49.0):
		_outside = 0.0
		return
	_outside += delta
	if _outside>=LEAVE_GRACE: _return_active()

func _return_active() -> void:
	_returning = _active
	_return_origin = get_local_mouse_position()
	_active = ""
	set_process(false)
	var home: Dictionary = _homes[_returning]
	var area: Rect2 = home.rect
	var page: Button = _pages[_returning]
	_forget_print(_returning)
	_animate(page,area.position,area.size,1.0,float(home.angle))
	if _reduced: _finish_return()
	else: _lift.finished.connect(_finish_return,CONNECT_ONE_SHOT)

func _animate(page: Button, to: Vector2, extent: Vector2, zoom: float, angle: float) -> void:
	if _lift and _lift.is_valid(): _lift.kill()
	if _reduced:
		page.position = to
		page.size = extent
		page.scale = Vector2.ONE*zoom
		page.rotation = angle
		page.pivot_offset = extent*0.5 if zoom==1.0 else Vector2.ZERO
		return
	_lift = create_tween().set_parallel(true).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	_lift.tween_property(page,"position",to,LIFT_TIME)
	_lift.tween_property(page,"size",extent,LIFT_TIME)
	_lift.tween_property(page,"scale",Vector2.ONE*zoom,LIFT_TIME)
	_lift.tween_property(page,"rotation",angle,LIFT_TIME)
	_lift.tween_property(page,"pivot_offset",extent*0.5 if zoom==1.0 else Vector2.ZERO,LIFT_TIME)

func _finish_return() -> void:
	if _lift and _lift.is_valid(): _lift.kill()
	_lift = null
	if _returning.is_empty(): return
	_set_home(_returning)
	_returning = ""

func _forget_print(id: String) -> void:
	var page: Button = _pages[id]
	var printing := page.get_node_or_null("ExpandedPrint")
	if printing:
		page.remove_child(printing)
		printing.queue_free()
	page.get_node("CompactPrint").show()
	page.set_meta("raised",false)

func _set_home(id: String) -> void:
	var page: Button = _pages[id]
	var home: Dictionary = _homes[id]
	var area: Rect2 = home.rect
	page.position = area.position
	page.size = area.size
	page.pivot_offset = area.size*0.5
	page.scale = Vector2.ONE
	page.rotation = home.angle
	_paper_layer.move_child(page,int(home.index))

func raised_document() -> Button:
	return _pages.get(_active) as Button

func preview_open() -> bool:
	return not _active.is_empty()
