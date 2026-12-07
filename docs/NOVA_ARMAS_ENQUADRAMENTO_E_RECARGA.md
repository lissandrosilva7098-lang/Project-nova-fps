# NOVA — Enquadramento do arsenal e recarga da Challenger

Integra a revisão `b2eebaf7c46f71a36791782f57f1ef1df4ca7273` de `chatgpt/enquadramento-armas-fps`, sobre a prévia atual que já contém o encaixe da Challenger (`fff857c3621de7a7ae8dd30daaffd0ed8565032b`).

- Repouso e recarga em primeira pessoa têm perfis por arma: 18 armas de fogo na auditoria. A Challenger conserva o enquadramento anterior. ADS, câmera de mundo e lâminas não recebem esses deslocamentos.
- Lúmen e HitPoints têm inclinação mais moderada na recarga. A mão de apoio da Point se fecha perto da empunhadura. A Codreanu e os modelos mais estreitos do Quaternius ganham apoios de polegar medidos na geometria.
- Os braços das armas com carregador separado transitam pelo lado livre durante a troca. Os modelos de peça única continuam sem uma peça destacável fictícia.
- O carregador da Challenger reaparece junto à mão por volta de 41% do ciclo, já com a mão em posição de pinça. O encaixe mecânico e o som continuam no mesmo instante de antes. Os indicadores foram ajustados dos dois lados da arma, sem mudar o enquadramento de repouso.

## Como verificar
Na Arena Zênite, dispare três vezes com a Challenger e recarregue. Observe a luva de apoio antes da entrada do carregador, a aproximação, a inserção e a volta ao guarda-mão. Compare a Point em repouso e Lúmen/HitPoints durante a recarga. Os testes da câmera também cobrem os formatos 16:9 e 20:9.

```sh
godot --headless --fixed-fps 60 --script res://tests/test_runner.gd -- --only=test_fps_ready_framing
godot --headless --fixed-fps 60 --script res://tests/test_runner.gd -- --only=test_fps_arms
```

A auditoria verificou 18 armas em quadros reais do Godot e passou os 48 testes direcionados (braços, enquadramento, arsenal A1Mercet, câmera e mira). O teste de enquadramento legado de Fase 02.4, que projeta todos os cantos da caixa do modelo mesmo fora da área visível, reproduziu as mesmas três falhas na base sem as alterações. Não é uma certificação de desempenho no RedMagic.
