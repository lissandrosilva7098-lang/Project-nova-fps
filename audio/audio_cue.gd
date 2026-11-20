class_name AudioCue
extends RefCounted
## Um "cue" de áudio: um efeito sonoro com variações e regras de reprodução.
##
## Os cues ficam em `AudioCueLibrary`. Cada um tem uma ou mais variações
## (sorteadas sem repetir a anterior), uma variação aleatória de tom, um
## intervalo mínimo entre execuções e um limite de vozes simultâneas, para o
## som não cortar, atrasar nem se empilhar demais quando há muitos eventos.

var id: StringName = &""
var streams: Array[AudioStream] = []
var volume_db: float = 0.0
var pitch_min: float = 1.0
var pitch_max: float = 1.0
## Tempo mínimo entre duas execuções do mesmo cue, em segundos.
var min_interval_seconds: float = 0.0
## Vozes simultâneas do mesmo cue; ao passar disso a execução é ignorada.
var max_voices: int = 3
## Verdadeiro: toca com posição 3D (impactos, inimigos). Falso: sem posição.
var positional: bool = false
var max_distance: float = 60.0


static func create(p_id: StringName, p_streams: Array[AudioStream], p_volume_db: float = 0.0) -> AudioCue:
	var cue := AudioCue.new()
	cue.id = p_id
	cue.streams = p_streams
	cue.volume_db = p_volume_db
	return cue


func is_valid() -> bool:
	return not streams.is_empty() and not streams.has(null) and max_voices >= 1


func get_longest_seconds() -> float:
	var longest := 0.0
	for stream: AudioStream in streams:
		longest = maxf(longest, stream.get_length())
	return longest
