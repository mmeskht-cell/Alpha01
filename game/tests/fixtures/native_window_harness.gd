extends SceneTree
## Shared native witness mechanics. No routes or entrypoint; each probe owns its fixtures.
var checks: int = 0
var failures: int = 0

func check(ok:bool,label:String)->bool:
	checks+=1
	if not ok:
		failures+=1
		printerr("FAIL: ",label)
	return ok

func frames()->void:
	await process_frame
	await process_frame
	await process_frame

func reveal(node:Control)->void:
	var p:Node=node.get_parent()
	while p!=null:
		if p is ScrollContainer:
			p.ensure_control_visible(node)
		p=p.get_parent()
	await frames()

func pointer(point:Vector2,down:bool)->void:
	var e:=InputEventMouseButton.new()
	e.button_index=MOUSE_BUTTON_LEFT
	e.pressed=down
	e.button_mask=MOUSE_BUTTON_MASK_LEFT if down else 0
	e.position=point
	e.global_position=point
	root.push_input(e,true)

func motion(point:Vector2,prior:Vector2)->void:
	var e:=InputEventMouseMotion.new()
	e.position=point
	e.global_position=point
	e.relative=point-prior
	e.button_mask=MOUSE_BUTTON_MASK_LEFT
	root.push_input(e,true)
