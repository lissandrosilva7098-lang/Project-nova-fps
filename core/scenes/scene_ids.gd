class_name SceneIds
extends RefCounted
## Ids de cena que o código precisa conhecer.
##
## Cada id corresponde a uma `SceneDefinition` em
## `res://resources/definitions/scenes/`. Para trocar o mundo inicial do jogo
## basta alterar `DEFAULT_WORLD` (e garantir que a definição exista).

const MAIN_MENU := &"main_menu"
## Mundo carregado em "Novo jogo". Na Fase 02 é a Arena Zênite; o sandbox
## técnico da Fase 01 (`foundation_sandbox`) continua disponível como cena.
const DEFAULT_WORLD := &"nova_arena"
