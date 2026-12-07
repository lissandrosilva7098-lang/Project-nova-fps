extends TestCase
## Fase 02.4 (tarefa 2A, parte 2): protagonista e arma em 3ª pessoa, tiro de perto.
##
## Prova (LÓGICA com eventos simulados, no Godot headless):
## - a arma da 3ª pessoa fica presa ao osso `weapon.R` (BoneAttachment3D), com a
##   `GripRight` a menos de 4 cm do punho e o cano para a frente na pose `aim`;
## - só um modelo da arma aparece por perspectiva, inclusive durante a troca;
## - em 3ª pessoa o tiro, o clarão e o pulso do núcleo saem da arma da mão;
## - `shoot`/`reload` tocam nos sinais certos (velocidade da recarga ajustada à
##   duração) por cima da locomoção, sem parar as pernas; a recarga cancelada sai;
## - a correção de mira aponta o cano para a mira da câmera (cima/baixo, correndo);
## - tiro com o cano DENTRO da cápsula do inimigo conta;
## - num tiro que mata, os projéteis seguintes não tocam `impact_enemy` no morto.
## NÃO prova a sensação, o visual (ver as capturas em docs/capturas/fase02_4/tps_*)
## nem o desempenho no aparelho.

const PLAYER_SCENE := preload("res://player/player.tscn")
const ENEMY_SCENE := preload("res://enemies/enemy.tscn")
const NEMESIS := &"nemesis_vortex"
const GROUND_Y := 0.05
const TICK := 1.0 / 60.0
## Punho fechado = origem do `weapon.R` (contrato do protagonista).
const MAX_GRIP_DISTANCE := 0.04
## Palma da mão esquerda a partir do osso `hand.L` (como no script do Blender:
## 55% do osso ao longo de +Y e 3 cm "para cima" da arma).
const PALM_ALONG_BONE := 0.055
const PALM_LIFT := 0.03
const ENEMY_RADIUS := 0.45

var _poses: Dictionary = {}
var _skeleton: Skeleton3D = null


func _nemesis() -> WeaponDefinition:
	return DataRegistry.get_definition(WeaponDefinition.CATEGORY, NEMESIS) as WeaponDefinition


func _spawn_player(perspective: CameraRig.Perspective = CameraRig.Perspective.THIRD_PERSON) -> Player:
	add_node(make_floor())
	var player := PLAYER_SCENE.instantiate() as Player
	add_node(player)
	player.get_camera_rig().set_preview_perspective(perspective)
	player.place_at_spawn(Transform3D(Basis.IDENTITY, Vector3(0.0, GROUND_Y, 0.0)))
	var weapon := player.get_weapon()
	weapon.set_loadout([NEMESIS, &"zephyr_pulse"])
	weapon.equip_by_id(NEMESIS)
	_watch_skeleton(player)
	await wait_physics_frames(45)
	return player


func _restore() -> void:
	release_all_input()


func _visual(player: Player) -> CharacterVisual:
	return player.get_node("%BodyMesh") as CharacterVisual


## O resultado final dos SkeletonModifier3D (correção da mira, molas) só vale
## dentro de `skeleton_updated`: guarda as poses (espaço do esqueleto) nesse
## instante. Em espaço do esqueleto porque o corpo anda no tick de física entre
## a atualização do esqueleto e a leitura do teste.
func _watch_skeleton(player: Player) -> void:
	_poses.clear()
	_skeleton = _visual(player).get_skeleton()
	var skeleton := _skeleton
	skeleton.skeleton_updated.connect(func() -> void:
		for bone_name: String in ["weapon.R", "hand.R", "hand.L", "thigh.L", "spine", "chest", "forearm.L"]:
			_poses[bone_name] = skeleton.get_bone_global_pose(skeleton.find_bone(bone_name)))


## Pose final do osso em espaço global (com a posição atual do esqueleto).
func _bone(bone_name: String) -> Transform3D:
	return _skeleton.global_transform * (_poses.get(bone_name, Transform3D.IDENTITY) as Transform3D)


