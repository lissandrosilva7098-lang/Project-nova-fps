class_name ObjectiveDefinition
extends Resource
## Um objetivo de missão (dados). Fica embutido, em ordem, no `.tres` da
## `MissionDefinition`; o `MissionRunner` avança de um para o próximo pelos
## sinais do `EventBus`.
##
## Tipos e o que cada campo significa:
## - `KILL_COUNT`: derrotar `count` inimigos com id `target_id` (vazio = qualquer).
## - `KILL_BOSS`: derrotar o chefe `target_id`. Enquanto o chefe não existir, as
##   ondas ligadas com `provisional = true` são o substituto (o objetivo termina
##   quando todos os inimigos provisórios caem) e o texto é `stand_in_text`.
## - `REACH_AREA`: o jogador entra no `MissionTrigger` com `area_id = target_id`.
## - `ACTIVATE`: interagir com `count` dos dispositivos de `target_ids`
##   (`Interactable.interaction_id`); 0 = todos.
## - `DEFEND`: ficar `duration_seconds` na área `target_id` (vazio = só sobreviver)
##   enquanto as ondas atacam; o tempo para quando o jogador sai da área ou morre.
## - `INTERACT`: interagir com o dispositivo `target_id`.

enum Type { KILL_COUNT, KILL_BOSS, REACH_AREA, ACTIVATE, DEFEND, INTERACT }

## Ids usados nos textos de diagnóstico e no contrato (`docs/FASE3_PLANO.md` §3).
const TYPE_IDS := {
	Type.KILL_COUNT: &"kill_count", Type.KILL_BOSS: &"kill_boss", Type.REACH_AREA: &"reach_area",
	Type.ACTIVATE: &"activate", Type.DEFEND: &"defend", Type.INTERACT: &"interact",
}

@export var type: Type = Type.REACH_AREA
## Texto do objetivo exibido ao jogador (português, sem números: o progresso vai à parte).
@export var text: String = ""
## Texto usado no lugar de `text` quando o objetivo está num estado alternativo
## (DEFEND fora da área; KILL_BOSS com o substituto provisório).
@export var alt_text: String = ""
## Alvo único: id de inimigo, de chefe, de área ou de dispositivo (ver o tipo).
@export var target_id: StringName = &""
## Alvos múltiplos (ACTIVATE).
@export var target_ids: Array[StringName] = []
## Meta dos contadores (KILL_COUNT; ACTIVATE: 0 = todos os `target_ids`).
@export_range(0, 999, 1) var count: int = 1
## Duração da defesa, em segundos (DEFEND).
@export_range(0.0, 900.0, 1.0) var duration_seconds: float = 0.0
## Ondas criadas pelo `EncounterSpawner` enquanto o objetivo está ativo.
@export var waves: Array[WaveDefinition] = []
## Sinalizações (`ObjectiveBeacon.beacon_id`) acesas enquanto o objetivo está ativo.
@export var beacon_ids: Array[StringName] = []
## `SpawnPoint.spawn_id` usado como ponto de reaparecimento durante o objetivo (vazio = o anterior).
@export var checkpoint_id: StringName = &""
## Para de criar ondas quando o objetivo termina (os inimigos vivos continuam lutando).
@export var stop_waves_on_complete: bool = true


func get_type_id() -> StringName:
	return TYPE_IDS.get(type, &"")


## Meta numérica do objetivo (0 quando não há contador).
func get_goal() -> int:
	match type:
		Type.KILL_COUNT:
			return count
		Type.ACTIVATE:
			return target_ids.size() if count <= 0 else mini(count, target_ids.size())
		Type.DEFEND:
			return int(ceilf(duration_seconds))
		Type.KILL_BOSS:
			var provisional := get_provisional_count()
			return provisional if provisional > 0 and not has_enabled_boss_wave() else 1
		_:
			return 0


## Ondas ligadas (as desligadas esperam a onda B).
func get_enabled_waves() -> Array[WaveDefinition]:
	var result: Array[WaveDefinition] = []
	for wave: WaveDefinition in waves:
		if wave != null and wave.enabled:
			result.append(wave)
	return result


## Quantos inimigos provisórios (substitutos do chefe) as ondas ligadas criam.
func get_provisional_count() -> int:
	var total := 0
	for wave: WaveDefinition in get_enabled_waves():
		if wave.provisional:
			total += wave.get_planned_count()
	return total


func has_enabled_boss_wave() -> bool:
	for wave: WaveDefinition in get_enabled_waves():
		if wave.is_boss and not wave.provisional:
			return true
	return false


## KILL_BOSS resolvido pelo substituto provisório (o chefe real ainda não está ligado).
func uses_boss_stand_in() -> bool:
	return type == Type.KILL_BOSS and get_provisional_count() > 0 and not has_enabled_boss_wave()


func validate() -> PackedStringArray:
	var problems := PackedStringArray()
	var label := String(get_type_id())
	if text.strip_edges().is_empty():
		problems.append("objetivo %s sem texto" % label)
	match type:
		Type.KILL_COUNT:
			if count < 1:
				problems.append("kill_count com meta < 1")
			if target_id != &"" and not GameDefinition.is_valid_id(String(target_id)):
				problems.append("kill_count com id de inimigo inválido '%s'" % target_id)
		Type.KILL_BOSS:
			if target_id == &"":
				problems.append("kill_boss sem id do chefe")
			if not has_enabled_boss_wave() and get_provisional_count() == 0 and waves.is_empty():
				problems.append("kill_boss sem chefe nem substituto provisório")
		Type.REACH_AREA:
			if target_id == &"":
				problems.append("reach_area sem area_id")
		Type.ACTIVATE:
			if target_ids.is_empty():
				problems.append("activate sem dispositivos")
			elif count > target_ids.size():
				problems.append("activate pede %d de %d dispositivos" % [count, target_ids.size()])
		Type.DEFEND:
			if duration_seconds < 1.0:
				problems.append("defend sem duração")
		Type.INTERACT:
			if target_id == &"":
				problems.append("interact sem dispositivo")
	var ids: Array[StringName] = target_ids.duplicate()
	ids.append_array(beacon_ids)
	ids.append(target_id)
	ids.append(checkpoint_id)
	for id_value: StringName in ids:
		if id_value != &"" and not GameDefinition.is_valid_id(String(id_value)):
			problems.append("objetivo %s com id inválido '%s'" % [label, id_value])
	for wave: WaveDefinition in waves:
		if wave == null:
			problems.append("objetivo %s com onda vazia" % label)
			continue
		problems.append_array(wave.validate())
	return problems
