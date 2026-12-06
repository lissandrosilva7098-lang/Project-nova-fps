extends TestCase

const COLLECTOR := preload("res://world/earth/varzea/collector/varzea_collector.tscn")
const MAIN: Array[Vector3] = [Vector3(0,0,1),Vector3(0,0,-4),Vector3(0,-4,-20),Vector3(0,-4,-38),Vector3(0,-6,-48),Vector3(0,-6,-66),Vector3(0,-8,-76),Vector3(0,-8,-91)]
const SIDE: Array[Vector3] = [Vector3(5,-4,-34),Vector3(10.4,-4,-34),Vector3(10.4,-6,-52),Vector3(10.4,-6,-58),Vector3(7,-6,-58)]

func test_collector_collider_has_support_along_both_routes() -> void:
	var world := COLLECTOR.instantiate() as WorldRoot
	add_node(world)
	await wait_physics_frames(4)
	for route: Array[Vector3] in [MAIN, SIDE]:
		for leg: int in range(route.size()-1):
			for i: int in 15:
				var p := route[leg].lerp(route[leg+1],float(i)/14.0)
				var ray := PhysicsRayQueryParameters3D.create(p+Vector3.UP*0.32,p-Vector3.UP*0.32,PhysicsLayers.WORLD)
				var hit := world.get_world_3d().direct_space_state.intersect_ray(ray)
				check(not hit.is_empty(), "existe piso navegável em %s" % p)
	for id: StringName in [&"RelayIntake", &"RelayMachinery", &"Finale", &"RewardChest", &"ReturnExit", &"EnemyGalleryA", &"EnemyMachineryB", &"EnemyFinaleA"]:
		check(world.call(&"get_anchor", id) is Marker3D, "âncora disponível: %s" % id)


func test_player_walks_down_entry_instead_of_falling() -> void:
	var world := COLLECTOR.instantiate() as WorldRoot
	add_node(world)
	await wait_physics_frames(14)
	if not is_instance_valid(world.player):
		check(false, "jogador nasceu na entrada")
		return
	Input.action_press(InputActions.MOVE_FORWARD)
	await wait_physics_frames(234)
	release_all_input()
	var p := world.player.global_position
	check(p.z < -14.0 and p.y < -2.40 and world.player.is_on_floor(), "jogador caminhou pela rampa: %s" % p)