func _aim(player: Player, pitch_degrees: float = 0.0) -> void:
	var rig := player.get_camera_rig()
	var pivot := rig.get_node("Pivot") as Node3D
	rig.add_pitch(-pivot.rotation_degrees.x + pitch_degrees)
	Input.action_press(InputActions.AIM)
	await wait_physics_frames(40)


func _tap_fire() -> void:
	Input.action_press(InputActions.FIRE)
	await wait_physics_frames(1)
	Input.action_release(InputActions.FIRE)


func _barrel(weapon: WeaponController) -> Vector3:
	return -weapon.get_muzzle().global_basis.z.normalized()


# --- 1. Arma na mão -------------------------------------------------------------

func test_weapon_is_held_by_the_weapon_bone_in_third_person() -> void:
	var player := await _spawn_player()
	var weapon := player.get_weapon()
	var model := weapon.get_body_model()
	check(model != null, "existe o modelo da arma para a 3ª pessoa")
	if model == null:
		_restore()
		return
	var socket := model.get_parent() as BoneAttachment3D
	check(socket != null and socket.bone_name == "weapon.R", "preso por BoneAttachment3D ao osso weapon.R")
	check(socket != null and socket.get_parent() == _visual(player).get_skeleton(), "no esqueleto do protagonista")
	check(weapon.get_model() == model, "em 3ª pessoa o modelo ativo é o da mão")
	check_eq(model.name, "NemesisVortexModel", "a mesma cena da arma (Vórtice Nêmesis)")
	await _aim(player)
	check_eq(_visual(player).get_current_animation(), &"aim", "parado mirando: pose 'aim'")
	var grip := (model.get_node("GripRight") as Node3D).global_position
	var fist := _bone("weapon.R").origin
	var grip_distance := grip.distance_to(fist)
	print("MAO_DIREITA GripRight→punho = %.4f m" % grip_distance)
	check(grip_distance < MAX_GRIP_DISTANCE, "a GripRight fica no punho da mão direita (%.1f cm < 4 cm)" % (grip_distance * 100.0))
	var forward := -player.global_basis.z
	var barrel := _barrel(weapon)
	check(barrel.dot(forward) > 0.995, "na pose aim o cano aponta para a frente (%s)" % barrel)
	check(model.global_basis.y.normalized().dot(Vector3.UP) > 0.99, "com o topo da arma para cima (sem rolar)")
	var muzzle_local := player.global_transform.affine_inverse() * weapon.get_muzzle().global_position
	check(muzzle_local.z < -0.7 and muzzle_local.y > 1.2 and muzzle_local.y < 1.6, "o cano fica à frente do corpo, na altura do ombro (%s)" % muzzle_local)
	# Mão esquerda: o apoio da animação fica 25 cm à frente da empunhadura, sob a
	# armação; a GripLeft do modelo (40 cm à frente) está fora do alcance do braço
	# nesta pose (medido: 0,62 m do ombro ao punho pedido; o braço alcança 0,54 m).
	var hand_left := _bone("hand.L")
	var palm := hand_left.origin + hand_left.basis.y.normalized() * PALM_ALONG_BONE + _bone("weapon.R").basis.y.normalized() * PALM_LIFT
	var palm_in_gun := model.global_transform.affine_inverse() * palm
	var grip_left := (model.get_node("GripLeft") as Node3D).global_position
	print("MAO_ESQUERDA palma no espaço da arma = %s; até a GripLeft = %.3f m" % [palm_in_gun, palm.distance_to(grip_left)])
	var frame_box := _frame_box(model)
	var gap := _distance_to_box(palm_in_gun, frame_box)
	check(gap < 0.04, "a palma esquerda apoia na armação da arma (%.1f cm de folga)" % (gap * 100.0))
	check(palm_in_gun.z < -0.1 and palm_in_gun.z > -0.45, "à frente do carregador, sob o guarda-mão (z = %.2f)" % palm_in_gun.z)
	# A empunhadura continua certa correndo, atirando e recarregando.
	var worst := 0.0
	Input.action_press(InputActions.MOVE_FORWARD)
	await _tap_fire()
	for _frame in 50:
		await wait_frames(1)
		worst = maxf(worst, (model.get_node("GripRight") as Node3D).global_position.distance_to(_bone("weapon.R").origin))
	weapon.magazine = 3
	weapon.request_reload()
	for _frame in 60:
		await wait_frames(1)
		worst = maxf(worst, (model.get_node("GripRight") as Node3D).global_position.distance_to(_bone("weapon.R").origin))
	check(worst < MAX_GRIP_DISTANCE, "correndo, atirando e recarregando a arma não sai da mão (máx. %.1f cm)" % (worst * 100.0))
	_restore()


