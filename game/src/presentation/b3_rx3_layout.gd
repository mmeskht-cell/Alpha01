extends RefCounted
## The shop uses a centered 16:9 design stage; the title uses the same inset
## on mobile while allowing the illustration to bleed to the display edge.
const STAGE := Vector2(1280,720)

static func safe_content(control: Control) -> Rect2:
	var full := Rect2(Vector2.ZERO,control.size)
	if not (OS.has_feature("android") or OS.has_feature("ios")):
		return full
	var window := control.get_window()
	var display := DisplayServer.get_display_safe_area()
	var native_size := Vector2(window.size)
	if not display.has_area() or native_size.x<=0.0 or native_size.y<=0.0:
		return full
	var to_canvas := full.size/native_size
	var local_safe := Rect2(Vector2(display.position-window.position)*to_canvas,Vector2(display.size)*to_canvas)
	var clipped := full.intersection(local_safe)
	return clipped if clipped.has_area() else full
