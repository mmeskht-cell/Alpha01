extends Control

const PaperProp = preload("res://src/presentation/b3_paper_prop.gd")

signal selected_contact(actor: String)
signal confirm_order(actor: String,id: String,command: String,revision: int)

var book := VBoxContainer.new()
var sheet := VBoxContainer.new()
var footer := HBoxContainer.new()
var options: Array
var payments: Dictionary
var revision: int
var selected := ""
var preview := ""
var percent := 100
var contact_key := ""
var sheet_key := ""
var sheet_scroll: ScrollContainer
var contact_scroll: ScrollContainer
var contact_labels: Dictionary = {}
var pending: Dictionary = {}
var sheet_offsets: Dictionary = {}
var headings: Array[Label] = []
var language := "ko"

func _copy(ko: String,en: String) -> String:
	return en if language=="en" else ko

func _paper(rect: Rect2, title: String) -> VBoxContainer:
	var panel := PanelContainer.new()
	var stock := StyleBoxFlat.new()
	stock.bg_color = Color("#cbb898") if headings.is_empty() else Color("#ddcbb0")
	stock.border_width_left = 6
	stock.border_width_bottom = 3
	stock.border_color = Color("#aa9373")
	stock.content_margin_left = 14
	stock.content_margin_right = 14
	stock.content_margin_top = 12
	stock.content_margin_bottom = 12
	stock.shadow_color = Color("#231b1680")
	stock.shadow_size = 5
	panel.add_theme_stylebox_override("panel",stock)
	add_child(panel)
	panel.position = rect.position
	panel.size = rect.size
	var column := VBoxContainer.new()
	panel.add_child(column)
	headings.append(body(column,title,20))
	return column

func _scroll(column: VBoxContainer, content: VBoxContainer) -> ScrollContainer:
	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.follow_focus = true
	scroll.focus_mode = Control.FOCUS_ALL
	column.add_child(scroll)
	content.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(content)
	return scroll

func body(parent: Control, caption: String, font_size: int = 18) -> Label:
	var label := Label.new()
	label.text = caption
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.add_theme_font_size_override("font_size",roundi(font_size*percent/100.0))
	label.add_theme_color_override("font_color",Color("#30271f"))
	parent.add_child(label)
	return label

func link(parent: Control,id: String,caption: String,callback: Callable) -> Button:
	var button := Button.new()
	button.name = id
	button.text = caption
	button.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	button.add_theme_font_size_override("font_size",roundi(16*percent/100.0))
	button.custom_minimum_size = Vector2(44,44)
	button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	parent.add_child(button)
	button.pressed.connect(callback)
	return button

func _ready() -> void:
	var address := _paper(Rect2(32,176,346,386),"연락처 수첩")
	contact_scroll = _scroll(address,book)
	var docket := _paper(Rect2(771,160,475,419),"회수 의뢰 전표")
	sheet_scroll = _scroll(docket,sheet)
	docket.add_child(footer)

func _clear(parent: Control) -> void:
	for child in parent.get_children():
		parent.remove_child(child)
		child.queue_free()

func populate(contacts: Array,terms: Array,receipts: Dictionary,actor: String,rev: int,scale_percent: int,locale: String="ko") -> void:
	language = locale
	options = terms
	payments = receipts
	revision = rev
	percent = scale_percent
	for heading in headings:
		heading.add_theme_font_size_override("font_size",roundi(20*percent/100.0))
	if headings.size()==2:
		headings[0].text = _copy("연락처 수첩","Address book")
		headings[1].text = _copy("회수 의뢰 전표","Recovery order slip")
	var next_selected: String = actor if contacts.any(func(row:Dictionary)->bool:return row.actor==actor) else ""
	if next_selected!=selected:
		_remember_sheet()
		selected = next_selected
	var next_key := JSON.stringify([contacts,percent,language])
	if contact_key!=next_key:
		contact_key = next_key
		var offset := contact_scroll.scroll_vertical
		var focus := get_viewport().gui_get_focus_owner()
		var focused_contact := str(focus.name) if focus and book.is_ancestor_of(focus) else ""
		contact_labels.clear()
		_clear(book)
		for contact: Dictionary in contacts:
			var id := str(contact.actor)
			contact_labels[id] = str(contact.get("alias",contact.caption))
			var button := link(book,"contact_"+id,contact.caption,func()->void:
				if selected!=id:
					_remember_sheet()
					selected = id
					selected_contact.emit(id)
					show_sheet()
				else:
					_show_contact_selection())
			button.alignment = HORIZONTAL_ALIGNMENT_LEFT
			button.toggle_mode = true
		if contacts.is_empty(): body(book,_copy("교환한 연락처가 없습니다.","No exchanged contacts."))
		contact_scroll.set_deferred("scroll_vertical",offset)
		if not focused_contact.is_empty():
			var replacement := book.get_node_or_null(focused_contact) as Button
			if replacement: replacement.grab_focus.call_deferred()
	show_sheet()

