# Revisão visual da primeira pessoa

Esta revisão não muda os cenários, o corpo do personagem nem as regras de
dano. Conserva o eixo central da mira; o cano visual acompanha a pose da arma.
Os quatro grupos de alteração podem ser auditados separadamente:

1. **Pegada e enquadramento.** A armadura recua no quadro para dar espaço às
   mãos; costuras no dorso e trama no punho têm materiais diferentes. O encaixe
   dos dedos é por arma. Os quatro dedos longos dobram em três articulações;
   o polegar em duas. Fechar um dedo não puxa a malha do vizinho. Na recarga,
   a mão acompanha o volume do carregador animado e solta no trecho sem
   carregador.
2. **Pose de espera.** O cano descansa na diagonal inferior esquerda. Na
   corrida, a arma continua nessa posição média e oscila junto às passadas.
   O encaixe mais próximo deixa as superfícies da arma visíveis sem mudar
   a câmera do mundo. Uma rotação ao redor do cano expõe o topo sem mudar
   a diagonal. Mirar alinha a ótica de volta ao eixo da câmera.
3. **Arsenal.** Lúmen, Vórtice, Vésper, Relé, Pulso Zéfiro, Caldera e Meridiano
   usam acabamentos e ícones do próprio modelo. Mantêm os pontos de pegada,
   cano, mira e a troca original. A carenagem da Vórtice mostra a carga real
   com um indicador integrado, abaixo da ótica apoiada no receptor. A Íon Vestígio recebeu UV, normal e rugosidade
   sem aumentar o número de triângulos. Carmesim e Vestígio usam rastros de
   duração curta, desenhados somente durante o movimento.
4. **Efeitos.** Perfil âmbar nos disparos cinéticos, perfil violeta nos
   energéticos, trilhas afinadas e faíscas/poeira agrupadas. Os emissores ocultam
   as próprias malhas em repouso. As texturas e licenças foram incluídas nos
   presets Android. Resultado visual e FPS não são equivalentes; não se infere
   execução a 60 FPS no RedMagic só pelas capturas de computador.

## Conferência

```sh
python3 tools/validate_project.py
godot --headless --path . --import
godot --headless --path . --script res://tests/test_runner.gd -- --only=test_fps_arms
godot --headless --path . --script res://tests/test_runner.gd -- --only=test_fps_ready_framing
godot --headless --path . --script res://tests/test_runner.gd -- --only=test_nova_shot_fx
godot --headless --path . --script res://tests/test_runner.gd -- --only=test_blade_motion_ribbon
godot --headless --path . --script res://tests/test_runner.gd -- --only=test_vestigio_ion
```

Conferir no visor (16:9 e 20:9; FOV 50, 65 e 90): palma de apoio, dedos e material em repouso; vista da manga
só ao movimentar o carregador; mira e sinalização do HUD; contraste do clarão
sem cobrir a luva; corte e avanço distintos, sem rastro durante o repouso.
As licenças das texturas estão em [ASSET_CREDITS.md](../ASSET_CREDITS.md).


Para comparar os mesmos enquadramentos em movimento, um renderizador gráfico
pode executar `godot --path . --fixed-fps 24 --resolution 1152x518 --script
res://tools/qa_capture_low_ready.gd -- /tmp/nova-review` (este comando é uma
linha única). O ensaio gera JPEGs da Arena Zênite em repouso, corrida e recarga
com o jogador real, sem ser teste de FPS ou gravação externa.

## Segunda revisão: Lúmen, materiais e impactos

- A Lúmen tem uma pegada de suporte própria, definida no referencial da arma,
  sem reaproveitar o punho sob o guarda-mão do fuzil. O polegar direito fica
  ao lado da carenagem e a mão de apoio muda de pose só quando o carregador
  é segurado. O contato continua preso aos tempos reais de recarga.
- O conjunto é de 5.918 triângulos, 36 ossos e seis clipes. Os dedos perderam
  cápsulas claras que pareciam unhas; reforços de tecido na palma, costuras baixas
  e couro têm acabamentos separados. A manga da vista local não altera
  corpo, armadura ou NPCs. Albedo, normal e rugosidade têm mapas 1K; o tecido
  tem AO no canal G da textura de superfície.
- Na Lúmen, a pose conserva a folga no centro para mirar. Mais perto da
  câmera e à direita, o punho sai da borda durante o repouso. A recarga
  traz mão e carregador para o quadro. O material fosco do carregador
  não usa o acabamento da cobertura de cerâmica.
- Os impactos mostram o ponto de contato primeiro; a poeira entra depois
  e é omitida muito perto da câmera para não encobrir as mãos ou a mira.
  Não há alteração na trajetória, dano ou som.
- Nenhum resultado de computador equivale a FPS medido no RedMagic.

- Relé, Pulso Zéfiro, Vésper, Caldera e Meridiano mantêm suas carcaças e
  encaixes. Rebaixos fosfatizados, ligas acetinadas e empunhaduras ásperas
  têm respostas distintas nos presets. Não há novas luzes nem texturas
  grandes só para os frisos.
- A proteção fina do visor da Vórtice tem vidro rebaixado e chanfros
  modelados; o contador continua ligado à mesma carga do jogo.

## Contato da mão com o pente da Lúmen

Após revisão da prévia, a pose da mão de apoio foi trocada por um encaixe
no carregador animado. O polegar procura um ponto da face lateral; os
quatro dedos percorrem arcos individuais na quina da frente. As juntas
mantêm o comprimento de cada falange e soltam o pente quando ele some
na animação. Isso não muda a arma, a mira nem o tempo de municiamento.
O teste do rig confere o polegar na face do pente e cada dedo contornando
a quina enquanto a palma acompanha a peça.

## Leitura rápida do HUD e composição da Vórtice

- A vida fica no topo do agrupamento no canto inferior esquerdo. Super
  e ações ficam perto da munição; as informações vêm do estado do jogo.
  A disposição de toque respeita os botões já salvos no editor. O HUD não
  cobre a mira nem toma o espaço da arma.
- A Vórtice mantém a diagonal ao andar, parar e correr. Durante a recarga
  o corpo da arma inclina para mostrar a peça em movimento, mais à direita
  e com o punho próximo da borda. É transformação da apresentação, não
  da câmera do mundo nem da trajetória.
- Desgaste irregular nas arestas da Vórtice separa a pintura do metal
  exposto e do polímero. Sem mexer no céu, nas fases de combate ou no eixo
  de mira. Referências foram usadas para conferir a composição, não como
  material distribuído.
