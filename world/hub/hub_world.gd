class_name HubWorld
extends WorldRoot
## Lobby 3D principal, a "Estação Limiar" (`world/hub/hub_orion.tscn`, gerado por
## tools/generate_hub.py).
##
## Decisões (docs/ESPECIFICACOES/hub.md):
## - estado do jogo = GAMEPLAY com o combate desligado (`Player.set_combat_enabled`):
##   movimento, câmera, interação, captura do mouse e controles de toque continuam
##   iguais aos do jogo; o "pausar" abre o menu do lobby (o menu de pausa do hub);
## - perspectiva do jogador segue a configuração da câmera;
## - chegada com travelling (`HubArrival`), pulável; depois a câmera do jogador;
## - o protagonista é o `player.tscn` de sempre (uma única referência ao GLB do
##   protagonista, em `player/player.tscn`).

## Emitido quando o travelling de chegada termina (ou é pulado) e o jogador assume.
signal arrival_finished(skipped: bool)

## Alcance da interação no lobby (balcões e NPCs ficam um pouco mais longe).
const INTERACTION_DISTANCE := 3.2
## Animação de repouso do protagonista no hub (CharacterVisual.loop_animations).
const LOBBY_REST_ANIMATION := &"idle_lobby"
const PARTICLE_RATIO := {&"low": 0.3, &"medium": 0.6, &"high": 1.0, &"ultra": 1.0, &"custom": 0.8}

## Desligue para entrar direto na câmera do jogador (testes, capturas).
@export var play_arrival: bool = true

var _arrived: bool = false

@onready var _arrival: HubArrival = get_node_or_null(^"Arrival") as HubArrival


func _enter_tree() -> void:
	# The ship moves during travel; do not bake the parked model or engines
	# into a static geometry batch before the hub is ready.
	for path: NodePath in [^"Geometry/ParkedShip", ^"Geometry/ParkedShipGlow"]:
		var mesh := get_node_or_null(path) as MeshInstance3D
		if mesh != null:
			mesh.add_to_group(StaticMeshBatcher.GROUP_NO_BATCH)


func _ready() -> void:
	var ship_body := get_node_or_null(^"Colliders/ParkedShipBody") as StaticBody3D
	if ship_body != null:
		ParkedShipCollision.attach(ship_body)
	_prepare_hangar_spawn()
	super()
	add_to_group(&"hub_world")
	_apply_particle_quality()
	GameSettings.setting_changed.connect(_on_setting_changed)
	if player != null:
		player.set_combat_enabled(false)
		# Parado no hub: pose de repouso própria do lobby (sem arma em guarda).
		player.get_body_animator().set_rest_animation(LOBBY_REST_ANIMATION)
		var interaction := player.get_interaction()
		if interaction != null:
			interaction.max_distance = INTERACTION_DISTANCE
	var skip_requested := bool(SceneManager.get_scene_param(&"skip_arrival", false))
	if _arrival != null and play_arrival and not skip_requested and player != null:
		_arrival.finished.connect(_on_arrival_finished)
		# Espera a tela de carregamento revelar a cena antes de começar o travelling.
		_arrival.call_deferred(&"begin", player)
	else:
		_on_arrival_finished.call_deferred(false)
	_install_planet_travel()


func has_arrived() -> bool:
	return _arrived


func get_arrival() -> HubArrival:
	return _arrival


## NPCs do lobby (`HubNpc`).
func get_npcs() -> Array[HubNpc]:
	var npcs: Array[HubNpc] = []
	for node: Node in find_children("*", "Area3D", true, false):
		if node is HubNpc:
			npcs.append(node as HubNpc)
	return npcs


func find_npc(npc_id: StringName) -> HubNpc:
	for npc: HubNpc in get_npcs():
		if npc.npc_id == npc_id:
			return npc
	return null


func _on_arrival_finished(skipped: bool) -> void:
	if _arrived:
		return
	_arrived = true
	arrival_finished.emit(skipped)


func _apply_particle_quality() -> void:
	var preset := StringName(GameSettings.get_string(SettingKeys.GRAPHICS_PRESET))
	var ratio := float(PARTICLE_RATIO.get(preset, 1.0))
	for node: Node in find_children("*", "GPUParticles3D", true, false):
		(node as GPUParticles3D).amount_ratio = ratio


func _on_setting_changed(key: StringName, _value: Variant) -> void:
	if key == SettingKeys.GRAPHICS_PRESET:
		_apply_particle_quality()

# Runtime nodes keep the procedural hub generator authoritative.
func _prepare_hangar_spawn() -> void:
	var ship := get_node_or_null(^"Geometry/ParkedShip") as MeshInstance3D
	if ship == null:
		return
	var hangar_spawn := SpawnPoint.new()
	hangar_spawn.name = "HangarTravelSpawn"
	hangar_spawn.spawn_id = &"orion_hangar"
	add_child(hangar_spawn)
	# Ao lado da consola, à frente da asa sólida, sem sobrepor o casco.
	var exit_point := ship.to_global(Vector3(5.35, 0.0, -0.55))
	exit_point.y = ship.global_position.y + 0.12
	var facing := ship.to_global(Vector3(4.15, 0.0, 0.0))
	facing.y = exit_point.y
	hangar_spawn.global_transform = Transform3D(Basis.IDENTITY, exit_point).looking_at(facing, Vector3.UP)


func _install_planet_travel() -> void:
	var ship := get_node_or_null(^"Geometry/ParkedShip") as MeshInstance3D
	if ship != null:
		var glow := get_node_or_null(^"Geometry/ParkedShipGlow") as MeshInstance3D
		PlanetTravel.install(self, ship.global_transform, &"hub_orion", ship, glow)

