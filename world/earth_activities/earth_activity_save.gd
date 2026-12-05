class_name EarthActivitySave
extends SaveSection
## Apenas missões únicas e caches já coletados. Itens e XP continuam no PlayerData.

const SECTION_ID := &"earth_activities"
var _claimed: Dictionary = {}


func get_section_id() -> StringName:
	return SECTION_ID


func get_section_version() -> int:
	return 1


func has_claimed(activity_id: StringName) -> bool:
	return _claimed.has(String(activity_id))


func claim(activity_id: StringName) -> void:
	if activity_id != &"":
		_claimed[String(activity_id)] = true


func capture_state() -> Dictionary:
	var ids := _claimed.keys()
	ids.sort()
	return {"claimed": ids}


func restore_state(data: Dictionary, _version: int) -> void:
	reset_to_defaults()
	var saved: Variant = data.get("claimed", [])
	if saved is Array:
		for raw: Variant in saved:
			if raw is String and GameDefinition.is_valid_id(raw):
				claim(StringName(raw))


func reset_to_defaults() -> void:
	_claimed.clear()
