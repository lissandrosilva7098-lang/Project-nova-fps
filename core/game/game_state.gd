class_name GameState
extends RefCounted
## Estados de alto nível do jogo.
##
## O estado atual pertence ao autoload `GameManager`; as mudanças são
## anunciadas por `EventBus.game_state_changed`.

enum Id {
	## Inicialização: serviços subindo, cena de boot visível.
	BOOT,
	## Menu principal.
	MAIN_MENU,
	## Troca de cena em andamento (tela de carregamento).
	LOADING,
	## Jogador no controle dentro de um mundo ou missão.
	GAMEPLAY,
	## Jogo pausado (árvore de cena pausada).
	PAUSED,
}


## Nome legível do estado, para logs.
static func describe(state: Id) -> String:
	return str(Id.find_key(state))
