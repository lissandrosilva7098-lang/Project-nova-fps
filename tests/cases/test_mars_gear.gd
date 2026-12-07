extends TestCase

const ACTOR := preload("res://world/mars/mars_enemies_actor.gd")
const ENEMY := preload("res://enemies/enemy.tscn")


func test_mars_gear_licensed_models_and_muzzle() -> void:
	var field := Node3D.new()
	field.add_child(make_floor(Vector2(40, 40)))
	add_node(field)
	var guard := _actor(field, &"mars_helium_watch", Vector3(-4.0, .05, 0.0))
	var flint := _actor(field, &"mars_flint_sower", Vector3(4.0, .05, 0.0))
	await wait_physics_frames(4)
	var rifle := guard.get_node(^"ProjetorHelio/CodreanuHelio") as Node3D
	var blade := flint.get_node(^"LaminaDeSilex/FioDeSilex") as Node3D
	var receiver := rifle.get_node(^"AuthoredModel/Receiver") as MeshInstance3D
	check(rifle.scene_file_path.ends_with("codreanu_model.tscn"), "o vigia usa o modelo completo Codreanu")
	check(receiver.get_active_material(0).albedo_texture != null, "o rifle mantém seus mapas PBR")
	check(blade.scene_file_path.ends_with("fio_boreal.glb"), "o Semeador usa a malha autoral licenciada, sem caixas duplicadas")
	var blade_part := blade.get_child(0) as MeshInstance3D
	var material := blade_part.get_active_material(0) as StandardMaterial3D
	check(material.emission_enabled and material.emission.r > material.emission.b, "a lâmina retém material e ganha assinatura âmbar")
	check(material.normal_texture != null, "o acabamento mantém mapa normal")
	var anchor := rifle.get_node(^"GripRight") as Marker3D
	var socket := rifle.get_parent() as Node3D
	check_near(anchor.global_position.distance_to(socket.global_position), 0.0, 0.002, "empunhadura ajustada na palma")
	var muzzle := rifle.get_node(^"Muzzle") as Marker3D
	var support := rifle.get_node(^"GripLeft") as Marker3D
	var muzzle_local := socket.to_local(muzzle.global_position)
	check(muzzle_local.z < -0.45 and muzzle_local.z > -0.65, "emissor ajustado à ponta do rifle")
	check(socket.to_local(support.global_position).z > muzzle_local.z, "apoio secundário fica atrás do emissor")
	var flash := muzzle.get_node(^"MuzzleFlash") as MeshInstance3D
	check(not flash.visible, "pulso fica invisível sem disparo")
	var target := CharacterBody3D.new()
	target.position = guard.position + Vector3.FORWARD * 8.0
	target.add_to_group(&"player")
	target.add_child(HealthComponent.new())
	field.add_child(target)
	guard.set_target(target)
	guard.call(&"_begin_attack")
	guard.call(&"_strike")
	check(flash.visible, "pulso sai do marcador no instante do disparo")
	var pulse := field.get_node_or_null(^"PulsoMarciano") as Node3D
	check(pulse != null and pulse.global_position.distance_to(muzzle.global_position) < 0.002,
		"o projétil real nasce no mesmo marcador do efeito, antes do avanço")
	await wait_until(func() -> bool: return not flash.visible, 45)
	check(not flash.visible, "efeito curto não permanece iluminado")


func _actor(field: Node3D, id: StringName, at: Vector3) -> Enemy:
	var actor := ENEMY.instantiate() as Enemy
	actor.set_script(ACTOR)
	actor.enemy_id = id
	actor.position = at
	field.add_child(actor)
	return actor
