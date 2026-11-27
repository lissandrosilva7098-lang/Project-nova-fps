# Hub — Bastião Órion (lobby 3D principal)

> Especificação viva. Estado real primeiro; plano depois. Atualize ao mudar o sistema. Estados: Planejado · Em desenvolvimento · Implementado · Testado (computador) · Pendente · Bloqueado.

## Estado: Testado (computador) — L1 (2026-11-27). Aparelho: pendente
Testes `tests/cases/test_fase3_lobby.gd` + fluxos atualizados (`test_fase3_title`, `test_zz_integration_flow`, `tests/smoke_gameplay_flow.gd`). Capturas reais (Vulkan Mobile/lavapipe): `docs/capturas/fase3/lobby_*.jpg`. Diversão, legibilidade e FPS só se confirmam no RedMagic.

## Fluxo (pedido do dono)
`boot` → tela de entrada (`ui/title/`) → **ENTRAR** → `GameManager.enter_lobby()` → tela de carregamento ("Chegando ao Bastião Órion...") → lobby `hub_orion` (`SceneIds.LOBBY`). O menu intermediário (`ui/main_menu/`) foi **excluído**; tudo o que ele oferecia está no lobby:

| Antes (menu) | Agora (lobby) |
|---|---|
| Continuar | automático: com save no slot 1, o ENTRAR carrega (`SaveManager.load_slot`) |
| Novo jogo | menu do lobby → Novo jogo, confirmação **dupla** (aviso "APAGA todo o progresso" → confirmação final; foco começa em Cancelar) |
| Assalto | NPC Estrategista Iara Vex ou botão ATIVIDADES → "Iniciar: Assalto: Núcleo de Zênite" (+ treino na Arena Zênite) |
| Configurações | menu do lobby → a mesma `ui/settings/settings_screen.tscn` |
| Sair | menu do lobby → Sair do jogo (confirmação; salva antes) |
| Informações/copiar diagnóstico | menu do lobby → Informações → "Copiar diagnóstico" |

**Save no ENTRAR** (`GameManager.prepare_lobby_save()` → `LobbyEntry`): `CONTINUED` (havia save e carregou), `FIRST_RUN` (sem save: cria o slot), `SAVE_UNREADABLE` (save ilegível: o arquivo fica INTACTO, o lobby abre sem slot ativo e avisa; nada é gravado por cima até o jogador escolher Novo jogo), `SAVE_UNAVAILABLE` (não conseguiu criar). Esse caminho nunca apaga nem sobrescreve save.

**Falha de carregamento**: o `SceneManager` recupera de forma síncrona — falha numa missão/mundo → lobby; falha no próprio lobby → tela de entrada com o aviso (`load_error`), e ENTRAR tenta de novo. Sem tela preta, sem carregamento infinito.

## Decisões
- **GameState do lobby = GAMEPLAY com combate desligado** (`Player.set_combat_enabled(false)`): reaproveita movimento, câmera TPS, interação, captura do mouse e controles de toque sem um estado novo espalhado pelo código. "Pausar" no lobby **abre o menu do lobby** (é o menu de pausa do hub); menu ou painel aberto = PAUSED (mouse solto, jogador parado; esfera, naves e partículas continuam por `process_mode` ALWAYS).
- **Voltar/Android back**: andando → abre o menu; com painel/confirmação/configurações → fecha só aquilo; com o menu → fecha o menu. O jogo **nunca fecha de surpresa** no lobby: sair é só por "Sair do jogo" com confirmação. Na tela de entrada, "voltar" continua fechando o jogo (como antes).
- **"Sair" da pausa de missões/mundos** → `GameManager.return_to_lobby()` (botão "Voltar ao Bastião Órion"). O assalto declara `return_scene_id = hub_orion`.
- **Câmera**: travada em 3ª pessoa no hub (`CameraRig.lock_perspective`, não grava nas configurações). Chegada com travelling (`HubArrival`, 5,2 s, pulável por toque/clique/tecla/botão/"voltar", mistura de 0,45 s até a câmera do jogador).
- **Protagonista**: o `player/player.tscn` de sempre (única referência ao `nova_protagonist.glb`); no hub ele anda com a arma baixada (as animações `idle`/`walk` do protagonista seguram o fuzil; esconder a arma deixaria as mãos vazias em pose de fuzil).
- **Interface**: `ui/lobby/` (código, sem `.tscn` complexo). Ponto de extensão dos painéis: `LobbyHud.open_panel(id, contexto)`, sinal `panel_requested`, `register_panel(id, cena)`; ids em `LobbyPanels` (`character`, `arsenal`, `inventory`, `abilities`, `map`, `activities`, `info`). Os painéis mínimos já mostram dados reais do `PlayerData`.