## Caixa da armação + corpo da arma (espaço do modelo).
func _frame_box(model: Node3D) -> AABB:
	var box := AABB()
	var first := true
	for part_name in ["Frame", "Body"]:
		var part := model.get_node_or_null(part_name) as MeshInstance3D
		if part == null:
			continue
		var part_box := part.transform * part.get_aabb()
		box = part_box if first else box.merge(part_box)
		first = false
	return box


func _distance_to_box(point: Vector3, box: AABB) -> float:
	var closest := point.clamp(box.position, box.end)
	return closest.distance_to(point)


# --- 2. Um modelo por perspectiva ------------------------------------------------

func test_only_one_weapon_model_is_visible_per_perspective() -> void:
	var player := await _spawn_player()
	var weapon := player.get_weapon()
	var view := weapon.get_view_model()
	var body := weapon.get_body_model()
	check(view != null and body != null, "existem os dois modelos (câmera e mão)")
	if view == null or body == null:
		_restore()
		return
	check(body.is_visible_in_tree() and not view.is_visible_in_tree(), "3ª pessoa: só a arma da mão aparece")
	check(player.is_body_visible(), "com o corpo")
	var rig := player.get_camera_rig()
	var both_or_none := 0
	var mismatched_muzzle := 0
	for round_trip in 2:
		rig.set_preview_perspective(CameraRig.Perspective.FIRST_PERSON if round_trip == 0 else CameraRig.Perspective.THIRD_PERSON)
		for _frame in 70:
			await wait_frames(1)
			if view.is_visible_in_tree() == body.is_visible_in_tree():
				both_or_none += 1
			var expected := body if body.is_visible_in_tree() else view
			if not expected.is_ancestor_of(weapon.get_muzzle()):
				mismatched_muzzle += 1
			if body.is_visible_in_tree() != player.is_body_visible():
				both_or_none += 1
		if rig.perspective == CameraRig.Perspective.FIRST_PERSON:
			check(view.is_visible_in_tree() and not body.is_visible_in_tree(), "1ª pessoa: só o viewmodel da câmera (volta %d)" % round_trip)
			check(not player.is_body_visible(), "e o corpo escondido")
			check(weapon.get_model() == view, "o modelo ativo é o da câmera")
	check_eq(both_or_none, 0, "em nenhum quadro da troca FPS↔TPS (ida e volta) aparecem as duas armas ou nenhuma")
	check_eq(mismatched_muzzle, 0, "o cano usado é sempre o do modelo visível")
	check(body.is_visible_in_tree() and not view.is_visible_in_tree(), "de volta à 3ª pessoa: arma da mão")
	_restore()


# --- 3. Tiro em 3ª pessoa --------------------------------------------------------

