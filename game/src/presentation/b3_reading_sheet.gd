extends ScrollContainer
## Paper is drawn by the caller. The text follows the actual font and width.
const Paper = preload("res://src/presentation/b3_paper_prop.gd")

var rows := VBoxContainer.new()

func _init() -> void:
	horizontal_scroll_mode = SCROLL_MODE_DISABLED
	follow_focus = true
	focus_mode = FOCUS_ALL
	rows.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rows.add_theme_constant_override("separation",4)
	add_child(rows)

func line(id: String, caption: String, font_size: int) -> Label:
	var label := Label.new()
	label.name = id
	label.text = caption
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.add_theme_font_size_override("font_size",font_size)
	label.add_theme_color_override("font_color",Paper.INK)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rows.add_child(label)
	return label
