extends "res://tests/fixtures/native_window_harness.gd"
## Identical spatial and civilian host pointer/stock/capture mechanics.
var host:Control
var out:String

func button(id:String)->Button:
	for node:Node in host.find_children(id,"Button",true,false):
		if node.is_visible_in_tree() and not node.disabled:
			return node
	return null

func click(id:String)->bool:
	var b:Button=button(id)
	if not check(b!=null,"visible target "+id):
		return false
	await reveal(b)
	var point:Vector2=b.get_global_rect().get_center()
	if not check(root.get_visible_rect().has_point(point),"inside viewport "+id):
		return false
	pointer(point,true)
	pointer(point,false)
	await frames()
	return true

func capture(id:String)->void:
	await frames()
	await RenderingServer.frame_post_draw
	var img:Image=root.get_texture().get_image()
	check(img!=null and not img.is_empty() and img.save_png(out.path_join(id+".png"))==OK,"capture "+id)

func inventory_cell(id:String)->String:
	for row:Dictionary in host.runtime.view().stock:
		if row.id==id:
			return "stock_cell_"+str(row.inventory)+"_"+str(row.x)+"_"+str(row.y)
	return ""
