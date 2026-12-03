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
	var caption := "%s · %s"%[card.topic,card.title]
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
	var image := TextureRect.new()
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
		_print(copy,str(card.topic),maxi(11,points-2),Color("#514837"))
		_print(copy,str(card.title),points,Color("#30271d"))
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

static func _print(parent: Control,caption: String,points: int,ink: Color) -> void:
	var label := Label.new()
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.text = caption
	label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	label.add_theme_font_size_override("font_size",points)
	label.add_theme_color_override("font_color",ink)
	parent.add_child(label)

static func ghost(card: Dictionary,points: int) -> Control:
	var panel := PanelContainer.new()
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.custom_minimum_size = Vector2(216,60)
	var backing := StyleBoxFlat.new()
	backing.bg_color = Color("#bba477")
	backing.shadow_color = Color("#12140fba")
	backing.shadow_offset = Vector2(4,5)
	backing.shadow_size = 6
	panel.add_theme_stylebox_override("panel",backing)
	var face := Button.new()
	face.mouse_filter = Control.MOUSE_FILTER_IGNORE
	face.focus_mode = Control.FOCUS_NONE
	panel.add_child(face)
	mount(face,card,points,true,false)
	return panel
