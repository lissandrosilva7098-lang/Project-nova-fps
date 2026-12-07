extends TestCase


func test_hove_ui_cues_are_distinct_and_use_existing_ui_pool() -> void:
	var unique: Dictionary = {}
	for cue_id: StringName in [UiToneFactory.CLICK, UiToneFactory.CONFIRM, UiToneFactory.BACK]:
		var next := AudioManager._next_ui_index
		AudioManager.play_ui(cue_id)
		var player: AudioStreamPlayer = AudioManager._ui_players[next]
		var stream := player.stream as AudioStreamWAV
		check(stream != null, "o cue %s foi roteado ao player UI" % cue_id)
		if stream == null:
			continue
		check(player.playing, "o cue %s entrou em reprodução" % cue_id)
		check_eq(player.bus, AudioManager.BUS_UI, "o volume existente de interface é respeitado")
		check(stream.resource_path.begins_with("res://assets/audio/ui/hove/"), "origem é o pack adaptado")
		check(not stream.stereo and stream.get_length() < 0.2, "efeito mono breve para Android")
		unique[stream.resource_path] = true
		player.stop()
	check_eq(unique.size(), 3, "click, confirmar e voltar não compartilham a gravação")
