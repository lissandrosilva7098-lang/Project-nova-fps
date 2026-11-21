# Fase 02.3 — cenário real, cursor, controle e DeskPad

Ponto de partida: commit `31eef77` (Fase 02.2). Teste físico no RedMagic 11 Pro Plus com monitor externo mostrou: arena toda branca, personagem pobre em FPS/TPS, cursor do mouse aparecendo ao mover, Machenike G5 Pro sem nenhum botão funcionando, DeskPad sem listar o NOVA e o painel de desempenho aparecendo no gameplay.

Legenda usada abaixo: **resolvido** (causa encontrada e corrigida, verificado aqui), **tratado** (corrigido o que dava para corrigir; só o aparelho confirma), **pendente** (depende do teste físico ou de decisão sua).

## 1. Arena branca — resolvido

**Causa (confirmada com renderização real do Godot):** nos materiais com textura de emissão, a cor de emissão estava branca. No `StandardMaterial3D` o modo de emissão padrão é ADD: emissão = (cor + textura) × energia. Com a cor branca, toda superfície somava branco puro e a arena estourava, em FPS e em TPS. Experimento: desligar a emissão revelou as texturas por baixo.

**Correção:** cor de emissão preta quando há textura de emissão; materiais sem brilho não emitem. Teste automático: `test_visuals::emission never white`.

Capturas **reais** (Godot 4.7, renderizador Mobile, Vulkan por software, mesmos enquadramentos e posição de câmera): `docs/capturas/fase02_3/antes_*.jpg`, `depois_*.jpg` e `comparacao_antes_depois.jpg` (linhas 1 e 3 = antes; 2 e 4 = depois). São capturas do jogo, não renderizações do Blender. A iluminação do aparelho (GPU Adreno) pode diferir um pouco do renderizador por software.

## 2. Arena, arma, inimigos e personagem — tratado (visual julgado por você no aparelho)

| Elemento | Antes (02.2) | Agora (02.3) |
|---|---|---|
| Piso, paredes, plataformas | texturas geradas por script, 512 px | 10 conjuntos PBR (albedo, normal, ORM) da Godot TPS Demo, 1024 px, compressão VRAM; materiais distintos por superfície (piso, painel, grade, parede técnica, parede rebitada, plataforma) |
| Arquitetura | caixas chanfradas | modelos feitos no Blender: pilares, contrafortes, portal, postes, barreiras, caixas, blocos, com faixas de brilho separadas |
| Pulso Zéfiro | malha gerada em Python | modelo do Blender, 7 peças, ~6,7 mil triângulos, metal + aço, cano e boca alinhados ao clarão |
| Rastreador (inimigo) | malha estática | robô da TPS Demo reduzido no Blender (12,9 mil → 6,5 mil triângulos), com animações ligadas à IA: parado, patrulha, perseguição, ataque, morte; flash de dano |
| Jogador | cápsula | robô da TPS Demo reduzido (19,6 mil → 10,8 mil triângulos), animações parado/correr/pulo/queda, inclinação e flash de dano |
| Ambiente | céu chapado | céu com gradiente, tonemap AgX, `ReflectionProbe` (metais refletem), sol com sombras, névoa leve, brilho (bloom) contido |

Colisões, IA, vida, arma, recarga, movimento, pulo/corrida, FPS/TPS, pausa, respawn, áudio e controles foram preservados — os 230 testes automáticos passam.

Origem e licença de cada asset: `ASSET_CREDITS.md` (TPS Demo: CC-BY 3.0, com atribuição; modelos do Blender: originais). Pipeline 3D: `docs/PIPELINE_3D.md`.

**Honestidade sobre a meta visual:** o resultado é uma arena sci-fi construída, com materiais e volume, bem acima do anterior — mas não tem a qualidade de arte de um jogo AAA como a referência citada. Isso exige artistas e assets próprios; o pipeline do Blender agora existe para evoluir peça por peça.

## 3. Cursor aparecendo ao mover o mouse — tratado

