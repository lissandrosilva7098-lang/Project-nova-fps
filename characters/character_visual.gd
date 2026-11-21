class_name CharacterVisual
extends Node3D
## Aparência animada de um personagem (jogador ou inimigo).
##
## Instancia o modelo (GLB com esqueleto e animações), aplica um material próprio
## a todas as malhas (uma cópia por personagem, para tingir e piscar sem afetar
## os outros), marca as animações de ciclo como repetidas e oferece `play()` e
## `flash()`. A colisão e a lógica continuam no corpo do personagem: este nó é
## só visual.

## Modelo importado (GLB) com AnimationPlayer.
@export var model_scene: PackedScene
## Material base aplicado a todas as malhas do modelo.
@export var material: Material
## Animações que repetem (ciclos).
@export var loop_animations: PackedStringArray = PackedStringArray(["idle", "walk", "run", "air", "fall", "idle_combat"])
## Brilho de impacto: cor aditiva por cima do material.
@export var flash_color: Color = Color(1.0, 0.45, 0.35, 1.0)

var _model: Node3D = null
var _animation_player: AnimationPlayer = null
var _meshes: Array[MeshInstance3D] = []
var _material_instance: StandardMaterial3D = null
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
	var base := material as StandardMaterial3D
	_material_instance = base.duplicate() as StandardMaterial3D if base != null else StandardMaterial3D.new()
	_flash_material = StandardMaterial3D.new()
	_flash_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_flash_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_flash_material.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	_flash_material.albedo_color = Color(flash_color, 0.0)
	for mesh: MeshInstance3D in _meshes:
		mesh.material_override = _material_instance
	var players := _model.find_children("*", "AnimationPlayer", true, false)
	if not players.is_empty():
		_animation_player = players[0] as AnimationPlayer
		for animation_name: StringName in _animation_player.get_animation_list():
			if loop_animations.has(String(animation_name)):
				_animation_player.get_animation(animation_name).loop_mode = Animation.LOOP_LINEAR


func get_material() -> StandardMaterial3D:
	return _material_instance


func get_meshes() -> Array[MeshInstance3D]:
	return _meshes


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