func _show_contact_selection() -> void:
	for child in book.get_children():
		if child is Button:
			var active := str(child.name)=="contact_"+selected
			child.set_pressed_no_signal(active)
			PaperProp.ink_action(child,active)

func _remember_sheet() -> void:
	if not selected.is_empty():
		sheet_offsets[selected+"/"+preview] = sheet_scroll.scroll_vertical

func cancel_preview() -> void:
	if preview.is_empty(): return
	pending.erase(selected)
	show_sheet()

func finish_preview(actor: String,id: String) -> void:
	if pending.get(actor,{}).get("id","")!=id: return
	pending.erase(actor)
	show_sheet()

func _open_terms(option: Dictionary) -> void:
	_remember_sheet()
	var draft := option.duplicate(true)
	draft["revision"] = revision
	pending[selected] = draft
	sheet_offsets.erase(selected+"/"+str(draft.id))
	show_sheet()

func show_sheet() -> void:
	_show_contact_selection()
	var draft: Dictionary = pending.get(selected,{})
	var next_key := JSON.stringify([selected,draft,options,payments.get(selected,[]),percent,revision,language])
	if sheet_key==next_key: return
	sheet_key = next_key
	var previous_preview := preview
	preview = str(draft.get("id",""))
	var scroll_key := selected+"/"+preview
	var focused := get_viewport().gui_get_focus_owner()
	var focus_id := str(focused.name) if focused and (sheet.is_ancestor_of(focused) or footer.is_ancestor_of(focused)) else ""
	if previous_preview==preview and not selected.is_empty() and not sheet.get_children().is_empty():
		var label := sheet.get_node_or_null("order_contact") as Label
		if label and label.text==str(contact_labels.get(selected,"")):
			sheet_offsets[scroll_key] = sheet_scroll.scroll_vertical
	_clear(sheet)
	_clear(footer)
	if selected.is_empty():
		body(sheet,_copy("수첩에서 연락처를 고르세요.","Select a contact in the address book."))
		return
	var contact := body(sheet,str(contact_labels.get(selected,"")),19)
	contact.name = "order_contact"
	if not draft.is_empty():
		_show_terms(draft)
	else:
		_show_receipts()
	sheet_scroll.set_deferred("scroll_vertical",int(sheet_offsets.get(scroll_key,0)))
	if not focus_id.is_empty():
		var replacement := find_child(focus_id,true,false) as Button
		if replacement and not replacement.disabled: replacement.grab_focus.call_deferred()

func _show_terms(draft: Dictionary) -> void:
	var id := str(draft.id)
	var command := str(draft.command)
	var dispatch := command=="alpha_salvage_dispatch"
	body(sheet,_copy("발주 초안","Order draft") if dispatch else _copy("취소 초안","Cancellation draft"),20).name = "pending_order_title"
	sheet.add_child(HSeparator.new())
	body(sheet,str(draft.body)).name = "pending_order_terms"
	var valid: bool = int(draft.revision)==revision and options.any(func(option: Dictionary)->bool:
		return option.id==id and option.actor==selected and option.command==command)
	if not valid:
		body(sheet,_copy("조건을 다시 확인해야 합니다. 전표를 접고 현재 조건을 여세요.","Close the slip and review the current terms before confirming."))
	else:
		var confirm := link(footer,"phone_"+id,_copy("의뢰 확정","Confirm order") if dispatch else _copy("취소 확정","Confirm cancellation"),func()->void:
			if preview==id: confirm_order.emit(selected,id,command,int(draft.revision)))
		PaperProp.ink_action(confirm,true)
	PaperProp.ink_action(link(footer,"cancel_call",_copy("초안 접기","Close draft"),cancel_preview))

func _show_receipts() -> void:
	var current_options := 0
	for option: Dictionary in options:
		if option.actor!=selected: continue
		current_options += 1
		var dispatch: bool = option.command=="alpha_salvage_dispatch"
		var button := link(sheet,"terms_"+str(option.id),_copy("회수 조건 보기","Review recovery terms") if dispatch else _copy("의뢰 취소 조건","Review cancellation terms"),func()->void:
			_open_terms(option))
		PaperProp.ink_action(button)
	var receipts: Array = payments.get(selected,[])
	if receipts.is_empty():
		if current_options==0: body(sheet,_copy("현재 가능한 의뢰 없음","No order is available now."))
		return
	for receipt: Dictionary in receipts:
		sheet.add_child(HSeparator.new())
		for section: Dictionary in receipt.sections:
			var heading := body(sheet,str(section.heading),17)
			heading.add_theme_color_override("font_color",Color("#4d513f"))
			var record := body(sheet,str(section.body),16)
			record.name = str(section.key)