**Causa (código do Godot 4.7, `display_server_android.cpp`):** o modo CAPTURADO pede a captura do ponteiro ao Android, mas **não troca o ícone do cursor** (só o modo ESCONDIDO faz isso, e os dois não se combinam). Quando o Android não concede a captura — ou entre um pedido e outro — o ponteiro do sistema reaparece a cada movimento, e o Android o esconde sozinho quando o mouse para. Exatamente o sintoma relatado.

**Correção:**
- durante o gameplay com teclado e mouse, o ícone do cursor vira uma imagem **transparente** (`core/input/mouse_mode_backend.gd`), gravada em `user://` porque o Android carrega o ícone pelo caminho do arquivo. Mesmo sem captura, nada aparece;
- pausa, menus e perda de foco devolvem o cursor normal; voltar ao jogo esconde de novo;
- a reafirmação da captura continua depois das 5 tentativas rápidas, a cada 3 s, enquanto o movimento indicar que ela não foi concedida;
- mira (botão direito) e o "voltar" do Android continuam protegidos como na Fase 02.2.

**Limite:** se o Android nunca conceder a captura, o cursor fica invisível, mas a câmera para de girar quando o ponteiro (invisível) encosta na borda da tela. O diagnóstico (F9) mostra `motor confirma=sim/NÃO` para saber se a captura foi concedida.

## 4. Machenike G5 Pro — investigado por camada; pendente de teste físico

Lendo o código Android do Godot 4.7 (`GodotInputHandler.java`):
- o motor só registra como controle um dispositivo que o **Android** declara com fonte `GAMEPAD` ou `JOYSTICK`;
- se o evento vem de uma fonte de jogo mas o dispositivo **não** foi registrado, o motor **descarta o botão em silêncio**;
- botões e eixos vão para a **janela com foco**; com monitor externo, se o foco estiver em outra janela/tela, nada chega;
- apps de mapeamento (Game Space do RedMagic, app da Machenike) podem converter os botões em **toques** ou em teclas.

Nenhuma dessas camadas é visível sem o aparelho; por isso o diagnóstico agora mostra cada uma:

**Teste do controle em tempo real** (Opções → Depuração → "Diagnóstico de entrada e teste do controle", ou F9) — captura real em `docs/capturas/fase02_3/diagnostico_controle.jpg`:
- **desenho do controle**: cada botão, gatilho e analógico acende quando o jogo recebe o evento, com a ação esperada escrita (A pular, X recarregar, Y interagir, RT atirar, LT mirar, L3 correr, R3 FPS/TPS, Start pausa, Select opções, D-pad menus);
- **ações do jogo** ativas naquele instante (verde);
- **dispositivos que o Android enxerga** (nome, fontes como GAMEPAD/JOYSTICK/TECLADO/MOUSE, vendor/product id, externo/interno, eixos, e se o Godot o registraria), lidos pela API `android.view.InputDevice` via `JavaClassWrapper`, sem plugin;
- **veredito por camada**: camada 1 Android (não vê controle / vê só como teclado), camada 2 Godot (Android vê, motor não registrou), camada 3 foco/sistema (registrado mas nenhum evento; sem foco; só chegam toques = app de mapeamento), camada 4 jogo (eventos chegando: conferir se acende o botão certo e se a ação marca).
- "Copiar relatório" grava tudo em `user://input_diagnostics.txt`.

Mapeamento esperado conferido por teste automático (`test_expected_controller_mapping_matches_the_game_actions`). Layouts alternativos da Fase 02.2 continuam em Opções → Controles.

**Não declaramos o G5 Pro compatível.** O próximo passo depende do veredito que aparecer no aparelho.

## 5. DeskPad não lista o NOVA — dados exatos; sem correção possível daqui

O código do DeskPad não está disponível neste ambiente e não foi encontrado em busca pública; nada foi alterado em outro projeto. O que o APK declara (extraído pelo `aapt2` no CI e publicado como `launcher-deskpad.txt` no ZIP do APK):

