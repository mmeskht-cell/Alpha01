extends VBoxContainer

var slot_page := 0
var part_page := 0
var last_root := ""
var view_key := ""
var language := "ko"
var reading_scale := 100
var part_texture: Callable
var stage_pick: Callable
var staged: Dictionary = {}

func _copy(ko: String,en: String) -> String:
	return en if language=="en" else ko

# Keep the projected options on the actual drop target, not in transient loop
# closures. A drag is a read-only request tied to the displayed revision.
class AttachSocket extends Button:
	var options: Dictionary = {}
	var revision: int = -1
	var receiver: Callable
	var refusal: Callable
	var refusal_label: Label
	var refused_piece := ""
	var alternatives: Control
	var highlighted := false

	func accepts(data: Variant) -> bool:
		return data is Dictionary and not data.has("detach") and data.get("origin","")=="player_stock" and data.get("revision",-1)==revision and options.has(str(data.get("item","")))

	func _can_drop_data(_at: Vector2,data: Variant) -> bool:
		if accepts(data):
			highlighted = true
			queue_redraw()
			if refusal_label and refusal_label.visible:
				_clear_refusal()
			return true
		if highlighted:
			highlighted = false
			queue_redraw()
		if refusal.is_valid() and refusal_label and data is Dictionary and not data.has("detach") and data.get("origin")=="player_stock" and data.get("revision",-1)==revision and get_viewport().gui_is_dragging():
			var child := str(data.get("item",""))
			if not child.is_empty() and child!=refused_piece:
				refused_piece = child
				refusal_label.text = str(refusal.call(child,revision))
				refusal_label.tooltip_text = refusal_label.text
				refusal_label.visible = not refusal_label.text.is_empty()
				if alternatives: alternatives.visible = not refusal_label.visible
		return false

	func _draw() -> void:
		if highlighted:
			draw_rect(Rect2(Vector2(1,1),size-Vector2(2,2)),Color("#a2bd8e"),false,2.0)

	func _notification(what: int) -> void:
		if what==NOTIFICATION_DRAG_BEGIN and refusal_label and not refused_piece.is_empty():
			_clear_refusal()
		elif what in [NOTIFICATION_MOUSE_EXIT,NOTIFICATION_DRAG_END] and highlighted:
			highlighted = false
			queue_redraw()

	func _clear_refusal() -> void:
		refused_piece = ""
		refusal_label.text = ""
		refusal_label.hide()
		if alternatives: alternatives.show()

	func _drop_data(_at: Vector2,data: Variant) -> void:
		if accepts(data) and receiver.is_valid():
			receiver.call(options[str(data.item)].duplicate(true),data)

func _socket_face(socket: Button,occupied: bool) -> void:
	for state: String in ["normal","hover","pressed","hover_pressed","disabled"]:
		var inset := StyleBoxFlat.new()
		inset.bg_color = Color("#424d3d") if occupied else Color("#282d25")
		if state=="hover": inset.bg_color = inset.bg_color.lightened(0.12)
		inset.border_color = Color("#9aab87") if occupied else Color("#867353")
		if state in ["pressed","hover_pressed"]: inset.border_color = Color("#dfba79")
		inset.set_border_width_all(2)
		inset.border_width_top = 4
		inset.border_width_bottom = 4
		inset.set_corner_radius_all(3)
		inset.shadow_size = 2
		inset.shadow_offset = Vector2(1,3)
		inset.shadow_color = Color("#1c1e19b9")
		inset.content_margin_left = 8
		inset.content_margin_right = 8
		socket.add_theme_stylebox_override(state,inset)

func _button_style(button: Button) -> void:
	button.custom_minimum_size = Vector2(44,44)
	if part_texture.is_valid(): button.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	button.add_theme_font_size_override("font_size",roundi(15.0*reading_scale/100.0))
	button.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART

