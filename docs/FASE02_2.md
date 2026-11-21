# Fase 02.2 — periféricos de verdade e evolução visual

Ponto de partida: commit `9d49893` (Fase 02.1). O APK foi testado no RedMagic 11 Pro Plus com monitor externo e mostrou: cursor do mouse visível durante o jogo, mira cancelada ao mexer a câmera e controle físico (Machenike G5 Pro) sem resposta.

## 1. Auditoria: por que os testes da Fase 02.1 aprovaram o que falhou

Os testes mandavam eventos **perfeitos** (`Input.parse_input_event`) direto ao jogo. Isso valida a lógica do jogo, mas pula tudo o que o Android faz antes: o código nativo do Godot (`platform/android`) e o próprio sistema. Lendo o código-fonte do Godot 4.7 para Android (`GodotInputHandler`, `GodotGestureHandler`, `android_input_handler.cpp`, `display_server_android.cpp`, `input.cpp`) apareceram comportamentos que nenhum teste simulava:

| Achado no motor | Consequência |
|---|---|
| `DisplayServerAndroid::_mouse_update_mode` **descarta o pedido de captura sem aviso** quando o último contato veio da tela (tipo de ferramenta ≠ mouse), e `mouse_set_mode` ignora um pedido igual ao último | O cursor ficava visível e o jogo nunca tentava de novo |
| Soltar a captura (`releasePointerCapture`) faz o motor emitir `ACTION_UP` e **soltar todos os botões do mouse** | Qualquer troca de captura com um botão pressionado derruba a mira |
| O Android gera a tecla/gesto **"voltar" no clique direito do mouse**; o jogo tratava "voltar" como pausa | Pausa/menus inesperados ao mirar |
| Os eixos do controle chegam numerados pela **ordem dos eixos que o aparelho informa**; só alguns modelos são reconhecidos pelo nome, o resto cai no mapeamento "Default Android Gamepad" (a0/a1 esquerdo, a2/a3 direito, a4/a5 gatilhos) | Controles em modo DInput ficam com analógico/gatilhos trocados |
| Os gatilhos digitais L2/R2 chegam como botões 15/16, que o mapeamento padrão **descarta** | Controle sem gatilho analógico não atira nem mira |
| O motor **acumula** movimentos de mouse no mesmo quadro | Testes que mandavam vários movimentos por quadro não representavam o aparelho |

## 2. Mouse e cursor

**Causa do cursor visível (confirmada no código do Godot, não no aparelho):** o pedido de captura era feito uma vez, podia ser descartado em silêncio e nunca era repetido.

**Correção (`core/input/input_service.gd`):**
- o jogo repete o pedido enquanto quer o cursor capturado e o motor não confirma (a cada 0,4 s, no primeiro movimento real do mouse, ao recuperar o foco e a cada troca de estado), passando por "visível" antes para forçar um pedido novo;
- **nunca** troca a captura com um botão do mouse pressionado;
- se o motor diz "capturado" mas a posição dos eventos continua andando (captura falsa), pede de novo (no máximo 5 vezes por episódio);
- pausa, menus, toque, controle e perda de foco liberam o cursor; voltar ao jogo recaptura.

**Limitação documentada:** o Android não avisa o jogo quando a captura é perdida por motivos do sistema; por isso a verificação por posição. A captura real só é confirmável no aparelho — o diagnóstico mostra "quer capturar / motor confirma / tentativas / reafirmações".

## 3. Mira e câmera independentes

A lógica do jogo já era independente (a mira lê só o botão/gatilho; o movimento da câmera lê só o movimento). **Causa real não confirmada**: com o código do Godot as hipóteses mais fortes são (a) a captura ser alternada com o botão direito pressionado, o que solta os botões do mouse, e (b) o "voltar" gerado pelo clique direito. Ambas foram tratadas (itens 2 e abaixo). Como o ponto exato só se vê no aparelho, foram acrescentados:
- `GameManager` ignora o pedido de "voltar" do Android quando se joga com teclado e mouse e houve clique recente (a pausa é Esc/P). O botão de voltar do celular continua pausando no esquema de toque;
- **Modo de mira "Alternar"** (Opções → Controles → Mira): um clique liga, outro desliga — imune a qualquer solta espúria do botão;
- o diagnóstico registra botões do mouse (com dispositivo e máscara), teclas (inclusive "voltar") e toques, para ver exatamente o que chega.

Testes (simulados, com as peculiaridades do Android: máscaras 0/esquerdo/direito/ambos, ruído de toque emulado, captura descartada): mira mantida durante 40 quadros de movimento, câmera girando, soltar encerra a mira, sensibilidade menor ao mirar, modo alternar, e o mesmo para LT + analógico direito.

## 4. Controle físico (Machenike G5 Pro)

