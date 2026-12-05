extends RefCounted
## Counter-local selection, independent from appraisal and save authority.
const Marks = preload("res://src/presentation/b3_marking_reference.gd")
const Paper = preload("res://src/presentation/b3_paper_prop.gd")
const BACKING := preload("res://assets/art/pa_f1/folio.png")

var chapter := ""
var category := 0
var selected := ""
var scroll_row := 0

func reset() -> void:
	chapter = ""
	category = 0
	selected = ""
	scroll_row = 0

func choose_category(index: int) -> void:
	if index==category or index<0 or index>=Marks.categories().size():
		return
	category = index
	selected = ""
	scroll_row = 0

func draw_marking(parent: VBoxContainer, language: String, picker: Callable, redraw: Callable) -> void:
	var categories := Marks.categories()
	if categories.is_empty():
		return
	var names: Array = []
	var ids: Array = []
	for index: int in categories.size():
		var group: Dictionary = categories[index]
		names.append("%s · %d"%[Marks.localized(group.name,language),group.makers.size()])
		ids.append(str(index))
	var menu: OptionButton = picker.call(parent,"rx_paf1_categories",ids,names,str(category),
		func(value: String)->void:
			choose_category(value.to_int())
			redraw.call())
	menu.accessibility_name = "품목군" if language=="ko" else "Product group"
	var scroll := ScrollContainer.new()
	scroll.name = "rx_paf1_mark_scroll"
	scroll.custom_minimum_size.y = 210
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_ALWAYS
	scroll.follow_focus = true
	scroll.scroll_deadzone = 14
	scroll.focus_mode = Control.FOCUS_ALL
	parent.add_child(scroll)
	var rows := VBoxContainer.new()
	rows.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(rows)
	var preview := VBoxContainer.new()
	preview.name = "rx_paf1_mark_preview"
	parent.add_child(preview)
	var options: Array[Button] = []
	var makers: Array = categories[category].makers
	for entry: Dictionary in makers:
		var button := Button.new()
		button.name = "rx_paf1_maker_"+str(entry.id)
		button.text = Marks.localized(entry.name,language)
		button.tooltip_text = button.text
		button.alignment = HORIZONTAL_ALIGNMENT_LEFT
		button.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		button.custom_minimum_size.y = 48
		button.icon = Marks.plate(entry.image)
		button.add_theme_constant_override("icon_max_width",94)
		button.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		button.toggle_mode = true
		button.set_pressed_no_signal(selected==entry.id)
		Paper.ink_action(button,true)
		rows.add_child(button)
		options.append(button)
		button.pressed.connect(_choose_mark.bind(entry,button,options,scroll,preview,language))
	var active: Dictionary = {}
	for row: Dictionary in makers:
		if row.id==selected:
			active = row
			break
	_show_mark(preview,active,language)
	var restored := scroll_row
	var selection_category := category
	_restore_scroll(scroll,selection_category,restored)

func _restore_scroll(scroll: ScrollContainer, selection_category: int, restored: int) -> void:
	await scroll.get_tree().process_frame
	if not is_instance_valid(scroll) or not scroll.is_inside_tree() or selection_category!=category:
		return
	scroll.scroll_vertical = restored
	scroll.get_v_scroll_bar().value_changed.connect(func(value: float)->void:
		if scroll.is_inside_tree() and selection_category==category:
			scroll_row = roundi(value))

func _choose_mark(entry: Dictionary,button: Button,options: Array[Button],scroll: ScrollContainer,
		preview: VBoxContainer,language: String) -> void:
	# On touch, ScrollContainer cancels the pending press once swipe starts.
	# Rows have only selection actions and are never drag sources.
	selected = str(entry.id)
	scroll_row = scroll.scroll_vertical
	for option: Button in options:
		option.set_pressed_no_signal(option==button)
	_show_mark(preview,entry,language)

func _show_mark(preview: VBoxContainer, entry: Dictionary, language: String) -> void:
	for child: Node in preview.get_children():
		preview.remove_child(child)
		child.queue_free()
	var korean := language=="ko"
	var heading := Label.new()
	heading.name = "rx_paf1_reference_caption"
	heading.text = "공개 제조사 표식 · 읽기 전용" if korean else "Public maker mark · Reference only"
	heading.add_theme_color_override("font_color",Color("#332e27"))
	preview.add_child(heading)
	if entry.is_empty():
		return
	var picture := TextureRect.new()
	picture.name = "rx_paf1_reference_image"
	picture.texture = Marks.plate(entry.image)
	picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	picture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	picture.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	picture.custom_minimum_size.y = 80
	picture.mouse_filter = Control.MOUSE_FILTER_IGNORE
	preview.add_child(picture)
	var description := Label.new()
	description.name = "rx_paf1_reference_note"
	description.text = "%s · %s"%[Marks.localized(entry.name,language),Marks.localized(entry.note,language)]
	description.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	description.add_theme_color_override("font_color",Color("#332e27"))
	preview.add_child(description)
