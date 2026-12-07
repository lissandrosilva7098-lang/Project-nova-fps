# Katana Carmesim

**Crimson Katana**, por Dari (@dariiiii), [modelo original](https://sketchfab.com/3d-models/crimson-katana-28eeda0e118744f2bcd0e320a2330ce8). A [API do distribuidor](https://api.sketchfab.com/v3/models/28eeda0e118744f2bcd0e320a2330ce8) registra Creative Commons Attribution 4.0 ([CC BY 4.0](https://creativecommons.org/licenses/by/4.0/)). A adaptação NOVA conserva as proporções e o ajuste à mão do original e remodela a superfície do prop; não implica endosso do artista.

- Entrada verificada: anexo 814708048 da entrega privada 461264983. A primeira adaptação NOVA preservou geometria/UV, alinhou a empunhadura, uniformizou a escala e reduziu mapas para Android. A malha anterior está preservada no histórico.
- GLB de execução no checkout privado: `assets/earth/crimson_katana.glb`. Eixos Godot: +Y para cima, lâmina em −Z, centro da empunhadura na origem; comprimento 1,03 m.
- Ateliê, passe 1: reconstrução da silhueta seguindo o perfil assimétrico original, mantendo o envelope da palma e o comprimento do ativo de produção.
- Passe 2: biséis, estria rebaixada, desgaste discreto, trama carmesim modelada, pomo com ranhuras, tsuba laminada e materiais metálicos acetinados. A nova malha não precisa dos mapas texturizados antigos. São 3.970 triângulos na exportação Blender, contra 7.018 da versão anterior importada no Blender, em uma malha visual.
- Passe 3: comparação lado a lado no Blender e validação da cena de runtime no Godot. Não altera ancoragem, animação, alcance, dano, cadência, colisão ou custos da Síntese.
- Passe de acabamento NOVA: acrescenta gravações de latão no habaki e mapas de normais/rugosidade para o grão acetinado das superfícies metálicas, preservando a trama carmesim, a palma, o comprimento e a orientação. São 4.114 triângulos em uma malha.
- Gerador e vistas de comparação: `blender -b -t 4 --python tools/blender/build_katana_carmesim.py -- /caminho/original-normalizado.glb /caminho/novo.glb /caminho/renders`. Use uma cópia do GLB normalizado da versão 0.3.26 como entrada, não o GLB já remodelado.
- Política deste empacotamento: incluir no APK e manter exclusão conservadora no ZIP de fontes, adicionando `':(exclude)assets/earth/crimson_katana.glb'` a `git archive` no Android workflow. Não republicar o ZIP original como material avulso.
- Passe final: grão longitudinal de aço com mapas de normais e rugosidade em 512 px; trama carmesim em 256 px. A etapa é reprodutível com `python3 tools/blender/finish_aurora_katana.py entrada.glb saida.glb`; preserva byte por byte as posições, normais e índices da versão Ateliê.
