class_name WeaponController
extends Node
## Controla a arma equipada: gatilho, cadência, munição, recarga e disparo.
##
## O disparo é instantâneo (hitscan) e funciona igual em primeira e terceira
## pessoa: primeiro um raio sai do centro da câmera (o que o jogador vê sob a
## mira) e define o ponto visado; depois um segundo raio sai do cano até esse
## ponto, para que cantos e coberturas entre a arma e o alvo contem de fato.
## Antes dele, um raio curto vai do eixo do corpo de quem atira (dentro da
## própria cápsula, que é excluída) até o cano: um inimigo ou parede que o cano
## atravessa (tiro à queima-roupa) é atingido de fato, em vez de o raio do cano
## nascer dentro dele e não contar.
## O dano é entregue ao `HealthComponent` do que for atingido.
##
## Modelos: um no socket da câmera (1ª pessoa, "viewmodel") e, se houver
## `set_body_socket()`, outro na mão do corpo (3ª pessoa, `BoneAttachment3D` no
## osso `weapon.R`, com a `GripRight` na origem do osso). `set_third_person()`
## escolhe qual aparece: só um fica visível, e o cano, o clarão e o rastro saem
## dele. O ponto visado continua sendo o da câmera nas duas perspectivas.
##
## Tudo depende só da `WeaponDefinition` (dados). O tempo avança em
## `advance(delta)`, chamado automaticamente a cada tick de física (ou à mão
## nos testes, com `auto_advance = false`).
##
## Sinais para animação do corpo (3ª pessoa), áudio e HUD — o controlador não
## conhece quem escuta:
## - `fired(definition)`: um disparo (uma vez por munição gasta, não por
##   projétil) → animação `shoot`;
## - `reload_started(duration)`: começou a recarga, com a duração em segundos
##   → animação `reload` (ajuste a velocidade para caber em `duration`);
## - `reload_inserted`: o carregador novo encaixou (`reload_insert_fraction`);
## - `reload_finished`: munição transferida, arma pronta;
## - `reload_cancelled`: recarga interrompida (morte, reaparecer, troca de
##   arma) → volte a animação para o repouso;
## - `weapon_equipped(definition)`: arma (e modelo) trocados.

signal ammo_changed(magazine: int, reserve: int)
## Emitido a cada projétil. `did_hit` é verdadeiro quando algo foi atingido.
signal shot_fired(origin: Vector3, end_point: Vector3, did_hit: bool)
## Emitido quando um projétil acerta algo que tem vida.
signal target_hit(target: Node, damage: float, killed: bool)
## Gatilho puxado com o pente vazio.
signal dry_fired
signal reload_started(duration: float)
## O carregador novo encaixou (no instante `reload_insert_fraction` da recarga).
signal reload_inserted
signal reload_finished
## Recarga interrompida antes do fim (morte, reabastecimento, troca de arma).
signal reload_cancelled
## Um disparo efetivo (uma munição gasta), emitido uma vez por tiro, depois dos
## projéteis (`shot_fired`, que é por projétil).
signal fired(definition: WeaponDefinition)
signal weapon_equipped(definition: WeaponDefinition)
## Emitido a cada projétil que atinge algo: ponto, normal da superfície e se
## o alvo tem vida (inimigo) ou é cenário.
signal impact(point: Vector3, normal: Vector3, hit_a_target: bool)

enum State { READY, RELOADING }

## Arma inicial do protagonista (a definição com a tag `starter`). A Pulso
## Zéfiro (`zephyr_pulse`) continua no catálogo.
const DEFAULT_WEAPON_ID := &"nemesis_vortex"
const STARTER_TAG := &"starter"
## Ponto de verificação do corpo: altura mínima e máxima acima dos pés de quem
## atira (dentro da cápsula do jogador, de 1,8 m).
const BODY_CHECK_MIN_HEIGHT := 0.3
const BODY_CHECK_MAX_HEIGHT := 1.6
## Jato do clarão do cano (criado por código sob o `MuzzleFlash` do modelo).
const MUZZLE_JET_LENGTH := 0.2
const MUZZLE_JET_RADIUS := 0.032
## Um toque no gatilho dado até este tempo antes de poder disparar ainda vale.
const SEMI_AUTO_BUFFER_SECONDS := 0.12
const MAX_SHOTS_PER_ADVANCE := 4
## O raio de mira vai um pouco além do ponto visado para atingi-lo.
const AIM_OVERSHOOT := 0.1
const _TAG := "WeaponController"

