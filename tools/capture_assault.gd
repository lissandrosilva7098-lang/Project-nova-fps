extends SceneTree
## Capturas REAIS do "Assalto: Núcleo de Zênite", uma por etapa da missão.
##
## Uso (renderizador de verdade, não --headless; confira "Forward Mobile" no log):
##   VK_ICD_FILENAMES=/usr/share/vulkan/icd.d/lvp_icd.json xvfb-run -a -s "-screen 0 1920x1080x24" \
##     godot --path . --rendering-method mobile --resolution 1280x720 \
##     --script res://tools/capture_assault.gd -- <pasta_saida>
##
## A missão avança por eventos simulados (área alcançada, inimigos derrotados,
## terminais acionados), como no teste de fluxo; a defesa usa uma cópia da
## missão com 4 s. Os inimigos andam um pouco e depois congelam para a foto.
## O texto no canto é uma anotação da captura (o painel de objetivo do HUD é do
## gameplay), com o que o `mission_objective_updated` enviou.

func _initialize() -> void:
	# O roteiro usa autoloads e classes do jogo: carregado só depois que eles existem.
	_start.call_deferred()


func _start() -> void:
	var driver: Node = load("res://tools/capture_assault_driver.gd").new()
	root.add_child(driver)
