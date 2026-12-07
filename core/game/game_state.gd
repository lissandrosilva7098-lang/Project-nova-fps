class_name GameState
extends RefCounted
## Estados de alto nível do jogo.
##
## O estado atual pertence ao autoload `GameManager`; as mudanças são
## anunciadas por `EventBus.game_state_changed`.

enum Id {
	## Inicialização: serviços subindo, cena de boot visível.
	BOOT,
	## Telas de menu fora do mundo (hoje, a tela de entrada). O nome é mantido
	## por compatibilidade; o menu principal intermediário foi removido.
	MAIN_MENU,
	## Troca de cena em andamento (tela de carregamento).
	LOADING,
	## Jogador no controle dentro de um mundo ou missão.
	GAMEPLAY,
	## Jogo pausado (árvore de cena pausada).
	PAUSED,
	## Mundo e entrada congelados sem abrir menu de pausa (embarque e roteiro).
	CINEMATIC,
}


## Nome legível do estado, para logs.
static func describe(state: Id) -> String:
	return str(Id.find_key(state))