func test_third_person_shot_leaves_the_hand_muzzle_and_still_aims_by_the_camera() -> void:
	var player := await _spawn_player()
	var weapon := player.get_weapon()
	var target := add_node(make_block(Vector3(0.0, 1.5, -12.0), Vector3(4.0, 3.0, 0.5))) as StaticBody3D
	target.collision_layer = PhysicsLayers.ENEMIES
	var health := HealthComponent.new()
	health.max_health = 5000.0
	target.add_child(health)
	check(weapon.is_third_person(), "disparo livre usa a arma do corpo")
	var shots: Array[Dictionary] = []
	weapon.shot_fired.connect(func(origin: Vector3, end_point: Vector3, did_hit: bool) -> void:
		shots.append({"origin": origin, "end": end_point, "hit": did_hit}))
	var flash := weapon.get_body_model().find_child("MuzzleFlash", true, false) as Node3D
	var view_flash := weapon.get_view_model().find_child("MuzzleFlash", true, false) as Node3D
	var animator := weapon.get_body_model_animator()
	await _tap_fire()
	check_eq(shots.size(), 1, "um projétil")
	if shots.is_empty():
		_restore()
		return
	var muzzle := weapon.get_body_model().get_node("Muzzle") as Node3D
	check((shots[0]["origin"] as Vector3).distance_to(muzzle.global_position) < 0.08, "o rastro sai do cano da arma da mão")
	check(shots[0]["hit"] and health.current_health < 5000.0, "e o dano chega ao ponto sob a mira da câmera")
	var camera := player.get_camera_rig().get_camera()
	var aim_ray := (shots[0]["end"] as Vector3) - camera.global_position
	var off_axis := rad_to_deg(aim_ray.angle_to(-camera.global_basis.z))
	check(off_axis < 2.0, "o ponto atingido está no centro da tela (%.2f° da mira)" % off_axis)
	check(flash.visible, "o clarão acende na arma da mão")
	check(not view_flash.visible, "e não no viewmodel escondido")
	check(animator.has_core() and animator.get_core_pulse() > 0.5, "o núcleo da arma da mão pulsa")
	check(weapon.get_view_model_animator().get_core_pulse() == 0.0, "o núcleo do viewmodel escondido não pulsa")
	_restore()


# --- 4. Animações ligadas aos sinais -----------------------------------------------

func test_shoot_and_reload_layer_over_locomotion_without_freezing_the_legs() -> void:
	var player := await _spawn_player()
	var weapon := player.get_weapon()
	var visual := _visual(player)
	check(visual.has_layers(), "o corpo usa AnimationTree em camadas")
	check_eq(visual.get_current_animation(), &"idle", "parado sem combate: 'idle'")
	Input.action_press(InputActions.MOVE_FORWARD, 0.35)
	await wait_physics_frames(40)
	check_eq(visual.get_current_animation(), &"walk", "devagar (analógico pela metade): 'walk' (%.1f m/s)" % Vector2(player.velocity.x, player.velocity.z).length())
	Input.action_press(InputActions.MOVE_FORWARD, 1.0)
	await wait_physics_frames(22)
	check_eq(visual.get_current_animation(), &"walk", "andar em velocidade máxima segue a pose de caminhada")
	Input.action_press(InputActions.SPRINT)
	await wait_physics_frames(30)
	check_eq(visual.get_current_animation(), &"run", "sprint: 'run'")
	await _tap_fire()
	await wait_frames(2)
	check(visual.is_upper_body_playing(&"shoot"), "'fired' toca 'shoot'")
	check_eq(visual.get_current_animation(), &"run", "e a locomoção continua 'run'")
	var legs := await _thigh_swing(12)
	check(legs > 8.0, "as pernas continuam correndo durante o disparo (coxa variou %.1f°)" % legs)
	await wait_physics_frames(30)
	check(not visual.is_upper_body_playing(&"shoot"), "'shoot' termina sozinho")
	check(player.get_body_animator().get_upper_weight() > 0.9, "a arma fica erguida (pose aim no tronco) logo depois do tiro")
	weapon.magazine = 2
	check(weapon.request_reload(), "recarga")
	await wait_frames(2)
	check(visual.is_upper_body_playing(&"reload"), "'reload_started' toca 'reload'")
	var reload_length := visual.get_animation_player().get_animation(&"reload").length
	check_near(visual.get_upper_body_speed(&"reload"), reload_length / weapon.definition.reload_seconds, 0.001,
		"velocidade da recarga ajustada à duração (%.2f s de animação em %.2f s)" % [reload_length, weapon.definition.reload_seconds])
	legs = await _thigh_swing(30)
	check(legs > 8.0, "recarregando correndo, as pernas não param (coxa variou %.1f°)" % legs)
	check_eq(visual.get_current_animation(), &"run", "e a locomoção segue 'run'")
	await wait_until(func() -> bool: return not weapon.is_reloading(), 240)
	await wait_physics_frames(25)
	check(not visual.is_upper_body_playing(&"reload"), "'reload_finished': a recarga sai")
	# Cancelada (morte, reabastecer, troca de arma): também sai.
	weapon.magazine = 2
	weapon.request_reload()
	await wait_physics_frames(10)
	weapon.refill_ammo()
	await wait_physics_frames(25)
	check(not visual.is_upper_body_playing(&"reload"), "'reload_cancelled': a recarga sai")
	release_all_input()
	await wait_physics_frames(40)
	check([&"aim", &"idle_combat"].has(visual.get_current_animation()), "parado depois do combate: pose de alerta (%s)" % visual.get_current_animation())
	await _aim(player)
	check_eq(visual.get_current_animation(), &"aim", "mirando parado: 'aim'")
	_restore()


