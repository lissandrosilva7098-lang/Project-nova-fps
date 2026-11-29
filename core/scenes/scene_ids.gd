class_name SceneIds
extends RefCounted
## Ids de cena que o código precisa conhecer.
##
## Cada id corresponde a uma `SceneDefinition` em
## `res://resources/definitions/scenes/`.
##
## Fluxo (Fase 3, pedido do dono): boot -> `TITLE` -> ENTRAR -> `LOBBY`.
## O menu intermediário (Continuar/Novo jogo/Configurações/Assalto) foi
## removido: tudo o que ele oferecia vive no lobby (ver docs/ESPECIFICACOES/hub.md).

## Tela de entrada animada (`ui/title/`).
const TITLE := &"title_screen"
## Lobby 3D principal, o hub "Bastião Órion" (`world/hub/`). Contrato da Fase 3: `hub_orion`.
const LOBBY := &"hub_orion"
## Assalto oferecido no lobby (NPC de missões e ATIVIDADES).
const ASSAULT := &"assault_zenith_core"
## Campo de testes de combate (Arena Zênite), oferecido como treino nas ATIVIDADES.
const DEFAULT_WORLD := &"nova_arena"
