# NVR-04 Sabiá

O Sabiá é um veículo terrestre de reconhecimento sem armamento, jogável nas duas perspectivas. O modelo é original, com rodas, suspensão visual, faróis, lanternas e acabamento de expedição; não depende de assets externos.

## Segunda revisão visual

A carroceria é uma malha contínua com seções arredondadas e painéis sobrepostos, não uma coleção de blocos. O Sabiá usa materiais grafite, metal usinado e detalhes de cobre, com os mapas PBR já licenciados do NOVA. Os arcos deixam visíveis rodas, molas, pistões e braços de suspensão.

Cada roda acompanha a superfície de forma independente. O asfalto principal usa a própria malha como colisão, e o curso preserva o contato na mudança de inclinação para que a roda não atravesse a pista. A compressão, o retorno e a oscilação visual da carroceria não substituem o corpo que já resolve a colisão e a condução. As peças estáticas da carroceria são agrupadas por material para reduzir o custo de renderização.

A pausa tem uma interface lateral em grafite e usa o cenário como fundo. Em janelas estreitas, o painel fica centralizado. Ao retomar a exploração, o jogo recupera o HUD e a perspectiva escolhida sem alterar as ações do jogador.

## Cabine e motorista

O volante está dentro do espaço entre o painel e o banco, com a coluna entrando no centro do painel em vez de por cima. O aro gira, e as mãos acompanham os contatos do próprio aro. As mãos usam os dois lados do aro nas posições 9h/3h, com antebraços vindos de baixo e cotovelos para baixo/fora; o giro visual do volante é contido para o braço de cima não atravessar o aro no giro máximo. A pose externa acompanha o giro, ajustando o apoio nas curvas para manter o contato sem esticar o braço. Ao embarcar, o olhar assume a altura do assento e acompanha a inclinação da cabine nas rampas sem perder o enquadramento do volante. Ao sair, a câmera e a postura a pé são restauradas.

A pose externa usa o esqueleto do protagonista já presente no jogo. Pelve ancorada no banco, com o tronco apoiado nas duas almofadas do encosto, joelhos dobrados, pés junto aos pedais e braços voltados para o volante. Em primeira pessoa desenha só os braços; em terceira pessoa o mesmo protagonista aparece sentado.

A carroceria usa pintura preta com detalhes vermelhos e o aro é circular. O motorista sobe pela lateral, contorna o peitoril e se acomoda no banco; a saída percorre a trajetória inversa até solo livre. Durante esse movimento os pedais e as ações de combate não são acionados. É possível escolher primeira ou terceira pessoa em **Configurações → Câmera → Perspectiva**. A primeira pessoa continua sendo o padrão.

## Como usar

1. Na Terra, pare em um trecho aberto e abra a pausa. Selecione **Chamar veículo**.
2. Depois da chegada, aproxime-se e aperte **Y** no controle para embarcar. **RT** acelera, **LT** freia e o analógico esquerdo vira o volante. **Y** longe do Sabiá mantém a troca de armas. No teclado ou toque, **Interagir** embarca e as entradas de movimento mantêm aceleração, ré e direção.
3. Use **B** no controle ou **Interagir** no teclado/toque para desembarcar. O jogo verifica se há chão e espaço em volta do veículo antes de colocar o jogador de pé.

A chamada reaproveita o mesmo veículo no mapa em vez de criar cópias. Ela não está disponível no Bastião Órion, em arenas ou durante a condução. Quando não houver um ponto seguro, a pausa permanece aberta com orientação.

## Integração com mapas futuros

- Mapas terrestres optam pelo grupo `supports_exploration_rover` na raiz, com mundo e piso na camada de colisão de cenário. Teste entradas, encostas e saídas com o corpo do veículo real antes de ativar o grupo.
- O veículo pertence ao mapa; não precisa gravar posição no arquivo de salvamento nem acompanhar viagens entre destinos.
- Teste de menu: `godot --headless --path . --script res://tests/test_runner.gd -- --only=test_vehicle_pause`.
- Teste de condução e colisão: `godot --headless --path . --script res://tests/test_runner.gd -- --only=test_exploration_rover`.

- Teste de pedais e botões contextuais: `godot --headless --path . --script res://tests/test_runner.gd -- --only=test_sabia_gamepad`.