## Maior variação (graus) do ângulo da coxa esquerda ao longo de `frames` quadros.
func _thigh_swing(frames: int) -> float:
	var reference := _bone("thigh.L").basis.get_rotation_quaternion()
	var largest := 0.0
	for _frame in frames:
		await wait_frames(1)
		var now := _bone("thigh.L").basis.get_rotation_quaternion()
		largest = maxf(largest, rad_to_deg(reference.angle_to(now)))
	return largest


# --- 5. Correção da mira -------------------------------------------------------

func test_aim_correction_points_the_barrel_where_the_camera_aims() -> void:
	var player := await _spawn_player()
	var weapon := player.get_weapon()
	var camera := player.get_camera_rig().get_camera()
	for pitch in [0.0, 25.0, -25.0]:
		await _aim(player, pitch)
		var error := rad_to_deg(_barrel(weapon).angle_to(-camera.global_basis.z))
		check(error < 3.0, "mirando com a câmera a %+.0f°: cano a %.1f° da mira" % [pitch, error])
	Input.action_press(InputActions.MOVE_FORWARD)
	await wait_physics_frames(30)
	var worst := 0.0
	for _shot in 3:
		await _tap_fire()
		for _frame in 8:
			await wait_frames(1)
			worst = maxf(worst, rad_to_deg(_barrel(weapon).angle_to(-camera.global_basis.z)))
	# O coice da animação `shoot` sobe o cano ~6°: a correção não apaga o coice.
	check(worst < 9.0, "correndo e atirando, o cano segue a mira (pior %.1f°, com o coice)" % worst)
	release_all_input()
	await wait_physics_frames(90)
	var relaxed := player.get_body_animator().get_aim_correction().aim_weight
	check(relaxed < 0.05, "sem mirar nem atirar, a correção sai (peso %.2f) e a arma baixa" % relaxed)
	_restore()


## A mira (centro da tela) não pode cair em cima do corpo: projeta os triângulos
## da pose atual (malha "assada" do esqueleto) e procura o centro dentro deles.
## As molas da capa não entram na malha assada; a capa fica atrás e abaixo da mira
## (ver as capturas `tps_*`).
func test_crosshair_is_not_covered_by_the_body_in_third_person() -> void:
	var player := await _spawn_player()
	var camera := player.get_camera_rig().get_camera()
	var visual := _visual(player)
	var parts := ["Pauldron_R", "Helmet", "Torso", "Arms", "Cape", "Pauldron_L"]
	for state in [["parado", 0.0, false], ["mirando para cima", 35.0, false], ["mirando no limite de cima", 70.0, false],
			["mirando para baixo", -40.0, false], ["mirando no limite de baixo", -60.0, false], ["correndo", 0.0, true]]:
		if state[2]:
			Input.action_press(InputActions.MOVE_FORWARD)
		var rig := player.get_camera_rig()
		rig.add_pitch(float(state[1]) - (rig.get_node("Pivot") as Node3D).rotation_degrees.x)
		await wait_physics_frames(40)
		var result := _crosshair_clearance(visual, camera, parts)
		print("MIRA %s: coberta=%s margem=%.3f da altura (peça mais perto: %s)" % [state[0], result["covered"], result["margin"], result["part"]])
		check(not result["covered"], "%s: nenhuma peça do corpo cobre a mira" % state[0])
		check(float(result["margin"]) > 0.03, "%s: folga de mais de 3%% da altura da tela (%.1f%%, %s)" % [state[0], float(result["margin"]) * 100.0, result["part"]])
		release_all_input()
	_restore()


