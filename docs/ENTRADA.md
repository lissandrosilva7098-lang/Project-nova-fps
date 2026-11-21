# Entrada unificada — toque, teclado/mouse e controle

Todos os dispositivos usam as **mesmas ações** do `InputMap` (`core/input/input_actions.gd`). O jogo nunca pergunta "qual dispositivo?" para agir: `Player`, `WeaponController` e a câmera leem ações. Quem conhece os dispositivos é o `InputService` (autoload), que só decide **qual esquema está em uso** (para a interface, o cursor e os controles virtuais).

## Mapeamento padrão

| Ação | Teclado e mouse | Controle (Xbox, PlayStation, genérico) | Toque |
|---|---|---|---|
| Mover | W A S D ou setas | Analógico esquerdo | Analógico virtual |
| Olhar | Mouse | Analógico direito | Arrastar a área direita |
| Pular | Espaço | A (✕) | Botão "Pular" |
| Correr | Shift | L3 (clique do analógico esquerdo) | Botão "Correr" ou empurrar o analógico até a borda |
| Atirar | Botão esquerdo | RT (gatilho direito) | Botão "Fogo" |
| Mirar | Botão direito | LT (gatilho esquerdo) | — (ainda não há botão) |
| Recarregar | R | X (▢) | Botão "Rec." |
| Interagir | E | Y (△) | — (sem interativos ainda) |
| Câmera 1ª/3ª pessoa | V | R3 (clique do analógico direito) | Botão "1ª/3ª" |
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
- **Controle**: mapeamento Android reforçado, layouts alternativos, RB/LB como reserva de atirar/mirar e **diagnóstico de entrada** (Opções → Depuração, ou F9).

## Fase 02.3 — cursor invisível e teste do controle por camadas

Detalhes em `docs/FASE02_3.md`.

- **Cursor**: no Android o modo CAPTURADO não troca o ícone do ponteiro. Em gameplay com mouse o ícone é uma imagem transparente (`MouseModeBackend.set_cursor_hidden`), então nada aparece mesmo se a captura não for concedida; menus e pausa devolvem o cursor.
- **Teste do controle** (F9 / Opções → Depuração): desenho do controle em tempo real (`ui/debug/gamepad_diagram.gd`), dispositivos vistos pelo próprio Android (`core/input/android_input_devices.gd`, via `JavaClassWrapper`) e veredito por camada: Android → Godot → foco/sistema → jogo.
- **Painel de desempenho**: F10 (desligado por padrão).
