extends RefCounted
## Counter-local selection, independent from appraisal and save authority.
const Marks = preload("res://src/presentation/b3_marking_reference.gd")
const Paper = preload("res://src/presentation/b3_paper_prop.gd")
const BACKING := preload("res://assets/art/pa_f1/folio.png")

# Native touch input is handled locally, without depending on desktop mouse
# emulation or touchscreen detection. Mouse, wheel and keyboard remain native.
class MakerScroll extends ScrollContainer:
	var maker_rows: Array[Button] = []
	var finger: int = -1
	var origin: Vector2
	var initial_scroll: int = 0
	var swiped: bool = false
	var tapped_row: Button

	func _inside(control: Control, at: Vector2) -> bool:
		return Rect2(Vector2.ZERO, control.size).has_point(
			control.get_global_transform_with_canvas().affine_inverse() * at)

	func _row_at(at: Vector2) -> Button:
		if not _inside(self, at):
			return null
		for row: Button in maker_rows:
			if is_instance_valid(row) and row.is_visible_in_tree() and not row.disabled and _inside(row, at):
				return row
		return null

	func _input(event: InputEvent) -> void:
		if not is_visible_in_tree():
			finger = -1
			tapped_row = null
			return
		# Suppress only the duplicate emulated press. The viewport must still
		# receive mouse motion and release to update hover and clear mouse focus.
		if event is InputEventMouseButton and event.device == InputEvent.DEVICE_ID_EMULATION:
			if event.button_index == MOUSE_BUTTON_LEFT and event.pressed and _inside(self, event.position):
				get_viewport().set_input_as_handled()
			return
		if event is InputEventScreenTouch:
			if event.pressed:
				if finger != -1 or not _inside(self, event.position):
					return
				finger = event.index
				origin = get_global_transform_with_canvas().affine_inverse() * event.position
				initial_scroll = scroll_vertical
				swiped = false
				tapped_row = _row_at(event.position)
				get_viewport().set_input_as_handled()
			elif event.index == finger:
				var row: Button = tapped_row
				var tap: bool = not event.canceled and not swiped and is_instance_valid(row) and row == _row_at(event.position)
				finger = -1
				tapped_row = null
				get_viewport().set_input_as_handled()
				if tap:
					row.grab_focus()
					row.pressed.emit()
		elif event is InputEventScreenDrag and event.index == finger:
			var delta: Vector2 = get_global_transform_with_canvas().affine_inverse() * event.position - origin
			if delta.length() >= scroll_deadzone:
				swiped = true
				tapped_row = null
			if swiped:
				scroll_vertical = roundi(initial_scroll - delta.y)
			get_viewport().set_input_as_handled()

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
		scroll.maker_rows.append(button)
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
	# MakerScroll separates a tap from a swipe before selection.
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
