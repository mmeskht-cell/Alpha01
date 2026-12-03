extends RefCounted
## Common on-disk witness format for separately invoked Stable checks.

static func write(path: String, checkout: String, game_tree: String, details: Dictionary) -> bool:
	var file := FileAccess.open(path, FileAccess.WRITE)
	if file == null:
		return false
	var witness := {"checkout":checkout,"game_tree":game_tree}
	witness.merge(details)
	file.store_string(JSON.stringify(witness,"\t")+"\n")
	file.flush()
	var success := file.get_error() == OK
	file.close()
	return success
