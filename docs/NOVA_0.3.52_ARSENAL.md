# NOVA 0.3.52 — Revisão de empunhaduras e arsenal Android

Prévia ARM64 para `NOVA Teste` (`com.projetonova.game.teste`). A revisão não muda dano, munição, alcance, controles, câmera do mundo ou os mapas da prévia 0.3.50. A Challenger mantém a pose de primeira pessoa e a recarga aprovadas.

## Conferência arma por arma
As armas de fogo foram equipadas e testadas em repouso, disparo, mira e recarga. As lâminas foram sacadas e golpearam no rig do jogador. Os quadros foram capturados dentro do Godot, com o mesmo jogador e os modelos usados em jogo.

| Arma | Resultado da revisão |
|---|---|
| Challenger | Enquadramento e indicador aprovado preservados. |
| Caldeira M6 | Guarda-mão e acesso ao carregador conferidos; sem alteração adicional. |
| Codreanu | Apoio de polegar revisto no ajuste anterior; mantido. |
| HitPoints | Inclinação moderada e troca real de carregador conferidas. |
| Lúmen P4 | Pegada compacta e caminho do carregador conferidos. |
| Meridiano R7 | Apoio dianteiro e transição de recarga conferidos. |
| Vórtice Nêmesis | Pose baixa e pinça da célula conferidas. |
| Point | Indicador recolhido para o lado do gatilho; não sobra sob o cano. |
| Arco Q-9 | Pegada de pistola nas duas mãos conferida. |
| Índice Q-77 | Apoio lateral na carcaça conferido. |
| Pulsar Q-32 | Apoio junto ao corpo compacto conferido. |
| Rubra Q-24 | Apoio no guarda-mão conferido. |
| Siroco Q-12 | Dedos apoiados na carcaça conferidos. |
| Vértice Q-60 | Apoio no rifle estreito conferido. |
| Vigília Q-40 | Apoio dianteiro e recarga conferidos. |
| Relé A3 | Chegada da célula e volta da mão conferidas. |
| Vésper S9 | Pegada e troca do carregador conferidas. |
| Pulso Zéfiro | Pegada e encaixe da célula conferidos. |
| Katana Carmesim | Saque e golpe conferidos; sem alteração adicional. |
| Glaive Eclipse | Corrigido o eixo do modelo e o enquadramento de repouso; a lâmina aparece à frente da mão. |
| Fio Boreal | Saque e golpe conferidos; sem alteração adicional. |
| Adaga Íon Vestígio | Saque e avanço conferidos; trajetória original preservada. |

Modelos Quaternius de peça única continuam sem um carregador destacável fictício. A conferência em computador não é um teste de FPS, entrada ou instalação física no RedMagic.

O teste legado de enquadramento agora mede os triângulos efetivamente visíveis, o espaço ao redor da mira e o plano de corte nos quadros de disparo e recarga. Não mede cantos vazios da caixa envolvente que nunca entram na imagem.
