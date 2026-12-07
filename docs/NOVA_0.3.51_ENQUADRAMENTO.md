# NOVA 0.3.51 — mãos e armas em primeira pessoa

Base: prévia 0.3.50 Fronteiras (`1eb6580869d1cb79cf1ef83544c4abd5a75a69ce`). A revisão de enquadramento veio da branch [chatgpt/enquadramento-armas-fps](https://github.com/lissandrosilva7098-lang/Project-nova-fps/tree/chatgpt/enquadramento-armas-fps), revisada até `9c1ab07e413ec0cc9af34c93849d6e333396692f`.

- Reposiciona o modelo de primeira pessoa ao redor da pega dominante; não altera a câmera do mundo, o eixo da mira, o dano, a munição ou a colisão. Repouso e corrida compartilham a pose por arma.
- A Challenger exibe a mão de apoio no guarda-mão, com ombro e maior parte da manga fora do quadro. A arma sobe na diagonal para inserir o carregador. O ajuste da 0.3.50 para essa mesma arma foi substituído, não somado à nova pose.
- O tratamento inclui perfis separados para armas de fogo com proporções distintas, não a pose da carabina copiada em todas. Pistolas e modelos longos mantêm as pegas e clipes próprios. Lâminas, terceira pessoa, mapas e missões não mudam.
- A fase de restauração preserva o atlas de cor de Kenney no caminho relativo pedido pelos arquivos de geometria, sem introduzir texturas de origem diferente.

## O que testar no Android

Na Terra ou na Arena Zênite, equipe a Challenger em primeira pessoa. Observe a mão parada e em corrida, dispare e faça uma recarga inteira. Confirme se a manga só entra pela borda inferior e se a mão se mantém no guarda-mão. Compare o FOV padrão com 50° e 90° e faça uma mira mantendo o controle pressionado depois da recarga. Confira também um modelo curto e um longo do Quaternius. A comparação de enquadramento depende da proporção de tela e não significa que o NOVA usa arte de Destiny 2.

## Validação automatizada

Godot 4.7.2: 43 testes de regressão e 1.456 verificações. As silhuetas das armas de fogo foram verificadas em 50°, 65° e 90°, nas proporções 16:9 e 20:9. O teste da Challenger mede contato da palma e de pelo menos dois dedos na malha real; o cenário de recuo dispara de verdade e procura triângulos perto do plano da câmera. Passaram também a recuperação da mira após a recarga, a troca de armas, a câmera em terceira pessoa e as duas viagens planetárias. Isso não é um teste de FPS, controles ou instalação física no RedMagic.
