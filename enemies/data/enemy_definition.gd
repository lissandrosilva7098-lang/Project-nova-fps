class_name EnemyDefinition
extends GameDefinition
## Definição de inimigo orientada a dados.
##
## Um inimigo novo é um `.tres` em `res://resources/definitions/enemies/`. O
## script `Enemy` lê estes números; classes, comportamentos e dificuldades
## futuras entram como novas definições (e, quando precisarem de lógica nova,
## como novos componentes ou estados).

const CATEGORY := &"enemy"

@export_range(1.0, 10000.0, 1.0) var max_health: float = 60.0
@export_range(0.5, 12.0, 0.1) var move_speed: float = 3.6
## Fração da velocidade usada ao patrulhar.
@export_range(0.1, 1.0, 0.05) var patrol_speed_factor: float = 0.45
## Distância em que o inimigo percebe o jogador (precisa de linha de visão).
@export_range(1.0, 100.0, 0.5) var detection_range: float = 14.0
## Distância em que o inimigo desiste de perseguir.
@export_range(1.0, 150.0, 0.5) var lose_target_range: float = 22.0
@export_range(0.5, 20.0, 0.1) var attack_range: float = 1.7
@export_range(0.0, 500.0, 0.5) var attack_damage: float = 12.0
## Tempo entre iniciar o ataque e o golpe (o jogador pode se afastar).
@export_range(0.0, 3.0, 0.05) var attack_windup_seconds: float = 0.45
## Tempo de recuperação depois do golpe.
@export_range(0.0, 10.0, 0.05) var attack_cooldown_seconds: float = 0.9
## Raio em volta do ponto inicial em que o inimigo patrulha (0 = fica parado).
@export_range(0.0, 50.0, 0.5) var patrol_radius: float = 5.0
@export_range(0.0, 20.0, 0.1) var patrol_wait_seconds: float = 2.0
## Classe de ameaça autoral, independente do nível de combate do jogador.
@export_range(1, 10, 1) var difficulty_tier: int = 1
## xp entregue ao jogador por derrota (ver `LootService`).
@export_range(0, 10000, 1) var xp_reward: int = 10
## Tabela de drop (`LootTable.id` em `resources/definitions/items/loot_tables/`).
@export var loot_table_id: StringName = &"enemy_common"
@export var body_color: Color = Color(0.35, 0.08, 0.16, 1.0)
@export var eye_color: Color = Color(1.0, 0.25, 0.35, 1.0)


func get_category() -> StringName:
	return CATEGORY


func validate() -> PackedStringArray:
	var problems: PackedStringArray = super()
	if max_health <= 0.0:
		problems.append("vida máxima deve ser positiva")
	if move_speed <= 0.0:
		problems.append("velocidade deve ser positiva")
	if lose_target_range < detection_range:
		problems.append("lose_target_range menor que detection_range")
	if attack_range >= detection_range:
		problems.append("attack_range deve ser menor que detection_range")
	if attack_damage < 0.0:
		problems.append("dano de ataque negativo")
	if xp_reward < 0:
		problems.append("xp_reward negativo")
	if loot_table_id != &"" and not is_valid_id(String(loot_table_id)):
		problems.append("loot_table_id '%s' inválido" % loot_table_id)
	return problems
