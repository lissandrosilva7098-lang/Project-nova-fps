# Guarnições dos mundos

Na Terra e em Marte os postos são estruturas persistentes colocadas no mapa, não pontos sorteados em torno do jogador. A área de pouso não começa povoada por inimigos. A Terra tem oito bases e 30 lugares de encontro; Marte tem cinco bases e 19 lugares. Cada guarnição usa uma composição definida, com funções diferentes, e permanece fora da lista de ondas das missões.

- Distância horizontal de ativação: **47 m**. Um ator novo no máximo a cada 0,085 s, com limite de **12 atores ambientais** por mapa, priorizando a base mais próxima. Aproximação de carro e a pé usam o mesmo jogador.
- Cada ator sai de um ponto previsto junto ao abrigo. Antes de instanciar, o mapa confere apoio, inclinação, espaço para a cápsula e distância mínima do jogador.
- Acima de 71 m da base, os ocupantes muito distantes são descarregados sem morte, XP ou loot. Um perseguidor próximo não some nessa transição. Regressar à base usa os mesmos pontos e não recria quem já foi derrotado nessa visita ao planeta.
- Em Marte, o Rastreador Corsário e o Saqueador dos Depósitos trazem os GLBs originais e movimentos de flutuação do [3D Aliens Pack de Polyy.AI](https://polyyai.itch.io/3d-aliens-pack), [CC0 1.0](https://creativecommons.org/publicdomain/zero/1.0/), já registrado em [assets de Contenção](../world/missions/polyy_containment/ASSETS.md). São dois reforços com papéis diferentes (pulso a distância e ataque próximo), além de Vigia Hélio, Semeador Sílex e Tecelão de Poeira.
- As bases usam geometria original do NOVA com peças do [Modular Sci-Fi MegaKit Standard de Quaternius](../assets/thirdparty/quaternius_megakit/ATTRIBUTION.md): ponto de acesso, caixa de carga e duto de ventilação. Geometria de carcaça agrupada por material, colisões simples; sem texturas novas duplicadas nos mapas.

## Roteiro visual e funcional no RedMagic

1. Pousar na Terra; sair do pouso em direção ao **Pinhal**. Conferir que o grupo surge no posto e não colado ao jogador.
2. Derrotar um guarda, afastar-se mais de 71 m e retornar sem trocar de mundo: o derrotado não reaparece.
3. Visitar uma base da extensão da Terra e comparar a composição com a do Pinhal.
4. Em Marte, se aproximar de **Coletor da Escarpa** e **Corte dos Tecelões**: um tem atiradores e saqueador; o outro, conjuradores e guerreiros de Sílex.
5. Entrar em uma atividade da Terra e conferir que inimigos das bases não contam no objetivo de eliminar a onda.
