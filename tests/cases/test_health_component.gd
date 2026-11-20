extends TestCase
## Testes do `HealthComponent` e do `DamageInfo`.


func _make_health(max_value: float) -> HealthComponent:
	var holder := Node.new()
	var health := HealthComponent.new()
	health.max_health = max_value
	holder.add_child(health)
	add_node(holder)
	return health


func test_starts_full() -> void:
	var health := _make_health(80.0)
	check_eq(health.current_health, 80.0, "vida inicial igual ao máximo")
	check(not health.is_dead, "não começa morto")
	check_near(health.get_fraction(), 1.0, 0.0001, "fração inicial")


func test_damage_reduces_health_and_reports_applied() -> void:
	var health := _make_health(100.0)
	var applied := health.apply_damage(DamageInfo.create(30.0))
	check_eq(applied, 30.0, "dano aplicado devolvido")
	check_eq(health.current_health, 70.0, "vida após o dano")
	check_near(health.get_fraction(), 0.7, 0.0001, "fração após o dano")


func test_overkill_is_clamped_and_death_fires_once() -> void:
	var health := _make_health(50.0)
	var deaths: Array[int] = [0]
	health.died.connect(func(_info: DamageInfo) -> void: deaths[0] += 1)
	var applied := health.apply_damage(DamageInfo.create(500.0))
	check_eq(applied, 50.0, "dano limitado à vida restante")
	check_eq(health.current_health, 0.0, "vida zerada")
	check(health.is_dead, "marcado como morto")
	health.apply_damage(DamageInfo.create(10.0))
	check_eq(deaths[0], 1, "sinal died emitido uma única vez")


func test_dead_cannot_be_damaged_or_healed() -> void:
	var health := _make_health(50.0)
	health.apply_damage(DamageInfo.create(50.0))
	health.heal(20.0)
	check_eq(health.current_health, 0.0, "cura não revive")
	check_eq(health.apply_damage(DamageInfo.create(5.0)), 0.0, "morto não recebe dano")


func test_heal_is_clamped_to_maximum() -> void:
	var health := _make_health(100.0)
	health.apply_damage(DamageInfo.create(40.0))
	health.heal(1000.0)
	check_eq(health.current_health, 100.0, "cura limitada ao máximo")


func test_invulnerable_ignores_damage() -> void:
	var health := _make_health(100.0)
	health.invulnerable = true
	check_eq(health.apply_damage(DamageInfo.create(25.0)), 0.0, "invulnerável não sofre dano")
	check_eq(health.current_health, 100.0, "vida intacta")


func test_zero_and_negative_damage_are_ignored() -> void:
	var health := _make_health(100.0)
	check_eq(health.apply_damage(DamageInfo.create(0.0)), 0.0, "dano zero")
	check_eq(health.apply_damage(DamageInfo.create(-10.0)), 0.0, "dano negativo não cura")
	check_eq(health.current_health, 100.0, "vida intacta")


func test_revive_restores_full_health() -> void:
	var health := _make_health(100.0)
	health.apply_damage(DamageInfo.create(100.0))
	health.revive()
	check(not health.is_dead, "revivido")
	check_eq(health.current_health, 100.0, "vida cheia após reviver")


func test_signals_report_values() -> void:
	var health := _make_health(100.0)
	var seen: Array[float] = []
	health.health_changed.connect(func(current: float, _maximum: float) -> void: seen.append(current))
	health.apply_damage(DamageInfo.create(10.0))
	health.apply_damage(DamageInfo.create(15.0))
	check_eq(seen.size(), 2, "um sinal por mudança")
	check_eq(seen[1], 75.0, "valor emitido acompanha a vida")


func test_find_on_locates_component_on_parent_only() -> void:
	var health := _make_health(100.0)
	var owner_node := health.get_parent()
	check(HealthComponent.find_on(owner_node) == health, "find_on encontra o componente do dono")
	check(HealthComponent.find_on(Node.new()) == null, "nó sem vida devolve null")
	check(HealthComponent.find_on(null) == null, "null devolve null")
	owner_node.remove_child(health)
	check(HealthComponent.find_on(owner_node) == null, "registro removido ao sair da árvore")
	health.free()
