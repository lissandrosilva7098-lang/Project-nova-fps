# Refinamento 07: medição e polimento

## Método e resultados

O mesmo script `tools/measure_refinamento.gd` carrega a cena real do Bastião e a da Terra, cria o jogador, posiciona a câmera em três lugares por cena e registra os contadores. O comparativo abaixo foi feito com Godot 4.7 estável, mesmo computador e modo headless, nas mesmas posições. Renderização e FPS não são inferidos desses números.

| Cena | Base 0.3.15 | Candidato 0.3.22 |
| --- | --- | --- |
| Órion | 161 MeshInstances, 50 formas físicas, 3 emissores | 144 MeshInstances, 142 formas físicas, 3 emissores |
| Terra | 284 MeshInstances, 158 MultiMesh / 822 instâncias, 757 formas físicas | 287 MeshInstances, 590 MultiMesh / 51.606 instâncias contabilizando os dois LODs, mesmas 757 formas físicas |
| Memória estática reportada pelo Godot no panorama de pouso | 262,1 MiB | 235,6 MiB |

O aumento de formas em Órion é deliberado (trilhos visíveis, painéis e núcleo). A vegetação da Terra não adiciona colisor. Todos os 590 lotes da Terra têm distância de exibição, e os LODs de grama não aparecem todos juntos. Das três árvores usadas em jogo, os GLBs passaram de 33,5 a 7,2 MB. A grama agora prepara um buffer por célula e o reutiliza nos dois LODs: a Terra preserva as mesmas poses e cores, com uma transferência por lote em vez de chamadas por planta. Um teste compara o buffer aos setters nativos do Godot.

Com Xvfb/OpenGL via llvmpipe em 1280×720, a revisão visual de Órion mostrou 203 a 288 draw calls totais nos enquadramentos fixos, incluindo passadas. Isso **não** mede FPS, temperatura ou VRAM no Android; a configuração móvel usa outro renderizador. O teste de orçamento de Órion separadamente mede materiais/objetos e impede ultrapassar 110 objetos, 160 mil triângulos e 4 luzes pontuais nos grupos que cobre. Os novos caminhos, interações e limites são verificados na cena real.

## Polimento

- O mapa local fica abaixo do painel real de munição e se realinha quando o painel cresce. O teste aumenta a altura do HUD e verifica a distância preservada.
- A estrada da Terra recebeu desgaste procedural e marcas que falham onde a superfície está deteriorada. O relevo distante tem sulcos e uma linha de crista menos uniforme; não muda caminhos, colisões ou progressão.
- Sem afirmar desempenho físico: no RedMagic, ativar **Opções → Depuração → Painel de desempenho**. Medir 15 minutos no pouso, no bosque e no relé, além de atravessar o Bastião a pé. Anotar preset, resolução, VSync, média/quadros lentos, aquecimento e comportamento ao retornar pelo Hangar. Validar L3/R3 no Machenike e os botões por toque.
