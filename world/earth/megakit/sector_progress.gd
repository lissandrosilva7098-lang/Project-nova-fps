extends SaveSection
## Marcos exclusivos da Estação Aurora. XP e itens continuam no PlayerData.

const ID := &"aurora_sector_recovery"
var cleared := false
var claimed := false
var diagnostic_read := false
var diagnostic_claimed := false


func get_section_id() -> StringName:
	return ID


func get_section_version() -> int:
	return 1


func capture_state() -> Dictionary:
	return {"cleared": cleared, "claimed": claimed, "diagnostic_read": diagnostic_read,
		"diagnostic_claimed": diagnostic_claimed}


func restore_state(data: Dictionary, _version: int) -> void:
	claimed = data.get("claimed", false) == true
	cleared = claimed or data.get("cleared", false) == true
	diagnostic_claimed = claimed and data.get("diagnostic_claimed", false) == true
	diagnostic_read = claimed and (diagnostic_claimed or data.get("diagnostic_read", false) == true)


func reset_to_defaults() -> void:
	cleared = false
	claimed = false
	diagnostic_read = false
	diagnostic_claimed = false