**O que se sabe:** o jogo depende de o Android entregar o controle ao Godot e do mapeamento por posição de eixo. **A causa de o controle não responder não foi provada**: sem o aparelho não dá para distinguir "o Android não entregou", "entregou como teclado", "mapeou eixos/gatilhos errado". Por isso:

- **Diagnóstico de entrada** (Opções → Depuração, ou F9): mostra controles detectados (nome, id, guid, mapeamento conhecido), eixos e botões já mapeados, ações ativas, captura do cursor, pedidos de "voltar" e os últimos eventos brutos. "Copiar relatório" grava `user://input_diagnostics.txt` e copia o texto.
- **Mapeamento reforçado no Android** (`core/input/gamepad_mapping.gd`): para controles desconhecidos, instala um mapeamento equivalente ao padrão **com os gatilhos digitais (botões 15/16) aproveitados**.
- **Layouts alternativos** (Opções → Controles → Layout do controle): gatilhos trocados, DInput estilo PlayStation, DInput com gatilhos em Z/RZ. O diagnóstico mostra se os eixos passaram a responder certo.
- **Reservas**: RB atira e LB mira (úteis se o gatilho analógico não chegar).
- Vibração é independente: se falhar, o resto funciona.

Mapeamento de ações pedido (inalterado): analógico esquerdo move, direito câmera, A pular, X recarregar, Y interagir, RT atirar, LT mirar, L3 correr, R3 alternar câmera, Start pausa, Select opções, D-pad e botões nos menus (A confirma, B volta).

**Não declaramos o Machenike G5 Pro compatível.** Falta o teste no aparelho (ver seção 7).

## 5. Evolução visual

Assets de terceiros: os sites de recursos (Poly Haven, ambientCG, Kenney.nl, Quaternius) não são acessíveis a partir do ambiente de desenvolvimento. Foram avaliados o *Starter Kit FPS* da Kenney (modelos CC0; descartado por estilo caricato, incoerente com a direção sci-fi escura) e as texturas do *Material Testers* do Godot (origem das texturas não verificável; descartadas). **Nenhum recurso de terceiros foi incorporado**; tudo é original, gerado por `tools/generate_visuals.py`, com uma direção de arte única: metal gunmetal frio com chanfros, parafusos, ventilações, linhas de energia ciano/violeta e faixas de perigo âmbar.

| Elemento | Antes | Agora |
|---|---|---|
| Piso e paredes | grade e painel 256 px sem normal/rugosidade | conjuntos PBR 512 px (albedo, normal, ORM, emissão), triplanar, compressão VRAM |
| Coberturas, pilares, portal, degraus | caixas `BoxMesh` | malhas chanfradas com textura própria (faixas de perigo, LED de estado) |
| Paredes | lisas | 12 contrafortes com faixas luminosas verticais |
| Arma Pulso Zéfiro | 7 caixas | 7 peças modeladas (~1,2 mil triângulos): receptor com trilho e ventilações, cano com freio de boca, coronha, empunhadura, cartucho de energia com janelas luminosas, mira |
| Inimigo Rastreador | cápsula com uma caixa | predador bípede de ~0,9 mil triângulos (lâminas, reator nas costas), visor emissivo; IA e colisão intactas |
| Efeitos | rastro e esfera | + faíscas de impacto (pool de `CPUParticles3D`, mais numerosas em alvos) |
| Iluminação | — | céu, ambiente, reflexo, glow, contraste e saturação ajustados |

## 6. Impacto estimado no desempenho (não medido no aparelho)

- Texturas: 16 mapas de 512×512; com compressão VRAM ≈ 5–6 MB (≈ 21 MB sem compressão); a arena segue com poucos objetos graças ao `StaticMeshBatcher`.
- Geometria: arena ≈ 9 mil triângulos no máximo (orçamento testado), arma ≈ 1,2 mil, inimigo ≈ 0,9 mil.
- Custo por pixel sobe (normal + rugosidade/metal + emissão em piso e paredes): é o item a vigiar no painel de desempenho. Se pesar, o primeiro corte é a emissão do piso ou a escala 3D.

## 7. Separação por tipo de evidência

| Tipo | O que cobre |
|---|---|
| **Automático aprovado (CI, Godot 4.7 headless)** | importação (incluindo compressão das texturas), carregamento de todos os recursos, e os testes de comportamento |
| **Simulado** | todos os testes de teclado, mouse, controle e toque (eventos fabricados, com as peculiaridades do Android reproduzidas por uma ponte falsa do modo do mouse) |
| **Compatibilidade não comprovada** | Machenike G5 Pro (Bluetooth e USB), qualquer outro controle, vibração |
| **Depende do seu RedMagic** | captura real do cursor no monitor; mira com botão direito + movimento; se o "voltar" do clique direito era mesmo o problema; controle físico (usar o diagnóstico); FPS e aparência das texturas/modelos; som |
