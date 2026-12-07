extends TestCase

const DEFINITION := preload("res://resources/definitions/abilities/gravity_well.tres")
const ENEMY_SCENE := preload("res://enemies/enemy.tscn")
const PLAYER_SCENE := preload("res://player/player.tscn")


func _target(arena: Node3D, position: Vector3) -> Enemy:
	var enemy := ENEMY_SCENE.instantiate() as Enemy
	enemy.position = position
	arena.add_child(enemy)
	return enemy


func test_gravity_well_damage_cover_and_release() -> void:
	var arena := Node3D.new()
	arena.add_child(make_floor(Vector2(50, 50)))
	add_node(arena)
	var source := Node3D.new()
	arena.add_child(source)
	var exposed := _target(arena, Vector3(-2.1, 0.03, 0))
	var covered := _target(arena, Vector3(2.3, 0.03, 0))
	var distant := _target(arena, Vector3(10, 0.03, 0))
	exposed.set_physics_process(false)
	covered.set_physics_process(false)
	distant.set_physics_process(false)
	var wall := StaticBody3D.new()
	wall.collision_layer = PhysicsLayers.WORLD
	wall.position = Vector3(1.25, 1.50, 0.0)
	var geometry := CollisionShape3D.new()
	var slab := BoxShape3D.new()
	slab.size = Vector3(0.22, 3.1, 4.0)
	geometry.shape = slab
	wall.add_child(geometry)
	arena.add_child(wall)
	var well := NovaGravityWell.new()
	arena.add_child(well)
	well.setup(source, Vector3(0, 0.035, 0), DEFINITION, false)
	await wait_physics_frames(3)
	var hp := exposed.get_health().current_health
	well.advance(0.1)
	check(exposed.is_gravity_pinned(), "inimigo exposto é imobilizado")
	check_near(exposed.get_health().current_health, hp - DEFINITION.pulse_damage, 0.001, "pulso inicial causa dano")
	check(not covered.is_gravity_pinned() and is_equal_approx(covered.get_health().current_health,
		covered.get_health().max_health), "a parede bloqueia o poder")
	check(not distant.is_gravity_pinned(), "inimigo fora do raio não é afetado")
	well.advance(0.49)
	check_near(exposed.get_health().current_health, hp - 2.0 * DEFINITION.pulse_damage, 0.001, "segundo pulso após meio segundo")
	well.close()
	check(not exposed.is_gravity_pinned(), "encerrar o campo libera imediatamente o inimigo")


func test_gravity_pin_pulls_airborne_enemy_down_and_stops_attack() -> void:
	add_node(make_floor(Vector2(20, 20)))
	var enemy := ENEMY_SCENE.instantiate() as Enemy
	enemy.position.y = 2.0
	add_node(enemy)
	enemy.apply_gravity_pin(17, 1.0)
	enemy.velocity.x = 6.0
	await wait_physics_frames(10)
	check(enemy.global_position.y < 1.8, "a queda acelerada puxa um inimigo no ar")
	check_near(enemy.global_position.x, 0.0, 0.001, "imobiliza sem deslocamento lateral")
	check_eq(enemy.velocity.x, 0.0, "a trava impede impulsos laterais")
	enemy.release_gravity_pin(99)
	check(enemy.is_gravity_pinned(), "outra fonte não encerra a trava")
	enemy.release_gravity_pin(17)
	check(not enemy.is_gravity_pinned(), "a fonte do poço libera a trava")


func test_gravity_has_separate_slot_and_player_clock() -> void:
	var arena := Node3D.new()
	arena.add_child(make_floor(Vector2(55, 55)))
	add_node(arena)
	var player := PLAYER_SCENE.instantiate() as Player
	player.position = Vector3(0, 0.16, 0)
	arena.add_child(player)
	await wait_physics_frames(4)
	var state := AbilityCooldown.new(2)
	state.bind_gravity(player.get_gravity_timeline())
	check_eq(state.ability_id, &"gravity_well", "slot 2 tem a habilidade registrada")
	check(state.icon != null, "ícone de gravidade carregado")
	player.request_gravity()
	await wait_physics_frames(2)
	check(not state.is_active(), "gravidade não dispara com Véu equipado")
	var kit := tree.root.get_node("PlayerData") as PlayerDataService
	kit.loadout.equip_power(&"gravity_well")
	player.request_gravity()
	await wait_physics_frames(3)
	check(state.is_active(), "o novo poder inicia e alimenta o HUD no relógio do jogador")
	check_eq(player.get_veil_timeline().phase, 0, "gravidade não gasta o Véu")
	var first := player.get_gravity_timeline().seconds_left
	player.request_gravity()
	await wait_physics_frames(2)
	check(player.get_gravity_timeline().seconds_left < first, "repetir o botão não reinicia")
	player.set_combat_enabled(false)
	check(state.cooling_down, "sair do combate encerra o poço e inicia recarga")
	check(arena.find_child("PocoGravitacional", true, false) == null
		or arena.find_child("PocoGravitacional", true, false).is_queued_for_deletion(), "não deixa campo ativo ao desligar combate")
	kit.loadout.equip_power(NovaPower.DEFAULT)


func test_rb_short_press_and_long_hold_are_exclusive() -> void:
	add_node(make_floor(Vector2(55, 55)))
	var player := PLAYER_SCENE.instantiate() as Player
	player.position = Vector3(0, 0.16, 0)
	add_node(player)
	await wait_physics_frames(3)
	var kit := tree.root.get_node("PlayerData") as PlayerDataService
	kit.loadout.equip_power(&"gravity_well")
	var shoulder := InputEventJoypadButton.new()
	shoulder.device = 0
	shoulder.button_index = JOY_BUTTON_RIGHT_SHOULDER
	shoulder.pressed = true
	player._input(shoulder)
	player._advance_rb(1.50)
	check(not player._pulse_requested and not player._gravity_requested, "RB não ativa nada antes de soltar ou completar dois segundos")
	shoulder.pressed = false
	player._input(shoulder)
	check(player._pulse_requested and not player._gravity_requested, "soltar cedo lança apenas a granada")
	player._pulse_requested = false
	shoulder.pressed = true
	player._input(shoulder)
	player._advance_rb(1.99)
	check(not player._gravity_requested, "1,99 s ainda não conjura")
	player._advance_rb(0.01)
	check(player._gravity_requested and not player._pulse_requested, "2,00 s conjura só a gravidade")
	shoulder.pressed = false
	player._input(shoulder)
	check(not player._pulse_requested, "soltar depois da conjuração não lança granada")
	kit.loadout.equip_power(NovaPower.DEFAULT)


func test_power_loadout_persists_choice_and_preserves_legacy_default() -> void:
	var original := Loadout.new()
	original.equip_power(&"gravity_clamp")
	original.set_slot_unchecked(LoadoutSlots.KINETIC, &"challenger")
	original.save_build(0, true)
	check_eq(original.saved_builds["0"]["power"], "gravity_clamp", "build inclui o poder ativo")
	original.equip_power(&"unknown_from_save")
	check_eq(original.equipped_power, NovaPower.DEFAULT, "escolha inválida volta ao Véu")
	original.clear()
	check_eq(original.equipped_power, NovaPower.DEFAULT, "novo perfil começa com Véu")