| Item | Valor |
|---|---|
| applicationId | `com.projetonova.game` |
| Nome (label) | `Nova` |
| Atividade real | `com.godot.game.GodotApp` — **exported=false**, launchMode singleInstancePerTask, `resizeableActivity=true`, `supportsPictureInPicture=true`, orientação userLandscape |
| Entrada do launcher | **activity-alias** `com.godot.game.GodotAppLauncher` (exported=true) com `MAIN` + `LAUNCHER` + `DEFAULT` |
| Marcação de jogo | `android:isGame=true`, `android:appCategory=0` (CATEGORY_GAME) |
| SDK | min 24, target 36 |

**Achado:** o `aapt2 dump badging` **não informa `launchable-activity`** para o NOVA, porque a entrada do launcher é um alias (padrão do Godot 4.7). Hipóteses concretas, em ordem:
1. o DeskPad lista apenas `<activity>` com LAUNCHER (ignora `activity-alias`) ou tenta abrir a atividade real, que não é exportada;
2. o DeskPad (ou o sistema) separa apps com `isGame=true` para outra área (ex.: Game Space);
3. filtro por outra coisa que só o código do DeskPad revela.

Teste rápido sem mexer em nada: se o DeskPad permitir abrir por atalho/intent, usar `com.projetonova.game/com.godot.game.GodotAppLauncher`. Para remover as hipóteses 1 e 2 é preciso o build do Android com Gradle (manifesto editável: LAUNCHER direto na atividade e/ou `isGame=false`). É uma mudança de pipeline maior — **aguarda sua decisão**.

## 6. Painel de desempenho — resolvido

Desligado por padrão em todos os builds (antes vinha ligado no APK de debug). Quem já tinha o valor salvo pela Fase 02.2 tem esse valor descartado uma vez (versão do arquivo de configurações). Continua opcional: Opções → Depuração → "Painel de desempenho (F10)" ou F10. HUD normal intacto.

## 7. Impacto de desempenho

Contagens do motor nos mesmos enquadramentos (`tools/measure_arena.gd`; renderizador por software, então só contagens valem; o tempo de quadro real só se mede no aparelho com F10):

| Enquadramento | Draw calls antes → agora | Primitivas antes → agora |
|---|---|---|
| Entrada, 3ª pessoa | 49 → 90 | 35 mil → 163 mil |
| Centro, 1ª pessoa | 38 → 65 | 23 mil → 122 mil |
| Canto, 1ª pessoa | 28 → 38 | 15 mil → 78 mil |

- Primitivas incluem as passadas de sombra. As sombras do sol passaram de 4 para 2 divisões (até 50 m), o que cortou ~32% das primitivas (240 mil → 163 mil na entrada).
- Texturas no Android (ETC2/ASTC): ~34 MB em VRAM, contra ~3,4 MB antes. APK: 63 MB.
- Para a GPU do RedMagic 11 Pro Plus essas contagens são moderadas; a confirmação é o FPS no aparelho (F10). Se cair, o próximo passo é LOD nos robôs e nas peças de arquitetura (o pipeline já reduz malhas no Blender).

## 8. Validação

- 230 testes automáticos, 1650 verificações, 0 falhas (local e no CI "Validação Godot 4.7"). Novos: `tests/cases/test_fase02_3_input.gd` (cursor, painel, camadas Android, veredito, desenho do controle, mapeamento) e `test_visuals.gd` reescrito (texturas e licença, PBR, emissão, arma, inimigo, jogador, arena).
- Validador estático: 0 erros.
- Capturas reais da arena e do diagnóstico (seção 1 e 4).
- **Tudo isso é simulação ou renderização em computador.** Mouse capturado no Android, controle físico, DeskPad, desempenho e visual na GPU do aparelho só o seu teste físico confirma.

## 9. O que testar no aparelho

1. Arena: não está branca; materiais distintos; FPS (F10 ou Opções → Depuração).
2. Mouse: o cursor não aparece no gameplay, nem ao mover; aparece na pausa e nos menus; mira com botão direito não cancela; nenhum "voltar"/pausa espontâneo.
3. Controle: abrir o diagnóstico (F9 ou Opções → Depuração), apertar cada botão, mexer analógicos e gatilhos, e anotar o **veredito por camada** e a lista de dispositivos do Android ("Copiar relatório").
4. DeskPad: ver se o NOVA aparece; se não, informar se o DeskPad abre apps por atalho/intent.
