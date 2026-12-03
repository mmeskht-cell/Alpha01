extends Control
## Irregular paper silhouettes drawn under real labels and hit targets.
const INK := Color("#392d22")
var form := "card"

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE

func _draw() -> void:
	draw_on(self,size,form)

static func draw_on(canvas: CanvasItem, extent: Vector2, crease: String) -> void:
	if extent.x<24.0 or extent.y<24.0: return
	var w := extent.x
	var h := extent.y
	var fold := minf(24.0,h*0.20)
	var shape := PackedVector2Array([Vector2(4,6),Vector2(w-fold,2),Vector2(w-3,fold),Vector2(w-7,h-8),Vector2(w*0.68,h-5),Vector2(12,h-3),Vector2(3,h*0.50)])
	var shadow := PackedVector2Array()
	for point: Vector2 in shape: shadow.append(point+Vector2(4,6))
	canvas.draw_colored_polygon(shadow,Color("#19120fb5"))
	var stock := Color("#d3c3a3")
	match crease:
		"receipt": stock = Color("#e2d3ae")
		"notes": stock = Color("#d0bc94")
		"file","order": stock = Color("#c6b18c")
		"contract": stock = Color("#d8c6a5")
		"intake": stock = Color("#c7c8af")
		"pawn": stock = Color("#cbba93")
		"exchange": stock = Color("#cdccba")
		"news": stock = Color("#b2a58a")
		"marked": stock = Color("#dfc497")
		"shown": stock = Color("#c2c6ad")
		"book":
			_book(canvas,w,h)
			return
	if crease in ["file","contract","order","news"]:
		var leaf := PackedVector2Array([Vector2(11,0),Vector2(w-14,1),Vector2(w-1,h-17),Vector2(w-19,h-2),Vector2(1,h-10)])
		canvas.draw_colored_polygon(leaf,Color("#a28c6e"))
	canvas.draw_colored_polygon(shape,stock)
	var edge := shape.duplicate()
	edge.append(shape[0])
	canvas.draw_polyline(edge,Color("#98805e"),1)
	canvas.draw_colored_polygon(PackedVector2Array([Vector2(w-fold,2),Vector2(w-fold+1,fold+4),Vector2(w-3,fold)]),stock.darkened(0.22))
	if crease in ["price","receipt","file","notes"]:
		var y := roundf(h*0.31)
		canvas.draw_line(Vector2(17,y),Vector2(w-18,y-2),Color("#8a6c4c59"))
	match crease:
		"contract":
			canvas.draw_line(Vector2(24,55),Vector2(w-25,55),Color("#826644"),2)
			canvas.draw_line(Vector2(24,h-62),Vector2(w-25,h-62),Color("#826644"))
		"intake":
			canvas.draw_line(Vector2(16,12),Vector2(16,h-14),Color("#587064"),3)
			canvas.draw_line(Vector2(24,55),Vector2(w-23,55),Color("#718479"),2)
		"pawn":
			canvas.draw_line(Vector2(16,h-55),Vector2(w-13,h-55),Color("#846346"),2)
			canvas.draw_circle(Vector2(w-32,27),9,Color("#a78b66"),false,2)
		"exchange":
			canvas.draw_line(Vector2(22,55),Vector2(w-20,55),Color("#627473"),2)
			canvas.draw_line(Vector2(22,h-61),Vector2(w-20,h-61),Color("#627473"),2)
	if crease=="shown":
		canvas.draw_line(Vector2(14,17),Vector2(14,h-15),Color("#51674b"),3)
	elif crease=="marked":
		canvas.draw_line(Vector2(14,20),Vector2(14,h-17),Color("#8d592c"),2)
	elif crease=="news":
		canvas.draw_line(Vector2(w*0.49,8),Vector2(w*0.51,h-10),Color("#78694f89"))
		for y in range(23,int(h)-8,8):
			canvas.draw_line(Vector2(15,y),Vector2(w*0.43,y),Color("#7c6a506a"))
			canvas.draw_line(Vector2(w*0.57,y+2),Vector2(w-18,y+2),Color("#7c6a506a"))
	# Sparse, deterministic fibers keep the print clean at 100% and 150%.
	for n in range(12):
		var x := 17+fposmod(float(n*71),maxf(1,w-36))
		var y := 11+fposmod(float(n*23),maxf(1,h-22))
		canvas.draw_rect(Rect2(x,y,2+(n%3),1),Color("#795e3e20"))

