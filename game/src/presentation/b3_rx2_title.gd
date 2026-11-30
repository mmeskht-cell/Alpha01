extends "res://src/presentation/b3_campaign_title.gd"
const Lab = preload("res://src/content/b3_rx2_campaign_seed.gd")

func _save_root() -> String:
	return Lab.ROOT if save_directory_override.is_empty() else save_directory_override

func _inspect_slot(index: int) -> Dictionary:
	return Slots.inspect(_save_root(),index,Lab.SLOT,Lab.content)

func _ready() -> void:
	super._ready()
	if is_instance_valid(_title):
		_title.text += "\n"+_copy("협상 실험","Negotiation trial")
