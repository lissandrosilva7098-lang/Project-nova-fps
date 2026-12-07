# Entrada unificada — toque, teclado/mouse e controle

Todos os dispositivos usam as **mesmas ações** do `InputMap` (`core/input/input_actions.gd`). O jogo nunca pergunta "qual dispositivo?" para agir: `Player`, `WeaponController` e a câmera leem ações. Quem conhece os dispositivos é o `InputService` (autoload), que só decide **qual esquema está em uso** (para a interface, o cursor e os controles virtuais).

## Mapeamento padrão

| Ação | Teclado e mouse | Controle (Xbox, PlayStation, genérico) | Toque |
|---|---|---|---|
| Mover | W A S D ou setas | Analógico esquerdo | Analógico virtual |
| Olhar | Mouse | Analógico direito | Arrastar a área direita |
| Perspectiva (primeira/terceira pessoa) | T ou Configurações → Câmera | Configurações → Câmera | Configurações → Câmera |
| Pular | Espaço | A (✕) | Botão "Pular" |
| Correr | Shift | R3 (L3 de reserva) | Botão "Correr" ou empurrar o analógico até a borda |
| Atirar | Botão esquerdo | RT (gatilho direito) | Botão "Fogo" |
| Mirar | Botão direito | LT (gatilho esquerdo) | Botão "Mirar" |
| Recarregar | R | X (▢) | Botão "Rec." |
| Interagir | E | D-pad ↑ | Botão "Usar" (só aparece com um interativo por perto) |
| Trocar de arma | Roda do mouse; 1 e 2 escolhem o espaço | Y toca para alternar, segure para a pesada | Botão "Trocar" |
| Corpo a corpo | V | D-pad → | Botão "Golpe" |
| Habilidades 1 e 2 | Q e F | LB e D-pad ↓ | Botões violetas com recarga radial |
| Granada iônica | G | RB | Botão de granada com recarga |
| Aproximar/afastar câmera | Roda do mouse | — | — |
| Pausa | Esc ou P | Start | Botão de pausa |
| Opções | F1 | Select (Back) | Pausa → Opções |

Nenhum controle precisa de configuração manual: qualquer controle reconhecido pelo Godot (Bluetooth ou USB) usa o mapeamento padrão de botões do SDL. A tela de remapeamento é um trabalho futuro; as ações já são independentes de dispositivo, então ela só precisará trocar os eventos de cada ação.

## Causa do tiro contínuo (corrigida)

No Android, o Godot converte o **primeiro dedo** em um **clique esquerdo emulado do mouse** (`emulate_mouse_from_touch`, dispositivo `-1`). A ação `fire` estava ligada ao botão esquerdo do mouse **sem restrição de dispositivo**; então o dedo apoiado no analógico virtual "apertava" o gatilho. Como a Pulso Zéfiro era automática, ela disparava sem parar.

Correção em camadas:
1. `fire` e `aim` só respondem ao mouse **físico** (`DEVICE_ID_MOUSE`); o toque emulado nunca aciona ações do mouse nem gira a câmera.
2. O gatilho da arma é lido por **evento** (`_input`), então um toque mais curto que um tick de física ainda vale um disparo.
3. A Pulso Zéfiro é **semiautomática** (1 toque = 1 disparo, sem repetir ao segurar; 450 rpm de teto). Armas automáticas continuam possíveis por dados (`fire_mode = FULL_AUTO`).
4. Perder o foco, pausar, esconder os controles ou desconectar o controle **soltam todas as ações**.

## Perspectiva da câmera

Por padrão, o jogo abre em **primeira pessoa**. Em **Configurações → Câmera → Perspectiva**, selecione **Terceira pessoa** para jogar com a câmera atrás do personagem. O atalho **T** faz a mesma troca no teclado. A escolha é salva entre sessões; para voltar ao padrão, selecione **Primeira pessoa**.

## Teclado e mouse

- Em jogo, com teclado/mouse em uso, o cursor fica **capturado** e o mouse gira a câmera (sensibilidade e inversão vertical nas opções). Pausa, menus, toque, controle e perda de foco da janela **liberam** o cursor; ao voltar ao jogo ele é recapturado.
- Nos menus: setas/Tab movem o foco, Enter/Espaço confirmam, e o foco aparece com contorno branco. Cliques do mouse funcionam normalmente.
- No Android com mouse físico (modo desktop), a captura usa o ponteiro do sistema. **Só um teste no aparelho confirma** a captura real e o comportamento da janela.

## Controle

