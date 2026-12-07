class_name UiToneFactory
extends RefCounted
## Catálogo de sons de interface. Os sons de navegação fazem parte do jogo,
## são acionados pela confirmação da ação (não por foco) e usam o bus UI.
## create_tone() continua disponível para os efeitos sintetizados do projeto.

const CLICK := &"click"
const CONFIRM := &"confirm"
const BACK := &"back"

const _MIX_RATE := 22050
const _PEAK := 32767.0
const _ATTACK_PORTION := 0.06


## Devolve { id do som (StringName) -> AudioStream }.
static func create_default_set() -> Dictionary:
	return {
		CLICK: _menu_sample("command_tick", 880.0, 660.0, 0.07),
		CONFIRM: _menu_sample("command_accept", 660.0, 990.0, 0.14),
		BACK: _menu_sample("command_back", 520.0, 330.0, 0.12),
	}


## O pacote fechado usa as amostras importadas. Um arquivo-fonte sem os WAV
## licenciados ainda pode abrir e tocar os tons históricos.
static func _menu_sample(sample_name: String, start_hz: float, end_hz: float, seconds: float) -> AudioStreamWAV:
	var path := "res://assets/audio/ui/hove/%s.wav" % sample_name
	if ResourceLoader.exists(path, "AudioStreamWAV"):
		var sample := ResourceLoader.load(path, "AudioStreamWAV") as AudioStreamWAV
		if sample != null:
			return sample
	return create_tone(start_hz, end_hz, seconds, 0.35)


## Cria um tom senoidal curto cuja frequência desliza de `start_hz` até
## `end_hz`, com ataque rápido e decaimento suave.
static func create_tone(start_hz: float, end_hz: float, seconds: float, volume: float) -> AudioStreamWAV:
	var sample_count := maxi(int(float(_MIX_RATE) * seconds), 1)
	var data := PackedByteArray()
	data.resize(sample_count * 2)
	var phase := 0.0
	for index in sample_count:
		var progress := float(index) / float(sample_count)
		var frequency := lerpf(start_hz, end_hz, progress)
		phase += TAU * frequency / float(_MIX_RATE)
		var attack := minf(progress / _ATTACK_PORTION, 1.0)
		var decay := (1.0 - progress) * (1.0 - progress)
		var sample := sin(phase) * attack * decay * volume
		data.encode_s16(index * 2, int(clampf(sample, -1.0, 1.0) * _PEAK))
	var stream := AudioStreamWAV.new()
	stream.format = AudioStreamWAV.FORMAT_16_BITS
	stream.mix_rate = _MIX_RATE
	stream.stereo = false
	stream.data = data
	return stream
