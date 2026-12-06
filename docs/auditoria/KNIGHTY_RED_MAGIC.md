# Guarda do Farol: ruptura de silhueta no Android

As capturas `1000127047.png` e `1000127055.png` mostram o mesmo Guarda humanoide em fragmentos. Na segunda, o Scolitex forma outra silhueta atrás dele. A caixa de munição é uma entidade separada; ela não comprova que o Guarda é um cadáver parado.

O GLB original (blob Git `219d91bd902816e7341d79c92b5db9aaad7dbe7f`) tem 78.703 triângulos, três superfícies e seis clipes. A malha-base ainda mantém a silhueta original numa inspeção fora do jogo. O importador Godot 4.7.2 estava simplificando a superfície de tecido de **62.569 para 1.834 triângulos num único salto**, sem nível intermediário; a armadura também chegava a 483 e o acabamento a 20. A malha-base tem normais que divergem da face e UVs projetados com orientação por face, combinação ruim para essas simplificações. Não foram encontradas faces exatamente duplicadas.

A importação agora conserva a malha, pesos de pele e seis clipes originais sem LOD/segundo casco de sombra automáticos. O acabamento usa projeção triplanar local, com brilho metálico contido e tecido fosco. Não se corta a visibilidade a uma distância fixa; a mira de precisão continua vendo o inimigo. O efeito específico no RedMagic ainda deve ser checado na próxima instalação.
