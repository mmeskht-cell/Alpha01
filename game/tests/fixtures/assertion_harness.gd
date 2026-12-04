extends SceneTree
## Independent scenario assertion accounting; no entrypoint or shared fixtures.
var checks: int = 0
var failures: int = 0

func check(ok: bool, label: String) -> bool:
	checks += 1
	if not ok:
		failures += 1
		printerr("FAIL: ",label)
	return ok

## The supplied revision is read once by the caller; action IDs remain route-specific.
func _revision_request(revision: Variant, prefix: String, kind: String, payload: Dictionary) -> Dictionary:
	return {"action_id":prefix+str(revision+1),"expected_revision":revision,"type":kind,"payload":payload}

func _press_visible_button(host: Control, id: String, label: String) -> bool:
	var button := host.find_child(id,true,false) as Button
	if not check(button != null and button.is_visible_in_tree() and not button.disabled,label+id):
		return false
	button.pressed.emit()
	return true

## Same source-bound session initialization, preserving empty-source policy and errors.
func _fresh_alpha_session(source: Dictionary, label: String, reject_empty: bool = true, empty_label: String = "") -> RefCounted:
	var session := preload("res://src/domain/game_session.gd").new()
	if (reject_empty and source.is_empty()) or not session.initialize(source.defs,source.state,false,false,{},source.alpha_profile):
		printerr(label,empty_label if not empty_label.is_empty() and source.is_empty() else session.initialization_error())
		return null
	return session
