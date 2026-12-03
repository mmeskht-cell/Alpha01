extends RefCounted
## A reference plate, its derived card, and the drag ghost share one card face.
const Art = preload("res://src/presentation/b3_rx3_art.gd")
const Paper = preload("res://src/presentation/b3_paper_prop.gd")

static func mount(button: Button,card: Dictionary,points: int,held: bool,plate: bool) -> TextureRect:
	button.clip_contents = true
	button.set_meta("card_key",str(card.key))
	button.set_meta("card_kind",str(card.kind))
	button.set_meta("card_slot",str(card.slot))
	button.set_meta("card_value",str(card.value))
	var caption := str(card.title) if str(card.topic).is_empty() else "%s · %s"%[card.topic,card.title]
	button.tooltip_text = caption
	if card.has("evidence"): button.tooltip_text += " · "+str(card.evidence)
	button.accessibility_name = caption
	if plate: button.flat = true
	else: Paper.desk_card(button,card.kind=="hypothesis",held)
	var margins := MarginContainer.new()
	margins.mouse_filter = Control.MOUSE_FILTER_IGNORE
	button.add_child(margins)
	margins.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	if not plate:
		for edge: String in ["left","right","top","bottom"]:
			margins.add_theme_constant_override("margin_"+edge,5)
	var content := HBoxContainer.new()
	content.mouse_filter = Control.MOUSE_FILTER_IGNORE
	margins.add_child(content)
	content.add_theme_constant_override("separation",6)
	var image: TextureRect
	if has_specimen(card):
		image = TextureRect.new()
		image.name = "CardPlate"
		image.texture = card.get("texture")
		if plate and held: image.modulate = Color(0.72,0.72,0.72)
		image.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		image.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		image.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		image.mouse_filter = Control.MOUSE_FILTER_IGNORE
		image.size_flags_horizontal = Control.SIZE_EXPAND_FILL if plate else Control.SIZE_SHRINK_BEGIN
		image.custom_minimum_size.x = 0 if plate else 37
		content.add_child(image)
	if not plate:
		var copy := VBoxContainer.new()
		copy.alignment = BoxContainer.ALIGNMENT_CENTER
		copy.mouse_filter = Control.MOUSE_FILTER_IGNORE
		copy.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		content.add_child(copy)
		if not str(card.topic).is_empty():
			_print(copy,str(card.topic),maxi(11,points-2),Color("#514837"))
		_print(copy,str(card.title),points,Color("#30271d"),not has_specimen(card))
		if card.has("evidence"):
			var clip := TextureRect.new()
			clip.texture = Art.PAPER
			clip.custom_minimum_size = Vector2(14,20)
			clip.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			clip.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			clip.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
			clip.mouse_filter = Control.MOUSE_FILTER_IGNORE
			content.add_child(clip)
	return image

static func _print(parent: Control,caption: String,points: int,ink: Color,wrap: bool=false) -> void:
	var label := Label.new()
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.text = caption
	if wrap:
		label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	else:
		label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	label.add_theme_font_size_override("font_size",points)
	label.add_theme_color_override("font_color",ink)
	parent.add_child(label)

static func ghost(card: Dictionary,points: int) -> Control:
	var sheet := Control.new()
	sheet.name = "rx373_drag_extract"
	sheet.mouse_filter = Control.MOUSE_FILTER_IGNORE
	sheet.position = Vector2(12,-44)
	var pictured := has_specimen(card)
	var left := 83.0 if pictured else 13.0
	var width := 246.0-left-14.0
	var title_height := print_height(sheet,str(card.title),points,width)
	sheet.size = Vector2(246,maxf(94.0,44.0+title_height))
	stock(sheet,LEAF,Rect2(Vector2.ZERO,sheet.size))
	if pictured:
		specimen(sheet,card,Rect2(13,14,63,63))
	caption(sheet,str(card.get("kind_label",card.topic)),maxi(12,points-2),Rect2(left,9,width,24),false)
	print_block(sheet,str(card.title),points,Vector2(left,33),width)
	return sheet


const FOLDER = preload("res://assets/art/rx373/folder.png")
const POCKET = preload("res://assets/art/rx373/pocket.png")
const LEAF = preload("res://assets/art/rx373/leaf.png")
const DOCUMENT_INK := Color("#30271d")

