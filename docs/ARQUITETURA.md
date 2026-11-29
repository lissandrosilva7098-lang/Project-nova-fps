# Arquitetura — Projeto Nova (Fase 01)

## Princípios
- **Modular:** cada módulo tem a sua pasta e não conhece os detalhes dos outros.
- **Orientado a dados:** armas, poderes, inimigos, cenas, presets e perfis de câmera são arquivos `.tres` (`GameDefinition`). Conteúdo novo = arquivo novo.
- **Desacoplado:** módulos conversam por sinais no `EventBus` e por serviços (autoloads), nunca por caminhos de nó.
- **Android primeiro:** controles de toque, interface adaptável, presets gráficos, renderizador Mobile (Vulkan) com alternativa OpenGL.
- **Sem scripts gigantes:** cada script tem uma responsabilidade.

## Mapa de pastas
| Pasta | Conteúdo | Estado na Fase 01 |
|---|---|---|
| `core/` | logging, eventos, dados, plataforma, física, fluxo do jogo, entrada, cenas, configurações, boot | implementado |
| `save_system/` | gerenciador de saves, E/S de arquivo, migrações, seções | implementado |
| `audio/` | barramentos, `AudioManager`, sons de UI sintetizados | implementado |
| `ui/` | tema, componentes, tela de entrada, interface do lobby (`ui/lobby/`), pausa, configurações, carregamento, HUD de toque | implementado (o menu principal intermediário foi removido na Fase 3/L1) |
| `player/` | personagem de validação (cápsula) | base mínima |
| `camera/` | `CameraRig` (1ª/3ª pessoa) e `CameraProfile` (dados) | base mínima |
| `world/` | `WorldRoot`, `SpawnPoint`, adaptador de qualidade, sandbox | base mínima |
| `resources/definitions/` | definições `.tres` por categoria | cenas, presets, perfis de câmera |
| `combat/ weapons/ abilities/ enemies/ missions/ inventory/ equipment/ progression/` | módulos futuros | pastas reservadas (`.gitkeep`) |
| `assets/` | modelos, texturas, materiais, shaders, áudio, fontes, UI, VFX | pastas reservadas |
| `tools/` | validador estático | implementado |
| `docs/` | documentação | implementado |

## Serviços globais (autoloads, em ordem)
1. `EventBus` — sinais globais: estado do jogo, troca de cena, jogador criado/removido, perspectiva da câmera.
2. `DataRegistry` — indexa todas as `GameDefinition` de `res://resources/definitions/` por categoria e `id`.
3. `GameSettings` — configurações persistidas em `user://settings.cfg`; presets gráficos.
4. `SaveManager` — 3 slots em `user://saves/`, seções de save, checksum, escrita atômica com backup.
5. `InputService` — esquema ativo (toque, teclado e mouse, controle), olhar acumulado, visibilidade dos controles de toque, captura do mouse.
6. `AudioManager` — barramentos Music/SFX/Voice/UI, volumes das configurações, players em pool.
7. `SceneManager` — troca de cena por `id` com carregamento em segundo plano.
8. `GameManager` — estados (BOOT, MAIN_MENU = telas fora do mundo, LOADING, GAMEPLAY, PAUSED), entrada no lobby (`enter_lobby`: continuar automático ou primeira inicialização), novo jogo, voltar ao lobby/entrada, pausa, botão voltar, ciclo de vida do app.
9. `LoadingScreen` — transição e progresso.
10. `PerformanceOverlay` — FPS, draw calls, memória (ligado por Configurações > Depuração).

## Fluxos principais
**Inicialização (Fase 3/L1):** `boot.tscn` confere o mínimo (lobby registrado, presets) → tela de entrada (`title_screen`) → **ENTRAR** → `GameManager.enter_lobby()` → lobby 3D `hub_orion` ("Bastião Órion"). Não há menu intermediário: Continuar é automático (save do slot 1 carregado; sem save, slot criado; save ilegível preservado e lobby sem slot ativo), e Novo jogo/Configurações/Informações/Sair ficam no menu do lobby; o Assalto, nas Atividades/NPC. Detalhes: `docs/ESPECIFICACOES/hub.md`.

**Lobby:** mundo (`SceneDefinition.Kind.WORLD`) em GAMEPLAY com o combate desligado (`Player.set_combat_enabled(false)`, câmera travada em 3ª pessoa). Pausar/voltar abre o menu do lobby (`ui/lobby/lobby_menu.gd`); painéis abrem por `LobbyHud.open_panel(id)` e pausam o jogo. "Sair" da pausa de missões/mundos volta ao lobby (`GameManager.return_to_lobby()`). Falha ao carregar uma cena → o `SceneManager` volta ao lobby; falha no lobby → tela de entrada com aviso.

**Trocar de cena:** `SceneManager.change_scene(id, params)` → `LoadingScreen` cobre a tela → carrega em thread → instancia → `scene_change_finished` → `GameManager` define o estado e salva.

**Mundo jogável:** `WorldRoot` cria o jogador no `SpawnPoint` (parâmetro `spawn_id` ou ponto padrão) e emite `player_spawned`. O HUD (`ui/hud/game_hud.tscn`) traz controles de toque e menu de pausa.

