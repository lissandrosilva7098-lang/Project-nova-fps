extends TestCase

const EARTH := preload("res://world/earth/earth_frontier.tscn")
const REWARD := &"earth_cache_mirante_s17"


func test_mirante_walk_and_real_cache() -> void:
	var world := EARTH.instantiate() as WorldRoot
	add_node(world)
	await wait_physics_frames(8)
	var outpost := world.get_node_or_null("Instalacoes/MiranteS17") as Node3D
	check(outpost != null and world.player != null, "posto dentro da Terra, com jogador normal")
	if outpost == null or world.player == null:
		return
	var origin: Vector3 = world.call(&"surface_point", Vector2(50, 7.6), 0.08)
	world.player.place_at_spawn(Transform3D(Basis(Vector3.UP, PI), origin))
	await wait_physics_frames(12)
	Input.action_press(InputActions.MOVE_FORWARD)
	await wait_physics_frames(148)
	release_all_input()
	check(world.player.global_position.z >= 16.2 and world.player.global_position.z < 23.7,
		"abordagem real a pé entra na instalação: %s" % world.player.global_position)
	check(world.player.is_on_floor(), "piso e rampa não deixam o jogador cair")
	check(absf(world.player.global_position.y - outpost.global_position.y) < 0.28,
		"jogador sobre o piso da estação")
	var director := world.get_node("EarthActivities") as EarthActivityDirector
	var entry: Dictionary = director._starts.get(REWARD, {})
	check(not entry.is_empty(), "achado ligado ao diretor de atividades existente")
	if entry.is_empty():
		return
	var terminal := entry["terminal"] as Interactable
	var anchor := world.call(&"get_anchor", &"mirante_s17_cache") as Marker3D
	check_eq(terminal.global_position, anchor.global_position, "registro físico no posto")
	world.player.place_at_spawn(Transform3D(Basis(Vector3.UP, PI),
		anchor.global_position + Vector3(0.0, 0.06, -1.35)))
	await wait_physics_frames(10)
	var interaction := world.player.get_interaction()
	interaction.refresh()
	check_eq(interaction.get_focused(), terminal, "interação padrão de toque/controle encontra a reserva")
	var snapshot := PlayerData.inventory.to_save_data()
	var progression := PlayerData.progression_section.capture_state()
	var claim_snapshot := director.record.capture_state()
	PlayerData.inventory.remove_item(&"ion_shard", 9999)
	PlayerData.inventory.add_item(&"ion_shard", PlayerData.inventory.get_max_stack(&"ion_shard"))
	interaction.interact()
	check(terminal.is_available() and not director.record.has_claimed(REWARD),
		"inventário sem espaço não apaga o achado")
	PlayerData.inventory.remove_item(&"ion_shard", 9999)
	interaction.interact()
	check_eq(PlayerData.inventory.get_amount(&"ion_shard"), 2, "dois fragmentos reais")
	check(not terminal.is_available() and director.record.has_claimed(REWARD), "reserva coletada uma vez")
	var restored := EarthActivitySave.new()
	restored.restore_state(director.record.capture_state(), director.record.get_section_version())
	check(restored.has_claimed(REWARD), "registro reutiliza a seção persistente da Terra")
	check(not interaction.interact(), "reserva usada não aparece mais como ação")
	check_eq(PlayerData.inventory.get_amount(&"ion_shard"), 2, "não duplica recompensa")
	director.record.restore_state(claim_snapshot, director.record.get_section_version())
	PlayerData.inventory.load_save_data(snapshot)
	PlayerData.progression_section.restore_state(progression, PlayerData.progression_section.get_section_version())