- Detectado antes ou durante o jogo; conectar/desconectar a quente não congela nada. Ao desconectar, as ações presas são soltas e o esquema volta ao anterior.
- Zona morta configurável (Opções → Controles), sensibilidade de olhar, vibração ligável (tiro e dano).
- Navegação de menus pelo D-pad e analógico esquerdo; A confirma, B volta.

## Esquema em uso e controles virtuais

O `InputService.current_scheme` segue o **último dispositivo usado** (`TOUCH`, `KEYBOARD_MOUSE`, `GAMEPAD`) e emite `scheme_changed`. Os controles virtuais aparecem só com o esquema de toque (ou na opção "Sempre visíveis"). Ter um controle conectado **não bloqueia** o toque: tocar na tela volta ao esquema de toque.

## Testes

`tests/cases/test_input_fire.gd`, `test_input_keyboard_mouse.gd`, `test_input_gamepad.gd`. Todos usam **eventos simulados**: provam a lógica, **não** que um controle ou mouse físico específico funciona. Isso exige teste no aparelho.

## Fase 02.2 — o que o Android faz antes do jogo

Detalhes e provas em `docs/FASE02_2.md`. Resumo operacional:

- **Captura do cursor**: o Godot/Android pode descartar o pedido de captura sem avisar; o `InputService` repete o pedido, nunca alterna a captura com botão do mouse pressionado e confere se a posição dos eventos realmente parou.
- **Clique direito = "voltar" no Android**: o pedido é ignorado em gameplay com teclado e mouse (Esc/P pausam).
- **Mira**: modo "Segurar" (padrão) ou "Alternar" (Opções → Controles).
- **Controle**: mapeamento Android reforçado, layouts alternativos, RT para atirar, RB exclusivamente para granada, LB como reserva de mira e **diagnóstico de entrada** (Opções → Depuração, ou F9).

## Fase 02.3 — cursor invisível e teste do controle por camadas

Detalhes em `docs/FASE02_3.md`.

- **Cursor**: no Android o modo CAPTURADO não troca o ícone do ponteiro. Em gameplay com mouse o ícone é uma imagem transparente (`MouseModeBackend.set_cursor_hidden`), então nada aparece mesmo se a captura não for concedida; menus e pausa devolvem o cursor.
- **Teste do controle** (F9 / Opções → Depuração): desenho do controle em tempo real (`ui/debug/gamepad_diagram.gd`), dispositivos vistos pelo próprio Android (`core/input/android_input_devices.gd`, via `JavaClassWrapper`) e veredito por camada: Android → Godot → foco/sistema → jogo.
- **Painel de desempenho**: F10 (desligado por padrão).

## Fase 02.4 — captura REAL do mouse e controle da camada Android até as ações

Sintoma no RedMagic 11 Pro Plus (monitor externo, mouse físico): cursor visível acompanhando o mouse, câmera girando junto e **parando quando o ponteiro chega à borda**. Isso só acontece quando o Android **não** está com a captura do ponteiro: o jogo recebe posições absolutas.

### Causas encontradas no código (Godot 4.7-stable e Android 16 / LineageOS 23)

