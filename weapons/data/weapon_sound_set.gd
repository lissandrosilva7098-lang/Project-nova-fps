class_name WeaponSoundSet
extends Resource
## Conjunto de sons de UMA arma, orientado a dados.
##
## Aponta a pasta da arma (convenção de `docs/referencias/audio_armas.md`):
## cada evento é um arquivo `<evento>.wav` ou uma série `<evento>_1.wav`,
## `<evento>_2.wav`... (variações sorteadas). Arma nova = pasta nova com os
## mesmos nomes + um `WeaponSoundSet` na `WeaponDefinition`; nenhum código muda.
## O `AudioCueLibrary` monta um cue por evento encontrado; evento sem arquivo
## (ou arma sem conjunto) cai no som genérico (ver
## `AudioCueLibrary.resolve_weapon_cue`).
##
## Só guarda caminhos: os arquivos são carregados quando os cues são montados,
## não ao indexar o catálogo.

## Eventos de som de uma arma (também são o prefixo dos arquivos).
const FIRE := &"fire"
## Camada de energia/cauda tocada junto com o disparo.
const FIRE_ENERGY := &"fire_energy"
## Detonação do projétil no ponto de impacto (qualquer superfície).
const IMPACT_PROJECTILE := &"impact_projectile"
## Impacto em superfície do cenário.
const IMPACT_SURFACE := &"impact_metal"
const IMPACT_ENEMY := &"impact_enemy"
const RELOAD_START := &"reload_start"
## Carregador novo encaixando (no instante `reload_insert_fraction` da arma).
const RELOAD_MID := &"reload_mid"
const RELOAD_END := &"reload_end"
const EQUIP := &"equip"
const DRY_FIRE := &"dry_fire"

const EVENTS: Array[StringName] = [
	FIRE, FIRE_ENERGY, IMPACT_PROJECTILE, IMPACT_SURFACE, IMPACT_ENEMY,
	RELOAD_START, RELOAD_MID, RELOAD_END, EQUIP, DRY_FIRE,
]
## Maior número de variações procurado por evento.
const MAX_VARIATIONS := 8
const EXTENSIONS: Array[String] = [".wav", ".ogg"]

## Pasta dos sons da arma (ex.: `res://assets/audio/sfx/weapons/nemesis_vortex/`).
@export_dir var folder: String = ""
## Ajuste de volume aplicado a todos os sons da arma (dB).
@export_range(-24.0, 6.0, 0.5) var volume_offset_db: float = 0.0
## Toca a camada `fire_energy` por cima de cada disparo.
@export var energy_layer_on_every_shot: bool = true


## Arquivos do evento, em ordem: `<evento>.<ext>` ou `<evento>_1..N.<ext>`.
## Usa `ResourceLoader.exists` (funciona também na build exportada, em que os
## arquivos originais viram recursos importados).
func list_files(event: StringName) -> PackedStringArray:
	var files := PackedStringArray()
	if folder.is_empty():
		return files
	for extension: String in EXTENSIONS:
		var single := folder.path_join(String(event) + extension)
		if ResourceLoader.exists(single):
			files.append(single)
			return files
		for index in range(1, MAX_VARIATIONS + 1):
			var numbered := folder.path_join("%s_%d%s" % [event, index, extension])
			if not ResourceLoader.exists(numbered):
				break
			files.append(numbered)
		if not files.is_empty():
			return files
	return files


func has_event(event: StringName) -> bool:
	return not list_files(event).is_empty()


func validate() -> PackedStringArray:
	var problems := PackedStringArray()
	if folder.is_empty():
		problems.append("conjunto de sons sem pasta")
	elif not has_event(FIRE):
		problems.append("conjunto de sons sem 'fire' em %s" % folder)
	return problems
