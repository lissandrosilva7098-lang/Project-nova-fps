class_name WaveDefinition
extends Resource
## Uma onda de inimigos de um objetivo de missão (dados, sem lógica).
##
## Fica embutida no `.tres` da missão, dentro de um `ObjectiveDefinition`. O
## `EncounterSpawner` lê estes números: quando o objetivo começa, cada onda
## ligada espera `delay_seconds` e cria `count` inimigos nos marcadores do grupo
## `marker_group`, sempre respeitando o limite de inimigos vivos (celular).
##
## Ondas da onda B (Lâmina Espreitadora, Sentinela Artilheira, Colosso Guardião)
## ficam nos `.tres` com `enabled = false` e uma `note`: ligar é trocar o
## `enabled`, sem código novo.

## Cena padrão dos inimigos (a mesma do `EnemySpawner`).
const DEFAULT_ENEMY_SCENE := "res://enemies/enemy.tscn"

## Id da `EnemyDefinition` (ex.: `crawler`; na onda B, `stalker_blade`,
## `sentinel_gunner` ou o chefe `warden_colossus`).
@export var enemy_id: StringName = &"crawler"
## Desligada = ignorada (é assim que as ondas da onda B esperam o inimigo existir).
@export var enabled: bool = true
@export_range(1, 50, 1) var count: int = 1
## Segundos desde o início do objetivo até a onda começar.
@export_range(0.0, 600.0, 0.5) var delay_seconds: float = 0.0
## Repete a onda a cada N segundos enquanto o objetivo durar (0 = não repete).
@export_range(0.0, 600.0, 0.5) var repeat_interval_seconds: float = 0.0
## Limite de repetições (0 = sem limite enquanto o objetivo durar).
@export_range(0, 100, 1) var max_repeats: int = 0
## Grupo de marcadores (`EncounterMarker.group_id`) onde a onda surge; vazio = qualquer um.
@export var marker_group: StringName = &""
## Multiplicadores aplicados a uma cópia da definição do inimigo (elite, substituto do chefe).
@export_range(0.1, 20.0, 0.05) var health_multiplier: float = 1.0
@export_range(0.1, 10.0, 0.05) var damage_multiplier: float = 1.0
@export_range(0.1, 3.0, 0.05) var speed_multiplier: float = 1.0
## Alcance de percepção da onda, em metros (0 = o da definição). Ondas de assalto
## usam um alcance maior para virem até o jogador em vez de só patrulhar.
@export_range(0.0, 150.0, 0.5) var aggro_range: float = 0.0
## Cor dos olhos/emissão dos inimigos da onda (alfa 0 = manter a da definição).
@export var eye_color: Color = Color(0.0, 0.0, 0.0, 0.0)
## Inimigo de elite (só marcação para HUD/loot; os números vêm dos multiplicadores).
@export var elite: bool = false
## A onda é o chefe (o objetivo `kill_boss` espera a derrota dele).
@export var is_boss: bool = false
## Substituto provisório do chefe enquanto ele não existe (onda B troca).
@export var provisional: bool = false
## Cena alternativa (ex.: a do chefe na onda B). Vazio = `enemies/enemy.tscn`.
@export_file("*.tscn") var scene_path: String = ""
## Observação de design (não aparece no jogo).
@export_multiline var note: String = ""


func get_scene_path() -> String:
	return scene_path if not scene_path.is_empty() else DEFAULT_ENEMY_SCENE


## Verdadeiro quando a onda muda os números da definição do inimigo.
func modifies_definition() -> bool:
	return (not is_equal_approx(health_multiplier, 1.0) or not is_equal_approx(damage_multiplier, 1.0)
		or not is_equal_approx(speed_multiplier, 1.0) or aggro_range > 0.0 or eye_color.a > 0.0)


## Total de inimigos que a onda cria (repetições sem limite contam só uma vez).
func get_planned_count() -> int:
	if repeat_interval_seconds <= 0.0:
		return count
	return count * (1 + max_repeats)


func validate() -> PackedStringArray:
	var problems := PackedStringArray()
	if enemy_id == &"" or not GameDefinition.is_valid_id(String(enemy_id)):
		problems.append("onda com enemy_id inválido '%s'" % enemy_id)
	if count < 1:
		problems.append("onda de %s sem inimigos" % enemy_id)
	if marker_group != &"" and not GameDefinition.is_valid_id(String(marker_group)):
		problems.append("onda de %s com marker_group inválido '%s'" % [enemy_id, marker_group])
	if not scene_path.is_empty() and not scene_path.ends_with(".tscn"):
		problems.append("onda de %s com scene_path que não é cena" % enemy_id)
	return problems
