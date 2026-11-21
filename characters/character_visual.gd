class_name CharacterVisual
extends Node3D
## Aparência animada de um personagem (jogador ou inimigo).
##
## Instancia o modelo (GLB com esqueleto e animações), cuida dos materiais (uma
## cópia por personagem, para tingir e piscar sem afetar os outros), marca as
## animações de ciclo como repetidas e oferece `play()` e `flash()`. A colisão e a
## lógica continuam no corpo do personagem: este nó é só visual.
##
## Materiais (dois modos):
##  - `material` definido: o mesmo material (copiado) em todas as malhas — o robô
##    inimigo usa assim;
##  - `material` vazio: cada peça mantém o próprio material do modelo (Helmet,
##    Torso, Cape...), também copiado por personagem — o protagonista usa assim,
##    para personalizar peça a peça (`get_part_material`).
##
## Capa: se o esqueleto tiver cadeias `cape.<coluna>.<n>`, cria um
## `SpringBoneSimulator3D` (molas do Godot 4.7) que balança a capa com o
## movimento, a gravidade e a inércia, com cápsulas de colisão nas pernas e no
## quadril para ela não atravessar o corpo. Custo: 12 juntas e 5 colisões em CPU.

## Modelo importado (GLB) com AnimationPlayer.
@export var model_scene: PackedScene
## Material único aplicado a todas as malhas. Vazio = materiais por peça do modelo.
@export var material: Material
## Animações que repetem (ciclos).
@export var loop_animations: PackedStringArray = PackedStringArray(["idle", "walk", "run", "air", "fall", "idle_combat", "aim"])
## Brilho de impacto: cor aditiva por cima do material.
@export var flash_color: Color = Color(1.0, 0.45, 0.35, 1.0)
## Animações só de parte superior (tronco e braços): as faixas dos outros ossos, que o
## importador do Godot completa com a pose de descanso, são retiradas. Assim um
## `AnimationNodeOneShot`/`Add2` por cima da locomoção não "trava" as pernas.
@export var upper_body_animations: PackedStringArray = PackedStringArray(["shoot", "reload"])

@export_group("Capa")
## Simula a capa com molas (se o modelo tiver os ossos `cape.*`).
@export var cape_simulation: bool = true
## Força de volta à pose da animação (mais alto = capa mais firme).
@export_range(0.0, 4.0, 0.05) var cape_stiffness: float = 1.6
## Amortecimento (mais alto = balança menos tempo).
@export_range(0.0, 1.0, 0.01) var cape_drag: float = 0.5
## Peso do tecido puxando para baixo.
@export_range(0.0, 4.0, 0.05) var cape_gravity: float = 0.6
## Raio de colisão de cada junta da capa (metros).
@export_range(0.0, 0.2, 0.005) var cape_joint_radius: float = 0.03

const CAPE_PREFIX := "cape."
## Ossos da parte superior (contrato do protagonista; o robô inimigo não tem shoot/reload).
const UPPER_BODY_BONES: PackedStringArray = [
	"spine", "chest", "neck", "head", "shoulder.L", "shoulder.R", "upper_arm.L", "upper_arm.R",
	"forearm.L", "forearm.R", "hand.L", "hand.R", "weapon.R",
]
## Colisões da capa: osso, raio, altura (cápsula ao longo do osso).
const CAPE_COLLIDERS := [
	[&"hips", 0.17, 0.5], [&"thigh.L", 0.085, 0.5], [&"thigh.R", 0.085, 0.5],
	[&"shin.L", 0.07, 0.48], [&"shin.R", 0.07, 0.48],
]

var _model: Node3D = null
var _animation_player: AnimationPlayer = null
var _skeleton: Skeleton3D = null
var _cape: SpringBoneSimulator3D = null
var _meshes: Array[MeshInstance3D] = []
var _material_instance: StandardMaterial3D = null
var _part_materials: Dictionary = {}
var _flash_material: StandardMaterial3D = null
var _flash_tween: Tween = null


