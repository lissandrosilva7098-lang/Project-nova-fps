extends TestCase

const SETTINGS := preload("res://ui/settings/settings_screen.tscn")


func test_asset_credits_show_authors_with_no_settings_reset() -> void:
	var panel := add_node(SETTINGS.instantiate()) as Control
	await wait_frames(2)
	check(bool(panel.call(&"select_category", &"credits")), "Créditos aparece nas Configurações")
	var body := panel.find_child("AssetCreditText", true, false) as RichTextLabel
	check(body != null and body.text.contains("RBGamedesign") and body.text.contains("Tsorthan Grove"),
		"o jogo exibe as autorias e licenças empacotadas")
	var reset := panel.find_child("ResetButton", true, false) as Button
	check(reset != null and reset.disabled, "ler licenças não restaura configurações")
	check(bool(panel.call(&"select_category", &"audio")) and not reset.disabled,
		"a aba normal continua com seus controles")
	panel.call(&"close")
	await wait_frames(2)