| Onde | O que o código faz | Consequência |
|---|---|---|
| `platform/android/display_server_android.cpp:886-905` (`_mouse_update_mode`, `mouse_get_mode`) | chama `requestPointerCapture()` e grava `mouse_mode = CAPTURED` na hora; `mouse_get_mode` devolve esse valor | `Input.mouse_mode == CAPTURED` **não prova** que o Android concedeu. O "motor confirma" das fases anteriores era só o pedido |
| `display_server_android.cpp:897-899` (`mouse_set_mode`) | ignora um pedido igual ao último | depois de uma perda, ninguém pede de novo (a não ser que o jogo alterne o modo) |
| `display_server_android.cpp:873-875` + `GodotInputHandler.java:197-200` | não faz nada se o último contato não foi mouse (`lastSeenToolType`) | tocar na tela do celular anula o pedido em silêncio |
| `GodotVulkanRenderView.java:159-171` | `requestPointerCapture()` avisa o próprio motor "capturado" (`onPointerCaptureChange(true)`) antes de o Android responder; a perda real (`onPointerCaptureChange(false)`, linha 174) só chega ao manipulador Java, nunca ao GDScript | o jogo não sabia quando perdia a captura |
| Android `InputDispatcher.cpp:6410-6414` (`requestPointerCapture`) | ignora o pedido se a janela **não tem o foco no monitor com foco** ("window does not have focus") | com dois monitores, o pedido feito enquanto o foco está no outro monitor é descartado |
| `InputDispatcher.cpp:5729-5731` e `7055` | solta a captura **sozinho** quando o monitor com foco muda ou a janela perde o foco | tocar no celular, abrir a barra, um aviso do Game Space ou clicar no outro monitor derruba a captura; o app precisa pedir de novo |
| `InputDispatcher.cpp:6416-6421` | ignora pedido "já pedido" | pedidos repetidos sem soltar não fazem mal (e não soltam botões) |
| `InputDispatcher.cpp:6424-6428` | recusa a captura em monitor marcado como "não elegível" | possível em monitores virtuais (ex.: apps de área de trabalho que criam monitor virtual). **Não confirmado** para o RedMagic |
| `android_input_handler.cpp:315` (HOVER_MOVE) e `357` | sem captura, `relative = posição − posição anterior` | o giro para na borda (a posição não passa da borda) |
| `android_input_handler.cpp:349-353` | com captura (`SOURCE_MOUSE_RELATIVE`), `relative = getX/getY` e a posição fica parada | dá para saber pela posição se o evento veio capturado (contador "relativo × absoluto" do F9) |
| `GodotInputHandler.java:612-638` | lê só `getX/getY`; nunca lê `AXIS_RELATIVE_X/Y` | o relativo bruto que o Android manda **mesmo sem captura** (`CursorInputMapper.cpp:295`, `PointerChoreographer.cpp:252`) é jogado fora pelo motor |
| Android `ViewRootImpl.java:8200` + `ViewGroup.java:2036` | eventos capturados vão para a **view com foco** | se o foco estiver no `GodotEditText` (campo de texto do motor), eventos capturados se perdem; por isso a ponte pede foco para a view do jogo |
| `display_server_android.cpp:938-950` | o ícone do cursor só é trocado nos modos VISÍVEL/CONFINADO | no modo CAPTURADO sem captura real, o ícone fica o que estava; por isso a ponte aplica `TYPE_NULL` direto na view |

Thread: `View.requestPointerCapture` → `ViewRootImpl.requestPointerCapture` (`ViewRootImpl.java:6387`) é só uma chamada de binder (não exige a thread de interface); `requestFocus` exige. A ponte faz os dois na thread de interface (`Activity.runOnUiThread`).

### O que foi feito (sem build Gradle)

`core/input/android_input_bridge.gd` (`AndroidInputBridge`), via plugin embutido `AndroidRuntime` (`Godot.kt:252` o registra sempre) e `JavaClassWrapper`:
- acha a view do jogo: `getActivity().getGodot().getRenderView().getView()`;
- lê o estado **real** a cada 0,2 s: `hasPointerCapture()`, `hasWindowFocus()`, `isFocused()`; uma transição sim→não é uma **perda detectada**;
- sem captura real no gameplay: pede **foco + captura** na thread de interface (0,4 s nas 10 primeiras tentativas do episódio, depois 1,5 s), **sem** soltar a captura antes (não derruba botões do mouse); nunca com botão do mouse pressionado; ao recuperar o foco da janela, pede na hora;
- ícone nulo do sistema (`GodotRenderView.setPointerIcon(0)` → `PointerIcon.TYPE_NULL`) no gameplay, seta normal nos menus — além do cursor transparente da Fase 02.3;
- **escuta bruta (experimental, desligada por padrão; botão no F9)**: ouvintes `View.OnGenericMotionListener` e `View.OnKeyListener` criados com `JavaClassWrapper.create_sam_callback`. Eles rodam antes do motor e devolvem `false` (o motor recebe tudo como antes). Com ela:
  - o giro usa `AXIS_RELATIVE_X/Y` quando não há captura: **continua girando com o ponteiro na borda** (sem contagem dupla com o relativo do motor);
  - o F9 mostra teclas e eixos exatamente como o Android entrega (código `KEYCODE_*`, fonte, dispositivo);
  - teclas de controle que o motor descarta viram botões de controle (ver "Controle").

`InputService`: "captura confirmada" passa a ser o estado real da view no Android; no desktop continua `MOUSE_MODE_CAPTURED` como antes. Mantidos: cursor transparente, "voltar" do clique direito ignorado, mira Segurar/Alternar, tentativas, diagnóstico.

### Controle (Machenike G5 Pro e padrões Xbox/Android)