func _crosshair_clearance(visual: CharacterVisual, camera: Camera3D, parts: Array) -> Dictionary:
	var size := Vector2(camera.get_viewport().get_visible_rect().size)
	var center := size * 0.5
	var center_ray := camera.project_ray_normal(center)
	var ray_origin := camera.project_ray_origin(center) + center_ray * camera.near
	var covered := false
	var margin := INF
	var nearest := ""
	var skeleton := visual.get_skeleton()
	for mesh: MeshInstance3D in visual.get_meshes():
		if not parts.has(String(mesh.name)) or mesh.skin == null:
			continue
		# Pele em CPU (o `bake_mesh_from_current_skeleton_pose` não funciona sem
		# renderizador): cada vértice = soma dos pesos × (pose do osso × pose de ligação).
		var binds: Array[Transform3D] = []
		for bind in mesh.skin.get_bind_count():
			var bone := mesh.skin.get_bind_bone(bind)
			if bone < 0:
				bone = skeleton.find_bone(String(mesh.skin.get_bind_name(bind)))
			binds.append(skeleton.get_bone_global_pose(bone) * mesh.skin.get_bind_pose(bind))
		for surface in mesh.mesh.get_surface_count():
			var arrays := mesh.mesh.surface_get_arrays(surface)
			var vertices := arrays[Mesh.ARRAY_VERTEX] as PackedVector3Array
			var indices := arrays[Mesh.ARRAY_INDEX] as PackedInt32Array
			var bones := arrays[Mesh.ARRAY_BONES] as PackedInt32Array
			var weights := arrays[Mesh.ARRAY_WEIGHTS] as PackedFloat32Array
			var stride := bones.size() / maxi(vertices.size(), 1)
			var world_vertices := PackedVector3Array()
			world_vertices.resize(vertices.size())
			for index in vertices.size():
				var skinned := Vector3.ZERO
				for influence in stride:
					var weight := weights[index * stride + influence]
					if weight > 0.0:
						skinned += (binds[bones[index * stride + influence]] * vertices[index]) * weight
				var world := skeleton.global_transform * skinned
				world_vertices[index] = world
				var distance := camera.unproject_position(world).distance_to(center) / size.y
				if distance < margin and not camera.is_position_behind(world):
					margin = distance
					nearest = String(mesh.name)
			for triangle in range(0, indices.size(), 3):
				var hit: Variant = Geometry3D.ray_intersects_triangle(ray_origin, center_ray, world_vertices[indices[triangle]],
					world_vertices[indices[triangle + 1]], world_vertices[indices[triangle + 2]])
				if hit != null:
					covered = true
					nearest = String(mesh.name)
	return {"covered": covered, "margin": margin, "part": nearest}