func _ready() -> void:
	if model_scene != null:
		_model = model_scene.instantiate() as Node3D
		add_child(_model)
	_collect()


func _collect() -> void:
	if _model == null:
		return
	for node: Node in _model.find_children("*", "MeshInstance3D", true, false):
		_meshes.append(node as MeshInstance3D)
	if material != null:
		var base := material as StandardMaterial3D
		_material_instance = base.duplicate() as StandardMaterial3D if base != null else StandardMaterial3D.new()
		for mesh: MeshInstance3D in _meshes:
			mesh.material_override = _material_instance
	else:
		_copy_part_materials()
	_flash_material = StandardMaterial3D.new()
	_flash_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_flash_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_flash_material.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	_flash_material.albedo_color = Color(flash_color, 0.0)
	var players := _model.find_children("*", "AnimationPlayer", true, false)
	if not players.is_empty():
		_animation_player = players[0] as AnimationPlayer
		for animation_name: StringName in _animation_player.get_animation_list():
			if loop_animations.has(String(animation_name)):
				_animation_player.get_animation(animation_name).loop_mode = Animation.LOOP_LINEAR
			if upper_body_animations.has(String(animation_name)):
				_keep_upper_body_tracks(_animation_player.get_animation(animation_name))
	var skeletons := _model.find_children("*", "Skeleton3D", true, false)
	if not skeletons.is_empty():
		_skeleton = skeletons[0] as Skeleton3D
		if cape_simulation:
			_setup_cape()


## Cada peça recebe a própria cópia do material do modelo (personalizar e piscar
## um personagem não muda os outros que usam o mesmo GLB).
func _copy_part_materials() -> void:
	for mesh: MeshInstance3D in _meshes:
		if mesh.mesh == null:
			continue
		for surface in mesh.mesh.get_surface_count():
			var source := mesh.get_active_material(surface)
			var copy: Material = source.duplicate() as Material if source != null else StandardMaterial3D.new()
			mesh.set_surface_override_material(surface, copy)
			if surface == 0:
				_part_materials[StringName(mesh.name)] = copy
	var main: Variant = _part_materials.get(&"Torso", null)
	if main == null and not _part_materials.is_empty():
		main = _part_materials.values()[0]
	_material_instance = main as StandardMaterial3D


func _keep_upper_body_tracks(animation: Animation) -> void:
	for track in range(animation.get_track_count() - 1, -1, -1):
		var path := animation.track_get_path(track)
		if path.get_subname_count() == 0:
			continue
		if not UPPER_BODY_BONES.has(String(path.get_subname(0))):
			animation.remove_track(track)


func _setup_cape() -> void:
	var chains := {}
	for bone in _skeleton.get_bone_count():
		var bone_name := _skeleton.get_bone_name(bone)
		if not bone_name.begins_with(CAPE_PREFIX):
			continue
		var parts := bone_name.split(".")
		if parts.size() != 3 or not parts[2].is_valid_int():
			continue
		var column: String = parts[1]
		if not chains.has(column):
			chains[column] = []
		(chains[column] as Array).append([parts[2].to_int(), bone_name])
	if chains.is_empty():
		return
	_cape = SpringBoneSimulator3D.new()
	_cape.name = "CapeSprings"
	_skeleton.add_child(_cape)
	var columns := chains.keys()
	columns.sort()
	_cape.setting_count = columns.size()
	for index in columns.size():
		var chain: Array = chains[columns[index]]
		chain.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
		var first: String = chain[0][1]
		var last: String = chain[-1][1]
		_cape.set_root_bone_name(index, first)
		_cape.set_end_bone_name(index, last)
		_cape.set_extend_end_bone(index, true)
		_cape.set_end_bone_direction(index, SkeletonModifier3D.BONE_DIRECTION_PLUS_Y)
		_cape.set_end_bone_length(index, _segment_length(chain))
		_cape.set_radius(index, cape_joint_radius)
		_cape.set_stiffness(index, cape_stiffness)
		_cape.set_drag(index, cape_drag)
		_cape.set_gravity(index, cape_gravity)
		_cape.set_gravity_direction(index, Vector3.DOWN)
		_cape.set_enable_all_child_collisions(index, true)
	for collider: Array in CAPE_COLLIDERS:
		var bone := _skeleton.find_bone(String(collider[0]))
		if bone < 0:
			continue
		var capsule := SpringBoneCollisionCapsule3D.new()
		capsule.name = "Collision_%s" % String(collider[0]).replace(".", "_")
		capsule.radius = collider[1]
		capsule.height = collider[2]
		_cape.add_child(capsule)
		capsule.bone_name = String(collider[0])
		# A cápsula é vertical no próprio eixo Y, que nos ossos do NOVA aponta ao longo do osso.
		capsule.position_offset = Vector3(0.0, float(collider[2]) * 0.4, 0.0)


