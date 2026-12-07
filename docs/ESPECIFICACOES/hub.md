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
- **Câmera**: primeira pessoa por padrão, com escolha persistente de terceira pessoa em **Configurações → Câmera → Perspectiva** (ou atalho T no teclado). A chegada usa sua câmera própria e devolve ao jogador a perspectiva escolhida ao terminar.
- **Protagonista**: o `player/player.tscn` de sempre (única referência ao `nova_protagonist.glb`); no hub ele anda com a arma baixada. Parado no hub, o repouso é **`idle_lobby`** (animação do v3): `HubWorld` chama `PlayerBodyAnimator.set_rest_animation(&"idle_lobby")` (cai para `idle` se o modelo não tiver a animação); fora do hub o repouso continua `idle`.
- **Interface**: `ui/lobby/` (código, sem `.tscn` complexo). Ponto de extensão dos painéis: `LobbyHud.open_panel(id, contexto)`, sinal `panel_requested`, `register_panel(id, cena)`; ids em `LobbyPanels` (`character`, `arsenal`, `inventory`, `abilities`, `map`, `activities`, `info`). Os painéis mínimos já mostram dados reais do `PlayerData`.

## Conteúdo da cena (`world/hub/hub_orion.tscn`, gerada por `tools/generate_hub.py` — não editar à mão)
Acabamento visual L2 (2026-11-27) em cima do layout do L1. Referências de atmosfera: `docs/referencias/imagens/ref5..7` (sem nomes/emblemas de terceiros).
- **Praça** circular (R = 20 m), piso escuro **molhado** (`wet_floor.gdshader`), escadaria até o terraço (y = 2,4) com a **esfera holográfica** (3 anéis, núcleo contido, partículas, zumbido 3D). Luminárias da praça **quentes** (dourado no piso molhado contra o azul da cidade).
- **Farol de Órion** (z = −92, 104 m): base escalonada com portais, núcleo octogonal em quatro tramos com sacadas e janelas em fita, **seis lâminas curvas** largas no chão que convergem no alto, coroa com lanterna, agulha; **dois anéis orbitando** (`hub_tower_halo`, giram em sentidos opostos); **feixe** em três cilindros aditivos (halo largo, feixe, núcleo intenso com "pacotes" subindo) + **clarão** na ponta (`flare.gdshader`, billboard).
- **Prédios laterais** em duas variantes alternadas (`hub_facade`, `hub_facade_b`) com recuo alternado: térreo em **arcada** com vitrines quentes (`hub_shopfront`), cantos chanfrados, lajes salientes por andar, aletas verticais, sacadas com guarda-corpo de vidro, janela em balanço, coroamento com equipamentos ou agulha. Vidro com **salas acesas por painel** (`glass_windows.gdshader`: UV em metros alinhado aos andares, persianas, luz de teto, vultos, reflexo do céu nas salas escuras). **Passarela curva** elevada entre os prédios do fundo (`hub_skybridge`).
- **Cidade**: 30 torres em quatro silhuetas (`octo`, `slab`, `needle`, `twin`) a 85–135 m com janelas em **fitas** (`city_windows`), e **duas camadas de cidade distante desenhadas no céu** (perfil em `city_profile.png`, janelas procedurais) — profundidade sem geometria e sem corte pela distância de desenho.
- **Céu** (`hub_sky.gdshader`, sem TIME = radiância uma vez): planeta **Velaris** atrás do Farol com a face visível em `planet_disc.png` (1024 px no disco inteiro — antes ~1/4 disso), levemente dessaturado, terminador quente, brilho do sol no oceano, luzes noturnas raras, **atmosfera em halo** (rim dentro e fora do disco); lua pequena; estrelas em duas grades (mais densas na faixa da galáxia); nebulosa.
- **Atmosfera**: névoa de profundidade + **névoa de altura** do `Environment` (cidade baixa numa bruma; nada de névoa volumétrica), glow com limiar 0,95, ambiente frio mais baixo (contraste azul-frio/dourado).
- **Vegetação**: árvores com tronco/seis galhos e copa em **cartões com alfa recortado** (`foliage_cards.png`, normais "esféricas" pela copa, vermelhas e uma verde); floreiras com tufos em cartões; pinheiros do terraço em cones (`foliage_solid`).
- **Vida**: 6 **figurantes** (`HubFigurant`, `hub_figurant.glb` = robô antigo do jogador unido em uma malha e simplificado para 3,2 mil triângulos, material próprio por figurante, some a 55 m): dois conversando no terraço, um vigiando o posto, um perto da nave, dois andando (vai-e-vem). **5 naves** em voo com rastro dos motores; uma estacionada.
- **Telas** do Intendente e dos terminais com shader de interface (`screen.gdshader`, brilho contido: não estouram no glow).
- **Som**: `HubAmbience` — laço 2D da cidade (drones, vento/tráfego, naves ao longe, sinos raros) e zumbido 3D da esfera, sintetizados por `tools/generate_hub_audio.py` (`assets/audio/ambience/`, barramento SFX).
- Peças: `tools/blender/build_hub.py` → `assets/models/hub/*.obj` (~30 mil triângulos, 58 malhas); figurante: `tools/blender/build_hub_figurant.py`. Texturas próprias (≤ 1024 px): `tools/generate_hub_textures.py`. Reuso: `arch_pillar`, `crate_*`, materiais `arch_*`, `arena_platform`, `nova_glow_amber` e texturas PBR da TPS Demo.
- **Iluminação por zonas**: lua (única sombra), 3 luzes pontuais sem sombra com máscara de zona — no máximo uma luz pontual por superfície; reflexos = `ReflectionProbe` estática + rastros falsos no piso (`floor_glint.gdshader`, unidos em lotes pelo `HubGlintBatcher`: a origem de cada quad vai em CUSTOM0). Sem SSR, sem luz volumétrica.
- **União de malhas**: `StaticMeshBatcher` (Geometry, Decor); `HubGlintBatcher` (rastros: 14 → 3 objetos); `HubMeshMerge` (nave = casco + luzes + rastro; anéis da torre = peça + luz).
- Partículas: motes da esfera, poeira da praça, brasas do posto (`amount_ratio` 0,3/0,6/1,0 por preset).