## Com o ombro direito encostado numa parede, o pivô da câmera (0,55 m à direita)
## não pode ficar dentro dela (a câmera veria o interior da parede).
func test_shoulder_against_a_wall_keeps_the_camera_out_of_it() -> void:
	var player := await _spawn_player()
	var rig := player.get_camera_rig()
	# Face esquerda da parede a 0,40 m do eixo do jogador (a cápsula tem raio 0,35).
	var wall_face := 0.40
	add_node(make_block(Vector3(wall_face + 0.5, 2.0, 0.0), Vector3(1.0, 4.0, 12.0)))
	await wait_physics_frames(60)
	var camera := rig.get_camera()
	var pivot := rig.get_node("Pivot") as Node3D
	print("PAREDE_DIREITA pivô x=%.2f câmera x=%.2f (face em %.2f)" % [pivot.global_position.x, camera.global_position.x, wall_face])
	check(pivot.global_position.x < wall_face - 0.05, "o pivô recua para fora da parede (x = %.2f)" % pivot.global_position.x)
	check(camera.global_position.x < wall_face - 0.05, "e a câmera também (x = %.2f)" % camera.global_position.x)
	_restore()


# --- 6. Tiro à queima-roupa ------------------------------------------------------

func test_point_blank_shot_with_the_muzzle_inside_the_enemy_counts() -> void:
	for perspective: CameraRig.Perspective in [CameraRig.Perspective.THIRD_PERSON, CameraRig.Perspective.FIRST_PERSON]:
		var label := "1ª pessoa" if perspective == CameraRig.Perspective.FIRST_PERSON else "3ª pessoa"
		var player := await _spawn_player(perspective)
		if perspective == CameraRig.Perspective.THIRD_PERSON:
			await _aim(player)
		var weapon := player.get_weapon()
		var muzzle := weapon.get_muzzle().global_position
		# O eixo do inimigo fica 25 cm à frente do cano: o cano está dentro da cápsula (raio 0,45).
		var forward := -player.global_basis.z
		var spot := Vector3(muzzle.x, GROUND_Y, muzzle.z) + forward * 0.25
		var enemy := ENEMY_SCENE.instantiate() as Enemy
		enemy.position = spot
		add_node(enemy)
		enemy.set_physics_process(false)
		await wait_physics_frames(3)
		muzzle = weapon.get_muzzle().global_position
		var inside := Vector2(muzzle.x - enemy.global_position.x, muzzle.z - enemy.global_position.z).length()
		check(inside < ENEMY_RADIUS, "%s: o cano está dentro da cápsula do inimigo (%.2f m do eixo)" % [label, inside])
		var before := enemy.get_health().current_health
		var impacts: Array[bool] = []
		weapon.impact.connect(func(_point: Vector3, _normal: Vector3, hit_a_target: bool) -> void: impacts.append(hit_a_target))
		await _tap_fire()
		await wait_physics_frames(2)
		check(enemy.get_health().current_health < before, "%s: o tiro com o cano dentro do inimigo conta (vida %.0f → %.0f)" % [label, before, enemy.get_health().current_health])
		check(impacts.size() == 1 and impacts[0], "%s: um impacto em alvo com vida" % label)
		enemy.queue_free()
		player.queue_free()
		await wait_physics_frames(2)
	_restore()


func test_point_blank_into_a_wall_does_not_pass_through() -> void:
	var player := await _spawn_player()
	await _aim(player)
	var weapon := player.get_weapon()
	var muzzle := weapon.get_muzzle().global_position
	# Parede fina entre o corpo e o cano; um alvo com vida atrás dela.
	add_node(make_block(Vector3(0.0, 1.0, muzzle.z + 0.3), Vector3(3.0, 2.0, 0.1)))
	var target := add_node(make_block(Vector3(0.0, 1.4, -6.0), Vector3(3.0, 3.0, 0.5))) as StaticBody3D
	target.collision_layer = PhysicsLayers.ENEMIES
	var health := HealthComponent.new()
	health.max_health = 500.0
	target.add_child(health)
	await wait_physics_frames(3)
	await _tap_fire()
	await wait_physics_frames(2)
	check_eq(health.current_health, 500.0, "o cano atravessando uma parede não atira através dela")
	_restore()


# --- 7. Tiro que mata: sem impacto de inimigo no morto ----------------------------