Código do Godot 4.7 que decide se um botão chega:
- registro: só dispositivos com fonte `GAMEPAD` ou `JOYSTICK` (`GodotInputHandler.java:385-388`), na inicialização (`initInputDevices`) e quando conectados; o sinal `joy_connection_changed` é emitido (adiado) também para os já conectados (`input.cpp:750`);
- teclas de fonte de jogo (`isKeyEventGameDevice`, linhas 189-195; teclado+DPAD puro não conta) de um dispositivo **não registrado** são **descartadas em silêncio** (`onKeyDown`, linhas 236-244: devolve `true` sem entregar). Ex.: eventos injetados por app de mapeamento com outro `deviceId`;
- teclas de fonte de **teclado** viram `InputEventKey`; `KEYCODE_BUTTON_*` não estão na tabela (`android_keys_utils.h`) e viram `KEY_UNKNOWN` — a identidade do botão se perde no motor; D-pad vira setas e o centro vira Enter (`android_keys_utils.h:59-63`);
- eixos numerados pela ordem crescente dos ids do Android, sem HAT (`GodotInputHandler.java:407-426`); HAT vira D-pad (`joyhat`);
- GUID no Android = nome do controle em hexadecimal (`java_godot_lib_jni.cpp:452` passa só o nome; `input.cpp:703-708`); sem nome conhecido, vale o "Default Android Gamepad" (`godotcontrollerdb.txt:13`), que descarta L2/R2 digitais (b15/b16).

O que o jogo faz agora:
- **Tabela única de botões/eixos:** `core/input/gamepad_mapping.gd` (`ACTION_BUTTONS`, `ACTION_AXES`, `UI_BUTTONS`), lida por `InputActions`. A tabela no início deste documento reúne os comandos atuais; no controle, a perspectiva muda por **Configurações → Câmera**, não pelo analógico pressionado.
- **mapeamento automático pelos eixos do Android** (layout "Automático"): para controle desconhecido, monta o mapeamento a partir dos eixos que o próprio Android informa — gatilhos em `LTRIGGER/RTRIGGER`, senão `BRAKE/GAS`, senão `RX/RY` (DInput); HAT fora da numeração. Layouts manuais continuam nas opções (o caso "analógico direito em RX/RY com gatilhos em Z/RZ" não é distinguível só pelos eixos);
- **escuta bruta**: `KEYCODE_BUTTON_*` que viraram `KEY_UNKNOWN`, e teclas de jogo descartadas por dispositivo não registrado, são convertidas em botões de controle (L2/R2 viram gatilho). O que o motor já entrega não é duplicado;
- **diagnóstico (F9, Opções → Depuração, ou Select + Start segurados 1 s)**: controles com GUID, `is_joy_known`, mapeamento instalado pelo NOVA, vendor/product e fontes do Android; registro rolante de todos os eventos (botões, eixos, teclas, mouse, toques) e do Android bruto; desenho do controle; ações ativas; veredito por camada (novo: "o Android entrega, o motor descarta"). Botões do painel funcionam por toque, mouse e controle.

### Limitações (com transparência)

- **Só o aparelho confirma** se a captura passa a ser concedida e mantida. Se o Android recusar sempre (monitor "não elegível" ou foco preso no outro monitor), a ponte não tem como forçar: o F9 mostrará `hasPointerCapture=NÃO` com `janela com foco`. A alternativa sem Gradle é a **escuta bruta** (giro contínuo pelo `AXIS_RELATIVE_X/Y`, cursor invisível pelo `TYPE_NULL`), mas o ponteiro invisível ainda pode sair para o outro monitor (Android 16 move o cursor entre monitores ligados) e cliques fora da janela não chegam.
- A escuta bruta roda GDScript na thread de interface do Android. Foi escrita para nunca falhar (sempre devolve `false`, protege dados com `Mutex`, pré-carrega as classes Java), mas **não foi executada num Android real**; por isso fica desligada por padrão e é ligada por sessão no F9.
- Botões convertidos em toques por app de mapeamento (Game Space/Machenike) não chegam como teclas: nada a fazer no jogo; o F9 mostra toques chegando.
- Solução definitiva, se necessária: **plugin Android próprio (build Gradle)** que trate `onCapturedPointerEvent`, `onPointerCaptureChange`, `onWindowFocusChanged` e as teclas na fonte. É mudança de pipeline — só proposta, depende de aprovação do dono.

Testes: `tests/cases/test_fase02_4_input.gd` (simulação com uma ponte falsa que concede, nega e solta a captura, e entrega teclas como o Android). Provam a lógica, **não** o aparelho.

### O que testar no aparelho

1. Mouse no gameplay: cursor invisível; girar além da borda; abrir F9 e anotar `hasPointerCapture`, `janela com foco`, `view com foco`, `perdas detectadas`, "fonte dos movimentos" (relativo × absoluto) e "travou na borda".
2. Se `hasPointerCapture=NÃO`: ligar "Escuta bruta Android" no F9 e ver se o giro passa a ser contínuo ("relativo bruto usado" subindo).
3. Pausa/menus: cursor normal; voltar ao jogo: some de novo. Tocar na tela do celular e voltar ao mouse: a captura volta sozinha?
4. Controle: abrir F9 (Select + Start), ligar a escuta bruta, apertar cada botão e anotar o veredito e as linhas "Android tecla …".

