class_name TransitionPresenter
extends CanvasLayer
## Contrato da apresentação visual das trocas de cena.
##
## O `SceneManager` (Core) não conhece nenhuma tela: ele apenas conversa com
## um `TransitionPresenter` registrado via
## `SceneManager.set_transition_presenter()`. A implementação concreta vive no
## módulo de UI (`res://ui/loading/loading_screen.gd`).
##
## Esta base é funcional por si só: sem sobrescrever nada, a troca de cena
## acontece sem efeito visual.


## Cobre a tela antes do descarregamento da cena atual. Só retorna quando a
## tela está totalmente coberta.
func cover(_scene: SceneDefinition) -> void:
	await get_tree().process_frame


## Recebe o progresso do carregamento, de 0.0 a 1.0.
func update_progress(_progress: float) -> void:
	pass


## Revela a nova cena. Só retorna quando a transição terminou.
func reveal() -> void:
	await get_tree().process_frame