func _segment_length(chain: Array) -> float:
	if chain.size() < 2:
		return 0.25
	var a := _skeleton.find_bone(chain[-2][1])
	var b := _skeleton.find_bone(chain[-1][1])
	return _skeleton.get_bone_global_rest(a).origin.distance_to(_skeleton.get_bone_global_rest(b).origin)


## Material principal (modo único) ou o do torso (modo por peça).
func get_material() -> StandardMaterial3D:
	return _material_instance


## Material (cópia própria) de uma peça, pelo nome da malha (ex.: &"Helmet").
func get_part_material(part: StringName) -> Material:
	if _part_materials.has(part):
		return _part_materials[part]
	return _material_instance


func get_part_names() -> Array[StringName]:
	var names: Array[StringName] = []
	for mesh: MeshInstance3D in _meshes:
		names.append(StringName(mesh.name))
	return names


func get_meshes() -> Array[MeshInstance3D]:
	return _meshes


func get_skeleton() -> Skeleton3D:
	return _skeleton


func get_cape_simulator() -> SpringBoneSimulator3D:
	return _cape


func get_animation_player() -> AnimationPlayer:
	return _animation_player


func has_animation(animation_name: StringName) -> bool:
	return _animation_player != null and _animation_player.has_animation(animation_name)


## Toca uma animação (com mistura). Não reinicia se ela já estiver tocando.
func play(animation_name: StringName, blend_seconds: float = 0.2, speed: float = 1.0) -> void:
	if not has_animation(animation_name):
		return
	_animation_player.speed_scale = speed
	if _animation_player.current_animation == String(animation_name) and _animation_player.is_playing():
		return
	_animation_player.play(animation_name, blend_seconds)


func get_current_animation() -> StringName:
	return StringName(_animation_player.current_animation) if _animation_player != null else &""


## Brilho rápido por cima do material (impacto).
func flash(strength: float = 0.75, seconds: float = 0.18) -> void:
	if _flash_material == null:
		return
	for mesh: MeshInstance3D in _meshes:
		mesh.material_overlay = _flash_material
	if _flash_tween != null and _flash_tween.is_valid():
		_flash_tween.kill()
	_flash_material.albedo_color = Color(flash_color, strength)
	_flash_tween = create_tween()
	_flash_tween.tween_property(_flash_material, "albedo_color:a", 0.0, seconds)
	_flash_tween.tween_callback(_clear_overlay)


func get_flash_strength() -> float:
	return _flash_material.albedo_color.a if _flash_material != null else 0.0


func _clear_overlay() -> void:
	for mesh: MeshInstance3D in _meshes:
		mesh.material_overlay = null


func get_triangle_count() -> int:
	var total := 0
	for mesh: MeshInstance3D in _meshes:
		if mesh.mesh == null:
			continue
		for surface in mesh.mesh.get_surface_count():
			var indices: Variant = mesh.mesh.surface_get_arrays(surface)[Mesh.ARRAY_INDEX]
			if indices != null:
				total += (indices as PackedInt32Array).size() / 3
	return total