## Fase 3 — HUD mobile, troca de arma, corpo a corpo e interação

- **Novas ações** (`InputActions`): `weapon_swap` (roda para cima/baixo, D-pad ↑ — nos menus o D-pad ↑ continua `ui_up` —, botão de toque), `weapon_slot_1`/`weapon_slot_2` (teclas 1/2: escolhem o espaço direto, mais natural que "alternar" no teclado), `melee` (V; toque "Golpe"; sem botão de controle até a onda B, porque B é "voltar" e LB/RB são habilidades). **A versão atual usa T para alternar a câmera, sem conflitar com V (corpo a corpo) ou C (agachar).** A roda também segue ligada a `camera_zoom_*`, ações reservadas que nada usa hoje.
- **Troca de arma** (`WeaponController.set_loadout/cycle_weapon/switch_to_slot`): loadout do autoload `PlayerData` (`get_weapon_loadout()`, sem a glaive) quando existir, senão `nemesis_vortex` + `zephyr_pulse`. A arma desce (0,2 s), troca o modelo (`weapon_equipped` → som `equip`, `EventBus.weapon_switched(id, espaço)`), a nova sobe (0,3 s); não se atira nem recarrega no meio. Munição de cada arma guardada; reaparecer enche todas.
- **Interação** (`PlayerInteraction`): a cada 0,1 s, o nó do grupo `interactable` mais próximo a até 2,6 m e num cone de ~66° à frente, que aceite `can_interact(jogador)`; `interact` chama `interact(jogador)` (o interativo emite `EventBus.interacted`). O HUD mostra o aviso com a tecla do esquema (E / Y / TOQUE) e o toque mostra o botão "Usar".
- **Toque**: analógico flutuante (a `TouchMoveZone`, 40% esquerdos da tela abaixo de 30% da altura, repassa os toques; a base nasce sob o polegar; até a borda corre), área de olhar à direita, cluster de combate à direita, tiro também à esquerda (opção), correr, pausa e câmera no canto inferior esquerdo. Opções novas (`controls/touch_scale_move`, `controls/touch_scale_combat`, `controls/touch_left_fire`): cada lado escala em torno do próprio canto (sem sobreposição) e é limitado a um "tamanho seguro" que nunca invade a área central nem passa da fração da tela reservada ao grupo. Edição livre do layout (arrastar e salvar) **não** foi feita: `apply_layout()` já aceita o formato.
- **Só o aparelho confirma**: conforto/alcance do polegar no RedMagic, toques reais multitoque, roda do mouse e D-pad do G5 Pro (o D-pad pode chegar como setas do teclado se o Android o entregar como teclado — nesse caso ↑ anda para a frente em vez de trocar), mouse capturado.
- Testes: `tests/cases/test_fase3_hud.gd`.

## Fase 3 (L1) — lobby "Bastião Órion"
- **Andar, câmera, pular, correr, interagir**: as mesmas ações do jogo. Disparo, mira, recarga, troca de arma, golpe, habilidades e troca de câmera ficam desligados (o lobby é sempre 3ª pessoa).
- **Toque**: analógico, olhar, pular, correr, pausa (abre o menu do lobby) e "Usar" perto de NPCs; os botões de combate somem (`TouchControls.set_suppressed_elements`). A barra inferior (Personagem, Arsenal, Inventário, Habilidades, Mapa), ATIVIDADES e o botão de menu respondem ao toque.
- **Teclado/mouse**: Esc/P = menu do lobby; E = falar; atalhos U (Personagem), B (Arsenal), I (Inventário), K (Habilidades), M (Mapa), J (Atividades); F1 = menu já nas configurações. O mouse fica capturado andando e solto com menu/painel aberto.
- **Controle**: Start ou B/voltar = menu do lobby, que lista todos os painéis e Configurações com foco visível (D-pad/analógico navegam, A confirma, B volta). Botão de interação = o do jogo.
- **Voltar (Android)**: andando abre o menu; com painel/confirmação/configurações aberto fecha só aquilo; com o menu aberto fecha o menu. O lobby nunca fecha o jogo de surpresa (sair = "Sair do jogo", com confirmação). Na tela de entrada, voltar fecha o jogo (como antes).
- **Chegada**: o travelling de câmera é pulado por qualquer toque, clique, tecla, botão do controle ou voltar.
