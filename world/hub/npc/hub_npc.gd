class_name HubNpc
extends Interactable
## NPC do lobby: interativo (`kind = npc`, `interaction_id = npc_id`) com marcador
## flutuante (grupo `hub_marker`) e aparência vinda da `NpcDefinition`.
##
## A interação emite `EventBus.interacted(npc_id, &"npc")` (contrato da Fase 3); o
## HUD do lobby escuta e abre o painel da definição (`panel_id`). Este nó não
## conhece a interface. Os avatares de Órion mantêm a direção visual e a
## animação próprias; outros modelos ainda podem usar material tingido ou projeção.

const MARKER_HEIGHT := 2.45
const TURN_SPEED := 3.0
const HOLOGRAM_MATERIAL := preload("res://world/hub/materials/hub_holo_npc.tres")

@export var npc_id: StringName = &""

var definition: NpcDefinition = null
var _model: Node3D = null
var _animator: AnimationPlayer = null
var _avatar: OrionVendorAvatar = null


func _ready() -> void:
	kind = KIND_NPC
	interaction_id = npc_id
	definition = DataRegistry.get_definition(NpcDefinition.CATEGORY, npc_id) as NpcDefinition
	if definition == null:
		Log.warn("HubNpc", "NPC '%s' sem definição em resources/definitions/npcs." % npc_id)
	else:
		prompt_text = definition.prompt_text
	super()
	add_to_group(HubMarker.GROUP)
	_build_model()


func _process(delta: float) -> void:
	# Use o próprio corpo na área interativa, não procure todos os jogadores a cada frame.
	if _model == null:
		return
	var target := 0.0
	if is_player_nearby():
		var planar := to_local(_nearby_player.global_position)
		if Vector2(planar.x, planar.z).length_squared() > 0.04:
			target = atan2(-planar.x, -planar.z)
	if _avatar != null:
		target = clampf(target, -0.82, 0.82)
	_model.rotation.y = lerp_angle(_model.rotation.y, target, 1.0 - exp(-TURN_SPEED * delta))
	if _avatar != null:
		var eyes := Vector3.FORWARD * 2.0 + Vector3.UP * 1.57
		if is_player_nearby():
			eyes = _avatar.to_local(_nearby_player.global_position + Vector3.UP * 1.57)
		_avatar.set_player_gaze(eyes, delta)


func _on_interacted(_by: Node) -> void:
	if _animator != null and _animator.has_animation(&"greet"):
		# O painel pausa a simulação, mas o personagem pode terminar a saudação atrás dele.
		if _avatar != null:
			_avatar.process_mode = Node.PROCESS_MODE_ALWAYS
		_animator.play(&"greet", 0.16)


func get_definition() -> NpcDefinition:
	return definition


func get_model() -> Node3D:
	return _model


# --- Marcador (contrato do HUD do lobby) ---------------------------------------------

func get_marker_label() -> String:
	return definition.display_name if definition != null else String(npc_id)


func get_marker_role() -> String:
	return definition.role if definition != null else ""


func get_marker_position() -> Vector3:
	return global_position + Vector3.UP * MARKER_HEIGHT * (definition.model_scale if definition != null else 1.0)


func get_marker_max_distance() -> float:
	return 60.0


func get_marker_color() -> Color:
	return definition.accent if definition != null else Color(1.0, 0.75, 0.35)


func is_marker_interactive() -> bool:
	return true


# --- Interno ---------------------------------------------------------------------------

func _build_model() -> void:
	if definition == null or definition.model_path.is_empty():
		return
	var packed := definition.get_model_scene()
	if packed == null:
		Log.warn("HubNpc", "Modelo do NPC '%s' não carrega: %s" % [npc_id, definition.model_path])
		return
	_model = packed.instantiate() as Node3D
	if _model == null:
		return
	_model.name = "Model"
	_model.scale = Vector3.ONE * definition.model_scale
	add_child(_model)
	_avatar = _model as OrionVendorAvatar
	_apply_materials()
	_play_idle()


func _apply_materials() -> void:
	if definition.model_style == NpcDefinition.STYLE_AUTHORED:
		return
	for mesh: MeshInstance3D in _model.find_children("*", "MeshInstance3D", true, false):
		if mesh.mesh == null:
			continue
		if definition.model_style == NpcDefinition.STYLE_HOLOGRAM:
			mesh.material_override = HOLOGRAM_MATERIAL
			mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			continue
		for surface in mesh.mesh.get_surface_count():
			var source := mesh.get_active_material(surface) as StandardMaterial3D
			var tinted := source.duplicate() as StandardMaterial3D if source != null else StandardMaterial3D.new()
			tinted.albedo_color = tinted.albedo_color * definition.tint
			tinted.emission_enabled = true
			tinted.emission = definition.accent
			tinted.emission_energy_multiplier = 0.08 if surface == 0 else 0.5
			tinted.rim_enabled = true
			tinted.rim = 0.3
			# Metal escuro: sob a luz quente do balcão o NPC não vira uma silhueta clara.
			tinted.metallic = maxf(tinted.metallic, 0.65)
			tinted.roughness = minf(tinted.roughness, 0.4)
			mesh.set_surface_override_material(surface, tinted)


func _play_idle() -> void:
	if _avatar != null:
		_animator = _avatar.get_animator()
	else:
		var players := _model.find_children("*", "AnimationPlayer", true, false)
		if not players.is_empty():
			_animator = players[0] as AnimationPlayer
	if _animator == null or not _animator.has_animation(definition.idle_animation):
		return
	var animation := _animator.get_animation(definition.idle_animation)
	if animation.loop_mode == Animation.LOOP_NONE:
		animation.loop_mode = Animation.LOOP_LINEAR
	_animator.animation_finished.connect(_on_greeting_finished)
	_animator.play(definition.idle_animation)
	# Cada NPC respira num tempo diferente.
	_animator.seek(fposmod(float(hash(npc_id) % 1000) / 1000.0 * animation.length, animation.length), true)


func _on_greeting_finished(clip: StringName) -> void:
	if clip == &"greet":
		_animator.play(definition.idle_animation, 0.22)
		if _avatar != null:
			_avatar.process_mode = Node.PROCESS_MODE_INHERIT
