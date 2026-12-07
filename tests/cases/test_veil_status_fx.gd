extends TestCase

const PLAYER_SCENE := preload("res://player/player.tscn")
const VEIL := preload("res://resources/definitions/abilities/veil.tres")
const FX := preload("res://player/components/veil_status_fx.gd")


func test_veil_status_fx_tracks_only_real_activation_and_natural_expiry() -> void:
	var player := PLAYER_SCENE.instantiate() as Player
	add_node(player)
	player.set_physics_process(false)
	check(not player.has_node("VeilStatusFX"), "recursos visuais são instanciados sob demanda")
	check(player.activate_veil(), "Véu real ativou")
	var effect := player.get_node_or_null("VeilStatusFX") as FX
	check(effect != null, "apresentação ligada ao jogador real")
	if effect == null:
		return
	check_eq(effect.transition, FX.Transition.ENTER, "pulso de entrada inicia no uso")
	var ring := effect.get_node("AnelEspectral") as MeshInstance3D
	var sides := effect.get_node("LateraisDoVeu") as CanvasLayer
	check(ring.visible and sides.visible, "renderiza anel no mundo e faixa periférica")
	check_eq(sides.get_child_count(), 2, "duas faixas periféricas, sem quad de tela inteira")
	var left := sides.get_node("Esquerda") as ColorRect
	var right := sides.get_node("Direita") as ColorRect
	check(left.anchor_right < 0.10 and right.anchor_left > 0.90, "mira central permanece sem camada")
	check_eq(left.mouse_filter, Control.MOUSE_FILTER_IGNORE, "faixa não intercepta controles")
	check_eq(right.mouse_filter, Control.MOUSE_FILTER_IGNORE, "faixa não intercepta controles")
	effect._process(FX.ENTER_SECONDS * 0.25)
	var energy := float((ring.material_override as ShaderMaterial).get_shader_parameter(&"energy"))
	check(energy > 0.0 and energy < 1.0, "energia do material varia durante o pulso")
	check(not player.activate_veil(), "reapertar não reativa a habilidade durante o efeito")
	check_near(float((ring.material_override as ShaderMaterial).get_shader_parameter(&"energy")), energy, 0.001,
		"uso recusado não reinicia o pulso")
	effect._process(FX.ENTER_SECONDS)
	check_eq(effect.transition, FX.Transition.OFF, "entrada oculta e para de atualizar após meio segundo")
	check(not ring.visible and not sides.visible and not effect.is_processing(), "não fica VFX ocioso ou em tela")
	check(player.is_cloaked(), "relógio de apresentação não encerra a habilidade")

	player._advance_veil(VEIL.duration_seconds + 0.10)
	check(not player.is_cloaked(), "expiração normal continua no relógio do Véu")
	check_eq(effect.transition, FX.Transition.EXIT, "pulso de dissipação na expiração natural")
	var real_cooldown := VEIL.cooldown_seconds * PlayerData.get_stat_modifier(EquipmentStats.FOCUS)
	check_near(player.get_veil_timeline().seconds_left, real_cooldown - 0.10, 0.001,
		"recarga avança pela mesma sobra de frame")
	effect._process(FX.EXIT_SECONDS)
	check_eq(effect.transition, FX.Transition.OFF, "dissipação é breve")


func test_veil_status_fx_cancels_at_combat_disable_without_extra_pulse() -> void:
	var player := PLAYER_SCENE.instantiate() as Player
	add_node(player)
	player.set_physics_process(false)
	check(player.activate_veil(), "ativou antes de sair do combate")
	var effect := player.get_node_or_null("VeilStatusFX") as FX
	check(effect != null, "pulso de entrada está montado")
	if effect == null:
		return
	player.set_combat_enabled(false)
	check(not player.is_cloaked(), "desativar combate cancela Véu")
	check_eq(effect.transition, FX.Transition.OFF, "cancelamento não dispara pulso de expiração")
	check(not effect.is_processing(), "nada atualiza após saída de combate")
