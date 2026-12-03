extends Control
## The pile owns only read/hold feedback. The counter owns every scoped drop.
signal document_focused(id: String)
const Face = preload("res://src/presentation/b3_guide_card_face.gd")
const Paper = preload("res://src/presentation/b3_paper_prop.gd")
const LIFT_TIME := 0.15
const LEAVE_GRACE := 0.16

var _cards: Dictionary = {}
var _order: Array[String] = []
var _tabs: Dictionary = {}
var _sheets: Dictionary = {}
var _preview: Control
var _lift: Tween
var _active := ""
var _pinned := ""
var _dragging := false
var _keyboard := false
var _outside := 0.0
var _extent := Vector2.ZERO
var _detail_area := Rect2()
var _points := 16
var _reduced := false
var _pick: Callable
var _drag: Callable
var _can_deposit: Callable
var _deposit: Callable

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
	Face.stock(self,Face.FOLDER,Rect2(0,0,area.x,area.y))
	var columns := clampi(ceili(float(cards.size())/3.0),1,4)
	var rows := ceili(float(cards.size())/columns)
	var step := clampf(floorf((area.y-191.0)/maxi(rows,1)),23.0,34.0)
	var lane := minf(294.0,floorf((area.x-30.0)/columns))
	var start := floorf((area.x-columns*lane)*0.5)
	var detail_top := 10.0+rows*step
	_detail_area = Rect2(10,detail_top,area.x-20.0,area.y-detail_top-43.0)
	for index in cards.size():
		var card: Dictionary = cards[index]
		var id := str(card.id)
		_cards[id] = card
		_order.append(id)
		var row := floori(float(index)/columns)
		var column := index%columns
		var origin := Vector2(start+column*lane+fposmod(row*3.0,8.0),10+row*step)
		_mount_sheet(id,origin,Vector2(lane-7.0,step),card)
	_mount_tabs()
	var lip := Rect2(0,area.y-47.0,area.x,47)
	Face.stock(self,Face.POCKET,lip)
	if not label.is_empty():
		Face.caption(self,label,points,Rect2(20,lip.position.y+3,212,39),false)
	set_process(false)

func _mount_sheet(id: String, origin: Vector2, extent: Vector2, card: Dictionary) -> void:
	var sheet := Control.new()
	sheet.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(sheet)
	sheet.position = origin
	sheet.size = Vector2(extent.x,_extent.y-origin.y-34.0)
	Face.stock(sheet,Face.LEAF,Rect2(Vector2.ZERO,sheet.size))
	var marker := ColorRect.new()
	marker.mouse_filter = Control.MOUSE_FILTER_IGNORE
	marker.color = Face.stamp_color(card)
	sheet.add_child(marker)
	marker.position = Vector2(6,6)
	marker.size = Vector2(3,extent.y-10)
	Face.specimen(sheet,card,Rect2(13,5,22,extent.y-7))
	Face.caption(sheet,str(card.summary),maxi(12,_points-1),Rect2(39,2,extent.x-48,extent.y-3),false)
	Face.caption(sheet,str(card.kind_label),_points-1,Rect2(13,extent.y+12,extent.x-26,30),false)
	Face.specimen(sheet,card,Rect2(13,extent.y+45,extent.x-26,minf(84.0,sheet.size.y-extent.y-52.0)))
	_sheets[id] = sheet
	var tab := _action(self,id,"",_pick.bind(id))
	tab.accessibility_name = "%s · %s · %s"%[card.kind_label,card.topic,card.title]
	tab.tooltip_text = tab.accessibility_name
	tab.set_meta("card_key",card.key)
	tab.set_meta("card_kind",card.kind)
	tab.set_meta("card_slot",card.slot)
	tab.set_meta("card_value",card.value)
	tab.set_meta("can_present",bool(card.can_drag))
	tab.position = origin
	tab.size = extent
	tab.mouse_entered.connect(_hover.bind(id))
	tab.focus_entered.connect(_focus.bind(id))
	if card.get("can_drag",false):
		tab.set_drag_forwarding(_drag.bind(id,tab),Callable(),Callable())
	elif _can_deposit.is_valid():
		tab.set_drag_forwarding(Callable(),_can_deposit.bind(card.slot,card.kind),_deposit.bind(card.slot,card.kind))
	_tabs[id] = tab

func _mount_tabs() -> void:
	# Paint back to front, and keep exposed hit strips above the paper silhouettes.
	for index in _order.size():
		var tab: Button = _tabs[_order[index]]
		move_child(tab,get_child_count()-1)
		if index>0: tab.focus_previous = NodePath("../"+_order[index-1])
		if index+1<_order.size(): tab.focus_next = NodePath("../"+_order[index+1])
		if index>0: tab.focus_neighbor_left = tab.focus_previous
		if index+1<_order.size(): tab.focus_neighbor_right = tab.focus_next

func _action(parent: Control, id: String, text: String, pressed: Callable) -> Button:
	var action := Button.new()
	action.name = id
	action.text = text
	action.flat = text.is_empty()
	action.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	action.add_theme_font_size_override("font_size",maxi(12,_points-1))
	Paper.ink_action(action)
	# Fit the exposed strip. The full caption is available on the opened leaf.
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
	_keyboard = false
	_open(id)

