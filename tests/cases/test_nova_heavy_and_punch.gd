extends TestCase


func _player() -> Player:
	add_node(make_floor())
	var scene := load("res://player/player.tscn") as PackedScene
	var player := scene.instantiate() as Player
	add_node(player)
	player.place_at_spawn(Transform3D(Basis.IDENTITY, Vector3.UP * 0.06))
	await wait_physics_frames(20)
	return player


func _action(player: Player, action: StringName, pressed: bool) -> void:
	var event := InputEventAction.new()
	event.action = action
	event.pressed = pressed
	event.strength = 1.0 if pressed else 0.0
	player._input(event)


func _hold_swap(player: Player) -> void:
	_action(player, InputActions.WEAPON_GESTURE, true)
	await wait_physics_frames(23)
	_action(player, InputActions.WEAPON_GESTURE, false)
	await wait_physics_frames(46)


func test_touch_gesture_separates_light_heavy_and_blade_without_spending_ammo() -> void:
	var player := await _player()
	var kit := tree.root.get_node(^"PlayerData") as PlayerDataService
	var before := kit.loadout.get_equipped(LoadoutSlots.GLAIVE)
	kit.loadout.set_slot_unchecked(LoadoutSlots.GLAIVE, &"crimson_katana")
	await wait_physics_frames(2)
	var gun := player.get_weapon()
	gun.set_loadout([&"nemesis_vortex", &"caldera", &"zephyr_pulse"])
	gun.equip_by_id(&"nemesis_vortex")
	_action(player, InputActions.WEAPON_GESTURE, true)
	_action(player, InputActions.WEAPON_GESTURE, false)
	await wait_physics_frames(46)
	check_eq(gun.definition.id, &"zephyr_pulse", "toque ignora Caldeira pesada")
	await _hold_swap(player)
	var blade := player.get_node(^"Katana") as PlayerKatana
	check(blade.is_drawn(), "segurar pela entrada touch saca a lâmina equipada")
	check_eq(gun.definition.id, &"zephyr_pulse", "sacar não mexe na arma leve guardada")
	await _hold_swap(player)
	check(not blade.is_drawn() and gun.definition.id == &"caldera", "nova pressão longa passa para a pesada no loadout de teste")
	_action(player, InputActions.WEAPON_GESTURE, true)
	_action(player, InputActions.WEAPON_GESTURE, false)
	await wait_physics_frames(46)
	check_eq(gun.definition.id, &"zephyr_pulse", "toque retorna à última leve")
	check_eq(gun.get_ammo_for(&"caldera").y, 0, "grupo pesado não gasta munição ao sacar")
	kit.loadout.set_slot_unchecked(LoadoutSlots.GLAIVE, before)


func test_special_cartridges_refill_only_special_reserve_even_if_stowed() -> void:
	var player := await _player()
	var gun := player.get_weapon()
	gun.set_loadout([&"nemesis_vortex", &"meridian"])
	gun.equip_by_id(&"meridian")
	gun.reserve = 2
	check(not gun.collect_magazine(), "cartucho comum não alimenta Meridiano")
	check_eq(gun.reserve, 2, "reserva especial não mudou")
	gun.switch_to_slot(0)
	await wait_physics_frames(46)
	var firearm_before := gun.reserve
	check(gun.collect_magazine(WeaponDefinition.AmmoKind.SPECIAL), "cartucho especial abastece secundária guardada")
	check_eq(gun.reserve, firearm_before, "arma leve não recebe cartucho especial")
	check_eq(gun.get_ammo_for(&"meridian").y, 2 + gun.get_weapon_in_slot(1).magazine_size, "cada arma preserva a sua própria reserva")


func test_melee_button_punches_a_target_after_impact_frame_without_unsheathing() -> void:
	var player := await _player()
	var kit := tree.root.get_node(^"PlayerData") as PlayerDataService
	var before := kit.loadout.get_equipped(LoadoutSlots.GLAIVE)
	kit.loadout.set_slot_unchecked(LoadoutSlots.GLAIVE, &"crimson_katana")
	var target := make_block(Vector3(0.0, 1.02, -1.70), Vector3(0.7, 1.9, 0.55))
	target.collision_layer = PhysicsLayers.ENEMIES
	var health := HealthComponent.new()
	target.add_child(health)
	add_node(target)
	await wait_physics_frames(5)
	_action(player, InputActions.MELEE, true)
	_action(player, InputActions.MELEE, false)
	await wait_physics_frames(2)
	check(player.get_punch_animation_progress() >= 0.0, "inicia gesto da mão")
	check_eq(health.current_health, 100.0, "não danifica antes do contato da mão")
	await wait_physics_frames(13)
	check_near(health.current_health, 100.0 - 24.0 * kit.get_stat_modifier(EquipmentStats.STRENGTH), 0.05, "soco aplica dano único")
	var blade := player.get_node(^"Katana") as PlayerKatana
	check(not blade.is_blade_active(), "botão de soco não saca a katana")
	await wait_physics_frames(35)
	add_node(make_block(Vector3(0.0, 1.0, -0.94), Vector3(2.0, 2.1, 0.21)))
	await wait_physics_frames(4)
	var hp := health.current_health
	_action(player, InputActions.MELEE, true)
	_action(player, InputActions.MELEE, false)
	await wait_physics_frames(19)
	check_eq(health.current_health, hp, "soco respeita cobertura")
	kit.loadout.set_slot_unchecked(LoadoutSlots.GLAIVE, before)

func test_combat_hud_swap_rejects_safe_area_and_accepts_combat() -> void:
	var player := await _player()
	var gun := player.get_weapon()
	gun.set_loadout([&"nemesis_vortex", &"zephyr_pulse"])
	gun.equip_by_id(&"nemesis_vortex")
	player.set_combat_enabled(false)
	check(not player.request_light_weapon_swap() and not gun.is_swapping(), "botão superior não saca armas em Órion")
	player.set_combat_enabled(true)
	check(player.request_light_weapon_swap() and gun.is_swapping(), "o mesmo botão troca armas no combate")
	await wait_physics_frames(46)
	check_eq(gun.definition.id, &"zephyr_pulse", "troca real do HUD afeta a arma nas mãos")
