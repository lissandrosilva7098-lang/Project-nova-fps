extends RefCounted
## Resolve o marcador a partir do mesmo objetivo e dos mesmos nós físicos
## que a missão usa. Não acrescenta objetivos, checkpoints ou recompensas.

const NAVIGATION_PROXY := &"objective_navigation_proxy"


static func current(observer: Node3D, scope: Node = null) -> Dictionary:
	if not is_instance_valid(observer) or not observer.is_inside_tree():
		return {}
	if scope == null:
		scope = observer.get_parent()
		while scope != null and not scope is WorldRoot:
			scope = scope.get_parent()
	if scope == null:
		return {}
	for node: Node in observer.get_tree().get_nodes_in_group(MissionRunner.GROUP):
		var runner := node as MissionRunner
		if runner == null or runner.is_queued_for_deletion() or not scope.is_ancestor_of(runner):
			continue
		if runner.has_active_navigation_objective():
			var result := resolve(runner, observer.global_position)
			if not result.is_empty():
				return result
	return {}


static func resolve(runner: MissionRunner, origin: Vector3) -> Dictionary:
	if not is_instance_valid(runner) or not runner.has_active_navigation_objective():
		return {}
	var step := runner.get_current_objective()
	if step == null:
		return {}
	var point: Node3D
	var action := ""
	match step.type:
		ObjectiveDefinition.Type.REACH_AREA:
			point = runner.find_trigger(step.target_id)
			action = "Siga até a área"
		ObjectiveDefinition.Type.DEFEND:
			point = runner.find_trigger(step.target_id)
			action = "Defenda a área"
		ObjectiveDefinition.Type.INTERACT:
			point = _interactable_point(runner.find_interactable(step.target_id))
			action = "Destrua o repetidor" if step.target_id == &"earth_relay_destroyed" else "Interaja no local"
		ObjectiveDefinition.Type.ACTIVATE:
			var pending: Array[Node3D] = []
			for id: StringName in step.target_ids:
				var device := runner.find_interactable(id)
				if device != null and device.is_available() and not runner.has_activated_navigation_target(id):
					pending.append(_interactable_point(device))
			point = _closest(pending, origin)
			action = "Ative o dispositivo"
		ObjectiveDefinition.Type.KILL_COUNT, ObjectiveDefinition.Type.KILL_BOSS:
			point = _encounter_point(runner, step, origin)
			action = "Enfrente os inimigos"
	if not is_instance_valid(point):
		var beacons: Array[Node3D] = []
		for id: StringName in step.beacon_ids:
			var beacon := runner.find_beacon(id)
			if beacon != null and beacon.get_state() == ObjectiveBeacon.State.ACTIVE:
				beacons.append(beacon)
		point = _closest(beacons, origin)
	if not is_instance_valid(point):
		return {}
	return {"position": point.global_position, "action": action,
		"text": runner.get_objective_text(), "mission_id": runner.mission_id}


static func _interactable_point(item: Interactable) -> Node3D:
	if not is_instance_valid(item):
		return null
	if item.has_meta(NAVIGATION_PROXY):
		var proxy := item.get_meta(NAVIGATION_PROXY) as Node3D
		if is_instance_valid(proxy):
			return proxy
	return item


static func _encounter_point(runner: MissionRunner, step: ObjectiveDefinition, origin: Vector3) -> Node3D:
	var spawner := runner.get_encounter_spawner()
	if spawner == null:
		return null
	var candidates: Array[Node3D] = []
	# Priorize o local oficial do encontro. Ele permanece estável enquanto
	# a lista de inimigos vivos muda; não entrega sua posição através de parede.
	for wave: WaveDefinition in step.get_enabled_waves():
		for marker: EncounterMarker in spawner.get_markers(wave.marker_group):
			if not candidates.has(marker):
				candidates.append(marker)
	if not candidates.is_empty():
		# Centro ancorado num marcador de encontro verdadeiro, não numa
		# coordenada calculada no vazio entre plataformas.
		var center := Vector3.ZERO
		for marker: Node3D in candidates:
			center += marker.global_position
		return _closest(candidates, center / float(candidates.size()))
	for node: Node in spawner.get_alive_enemies():
		if node is Node3D and not node.is_queued_for_deletion():
			candidates.append(node as Node3D)
	return _closest(candidates, origin)


static func _closest(candidates: Array[Node3D], origin: Vector3) -> Node3D:
	var result: Node3D
	var distance := INF
	for node: Node3D in candidates:
		if not is_instance_valid(node) or node.is_queued_for_deletion():
			continue
		var d := node.global_position.distance_squared_to(origin)
		if d < distance:
			result = node
			distance = d
	return result