## Quando verdadeiro, o tempo avança sozinho em `_physics_process`.
@export var auto_advance: bool = true

var definition: WeaponDefinition = null
var state: State = State.READY
var magazine: int = 0
var reserve: int = 0
## Gerador de dispersão; os testes podem fixar a semente.
var rng: RandomNumberGenerator = RandomNumberGenerator.new()

## Ajuste fino do modelo da 3ª pessoa em relação ao osso da mão, aplicado
## depois de pôr a `GripRight` na origem do osso (identidade = empunhadura exata).
@export var body_model_offset: Transform3D = Transform3D.IDENTITY
## O modelo da 3ª pessoa projeta sombra (o da 1ª pessoa não).
@export var body_model_casts_shadow: bool = true

var _shooter: CollisionObject3D = null
var _camera: Camera3D = null
var _socket: Node3D = null
var _body_socket: Node3D = null
var _third_person: bool = false
## Modelo da 1ª pessoa (socket da câmera) e o da 3ª pessoa (mão do corpo).
var _view_model: Node3D = null
var _body_model: Node3D = null
var _view_muzzle: Node3D = null
var _view_flash: Node3D = null
var _body_muzzle: Node3D = null
var _body_flash: Node3D = null
var _effects: ShotEffects = null
var _model_animator: WeaponModelAnimator = null
var _body_model_animator: WeaponModelAnimator = null
var _trigger_down: bool = false
var _buffered_press_seconds: float = 0.0
var _cooldown: float = 0.0
var _reload_remaining: float = 0.0
var _ray_query: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.new()


func _ready() -> void:
	_effects = ShotEffects.new()
	add_child(_effects)
	_model_animator = WeaponModelAnimator.new()
	_model_animator.name = "ModelAnimator"
	add_child(_model_animator)
	_model_animator.bind(self)
	_body_model_animator = WeaponModelAnimator.new()
	_body_model_animator.name = "BodyModelAnimator"
	add_child(_body_model_animator)
	_body_model_animator.bind(self, true)
	rng.randomize()
	_ray_query.collision_mask = PhysicsLayers.WORLD | PhysicsLayers.ENEMIES
	_ray_query.collide_with_areas = false
	_ray_query.collide_with_bodies = true


func _physics_process(delta: float) -> void:
	if auto_advance:
		advance(delta)


## Liga a arma ao corpo de quem atira, à câmera de mira e ao ponto de encaixe
## do modelo.
func setup(shooter: CollisionObject3D, camera: Camera3D, socket: Node3D) -> void:
	_shooter = shooter
	_camera = camera
	_socket = socket
	_ray_query.exclude = [shooter.get_rid()]


## Ponto da mão do corpo (3ª pessoa) onde o segundo modelo da arma é encaixado.
## Pode ser chamado antes ou depois de equipar.
func set_body_socket(socket: Node3D) -> void:
	if socket == _body_socket:
		return
	_clear_body_model()
	_body_socket = socket
	if definition != null:
		_spawn_body_model()
		_body_model_animator.refresh_model()
	_apply_perspective()


## Escolhe o modelo visível: o da mão (3ª pessoa) ou o da câmera (1ª pessoa).
## Sem modelo na mão, o da câmera continua valendo nas duas perspectivas.
func set_third_person(enabled: bool) -> void:
	if enabled == _third_person:
		return
	_third_person = enabled
	_apply_perspective()


func is_third_person() -> bool:
	return _third_person


func _uses_body_model() -> bool:
	return _third_person and _body_model != null


func _apply_perspective() -> void:
	var body := _uses_body_model()
	if _view_model != null:
		_view_model.visible = not body
	if _body_model != null:
		_body_model.visible = body
	# O clarão do modelo que saiu de cena não pode ficar aceso.
	var active_flash := get_muzzle_flash()
	for flash: Node3D in [_view_flash, _body_flash]:
		if flash != null and flash != active_flash:
			flash.visible = false


## Equipa a arma pelo id da definição. Devolve `false` se ela não existir.
func equip_by_id(weapon_id: StringName) -> bool:
	var weapon := DataRegistry.get_definition(WeaponDefinition.CATEGORY, weapon_id) as WeaponDefinition
	if weapon == null:
		Log.warn(_TAG, "Arma inexistente: %s" % weapon_id)
		return false
	equip(weapon)
	return true


