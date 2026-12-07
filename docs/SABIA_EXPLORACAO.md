# NVR-04 Sabiá

O Sabiá é um veículo terrestre de reconhecimento, não tem armamento e mantém a visão em primeira pessoa. O modelo é original, com rodas, suspensão visual, faróis, lanternas e acabamento de expedição; não depende de assets externos.

## Como usar

1. Na Terra, pare em um trecho aberto e abra a pausa. Selecione **Chamar veículo**.
2. Depois da chegada, aproxime-se e use **Interagir** para pilotar. O analógico de movimento do controle ou da tela funciona como aceleração, ré e direção. No teclado, use as teclas de movimento já configuradas.
3. Use **Interagir** de novo para desembarcar. O jogo verifica se há chão e espaço em volta do veículo antes de colocar o jogador de pé.

A chamada reaproveita o mesmo veículo no mapa em vez de criar cópias. Ela não está disponível no Bastião Órion, em arenas ou durante a condução. Quando não houver um ponto seguro, a pausa permanece aberta com orientação.

## Integração com mapas futuros

- Mapas terrestres optam pelo grupo `supports_exploration_rover` na raiz, com mundo e piso na camada de colisão de cenário. Teste entradas, encostas e saídas com o corpo do veículo real antes de ativar o grupo.
- O veículo pertence ao mapa; não precisa gravar posição no arquivo de salvamento nem acompanhar viagens entre destinos.
- Teste de menu: `godot --headless --path . --script res://tests/test_runner.gd -- --only=test_vehicle_pause`.
- Teste de condução e colisão: `godot --headless --path . --script res://tests/test_runner.gd -- --only=test_exploration_rover`.
