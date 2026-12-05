extends RefCounted
## Public maker references and raster typography for already-acquired readings.
## The catalog has no model, specimen, serial, or authority bindings.
const DATA := "res://data/presentation/pa_f1_marks.json"
const GLYPHS := preload("res://assets/art/pa_f1/reading_glyphs.png")
const ALPHABET := "ABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789- ."
const SLOTS := ["casing_detail","batch_detail"]
static var _categories: Array = []

static func categories() -> Array:
	if _categories.is_empty():
		var data: Variant = JSON.parse_string(FileAccess.get_file_as_string(DATA))
		if data is Dictionary and data.get("categories") is Array:
			_categories = data.categories
	return _categories

static func localized(value: Dictionary, language: String) -> String:
	return str(value.get(language,value.get("ko","")))

static func plate(path: String) -> Texture2D:
	return ResourceLoader.load(path,"Texture2D") as Texture2D

static func reading_texture(slot: String, observed: Dictionary) -> Texture2D:
	if slot not in SLOTS or not observed.get("current",false):
		return null
	var reading := str(observed.get("value",""))
	if reading.is_empty() or reading.length()>20:
		return null
	for index: int in reading.length():
		if ALPHABET.find(reading[index])<0:
			return null
	var source := GLYPHS.get_image()
	if source==null or (source.is_compressed() and source.decompress()!=OK):
		return null
	source.convert(Image.FORMAT_RGBA8)
	var width := maxi(108,reading.length()*10+16)
	var image := Image.create(width,52,false,Image.FORMAT_RGBA8)
	image.fill(Color("#bea982"))
	var left := (width-reading.length()*10)>>1
	for i: int in reading.length():
		var offset := ALPHABET.find(reading[i])*10
		image.blend_rect(source,Rect2i(offset,0,10,18),Vector2i(left+i*10,17))
	image.resize(width*2,104,Image.INTERPOLATE_NEAREST)
	return ImageTexture.create_from_image(image)