func equip(new_definition: WeaponDefinition) -> void:
	cancel_reload()
	_clear_model()
	_clear_body_model()
	definition = new_definition
	state = State.READY
	_cooldown = 0.0
	_reload_remaining = 0.0
	magazine = definition.magazine_size
	reserve = definition.reserve_ammo
	_spawn_model()
	_spawn_body_model()
	_apply_perspective()
	weapon_equipped.emit(definition)
	ammo_changed.emit(magazine, reserve)


## Enche pente e reserva (usado ao reaparecer).
func refill_ammo() -> void:
	if definition == null:
		return
	cancel_reload()
	magazine = definition.magazine_size
	reserve = definition.reserve_ammo
	ammo_changed.emit(magazine, reserve)


## Informa se o gatilho está pressionado. A borda de subida é lembrada por
## `SEMI_AUTO_BUFFER_SECONDS`, então um toque mais curto que um tick de física
## ainda vale exatamente um disparo (em arma semiautomática ou automática).
func set_trigger(is_pressed: bool) -> void:
	if is_pressed and not _trigger_down:
		_buffered_press_seconds = SEMI_AUTO_BUFFER_SECONDS
	_trigger_down = is_pressed


## Inicia a recarga. Devolve `false` se não for possível (pente cheio, sem
## reserva ou já recarregando).
func request_reload() -> bool:
	if definition == null or state != State.READY:
		return false
	if magazine >= definition.magazine_size or reserve <= 0:
		return false
	state = State.RELOADING
	_reload_remaining = definition.reload_seconds
	reload_started.emit(definition.reload_seconds)
	return true


func cancel_reload() -> void:
	if state == State.RELOADING:
		state = State.READY
		_reload_remaining = 0.0
		reload_cancelled.emit()


func is_reloading() -> bool:
	return state == State.RELOADING


## Progresso da recarga atual, de 0 a 1 (0 quando não está recarregando).
func get_reload_progress() -> float:
	if state != State.RELOADING or definition == null or definition.reload_seconds <= 0.0:
		return 0.0
	return clampf(1.0 - _reload_remaining / definition.reload_seconds, 0.0, 1.0)


## Cano do modelo visível (de onde saem o rastro e o raio de verificação).
func get_muzzle() -> Node3D:
	return _body_muzzle if _uses_body_model() else _view_muzzle


func get_muzzle_flash() -> Node3D:
	return _body_flash if _uses_body_model() else _view_flash


## Modelo visível da arma: o da mão em 3ª pessoa (se houver) ou o da câmera.
func get_model() -> Node3D:
	return _body_model if _uses_body_model() else _view_model


## Modelo da 1ª pessoa (socket da câmera), visível ou não.
func get_view_model() -> Node3D:
	return _view_model


## Modelo da 3ª pessoa (mão do corpo), visível ou não; `null` sem `set_body_socket`.
func get_body_model() -> Node3D:
	return _body_model


func get_effects() -> ShotEffects:
	return _effects


## Animador das peças (núcleo, carregador) do modelo visível.
func get_model_animator() -> WeaponModelAnimator:
	return _body_model_animator if _uses_body_model() else _model_animator


func get_view_model_animator() -> WeaponModelAnimator:
	return _model_animator


func get_body_model_animator() -> WeaponModelAnimator:
	return _body_model_animator


## Avança o tempo da arma: cadência, recarga e disparos pedidos pelo gatilho.
func advance(delta: float) -> void:
	_cooldown = maxf(_cooldown - delta, -delta)
	_buffered_press_seconds = maxf(_buffered_press_seconds - delta, 0.0)
	if definition == null:
		return
	if state == State.RELOADING:
		var progress_before := get_reload_progress()
		_reload_remaining -= delta
		var insert_at := definition.reload_insert_fraction
		if progress_before < insert_at and (get_reload_progress() >= insert_at or _reload_remaining <= 0.0):
			reload_inserted.emit()
		if _reload_remaining <= 0.0:
			_finish_reload()
		return
	# Semiautomática: um disparo por toque. Automática: enquanto segurar (e um
	# toque curto ainda vale um disparo).
	var wants_to_fire := _buffered_press_seconds > 0.0
	if definition.fire_mode == WeaponDefinition.FireMode.FULL_AUTO:
		wants_to_fire = wants_to_fire or _trigger_down
	if not wants_to_fire:
		return
	var interval := definition.get_fire_interval()
	var shots := 0
	while _cooldown <= 0.0 and shots < MAX_SHOTS_PER_ADVANCE:
		if magazine <= 0:
			_handle_empty_magazine()
			return
		_fire_once()
		_cooldown += interval
		shots += 1
		_buffered_press_seconds = 0.0
		if definition.fire_mode == WeaponDefinition.FireMode.SEMI_AUTO or not _trigger_down:
			break


