extends TestCase

const Style := preload("res://enemies/batedor_melee_style.gd")


func test_batedor_commits_to_visible_heading() -> void:
	var stance := Style.new()
	stance.begin(Vector3.FORWARD)
	check(stance.can_track(0.30, Vector3.FORWARD), "preparação inicial acompanha o jogador")
	var committed_facing := Vector3(0.4, 0.0, -1.0).normalized()
	check(not stance.can_track(Style.COMMIT_FRACTION, committed_facing), "para de corrigir no compromisso do golpe")
	check(not stance.can_track(0.95, Vector3.BACK), "jogador contornando não faz o soco virar sozinho")
	check(stance.can_strike(committed_facing * 2.0 + Vector3.UP), "golpe usa direção horizontal, não altura")
	check(not stance.can_strike(Vector3.BACK), "atrás não toma dano")
	var outside_arc := committed_facing.rotated(Vector3.UP, Style.HALF_ARC_RADIANS + 0.04)
	var inside_arc := committed_facing.rotated(Vector3.UP, Style.HALF_ARC_RADIANS - 0.04)
	check(not stance.can_strike(outside_arc), "esquiva lateral fora da abertura")
	check(stance.can_strike(inside_arc), "alvo ainda dentro da abertura")


func test_batedor_recovery_is_bounded_and_alternates_side() -> void:
	var stance := Style.new()
	stance.begin(Vector3.FORWARD)
	stance.can_track(1.0, Vector3.FORWARD)
	check_eq(stance.recovery_velocity(0.0, 0.9), Vector3.ZERO, "não desvia na hora do contato")
	var first := stance.recovery_velocity(0.50, 0.9)
	var first_lean := stance.recovery_lean(0.50, 0.9)
	check(first.x > 1.0 and first.z > 0.0, "passo à direita e ligeiramente para trás")
	check_eq(first.y, 0.0, "recuperação não controla gravidade")
	check(first_lean > 0.07, "transferência de peso legível no corpo")
	check_eq(stance.recovery_velocity(0.9, 0.9), Vector3.ZERO, "para antes de reiniciar a perseguição")
	check_eq(stance.recovery_lean(2.0, 0.0), 0.0, "fim fora da faixa é seguro")
	stance.begin(Vector3.FORWARD)
	stance.can_track(1.0, Vector3.FORWARD)
	var next := stance.recovery_velocity(0.50, 0.9)
	check_near(next.x, -first.x, 0.001, "segundo passo espelha o lado")
	check_near(next.z, first.z, 0.001, "segundo passo conserva recuo")
	check_near(stance.recovery_lean(0.50, 0.9), -first_lean, 0.001, "inclinação reflete o novo lado")


func test_batedor_real_strike_respects_lateral_dodge() -> void:
	var scene := load("res://enemies/enemy.tscn") as PackedScene
	var batedor := scene.instantiate() as Enemy
	batedor.enemy_id = Enemy.CITY_SOLDIER_ID
	add_node(batedor)
	batedor.set_physics_process(false)
	check(batedor._batedor_style != null, "GLB real habilitou estilo de golpe")
	if batedor._batedor_style == null:
		return
	var dummy := Node3D.new()
	var hp := HealthComponent.new()
	dummy.add_child(hp)
	add_node(dummy)
	batedor.set_target(dummy)
	await wait_physics_frames(1)
	var distance := batedor.definition.attack_range * 0.90
	var windup := batedor.definition.attack_windup_seconds

	dummy.position = Vector3.FORWARD * distance
	batedor._begin_attack()
	batedor._process_attack(windup * 0.62)
	check_near(hp.current_health, hp.max_health, 0.01, "não aplica dano antes do contato")
	dummy.position = Vector3.RIGHT * distance
	batedor._process_attack(windup * 0.48)
	check_near(hp.current_health, hp.max_health, 0.01, "esquiva lateral derrota o golpe já comprometido")
	check_near(batedor.rotation.y, 0.0, 0.001, "o corpo real não gira para acertar a esquiva")

	batedor._set_state(Enemy.State.CHASE)
	dummy.position = Vector3.FORWARD * distance
	batedor._begin_attack()
	batedor._process_attack(windup * 0.62)
	batedor._process_attack(windup * 0.48)
	var damaged_health := hp.max_health - batedor.definition.attack_damage
	check_near(hp.current_health, damaged_health, 0.01, "o mesmo golpe acerta dentro do arco")
	batedor._process_attack(0.05)
	check_near(hp.current_health, damaged_health, 0.01, "recuperação não aplica um segundo acerto")
