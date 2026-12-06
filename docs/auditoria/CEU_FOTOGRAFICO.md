# Céu por imagem no NOVA

**Configurações → Gráficos → Céu por imagem (mais leve)**. Desligado por padrão; pode ser aplicado durante a partida e é persistido separadamente da qualidade Ultra.

Órion, Terra e as arenas abertas usam uma amostra da panorâmica de nuvens existente em 4096 × 2048 acima do horizonte. No modo fotográfico, os caminhos de nuvens em camadas, nuvens volumétricas, planeta/lua procedurais de Órion e disco solar extra não são executados no fundo exibido. As reflexões continuam a partir da passagem do cubemap anterior, sem a camada volumétrica adicional. A imagem do terreno sob Órion continua no próprio material, com sua projeção e nitidez. Missões subterrâneas não são afetadas; ainda usam sua própria iluminação. Luzes direcionais, sombras e geometria não são alteradas.

A textura já usada em Órion é compartilhada, sem acrescentar um segundo arquivo ao APK. A troca otimiza o desenho do céu, não todas as demais etapas da renderização, e não estabelece um alvo de FPS. Para medir no RedMagic: usar a mesma câmera, resolução, Ultra e VSync com F10; variar exclusivamente esta opção e deixar o quadro estabilizar.
