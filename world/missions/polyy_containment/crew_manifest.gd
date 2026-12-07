extends RefCounted
## File names/animations as delivered by the verified CC0 Polyy package.
const ASSET_ROOT := "res://assets/thirdparty/polyy_native/"
const HOSTILES := {
	&"containment_scout": ["scout", 1.66],
	&"containment_soldier": ["soldier", 1.72],
	&"containment_bounty_hunter": ["bounty_hunter", 1.78],
	&"containment_daredevil": ["daredevil", 1.60],
	&"containment_mercenary": ["mercenary", 1.82],
	&"containment_scavenger": ["scavenger", 1.50],
	&"containment_enforcer": ["enforcer", 1.96],
}
const CREW := [
	["diplomat", "Diplomata • agente de evacuação", "Idle Listening", Vector3(-6.8, .035, 1.35), .55],
	["medic", "Médica • triagem", "Idle Alert", Vector3(-8.0, .035, -1.5), .86],
	["trader", "Comerciante • civil resgatado", "Idle Relaxed", Vector3(-6.6, .035, -3.7), 1.25],
	["mechanic", "Mecânico • alimentação", "Idle Alert", Vector3(7.6, .035, -22.3), -.77],
	["bartender", "Cozinheira • apoio logístico", "Idle Relaxed", Vector3(6.7, .035, -25.4), -1.24],
	["racer", "Piloto de corridas • batedor civil", "Talk", Vector3(8.1, .035, -27.8), -.94],
	["courier", "Mensageira • cópia do registro", "Talk Lively", Vector3(-7.5, .035, -47.1), 1.02],
	["astronaut", "Astronauta • unidade de busca", "Idle Listening", Vector3(-8.1, .035, -49.8), .88],
	["pilot", "Piloto • evacuação", "Idle Alert", Vector3(-7.4, .035, -52.2), .96],
]


static func path_for(suffix: String) -> String:
	return ASSET_ROOT + "alien_" + suffix + ".glb"


static func clip(player: AnimationPlayer, authored_name: String) -> StringName:
	if player == null:
		return &""
	var key := authored_name.to_lower().replace(" ", "").replace("_", "")
	for candidate: StringName in player.get_animation_list():
		var value := String(candidate).get_slice("/", String(candidate).get_slice_count("/") - 1)
		if value.to_lower().replace(" ", "").replace("_", "") == key:
			return candidate
	return &""