static func stock(parent: Control, texture: Texture2D, area: Rect2) -> NinePatchRect:
	var art := NinePatchRect.new()
	art.texture = texture
	art.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	art.mouse_filter = Control.MOUSE_FILTER_IGNORE
	art.patch_margin_left = 8
	art.patch_margin_right = 8
	art.patch_margin_top = 10
	art.patch_margin_bottom = 8
	parent.add_child(art)
	art.position = area.position
	art.size = area.size
	return art

static func caption(parent: Control, text: String, points: int, area: Rect2, wrap: bool) -> Label:
	var label := Label.new()
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.text = text
	label.add_theme_color_override("font_color",DOCUMENT_INK)
	label.add_theme_font_size_override("font_size",points)
	if wrap:
		label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	else:
		label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	parent.add_child(label)
	label.position = area.position
	label.size = area.size
	return label

static func has_specimen(card: Dictionary) -> bool:
	return card.get("texture") is Texture2D

static func specimen(parent: Control, card: Dictionary, area: Rect2) -> void:
	if not has_specimen(card): return
	var plate := TextureRect.new()
	plate.name = "CardPlate"
	plate.texture = card.get("texture")
	plate.mouse_filter = Control.MOUSE_FILTER_IGNORE
	plate.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	plate.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	plate.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	parent.add_child(plate)
	plate.position = area.position
	plate.size = area.size

static func stamp_color(card: Dictionary) -> Color:
	match str(card.get("kind","")):
		"fact": return Color("#63755b")
		"record": return Color("#627477")
		_: return Color("#9a6c3e")

static func rule(parent: Control, ink: Color, rect: Rect2) -> void:
	var line := ColorRect.new()
	line.color = ink
	line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(line)
	line.position = rect.position
	line.size = rect.size

static func form_plate(parent: Control, card: Dictionary, area: Rect2) -> void:
	if not has_specimen(card): return
	var slot := str(card.slot)
	var color := stamp_color(card)
	if card.kind=="fact":
		rule(parent,color.darkened(0.14),area)
	elif slot=="exterior":
		rule(parent,Color("#aa9174"),area)
		rule(parent,color,Rect2(area.position.x,area.end.y-5,area.size.x,3))
	elif slot=="identity":
		rule(parent,Color("#b9ae91"),area)
		for y in range(int(area.position.y+7),int(area.end.y)-4,8):
			rule(parent,Color("#aaa085"),Rect2(area.position.x+4,y,area.size.x-8,1))
	elif slot=="material":
		rule(parent,Color("#9a9c85"),area)
	else:
		rule(parent,Color("#b4a37d"),area)
		rule(parent,color,Rect2(area.end.x-5,area.position.y,3,area.size.y))
	specimen(parent,card,area.grow(-4))

static func print_block(parent: Control, line: String, points: int, start: Vector2, width: float) -> Label:
	# Godot 4.7 needs an explicit maximum width for autowrapped Labels.
	# Establish it before inserting text: a transient zero-width minimum
	# height must never become the following block's layout position.
	var label := Label.new()
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.add_theme_color_override("font_color",DOCUMENT_INK)
	label.add_theme_font_size_override("font_size",points)
	label.custom_maximum_size = Vector2(width,-1.0)
	label.custom_minimum_size = Vector2(width,0.0)
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	parent.add_child(label)
	label.position = start
	label.size = Vector2(width,print_height(label,line,points,width))
	label.text = line
	label.size = Vector2(width,print_height(label,line,points,width))
	return label

static func print_height(control: Control, line: String, points: int, width: float) -> float:
	var flags := TextServer.BREAK_MANDATORY|TextServer.BREAK_WORD_BOUND|TextServer.BREAK_ADAPTIVE
	var font := control.get_theme_font("font","Label")
	var measured := font.get_multiline_string_size(line,HORIZONTAL_ALIGNMENT_LEFT,width,points,-1,flags).y
	var lines := maxi(1,ceili(measured/maxf(1.0,font.get_height(points))))
	return ceilf(measured)+float(lines*maxi(0,control.get_theme_constant("line_spacing","Label")))+6.0
