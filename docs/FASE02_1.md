# Fase 02.1 — correções do teste físico e suporte a teclado, mouse e controle

Origem: o teste do APK da Fase 02 no RedMagic 11 Pro Plus (também com monitor externo 1920×1080) mostrou tiro contínuo, FPS preso em 60, HUD atrás da barra de tarefas do monitor, painel de desempenho sobre o analógico e nenhum áudio.

## Plano técnico (resumo)

1. **Auditoria**: a ação `fire` aceitava o clique esquerdo emulado do toque (causa do tiro contínuo); `InputService` tratava só toque e teclado simples; o limite de 60 FPS vinha do preset; sem áudio de combate; painel de desempenho fixo embaixo à esquerda.
2. **Entrada** (`docs/ENTRADA.md`): ações por dispositivo, gatilho por evento, arma semiautomática, teclado/mouse completos, controle completo.
3. **Monitor e FPS** (`docs/DESEMPENHO_E_FPS.md`): margem e tamanho da interface configuráveis, folga de barra de tarefas, painel de diagnóstico, `swappy_mode=0`.
4. **Áudio**: catálogo de cues (`audio/audio_cue_library.gd`), `AudioManager.play_cue`, 14 efeitos originais gerados por `tools/generate_audio.py`.
5. **Otimização e acabamento**: união de malhas estáticas, atlas de sombras, efeitos ociosos; recuo e recarga no modelo da arma; rótulos do toque; vibração.
6. **Testes e entrega**: novos testes de CI, APK direto, ZIP do APK com instruções e ZIP do projeto completo.

## O que foi feito (e como está provado)

| Item | Implementado | Provado em CI (Godot 4.7, headless) | Precisa de teste físico |
|---|---|---|---|
| Tiro contínuo | Sim | Toque rápido/longo, soltar e apertar, cadência, multitoque, toque emulado nunca atira | Confirmar no celular que o dedo no analógico não atira |
| Teclado completo | Sim | Todas as teclas, movimento, correr, pular, V, menus por teclado | Teclado físico no Android (modo desktop) |
| Mouse e cursor | Sim | Clique, mira, roda, olhar, sensibilidade, inversão, decisão de captura, perda/ganho de foco | **Captura real do cursor** e comportamento da janela (CI não tem cursor) |
| Controle | Sim | Botões, analógicos, gatilhos analógicos, zona morta, hot-plug simulado, troca de esquema, D-pad nos menus | **Controle Bluetooth/USB real** (CI só simula eventos) e vibração |
| Monitor externo | Sim | HUD dentro da tela e sem sobreposição em 5 proporções, margens, escala da interface | Aparência no monitor real e na barra de tarefas |
| Limite de FPS | Sim | Lógica de teto, aplicação ao motor, opções | **FPS real** e taxa do monitor |
| Áudio | Sim | Catálogo, reprodução, intervalo mínimo, vozes, 3D, barramentos separados, ligação ao combate | **Som no alto-falante**: volume, cortes, atrasos |
| Otimização | Sim | Geometria idêntica, colisões, sem alocação, atlas | Ganho real de FPS/VRAM |
| Acabamento | Sim | Recuo/recarga, rótulos, silhueta | Leitura visual no aparelho |

## Fora do escopo (conforme pedido)

Fase 03, campanha, multiplayer, grande progressão, reformulação gráfica completa. A diretriz visual e a autorização de recursos gratuitos foram registradas em `docs/DIRETRIZES_PERMANENTES.md` (seção 4).