func _handle_empty_magazine() -> void:
	if _buffered_press_seconds > 0.0:
		_buffered_press_seconds = 0.0
		dry_fired.emit()
	request_reload()


func _finish_reload() -> void:
	var needed := definition.magazine_size - magazine
	var taken := mini(needed, reserve)
	magazine += taken
	reserve -= taken
	state = State.READY
	ammo_changed.emit(magazine, reserve)
	reload_finished.emit()


func _fire_once() -> void:
	magazine -= 1
	var aim_origin := _camera.global_position
	var aim_direction := -_camera.global_basis.z
	var muzzle := get_muzzle()
	var muzzle_origin := muzzle.global_position if muzzle != null else aim_origin
	for _pellet in definition.pellets:
		_fire_pellet(aim_origin, _apply_spread(aim_direction), muzzle_origin)
	_effects.flash_muzzle(get_muzzle_flash())
	ammo_changed.emit(magazine, reserve)
	fired.emit(definition)


func _fire_pellet(aim_origin: Vector3, direction: Vector3, muzzle_origin: Vector3) -> void:
	var max_end := aim_origin + direction * definition.range_meters
	var aim_hit := _cast(aim_origin, max_end)
	var aim_point: Vector3 = aim_hit["position"] if not aim_hit.is_empty() else max_end
	var to_aim := aim_point - muzzle_origin
	var shot_direction := to_aim.normalized() if to_aim.length() > 0.001 else direction
	var shot_end := aim_point + shot_direction * AIM_OVERSHOOT
	# À queima-roupa: o que estiver entre o corpo e o cano (ou envolver o cano) é atingido.
	var hit := _cast_body_to_muzzle(muzzle_origin)
	var point_blank := not hit.is_empty()
	if not point_blank:
		hit = _cast(muzzle_origin, shot_end)
	var end_point: Vector3 = hit["position"] if not hit.is_empty() else shot_end
	if not point_blank:
		_effects.show_tracer(muzzle_origin, end_point, definition.tracer_color)
	shot_fired.emit(muzzle_origin, end_point, not hit.is_empty())
	if hit.is_empty():
		return
	var normal: Vector3 = hit["normal"]
	if normal.is_zero_approx():
		# Raio nascido dentro da forma: o Godot devolve normal zero.
		normal = -shot_direction
	var collider := hit["collider"] as Node
	var health := HealthComponent.find_on(collider)
	# Um alvo que já morreu neste quadro (a colisão só desliga no próximo) não
	# conta como acerto: sem som de impacto em inimigo nem dano.
	var already_dead := health != null and health.is_dead
	_effects.show_impact(end_point, normal, health != null, definition.get_impact_color(), definition.tracer_color)
	if already_dead:
		return
	impact.emit(end_point, normal, health != null)
	if health == null:
		return
	var info := DamageInfo.create(definition.damage, _shooter, end_point)
	info.hit_normal = normal
	var applied := health.apply_damage(info)
	if applied > 0.0:
		target_hit.emit(collider, applied, health.is_dead)
		EventBus.target_hit.emit(collider, applied, health.is_dead)


func _cast(from: Vector3, to: Vector3) -> Dictionary:
	_ray_query.from = from
	_ray_query.to = to
	return _shooter.get_world_3d().direct_space_state.intersect_ray(_ray_query)


## Raio do eixo do corpo de quem atira (na altura do cano) até o cano, que conta
## também o que já envolve o ponto de partida (`hit_from_inside`). A cápsula do
## próprio atirador é excluída.
func _cast_body_to_muzzle(muzzle_origin: Vector3) -> Dictionary:
	var feet := _shooter.global_position
	var height := clampf(muzzle_origin.y - feet.y, BODY_CHECK_MIN_HEIGHT, BODY_CHECK_MAX_HEIGHT)
	var origin := Vector3(feet.x, feet.y + height, feet.z)
	if origin.distance_squared_to(muzzle_origin) < 0.0001:
		return {}
	_ray_query.hit_from_inside = true
	var hit := _cast(origin, muzzle_origin)
	_ray_query.hit_from_inside = false
	return hit


