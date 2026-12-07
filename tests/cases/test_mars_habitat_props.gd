extends TestCase

const MARS := preload("res://world/mars/mars.tscn")
const PROPS := preload("res://world/mars/mars_props.gd")

func test_habitat_console_preserves_corridor_access() -> void:
	var world := MARS.instantiate() as WorldRoot
	add_node(world)
	await wait_physics_frames(6)
	var habitat := world.find_child("HabitatFosso", true, false) as Node3D
	check(habitat != null, "habitat real de Argyre")
	if habitat == null:
		return
	var console := PROPS.mount(habitat)
	check(console != null and console.get_parent() == habitat, "um painel no habitat")
	if console == null:
		return
	check_eq(PROPS.mount(habitat), console, "montagem idempotente")
	check((console.basis * Vector3.BACK).dot(Vector3.LEFT) > 0.9, "tela voltada para o corredor")
	var mesh := console as MeshInstance3D
	if mesh == null:
		mesh = console.find_child("ArgyreControlPanel", true, false) as MeshInstance3D
	check(mesh != null, "malha FBX original, preparada para Godot")
	if mesh != null:
		check_eq(mesh.mesh.surface_get_array_index_len(0) / 3, 528, "geometria móvel preservada")
		var mat := mesh.get_active_material(0) as StandardMaterial3D
		check(mat != null and mat.albedo_texture != null and mat.normal_texture != null
			and mat.roughness_texture != null and mat.metallic_texture != null, "PBR completo de origem")
		var local_bounds := habitat.global_transform.affine_inverse() * mesh.global_transform * mesh.get_aabb()
		check(local_bounds.position.x > 1.6 and local_bounds.end.x < 2.55, "fora do eixo de passagem, sobre o piso")
	var line := PhysicsRayQueryParameters3D.create(habitat.to_global(Vector3(0, 1.0, 5)),
		habitat.to_global(Vector3(0, 1.0, -5)), PhysicsLayers.WORLD)
	check(world.get_world_3d().direct_space_state.intersect_ray(line).is_empty(), "corredor central livre")