**Configurações:** declaradas uma vez em `SettingsSchema`; a tela gera as abas sozinha. Mudou o preset → preenche as chaves; mexeu em uma chave → vira "Personalizado". `GraphicsSettingsApplier` aplica o que é global; `EnvironmentQualityAdapter` aplica o que é da cena.

**Save:** `SaveSection` é o contrato; cada módulo futuro cria a sua seção. Saves guardam ids, nunca caminhos.

## Câmera (primeira e terceira pessoa)
`CameraRig` = `Pivot` > `SpringArm3D` > `Camera3D`. Dois `CameraProfile` (`first_person`, `third_person`) definem deslocamento, distância e limites. Alternar perspectiva (tecla V, botão de toque ou configuração) interpola entre os perfis sem reiniciar a cena e emite `camera_perspective_changed`. A distância e o campo de visão vêm das configurações. Mira, ombro e recuo entram como novos perfis/componentes.

## Entrada
Ações registradas em código (`InputActions`). Teclado, mouse e controle usam o `InputMap`; o toque (`ui/hud/touch/`) emite as mesmas ações via `InputEventAction`. O restante do jogo nunca pergunta "qual dispositivo".

## Camadas
Física 3D: world, player, enemies, projectiles, interactables, triggers, pickups, camera_blockers (constantes em `PhysicsLayers`). Render 3D: world, characters, first_person_viewmodel, vfx.

## Fase 02 — módulos de gameplay
| Módulo | Classes | Papel |
|---|---|---|
| `combat/` | `HealthComponent`, `DamageInfo` | Vida e dano genéricos. Quem causa dano procura o alvo com `HealthComponent.find_on(no)`, sem conhecer o tipo dele |
| `player/` | `Player`, `PlayerLocomotion` | Movimento, vida, morte, reaparecimento; estado de locomoção emitido por sinal (ponto de ligação para animações futuras) |
| `camera/` | `CameraRig`, `CameraProfile` | Agora também oferece o `ViewSocket` (encaixe de armas que acompanha a inclinação) e `get_pivot_distance()` |
| `weapons/` | `WeaponDefinition`, `WeaponController`, `ShotEffects` | Dados da arma, gatilho/cadência/munição/recarga/hitscan, efeitos com pool |
| `enemies/` | `EnemyDefinition`, `Enemy`, `EnemySpawner` | Dados do inimigo, estados e percepção, ponto de surgimento com reaparecimento |
| `ui/hud/` | `GameplayHud`, `Crosshair` | Interface de jogo; não conhece o mundo, escuta o `EventBus` e os componentes do jogador |
| `world/arena/` | `nova_arena.tscn` | Arena Zênite, gerada por `tools/generate_arena.py` |
| `tests/` | `TestCase`, `test_runner.gd` | Executor e casos de teste de comportamento |

Eventos novos no `EventBus`: `player_died`, `player_respawned`, `enemy_killed(enemy_id)`, `target_hit(target, damage, killed)`. Ações novas: `fire` e `reload`. Categorias de dados novas: `weapon` e `enemy`.

Camadas físicas usadas pelo combate: o raio de disparo enxerga `world` e `enemies`; o inimigo colide com `world` e `player`; o jogador colide só com `world`.

## Fase 02.1 — entrada, áudio e desempenho

- **Entrada unificada**: `InputActions` registra as ações e seus eventos por dispositivo (mouse físico, teclado, controle); `InputService` detecta o esquema em uso (`TOUCH`, `KEYBOARD_MOUSE`, `GAMEPAD`), captura o cursor, trata foco da janela e conexão de controles. Detalhes e mapeamento em `docs/ENTRADA.md`.
- **Áudio**: `AudioCueLibrary` (catálogo) → `AudioManager.play_cue(id, posição?)` (variações, intervalo mínimo, limite de vozes, pool 2D e 3D no barramento SFX). `CombatAudio` (filho do `Player`) liga arma e vida aos cues; `ViewmodelFeedback` anima o modelo da arma. Sons originais em `assets/audio/sfx/`, gerados por `tools/generate_audio.py`.
- **Desempenho**: `FramePacing` (cálculo do teto de FPS), painel de desempenho com diagnóstico, `StaticMeshBatcher` (une malhas estáticas da arena em tempo de execução), margem/tamanho da interface (`SafeAreaContainer`, `GraphicsSettingsApplier`). Ver `docs/DESEMPENHO_E_FPS.md`.

## Fase 02.2 — entrada física e visual

- **Entrada**: `MouseModeBackend` (ponte do modo do mouse, testável), `GamepadMapping` (mapeamento Android e layouts), `InputDiagnostics` (autoload opcional com eventos brutos e relatório), captura com nova tentativa no `InputService`.
- **Visual**: `tools/generate_visuals.py` gera texturas PBR (`assets/textures/pbr`), materiais (`assets/materials`) e malhas `.obj` (`assets/models`); `tools/generate_arena.py` monta a arena com eles; `ViewmodelFeedback`, `ShotEffects` (faíscas) e o `StaticMeshBatcher` (agrupa pelo material efetivo) completam o conjunto.