## Desvia a direção dentro de um cone de `spread_degrees`.
func _apply_spread(direction: Vector3) -> Vector3:
	if definition.spread_degrees <= 0.0:
		return direction
	var radius := tan(deg_to_rad(definition.spread_degrees)) * sqrt(rng.randf())
	var angle := rng.randf() * TAU
	var right := direction.cross(Vector3.UP)
	if right.length_squared() < 0.0001:
		right = Vector3.RIGHT
	right = right.normalized()
	var up := right.cross(direction).normalized()
	return (direction + right * cos(angle) * radius + up * sin(angle) * radius).normalized()


func _spawn_model() -> void:
	if _socket == null:
		return
	_view_model = _instantiate_model()
	if _view_model == null:
		return
	_socket.add_child(_view_model)
	_view_muzzle = _view_model.get_node_or_null("Muzzle") as Node3D
	_view_flash = _view_model.find_child("MuzzleFlash", true, false) as Node3D
	_style_muzzle_flash(_view_flash)


## Modelo da mão (3ª pessoa): a `GripRight` fica na origem do osso `weapon.R`
## (que já tem a orientação da arma: +Y cima, -Z cano), mais `body_model_offset`.
func _spawn_body_model() -> void:
	if _body_socket == null or definition == null:
		return
	_body_model = _instantiate_model()
	if _body_model == null:
		return
	var grip := _body_model.get_node_or_null("GripRight") as Node3D
	var grip_offset := Transform3D(Basis.IDENTITY, -grip.position) if grip != null else Transform3D.IDENTITY
	_body_model.transform = body_model_offset * grip_offset
	if body_model_casts_shadow:
		for node: Node in _body_model.find_children("*", "MeshInstance3D", true, false):
			var part := node as MeshInstance3D
			if part.name != "MuzzleFlash":
				part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	_body_socket.add_child(_body_model)
	_body_muzzle = _body_model.get_node_or_null("Muzzle") as Node3D
	_body_flash = _body_model.find_child("MuzzleFlash", true, false) as Node3D
	_style_muzzle_flash(_body_flash)


func _instantiate_model() -> Node3D:
	if definition.model_scene_path.is_empty():
		return null
	var scene := load(definition.model_scene_path) as PackedScene
	if scene == null:
		Log.warn(_TAG, "Modelo da arma não carregou: %s" % definition.model_scene_path)
		return null
	return scene.instantiate() as Node3D


## Pinta o clarão do modelo com a cor da arma e acrescenta um jato curto para
## a frente (-Z). Um material por modelo (não por tiro) e nenhuma luz.
func _style_muzzle_flash(flash_node: Node3D) -> void:
	var flash := flash_node as MeshInstance3D
	if flash == null:
		return
	var model_color := Color(1.0, 1.0, 1.0, 1.0)
	var source := flash.get_active_material(0) as StandardMaterial3D
	if source != null:
		model_color = source.albedo_color
	var color := definition.get_muzzle_flash_color(model_color)
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.albedo_color = Color(color.r * 1.6, color.g * 1.6, color.b * 1.6, 1.0)
	flash.material_override = material
	var jet_mesh := CylinderMesh.new()
	jet_mesh.top_radius = 0.0
	jet_mesh.bottom_radius = MUZZLE_JET_RADIUS
	jet_mesh.height = MUZZLE_JET_LENGTH
	jet_mesh.radial_segments = 6
	jet_mesh.rings = 1
	jet_mesh.cap_top = false
	var jet := MeshInstance3D.new()
	jet.name = "MuzzleJet"
	jet.mesh = jet_mesh
	jet.material_override = material
	jet.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# O cilindro nasce em pé (+Y); deitado para a frente, com a base na boca.
	jet.transform = Transform3D(Basis(Vector3.RIGHT, -PI * 0.5), Vector3(0.0, 0.0, -MUZZLE_JET_LENGTH * 0.5))
	flash.add_child(jet)


func _clear_model() -> void:
	if _view_model != null:
		_view_model.queue_free()
	_view_model = null
	_view_muzzle = null
	_view_flash = null


func _clear_body_model() -> void:
	if _body_model != null:
		_body_model.queue_free()
	_body_model = null
	_body_muzzle = null
	_body_flash = null