func test_killing_shot_does_not_play_enemy_impact_on_the_dead() -> void:
	var shooter := CharacterBody3D.new()
	shooter.collision_layer = PhysicsLayers.PLAYER
	shooter.collision_mask = 0
	add_node(shooter)
	var camera := Camera3D.new()
	camera.position = Vector3(0.0, 1.6, 0.0)
	shooter.add_child(camera)
	var socket := Node3D.new()
	camera.add_child(socket)
	var weapon := WeaponController.new()
	weapon.auto_advance = false
	shooter.add_child(weapon)
	weapon.setup(shooter, camera, socket)
	var own_health := HealthComponent.new()
	shooter.add_child(own_health)
	var audio := CombatAudio.new()
	shooter.add_child(audio)
	audio.bind(weapon, own_health)
	# Uma Vórtice com vários projéteis por tiro: o primeiro mata, os outros acham o corpo.
	var definition := _nemesis().duplicate() as WeaponDefinition
	definition.id = &"teste_2a_multiprojetil"
	definition.pellets = 5
	definition.spread_degrees = 0.0
	definition.damage = 40.0
	weapon.equip(definition)
	var target := add_node(make_block(Vector3(0.0, 1.6, -8.0), Vector3(2.0, 2.0, 0.5))) as StaticBody3D
	target.collision_layer = PhysicsLayers.ENEMIES
	var health := HealthComponent.new()
	health.max_health = 30.0
	target.add_child(health)
	await wait_physics_frames(2)
	var hits: Array[bool] = []
	var kills: Array[bool] = []
	weapon.impact.connect(func(_point: Vector3, _normal: Vector3, hit_a_target: bool) -> void: hits.append(hit_a_target))
	weapon.target_hit.connect(func(_target: Node, _damage: float, killed: bool) -> void: kills.append(killed))
	AudioManager.reset_cue_stats()
	weapon.set_trigger(true)
	weapon.advance(TICK)
	weapon.set_trigger(false)
	check(health.is_dead, "o tiro mata o alvo")
	check_eq(hits.size(), 1, "um único impacto conta (os projéteis no morto não)")
	check(hits.size() == 1 and hits[0], "e ele é em alvo com vida")
	check_eq(kills.size(), 1, "um acerto com morte")
	check_eq(AudioManager.get_cue_play_count(StringName("%s.impact_enemy" % definition.id)), 1, "'impact_enemy' toca uma vez, não uma por projétil no morto")
	check_eq(AudioManager.get_cue_play_count(AudioCueLibrary.ENEMY_KILL), 1, "o som de morte toca")
	check_eq(AudioManager.get_cue_play_count(StringName("%s.impact_metal" % definition.id)), 0, "nem som de cenário no corpo")


func test_unarmed_walk_and_sprint_move_shoulders_and_arms_not_only_legs() -> void:
	var player := await _spawn_player()
	player.set_combat_enabled(false)
	Input.action_press(InputActions.MOVE_FORWARD)
	await wait_physics_frames(25)
	var walk_span := await _upper_body_pose_span(34)
	check(walk_span.x > 6.0, "a coluna se move a cada passada ao caminhar")
	check(walk_span.y > 13.0, "os braços acompanham a caminhada sem arma no lobby")
	Input.action_press(InputActions.SPRINT)
	await wait_physics_frames(24)
	var sprint_span := await _upper_body_pose_span(34)
	check(sprint_span.x > 7.0, "o peito não congela durante a corrida")
	check(sprint_span.y > 15.0, "braço e antebraço acompanham o movimento da corrida")
	release_all_input()
	_restore()


func _upper_body_pose_span(frames: int) -> Vector2:
	var chest := _bone("chest").basis.get_rotation_quaternion()
	var hand := _bone("forearm.L").basis.get_rotation_quaternion()
	var greatest := Vector2.ZERO
	for _frame in frames:
		await wait_physics_frames(1)
		var chest_delta := rad_to_deg(chest.angle_to(_bone("chest").basis.get_rotation_quaternion()))
		var hand_delta := rad_to_deg(hand.angle_to(_bone("forearm.L").basis.get_rotation_quaternion()))
		greatest = Vector2(maxf(greatest.x, chest_delta), maxf(greatest.y, hand_delta))
	return greatest
