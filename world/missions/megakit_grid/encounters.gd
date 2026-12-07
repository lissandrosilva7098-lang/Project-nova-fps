extends RefCounted
## Monta apenas os pontos de combate da missão de sala dedicada. Não inicia
## ondas por si: MissionRunner decide quando a porta e o objetivo liberam a IA.
## Os encaixes vêm da planta real e ficam no espaço local do WorldRoot.

const NAME := &"GridEncounterSpawner"
const GATE := &"grid_gate"
const FLANK := &"grid_flank"
const CORE := &"grid_core"
const GROUPS: Array[StringName] = [GATE, FLANK, CORE]


static func mount(world: Node3D, slots: Dictionary) -> EncounterSpawner:
	if not is_instance_valid(world) or not world.is_inside_tree():
		return null
	var existing := world.get_node_or_null(NodePath(String(NAME))) as EncounterSpawner
	if existing != null:
		return existing
	# Valide antes de criar o nó. Uma sala incompleta não deve ter inimigos
	# surgindo no lugar genérico do spawner ou no ponto do jogador.
	var transforms: Dictionary = {}
	for group: StringName in GROUPS:
		var locations: Variant = slots.get(group, [])
		if locations is not Array or locations.size() < 2:
			push_error("Grade MegaKit precisa de dois encaixes em %s." % group)
			return null
		var sockets: Array[Transform3D] = []
		for slot: Variant in locations:
			var local := Transform3D.IDENTITY
			if slot is Marker3D and is_instance_valid(slot) and world.is_ancestor_of(slot):
				local = world.global_transform.affine_inverse() * slot.global_transform
			elif slot is Vector3:
				local.origin = slot
			else:
				push_error("Encaixe de combate de %s não é posição ou Marker3D da sala." % group)
				return null
			if not local.is_finite() or _too_close(sockets, local.origin):
				push_error("Encaixe inválido ou duplicado em %s." % group)
				return null
			sockets.append(local)
		transforms[group] = sockets
	var spawner := EncounterSpawner.new()
	spawner.name = NAME
	spawner.max_alive = 3
	spawner.spawn_interval_seconds = 0.46
	spawner.min_player_distance = 4.6
	for group: StringName in GROUPS:
		var sockets: Array[Transform3D] = transforms[group]
		for i in sockets.size():
			var marker := EncounterMarker.new()
			marker.name = "%s_%02d" % [group, i + 1]
			marker.group_id = group
			marker.transform = sockets[i]
			spawner.add_child(marker)
	world.add_child(spawner)
	return spawner


static func _too_close(sockets: Array[Transform3D], origin: Vector3) -> bool:
	for existing: Transform3D in sockets:
		if existing.origin.distance_squared_to(origin) < 1.0:
			return true
	return false