## Conteúdo da cena (`world/hub/hub_orion.tscn`, gerada por `tools/generate_hub.py` — não editar à mão)
- Praça circular (R = 20 m) com piso escuro **molhado** (`wet_floor.gdshader`: poças da `puddle_mask`, rugosidade baixa), escadaria até o terraço (y = 2,4) com a **esfera holográfica** (3 anéis girando, núcleo, partículas), **Farol de Órion** (torre central ao fundo, z = −92) com **feixe de luz** e anel elevado, prédios laterais com janelas acesas (shader), cidade em anel ao fundo (85–135 m), **planeta Velaris** grande no céu (`hub_sky.gdshader`: nebulosa + estrelas + planeta iluminado de lado com atmosfera; sem TIME = radiância calculada uma vez), naves em voo (3) e uma estacionada na plataforma de pouso, **estandartes** com o emblema ORIGINAL do NOVA (estrela de 4 pontas do logotipo + órbita + losango; `banner_cloth.gdshader` ondula), árvores de copa vermelha, pinheiros e floreiras, postes, terminais, posto do Intendente (balcão, prateleiras, caixas), guarda-corpos do mirante.
- Peças novas: `tools/blender/build_hub.py` → `assets/models/hub/*.obj` (~25 mil triângulos no total, 41 malhas). Reuso: `arch_pillar`, `crate_*` (arena), materiais `arch_*`, `arena_platform`, `nova_glow_amber` e texturas PBR da TPS Demo. Texturas próprias (≤ 1024 px): `tools/generate_hub_textures.py` → `assets/textures/hub/` (planeta, nebulosa, poças, estandarte).
- Iluminação por zonas: lua (única sombra, 2 divisões/50 m pelo `EnvironmentQualityAdapter`), 3 luzes pontuais sem sombra com máscara de zona (praça/Intendente quente, terraço/esfera fria, hangar branco-azulado) — **no máximo uma luz pontual por superfície**; reflexos = `ReflectionProbe` estática (atualiza uma vez) + rastros falsos no piso (`floor_glint.gdshader`, 17 quads). Sem SSR, sem luz volumétrica. `StaticMeshBatcher` une `Geometry` e `Decor`.
- Partículas: motes da esfera, poeira da praça, brasas do posto (`amount_ratio` 0,3/0,6/1,0 por preset).
- Orçamento medido (teste `test_lobby_mobile_budget`, computador): ~92 objetos de malha visíveis depois do `StaticMeshBatcher` e ~121 mil triângulos de cenário (sem o protagonista), 3 luzes pontuais, 1 sombra, texturas ≤ 1024 px. Limites do teste: 110 objetos, 160 mil triângulos, 4 luzes pontuais. FPS real: só no aparelho.

## NPCs (`NpcDefinition`, categoria `npc`, `resources/definitions/npcs/`)
| id | Nome | Função | Abre | Modelo (até haver modelos de NPC) |
|---|---|---|---|---|
| `strategist_iara` | Estrategista Iara Vex | Missões e Atividades | `activities` | projeção holográfica (`nova_protagonist.glb` com material holográfico) |
| `quartermaster_brann` | Intendente Brann-7 | Arsenal e Suprimentos | `arsenal` | `player_robot.glb` com material próprio dourado |
| `archivist_oren` | Arquivista Oren Sael | Habilidades e Registros | `abilities` | `player_robot.glb` com material próprio violeta |
`HubNpc` (Interactable `kind = npc`) emite `EventBus.interacted(npc_id, &"npc")`; o `LobbyHud` abre o painel da definição com a fala (`greeting`). Marcadores flutuantes (grupo `hub_marker`): nome, função e distância; o alvo em foco fica dourado. Lugares: "Farol de Órion" e "Plataforma de pouso" (`HubMarker`).

## Interface (`ui/lobby/`)
Perfil (emblema, nome, nível, barra de XP), missão principal (primeira missão registrada + "Fale com" o NPC de atividades), fragmentos iônicos (moeda real do `PlayerData`) e botão de menu no topo; barra inferior Personagem/Arsenal/Inventário/Habilidades/Mapa (atalhos U/B/I/K/M; J = Atividades) e ATIVIDADES à direita; aviso de interação; legenda da chegada. Tudo dentro de `SafeAreaContainer`. Toque: os controles do jogo sem os de combate (`TouchControls.set_suppressed_elements`). Controle: Start/voltar abre o menu, que lista todos os painéis com foco visível.

## Pendente / provisório
- Modelos próprios de NPC (pedir ao agente de arte); a Estrategista usa a silhueta do protagonista em holograma — quando o protagonista v3 chegar no mesmo caminho, ela herda a nova silhueta.
- Painéis completos (equipar/comparar, árvore de habilidades) — onda C (gameplay), pelo `register_panel`.
- Medir FPS/temperatura no RedMagic (F10); se precisar: LOD das fachadas, menos glints, sombra da lua só na praça.
- Áudio ambiente do hub (não incluído nesta tarefa).
