extends RefCounted
## Counter-local selection, independent from appraisal and save authority.
const Marks = preload("res://src/presentation/b3_marking_reference.gd")
const Paper = preload("res://src/presentation/b3_paper_prop.gd")
const BACKING := preload("res://assets/art/pa_f1/folio.png")

# Use viewport-local touch capture. Mouse, wheel, scrollbar and keyboard keep
# their standard GUI routing, including the native Button press/release cycle.
class MakerScroll extends ScrollContainer:
	var finger := -1
	var origin: Vector2
	var initial_scroll := 0
	var swiped := false
	var pressed_row: Button

	func _notification(what: int) -> void:
		if what == NOTIFICATION_VISIBILITY_CHANGED and not is_visible_in_tree():
			_cancel_touch()
		elif what == NOTIFICATION_WM_WINDOW_FOCUS_OUT or what == NOTIFICATION_EXIT_TREE:
			_cancel_touch()

	func _gui_input(event: InputEvent) -> void:
		_route_pointer(event, self)

	func route_row(event: InputEvent, row: Button) -> void:
		_route_pointer(event, row)

	func _route_pointer(event: InputEvent, source: Control) -> void:
		# Godot delivers an emulated mouse event before each real touch event.
		# Consume the duplicate only after the viewport routes it to this list.
		if event.device == InputEvent.DEVICE_ID_EMULATION:
			if event is InputEventMouseMotion or (event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT):
				source.accept_event()
			return
		if event is InputEventScreenTouch:
			_touch_event(event, source)
		elif event is InputEventScreenDrag and event.index == finger:
			var delta := _list_position(event.position, source) - origin
			if not swiped and delta.length() >= scroll_deadzone:
				swiped = true
				_cancel_row_press()
			if swiped:
				scroll_vertical = roundi(initial_scroll - delta.y)
				source.accept_event()

	func _touch_event(event: InputEventScreenTouch, source: Control) -> void:
		if event.pressed:
			if finger != -1:
				source.accept_event()
				return
			finger = event.index
			origin = _list_position(event.position, source)
			initial_scroll = scroll_vertical
			swiped = false
			pressed_row = source as Button
		elif event.index == finger:
			var outside := not Rect2(Vector2.ZERO, size).has_point(_list_position(event.position, source))
			outside = outside or not Rect2(Vector2.ZERO, source.size).has_point(event.position)
			if swiped or outside or event.canceled:
				_cancel_row_press()
				source.accept_event()
			finger = -1
			pressed_row = null
		else:
			source.accept_event()

	func _list_position(at: Vector2, source: Control) -> Vector2:
		return get_global_transform_with_canvas().affine_inverse() * (source.get_global_transform_with_canvas() * at)

	func _cancel_row_press() -> void:
		if is_instance_valid(pressed_row):
			pressed_row.notification(NOTIFICATION_SCROLL_BEGIN)

	func _cancel_touch() -> void:
		_cancel_row_press()
		finger = -1
		pressed_row = null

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
	var scroll := MakerScroll.new()
	scroll.name = "rx_paf1_mark_scroll"
	scroll.custom_minimum_size.y = 198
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
		button.gui_input.connect(scroll.route_row.bind(button))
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
	picture.custom_minimum_size.y = 72
	picture.mouse_filter = Control.MOUSE_FILTER_IGNORE
	preview.add_child(picture)
	var description := Label.new()
	description.name = "rx_paf1_reference_note"
	description.text = "%s · %s"%[Marks.localized(entry.name,language),Marks.localized(entry.note,language)]
	description.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	description.add_theme_font_size_override("font_size",14)
	description.max_lines_visible = 2
	description.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	description.tooltip_text = description.text
	description.add_theme_color_override("font_color",Color("#332e27"))
	preview.add_child(description)