func pin(id: String) -> void:
	_pinned = id
	if not id.is_empty(): _open(id)

func start_drag(id: String) -> void:
	_open(id)
	_dragging = true

func _notification(what: int) -> void:
	if what==NOTIFICATION_DRAG_END:
		_dragging = false

func clear_preview() -> void:
	_pinned = ""
	_keyboard = false
	_dragging = false
	_close_preview()

func _open(id: String) -> void:
	if _dragging or id==_active or not _cards.has(id): return
	_close_preview()
	_active = id
	_outside = 0.0
	set_process(true)
	var card: Dictionary = _cards[id]
	var tab: Button = _tabs[id]
	var sheet: Control = _sheets[id]
	# The exposed tab marks the vacated spot while its leaf is in front.
	sheet.modulate = Color("#f9e7b9")
	sheet.clip_contents = true
	sheet.size.y = tab.size.y
	_preview = Control.new()
	_preview.name = "rx373_open_document"
	_preview.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_preview.set_meta("card_key",card.key)
	add_child(_preview)
	_preview.size = _detail_area.size
	Face.stock(_preview,Face.LEAF,Rect2(Vector2.ZERO,_detail_area.size))
	Face.specimen(_preview,card,Rect2(13,12,62,49))
	var actions: Array = card.get("controls",[])
	_print_details(_preview,card,_detail_area.size,not actions.is_empty())
	# The interactive face follows the same transform as its printed side.
	var face := _action(_preview,"rx373_document_face","",_pick.bind(id))
	face.focus_mode = Control.FOCUS_NONE
	face.position = Vector2.ZERO
	face.size = _detail_area.size
	if card.get("can_drag",false):
		face.set_drag_forwarding(_drag.bind(id,face),Callable(),Callable())
	elif _can_deposit.is_valid():
		face.set_drag_forwarding(Callable(),_can_deposit.bind(card.slot,card.kind),_deposit.bind(card.slot,card.kind))
	var action_left := 14.0
	for command: Dictionary in actions:
		var button := _action(_preview,str(command.id),str(command.caption),command.invoke)
		var width := (_detail_area.size.x-30.0)/actions.size()
		button.position = Vector2(action_left,_detail_area.size.y-37)
		button.size = Vector2(width-3,31)
		action_left += width
	if _reduced:
		_preview.position = _detail_area.position
		return
	var start_x := minf(tab.position.x,_extent.x-_detail_area.size.x*0.8-5.0)
	_preview.position = Vector2(start_x,_detail_area.position.y+12)
	_preview.scale = Vector2(0.8,0.8)
	_lift = create_tween().set_parallel(true).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	_lift.tween_property(_preview,"position",_detail_area.position,LIFT_TIME)
	_lift.tween_property(_preview,"scale",Vector2.ONE,LIFT_TIME)

func _print_details(sheet: Control,card: Dictionary,area: Vector2,has_actions: bool) -> void:
	var heading := Face.caption(sheet,str(card.kind_label)+" · "+str(card.topic),_points-1,
		Rect2(81,8,area.x-97,24),true)
	var title := Face.caption(sheet,str(card.title),_points+1,Rect2(81,32,area.x-97,32),true)
	var body_height := area.y-67.0-(38.0 if has_actions else 7.0)
	var detail := Face.caption(sheet,str(card.detail),_points,Rect2(16,67,area.x-34,body_height),true)
	for label: Label in [heading,title,detail]:
		var font := label.get_theme_font("font")
		var points := label.get_theme_font_size("font_size")
		var flags := TextServer.BREAK_MANDATORY|TextServer.BREAK_WORD_BOUND|TextServer.BREAK_ADAPTIVE
		while points>14 and font.get_multiline_string_size(label.text,HORIZONTAL_ALIGNMENT_LEFT,
				label.size.x,points,-1,flags).y>label.size.y:
			points -= 1
		label.add_theme_font_size_override("font_size",points)
	heading.name = "rx373_document_kind"
	title.name = "rx373_document_title"
	detail.name = "rx373_document_detail"

func _process(delta: float) -> void:
	if _dragging or not _pinned.is_empty() or not is_instance_valid(_preview): return
	var focus := get_viewport().gui_get_focus_owner()
	if focus and (_preview.is_ancestor_of(focus) or (_keyboard and focus==_tabs.get(_active))): return
	var pointer := get_local_mouse_position()
	var tab: Control = _tabs[_active]
	if tab.get_rect().has_point(pointer) or _detail_area.grow(5).has_point(pointer):
		_outside = 0.0
		return
	_outside += delta
	if _outside>=LEAVE_GRACE: _close_preview()

func _close_preview() -> void:
	if _lift and _lift.is_valid(): _lift.kill()
	if is_instance_valid(_preview):
		remove_child(_preview)
		_preview.queue_free()
		_preview = null
	if _sheets.has(_active):
		var sheet: Control = _sheets[_active]
		sheet.modulate = Color.WHITE
		sheet.size.y = _extent.y-sheet.position.y-34.0
		sheet.clip_contents = false
	_active = ""
	_outside = 0.0
	set_process(false)

func preview_open() -> bool:
	return not _active.is_empty()
