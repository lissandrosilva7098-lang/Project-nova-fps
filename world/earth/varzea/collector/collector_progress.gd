extends SaveSection
## Marcos do Poço, sem inventário paralelo. O saque continua em PlayerData.

const ID := &"collector_calibration"
var cleared := false
var claimed := false


func get_section_id() -> StringName:
	return ID


func get_section_version() -> int:
	return 1


func capture_state() -> Dictionary:
	return {"cleared": cleared, "claimed": claimed}


func restore_state(data: Dictionary, _version: int) -> void:
	claimed = data.get("claimed", false) == true
	cleared = claimed or data.get("cleared", false) == true


func reset_to_defaults() -> void:
	cleared = false
	claimed = false
