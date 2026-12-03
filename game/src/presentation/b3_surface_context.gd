extends RefCounted
## Detail framing sampled from the same visible RX3 sprite. The observation
## texture is still the current material plate, and the guide never uses this.
## Rectangles are source pixel coordinates in art/rx3/items/*.png.
## Destinations are on the same 96 px grid as the existing specimen art.
const VIEWS := {
	"food_01_sardines": {
		"front/can_exterior": [Rect2i(5,21,112,7),Rect2i(0,0,96,8)],
		"front/can_lid": [Rect2i(5,21,112,7),Rect2i(0,0,96,8)],
	},
	"food_02_canned_meat": {
		"front/can_exterior": [Rect2i(17,21,86,7),Rect2i(0,0,96,8)],
	},
	"portable_radio": {
		"front/shell": [Rect2i(7,19,102,7),Rect2i(0,0,96,8)],
		"front/display": [Rect2i(67,30,36,6),Rect2i(0,0,96,8)],
	},
	"fictional_watch_p2": {
		"front/front_crystal": [Rect2i(44,26,37,9),Rect2i(0,0,96,10)],
		"back/caseback": [Rect2i(45,26,34,8),Rect2i(0,0,96,9)],
	},
	"f3_receiver_v1": {
		"front/outer_housing": [Rect2i(9,18,102,9),Rect2i(0,0,96,10)],
	},
	"demo_electronics": {
		"front/outer_case": [Rect2i(12,26,92,8),Rect2i(0,0,96,9)],
	},
}
const MODULE_ART := {"f3_part_a":"f3_module_a","f3_part_b":"f3_module_b"}
const GRID := 96.0

static func frame(model: String,side: String,target: String,texture: Texture2D) -> Dictionary:
	if texture==null: return {}
	var entry: Array = VIEWS.get(model,{}).get(side+"/"+target,[])
	if entry.is_empty(): return {}
	var bounds := Rect2i(Vector2i.ZERO,Vector2i(texture.get_size()))
	var source: Rect2i = entry[0]
	if not bounds.encloses(source): return {}
	var inset := AtlasTexture.new()
	inset.atlas = texture
	inset.region = Rect2(source)
	inset.filter_clip = true
	return {"texture":inset,"placement":entry[1]}

static func mount(sample: TextureRect,context: Dictionary,inside_lens: bool=false) -> void:
	if context.is_empty(): return
	var destination := Rect2(context.placement)
	if inside_lens:
		# Keep the same public sprite reference within the circular glass.
		var ratio := 52.0/destination.size.x
		destination = Rect2(Vector2(22,14),destination.size*ratio)
	var edge := TextureRect.new()
	edge.name = "rx_observed_context"
	edge.texture = context.texture
	edge.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	edge.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	edge.stretch_mode = TextureRect.STRETCH_SCALE
	edge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	# TextureRect can be wider than the centered square. This overlay follows
	# that square at either reading width and occupies only its outer edge.
	sample.add_child(edge)
	var fit := func()->void:
		var size_px := minf(sample.size.x,sample.size.y)
		var origin := (sample.size-Vector2.ONE*size_px)*0.5
		edge.position = origin+Vector2(destination.position)*size_px/GRID
		edge.size = Vector2(destination.size)*size_px/GRID
	sample.resized.connect(fit)
	fit.call()