## Both civilian sockets are live targets. Only the selected socket shows
## candidate buttons. Other composites retain the paged slot control.
func populate(root_id: String,composition: Dictionary,items: Dictionary,catalog: Resource,copy: Dictionary,translate: Callable,preview: Callable,restore_quote: Dictionary = {},drop_part: Callable = Callable(),drag_scale: float = 1.0,attachment_reason: Callable = Callable(),show_repair: bool = true,locale: String = "ko",percent: int = 100,crop: Callable = Callable()) -> void:
	language = locale
	reading_scale = percent
	if root_id!=last_root:
		last_root = root_id
		slot_page = 0
		part_page = 0
	var slots: Array = composition.get("slots",[])
	slot_page = clampi(slot_page,0,maxi(0,slots.size()-1))
	var key := JSON.stringify([root_id,composition,slot_page,part_page,restore_quote,show_repair,language,drag_scale,copy,reading_scale,staged])
	if key==view_key: return
	view_key = key
	var focus := get_viewport().gui_get_focus_owner()
	var focus_id := str(focus.name) if focus and is_ancestor_of(focus) else ""
	for node in get_children():
		remove_child(node)
		node.queue_free()
	add_theme_constant_override("separation",4)
	var redraw := func()->void: populate(root_id,composition,items,catalog,copy,translate,preview,restore_quote,drop_part,drag_scale,attachment_reason,show_repair,locale,percent,crop)
	var pair: bool = slots.size()==2 and str(slots[0].get("tag",""))=="f3_module_a" and str(slots[1].get("tag",""))=="f3_module_b"
	var direct := stage_pick.is_valid()
	if direct: add_theme_constant_override("separation",2)
	if show_repair:
		var restore := Button.new()
		restore.name = "repair"
		restore.text = repair_caption(str(copy.repair),restore_quote)
		_button_style(restore)
		add_child(restore)
		restore.pressed.connect(func()->void:preview.call("spatial_restore_item",{"actor":"player","item_id":root_id}))
	if slots.is_empty(): return
	var headers := HBoxContainer.new()
	headers.add_theme_constant_override("separation",6)
	add_child(headers)
	headers.visible = (pair and not direct) or (not pair and slots.size()>1)
	var sockets := HBoxContainer.new()
	sockets.add_theme_constant_override("separation",6)
	add_child(sockets)
	var targets: Array[AttachSocket] = []
	for index: int in range(slots.size()):
		if not pair and index!=slot_page: continue
		var slot: Dictionary = slots[index]
		var child := str(slot.item_id)
		if pair and not direct:
			var selector := Button.new()
			selector.name = "work_slot_"+str(index)
			selector.text = ("A" if index==0 else "B")+(" · "+_copy("빈 자리","Empty") if child.is_empty() else " · "+_copy("장착","Installed"))
			selector.toggle_mode = true
			selector.set_pressed_no_signal(index==slot_page)
			selector.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			_button_style(selector)
			_socket_face(selector,not child.is_empty())
			if index==slot_page: selector.add_theme_color_override("font_pressed_color",Color("#ffe1ab"))
			headers.add_child(selector)
			selector.pressed.connect(func()->void:
				if slot_page==index:
					selector.set_pressed_no_signal(true)
					return
				slot_page = index
				part_page = 0
				redraw.call())
		elif not pair and slots.size()>1:
			var next := Button.new()
			next.text = _copy("작업 위치 %d/%d ›","Slot %d/%d ›")%[slot_page+1,slots.size()]
			_button_style(next)
			headers.add_child(next)
			next.pressed.connect(func()->void:
				slot_page = (slot_page+1)%slots.size()
				part_page = 0
				redraw.call())
		var socket := AttachSocket.new() if child.is_empty() else Button.new()
		_button_style(socket)
		socket.custom_minimum_size.y = 60 if pair and direct else (64 if pair else 50)
		socket.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		socket.expand_icon = true
		socket.add_theme_constant_override("icon_max_width",42 if direct else 48)
		socket.alignment = HORIZONTAL_ALIGNMENT_LEFT
		_socket_face(socket,not child.is_empty())
		sockets.add_child(socket)
		var tag := str(slot.get("tag",""))
		var letter := ("A · " if index==0 else "B · ") if pair and direct else ""
		if direct and staged.get("tag")==tag:
			socket.toggle_mode = true
			socket.set_pressed_no_signal(true)
		if items.has(child):
			var title := str(translate.call("b2.item."+str(items[child].def_id)))
			socket.icon = _part_image(catalog,items[child],child,crop)
			socket.text = letter+title if socket.icon else letter+title+" · "+_copy("이미지 준비 중","Image unavailable")
			socket.name = "detach_"+child
			var detach: Dictionary = slot.get("detach",{})
			socket.disabled = detach.is_empty()
			var action_tip := _copy("창고로 끌거나 눌러 분리 위치 선택","Drag to stock or tap to choose a cell") if not detach.is_empty() else _copy("분리 자리 또는 권한 없음","No stock space or permission to remove")
			socket.tooltip_text = title+"\n"+action_tip
			socket.pressed.connect(func()->void:
				if detach.is_empty(): return
				if direct: stage_pick.call(root_id,tag,detach.duplicate(true))
				else: preview.call("spatial_detach",detach.duplicate(true)))
			if (pair or direct) and not detach.is_empty() and drop_part.is_valid():
				socket.set_drag_forwarding(func(_at:Vector2)->Variant:
					var piece := Button.new()
					piece.text = title
					piece.icon = socket.icon
					piece.custom_minimum_size = Vector2(156,44)*drag_scale
					piece.mouse_filter = Control.MOUSE_FILTER_IGNORE
					socket.set_drag_preview(piece)
					return {"detach":detach.duplicate(true),"item":root_id,"origin":detach.inventory,"revision":composition.revision},Callable(),Callable())
		else:
			socket.name = "work_socket_"+tag if not tag.is_empty() else "work_socket"
			var target := socket as AttachSocket
			target.mouse_filter = Control.MOUSE_FILTER_STOP
			target.revision = int(composition.get("revision",-1))
			var choices: Array = slot.get("attach",[])
			for option: Dictionary in choices:
				target.options[str(option.child_id)] = option.duplicate(true)
			target.text = _copy("부품을 놓으세요","Drop a part") if not choices.is_empty() else str(copy.empty_slot)
			if direct:
				target.disabled = not bool(composition.get("enabled",false))
				target.text = letter+(_copy("부품 선택","Choose part") if staged.get("tag")==tag else _copy("빈 자리","Empty socket"))
			target.tooltip_text = _copy("호환 부품을 이 자리에 놓아 장착을 미리 봅니다.","Drop a compatible part here to preview installation.") if not choices.is_empty() else _copy("현재 장착 가능한 부품 없음","No part can be installed here now")
			target.pressed.connect(func()->void:
				if direct:
					slot_page = index
					part_page = 0
					stage_pick.call(root_id,tag,{})
					return
				if slot_page==index: return
				slot_page = index
				part_page = 0
				redraw.call())
			target.receiver = func(payload:Dictionary,data:Variant)->void:
				if drop_part.is_valid(): drop_part.call(payload,data)
				else: preview.call("spatial_attach",payload)
			targets.append(target)
	var ready_options := HBoxContainer.new()
	add_child(ready_options)
	var choices: Array = slots[slot_page].get("attach",[])
	part_page = clampi(part_page,0,maxi(0,choices.size()-1))
	if not choices.is_empty():
		var option: Dictionary = choices[part_page]
		var part := str(option.child_id)
		var button := Button.new()
		button.name = "attach_"+part
		var caption := str(translate.call("b2.item."+str(items[part].def_id)))
		button.text = str(copy.attach)+" · "+caption
		button.tooltip_text = caption
		button.icon = _part_image(catalog,items[part],part,crop)
		button.expand_icon = true
		button.add_theme_constant_override("icon_max_width",46)
		_button_style(button)
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		ready_options.add_child(button)
		button.pressed.connect(func()->void:preview.call("spatial_attach",option.duplicate(true)))
		if choices.size()>1:
			var cycle := Button.new()
			cycle.text = "%d/%d ›"%[part_page+1,choices.size()]
			_button_style(cycle)
			ready_options.add_child(cycle)
			cycle.pressed.connect(func()->void:
				part_page = (part_page+1)%choices.size()
				redraw.call())
	if not targets.is_empty() and attachment_reason.is_valid():
		var guidance := Label.new()
		guidance.name = "attach_rejection"
		guidance.add_theme_font_size_override("font_size",roundi(15.0*reading_scale/100.0))
		guidance.add_theme_color_override("font_color",Color("#f2cda2"))
		guidance.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		guidance.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(guidance)
		guidance.hide()
		for target in targets:
			target.refusal_label = guidance
			target.alternatives = ready_options
			target.refusal = func(piece_id:String,revision:int)->String:
				return str(attachment_reason.call(root_id,piece_id,revision))
	if not focus_id.is_empty():
		var replacement := find_child(focus_id,true,false) as Button
		if replacement and not replacement.disabled: replacement.grab_focus.call_deferred()

func _part_image(catalog: Resource,item: Dictionary,id: String,crop: Callable) -> Texture2D:
	var model := str(item.def_id)
	var texture: Texture2D = part_texture.call(model,"stock",id) if part_texture.is_valid() else catalog.call("model_texture",model,"stock",id)
	return crop.call(texture) as Texture2D if crop.is_valid() else texture

static func repair_caption(title: String,cost: Dictionary) -> String:
	if cost.is_empty(): return title
	if int(cost.USD)==0: return title+" · %d VKC"%int(cost.VKC)
	return title+" · %d VKC / %d USD"%[int(cost.VKC),int(cost.USD)]