static func _book(canvas: CanvasItem, w: float,h: float) -> void:
	canvas.draw_colored_polygon(PackedVector2Array([Vector2(4,12),Vector2(w-3,8),Vector2(w-1,h-6),Vector2(7,h-1)]),Color("#433b30"))
	canvas.draw_colored_polygon(PackedVector2Array([Vector2(9,14),Vector2(w-9,12),Vector2(w-6,h-10),Vector2(11,h-7)]),Color("#a99471"))
	canvas.draw_colored_polygon(PackedVector2Array([Vector2(15,12),Vector2(36,6),Vector2(45,15),Vector2(w-25,4),Vector2(w-13,15),Vector2(w-12,h-16),Vector2(46,h-12),Vector2(25,h-17),Vector2(12,h-11)]),Color("#d9c9a7"))
	canvas.draw_line(Vector2(34,7),Vector2(38,h-16),Color("#a58d66"),4)
	canvas.draw_line(Vector2(41,15),Vector2(44,h-13),Color("#f0dfbb"),2)
	canvas.draw_line(Vector2(50,65),Vector2(w-23,65),Color("#9e8561"),1)
	canvas.draw_colored_polygon(PackedVector2Array([Vector2(w-56,2),Vector2(w-40,2),Vector2(w-39,29),Vector2(w-48,24),Vector2(w-55,29)]),Color("#85644c"))

static func ink_action(button: Button, marked: bool = false, padding: float = 8.0) -> void:
	for state: String in ["normal","hover","pressed","disabled","focus"]:
		var style := StyleBoxFlat.new()
		style.bg_color = Color.TRANSPARENT if state in ["normal","disabled","focus"] else Color("#94693d2d")
		style.border_color = Color("#785537") if marked or state!="normal" else Color("#9a7e576c")
		style.border_width_bottom = 2 if state!="disabled" else 0
		style.content_margin_left = padding
		style.content_margin_right = padding
		button.add_theme_stylebox_override(state,style)
	for key: String in ["font_color","font_hover_color","font_pressed_color","font_focus_color","font_hover_pressed_color"]:
		button.add_theme_color_override(key,INK)
	button.add_theme_color_override("font_disabled_color",Color("#65584a"))


## The paper face uses the button bounds; the decorative shadow adds no hit area.
static func desk_card(button: Button, placed: bool, held: bool) -> void:
	ink_action(button,placed,5)
	for state: String in ["normal","hover","pressed","hover_pressed","disabled"]:
		var paper := StyleBoxFlat.new()
		paper.bg_color = Color("#d1b88b")
		if held: paper.bg_color = Color("#a9b9a0")
		elif placed: paper.bg_color = Color("#ddc7a0")
		if state=="hover": paper.bg_color = paper.bg_color.lightened(0.085)
		if state=="disabled": paper.bg_color = Color("#a89f86")
		paper.border_color = Color("#6f795e") if held else Color("#7d684b")
		paper.border_width_left = 4 if placed or held else 2
		paper.border_width_bottom = 4
		paper.corner_radius_top_right = 4
		paper.content_margin_left = 6
		paper.content_margin_right = 6
		paper.shadow_color = Color("#161a13a8")
		paper.shadow_size = 3 if held else 2
		paper.shadow_offset = Vector2(2,3)
		button.add_theme_stylebox_override(state,paper)
	var focus := StyleBoxFlat.new()
	focus.bg_color = Color.TRANSPARENT
	focus.border_color = Color("#43372a")
	focus.set_border_width_all(2)
	button.add_theme_stylebox_override("focus",focus)