### Orçamento medido (computador, 2026-11-27; `tools/measure_hub.gd` e teste `test_lobby_mobile_budget`)
| Medida | L1 | L2 | Limite do teste |
|---|---|---|---|
| Objetos de malha visíveis (sem o protagonista, depois das uniões) | 92 | **101** | 110 |
| Triângulos do cenário (malhas inteiras, sem LOD) | 121 446 | **147 451** | 160 000 |
| Luzes pontuais / sombras | 3 / 1 | 3 / 1 | 4 / — |
| Draw calls no quadro "praça" (lavapipe, todas as passadas) | 270 | **295** | — |
| Primitivas no quadro "praça" (com o protagonista e sombras) | 276 mil | 307 mil | — |
Por grupo (L2): lotes do StaticMeshBatcher 39 objetos/67 mil tri; Animated 28/34 mil (6 figurantes × 3,2 mil, naves, anéis, feixe, estandartes, esfera); NPCs 22/35 mil (dois robôs de 10,7 mil + holograma do v3). Contagens valem; **tempo de quadro e temperatura só no aparelho** (F10). Medir: `VK_ICD_FILENAMES=/usr/share/vulkan/icd.d/lvp_icd.json xvfb-run -a -s "-screen 0 1280x720x24" godot --path . --rendering-method mobile --resolution 1280x720 --script res://tools/measure_hub.gd`.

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
- Modelos próprios de NPC e figurantes (pedir ao agente de arte); hoje: robô antigo tingido (Intendente, Arquivista, figurantes simplificados) e a Estrategista em holograma do protagonista v3.
- Painéis completos (equipar/comparar, árvore de habilidades) — onda C (gameplay), pelo `register_panel`.
- Medir FPS/temperatura no RedMagic (F10); se precisar: menos figurantes, desligar o halo do feixe/clarão no preset baixo, sombra da lua só na praça, `visibility_range` nas torres do fundo.
- Achar "bonito" e "vivo" só se confirma no aparelho; o volume da ambiência também (ajuste `ambience_db`/`sphere_db` na cena gerada).
- Ainda distante dos conceitos: naves com silhueta simples (peça antiga), Farol lido como cone de lâminas a 90 m, sem multidão (custo).
